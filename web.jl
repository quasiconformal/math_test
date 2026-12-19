#!/usr/bin/env julia
# Local browser interface; listen only on the current computer.
using Sockets
using JSON
include("generalized_green.jl")

function value_string(x, q::Int)
    if x isa AbstractFloat && isfinite(x) && isinteger(x)
        return string(round(BigInt, x))
    elseif x isa AbstractFloat && isfinite(x)
        # Chevie evaluates half powers numerically. Recover small rational
        # multiples of √q for the displayed Sp examples.
        y = BigFloat(x) / sqrt(BigFloat(q))
        tolerance = x isa BigFloat ? big"1e-50" : big"1e-12"
        for d in 1:12
            a = round(BigInt, y*d)
            if abs(y*d-a) < tolerance * max(one(y), abs(y*d))
                coefficient = a == 1 ? "" : a == -1 ? "-" : string(a)
                return coefficient * "√$q" * (d == 1 ? "" : "/$d")
            end
        end
        return "≈" * string(round(x; sigdigits=12))
    elseif x isa Rational
        return denominator(x) == 1 ? string(numerator(x)) :
               string(numerator(x), "/", denominator(x))
    end
    return string(x)
end

function matrix_table(key, title, rows, cols, values; q::Int, row_series=Int[])
    size(values) == (length(rows), length(cols)) ||
        error("$title: label/matrix dimensions do not agree")
    return Dict("key" => key, "title" => title,
                "rows" => string.(rows), "columns" => string.(cols),
                "values" => [[value_string(values[i, j], q) for j in axes(values, 2)]
                             for i in axes(values, 1)],
                "numeric" => [[try
                                    number = Float64(values[i, j])
                                    isfinite(number) ? number : nothing
                                catch
                                    nothing
                                end for j in axes(values, 2)]
                              for i in axes(values, 1)], "rowSeries" => row_series)
end

function compute_data(kind::AbstractString, n::Int, q::Int)
    kind in ("gl", "sp") || error("群は gl または sp を指定してください")
    n >= 1 || error("n は 1 以上です")
    n <= 8 || error("この画面の計算上限は n=8 です")
    q <= 10000 || error("この画面の計算上限は q=10000 です")
    p = prime_power(q)
    qr = big(q)//1
    kind == "sp" && p == 2 && error("Sp の例では q は奇数の素数冪です")
    group = kind == "gl" ? rootdatum(:gl, n) : rootdatum(:sp, 2n)
    uc = UnipotentClasses(group, p)
    series = Vector{Any}()
    allpairs = Set((i, j) for (i, cl) in enumerate(uc.classes)
                   for j in eachindex(charnames(cl.Au)))
    assigned = Tuple{Int, Int}[]
    for (i, s) in enumerate(uc.springerseries)
        irreps = charnames(s[:relgroup])
        length(irreps) == length(s[:locsys]) || error("Springer 対応の行数が一致しません")
        pairs = Vector{Any}()
        for (j, loc) in enumerate(s[:locsys])
            c, rho = loc
            push!(assigned, (c, rho))
            push!(pairs, Dict("weylIrrep" => string(irreps[j]),
                              "unipotentClass" => string(uc.classes[c].name),
                              "localSystem" => string(charnames(uc.classes[c].Au)[rho])))
        end
        push!(series, Dict("index" => i, "cuspidalDatum" => cusp_pair(kind, n, s),
                           "leviIndices" => string(s[:levi]),
                           "relativeWeylGroup" => string(s[:relgroup]),
                           "correspondences" => pairs))
    end
    length(assigned) == length(allpairs) && Set(assigned) == allpairs ||
        error("Springer 対応が冪単類と局所系の組を尽くしていません")

    geometric = [Dict("name" => string(cl.name),
                      "localSystems" => string.(charnames(cl.Au))) for cl in uc.classes]
    tables = Vector{Any}()
    for (i, s) in enumerate(uc.springerseries)
        ic = ICCTable(uc, i; q=qr)
        labels = [string(uc.classes[c].name, " [", charnames(uc.classes[c].Au)[rho], "]")
                  for (c, rho) in ic.locsys]
        push!(tables, matrix_table("ic-$i", "IC 係数・系列 $i",
                                   charnames(s[:relgroup]), labels,
                                   permutedims(ic.scalar); q=q, row_series=fill(i, length(labels))))
    end
    x = XTable(uc; q=qr, classes=true)
    rational = [string(uc.classes[c].name, " [", classnames(uc.classes[c].Au)[a], "]")
                for (c, a) in x.classes]
    xrows = vcat([string.(charnames(s[:relgroup])) for s in uc.springerseries]...)
    rowseries = vcat([fill(i, length(s[:locsys])) for (i, s) in enumerate(uc.springerseries)]...)
    push!(tables, matrix_table("ic-values", "正規化 IC 跡関数", xrows, rational,
                               x.scalar; q=q, row_series=rowseries))
    g = GreenTable(uc; q=qr, classes=true)
    grows = vcat([string.(classnames(s[:relgroup])) for s in uc.springerseries]...)
    gseries = vcat([fill(i, length(classnames(s[:relgroup])))
                    for (i, s) in enumerate(uc.springerseries)]...)
    push!(tables, matrix_table("green", "一般 Green 関数", grows, rational,
                               g.scalar; q=q, row_series=gseries))
    v = UnipotentValues(uc; q=qr, classes=true)
    vrows = charnames(UnipotentCharacters(uc.spets))
    push!(tables, matrix_table("characters", "冪単既約指標の冪単元上の値",
                               vrows, rational, v.scalar; q=q))
    return Dict("group" => kind == "gl" ? "GL_$n(F_$q)" : "Sp_$(2n)(F_$q)",
                "n" => n, "q" => q, "characteristic" => p,
                "geometricClasses" => geometric, "series" => series,
                "coverage" => length(assigned), "tables" => tables)
end

function reply(socket, status::String, body::String; content_type="application/json; charset=utf-8")
    write(socket, "HTTP/1.1 $status\r\nContent-Type: $content_type\r\n" *
                  "Content-Length: $(ncodeunits(body))\r\nCache-Control: no-store\r\n" *
                  "Connection: close\r\nX-Content-Type-Options: nosniff\r\n\r\n")
    write(socket, body)
end

function handle(socket)
    try
        line = readline(socket)
        while !isempty(strip(readline(socket))) end
        m = match(r"^GET /api/compute\?group=(gl|sp)&n=([0-9]+)&q=([0-9]+) HTTP/1\.[01]\r?$", line)
        if m !== nothing
            try
                data = compute_data(m.captures[1], parse(Int, m.captures[2]),
                                    parse(Int, m.captures[3]))
                reply(socket, "200 OK", JSON.json(data))
            catch ex
                reply(socket, "400 Bad Request", JSON.json(Dict("error" => sprint(showerror, ex))))
            end
        elseif startswith(line, "GET / ") || startswith(line, "GET /index.html ")
            reply(socket, "200 OK", read(joinpath(@__DIR__, "public", "index.html"), String);
                  content_type="text/html; charset=utf-8")
        else
            reply(socket, "404 Not Found", JSON.json(Dict("error" => "見つかりません")))
        end
    catch ex
        @warn "request failed" exception=(ex, catch_backtrace())
    finally
        close(socket)
    end
end

function serve(port::Int)
    1024 <= port <= 65535 || error("port must be between 1024 and 65535")
    listener = listen(ip"127.0.0.1", port)
    println("ブラウザで http://127.0.0.1:$port/ を開いてください。終了は Ctrl+C。")
    while true
        socket = accept(listener)
        @async handle(socket)
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    serve(isempty(ARGS) ? 8080 : parse(Int, only(ARGS)))
end

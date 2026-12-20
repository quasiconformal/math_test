#!/usr/bin/env julia
# Local browser interface; listen only on the current computer.
using Sockets
using JSON
using SHA
include("generalized_green.jl")

# Cache the complete JSON response across repeated requests and server restarts.
# Changing the calculation code or locked dependencies changes the cache path.
const CACHE_ROOT = joinpath(@__DIR__, ".cache")
const CACHE_REVISION = bytes2hex(sha256(vcat(read(@__FILE__),
    read(joinpath(@__DIR__, "generalized_green.jl")),
    read(joinpath(@__DIR__, "Manifest.toml")))))
const RESULT_CACHE = Dict{Tuple{String, Int, Int}, String}()
const FULL_TABLE_CACHE = Dict{Tuple{String, Int, Int}, String}()

function full_table_result(kind::AbstractString, n::Int, q::Int)
    key = (String(kind), n, q)
    supported = kind == "gl" && n == 2 && q <= 13
    supported || return JSON.json(Dict("available" => false,
        "reason" => "この q の全行・全列の索引データは同梱していません。下のパラメータ指定で GL₂ の任意の一値を式から計算できます。")), "none"
    haskey(FULL_TABLE_CACHE, key) && return FULL_TABLE_CACHE[key], "memory"
    bundled = joinpath(@__DIR__, "data", "full-$kind-$n-$q.json")
    if isfile(bundled)
        data = JSON.parsefile(bundled)
        length(data["rows"]) == length(data["columns"]) ||
            error("同梱された全指標表の行数と列数が一致しません")
        body = JSON.json(merge(data, Dict("available" => true)))
        FULL_TABLE_CACHE[key] = body
        return body, "bundled"
    end
    error("検証済みの指標表データが見つかりません: $bundled")
end

function cached_result(kind::AbstractString, n::Int, q::Int)
    key = (String(kind), n, q)
    haskey(RESULT_CACHE, key) && return RESULT_CACHE[key], "memory"
    path = joinpath(CACHE_ROOT, "$(CACHE_REVISION)-$kind-$n-$q.json")
    if isfile(path)
        try
            body = read(path, String)
            data = JSON.parse(body)
            if data["n"] == n && data["q"] == q &&
               data["group"] == (kind == "gl" ? "GL_$n(F_$q)" :
                                  kind == "sp" ? "Sp_$(2n)(F_$q)" : "G₂(F_$q)")
                RESULT_CACHE[key] = body
                return body, "disk"
            end
        catch ex
            @warn "Cached result cannot be read; recalculating" path exception=(ex, catch_backtrace())
        end
    end
    body = JSON.json(compute_data(kind, n, q))
    RESULT_CACHE[key] = body
    try
        mkpath(CACHE_ROOT)
        temporary = tempname(CACHE_ROOT)
        try
            write(temporary, body)
            mv(temporary, path; force=true)
        finally
            isfile(temporary) && rm(temporary)
        end
    catch ex
        @warn "Could not persist computed result" path exception=(ex, catch_backtrace())
    end
    return body, "miss"
end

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

formula_string(x) = replace(sprint(show, x; context=:limit => true),
                            r"\((\d+)//(\d+)\)" => s"(\1/\2)")
subscript(x) = join(get(Dict('0'=>'₀','1'=>'₁','2'=>'₂','3'=>'₃','4'=>'₄',
                             '5'=>'₅','6'=>'₆','7'=>'₇','8'=>'₈','9'=>'₉'), c, c)
                    for c in string(x))
superscript(x) = join(get(Dict('0'=>'⁰','1'=>'¹','2'=>'²','3'=>'³','4'=>'⁴',
                               '5'=>'⁵','6'=>'⁶','7'=>'⁷','8'=>'⁸','9'=>'⁹'), c, c)
                      for c in string(x))

function class_label(cl)
    parameter = cl.parameter
    if parameter isa AbstractVector && all(x -> x isa Integer, parameter)
        return "(" * join(parameter, ",") * ")"
    end
    return string(cl.name)
end

function partition_code(label)
    label == "Id" && return "1"
    if occursin(r"^[1-8]+$", label)
        return "(" * join(collect(label), ",") * ")"
    elseif occursin(r"^[1-8]*\.[1-8]*$", label)
        a, b = split(label, ".")
        return "(" * (isempty(a) ? "∅" : partition_code(a)) * ", " *
               (isempty(b) ? "∅" : partition_code(b)) * ")"
    end
    return label
end

function relative_group_label(g)
    label = string(g)
    m = match(r"coxgroup\(:A,(\d+)\)", label)
    m !== nothing && return "S$(subscript(parse(Int, m.captures[1])+1))"
    m = match(r"coxgroup\(:[BC],(\d+)\)", label)
    m !== nothing && return "W(C$(subscript(m.captures[1])))"
    label == "coxgroup(:G,2)" && return "W(G₂)"
    label in ("coxgroup()", "torus(0)") && return "{1}"
    return label
end

function local_system_label(cl, rho)
    order = length(cl.Au)
    if order == 1
        return "自明"
    elseif order == 2
        return rho == charinfo(cl.Au).positionId ? "自明" : "符号"
    end
    return "ρ_$rho"
end

function rational_label(uc, pair)
    c, a = pair
    label = class_label(uc.classes[c])
    return length(uc.classes[c].Au) == 1 ? "u$label" : "u$label; a$(subscript(a))"
end

function cuspidal_data(kind, n, s, uc)
    m = length(s[:levi])
    if m == 0
        return Dict("levi" => "T（分裂極大トーラス）", "class" => "{1}",
                    "localSystem" => "自明局所系")
    end
    if kind == "g2"
        m == 2 && length(s[:locsys]) == 1 ||
            error("G₂ のこのカスピダル系列はまだ表示できません")
        c, rho = only(s[:locsys])
        return Dict("levi" => "G₂", "class" => class_label(uc.classes[c]),
                    "localSystem" => local_system_label(uc.classes[c], rho) *
                                     "（下の成分群の指標値表を参照）")
    end
    kind == "sp" || error("GL_n にトーラス以外の系列は想定していません")
    d = cuspidal_d(m)
    signs = [isodd(d) == isodd(j) ? "−1" : "+1" for j in 1:d]
    glpart = n == m ? "" : n-m == 1 ? " × GL₁" : " × GL₁$(superscript(n-m))"
    component = d == 1 ? "ℤ/2ℤ" : "(ℤ/2ℤ)$(superscript(d))"
    return Dict("levi" => "Sp$(subscript(2m))$glpart" * (n == m ? "（G 自身）" : ""),
                "class" => "(" * join(reverse(2 .* collect(1:d)), ",") * ")",
                "localSystem" => "A_L(u)=$component の指標。ブロック (" *
                                 join(2 .* collect(1:d), ",") * ") に対する値は (" *
                                 join(signs, ",") * ")")
end

function integer_partitions(total::Int, least::Int=1)
    total == 0 && return [Int[]]
    return [vcat(part, tail) for part in least:total
            for tail in integer_partitions(total-part, part)]
end

function gl_factors(parts)
    return join(["GL$(subscript(part))" *
                 (count(==(part), parts) == 1 ? "" : superscript(count(==(part), parts)))
                 for part in reverse(unique(parts))], " × ")
end

# All Levi classes up to G-conjugacy, including G itself.  The Springer
# series describe only those Levi classes carrying a cuspidal pair.
function levi_candidates(kind, n, springerseries)
    by_levi = Dict{String, Vector{Int}}()
    for (i, s) in enumerate(springerseries)
        m = length(s[:levi])
        key = kind == "gl" ? "gl:" * join(fill(1, n), ",") :
              kind == "sp" ? "sp:$m:" * join(fill(1, n-m), ",") :
              "g2:" * join(sort(s[:levi]), ",")
        push!(get!(by_levi, key, Int[]), i)
    end
    entries = Vector{Any}()
    function add(key, label)
        indices = get(by_levi, key, Int[])
        push!(entries, Dict("label" => label,
                            "seriesIndices" => indices,
                            "hasCuspidalPair" => !isempty(indices)))
    end
    if kind == "gl"
        for parts in integer_partitions(n)
            label = all(==(1), parts) ? "T（" * gl_factors(parts) * "）" :
                    gl_factors(parts) * (length(parts) == 1 ? "（G 自身）" : "")
            add("gl:" * join(parts, ","), label)
        end
    elseif kind == "sp"
        for m in 0:n, parts in integer_partitions(n-m)
            factors = gl_factors(parts)
            label = m == 0 ? (all(==(1), parts) ? "T（$factors）" : factors) :
                    "Sp$(subscript(2m))" * (isempty(parts) ? "（G 自身）" : " × $factors")
            add("sp:$m:" * join(parts, ","), label)
        end
    else
        add("g2:", "T（分裂極大トーラス）")
        add("g2:1", "A₁ 型 Levi（単純根 1）")
        add("g2:2", "A₁ 型 Levi（単純根 2）")
        add("g2:1,2", "G₂（G 自身）")
    end
    found = sort(vcat([entry["seriesIndices"] for entry in entries]...))
    found == collect(eachindex(springerseries)) ||
        error("Levi 候補と一般 Springer 系列の対応が一致しません")
    return entries
end

function matrix_table(key, title, rows, cols, values; q::Int, row_series=Int[], formulas=nothing)
    size(values) == (length(rows), length(cols)) ||
        error("$title: label/matrix dimensions do not agree")
    formulas === nothing || size(formulas) == size(values) ||
        error("$title: symbolic/numeric matrix dimensions do not agree")
    return Dict("key" => key, "title" => title,
                "rows" => string.(rows), "columns" => string.(cols),
                "formulas" => formulas === nothing ? nothing :
                    [[formula_string(formulas[i, j]) for j in axes(formulas, 2)]
                     for i in axes(formulas, 1)],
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

# Reproduce the two basis changes used by Chevie.Ucl.GreenTable and
# Chevie.Ucl.UnipotentValues (Chevie 0.1.14), retaining their coefficients
# so a selected cell can show its actual calculation.
function same_value(a, b)
    a == b && return true
    try
        return isapprox(ComplexF64(a), ComplexF64(b); rtol=1e-11, atol=1e-8)
    catch
        return false
    end
end

function unipotent_transform(uc)
    uw = UnipotentCharacters(uc.spets)
    f = Chevie.Ucl.toL(Chevie.Ucl.fourier(uw))
    columns = Vector{eltype(f[1])}[]
    for (i, s) in enumerate(uc.springerseries)
        if i == 1
            append!(columns, f[Chevie.Ucl.charnumbers(uw.harishChandra[1])])
        elseif !haskey(s, :hc)
            error("系列 $i の Fourier 対応が Chevie にありません")
        elseif s[:hc] == 0
            append!(columns, [zero(f[1]) for _ in s[:locsys]])
        else
            append!(columns, f[Chevie.Ucl.charnumbers(uw.harishChandra[s[:hc]])])
        end
    end
    return [columns[k][i] for i in eachindex(f[1]), k in eachindex(columns)]
end

function checked_transform(coefficients, source, target, title)
    size(coefficients, 2) == size(source, 1) || error("$title: 行の数が一致しません")
    size(coefficients, 1) == size(target, 1) &&
        size(source, 2) == size(target, 2) || error("$title: 表の大きさが一致しません")
    for i in axes(target, 1), j in axes(target, 2)
        actual = sum(coefficients[i, k] * source[k, j] for k in axes(source, 1))
        same_value(actual, target[i, j]) ||
            error("$title: 行 $(i)、列 $(j) の導出値が Chevie の値と一致しません")
    end
end

function compute_data(kind::AbstractString, n::Int, q::Int)
    kind in ("gl", "sp", "g2") || error("群は gl、sp、g2 のいずれかを指定してください")
    n >= 1 || error("n は 1 以上です")
    n <= 8 || error("この画面の計算上限は n=8 です")
    q <= 10000 || error("この画面の計算上限は q=10000 です")
    p = prime_power(q)
    qr = big(q)//1
    kind == "sp" && p == 2 && error("Sp の例では q は奇数の素数冪です")
    if kind == "g2"
        n == 2 || error("G₂ の階数は 2 です")
        p >= 5 || error("G₂ の例では標数 5 以上を指定してください")
        q % 3 == 1 || error("G₂ の例では q ≡ 1 (mod 3) を指定してください")
    end
    group = kind == "gl" ? rootdatum(:gl, n) :
            kind == "sp" ? rootdatum(:sp, 2n) : coxgroup(:G, 2)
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
            push!(pairs, Dict("weylIrrep" => partition_code(string(irreps[j])),
                              "unipotentClass" => class_label(uc.classes[c]),
                              "localSystem" => local_system_label(uc.classes[c], rho)))
        end
        push!(series, Dict("index" => i,
                           "cuspidal" => cuspidal_data(kind, n, s, uc),
                           "leviIndices" => string(s[:levi]),
                           "relativeWeylGroup" => relative_group_label(s[:relgroup]),
                           "correspondences" => pairs))
    end
    length(assigned) == length(allpairs) && Set(assigned) == allpairs ||
        error("Springer 対応が冪単類と局所系の組を尽くしていません")

    geometric = [Dict("name" => class_label(cl),
                      "componentGroup" => length(cl.Au) == 1 ? "{1}" :
                          length(cl.Au) == 2 ? "ℤ/2ℤ" :
                          length(cl.Au) == 6 ? "S₃" :
                          (ispow2(length(cl.Au)) ? "(ℤ/2ℤ)$(superscript(trailing_zeros(length(cl.Au))))" :
                           string(cl.Au)),
                      "componentClasses" => [j == 1 ? "a₁（単位元）" :
                                                  length(cl.Au) == 2 ? "a₂（非自明元）" : "a$(subscript(j))"
                                              for j in eachindex(classnames(cl.Au))],
                      "localSystems" => [Dict("label" => local_system_label(cl, j),
                                                "chevie" => string(charnames(cl.Au)[j]),
                                                "values" => [value_string(CharTable(cl.Au).irr[j, k], q)
                                                             for k in eachindex(classnames(cl.Au))])
                                         for j in eachindex(charnames(cl.Au))])
                 for cl in uc.classes]
    tables = Vector{Any}()
    for (i, s) in enumerate(uc.springerseries)
        ic = ICCTable(uc, i; q=qr)
        symbolic_ic = ICCTable(uc, i)
        labels = ["Y[" * class_label(uc.classes[c]) * ", " *
                  local_system_label(uc.classes[c], rho) * "]"
                  for (c, rho) in ic.locsys]
        push!(tables, matrix_table("ic-$i", "IC 展開係数・系列 $i",
                                   ["X[" * partition_code(string(c)) * "]" for c in charnames(s[:relgroup])],
                                   labels, permutedims(ic.scalar); q=q,
                                   formulas=permutedims(symbolic_ic.scalar),
                                   row_series=fill(i, length(labels))))
    end
    x = XTable(uc; q=qr, classes=true)
    xs = XTable(uc; classes=true)
    x.classes == xs.classes || error("IC 跡関数の有理冪単類の順序が一致しません")
    rational = [rational_label(uc, pair) for pair in x.classes]
    xrows = vcat([["X̃[" * partition_code(string(c)) * "]" for c in charnames(s[:relgroup])]
                   for s in uc.springerseries]...)
    rowseries = vcat([fill(i, length(s[:locsys])) for (i, s) in enumerate(uc.springerseries)]...)
    push!(tables, matrix_table("ic-values", "正規化 IC 跡関数", xrows, rational,
                               x.scalar; q=q, formulas=xs.scalar, row_series=rowseries))
    g = GreenTable(uc; q=qr, classes=true)
    gs = GreenTable(uc; classes=true)
    g.classes == gs.classes || error("Green 関数の有理冪単類の順序が一致しません")
    grows = vcat([["Q[w=" * partition_code(string(c)) * "]" for c in classnames(s[:relgroup])]
                   for s in uc.springerseries]...)
    gseries = vcat([fill(i, length(classnames(s[:relgroup])))
                    for (i, s) in enumerate(uc.springerseries)]...)
    green_coefficients = zeros(Int, size(g.scalar, 1), size(x.scalar, 1))
    green_offset = 0
    ic_offset = 0
    for s in uc.springerseries
        w = CharTable(s[:relgroup]).irr
        nr, nc = size(w)
        green_coefficients[green_offset+1:green_offset+nc,
                           ic_offset+1:ic_offset+nr] .= transpose(w)
        green_offset += nc
        ic_offset += nr
    end
    checked_transform(green_coefficients, x.scalar, g.scalar, "一般 Green 関数")
    push!(tables, matrix_table("green", "一般 Green 関数", grows, rational,
                               g.scalar; q=q, formulas=gs.scalar, row_series=gseries))
    v = UnipotentValues(uc; q=qr, classes=true)
    vs = UnipotentValues(uc; classes=true)
    vrows = charnames(UnipotentCharacters(uc.spets))
    push!(tables, matrix_table("characters", "冪単既約指標の冪単元上の値",
                               ["χ[" * partition_code(string(c)) * "]" for c in vrows],
                               rational, v.scalar; q=q, formulas=vs.scalar))
    character_coefficients = unipotent_transform(uc)
    checked_transform(character_coefficients, x.scalar, v.scalar, "冪単既約指標")
    # Each relative Weyl character table is invertible.  This is the
    # explicit change of basis from *all* generalized Green functions to
    # unipotent character values, including nonprincipal Springer series.
    character_from_green = character_coefficients *
                           inv(Rational{BigInt}.(green_coefficients))
    checked_transform(character_from_green, g.scalar, v.scalar,
                      "一般 Green 関数から冪単既約指標")
    return Dict("kind" => String(kind),
                "group" => kind == "gl" ? "GL_$n(F_$q)" :
                           kind == "sp" ? "Sp_$(2n)(F_$q)" : "G₂(F_$q)",
                "n" => n, "q" => q, "characteristic" => p,
                "geometricClasses" => geometric, "series" => series,
                "leviCandidates" => levi_candidates(kind, n, uc.springerseries),
                "coverage" => length(assigned), "tables" => tables,
                "derivations" => Dict(
                    "greenFromIC" => [collect(row) for row in eachrow(green_coefficients)],
                    "charactersFromIC" => [[value_string(c, q) for c in row]
                                            for row in eachrow(character_coefficients)],
                    "charactersFromGreen" => [[value_string(c, q) for c in row]
                                               for row in eachrow(character_from_green)]))
end

function reply(socket, status::String, body::String;
               content_type="application/json; charset=utf-8", cache_status=nothing)
    write(socket, "HTTP/1.1 $status\r\nContent-Type: $content_type\r\n" *
                  "Content-Length: $(ncodeunits(body))\r\nCache-Control: no-store\r\n" *
                  "Connection: close\r\nX-Content-Type-Options: nosniff\r\n" *
                  (cache_status === nothing ? "" : "X-Result-Cache: $cache_status\r\n") * "\r\n")
    write(socket, body)
end

function handle(socket)
    try
        line = readline(socket)
        while !isempty(strip(readline(socket))) end
        m = match(r"^GET /api/compute\?group=(gl|sp|g2)&n=([0-9]+)&q=([0-9]+) HTTP/1\.[01]\r?$", line)
        if m !== nothing
            try
                body, source = cached_result(m.captures[1], parse(Int, m.captures[2]),
                                             parse(Int, m.captures[3]))
                reply(socket, "200 OK", body; cache_status=source)
            catch ex
                reply(socket, "400 Bad Request", JSON.json(Dict("error" => sprint(showerror, ex))))
            end
        elseif (m = match(r"^GET /api/full\?group=(gl|sp|g2)&n=([0-9]+)&q=([0-9]+) HTTP/1\.[01]\r?$", line)) !== nothing
            try
                n, q = parse(Int, m.captures[2]), parse(Int, m.captures[3])
                1 <= n <= 8 && 2 <= q <= 10000 ||
                    error("n または q が範囲外です")
                prime_power(q)
                body, source = full_table_result(m.captures[1], n, q)
                reply(socket, "200 OK", body; cache_status=source)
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

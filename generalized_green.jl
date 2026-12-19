#!/usr/bin/env julia
# Requires Julia >= 1.10 and Chevie.jl.
# Examples: julia generalized_green.jl gl 3 5
#           julia generalized_green.jl sp 2 5   # Sp_4(F_5)

using Chevie

# Chevie 0.1.14 uses a matrix × polynomial in ICCTable; Julia's generic
# matrix multiplication does not define scalar polynomial multiplication.
Base.:*(a::AbstractMatrix{<:Chevie.Pol}, b::Chevie.Pol) = a .* b
# The Chevie symbol code calls the two-argument allequal introduced after 1.10.
Base.allequal(f::Function, values::AbstractVector) = allequal(map(f, values))
Base.one(::Type{Chevie.CycPol}) = one(Chevie.CycPol{Int})

function prime_power(q::Int)
    q >= 2 || error("q must be a prime power >= 2")
    p = 2
    while p * p <= q && q % p != 0
        p += 1
    end
    p * p > q && return q
    t = q
    while t % p == 0
        t ÷= p
    end
    t == 1 || error("q=$q is not a prime power")
    return p
end

function print_table(x)
    # Chevie 0.1.14's pretty-printer converts every entry to CycPol,
    # including integers; that conversion is undefined for numeric tables.
    show(IOContext(stdout, :cycpol => false), MIME"text/plain"(), x)
    println()
end

function cuspidal_d(m)
    d = 0
    while d * (d + 1) ÷ 2 < m
        d += 1
    end
    d * (d + 1) ÷ 2 == m || error("Unexpected cuspidal Levi of rank $m")
    return d
end

function cusp_pair(kind, n, s)
    m = length(s[:levi])
    m == 0 && return "T (split maximal torus), C_L={1}, E_L=trivial"
    kind == "sp" || error("Only torus series expected in GL_n")
    d = cuspidal_d(m)
    blocks = join(2 .* collect(1:d), ",")
    signs = [isodd(d) == isodd(j) ? 1 : 0 for j in 1:d]
    return "L=Sp_$(2m) × GL_1^$(n-m), C_L=($blocks) in Sp_$(2m), " *
           "E_L=character $(signs) of A_L(v)=(Z/2)^$d (1=sign, 0=trivial)"
end

function print_springer(uc, kind, n)
    println("\n=== Generalized Springer correspondence ===")
    for (series_no, s) in enumerate(uc.springerseries)
        println("\nSeries $series_no: ", cusp_pair(kind, n, s))
        println("Levi simple-root indices: ", s[:levi])
        println("Relative Weyl group: ", s[:relgroup])
        irreps = charnames(s[:relgroup])
        length(irreps) == length(s[:locsys]) || error("Relative-Weyl/local-system mismatch")
        for (i, pair) in enumerate(s[:locsys])
            class_no, rho_no = pair
            cl = uc.classes[class_no]
            rhos = charnames(cl.Au)
            println("  ", irreps[i], "  ↔  (", cl.name, ", ", rhos[rho_no], ")")
        end
    end
    allpairs = Set((i, j) for (i, cl) in enumerate(uc.classes)
                   for j in eachindex(charnames(cl.Au)))
    assigned = [(p[1], p[2]) for s in uc.springerseries for p in s[:locsys]]
    length(assigned) == length(allpairs) && Set(assigned) == allpairs ||
        error("Springer series fail to cover every (class, local system) exactly once")
    println("\nCoverage: ", length(assigned), " / ", length(allpairs),
            " geometric-class/local-system pairs")
end

function main(args)
    if length(args) != 3
        println("Usage: julia generalized_green.jl gl|sp n q")
        println("gl n means GL_n(F_q); sp n means Sp_{2n}(F_q).")
        println("Examples: gl 3 5 / sp 2 5")
        length(args) == 1 && args[1] in ("-h", "--help") && return
        error("Expected three arguments")
    end
    kind = lowercase(args[1])
    kind in ("gl", "sp") || error("Group must be gl or sp")
    n = parse(Int, args[2]); n >= 1 || error("n must be >= 1")
    q = parse(Int, args[3]); p = prime_power(q)
    kind == "sp" && p == 2 && error("For Sp_{2n}, stage 1 requires odd q")
    group = kind == "gl" ? rootdatum(:gl, n) : rootdatum(:sp, 2n)
    uc = UnipotentClasses(group, p)

    println("Group: ", kind == "gl" ? "GL_$n" : "Sp_$(2n)", "(F_$q); char=$p")
    println("=== Geometric unipotent classes and local systems ===")
    print_table(uc)
    print_springer(uc, kind, n)

    qr = big(q)//1
    for index in eachindex(uc.springerseries)
        println("\n=== IC trace coefficients: series $index, polynomial in q ===")
        print_table(ICCTable(uc, index))
        println("=== IC trace coefficients: series $index, q=$q ===")
        print_table(ICCTable(uc, index; q=qr))
    end

    println("\n=== Normalized IC traces on rational unipotent classes ===")
    print_table(XTable(uc; classes=true))
    println("=== Normalized IC traces on rational unipotent classes, q=$q ===")
    print_table(XTable(uc; q=qr, classes=true))
    println("\n=== Generalized Green functions on rational unipotent classes ===")
    print_table(GreenTable(uc; classes=true))
    println("=== Generalized Green functions on rational unipotent classes, q=$q ===")
    print_table(GreenTable(uc; q=qr, classes=true))

    println("\n=== Unipotent irreducible character values on rational unipotent classes ===")
    print_table(UnipotentValues(uc; classes=true))
    println("=== Unipotent irreducible character values, q=$q ===")
    print_table(UnipotentValues(uc; q=qr, classes=true))
    println("Scope: unipotent irreducible characters; not the full character table.")
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end

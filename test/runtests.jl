include(joinpath(@__DIR__, "..", "web.jl"))

function table(data, key)
    only(filter(t -> t["key"] == key, data["tables"]))
end

gl = compute_data("gl", 3, 5)
@assert gl["coverage"] == 3 && length(gl["series"]) == 1
@assert table(gl, "characters")["values"] ==
        [["125", "0", "0"], ["30", "5", "0"], ["1", "1", "1"]]
@assert table(gl, "green")["values"][1] == ["186", "11", "1"]

gl_even = compute_data("gl", 3, 4)
@assert gl_even["characteristic"] == 2 && gl_even["coverage"] == 3

sp = compute_data("sp", 2, 5)
@assert sp["coverage"] == 7 && length(sp["series"]) == 2
@assert length(table(sp, "characters")["rows"]) == 6
@assert any(row -> row == ["0", "0", "625", "0", "0", "0", "0"],
            table(sp, "characters")["values"])

sp_other = compute_data("sp", 2, 3)
@assert sp_other["characteristic"] == 3 && sp_other["coverage"] == 7
println("GL_3(q=4,5), Sp_4(q=3,5): Springer coverage and selected table values OK")

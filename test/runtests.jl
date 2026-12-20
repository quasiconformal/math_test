include(joinpath(@__DIR__, "..", "web.jl"))

function table(data, key)
    only(filter(t -> t["key"] == key, data["tables"]))
end

gl = compute_data("gl", 3, 5)
@assert gl["coverage"] == 3 && length(gl["series"]) == 1
@assert table(gl, "characters")["values"] ==
        [["125", "0", "0"], ["30", "5", "0"], ["1", "1", "1"]]
@assert table(gl, "green")["values"][1] == ["186", "11", "1"]
@assert table(gl, "green")["formulas"][1] == ["q³+2q²+2q+1", "2q+1", "1"]
@assert table(gl, "green")["columns"] == ["u(1,1,1)", "u(2,1)", "u(3)"]
@assert gl["geometricClasses"][1]["componentClasses"] == ["a₁（単位元）"]
@assert gl["series"][1]["cuspidal"]["levi"] == "T（分裂極大トーラス）"
@assert length(gl["leviCandidates"]) == 3
@assert only(filter(c -> c["label"] == "GL₂ × GL₁", gl["leviCandidates"]))["hasCuspidalPair"] == false
@assert only(filter(c -> c["label"] == "T（GL₁³）", gl["leviCandidates"]))["seriesIndices"] == [1]
@assert size(gl["derivations"]["greenFromIC"]) == (3,)
@assert length(gl["derivations"]["charactersFromGreen"]) == 3
@assert length(gl["derivations"]["charactersFromGreen"][1]) == 3

gl_even = compute_data("gl", 3, 4)
@assert gl_even["characteristic"] == 2 && gl_even["coverage"] == 3

sp = compute_data("sp", 2, 5)
@assert sp["coverage"] == 7 && length(sp["series"]) == 2
@assert length(table(sp, "characters")["rows"]) == 6
@assert any(row -> row == ["0", "0", "625", "0", "0", "0", "0"],
            table(sp, "characters")["values"])
@assert length(table(sp, "green")["columns"]) == 7
@assert table(sp, "green")["formulas"][1][3] == "q⁴+2q³+2q²+2q+1"
@assert sp["series"][2]["cuspidal"]["levi"] == "Sp₂ × GL₁"
@assert length(sp["leviCandidates"]) == 4
@assert length(sp["derivations"]["greenFromIC"]) == 7
@assert all(c -> c == 0, sp["derivations"]["greenFromIC"][6][1:5])
# The nonprincipal Springer series exists, but has zero coefficient in
# the unipotent Lusztig series for Sp4.  Do not invent a contribution.
@assert all(row -> all(c -> c == "0", row[6:7]),
            sp["derivations"]["charactersFromGreen"])
@assert length(sp["derivations"]["charactersFromIC"]) == 6
@assert any(c -> any(r -> r["label"] == "符号" && r["values"] == ["1", "-1"],
                     c["localSystems"]), sp["geometricClasses"])
@assert all(t -> t["formulas"] !== nothing &&
                 length(t["formulas"]) == length(t["rows"]) &&
                 all(i -> length(t["formulas"][i]) == length(t["columns"]),
                     eachindex(t["rows"])), sp["tables"])

sp_other = compute_data("sp", 2, 3)
@assert sp_other["characteristic"] == 3 && sp_other["coverage"] == 7

# The derivation code uses each relative Weyl group; it has no Sp4 table.
sp6 = compute_data("sp", 3, 5)
@assert sp6["coverage"] > sp["coverage"] && length(sp6["series"]) > 1
@assert length(sp6["leviCandidates"]) == 7
@assert only(filter(c -> c["label"] == "Sp₄ × GL₁", sp6["leviCandidates"]))["hasCuspidalPair"] == false
@assert only(filter(c -> c["label"] == "Sp₆（G 自身）", sp6["leviCandidates"]))["seriesIndices"] == [3]
@assert sp6["series"][3]["cuspidal"]["levi"] == "Sp₆（G 自身）"
@assert length(sp6["derivations"]["greenFromIC"]) ==
        length(table(sp6, "green")["rows"])

g2 = compute_data("g2", 2, 7)
@assert g2["kind"] == "g2" && g2["group"] == "G₂(F_7)"
@assert length(g2["series"]) >= 2 && g2["coverage"] > 6
@assert length(g2["leviCandidates"]) == 4
@assert all(c -> !c["hasCuspidalPair"], g2["leviCandidates"][2:3])
@assert table(g2, "green")["columns"] == table(g2, "characters")["columns"]
@assert any(c -> c["componentGroup"] == "S₃", g2["geometricClasses"])

# Exercise the same local HTTP route used by the browser on each CI platform.
port = 18080
@async serve(port)
sleep(0.1)
function request(path)
    socket = connect(ip"127.0.0.1", port)
    try
        write(socket, "GET $path HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n")
        return read(socket, String)
    finally
        close(socket)
    end
end
@assert occursin("HTTP/1.1 200 OK", request("/"))
@assert occursin("セルの上段は変数 q の式", request("/"))
response = request("/api/compute?group=gl&n=2&q=3")
@assert startswith(response, "HTTP/1.1 200 OK")
payload = JSON.parse(split(response, "\r\n\r\n"; limit=2)[2])
@assert payload["coverage"] == 2
@assert haskey(payload, "derivations")
@assert length(payload["leviCandidates"]) == 2
@assert table(payload, "green")["formulas"][1][1] isa String
gl2green = table(compute_data("gl", 2, 5), "green")
@assert gl2green["columns"] == ["u(1,1)", "u(2)"]
gl2greenrows = Dict(gl2green["rows"][i] => gl2green["values"][i] for i in eachindex(gl2green["rows"]))
@assert gl2greenrows["Q[w=(1,1)]"] == ["6", "1"]
@assert gl2greenrows["Q[w=(2)]"] == ["-4", "1"]
repeated = request("/api/compute?group=gl&n=2&q=3")
@assert occursin("X-Result-Cache: memory\r\n", repeated)
@assert split(repeated, "\r\n\r\n"; limit=2)[2] == split(response, "\r\n\r\n"; limit=2)[2]
empty!(RESULT_CACHE)
from_disk = request("/api/compute?group=gl&n=2&q=3")
@assert occursin("X-Result-Cache: disk\r\n", from_disk)
@assert split(from_disk, "\r\n\r\n"; limit=2)[2] == split(response, "\r\n\r\n"; limit=2)[2]
@assert startswith(request("/api/compute?group=sp&n=2&q=4"), "HTTP/1.1 400 Bad Request")
@assert startswith(request("/api/compute?group=g2&n=2&q=5"), "HTTP/1.1 400 Bad Request")
full_response = request("/api/full?group=gl&n=2&q=5")
@assert startswith(full_response, "HTTP/1.1 200 OK")
full = JSON.parse(split(full_response, "\r\n\r\n"; limit=2)[2])
@assert full["available"] && length(full["rows"]) == length(full["columns"]) == 24
@assert sum(parse(BigInt, row["degree"])^2 for row in full["rows"]) == parse(BigInt, full["order"]) == 480
@assert full["rows"][1]["values"][1] == "1"
@assert full["rows"][5]["values"][1] == "5"
@assert full["rows"][5]["traces"][1] == ["6", "-4"]
@assert occursin("X-Result-Cache: memory", request("/api/full?group=gl&n=2&q=5"))
@assert JSON.parse(split(request("/api/full?group=gl&n=2&q=17"), "\r\n\r\n"; limit=2)[2])["available"] == false
println("GL_3(q=4,5), Sp_4(q=3,5), G₂(q=7): Springer and HTTP checks OK")

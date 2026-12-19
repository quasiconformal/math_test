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
response = request("/api/compute?group=gl&n=2&q=3")
@assert startswith(response, "HTTP/1.1 200 OK")
@assert JSON.parse(split(response, "\r\n\r\n"; limit=2)[2])["coverage"] == 2
@assert startswith(request("/api/compute?group=sp&n=2&q=4"), "HTTP/1.1 400 Bad Request")
println("GL_3(q=4,5), Sp_4(q=3,5): Springer and HTTP checks OK")

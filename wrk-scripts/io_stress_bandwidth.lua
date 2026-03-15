-- IO 压测脚本 - 高带宽 (1MB 顺序读)

wrk.method = "POST"
wrk.headers["Content-Type"] = "application/json"

request = function()
    local body = '{"block_size": 1048576, "count": 10, "mode": "seqread"}'
    return wrk.format("POST", "/api/stress/io", nil, body)
end

response = function(status, headers, body)
    if status ~= 200 then
        print("Error: " .. status .. " - " .. body)
    end
end

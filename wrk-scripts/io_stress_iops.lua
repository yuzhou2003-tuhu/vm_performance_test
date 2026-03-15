-- IO 压测脚本 - 高 IOPS (4KB 随机读)

wrk.method = "POST"
wrk.headers["Content-Type"] = "application/json"

request = function()
    local body = '{"block_size": 4096, "count": 100, "mode": "randread"}'
    return wrk.format("POST", "/api/stress/io", nil, body)
end

response = function(status, headers, body)
    if status ~= 200 then
        print("Error: " .. status .. " - " .. body)
    end
end

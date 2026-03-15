-- 计算压测脚本 - gzip 压缩

wrk.method = "POST"
wrk.headers["Content-Type"] = "application/json"

request = function()
    local body = '{"task": "compress", "iterations": 500}'
    return wrk.format("POST", "/api/stress/compute", nil, body)
end

response = function(status, headers, body)
    if status ~= 200 then
        print("Error: " .. status .. " - " .. body)
    end
end

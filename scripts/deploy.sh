#!/bin/bash
set -e

# 部署压测服务
# 用法: ./deploy.sh [frontend|backend|all]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

COMPONENT=${1:-all}

deploy_backend() {
    local HOST=$1
    echo "Deploying backend to $HOST..."
    
    # 上传代码
    rsync -avz --exclude '__pycache__' --exclude '*.pyc' --exclude 'venv' \
        "$PROJECT_ROOT/stress-server/" "root@$HOST:/opt/stress-server/"
    
    # 安装依赖并重启
    ssh "root@$HOST" << 'EOF'
        cd /opt/stress-server
        python3.11 -m venv venv 2>/dev/null || python3 -m venv venv
        ./venv/bin/pip install -q -r requirements.txt
        
        # 创建测试文件 (如果不存在)
        if [ ! -f /data/testfile ]; then
            mkdir -p /data
            dd if=/dev/zero of=/data/testfile bs=1M count=1024 conv=fdatasync
        fi
        
        # 重启服务
        systemctl restart stress-server || ./venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 2 &
        
        echo "Backend deployed successfully"
EOF
}

deploy_frontend() {
    local HOST=$1
    local BACKEND_IPS=$2
    echo "Deploying frontend to $HOST..."
    
    # 生成 nginx 配置
    local NGINX_CONF=$(mktemp)
    cat > "$NGINX_CONF" << EOF
upstream backend {
    $(for ip in $BACKEND_IPS; do echo "    server $ip:8000;"; done)
    keepalive 100;
}

server {
    listen 80;
    server_name _;
    
    access_log /var/log/nginx/stress-access.log;
    error_log /var/log/nginx/stress-error.log;
    
    location / {
        proxy_pass http://backend;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header Connection "";
        proxy_buffering off;
    }
    
    location /nginx_status {
        stub_status on;
        access_log off;
        allow 127.0.0.1;
        deny all;
    }
}
EOF
    
    # 上传配置
    scp "$NGINX_CONF" "root@$HOST:/etc/nginx/conf.d/stress-server.conf"
    rm "$NGINX_CONF"
    
    # 上传 wrk 脚本
    rsync -avz "$PROJECT_ROOT/wrk-scripts/" "root@$HOST:/opt/wrk-scripts/"
    
    # 重启 nginx
    ssh "root@$HOST" << 'EOF'
        rm -f /etc/nginx/conf.d/default.conf
        nginx -t && systemctl reload nginx
        echo "Frontend deployed successfully"
EOF
}

case $COMPONENT in
    backend)
        if [ -z "$2" ]; then
            echo "Usage: $0 backend <backend_host>"
            exit 1
        fi
        deploy_backend "$2"
        ;;
    frontend)
        if [ -z "$2" ] || [ -z "$3" ]; then
            echo "Usage: $0 frontend <frontend_host> <backend_ip1,backend_ip2>"
            exit 1
        fi
        deploy_frontend "$2" "${3//,/ }"
        ;;
    all)
        echo "Usage:"
        echo "  $0 backend <backend_host>"
        echo "  $0 frontend <frontend_host> <backend_ip1,backend_ip2>"
        ;;
    *)
        echo "Unknown component: $COMPONENT"
        exit 1
        ;;
esac

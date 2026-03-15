#!/bin/bash
set -e

# 清理压测服务
# 用法: ./cleanup.sh [frontend|backend|all] <host>

COMPONENT=${1:-all}
HOST=$2

if [ -z "$HOST" ]; then
    echo "Usage: $0 [frontend|backend|all] <host>"
    exit 1
fi

cleanup_backend() {
    echo "Cleaning up backend on $HOST..."
    
    ssh "root@$HOST" << 'EOF'
        # 停止服务
        systemctl stop stress-server 2>/dev/null || true
        pkill -f uvicorn 2>/dev/null || true
        
        # 删除文件
        rm -rf /opt/stress-server
        rm -f /data/testfile
        rm -f /etc/systemd/system/stress-server.service
        systemctl daemon-reload
        
        echo "Backend cleaned up"
EOF
}

cleanup_frontend() {
    echo "Cleaning up frontend on $HOST..."
    
    ssh "root@$HOST" << 'EOF'
        # 删除配置
        rm -f /etc/nginx/conf.d/stress-server.conf
        rm -rf /opt/wrk-scripts
        
        # 重载 nginx
        nginx -t && systemctl reload nginx 2>/dev/null || true
        
        echo "Frontend cleaned up"
EOF
}

case $COMPONENT in
    backend)
        cleanup_backend
        ;;
    frontend)
        cleanup_frontend
        ;;
    all)
        cleanup_backend
        cleanup_frontend
        ;;
    *)
        echo "Unknown component: $COMPONENT"
        exit 1
        ;;
esac

echo "Cleanup completed"

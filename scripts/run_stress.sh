#!/bin/bash
set -e

# 执行压测
# 用法: ./run_stress.sh <scenario> [options]

SCENARIO=${1:-help}
DURATION=${2:-60}
THREADS=${3:-4}
CONNECTIONS=${4:-100}
TARGET=${5:-http://127.0.0.1}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WRK_SCRIPTS="$(dirname "$SCRIPT_DIR")/wrk-scripts"

show_help() {
    cat << EOF
云环境性能压测脚本

用法: $0 <scenario> [duration] [threads] [connections] [target]

场景:
  io-iops          存储密集型 - 高 IOPS (4KB 随机读)
  io-bandwidth     存储密集型 - 高带宽 (1MB 顺序读)
  net-bandwidth    网络密集型 - 高带宽 (10MB payload)
  net-pps          网络密集型 - 高 PPS (1KB payload)
  compute-hash     计算密集型 - SHA256 哈希
  compute-compress 计算密集型 - gzip 压缩
  compute-prime    计算密集型 - 质数计算
  compute-matrix   计算密集型 - 矩阵乘法
  health           健康检查

参数:
  duration     压测持续时间 (秒), 默认 60
  threads      线程数, 默认 4
  connections  连接数, 默认 100
  target       目标地址, 默认 http://127.0.0.1

示例:
  $0 io-iops 60 4 100 http://10.0.0.1
  $0 net-bandwidth 120 8 200
  $0 compute-hash 60

EOF
}

run_wrk() {
    local URL=$1
    local LUA_SCRIPT=$2
    
    echo "========================================"
    echo "压测配置:"
    echo "  目标: $URL"
    echo "  持续: ${DURATION}s"
    echo "  线程: $THREADS"
    echo "  连接: $CONNECTIONS"
    echo "========================================"
    echo ""
    
    if [ -n "$LUA_SCRIPT" ] && [ -f "$WRK_SCRIPTS/$LUA_SCRIPT" ]; then
        wrk -t$THREADS -c$CONNECTIONS -d${DURATION}s -s "$WRK_SCRIPTS/$LUA_SCRIPT" "$URL"
    else
        wrk -t$THREADS -c$CONNECTIONS -d${DURATION}s "$URL"
    fi
}

case $SCENARIO in
    io-iops)
        echo "场景: 存储密集型 - 高 IOPS"
        run_wrk "$TARGET/api/stress/io" "io_stress_iops.lua"
        ;;
    io-bandwidth)
        echo "场景: 存储密集型 - 高带宽"
        run_wrk "$TARGET/api/stress/io" "io_stress_bandwidth.lua"
        ;;
    net-bandwidth)
        echo "场景: 网络密集型 - 高带宽 (10MB)"
        run_wrk "$TARGET/api/stress/network?size=10485760"
        ;;
    net-pps)
        echo "场景: 网络密集型 - 高 PPS (1KB)"
        run_wrk "$TARGET/api/stress/network?size=1024"
        ;;
    compute-hash)
        echo "场景: 计算密集型 - SHA256"
        run_wrk "$TARGET/api/stress/compute" "compute_hash.lua"
        ;;
    compute-compress)
        echo "场景: 计算密集型 - gzip"
        run_wrk "$TARGET/api/stress/compute" "compute_compress.lua"
        ;;
    compute-prime)
        echo "场景: 计算密集型 - 质数计算"
        run_wrk "$TARGET/api/stress/compute" "compute_prime.lua"
        ;;
    compute-matrix)
        echo "场景: 计算密集型 - 矩阵乘法"
        run_wrk "$TARGET/api/stress/compute" "compute_matrix.lua"
        ;;
    health)
        echo "场景: 健康检查"
        run_wrk "$TARGET/api/health"
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo "未知场景: $SCENARIO"
        echo ""
        show_help
        exit 1
        ;;
esac

#!/bin/sh
cd "$(dirname "$0")"
rm -f /tmp/ds4.lock

# ===== 默认配置，可按需修改 =====
CTX=${DS4_CTX:-4096}           # 上下文大小（令牌数）
PORT=${DS4_PORT:-8080}         # 监听端口
CACHE=${DS4_CACHE:-24GB}       # SSD 缓存专家大小
POWER=${DS4_POWER:-100}        # GPU 负载百分比 1-100
# ================================

# 支持命令行覆盖：./start.sh --ctx 8192 --port 8081
while [ $# -gt 0 ]; do
    case "$1" in
        --ctx)  CTX=$2;  shift 2 ;;
        --port) PORT=$2; shift 2 ;;
        --cache) CACHE=$2; shift 2 ;;
        --power) POWER=$2; shift 2 ;;
        *) echo "Unknown: $1"; exit 1 ;;
    esac
done

PID_FILE="/tmp/ds4-server.pid"
if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
    echo "Server already running (PID $(cat "$PID_FILE")). Run ./stop.sh first."
    exit 1
fi

nohup ./ds4-server \
  --ctx "$CTX" \
  --port "$PORT" \
  --ssd-streaming \
  --ssd-streaming-cache-experts "$CACHE" \
  --power "$POWER" \
  > /tmp/ds4-server.log 2>&1 &

echo $! > "$PID_FILE"
echo "ds4-server started (PID $!)"
echo "  Context: $CTX  |  Port: $PORT  |  Cache: $CACHE  |  Power: $POWER"
echo "  Log: /tmp/ds4-server.log"
echo "  API: http://localhost:$PORT/v1"

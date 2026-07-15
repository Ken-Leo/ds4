#!/bin/sh
cd "$(dirname "$0")"

show_help() {
    cat << EOF
Usage: ./start.sh [OPTIONS]

Start ds4-server in daemon mode (background, no terminal occupation).

Options:
  --ctx N       Context window size in tokens.       (default: 4096, env: DS4_CTX)
  --port N      HTTP API port.                       (default: 8080, env: DS4_PORT)
  --cache N     SSD streaming expert cache budget.   (default: 24GB, env: DS4_CACHE)
  --power N     GPU duty cycle percentage (1-100).   (default: 100,  env: DS4_POWER)
  --help        Show this help message.

Environment variables:
  DS4_CTX, DS4_PORT, DS4_CACHE, DS4_POWER

Examples:
  ./start.sh                          # default: 4096 ctx, port 8080
  ./start.sh --ctx 8192 --port 8081   # custom context and port
  DS4_CTX=16384 ./start.sh            # via environment variable

Stop the server:
  ./stop.sh

Monitor logs:
  tail -f /tmp/ds4-server.log
EOF
    exit 0
}

# ===== Defaults =====
CTX=${DS4_CTX:-4096}
PORT=${DS4_PORT:-8080}
CACHE=${DS4_CACHE:-24GB}
POWER=${DS4_POWER:-100}

# Parse arguments
while [ $# -gt 0 ]; do
    case "$1" in
        --help|-h) show_help ;;
        --ctx)   CTX=$2;   shift 2 ;;
        --port)  PORT=$2;  shift 2 ;;
        --cache) CACHE=$2; shift 2 ;;
        --power) POWER=$2; shift 2 ;;
        *) echo "Unknown: $1. Use --help for usage."; exit 1 ;;
    esac
done

# Lock cleanup
rm -f /tmp/ds4.lock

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

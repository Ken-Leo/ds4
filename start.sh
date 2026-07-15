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

LOG_FILE="/tmp/ds4-server.log"
PID_FILE="/tmp/ds4-server.pid"

# Lock cleanup
rm -f /tmp/ds4.lock

if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
    echo "Server already running (PID $(cat "$PID_FILE")). Run ./stop.sh first."
    exit 1
fi

# Clear old log
: > "$LOG_FILE"

echo "============================================"
echo "  DwarfStar - DeepSeek V4 Flash Server"
echo "============================================"
echo ""

# Launch server
nohup ./ds4-server \
  --ctx "$CTX" \
  --port "$PORT" \
  --ssd-streaming \
  --ssd-streaming-cache-experts "$CACHE" \
  --power "$POWER" \
  > "$LOG_FILE" 2>&1 &

SERVER_PID=$!
echo "$SERVER_PID" > "$PID_FILE"

echo "Starting server (PID $SERVER_PID)..."
echo ""

# Wait for "listening on" or timeout (60s)
WAIT_SEC=0
MAX_WAIT=60
while [ $WAIT_SEC -lt $MAX_WAIT ]; do
    if grep -q "listening on" "$LOG_FILE" 2>/dev/null; then
        echo "  ✅ Server is ready!"
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "  Deployment Result"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "  PID:      $SERVER_PID"
        echo "  Context:  $CTX tokens"
        echo "  Port:     $PORT"
        echo "  Cache:    $CACHE"
        echo "  Power:    $POWER%"
        echo "  Log:      $LOG_FILE"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "  API Endpoint:"
        echo "    http://localhost:$PORT/v1"
        echo ""
        echo "  Test with curl:"
        echo "    curl http://localhost:$PORT/v1/chat/completions \\"
        echo "      -H \"Content-Type: application/json\" \\"
        echo "      -d '{\"model\":\"deepseek\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}],\"max_tokens\":50}'"
        echo ""
        echo "  Stop server:  ./stop.sh"
        echo "  View logs:    tail -f $LOG_FILE"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        exit 0
    fi
    sleep 1
    WAIT_SEC=$((WAIT_SEC + 1))
done

# Timeout — server didn't start in time
echo "  ⚠️  Server started but not ready yet (timeout after ${MAX_WAIT}s)."
echo "     Check the log for details:"
echo "     tail -f $LOG_FILE"
echo ""
echo "  Last log lines:"
tail -5 "$LOG_FILE" 2>/dev/null
exit 1

#!/bin/sh
cd "$(dirname "$0")"
rm -f /tmp/ds4.lock

PID_FILE="/tmp/ds4-server.pid"
if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
    echo "Server is already running (PID $(cat "$PID_FILE"))"
    exit 1
fi

nohup ./ds4-server \
  --ctx 4096 \
  --port 8080 \
  --ssd-streaming \
  --ssd-streaming-cache-experts 24GB \
  > /tmp/ds4-server.log 2>&1 &

echo $! > "$PID_FILE"
echo "ds4-server started (PID $!)"
echo "Log: /tmp/ds4-server.log"
echo "API: http://localhost:8080/v1"

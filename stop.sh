#!/bin/sh
PID_FILE="/tmp/ds4-server.pid"
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    kill $PID 2>/dev/null && echo "Stopped ds4-server (PID $PID)"
    rm -f "$PID_FILE"
else
    pkill ds4-server 2>/dev/null && echo "Stopped ds4-server" || echo "No ds4-server running"
fi
rm -f /tmp/ds4.lock

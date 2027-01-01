#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
PORT="${PHASE3_PORT:-9082}"
godot --headless --path . res://scenes/server.tscn -- "port=${PORT}" > /tmp/phase3-server.log 2>&1 &
server_pid=$!
cleanup() { kill "$server_pid" >/dev/null 2>&1 || true; }
trap cleanup EXIT
for _ in $(seq 1 80); do
  if curl -fsS "http://127.0.0.1:${PORT}/health" 2>/dev/null | grep -q ok; then
    break
  fi
  sleep 0.25
done
curl -fsS "http://127.0.0.1:${PORT}/health" | grep -q ok

godot --headless --path . --script res://tests/phase3_client.gd -- role=host nick=Хост "url=ws://127.0.0.1:${PORT}" > /tmp/phase3-host.log 2>&1 &
host_pid=$!
sleep 0.4
for nick in Гость1 Гость2 КикМи; do
  role=guest
  if [[ "$nick" == "КикМи" ]]; then
    role=kick
  fi
  godot --headless --path . --script res://tests/phase3_client.gd -- "role=${role}" "nick=${nick}" "url=ws://127.0.0.1:${PORT}" > "/tmp/phase3-${nick}.log" 2>&1 &
done
wait "$host_pid"
grep -q 'PHASE3_CLIENT_OK host' /tmp/phase3-host.log
grep -q 'PHASE3_CLIENT_OK guest' /tmp/phase3-Гость1.log
grep -q 'PHASE3_KICKED_OK' /tmp/phase3-КикМи.log
echo "PHASE3_MULTIPLAYER_OK"

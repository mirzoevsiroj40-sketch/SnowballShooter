#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
PORT="${PHASE2_PORT:-9080}"
server_pid=""
start_server() {
  godot --headless --path . res://scenes/server.tscn -- "port=${PORT}" > /tmp/phase2-server.log 2>&1 &
  server_pid=$!
  for _ in $(seq 1 80); do
    if curl -fsS "http://127.0.0.1:${PORT}/health" 2>/dev/null | grep -q ok; then
      return 0
    fi
    sleep 0.25
  done
  echo "server did not start"
  cat /tmp/phase2-server.log
  return 1
}
stop_server() {
  if [[ -n "$server_pid" ]]; then
    kill "$server_pid" >/dev/null 2>&1 || true
    wait "$server_pid" >/dev/null 2>&1 || true
    server_pid=""
  fi
}
cleanup() { stop_server; }
trap cleanup EXIT
start_server
curl -fsS "http://127.0.0.1:${PORT}/health" | grep -q ok

godot --headless --path . --script res://tests/phase2_client.gd -- role=host nick=Хост "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-host.log 2>&1 &
host_pid=$!
sleep 0.6
godot --headless --path . --script res://tests/phase2_client.gd -- role=guest nick=Гость "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-guest.log 2>&1 &
guest_pid=$!
wait "$host_pid"
wait "$guest_pid"
grep -q 'PHASE2_CLIENT_OK' /tmp/phase2-host.log
grep -q 'PHASE2_CLIENT_OK' /tmp/phase2-guest.log
grep -q 'PHASE2_SCORE' /tmp/phase2-host.log
echo "PHASE2_MATCH_OK"
stop_server
start_server

godot --headless --path . --script res://tests/phase2_client.gd -- role=codehost nick=КодХост "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-codehost.log 2>&1 &
code_pid=$!
code=""
for _ in $(seq 1 40); do
  if grep -q 'PHASE2_CODE ' /tmp/phase2-codehost.log; then
    code=$(grep 'PHASE2_CODE ' /tmp/phase2-codehost.log | tail -1 | awk '{print $2}')
    break
  fi
  sleep 0.25
done
test -n "$code"
godot --headless --path . --script res://tests/phase2_client.gd -- role=codeguest nick=КодГость "code=${code}" "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-codeguest.log 2>&1
wait "$code_pid" || true
grep -q 'PHASE2_CODE_JOIN_OK' /tmp/phase2-codeguest.log
echo "PHASE2_CODE_OK"
stop_server
start_server

godot --headless --path . --script res://tests/phase2_client.gd -- role=host nick=ЛагХост latency=150 loss=2 "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-lag-host.log 2>&1 &
lag_host=$!
sleep 0.6
godot --headless --path . --script res://tests/phase2_client.gd -- role=guest nick=ЛагГость latency=150 loss=2 "url=ws://127.0.0.1:${PORT}" > /tmp/phase2-lag-guest.log 2>&1 &
lag_guest=$!
wait "$lag_host"
wait "$lag_guest"
grep -q 'PHASE2_CLIENT_OK' /tmp/phase2-lag-host.log
grep -q 'PHASE2_SCORE' /tmp/phase2-lag-host.log
echo "PHASE2_LAG_OK"

godot --headless --path . --script res://tests/phase2_lan_test.gd > /tmp/phase2-lan.log 2>&1
grep -q 'PHASE2_LAN_OK' /tmp/phase2-lan.log

godot --headless --path . --script res://tests/phase2_lan_match.gd -- role=host > /tmp/phase2-lan-host.log 2>&1 &
lan_host=$!
sleep 0.5
godot --headless --path . --script res://tests/phase2_lan_match.gd -- role=guest > /tmp/phase2-lan-guest.log 2>&1
wait "$lan_host"
grep -q 'PHASE2_LAN_MATCH_OK' /tmp/phase2-lan-host.log
grep -q 'PHASE2_LAN_MATCH_OK' /tmp/phase2-lan-guest.log
echo "PHASE2_LAN_MATCH_OK"
echo "PHASE2_MULTIPLAYER_OK"

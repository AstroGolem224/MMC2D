#!/usr/bin/env bash
# Headless RunState-Sync-Smoke (M4-D.1): Host broadcastet RunManager-State an Client.
# Host setzt enemy_hp_multiplier=2.5, startet Session (broadcastet via _rpc_sync_run_state).
# Prueft: Host (call_local) + Client haben cached enemy_hp_multiplier ~= 2.5.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/runstate_sync_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/runstate_sync_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -3 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -3 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "RUNSTATE-SYNC-SMOKE: PASS"; exit 0; fi
echo "RUNSTATE-SYNC-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

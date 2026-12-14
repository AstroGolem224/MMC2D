#!/usr/bin/env bash
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"; cd "$PROJ" || exit 2
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/disconnect_host_harness.tscn >"$H" 2>&1 & HP=$!; sleep 0.5
godot --headless --path . res://tests/coop/integration/disconnect_client_harness.tscn >"$C" 2>&1 & CP=$!
wait "$CP"; CRC=$?; wait "$HP"; HRC=$?
echo "--- HOST ---"; grep -E "HOST_" "$H" || tail -6 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -6 "$C"
rm -f "$H" "$C"
[ "$HRC" = "0" ] && [ "$CRC" = "0" ] && { echo "DISCONNECT-SMOKE: PASS"; exit 0; }
echo "DISCONNECT-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

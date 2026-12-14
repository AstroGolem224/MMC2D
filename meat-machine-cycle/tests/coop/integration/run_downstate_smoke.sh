#!/usr/bin/env bash
# Headless Down-State-Koop-Smoke (Phase 3.2): Host tötet Spieler 1 → Run läuft weiter
# (einer down), tötet Spieler 2 → alle down → Run endet (death_screen auf beiden Peers).
# Port 9094.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/downstate_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/downstate_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -10 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -10 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "DOWNSTATE-SMOKE: PASS"; exit 0; fi
echo "DOWNSTATE-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

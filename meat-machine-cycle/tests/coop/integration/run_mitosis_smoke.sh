#!/usr/bin/env bash
# Headless Mitose-Klon-Koop-Smoke (Phase 3.4): Host forciert Reorg-Boss-Split, Client muss
# den replizierten Klon sehen (>=2 Reorg-Bosse). Port 9096.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/mitosis_host_harness.tscn >"$H" 2>&1 &
HP=$!; sleep 0.5
godot --headless --path . res://tests/coop/integration/mitosis_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -8 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -8 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "MITOSIS-SMOKE: PASS"; exit 0; fi
echo "MITOSIS-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

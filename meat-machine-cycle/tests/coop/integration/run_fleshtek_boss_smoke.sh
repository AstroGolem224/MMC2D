#!/usr/bin/env bash
# Headless FleshTek-Boss-Replikations-Smoke (Phase 2 Fan-out-Validierung): Host triggert
# die erste Boss-Welle (_advance_boss_wave), Client muss den replizierten Boss sehen.
# Validiert den Boss-Pfad auf einem strukturell divergenten Biom. Port 9091.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/fleshtek_boss_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/fleshtek_boss_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -8 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -8 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "FLESHTEK-BOSS-SMOKE: PASS"; exit 0; fi
echo "FLESHTEK-BOSS-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

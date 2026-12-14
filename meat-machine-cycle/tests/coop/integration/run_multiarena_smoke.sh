#!/usr/bin/env bash
# Headless Multi-Arena-Koop-Smoke (Phase 3.1): Host lädt Biom A (Office), triggert
# _coop_advance_to_next_biome (Snapshot + advance_arena + host_start_session(next));
# beide Peers laden synchron Biom B, Player_1 (Restore-Ziel) vorhanden, Snapshot lief.
# Port 9093.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/multiarena_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/multiarena_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -8 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -8 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "MULTIARENA-SMOKE: PASS"; exit 0; fi
echo "MULTIARENA-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

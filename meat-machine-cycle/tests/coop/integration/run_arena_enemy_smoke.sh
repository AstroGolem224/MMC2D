#!/usr/bin/env bash
# Headless Arena-Enemy-Smoke (M4-D.3): Host + Client, Spawn-RPC-Replikation.
# Prueft: Client sieht replizierten Gegner (Enemy_<n>) nach Wellen-Spawn.
# Port 9089 (kein Konflikt mit anderen Smokes).
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/arena_enemy_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/arena_enemy_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -5 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -5 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "ARENA-ENEMY-SMOKE: PASS"; exit 0; fi
echo "ARENA-ENEMY-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

#!/usr/bin/env bash
# Headless Progression-LevelUp-Smoke (M4-C.2): Host + Client.
# Host: wartet auf Client, startet Spielwiese, gibt Client-Spieler 99999 XP -> Level-Up.
# Client: empfaengt coop_upgrade_offered, ruft coop_pick_upgrade(ids[0]) auf.
# Host prueft: client_player.coop_upgrades.collected_count > 0 AND host_player.collected_count == 0.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/progression_levelup_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/progression_levelup_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "PROGRESSION-LEVELUP_" "$H" || tail -5 "$H"
echo "--- CLIENT ---"; grep -E "PROGRESSION-LEVELUP_CLIENT_" "$C" || tail -5 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "PROGRESSION-LEVELUP-SMOKE: PASS"; exit 0; fi
echo "PROGRESSION-LEVELUP-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

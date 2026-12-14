#!/usr/bin/env bash
# Headless Per-Peer-Charakter-Koop-Smoke (Phase 3.3): Host wählt dr_fleisch, Client null;
# Host startet die Kampagne; beide Peers laden arena[0] mit den richtigen Charakter-Szenen
# pro Spieler (Player_1=dr_fleisch, Player_<client>=null). Port 9095.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/character_select_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/character_select_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -10 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -10 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "CHARSELECT-SMOKE: PASS"; exit 0; fi
echo "CHARSELECT-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

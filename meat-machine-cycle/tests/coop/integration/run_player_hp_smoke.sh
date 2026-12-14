#!/usr/bin/env bash
# Headless Spieler-HP-Replikations-Smoke (M5): Host fuegt dem Client-Spieler Schaden zu,
# Client muss den HP-Abfall auf seinem Replikat sehen (host->client-Sync). Port 9097.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/player_hp_host_harness.tscn >"$H" 2>&1 &
HP=$!; sleep 0.5
godot --headless --path . res://tests/coop/integration/player_hp_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -8 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -8 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "PLAYER-HP-SMOKE: PASS"; exit 0; fi
echo "PLAYER-HP-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

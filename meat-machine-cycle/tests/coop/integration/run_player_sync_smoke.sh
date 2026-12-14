#!/usr/bin/env bash
# Headless Player-Sync-Smoke: Host + Client laden die Koop-Spielwiese, der Host
# bewegt Player_1, der Client prüft die Positions-Replikation per Synchronizer.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/player_sync_host_harness.tscn >"$H" 2>&1 &
HP=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/player_sync_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -3 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -3 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "PLAYER-SYNC-SMOKE: PASS"; exit 0; fi
echo "PLAYER-SYNC-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

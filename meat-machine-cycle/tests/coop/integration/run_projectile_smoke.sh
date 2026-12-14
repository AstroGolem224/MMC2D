#!/usr/bin/env bash
# Headless Projektil-Sichtbarkeits-Smoke (M5): Host feuert host-autoritativ, Client muss die
# replizierte visuelle Projektil-Kopie sehen. Port 9098.
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"; C="$(mktemp)"
godot --headless --path . res://tests/coop/integration/projectile_host_harness.tscn >"$H" 2>&1 &
HP=$!; sleep 0.5
godot --headless --path . res://tests/coop/integration/projectile_client_harness.tscn >"$C" 2>&1 &
CP=$!
wait "$CP"; CRC=$?
wait "$HP"; HRC=$?
echo "--- HOST ---";   grep -E "HOST_"   "$H" || tail -8 "$H"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$C" || tail -8 "$C"
rm -f "$H" "$C"
if [ "$HRC" = "0" ] && [ "$CRC" = "0" ]; then echo "PROJECTILE-SMOKE: PASS"; exit 0; fi
echo "PROJECTILE-SMOKE: FAIL (host=$HRC client=$CRC)"; exit 1

#!/usr/bin/env bash
# Headless Arena-Overlay-Smoke (M4-D.4): Solo-Host, Level-Up-Overlay Koop-Verdrahtung.
# Prueft: UpgradeSelection.visible==true + _choices>0 nach gain_xp(99999) im Koop-Modus.
# Port 9090 (kein Konflikt mit anderen Smokes).
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
H="$(mktemp)"
godot --headless --path . res://tests/coop/integration/arena_overlay_host_harness.tscn >"$H" 2>&1
HRC=$?
echo "--- HOST ---"
grep -E "HOST_" "$H" || tail -5 "$H"
rm -f "$H"
if [ "$HRC" = "0" ]; then echo "ARENA-OVERLAY-SMOKE: PASS"; exit 0; fi
echo "ARENA-OVERLAY-SMOKE: FAIL (host=$HRC)"; exit 1

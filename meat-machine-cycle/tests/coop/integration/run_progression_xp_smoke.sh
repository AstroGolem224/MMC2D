#!/usr/bin/env bash
# Headless Progression-XP-Smoke (M4-A.3): Single-Process — kein echter Client nötig.
# Prueft: XP-Gem eingesammelt von Spieler A -> A.xp > 0, B.xp == 0 (unabhaengige XP-Konten).
set -u
PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }
godot --headless --import --path . >/dev/null 2>&1
LOG="$(mktemp)"
godot --headless --path . res://tests/coop/integration/progression_xp_host_harness.tscn >"$LOG" 2>&1
RC=$?
echo "--- PROGRESSION-XP ---"
grep -E "PROGRESSION-XP_" "$LOG" || tail -5 "$LOG"
rm -f "$LOG"
if [ "$RC" = "0" ]; then echo "PROGRESSION-XP-TEST: PASS"; exit 0; fi
echo "PROGRESSION-XP-TEST: FAIL (exit=$RC)"; exit 1

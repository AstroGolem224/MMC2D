#!/usr/bin/env bash
# Headless Signaling-Smoke: SignalingClient-Roundtrip über LIVE Supabase (Koop-Internet P1).
# Client->Host 'hello' + Host->Client 'offer' müssen per REST-Poll bei der Gegenseite ankommen.
# Braucht gitignored res://coop_net_config.cfg (Supabase URL + anon-Key). Fehlt sie -> SKIP.
#
#   bash tests/coop/integration/run_signaling_smoke.sh
#
# Exit 0 = PASS oder SKIP, 1 = FAIL, 2 = Setup-Fehler.
set -u

PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }

# --import aktualisiert den Global-Class-Cache (class_name SignalingClient).
godot --headless --import --path . >/dev/null 2>&1

LOG="$(mktemp)"
timeout 60 godot --headless --path . res://tests/coop/integration/signaling_roundtrip_harness.tscn >"$LOG" 2>&1

if grep -q 'SIGNALING_PASS' "$LOG"; then
	grep 'SIGNALING_' "$LOG"; rm -f "$LOG"; exit 0
fi
if grep -q 'SIGNALING_SKIP' "$LOG"; then
	echo "SKIP: keine Supabase-Config (res://coop_net_config.cfg)"; rm -f "$LOG"; exit 0
fi
echo "FAIL:"; grep -E 'SIGNALING_|ERROR|Parse Error' "$LOG"; rm -f "$LOG"; exit 1

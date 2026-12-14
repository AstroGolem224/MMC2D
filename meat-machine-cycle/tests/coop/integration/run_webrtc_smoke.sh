#!/usr/bin/env bash
# Headless WebRTC-Internet-Smoke für den Koop-CoopManager.
# Startet zwei godot-Prozesse (Host + Client), die sich über WebRTC-P2P verbinden —
# Signaling läuft über LIVE Supabase (gitignored res://coop_net_config.cfg).
# Auf einer Maschine verbinden sich beide über lokale ICE-Candidates (kein STUN nötig).
# Prüft: Verbindung steht, Host registriert den Peer (player_count==2).
#
#   bash tests/coop/integration/run_webrtc_smoke.sh
#
# Exit 0 = grün (oder SKIP ohne Config), 1 = Verbindung fehlgeschlagen, 2 = Setup-Fehler.
set -u

PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }

# Eindeutiger Raum pro Lauf (keine Kollision mit Altzeilen in Supabase).
export MMC_COOP_ROOM="wrtc_$(date +%s)_$$"

# Fresh-Clone: gdextension + class-cache registrieren (extension_list.cfg fehlt sonst).
if [ ! -f .godot/extension_list.cfg ]; then
	godot --headless --editor --quit --path . >/dev/null 2>&1
fi
godot --headless --import --path . >/dev/null 2>&1

HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"

godot --headless --path . res://tests/coop/integration/webrtc_host_harness.tscn >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/webrtc_client_harness.tscn >"$CLIENT_LOG" 2>&1 &
CLIENT_PID=$!

wait $HOST_PID; HOST_RC=$?
wait $CLIENT_PID; CLIENT_RC=$?

echo "── HOST ──"; grep -E 'WEBRTC_' "$HOST_LOG" || cat "$HOST_LOG"
echo "── CLIENT ──"; grep -E 'WEBRTC_' "$CLIENT_LOG" || cat "$CLIENT_LOG"
rm -f "$HOST_LOG" "$CLIENT_LOG"

if [ "$HOST_RC" -eq 0 ] && [ "$CLIENT_RC" -eq 0 ]; then
	echo "RESULT: PASS (host_rc=$HOST_RC client_rc=$CLIENT_RC)"
	exit 0
fi
echo "RESULT: FAIL (host_rc=$HOST_RC client_rc=$CLIENT_RC)"
exit 1

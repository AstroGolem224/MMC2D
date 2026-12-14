#!/usr/bin/env bash
# Headless ENet-Integrations-Smoke für den Koop-CoopManager.
# Startet zwei godot-Prozesse (Host + Client über 127.0.0.1) und prüft, dass die
# Verbindung steht und der Host beide Peers registriert (player_count==2).
# Verifiziert die ENet-Schicht real (über die reinen Logik-Unit-Tests hinaus),
# headless und ohne GUI. Wiederverwendbar für alle Koop-Meilensteine.
#
#   bash tests/coop/integration/run_enet_smoke.sh
#
# Exit 0 = grün, 1 = Verbindung/Registrierung fehlgeschlagen, 2 = Setup-Fehler.
set -u

PROJ="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$PROJ" || { echo "Projekt-Root nicht gefunden"; exit 2; }

godot --headless --import --path . >/dev/null 2>&1

HOST_LOG="$(mktemp)"
CLIENT_LOG="$(mktemp)"

godot --headless --path . res://tests/coop/integration/enet_host_harness.tscn >"$HOST_LOG" 2>&1 &
HOST_PID=$!
sleep 0.5
godot --headless --path . res://tests/coop/integration/enet_client_harness.tscn >"$CLIENT_LOG" 2>&1 &
CLIENT_PID=$!

wait "$CLIENT_PID"; CLIENT_RC=$?
wait "$HOST_PID"; HOST_RC=$?

echo "--- HOST ---";   grep -E "HOST_"   "$HOST_LOG"   || tail -3 "$HOST_LOG"
echo "--- CLIENT ---"; grep -E "CLIENT_" "$CLIENT_LOG" || tail -3 "$CLIENT_LOG"
rm -f "$HOST_LOG" "$CLIENT_LOG"

if [ "$HOST_RC" = "0" ] && [ "$CLIENT_RC" = "0" ]; then
	echo "ENET-SMOKE: PASS"
	exit 0
fi
echo "ENET-SMOKE: FAIL (host_rc=$HOST_RC client_rc=$CLIENT_RC)"
exit 1

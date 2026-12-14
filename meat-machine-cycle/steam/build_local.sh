#!/usr/bin/env bash
# build_local.sh — Meat Machine Cycle lokaler Build + optionaler SteamPipe Upload
# Aufruf:
#   ./steam/build_local.sh              → nur exportieren
#   ./steam/build_local.sh --upload     → exportieren + Steam Upload (staging branch)
#   ./steam/build_local.sh --upload --live  → exportieren + Steam Upload (default/public)
# Optional: BUILD_CODENAME=xp_depth ./steam/build_local.sh  → Archivname mit Codename

set -euo pipefail
cd "$(dirname "$0")/.."   # Immer vom Projekt-Root ausführen

# ─── Konfiguration ──────────────────────────────────────────────────────────────
GAME_NAME="MeatMachineCycle"
GODOT_CMD="${GODOT_CMD:-godot}"   # Override via env: GODOT_CMD=/path/to/godot4
STEAMCMD_CMD="${STEAMCMD_CMD:-steamcmd}"
STEAM_USERNAME="${STEAM_USERNAME:-}"

UPLOAD=false
SET_LIVE=""
for arg in "$@"; do
  case "$arg" in
    --upload) UPLOAD=true ;;
    --live)   SET_LIVE="default" ;;
  esac
done

# ─── Preflight: gitignorierte Supabase-Configs ──────────────────────────────────
# coop_net_config.cfg (Internet-Koop) und bug_backend.cfg (In-Game-Bugreport) sind
# gitignored (Zugangsdaten), werden aber via export_presets.cfg include_filter ins
# PCK gepackt. Fehlen sie (frischer Clone/CI), exportiert Godot kommentarlos ohne
# sie und das jeweilige Feature ist im Build tot.
#
# Existenz reicht nicht: die Vorlagen haben leere Werte. Wer nur kopiert und das
# Ausfuellen vergisst, exportiert leere Zugangsdaten — genau der Ausfall, den der
# Check verhindern soll.
check_supabase_cfg() {
  cfg="$1"; feature="$2"
  if [ ! -f "$cfg" ]; then
    echo "[MMC Build] FEHLER: $cfg fehlt — der Build haette kein(en) $feature."
    echo "  cp ${cfg%.cfg}.example.cfg $cfg  und Supabase-Werte eintragen."
    exit 1
  fi
  cfg_value() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\?\([^\"]*\)\"\?[[:space:]]*$/\1/p" "$cfg" | head -n1; }
  CFG_URL="$(cfg_value url)"
  CFG_KEY="$(cfg_value anon_key)"
  if [ -z "$CFG_URL" ] || [ -z "$CFG_KEY" ]; then
    echo "[MMC Build] FEHLER: $cfg hat leere Werte (url / anon_key)."
    echo "  Supabase-Projekt -> Settings -> API, Werte eintragen."
    exit 1
  fi
  case "$CFG_URL" in
    https://*) ;;
    *) echo "[MMC Build] FEHLER: $cfg url=\"$CFG_URL\" ist keine https-URL."; exit 1 ;;
  esac
}
check_supabase_cfg "coop_net_config.cfg" "Internet-Koop"
check_supabase_cfg "bug_backend.cfg" "In-Game-Bugreport"

# ─── Preflight: Steam-VDF vor dem Export pruefen ────────────────────────────────
# Sonst scheitert --upload erst nach ~15 min Export am Platzhalter im VDF.
VDF="steam/app_build.vdf"
if [ "$UPLOAD" = "true" ]; then
  if [ -z "$STEAM_USERNAME" ]; then
    echo "[MMC Build] FEHLER: STEAM_USERNAME nicht gesetzt."
    echo "  Aufruf: STEAM_USERNAME=deinName ./steam/build_local.sh --upload"
    exit 1
  fi
  if grep -qE '"(XXXXXXX|YYYYYYY|ZZZZZZZ)"' "$VDF"; then
    echo "[MMC Build] FEHLER: $VDF enthaelt noch Platzhalter (AppID/Depot-IDs)."
    echo "  Steamworks-Dashboard -> App Admin: AppID, Windows-Depot (AppID+1), Linux-Depot (AppID+2) eintragen."
    exit 1
  fi
fi

# ─── Versionierte Build-Namen ───────────────────────────────────────────────────
# Der Export schreibt den versionierten Namen (Archiv) und verlinkt ihn hart auf
# den unversionierten Depot-Namen aus app_build.vdf. Damit zeigt das VDF immer auf
# den zuletzt gebauten Stand statt auf eine alte Datei gleichen Namens.
VERSION="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
if [ -z "$VERSION" ]; then
  echo "[MMC Build] FEHLER: config/version nicht aus project.godot lesbar."
  exit 1
fi
BUILD_TAG="${GAME_NAME}_v${VERSION}${BUILD_CODENAME:+_${BUILD_CODENAME}}"
echo "[MMC Build] Version: ${VERSION} — Build-Name: ${BUILD_TAG}"

# ─── Verzeichnisse anlegen ──────────────────────────────────────────────────────
echo "[MMC Build] Verzeichnisse anlegen..."
mkdir -p builds/windows
mkdir -p builds/linux
mkdir -p steam_output

# ─── Godot Export ───────────────────────────────────────────────────────────────
# Der Depot-Name aus app_build.vdf wird jeweils direkt hinter seinen Export
# gehardlinkt (kein 700-MB-Duplikat). Wichtig: nicht beide Links ans Ende — sonst
# bricht set -e bei einem fehlgeschlagenen zweiten Export ab und beide Depot-Namen
# zeigen weiter auf den Vorgaengerstand, den ein manueller steamcmd-Aufruf dann
# stillschweigend hochlaedt.
echo "[MMC Build] Export: Windows Desktop..."
"$GODOT_CMD" --headless --export-release "Windows Desktop" \
  "builds/windows/${BUILD_TAG}.exe"
ln -f "builds/windows/${BUILD_TAG}.exe"    "builds/windows/${GAME_NAME}.exe"

echo "[MMC Build] Export: Linux/X11..."
"$GODOT_CMD" --headless --export-release "Linux/X11" \
  "builds/linux/${BUILD_TAG}.x86_64"
chmod +x "builds/linux/${BUILD_TAG}.x86_64"
ln -f "builds/linux/${BUILD_TAG}.x86_64"   "builds/linux/${GAME_NAME}.x86_64"

# ─── Drittanbieter-Lizenzen mitliefern ──────────────────────────────────────────
# LICENSES.md ist per exclude_filter (*.md) NICHT im PCK — sie muss neben der
# Binary liegen (Notice-Pflicht OFL/MIT/Apache/MPL).
cp LICENSES.md builds/windows/LICENSES.md
cp LICENSES.md builds/linux/LICENSES.md

echo "[MMC Build] ✓ Exports fertig — Archiv: builds/{windows,linux}/${BUILD_TAG}.{exe,x86_64}"
echo "[MMC Build] Auszuliefern ist jeweils der ganze Satz:"
echo "  builds/windows/${GAME_NAME}.exe"
echo "  builds/windows/libwebrtc_native.windows.template_release.x86_64.dll  (Koop, muss neben der .exe liegen)"
echo "  builds/windows/LICENSES.md"
echo "  builds/linux/${GAME_NAME}.x86_64"
echo "  builds/linux/libwebrtc_native.linux.template_release.x86_64.so  (Koop, muss neben der Binary liegen)"
echo "  builds/linux/LICENSES.md"

# ─── Steam Upload (optional) ────────────────────────────────────────────────────
if [ "$UPLOAD" = "true" ]; then
  # STEAM_USERNAME und VDF-Platzhalter sind bereits im Preflight geprueft.

  # SetLive temporär patchen wenn --live übergeben
  TEMP_VDF="steam_output/app_build_upload.vdf"
  cp "$VDF" "$TEMP_VDF"
  if [ -n "$SET_LIVE" ]; then
    sed -i "s/\"SetLive\".*$/\"SetLive\"     \"${SET_LIVE}\"/" "$TEMP_VDF" || true
    echo "[MMC Build] SetLive → ${SET_LIVE}"
  fi

  echo "[MMC Build] SteamPipe Upload starten (User: $STEAM_USERNAME)..."
  "$STEAMCMD_CMD" \
    +login "$STEAM_USERNAME" \
    +run_app_build "$(pwd)/$TEMP_VDF" \
    +quit

  echo "[MMC Build] ✓ Upload abgeschlossen. Output in steam_output/"
fi

#!/usr/bin/env bash
# MMC Headless-Test-Runner.
#
# WICHTIG: Baut zuerst den Godot-Import-Cache (.godot/imported/) auf.
# Ist dieser leer/unvollständig (frischer Worktree — der Cache ist gitignored),
# versucht Godot beim Laden schwerer Szenen-/Asset-Ketten einen On-Demand-Import
# im --script-Modus, der HÄNGT (z.B. tests/features). Daher: immer erst --import.
#
# Lauf:  bash tests/run_all.sh   (aus meat-machine-cycle/)
set -u

GODOT="${GODOT:-godot}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"   # meat-machine-cycle/
cd "$HERE" || exit 2

SUITES=(
	"res://tests/design_review/run_tests.gd"
	"res://tests/biome_dashboard/run_tests.gd"
	"res://tests/save_management/run_tests.gd"
	"res://tests/server_boss/run_tests.gd"
	"res://tests/cloud_bosses/run_tests.gd"
	"res://tests/meta_unlocks/run_tests.gd"
	"res://tests/weapons_softcap/run_tests.gd"
	"res://tests/spreadsheet_weapon/run_tests.gd"
	"res://tests/time_scaling/run_tests.gd"
)

echo "==> Import-Cache aufbauen (idempotent, nur geänderte Assets) ..."
timeout 600 "$GODOT" --headless --import --path . >/tmp/mmc_import.log 2>&1
echo "    import exit=$?"

rc=0
for s in "${SUITES[@]}"; do
	echo "==> $s"
	timeout 180 "$GODOT" --headless --path . --script "$s"
	code=$?
	echo "    exit=$code"
	[ "$code" -ne 0 ] && rc=1
done

# Szenen-basierte Tests: brauchen geladene Autoloads (EventBus/SettingsManager/…),
# die im --script-Modus fehlen. Daher als Haupt-Szene booten statt via --script.
SCENE_TESTS=(
	"res://tests/features/run_tests.tscn"
	"res://tests/test_killed_by_dot.tscn"
	"res://tests/passives/run_tests.tscn"
	"res://tests/run_manager/test_boss_kill_counter.tscn"
)
for sc in "${SCENE_TESTS[@]}"; do
	echo "==> $sc (scene)"
	timeout 180 "$GODOT" --headless --path . "$sc"
	code=$?
	echo "    exit=$code"
	[ "$code" -ne 0 ] && rc=1
done

echo "==> Gesamt: $([ $rc -eq 0 ] && echo 'ALLE GRÜN' || echo 'FEHLER (siehe oben)')"
exit $rc

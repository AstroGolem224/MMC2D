extends Node
## SP-Identitäts-Smoke für die Office→WaveArenaMain-Konsolidierung (Phase 1).
## Leichtgewichtig: lädt das Script + instanziiert den Node OHNE Tree-Boot
## (kein _ready, keine Autoload-Laufzeitaufrufe). Prüft Klassen-Reparent +
## dass die bespoke Office-Gameplay-Konstanten erhalten sind (SP unverändert).
##
## Konstanten werden über get_script_constant_map() gelesen — GDScript-const
## sind via Object.get() NICHT erreichbar.
func _ready() -> void:
	var failures: Array[String] = []
	var script: GDScript = load("res://scripts/arena_main.gd")
	if script == null:
		failures.append("arena_main.gd lädt nicht (Parse-Fehler?)")
		_finish(failures)
		return

	var inst = script.new()  # Node2D, NICHT im Tree → _ready() läuft nicht
	if not (inst is WaveArenaMain):
		failures.append("arena_main.gd ist KEIN WaveArenaMain (Reparent fehlgeschlagen)")

	# Bespoke Office-Gameplay muss erhalten sein (SP-Identität):
	var consts: Dictionary = script.get_script_constant_map()
	var times = consts.get("BOSS_WAVE_TIMES")
	if times == null or (times as Array).size() != 3:
		failures.append("BOSS_WAVE_TIMES nicht 3 Einträge (3-Boss-Wellen-Struktur verloren)")
	if not consts.has("ENDLESS_WAVE_INTERVAL"):
		failures.append("ENDLESS_WAVE_INTERVAL fehlt (Endless-Mode verloren)")
	if consts.get("MAX_ENEMIES") != 86:
		failures.append("MAX_ENEMIES != 86 (Spawn-Cap geändert)")
	if not consts.has("BOSS_WAVE_TYPES"):
		failures.append("BOSS_WAVE_TYPES fehlt (Boss-Typen verloren)")

	# Office-eigene Methoden + geerbte Koop-Helfer:
	if not inst.has_method("_spawn_enemy_wave"):
		failures.append("_spawn_enemy_wave fehlt (Office-Wellen-Spawn verloren)")
	if not inst.has_method("_start_endless_mode"):
		failures.append("_start_endless_mode fehlt (Endless-Mode verloren)")
	if not inst.has_method("_setup_koop_players"):
		failures.append("_setup_koop_players nicht geerbt (WaveArenaMain-Basis fehlt)")
	if not inst.has_method("_spawn_enemy_coop"):
		failures.append("_spawn_enemy_coop nicht geerbt (Koop-Spawn-Helfer fehlt)")

	if is_instance_valid(inst):
		inst.free()
	_finish(failures)


func _finish(failures: Array[String]) -> void:
	print("---")
	if failures.is_empty():
		print("OFFICE-SUBCLASS-SMOKE: PASS")
	else:
		print("OFFICE-SUBCLASS-SMOKE: FAIL (%d)" % failures.size())
		for f in failures:
			print("  FAIL: %s" % f)
	get_tree().quit(1 if failures.size() > 0 else 0)

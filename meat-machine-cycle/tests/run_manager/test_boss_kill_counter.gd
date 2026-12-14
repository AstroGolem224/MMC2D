extends Node
## SWARM-Followup-Regressionstest: RunManager.bosses_killed wird ZENTRAL via
## EventBus.boss_died gezaehlt (statt 8 verstreuter manueller Inkremente in
## main.gd/Arena-Scripts). Prueft zusaetzlich die Connect-Order-Invariante:
## RunManager steht in project.godot VOR Telemetry (Autoload-Reihenfolge =
## Handler-Reihenfolge) — Telemetrys "bosses_this_run"-Log liest damit den
## bereits inkrementierten Wert statt (wie vor dem Fix) einen Schritt zu frueh.
##
## ACHTUNG: Als SZENE laufen lassen, NICHT via --script — braucht die Autoloads
## EventBus/RunManager (Telemetry optional, nur Debug/QA-Builds). Lauf:
##   godot --headless --import --path .            # einmalig Cache aufbauen
##   godot --headless --path . res://tests/run_manager/test_boss_kill_counter.tscn
## Exit-Code = Anzahl Failures (0 = gruen).

## Simuliertes Telemetry-Log: verbindet sich NACH RunManager (wie das echte
## Telemetry-Autoload) und muss beim Feuern den frisch inkrementierten Wert sehen.
var _seen_at_sim_telemetry: Array[int] = []


func _on_simulated_telemetry_log() -> void:
	_seen_at_sim_telemetry.append(RunManager.bosses_killed)


func _ready() -> void:
	var failures := 0

	# --- Invariante 1: RunManager haengt zentral an boss_died ---
	if not EventBus.boss_died.is_connected(RunManager._on_boss_died):
		push_error("FAIL: RunManager._on_boss_died ist nicht mit EventBus.boss_died verbunden")
		failures += 1

	# --- Invariante 2: Connect-Order — RunManager VOR Telemetry ---
	# project.godot: RunManager (Zeile 26) vor Telemetry (Zeile 38); Autoloads
	# verbinden sich in _ready() in Autoload-Reihenfolge, Signal-Handler feuern
	# in Connect-Reihenfolge. Telemetry verbindet sich nur in Debug/QA-Builds —
	# ohne Telemetry-Connection wird nur die RunManager-Seite geprueft.
	var rm_idx := -1
	var tel_idx := -1
	var conns := EventBus.boss_died.get_connections()
	for i in conns.size():
		var obj: Object = (conns[i]["callable"] as Callable).get_object()
		if obj == RunManager:
			rm_idx = i
		elif obj == Telemetry:
			tel_idx = i
	if rm_idx < 0:
		push_error("FAIL: keine RunManager-Connection an boss_died gefunden")
		failures += 1
	elif tel_idx >= 0 and rm_idx > tel_idx:
		push_error("FAIL: Telemetry-Handler feuert VOR RunManager (Connect-Order verletzt)")
		failures += 1

	# --- Verhalten: 4 Boss-Tode -> Counter == 4, jeweils VOR dem simulierten Telemetry-Log ---
	# Seiteneffekt-Isolation: Achievements haengt ebenfalls an boss_died und wuerde beim
	# Emit "erster_chef" freischalten + MetaProgression.save_progression() in den ECHTEN
	# Spielstand schreiben (achievement_tracker.gd unlock()). Fuer die Emits temporaer trennen.
	var ach_was_connected := EventBus.boss_died.is_connected(Achievements._on_boss_died)
	if ach_was_connected:
		EventBus.boss_died.disconnect(Achievements._on_boss_died)
	RunManager.bosses_killed = 0
	EventBus.boss_died.connect(_on_simulated_telemetry_log)
	for i in 4:
		EventBus.boss_died.emit()
	EventBus.boss_died.disconnect(_on_simulated_telemetry_log)
	if ach_was_connected:
		EventBus.boss_died.connect(Achievements._on_boss_died)
	if RunManager.bosses_killed != 4:
		push_error("FAIL: bosses_killed nach 4x boss_died = %d (erwartet 4)" % RunManager.bosses_killed)
		failures += 1
	if _seen_at_sim_telemetry != [1, 2, 3, 4]:
		push_error("FAIL: simuliertes Telemetry-Log sah %s (erwartet [1, 2, 3, 4]) — Counter inkrementiert nicht VOR dem Log" % str(_seen_at_sim_telemetry))
		failures += 1

	# Autoload-State nicht in Folge-Tests verschleppen.
	RunManager.bosses_killed = 0
	print("RESULT: %d failures" % failures)
	get_tree().quit(failures)

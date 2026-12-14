extends RefCounted
## Regression: Jürgens Passive (Gebaeudemanagement) MUSS wiederholt Fallen spawnen.
##
## Bug (2026-06-26): _spawn_trap() entfernte ungültige Fallen mit
##   _active_traps = _active_traps.filter(func(t: Node): ...)
## Array[Node].filter() liefert ein UNTYPISIERTES Array; die Rück-Zuweisung an die
## typisierte Member-Var _active_traps crasht zur Laufzeit, SOBALD der Filter Elemente
## entfernt ("Trying to assign an array of type Array to a variable of type Array[Node]").
## Folge: nach der ersten Falle (leere Liste → Filter no-op) bricht JEDER weitere
## _spawn_trap() an der Filter-Zeile ab, sobald eine Falle getriggert/expired ist →
## die Passive "zündet nur ein mal".
##
## Booten als Szene (run_tests.tscn), NICHT via --script — Autoloads (CoopManager,
## EventBus, SceneHelper, ArenaBootstrap) werden gebraucht.

const _PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const _JURGEN_DATA := preload("res://resources/characters/jurgen_data.tres")


func run(host: Node) -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var ctrl := _make_jurgen(host)
	if ctrl == null or not ("_passive" in ctrl) or ctrl._passive == null:
		failures.append("Jürgen-Passive nicht gespawnt — Setup kaputt")
		return {"passed": passed, "failed": failures.size(), "failures": failures}
	var passive = ctrl._passive

	# 1. Falle spawnen (leere Liste → Filter no-op, funktioniert auch mit Bug).
	passive.process(9.0)
	if _valid_traps(passive) == 1:
		passed += 1
	else:
		failures.append("Erste Falle spawnt nicht (erwartet 1, war %d)" % _valid_traps(passive))

	# 2. Falle triggert/expired → free(). _active_traps hält jetzt eine ungültige Referenz.
	for t in passive._active_traps:
		if is_instance_valid(t):
			t.free()

	# 3. Erneut feuern: muss die ungültige Referenz entfernen UND eine neue Falle spawnen.
	#    Mit Bug crasht die Filter-Zeile (untyped→typed) → _spawn_trap bricht ab → keine neue Falle.
	passive.process(9.0)
	if _valid_traps(passive) == 1:
		passed += 1
	else:
		failures.append("Falle spawnt nach erstem Trigger NICHT erneut (filter-crash) — valide Fallen=%d" % _valid_traps(passive))

	# 4. Mehrere Zyklen: free + feuern muss zuverlässig je eine neue valide Falle liefern.
	var all_cycles_ok := true
	for _i in range(3):
		for t in passive._active_traps:
			if is_instance_valid(t):
				t.free()
		passive.process(9.0)
		if _valid_traps(passive) != 1:
			all_cycles_ok = false
			break
	if all_cycles_ok:
		passed += 1
	else:
		failures.append("Wiederholtes Spawnen über mehrere Zyklen schlägt fehl")

	return {"passed": passed, "failed": failures.size(), "failures": failures}


## Zählt die aktuell gültigen (nicht gefreeten) Fallen der Passive.
func _valid_traps(passive: Object) -> int:
	var n := 0
	for t in passive._active_traps:
		if is_instance_valid(t):
			n += 1
	return n


## Baut Room+Player in realer Arena-Reihenfolge und initialisiert Jürgen → liefert den Controller.
func _make_jurgen(host: Node) -> Object:
	var room := Node2D.new()
	room.name = "Room"
	var player := _PLAYER_SCENE.instantiate()
	player.name = "Player"
	room.add_child(player)
	host.add_child(room)
	return ArenaBootstrap.apply_character_data(room, player, _JURGEN_DATA)

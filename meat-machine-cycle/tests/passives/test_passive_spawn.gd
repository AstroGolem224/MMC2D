extends RefCounted
## Regression: Charakter-Passives MÜSSEN tatsächlich spawnen.
##
## Bug (2026-06-22): _spawn_passive() lief einmalig in CharacterController._ready()
## — also beim add_child VOR ArenaBootstrap.apply_character_data() die
## passive_ability_id setzte. Es traf auf eine leere ID und machte early-return.
## Es gab keinen Re-Spawn → _passive blieb null → KEIN Passive war je aktiv (SP+Koop).
##
## Diese Suite testet die echte Produktions-Funktion ArenaBootstrap.apply_character_data
## in der realen Arena-Reihenfolge (Player ist Szenen-Kind, _ready feuert beim
## Tree-Eintritt; Stats werden DANACH initialisiert).
##
## Booten als Szene (run_tests.tscn), NICHT via --script — Autoloads (CoopManager,
## EventBus, …) werden gebraucht.

const _PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const _KLAUS_DATA := preload("res://resources/characters/klaus_data.tres")     # scene_path = player.tscn (Reuse-Pfad)
const _CARMEN_DATA := preload("res://resources/characters/carmen_data.tres")   # eigene scene_path (Instantiate-Pfad)


func run(host: Node) -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# === Test A: Default-Scene-Charakter (Klaus) — Reuse-Pfad ===
	var room_a := _make_room_with_player(host)
	var player_a := room_a.get_node("Player") as CharacterBody2D
	var result_a := ArenaBootstrap.apply_character_data(room_a, player_a, _KLAUS_DATA)
	if _has_passive(result_a):
		passed += 1
	else:
		failures.append("Klaus (Default-Scene): _passive ist null nach apply_character_data — Passive spawnt nicht")

	# === Test B: Eigene-Scene-Charakter (Carmen) — Instantiate+add_child-Pfad ===
	var room_b := _make_room_with_player(host)
	var player_b := room_b.get_node("Player") as CharacterBody2D
	var result_b := ArenaBootstrap.apply_character_data(room_b, player_b, _CARMEN_DATA)
	if _has_passive(result_b):
		passed += 1
	else:
		failures.append("Carmen (eigene Scene): _passive ist null nach apply_character_data — Passive spawnt nicht")

	# === Test C: Idempotenz — zweiter _spawn_passive()-Call legt keine zweite Instanz an ===
	if _has_passive(result_a):
		var first = result_a._passive
		result_a._spawn_passive()
		if result_a._passive == first:
			passed += 1
		else:
			failures.append("Idempotenz: zweiter _spawn_passive() ersetzte die Passive-Instanz (Doppel-Spawn)")
	else:
		failures.append("Idempotenz: übersprungen — Test A hat schon keinen Passive gespawnt")

	# Aufräumen.
	if is_instance_valid(room_a):
		room_a.queue_free()
	if is_instance_valid(room_b):
		room_b.queue_free()

	return {"passed": passed, "failed": failures.size(), "failures": failures}


## Baut einen Room mit Default-Player-Kind und hängt ihn in den Tree.
## Reihenfolge wie im echten Arena-Load: Player wird Kind BEVOR der Room in den
## Tree kommt → Player._ready() (und damit _spawn_passive mit leerer ID) feuert
## erst beim Tree-Eintritt des Rooms.
func _make_room_with_player(host: Node) -> Node2D:
	var room := Node2D.new()
	room.name = "Room"
	var player := _PLAYER_SCENE.instantiate()
	player.name = "Player"
	room.add_child(player)
	host.add_child(room)
	return room


func _has_passive(p: Object) -> bool:
	return p != null and ("_passive" in p) and p._passive != null

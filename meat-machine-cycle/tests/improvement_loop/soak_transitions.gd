## Multi-cycle ACTIVE COMBAT scene transition, orphan-node, ObjectDB & Autoload signal leak soak (IMP-026).
## Visits all UI screens, EventRoom, and active combat arenas (spawning enemies, bosses, projectiles,
## pickups, XP level-ups, and mid-combat Pause -> scene-abort transitions) across 3 full cycles.
extends Node

@export var _is_runner: bool = false

const CYCLES: int = 3
const SCENE_FLOW: Array[String] = [
	"res://scenes/ui/title_screen.tscn",
	"res://scenes/ui/main_menu.tscn",
	"res://scenes/ui/coop_lobby.tscn",
	"res://scenes/ui/character_select_new.tscn",
	"res://scenes/ui/biome_select.tscn",
	"res://scenes/arenas/arena_main.tscn",
	"res://scenes/rooms/event_room.tscn",
	"res://scenes/ui/post_biome_selection.tscn",
	"res://scenes/arenas/main_gym.tscn",
	"res://scenes/arenas/main_cloud.tscn",
	"res://scenes/ui/death_screen.tscn",
	"res://scenes/ui/victory_screen.tscn",
	"res://scenes/ui/unlock_shop.tscn",
	"res://scenes/ui/main_menu.tscn",
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s" % msg)
		print("FAIL: %s" % msg)


func _ready() -> void:
	if not _is_runner:
		var r: Node = (load("res://tests/improvement_loop/soak_transitions.gd") as GDScript).new()
		r._is_runner = true
		r.name = "TransitionSoakRunner"
		r.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", r)
		return
	call_deferred("_run_soak")


func _snapshot_autoload_signals() -> Dictionary:
	var out: Dictionary = {}
	for autoload_name: String in ["EventBus", "SettingsManager", "Loc", "CoopManager", "RunManager", "MetaProgression", "GameManager", "MusicManager"]:
		var node := get_tree().root.get_node_or_null(autoload_name)
		if node == null:
			continue
		for sig_info: Dictionary in node.get_signal_list():
			var sname: String = str(sig_info["name"])
			var conns := node.get_signal_connection_list(sname)
			if not conns.is_empty():
				out["%s.%s" % [autoload_name, sname]] = conns.size()
	return out


func _dump_signal_growth(prev: Dictionary, curr: Dictionary, label: String) -> Array[String]:
	var grew: Array[String] = []
	for k: String in curr:
		var c: int = int(curr[k])
		var p: int = int(prev.get(k, 0))
		if c > p:
			grew.append("%s (%d->%d)" % [k, p, c])
			var parts := k.split(".")
			var node := get_tree().root.get_node_or_null(parts[0])
			if node:
				var targets: Array[String] = []
				for info: Dictionary in node.get_signal_connection_list(parts[1]):
					var cb: Callable = info["callable"]
					targets.append("%s::%s" % [str(cb.get_object()), cb.get_method()])
				print("  [SIGNAL GROWTH %s] %s: %d -> %d | targets=%s" % [label, k, p, c, str(targets)])
	return grew


func _exercise_arena(scene: Node, spath: String) -> void:
	# Spawn enemies, fire weapons, collect XP (trigger upgrade overlay), spawn boss, pause mid-fight!
	for _f in range(18):
		await get_tree().physics_frame
	if is_instance_valid(scene):
		if scene.has_method("_spawn_enemy"):
			scene.call("_spawn_enemy", 0.5)
			scene.call("_spawn_enemy", 0.8)
		if spath.ends_with("main_cloud.tscn") and scene.has_method("_spawn_boss"):
			scene.call("_spawn_boss", 2)
		elif scene.has_method("_spawn_boss"):
			scene.call("_spawn_boss")
		for _f in range(15):
			await get_tree().physics_frame
		# Kill one enemy to exercise XP gem / meatcoin / impact VFX / death pools
		var enemies := get_tree().get_nodes_in_group("enemy")
		for e in enemies:
			if is_instance_valid(e) and not e.is_in_group("boss"):
				var hc := e.get_node_or_null("HealthComponent") as HealthComponent
				if hc:
					hc.take_damage(99999.0, null)
					break
		if EventBus:
			EventBus.xp_gem_collected.emit(200)
		for _f in range(6):
			await get_tree().physics_frame
		# Pause mid-combat right before aborting into next scene (tests pause cleanup & unpause!)
		if GameManager:
			GameManager.pause_game()
			await get_tree().process_frame


func _run_soak() -> void:
	var prev_char := GameManager.selected_character if GameManager else null
	if GameManager:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")

	var cycle_stats: Array[Dictionary] = []
	var prev_signals: Dictionary = {}

	for cycle in range(CYCLES):
		if RunManager:
			RunManager.start_run(&"klaus")
		for spath: String in SCENE_FLOW:
			get_tree().paused = false
			var err := get_tree().change_scene_to_file(spath)
			_assert(err == OK, "Cycle %d: change_scene_to_file(%s) OK (err=%d)" % [cycle + 1, spath.get_file(), err])
			await get_tree().process_frame
			await get_tree().physics_frame
			var cur := get_tree().current_scene
			if spath.contains("/arenas/") and cur:
				await _exercise_arena(cur, spath)
				if spath.ends_with("main_cloud.tscn") and RunManager:
					RunManager.is_victory = false
					RunManager.end_run()
			else:
				for _f in range(4):
					await get_tree().physics_frame
				if spath.ends_with("death_screen.tscn") and RunManager:
					RunManager.is_victory = true

		# Drain pending queue_free() / tweens on main_menu
		for _f in range(6):
			await get_tree().process_frame

		var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var objs := int(Performance.get_monitor(Performance.OBJECT_COUNT))
		var sigs := _snapshot_autoload_signals()
		var sig_total := 0
		for v in sigs.values():
			sig_total += int(v)

		print("CYCLE %d SNAPSHOT: nodes=%d orphans=%d objects=%d autoload_signals=%d paused=%s" % [
			cycle + 1, nodes, orphans, objs, sig_total, str(get_tree().paused)
		])
		if orphans > 0:
			print("--- ORPHAN NODES AFTER CYCLE %d (count=%d) ---" % [cycle + 1, orphans])
			print_orphan_nodes()
		if cycle >= 1:
			var grew := _dump_signal_growth(prev_signals, sigs, "C%d->C%d" % [cycle, cycle + 1])
			_assert(grew.is_empty(),
				"Cycle %d->%d: zero Autoload signal connection growth (grew: %s)" % [cycle, cycle + 1, ", ".join(grew)])
		prev_signals = sigs.duplicate()
		cycle_stats.append({"nodes": nodes, "orphans": orphans, "objects": objs, "sig_total": sig_total})
		_assert(not get_tree().paused, "Cycle %d: tree not left paused on main_menu" % (cycle + 1))

	var c1: Dictionary = cycle_stats[0]
	var c2: Dictionary = cycle_stats[1]
	var c3: Dictionary = cycle_stats[2]
	var orphan_growth: int = int(c3["orphans"]) - int(c1["orphans"])
	var node_delta_23: int = int(c3["nodes"]) - int(c2["nodes"])
	_assert(int(c3["orphans"]) == 0,
		"After %d active-combat cycles: OBJECT_ORPHAN_NODE_COUNT == 0 (got c1=%d c2=%d c3=%d)" % [CYCLES, c1["orphans"], c2["orphans"], c3["orphans"]])
	_assert(node_delta_23 <= 2,
		"Cycle 2->3 node count stable (c1=%d c2=%d c3=%d delta=%d)" % [c1["nodes"], c2["nodes"], c3["nodes"], node_delta_23])

	if GameManager:
		GameManager.selected_character = prev_char
	print("TRANSITION_SOAK: passed=%d failed=%d (c1_nodes=%d c2_nodes=%d c3_nodes=%d c1_orphans=%d c3_orphans=%d)" % [
		_passed, _failed, c1["nodes"], c2["nodes"], c3["nodes"], c1["orphans"], c3["orphans"]
	])
	get_tree().quit(0 if _failed == 0 else 1)

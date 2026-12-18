## Automated single-biome live runtime soak & boss simulation test.
## Run with: MMC_SOAK_SCENE=res://scenes/arenas/arena_main.tscn godot --headless --path meat-machine-cycle --script <this>
## Note: boots via scene wrapper or Node; since SceneTree scripts run without autoloads in _init,
## we run as a Node attached to a minimal scene in scratch or test via res://tests/improvement_loop/.
extends Node

var _scene_path: String = ""
var _char_file: String = ""
var _boss_idx: int = 0
var _arena: Node = null
var _player: CharacterBody2D = null
var _fails: Array[String] = []
var _passed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_fails.append(msg)
		push_error("[SOAK_FAIL] %s" % msg)


func _ready() -> void:
	_scene_path = OS.get_environment("MMC_SOAK_SCENE")
	if _scene_path.is_empty():
		_scene_path = "res://scenes/arenas/arena_main.tscn"
	_char_file = OS.get_environment("MMC_SOAK_CHAR")
	if _char_file.is_empty():
		_char_file = "klaus_data.tres"
	var idx_str := OS.get_environment("MMC_SOAK_BOSS_IDX")
	_boss_idx = int(idx_str) if not idx_str.is_empty() else 0
	if GameManager:
		var cdata := load("res://resources/characters/" + _char_file)
		if cdata:
			GameManager.selected_character = cdata
	if MetaProgression and MetaProgression.runs_completed == 0:
		MetaProgression.runs_completed = 1
	call_deferred("_run_soak")


func _spawn_configured_boss() -> void:
	if _arena.has_method("_spawn_boss_wave"):
		_arena.call("_spawn_boss_wave", _boss_idx)
	elif _arena.has_method("_spawn_rack_triplex"):
		_arena.call("_spawn_rack_triplex")
	elif _arena.has_method("_spawn_rnd_prototyp"):
		var fns := ["_spawn_rnd_prototyp", "_spawn_chef_biologin", "_spawn_inkubator"]
		_arena.call(fns[clampi(_boss_idx, 0, fns.size() - 1)])
	elif _arena.has_method("_spawn_betriebsrat"):
		var fns := ["_spawn_betriebsrat", "_spawn_cwo", "_spawn_agile_transformation"]
		_arena.call(fns[clampi(_boss_idx, 0, fns.size() - 1)])
	elif _arena.has_method("_spawn_fitnessinstruktor"):
		var fns := ["_spawn_fitnessinstruktor", "_spawn_gewichtheber", "_spawn_ago"]
		_arena.call(fns[clampi(_boss_idx, 0, fns.size() - 1)])
	elif _arena.has_method("_spawn_boss"):
		if _scene_path.contains("cloud"):
			_arena.call("_spawn_boss", clampi(_boss_idx + 1, 1, 3))
		elif _scene_path.contains("kantine") and _boss_idx == 1:
			var chef_scene := load("res://scenes/enemies/04_cafeteria/der_chefkoch_boss.tscn") as PackedScene
			var rm := _arena.get("room") as Node
			if chef_scene and rm:
				var chef := chef_scene.instantiate()
				rm.add_child(chef)
				if chef is Node2D and is_instance_valid(_player):
					(chef as Node2D).global_position = _player.global_position + Vector2(220.0, 0.0)
		else:
			_arena.call("_spawn_boss")


func _nudge_bosses_to_hp_fraction(frac: float) -> void:
	for b in get_tree().get_nodes_in_group("boss").duplicate():
		if not is_instance_valid(b):
			continue
		var hc = b.get("health_component")
		if hc == null:
			hc = b.get_node_or_null("HealthComponent")
		if is_instance_valid(hc) and not bool(hc.get("is_dead")):
			var max_hp := float(hc.get("max_hp"))
			var cur_hp := float(hc.get("current_hp"))
			var target_hp := max_hp * frac
			if max_hp > 1.0 and cur_hp > target_hp:
				var dmg := cur_hp - target_hp
				if hc.has_method("take_damage"):
					hc.call("take_damage", dmg, _player)


func _run_soak() -> void:
	var packed := load(_scene_path) as PackedScene
	_check(packed != null, "Failed to load %s" % _scene_path)
	if packed == null:
		_finish()
		return

	_arena = packed.instantiate()
	get_tree().root.add_child(_arena)
	get_tree().current_scene = _arena

	# Suppress level-up / death modal pause during soak
	if EventBus:
		if _arena.has_method("_on_player_leveled_up"):
			var cb := Callable(_arena, "_on_player_leveled_up")
			if EventBus.player_leveled_up.is_connected(cb):
				EventBus.player_leveled_up.disconnect(cb)
		if _arena.has_method("_on_player_died"):
			var cb_d := Callable(_arena, "_on_player_died")
			if EventBus.player_died.is_connected(cb_d):
				EventBus.player_died.disconnect(cb_d)

	for _i in 6:
		await get_tree().physics_frame

	_player = _arena.get("player") as CharacterBody2D
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	_check(is_instance_valid(_player), "Player spawned in %s (%s)" % [_scene_path, _char_file])
	if not is_instance_valid(_player):
		_finish()
		return

	var ppos := _player.global_position
	_check(is_finite(ppos.x) and is_finite(ppos.y), "Player initial pos finite")

	# Phase 1: 60 physics ticks of active wave combat & movement
	for step in 60:
		_topup_player()
		_player.velocity = Vector2(180.0, 40.0 * sin(float(step) * 0.1))
		_player.move_and_slide()
		await get_tree().physics_frame

	# Verify wrap seam crossing if wrap map active
	var map_data := WrapMapData.active_map_data
	if map_data != null:
		_player.global_position.x = map_data.width + 25.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(is_finite(_player.global_position.x) and _player.global_position.x >= -64.0 and _player.global_position.x < map_data.width + 64.0,
			"Player wrapped cleanly across X seam (x=%.1f, W=%.1f)" % [_player.global_position.x, map_data.width])

	# Phase 2: Spawn biome's configured boss and run 90 physics ticks of live boss AI + Phase transitions + seam crossing
	_spawn_configured_boss()

	for _i in 10:
		_topup_player()
		await get_tree().physics_frame

	var bosses := get_tree().get_nodes_in_group("boss")
	_check(bosses.size() > 0, "Boss[%d] spawned in %s (count=%d)" % [_boss_idx, _scene_path, bosses.size()])

	# Verify boss spawns are finite
	var all_finite := true
	for b in bosses:
		if is_instance_valid(b) and b is Node2D:
			var bp := (b as Node2D).global_position
			if not is_finite(bp.x) or not is_finite(bp.y):
				all_finite = false
	_check(all_finite, "All bosses have finite spawn positions")

	# Run 90 physics ticks with live boss combat + Phase-2 (tick 30) & Phase-3 (tick 60) HP transitions + mid-fight wrap seam shift
	for step in 90:
		_topup_player()
		if step == 30:
			_nudge_bosses_to_hp_fraction(0.45)
		elif step == 60:
			_nudge_bosses_to_hp_fraction(0.15)
		if step == 45 and map_data != null:
			_player.global_position.x = map_data.width + 30.0
		else:
			_player.velocity = Vector2(140.0 * cos(float(step) * 0.08), 140.0 * sin(float(step) * 0.08))
			_player.move_and_slide()
		await get_tree().physics_frame

	# Check all enemies & bosses still finite
	var bad_entities := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e is Node2D:
			var ep := (e as Node2D).global_position
			if not is_finite(ep.x) or not is_finite(ep.y):
				bad_entities += 1
	_check(bad_entities == 0, "Zero NaN enemy positions after boss soak (bad=%d)" % bad_entities)
	_check(is_finite(_player.global_position.x) and is_finite(_player.global_position.y),
		"Player position finite after boss soak")

	# Clean teardown
	_arena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Projectile.clear_pool()
	ImpactVFX.clear_pool()
	XPGem.clear_pool()
	MeatcoinPickup.clear_pool()
	_finish()


func _topup_player() -> void:
	if not is_instance_valid(_player):
		return
	var hc = _player.get("health_component")
	if is_instance_valid(hc):
		hc.current_hp = maxf(hc.max_hp, 100.0)
	var st = _player.get("stats")
	if st != null:
		st.current_hp = maxf(st.max_hp, 100.0)


func _finish() -> void:
	print("BIOME_SOAK [%s | %s | boss=%d]: passed=%d failed=%d" % [_scene_path.get_file(), _char_file, _boss_idx, _passed, _fails.size()])
	for f in _fails:
		print("  SOAK_FAIL: ", f)
	get_tree().quit(0 if _fails.is_empty() else 1)

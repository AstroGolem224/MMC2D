## bench_gameplay.gd — Deterministic full-gameplay FPS & frametime benchmark harness.
##
## Boots a real arena scene (WrapMap + Enemies + Weapons + Projectiles + Pickups + HUD + FX)
## with uncapped FPS & disabled VSync, simulates realistic continuous movement + combat + wrap crossings,
## and prints reproducible FPS, 1% Low FPS, frametime percentiles (avg/med/p95/p99/max),
## process/physics CPU ms, and RenderingServer CPU/GPU render ms + draw calls.
##
## Env vars:
##   MMC_BENCH_SCENE    - Arena scene path (default: res://scenes/arenas/arena_main.tscn)
##   MMC_BENCH_ENEMIES  - Target living enemy count maintained during test (default: 90)
##   MMC_BENCH_WARMUP_S - Warmup duration in seconds (default: 2.0)
##   MMC_BENCH_FRAMES   - Measured render frames (default: 300)
##   MMC_BENCH_ROUTE    - "1" to toggle Q route-guide ON during benchmark (default: 1)
##   MMC_BENCH_PROJS    - Extra background enemy projectiles to keep active (default: 0)
##   MMC_BENCH_TAG      - Label printed in summary line (default: "default")
extends Node

var _scene_path: String = "res://scenes/arenas/arena_main.tscn"
var _target_enemies: int = 90
var _warmup_sec: float = 2.0
var _measure_frames: int = 300
var _enable_route: bool = true
var _extra_projs: int = 0
var _tag: String = "default"

var _arena: Node = null
var _player: CharacterBody2D = null
var _room: Node2D = null
var _rng := RandomNumberGenerator.new()

var _phase: String = "boot"
var _elapsed: float = 0.0
var _last_frame_usec: int = 0
var _move_t: float = 0.0
var _refill_acc: float = 0.0
var _vp_rid: RID

var _frame_ms: PackedFloat64Array = PackedFloat64Array()
var _proc_ms: PackedFloat64Array = PackedFloat64Array()
var _phys_ms: PackedFloat64Array = PackedFloat64Array()
var _rcpu_ms: PackedFloat64Array = PackedFloat64Array()
var _rgpu_ms: PackedFloat64Array = PackedFloat64Array()
var _draw_calls: PackedInt64Array = PackedInt64Array()
var _primitives: PackedInt64Array = PackedInt64Array()
var _node_counts: PackedInt64Array = PackedInt64Array()
var _obj_counts: PackedInt64Array = PackedInt64Array()
var _spawns_total: int = 0
var _kills_total: int = 0

var _enemy_scenes_list: Array[PackedScene] = []
var _proj_scene: PackedScene = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 0x51A7F00D

	_scene_path = OS.get_environment("MMC_BENCH_SCENE")
	if _scene_path.is_empty():
		_scene_path = "res://scenes/arenas/arena_main.tscn"
	var env_e := OS.get_environment("MMC_BENCH_ENEMIES")
	if not env_e.is_empty():
		_target_enemies = maxi(0, int(env_e))
	var env_w := OS.get_environment("MMC_BENCH_WARMUP_S")
	if not env_w.is_empty():
		_warmup_sec = maxf(0.2, float(env_w))
	var env_f := OS.get_environment("MMC_BENCH_FRAMES")
	if not env_f.is_empty():
		_measure_frames = maxi(30, int(env_f))
	var env_r := OS.get_environment("MMC_BENCH_ROUTE")
	if not env_r.is_empty():
		_enable_route = (env_r == "1" or env_r.to_lower() == "true")
	var env_p := OS.get_environment("MMC_BENCH_PROJS")
	if not env_p.is_empty():
		_extra_projs = maxi(0, int(env_p))
	var env_t := OS.get_environment("MMC_BENCH_TAG")
	if not env_t.is_empty():
		_tag = env_t

	# Unlock FPS & disable VSync in-memory only (do NOT touch saved user settings!)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_vp_rid = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	Engine.max_fps = 0

	# Ensure valid character & skip first-run tutorial overlay without saving
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = load("res://resources/characters/klaus_data.tres")
	if MetaProgression and MetaProgression.runs_completed == 0:
		MetaProgression.runs_completed = 1

	# Ensure HIGH quality (full visual parity: CRT + Glow + 1.0 density) in memory
	if MMCFxOverlay:
		MMCFxOverlay.set_menu_mode(false)
		MMCFxOverlay.set_postprocess_enabled(true)
		MMCFxOverlay.set_scanlines_enabled(true)

	if EventBus:
		EventBus.enemy_killed.connect(_on_enemy_killed)

	_proj_scene = load("res://scenes/weapons/enemy_projectile.tscn") as PackedScene
	call_deferred("_boot_arena")


func _on_enemy_killed(_e: Node, _pos: Vector2) -> void:
	_kills_total += 1


func _boot_arena() -> void:
	var packed := load(_scene_path) as PackedScene
	if packed == null:
		push_error("PERF_BENCH: Failed to load scene: %s" % _scene_path)
		get_tree().quit(2)
		return

	_arena = packed.instantiate()
	get_tree().root.add_child(_arena)
	get_tree().current_scene = _arena

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	# Suppress level-up modal pauses & death transitions so benchmark stays in-arena
	if EventBus:
		if _arena.has_method("_on_player_leveled_up"):
			var cb := Callable(_arena, "_on_player_leveled_up")
			if EventBus.player_leveled_up.is_connected(cb):
				EventBus.player_leveled_up.disconnect(cb)
		if _arena.has_method("_on_player_died"):
			var cb_d := Callable(_arena, "_on_player_died")
			if EventBus.player_died.is_connected(cb_d):
				EventBus.player_died.disconnect(cb_d)

	_room = _arena.get_node_or_null("Room") as Node2D
	if _arena.get("player") is CharacterBody2D:
		_player = _arena.get("player") as CharacterBody2D
	elif _room:
		_player = _room.get_node_or_null("Player") as CharacterBody2D

	_keep_player_godmode()

	# Collect non-boss trash enemy scenes from arena for deterministic population maintenance
	if _arena.has_method("_get_enemy_scenes"):
		var dict: Dictionary = _arena.call("_get_enemy_scenes")
		for k in dict.keys():
			var ks := str(k)
			if ks.contains("boss") or ks.contains("mech") or ks.contains("elite") or ks.contains("karen") or ks.contains("fleischwolf"):
				continue
			var sc = dict[k]
			if sc is PackedScene:
				_enemy_scenes_list.append(sc)
	if _enemy_scenes_list.is_empty():
		var fallback := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
		if fallback:
			_enemy_scenes_list.append(fallback)

	# Toggle Q route-guide ON if requested
	if _enable_route:
		var rg = _arena.get("_route_guide")
		if is_instance_valid(rg) and rg.has_method("show_routes"):
			rg.call("show_routes")

	# Optional diagnostic ablation (comma-separated: anim,minimap,route,flow,fx,wrapctrl,renderer)
	var diag_off := OS.get_environment("MMC_DIAG_DISABLE")
	if not diag_off.is_empty():
		var parts := diag_off.split(",")
		if "anim" in parts:
			var wr = _arena.get("_wrap_renderer")
			if is_instance_valid(wr):
				for ch in wr.get_children():
					if ch is WrapMapAnimator:
						ch.set_process(false)
						ch.visible = false
		if "minimap" in parts:
			var mm = _arena.get("_wrap_minimap")
			if is_instance_valid(mm):
				mm.set_process(false)
				mm.visible = false
		if "route" in parts:
			var rg2 = _arena.get("_route_guide")
			if is_instance_valid(rg2):
				rg2.set_process(false)
				rg2.visible = false
		if "flow" in parts:
			var ff = _arena.get("_wrap_flow_field")
			if is_instance_valid(ff):
				ff.set_physics_process(false)
				WrapFlowField.active = null
		if "fx" in parts and MMCFxOverlay:
			MMCFxOverlay.set_postprocess_enabled(false)
		if "wrapctrl" in parts:
			var wc = _arena.get("_wrap_controller")
			if is_instance_valid(wc):
				wc.set_physics_process(false)
		if "renderer" in parts:
			var wr2 = _arena.get("_wrap_renderer")
			if is_instance_valid(wr2):
				wr2.set_process(false)
				wr2.visible = false

	# Populate initial target swarm + extra projectiles
	_refill_enemies(_target_enemies, _target_enemies)
	_spawn_extra_projs()

	_phase = "warmup"
	_elapsed = 0.0
	_last_frame_usec = 0
	print("PERF_BENCH: Booted %s | tag=%s | target_enemies=%d | route=%s | display=%s | vsync=%d | max_fps=%d" % [
		_scene_path, _tag, _target_enemies, str(_enable_route), DisplayServer.get_name(),
		int(DisplayServer.window_get_vsync_mode()) if DisplayServer.get_name() != "headless" else -1,
		Engine.max_fps,
	])


func _keep_player_godmode() -> void:
	if not is_instance_valid(_player):
		return
	var hc := _player.get_node_or_null("HealthComponent")
	if hc:
		hc.set("invincible", true)
		var mhp = hc.get("max_hp")
		if mhp != null:
			hc.set("current_hp", float(mhp))
	var hb := _player.get_node_or_null("Hurtbox")
	if hb:
		hb.set("invincible", true)


func _refill_enemies(cap: int, max_batch: int = 25) -> void:
	if cap <= 0 or not is_instance_valid(_room) or not is_instance_valid(_player) or _enemy_scenes_list.is_empty():
		return
	var cur := EnemyQueryCache.get_enemies().size() if EnemyQueryCache else get_tree().get_node_count_in_group("enemy")
	var need := cap - cur
	if need <= 0:
		return
	var map_data = _arena.get("_wrap_map_data")
	var ppos := _player.global_position
	var added := 0
	var batch := mini(need, max_batch)
	for i in batch:
		var sc: PackedScene = _enemy_scenes_list[_spawns_total % _enemy_scenes_list.size()]
		var e := sc.instantiate() as Node2D
		if e == null:
			continue
		var pos := Vector2.ZERO
		if map_data != null and map_data.has_method("find_safe_spawn_position"):
			pos = map_data.find_safe_spawn_position(ppos, 480.0, 320.0)
		else:
			var ang := _rng.randf() * TAU
			var dist := _rng.randf_range(260.0, 560.0)
			pos = ppos + Vector2(cos(ang), sin(ang)) * dist
		e.global_position = pos
		_room.add_child(e)
		_spawns_total += 1
		added += 1
	if added > 0 and EnemyQueryCache:
		EnemyQueryCache.invalidate()


func _spawn_extra_projs() -> void:
	if _extra_projs <= 0 or _proj_scene == null or not is_instance_valid(_room) or not is_instance_valid(_player):
		return
	var ppos := _player.global_position
	for i in _extra_projs:
		var pr := _proj_scene.instantiate() as Node2D
		if pr == null:
			continue
		pr.set("max_distance", 1.0e12)
		pr.global_position = ppos + Vector2(_rng.randf_range(-420.0, 420.0), _rng.randf_range(-280.0, 280.0))
		_room.add_child(pr)
		if pr.has_method("launch"):
			pr.launch(Vector2.RIGHT.rotated(_rng.randf() * TAU), 1.0, 240.0)


func _drive_player_input(delta: float) -> void:
	_move_t += delta
	var dx := cos(_move_t * 0.65)
	var dy := sin(_move_t * 0.43)
	if dx > 0.25:
		Input.action_press("move_right")
		Input.action_release("move_left")
	elif dx < -0.25:
		Input.action_press("move_left")
		Input.action_release("move_right")
	else:
		Input.action_release("move_left")
		Input.action_release("move_right")

	if dy > 0.25:
		Input.action_press("move_down")
		Input.action_release("move_up")
	elif dy < -0.25:
		Input.action_press("move_up")
		Input.action_release("move_down")
	else:
		Input.action_release("move_up")
		Input.action_release("move_down")

	Input.action_press("primary_fire")

	if get_tree().paused:
		get_tree().paused = false
	_keep_player_godmode()


func _process(delta: float) -> void:
	if _phase == "boot":
		return

	if Engine.max_fps != 0:
		Engine.max_fps = 0

	_drive_player_input(delta)

	_refill_acc += delta
	if _refill_acc >= 0.25:
		_refill_acc = 0.0
		_refill_enemies(_target_enemies, 15)

	var now_usec := Time.get_ticks_usec()
	if _phase == "warmup":
		_elapsed += delta
		if _elapsed >= _warmup_sec:
			_phase = "measure"
			_last_frame_usec = now_usec
			_frame_ms.clear()
			_proc_ms.clear()
			_phys_ms.clear()
			_rcpu_ms.clear()
			_rgpu_ms.clear()
			_draw_calls.clear()
			_primitives.clear()
			_node_counts.clear()
			_obj_counts.clear()
			_kills_total = 0
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
		return

	if _phase == "measure":
		if _last_frame_usec > 0:
			var dt_ms := float(now_usec - _last_frame_usec) / 1000.0
			_frame_ms.append(dt_ms)
			_proc_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			_phys_ms.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			if _vp_rid.is_valid():
				_rcpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid))
				_rgpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid))
			_draw_calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			_primitives.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			_node_counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			_obj_counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		_last_frame_usec = now_usec

		if _frame_ms.size() >= _measure_frames:
			_finish()


func _finish() -> void:
	_phase = "done"
	for act in ["move_left", "move_right", "move_up", "move_down", "primary_fire"]:
		Input.action_release(act)

	var fs := _float_stats(_frame_ms)
	var ps := _float_stats(_proc_ms)
	var ph := _float_stats(_phys_ms)
	var rc := _float_stats(_rcpu_ms)
	var rg := _float_stats(_rgpu_ms)
	var dc_avg := _int_avg(_draw_calls)
	var dc_max := _int_max(_draw_calls)
	var pr_avg := _int_avg(_primitives)
	var nd_avg := _int_avg(_node_counts)
	var ob_avg := _int_avg(_obj_counts)

	var avg_fps := 1000.0 / maxf(0.001, fs["avg"])
	var med_fps := 1000.0 / maxf(0.001, fs["med"])
	var low1_fps := 1000.0 / maxf(0.001, fs["p99"])
	var min_fps := 1000.0 / maxf(0.001, fs["max"])
	var spikes16 := 0
	var spikes33 := 0
	for v in _frame_ms:
		if v > 16.67:
			spikes16 += 1
		if v > 33.33:
			spikes33 += 1

	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var alive_e := EnemyQueryCache.get_enemies().size() if EnemyQueryCache else get_tree().get_node_count_in_group("enemy")

	var summary := {
		"tag": _tag,
		"scene": _scene_path.get_file(),
		"frames": _frame_ms.size(),
		"alive_enemies": alive_e,
		"kills": _kills_total,
		"avg_fps": snappedf(avg_fps, 0.1),
		"med_fps": snappedf(med_fps, 0.1),
		"low1pct_fps": snappedf(low1_fps, 0.1),
		"min_fps": snappedf(min_fps, 0.1),
		"frame_ms_avg": snappedf(fs["avg"], 0.01),
		"frame_ms_med": snappedf(fs["med"], 0.01),
		"frame_ms_p95": snappedf(fs["p95"], 0.01),
		"frame_ms_p99": snappedf(fs["p99"], 0.01),
		"frame_ms_max": snappedf(fs["max"], 0.01),
		"spikes_gt16ms": spikes16,
		"spikes_gt33ms": spikes33,
		"proc_ms_avg": snappedf(ps["avg"], 0.01),
		"proc_ms_p95": snappedf(ps["p95"], 0.01),
		"phys_ms_avg": snappedf(ph["avg"], 0.01),
		"phys_ms_p95": snappedf(ph["p95"], 0.01),
		"phys_ms_max": snappedf(ph["max"], 0.01),
		"rcpu_ms_avg": snappedf(rc["avg"], 0.01),
		"rgpu_ms_avg": snappedf(rg["avg"], 0.01),
		"draw_calls_avg": snappedf(dc_avg, 0.1),
		"draw_calls_max": dc_max,
		"primitives_avg": int(pr_avg),
		"nodes_avg": int(nd_avg),
		"objects_avg": int(ob_avg),
		"vram_mb": snappedf(vram_mb, 0.1),
	}
	print("PERF_RESULT_JSON=" + JSON.stringify(summary))
	print("PERF_SUMMARY [%s | %s]: alive=%d kills=%d | FPS avg=%.1f med=%.1f 1%%low=%.1f min=%.1f | frame_ms avg=%.2f p95=%.2f p99=%.2f max=%.2f (spikes>16=%d >33=%d) | proc=%.2fms phys=%.2fms(max=%.2f) rcpu=%.2fms rgpu=%.2fms | draws=%.0f(max=%d) prims=%d nodes=%d" % [
		_tag, _scene_path.get_file(), alive_e, _kills_total,
		avg_fps, med_fps, low1_fps, min_fps,
		fs["avg"], fs["p95"], fs["p99"], fs["max"], spikes16, spikes33,
		ps["avg"], ph["avg"], ph["max"], rc["avg"], rg["avg"],
		dc_avg, dc_max, int(pr_avg), int(nd_avg),
	])
	get_tree().quit(0)


func _float_stats(arr: PackedFloat64Array) -> Dictionary:
	if arr.is_empty():
		return {"avg": 0.0, "med": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}
	var s := arr.duplicate()
	s.sort()
	var sum := 0.0
	for v in s:
		sum += v
	var n := s.size()
	return {
		"avg": sum / float(n),
		"med": s[n / 2],
		"p95": s[mini(n - 1, int(floor(float(n) * 0.95)))],
		"p99": s[mini(n - 1, int(floor(float(n) * 0.99)))],
		"max": s[n - 1],
	}


func _int_avg(arr: PackedInt64Array) -> float:
	if arr.is_empty():
		return 0.0
	var sum := 0
	for v in arr:
		sum += v
	return float(sum) / float(arr.size())


func _int_max(arr: PackedInt64Array) -> int:
	var m := 0
	for v in arr:
		if v > m:
			m = v
	return m

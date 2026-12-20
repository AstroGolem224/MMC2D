## bench_scenario.gd — Reproducible heavy-combat FPS, frametime & subsystem profiler.
##
## Specifically reproduces the reported drop scenario:
##   Dr. Fleisch + Biohazard Spitter + Mainframe-Stab (AktenDaemonAlly)
##   + stacked Multishot + Office Biome + dense enemies + enemy projectiles.
##
## Does NOT persist any changes to user://settings.cfg.
##
## Env vars:
##   MMC_BENCH_PROFILE  - klaus_90 | fleisch_multishot | fleisch_extreme | fleisch_spitter_only | fleisch_daemon_only
##   MMC_BENCH_ENEMIES  - Override target enemy count
##   MMC_BENCH_PROJS    - Override maintained background enemy projectile count
##   MMC_BENCH_MULTI    - Override player stats.projectile_count
##   MMC_BENCH_ATKSPD   - Override player stats.attack_speed_multiplier
##   MMC_BENCH_PIERCE   - Override player stats.projectile_pierce
##   MMC_BENCH_SPLIT    - Override player stats.projectile_split
##   MMC_BENCH_WARMUP_S - Warmup seconds (default 4.0 to let clouds/daemons reach steady state)
##   MMC_BENCH_FRAMES   - Measured frames (default 300)
##   MMC_BENCH_QUALITY  - 0=LOW, 1=MEDIUM, 2=HIGH (in-memory only, default 1)
##   MMC_BENCH_NO_VFX   - "1" to disable postprocess/scanlines in-memory for A/B
##   MMC_BENCH_TAG      - Summary tag
extends Node

var _profile: String = "fleisch_multishot"
var _scene_path: String = "res://scenes/arenas/arena_main.tscn"
var _char_path: String = "res://resources/characters/dr_fleisch_data.tres"
var _target_enemies: int = 150
var _target_enemy_projs: int = 150
var _proj_count: int = 6
var _atk_speed: float = 1.0
var _pierce: int = 0
var _split: int = 0
var _add_mainframe_stab: bool = true
var _add_bio_sucker: bool = true
var _warmup_sec: float = 4.0
var _measure_frames: int = 300
var _measure_sec: float = 0.0
var _measure_elapsed: float = 0.0
var _quality_preset: int = 1
var _tag: String = "default"
var _no_pp: bool = false
var _clear_starter: bool = false
var _extra_weapons: Array[String] = []

var _arena: Node = null
var _player: CharacterBody2D = null
var _room: Node2D = null
var _rng := RandomNumberGenerator.new()

var _phase: String = "boot"
var _elapsed: float = 0.0
var _last_frame_usec: int = 0
var _move_t: float = 0.0
var _refill_acc: float = 0.0
var _proj_refill_acc: float = 0.0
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
var _phys_active: PackedInt64Array = PackedInt64Array()
var _phys_pairs: PackedInt64Array = PackedInt64Array()
var _spawns_total: int = 0
var _kills_total: int = 0
var _bio_puddle_scene: PackedScene = preload("res://scenes/weapons/biohazard_puddle.tscn")
var _mainframe_scene: PackedScene = preload("res://scenes/weapons/mainframe_stab.tscn")
var _proj_scene: PackedScene = preload("res://scenes/weapons/enemy_projectile.tscn")
var _enemy_scenes_list: Array[PackedScene] = []
var _enemy_projs_active: Array[Node] = []

var _peak_gas: int = 0
var _peak_bio_zones: int = 0
var _peak_puddles: int = 0
var _peak_smoke: int = 0
var _peak_daemons: int = 0
var _peak_projs: int = 0
var _peak_xp: int = 0
var _peak_impacts: int = 0
var _peak_deaths: int = 0
var _peak_areas: int = 0
var _sample_acc: float = 0.0
var _saved_quality: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 0x51A7F00D

	var env_prof := OS.get_environment("MMC_BENCH_PROFILE")
	if not env_prof.is_empty():
		_profile = env_prof

	match _profile:
		"klaus_90":
			_char_path = "res://resources/characters/klaus_data.tres"
			_target_enemies = 90
			_target_enemy_projs = 0
			_proj_count = 1
			_atk_speed = 1.0
			_pierce = 0
			_split = 0
			_add_mainframe_stab = false
			_add_bio_sucker = false
			_warmup_sec = 2.0
		"fleisch_multishot":
			_char_path = "res://resources/characters/dr_fleisch_data.tres"
			_target_enemies = 150
			_target_enemy_projs = 150
			_proj_count = 6
			_atk_speed = 1.0
			_pierce = 0
			_split = 0
			_add_mainframe_stab = true
			_add_bio_sucker = true
			_warmup_sec = 4.0
		"fleisch_extreme":
			_char_path = "res://resources/characters/dr_fleisch_data.tres"
			_target_enemies = 240
			_target_enemy_projs = 250
			_proj_count = 10
			_atk_speed = 2.0
			_pierce = 2
			_split = 2
			_add_mainframe_stab = true
			_add_bio_sucker = true
			_warmup_sec = 4.5
		"fleisch_spitter_only":
			_char_path = "res://resources/characters/dr_fleisch_data.tres"
			_target_enemies = 150
			_target_enemy_projs = 150
			_proj_count = 8
			_atk_speed = 1.5
			_pierce = 1
			_split = 1
			_add_mainframe_stab = false
			_add_bio_sucker = true
			_warmup_sec = 4.0
		"fleisch_daemon_only":
			_char_path = "res://resources/characters/dr_fleisch_data.tres"
			_target_enemies = 150
			_target_enemy_projs = 0
			_proj_count = 8
			_atk_speed = 1.5
			_pierce = 0
			_split = 0
			_add_mainframe_stab = true
			_add_bio_sucker = false
			_warmup_sec = 4.0

	_apply_env_overrides()

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_vp_rid = get_viewport().get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	Engine.max_fps = 0

	if GameManager:
		GameManager.selected_character = load(_char_path) as CharacterData
	if MetaProgression and MetaProgression.runs_completed == 0:
		MetaProgression.runs_completed = 1

	# In-memory quality override (never save!)
	if SettingsManager:
		_saved_quality = SettingsManager._quality_preset
		SettingsManager._quality_preset = _quality_preset
		SettingsManager.apply_glow_quality()
	if MMCFxOverlay:
		MMCFxOverlay.set_menu_mode(false)
		MMCFxOverlay.set_postprocess_enabled(not _no_pp)
		MMCFxOverlay.set_scanlines_enabled(not _no_pp)

	if EventBus:
		EventBus.enemy_killed.connect(_on_enemy_killed)

	call_deferred("_boot_arena")


func _apply_env_overrides() -> void:
	var v: String
	v = OS.get_environment("MMC_BENCH_ENEMIES")
	if not v.is_empty(): _target_enemies = maxi(0, int(v))
	v = OS.get_environment("MMC_BENCH_PROJS")
	if not v.is_empty(): _target_enemy_projs = maxi(0, int(v))
	v = OS.get_environment("MMC_BENCH_MULTI")
	if not v.is_empty(): _proj_count = maxi(1, int(v))
	v = OS.get_environment("MMC_BENCH_ATKSPD")
	if not v.is_empty(): _atk_speed = maxf(0.1, float(v))
	v = OS.get_environment("MMC_BENCH_PIERCE")
	if not v.is_empty(): _pierce = maxi(0, int(v))
	v = OS.get_environment("MMC_BENCH_SPLIT")
	if not v.is_empty(): _split = maxi(0, int(v))
	v = OS.get_environment("MMC_BENCH_WARMUP_S")
	if not v.is_empty(): _warmup_sec = maxf(0.2, float(v))
	v = OS.get_environment("MMC_BENCH_FRAMES")
	if not v.is_empty(): _measure_frames = maxi(30, int(v))
	v = OS.get_environment("MMC_BENCH_MEASURE_S")
	if not v.is_empty(): _measure_sec = maxf(0.0, float(v))
	v = OS.get_environment("MMC_BENCH_QUALITY")
	if not v.is_empty(): _quality_preset = clampi(int(v), 0, 2)
	v = OS.get_environment("MMC_BENCH_NO_VFX")
	if v == "1": _no_pp = true
	v = OS.get_environment("MMC_BENCH_TAG")
	if not v.is_empty(): _tag = v
	v = OS.get_environment("MMC_BENCH_SCENE")
	if not v.is_empty(): _scene_path = v
	v = OS.get_environment("MMC_BENCH_CLEAR_STARTER")
	if v == "1": _clear_starter = true
	v = OS.get_environment("MMC_BENCH_NO_DAEMON")
	if v == "1": _add_mainframe_stab = false
	v = OS.get_environment("MMC_BENCH_NO_SUCKER")
	if v == "1": _add_bio_sucker = false
	v = OS.get_environment("MMC_BENCH_EXTRA_WEAPON")
	if not v.is_empty():
		for part in v.split(",", false):
			var wp := part.strip_edges()
			if not wp.is_empty():
				if not wp.begins_with("res://"):
					wp = "res://scenes/weapons/" + wp
				if not wp.ends_with(".tscn"):
					wp += ".tscn"
				_extra_weapons.append(wp)


func _on_enemy_killed(_e: Node, pos: Vector2) -> void:
	_kills_total += 1
	if _add_bio_sucker and is_instance_valid(_arena):
		BiohazardPuddle.spawn_or_merge(_arena, pos, 30.0, _bio_puddle_scene)


func _boot_arena() -> void:
	var packed := load(_scene_path) as PackedScene
	if packed == null:
		push_error("BENCH_SCENARIO: Failed to load scene: %s" % _scene_path)
		get_tree().quit(2)
		return

	_arena = packed.instantiate()
	get_tree().root.add_child(_arena)
	get_tree().current_scene = _arena

	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0

	# Disconnect modal/death handlers so benchmark stays live in-arena
	if EventBus:
		for sig_pair in [
			[EventBus.player_leveled_up, _arena, "_on_player_leveled_up"],
			[EventBus.player_died, _arena, "_on_player_died"],
		]:
			var sig: Signal = sig_pair[0]
			var target: Object = sig_pair[1]
			var mname: String = sig_pair[2]
			if target.has_method(mname):
				var cb := Callable(target, mname)
				if sig.is_connected(cb):
					sig.disconnect(cb)

	_room = _arena.get_node_or_null("Room") as Node2D
	if _arena.get("player") is CharacterBody2D:
		_player = _arena.get("player") as CharacterBody2D
	elif _room:
		_player = _room.get_node_or_null("Player") as CharacterBody2D

	_keep_player_godmode()
	_configure_player_build()

	if _arena.has_method("_get_enemy_scenes"):
		var dict: Dictionary = _arena.call("_get_enemy_scenes")
		for k in dict.keys():
			var ks := str(k)
			if ks.contains("boss") or ks.contains("mech") or ks.contains("elite") or ks.contains("karen") or ks.contains("fleischwolf") or ks in ["pl_schrottgolem", "pl_aktenvernichter"]:
				continue
			if OS.get_environment("MMC_BENCH_TRASH_ONLY") == "1":
				if ks in ["hr_manager", "compliance_officer", "performance_reviewer", "abteilungsleiter"]:
					continue
			var sc = dict[k]
			if sc is PackedScene:
				var rpath := (sc as PackedScene).resource_path.to_lower()
				if rpath.contains("boss") or rpath.contains("fleischwolf"):
					continue
				_enemy_scenes_list.append(sc)
	if _enemy_scenes_list.is_empty():
		var fallback := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
		if fallback:
			_enemy_scenes_list.append(fallback)

	_refill_enemies(_target_enemies, _target_enemies)
	_refill_enemy_projs(_target_enemy_projs)

	_phase = "warmup"
	_elapsed = 0.0
	_last_frame_usec = 0
	print("SCENARIO_BOOT profile=%s tag=%s char=%s enemies=%d eprojs=%d multi=%d atkspd=%.2f pierce=%d split=%d daemon=%s sucker=%s qual=%d display=%s" % [
		_profile, _tag, _char_path.get_file(), _target_enemies, _target_enemy_projs,
		_proj_count, _atk_speed, _pierce, _split, str(_add_mainframe_stab), str(_add_bio_sucker),
		_quality_preset, DisplayServer.get_name(),
	])


func _configure_player_build() -> void:
	if not is_instance_valid(_player):
		return
	var st = _player.get("stats")
	if st:
		st.projectile_count = _proj_count
		st.attack_speed_multiplier = _atk_speed
		st.projectile_pierce = _pierce
		st.projectile_split = _split
		# Keep enemies alive briefly during biohazard spam so density stays high,
		# while still letting real kills happen regularly for BiohazardPuddle / DeathVFX / XPGem.
		if _profile != "klaus_90":
			st.damage_multiplier = 0.65
	var wm := _player.get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		if _profile == "fleisch_daemon_only" or _clear_starter:
			wm.clear_weapons()
		for wp in _extra_weapons:
			var wsc := load(wp) as PackedScene
			if wsc:
				var w := wsc.instantiate() as WeaponBase
				if w:
					wm.add_weapon(w, true)
					if "_spawn_timer" in w:
						w.set("_spawn_timer", 0.05)
			else:
				push_warning("BENCH_SCENARIO: extra weapon failed to load: %s" % wp)
		if _add_mainframe_stab and _mainframe_scene:
			var stab := _mainframe_scene.instantiate() as WeaponBase
			if stab:
				wm.add_weapon(stab, true)
				# Force immediate first daemon wave during warmup
				if "_spawn_timer" in stab:
					stab.set("_spawn_timer", 0.05)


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


func _refill_enemies(cap: int, max_batch: int = 30) -> void:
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
			pos = map_data.find_safe_spawn_position(ppos, 420.0, 260.0)
		else:
			var ang := _rng.randf() * TAU
			var dist := _rng.randf_range(220.0, 480.0)
			pos = ppos + Vector2(cos(ang), sin(ang)) * dist
		e.global_position = pos
		_room.add_child(e)
		_spawns_total += 1
		added += 1
	if added > 0 and EnemyQueryCache:
		EnemyQueryCache.invalidate()


func _refill_enemy_projs(cap: int) -> void:
	if cap <= 0 or _proj_scene == null or not is_instance_valid(_arena) or not is_instance_valid(_player):
		return
	var alive: Array[Node] = []
	for p in _enemy_projs_active:
		if is_instance_valid(p) and (p as Node).is_inside_tree() and (p as CanvasItem).visible:
			alive.append(p)
	_enemy_projs_active = alive
	var need := cap - _enemy_projs_active.size()
	if need <= 0:
		return
	var ppos := _player.global_position
	for i in mini(need, 60):
		var pr := Projectile.acquire(_proj_scene)
		if pr == null:
			continue
		pr.max_distance = 1400.0
		_arena.add_child(pr)
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(120.0, 520.0)
		pr.global_position = ppos + Vector2(cos(ang), sin(ang)) * dist
		pr.launch(Vector2.RIGHT.rotated(_rng.randf() * TAU), 1.0, 220.0)
		_enemy_projs_active.append(pr)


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


func _sample_scene_counts() -> void:
	var gas := 0
	var bioz := 0
	var puddles := 0
	var smoke := 0
	var daemons := 0
	var projs := 0
	var xp := 0
	var impacts := 0
	var deaths := 0
	var areas := 0
	var stack: Array[Node] = [_arena]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is Area2D:
			areas += 1
		if n is Gas9Cloud:
			gas += 1
		elif n is BiohazardZone:
			bioz += 1
		elif n is BiohazardPuddle:
			puddles += 1
		elif n is GroundSmoke:
			smoke += 1
		elif n is AktenDaemonAlly:
			daemons += 1
		elif n is Projectile:
			projs += 1
		elif n is XPGem:
			xp += 1
		elif n is ImpactVFX:
			impacts += 1
		elif n.is_in_group("death_vfx"):
			deaths += 1
		for ch in n.get_children():
			stack.append(ch)
	_peak_gas = maxi(_peak_gas, gas)
	_peak_bio_zones = maxi(_peak_bio_zones, bioz)
	_peak_puddles = maxi(_peak_puddles, puddles)
	_peak_smoke = maxi(_peak_smoke, smoke)
	_peak_daemons = maxi(_peak_daemons, daemons)
	_peak_projs = maxi(_peak_projs, projs)
	_peak_xp = maxi(_peak_xp, xp)
	_peak_impacts = maxi(_peak_impacts, impacts)
	_peak_deaths = maxi(_peak_deaths, deaths)
	_peak_areas = maxi(_peak_areas, areas)


func _process(delta: float) -> void:
	if _phase == "boot" or _phase == "done":
		return
	if Engine.max_fps != 0:
		Engine.max_fps = 0

	_drive_player_input(delta)

	_refill_acc += delta
	if _refill_acc >= 0.25:
		_refill_acc = 0.0
		_refill_enemies(_target_enemies, 30)

	_proj_refill_acc += delta
	if _proj_refill_acc >= 0.25:
		_proj_refill_acc = 0.0
		_refill_enemy_projs(_target_enemy_projs)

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
			_phys_active.clear()
			_phys_pairs.clear()
			_kills_total = 0
			_peak_gas = 0
			_peak_bio_zones = 0
			_peak_puddles = 0
			_peak_smoke = 0
			_peak_daemons = 0
			_peak_projs = 0
			_peak_xp = 0
			_peak_impacts = 0
			_peak_deaths = 0
			_peak_areas = 0
			_sample_acc = 0.0
			_measure_elapsed = 0.0
			_apply_diag_off()
			if DisplayServer.get_name() != "headless":
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
		return

	if _phase == "measure":
		_measure_elapsed += delta
		_sample_acc += delta
		if _sample_acc >= 0.5:
			_sample_acc = 0.0
			_sample_scene_counts()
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
			_phys_active.append(int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)))
			_phys_pairs.append(int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)))
		_last_frame_usec = now_usec

		if (_measure_sec > 0.0 and _measure_elapsed >= _measure_sec) or (_measure_sec <= 0.0 and _frame_ms.size() >= _measure_frames):
			_finish()


func _apply_diag_off() -> void:
	var cfg := OS.get_environment("MMC_DIAG_OFF")
	if cfg.is_empty() or not is_instance_valid(_arena):
		return
	var parts := cfg.split(",")
	if "flow" in parts and is_instance_valid(WrapFlowField.active):
		WrapFlowField.active.set_physics_process(false)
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
	if "dmgnum" in parts and SettingsManager:
		SettingsManager.set("_show_damage_numbers", false)
	var stack: Array[Node] = [_arena]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if "enemies_phys" in parts and n is EnemyBase:
			n.set_physics_process(false)
		if "enemies_vis" in parts and n is EnemyBase:
			(n as CanvasItem).visible = false
		if "projs_phys" in parts and n is Projectile:
			n.set_physics_process(false)
		if "daemons_phys" in parts and n is AktenDaemonAlly:
			n.set_physics_process(false)
		if "daemons_proc" in parts and n is AktenDaemonAlly:
			n.set_process(false)
		if "status_proc" in parts and n is StatusEffectComponent:
			n.set_process(false)
		if "gems_phys" in parts and n is XPGem:
			(n as Area2D).monitoring = false
			(n as Area2D).monitorable = false
		if "hp_ov" in parts and n is EnemyHealthBarOverlay:
			n.set_process(false)
			(n as CanvasItem).visible = false
		if "st_ov" in parts and n is StatusIconOverlay:
			n.set_process(false)
			(n as CanvasItem).visible = false
		if "hud" in parts and n.name == "HUD":
			n.set_process(false)
			if n is CanvasItem: (n as CanvasItem).visible = false
		for ch in n.get_children():
			stack.append(ch)


func _count_dict_pool(d: Dictionary) -> int:
	var total := 0
	for k in d.keys():
		var arr = d[k]
		if arr is Array:
			total += arr.size()
	return total


func _dump_node_breakdown() -> void:
	var counts: Dictionary = {}
	var stack: Array[Node] = [_arena]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		var scr := n.get_script() as Script
		var key := n.get_class()
		if scr != null and not scr.resource_path.is_empty():
			key = "%s(%s)" % [key, scr.resource_path.get_file()]
		counts[key] = int(counts.get(key, 0)) + 1
		for ch in n.get_children():
			stack.append(ch)
	var pairs: Array = []
	for k in counts.keys():
		pairs.append([int(counts[k]), str(k)])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var top_parts: Array[String] = []
	for i in mini(16, pairs.size()):
		top_parts.append("%s=%d" % [pairs[i][1], pairs[i][0]])
	var pooled_total := _count_dict_pool(Projectile._pool) + ImpactVFX._pool.size() + XPGem._pool.size() \
		+ MeatcoinPickup._pool.size() + Gas9Cloud._pool.size() + BiohazardZone._pool.size() + BiohazardPuddle._pool.size()
	print("SCENARIO_POOLS proj=%d imp=%d xp=%d coin=%d gas=%d bioz=%d pud=%d total_pooled=%d | destructibles=%d proj_vfx=%d" % [
		_count_dict_pool(Projectile._pool), ImpactVFX._pool.size(), XPGem._pool.size(),
		MeatcoinPickup._pool.size(), Gas9Cloud._pool.size(), BiohazardZone._pool.size(), BiohazardPuddle._pool.size(),
		pooled_total, DestructibleDecoration._active.size(), Projectile._active_vfx_count,
	])
	print("SCENARIO_TOP_NODES " + " | ".join(top_parts))


func _dump_draw_breakdown() -> void:
	var draws_by_z: Dictionary = {}
	var stack: Array[Node] = [_arena]
	var tex_by_z: Dictionary = {}
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if not is_instance_valid(n):
			continue
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
			if n is Sprite2D and (n as Sprite2D).texture != null:
				var sp := n as Sprite2D
				var zi := sp.z_index if not sp.z_as_relative else (sp.get_parent() as CanvasItem).z_index + sp.z_index if sp.get_parent() is CanvasItem else sp.z_index
				var bucket := "z_actor" if (zi > -4090 and zi < 4096) else ("z_%d" % zi)
				draws_by_z[bucket] = int(draws_by_z.get(bucket, 0)) + 1
				var tpath := sp.texture.resource_path.get_file()
				if tpath.is_empty(): tpath = "proc"
				var tkey := "%s:%s" % [bucket, tpath]
				tex_by_z[tkey] = int(tex_by_z.get(tkey, 0)) + 1
			elif n is Label or n is ColorRect or n is CPUParticles2D or n is GPUParticles2D:
				var k := "node:%s" % n.get_class()
				draws_by_z[k] = int(draws_by_z.get(k, 0)) + 1
		for ch in n.get_children():
			stack.append(ch)
	var zp: Array = []
	for k in draws_by_z.keys(): zp.append([int(draws_by_z[k]), str(k)])
	zp.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var zout: Array[String] = []
	for i in mini(12, zp.size()): zout.append("%s=%d" % [zp[i][1], zp[i][0]])
	print("SCENARIO_VISIBLE_BY_Z " + " | ".join(zout))
	var tp: Array = []
	for k in tex_by_z.keys(): tp.append([int(tex_by_z[k]), str(k)])
	tp.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var tout: Array[String] = []
	for i in mini(14, tp.size()): tout.append("%s=%d" % [tp[i][1], tp[i][0]])
	print("SCENARIO_TOP_TEX " + " | ".join(tout))


func _finish() -> void:
	_phase = "done"
	_sample_scene_counts()
	if OS.get_environment("MMC_BENCH_DUMP") == "1":
		_dump_node_breakdown()
		_dump_draw_breakdown()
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
	var pa_avg := _int_avg(_phys_active)
	var pp_avg := _int_avg(_phys_pairs)
	var pp_max := _int_max(_phys_pairs)

	var avg_fps := 1000.0 / maxf(0.001, fs["avg"])
	var med_fps := 1000.0 / maxf(0.001, fs["med"])
	var low1_fps := 1000.0 / maxf(0.001, fs["p99"])
	var min_fps := 1000.0 / maxf(0.001, fs["max"])
	var spikes16 := 0
	var spikes33 := 0
	for v in _frame_ms:
		if v > 16.67: spikes16 += 1
		if v > 33.33: spikes33 += 1

	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var alive_e := EnemyQueryCache.get_enemies().size() if EnemyQueryCache else get_tree().get_node_count_in_group("enemy")
	var kps := float(_kills_total) / maxf(0.001, _measure_elapsed)

	var summary := {
		"tag": _tag,
		"profile": _profile,
		"display": DisplayServer.get_name(),
		"frames": _frame_ms.size(),
		"measure_s": snappedf(_measure_elapsed, 0.01),
		"alive_enemies": alive_e,
		"kills": _kills_total,
		"kills_per_s": snappedf(kps, 0.1),
		"avg_fps": snappedf(avg_fps, 0.1),
		"med_fps": snappedf(med_fps, 0.1),
		"low1pct_fps": snappedf(low1_fps, 0.1),
		"min_fps": snappedf(min_fps, 0.1),
		"frame_ms_avg": snappedf(fs["avg"], 0.01),
		"frame_ms_p95": snappedf(fs["p95"], 0.01),
		"frame_ms_p99": snappedf(fs["p99"], 0.01),
		"frame_ms_max": snappedf(fs["max"], 0.01),
		"spikes_gt16": spikes16,
		"spikes_gt33": spikes33,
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
		"phys_active_avg": snappedf(pa_avg, 0.1),
		"phys_pairs_avg": snappedf(pp_avg, 0.1),
		"phys_pairs_max": pp_max,
		"peak_gas": _peak_gas,
		"peak_bio_zones": _peak_bio_zones,
		"peak_puddles": _peak_puddles,
		"peak_smoke": _peak_smoke,
		"peak_daemons": _peak_daemons,
		"peak_projs": _peak_projs,
		"peak_xp": _peak_xp,
		"peak_impacts": _peak_impacts,
		"peak_deaths": _peak_deaths,
		"peak_areas": _peak_areas,
		"vram_mb": snappedf(vram_mb, 0.1),
		"mem_mb": snappedf(mem_mb, 0.1),
		"orphans": orphans,
	}
	print("SCENARIO_JSON=" + JSON.stringify(summary))
	print("SCENARIO_SUMMARY [%s | %s | %s]: dur=%.2fs frames=%d alive=%d kills=%d(%.1f/s) | FPS avg=%.1f 1%%low=%.1f min=%.1f | frame avg=%.2f p95=%.2f p99=%.2f max=%.2f (>16=%d >33=%d) | proc=%.2f(p95=%.2f) phys=%.2f(p95=%.2f max=%.2f) rcpu=%.2f rgpu=%.2f | draws=%.0f(max=%d) prims=%d | pActive=%.0f pPairs=%.0f(max=%d) | nodes=%.0f orphans=%d mem=%.1fMB vram=%.1fMB | peaks gas=%d bioz=%d pud=%d smk=%d dmn=%d prj=%d xp=%d imp=%d dth=%d area=%d" % [
		_tag, _profile, DisplayServer.get_name(), _measure_elapsed, _frame_ms.size(), alive_e, _kills_total, kps,
		avg_fps, low1_fps, min_fps,
		fs["avg"], fs["p95"], fs["p99"], fs["max"], spikes16, spikes33,
		ps["avg"], ps["p95"], ph["avg"], ph["p95"], ph["max"], rc["avg"], rg["avg"],
		dc_avg, dc_max, int(pr_avg),
		pa_avg, pp_avg, pp_max,
		nd_avg, orphans, mem_mb, vram_mb,
		_peak_gas, _peak_bio_zones, _peak_puddles, _peak_smoke, _peak_daemons,
		_peak_projs, _peak_xp, _peak_impacts, _peak_deaths, _peak_areas,
	])
	var shot_path := OS.get_environment("MMC_BENCH_SHOT")
	if not shot_path.is_empty() and DisplayServer.get_name() != "headless":
		var img := get_viewport().get_texture().get_image()
		if img != null and not img.is_empty():
			img.save_png(shot_path)
			print("SCENARIO_SHOT=%s (%dx%d)" % [shot_path, img.get_width(), img.get_height()])
	get_tree().quit(0)


func _float_stats(arr: PackedFloat64Array) -> Dictionary:
	if arr.is_empty():
		return {"avg": 0.0, "med": 0.0, "p95": 0.0, "p99": 0.0, "max": 0.0}
	var s := arr.duplicate()
	s.sort()
	var sum := 0.0
	for v in s: sum += v
	var n := s.size()
	return {
		"avg": sum / float(n),
		"med": s[n / 2],
		"p95": s[mini(n - 1, int(floor(float(n) * 0.95)))],
		"p99": s[mini(n - 1, int(floor(float(n) * 0.99)))],
		"max": s[n - 1],
	}


func _int_avg(arr: PackedInt64Array) -> float:
	if arr.is_empty(): return 0.0
	var sum := 0
	for v in arr: sum += v
	return float(sum) / float(arr.size())


func _int_max(arr: PackedInt64Array) -> int:
	var m := 0
	for v in arr:
		if v > m: m = v
	return m

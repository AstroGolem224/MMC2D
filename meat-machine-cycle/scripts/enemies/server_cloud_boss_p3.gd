class_name ServerCloudBossP3
extends EnemyBase

signal phase_changed(phase: int)

const _PROJ_SCENE := preload("res://scenes/weapons/en1_proj_voidcube.tscn")
const _DS_KORRUMPIERT := preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn")
const _DS_INTEGRITAET := preload("res://scenes/enemies/09_cloud/ds_integritaet.tscn")
const _DS_DATENPAKET := preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn")
const _GROUND_SMOKE := preload("res://scenes/vfx/ground_smoke.tscn")

const HP: float = 7500.0
const MOVE_SPEED_BASE: float = 30.0

const CASCADE_COOLDOWN_P1 := 2.8
const CASCADE_COOLDOWN_P2 := 1.8
const BEAM_COOLDOWN_P1 := 7.5
const BEAM_COOLDOWN_P2 := 4.5
const BLACK_HOLE_COOLDOWN_P1 := 12.0
const BLACK_HOLE_COOLDOWN_P2 := 7.0
const MINION_COOLDOWN_P1 := 10.0
const MINION_COOLDOWN_P2 := 6.0
const COLLAPSE_COOLDOWN := 18.0

var current_phase: int = 1

var _cascade_timer: float = 0.0
var _beam_timer: float = 0.0
var _black_hole_timer: float = 0.0
var _minion_timer: float = 0.0
var _collapse_timer: float = 0.0

var _is_beaming: bool = false
var _is_black_hole: bool = false
var _is_collapsing: bool = false
var _dying: bool = false

var _active_beams: Array[Line2D] = []
var _pulse_tween: Tween = null
## Squash & Stretch des Sprites waehrend das Schwarze Loch aktiv ist.
var _squash_tween: Tween = null
var _sprite_base_scale: Vector2 = Vector2.ONE
## Weiss-Aufladung des Bosskerns waehrend Reality Collapse.
var _core_charge_tween: Tween = null
## Reality-Collapse-Slow (stacking-sicher: merkt exakt die verlangsamten CharacterStats
## pro Spieler, sodass Zielwechsel/Tod niemals einen anderen Spieler um /0.3 beschleunigt).
var _collapse_slowed: bool = false
var _collapse_slowed_stats: Dictionary = {}  ## player instance_id -> CharacterStats
## Collapse-Zone als Member, damit sie beim Boss-Tod mitten im Collapse freigegeben wird
## (sonst Waisen-Node in der Szene, wenn die Coroutine vorzeitig abbricht).
var _collapse_area: Area2D = null


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	if enemy_data:
		enemy_data = enemy_data.duplicate()
		enemy_data.move_speed = MOVE_SPEED_BASE
	modulate = Color(0.8, 0.05, 0.2, 1.0)

	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	_start_pulse_tween(Color(0.8, 0.05, 0.2, 1.0), Color(0.2, 0.0, 0.05, 1.0))

	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return

	var hc := get_node_or_null("HealthComponent") as HealthComponent
	if hc and EventBus:
		EventBus.boss_spawned.emit(self, hc.max_hp, "DAS VOID-PROTOKOLL")


var _pulse_color_a: Color = Color(0.8, 0.05, 0.2, 1.0)
var _pulse_color_b: Color = Color(0.2, 0.0, 0.05, 1.0)


func _on_reduced_motion_changed(enabled: bool) -> void:
	if enabled:
		if _pulse_tween and _pulse_tween.is_valid():
			_pulse_tween.kill()
			_pulse_tween = null
		if _squash_tween and _squash_tween.is_valid():
			_squash_tween.kill()
			_squash_tween = null
		modulate = _pulse_color_a
		if is_instance_valid(sprite):
			sprite.scale = _sprite_base_scale
	elif not _dying:
		_start_pulse_tween(_pulse_color_a, _pulse_color_b)


func _start_pulse_tween(color_a: Color, color_b: Color) -> void:
	_pulse_color_a = color_a
	_pulse_color_b = color_b
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	if _dying or (SettingsManager and SettingsManager.get_reduced_motion()):
		modulate = color_a
		return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(self, "modulate", color_b, 1.2).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(self, "modulate", color_a, 1.2).set_ease(Tween.EASE_IN_OUT)


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _dying:
		return
	_cascade_timer += delta
	var cascade_cd := CASCADE_COOLDOWN_P1 if current_phase == 1 else CASCADE_COOLDOWN_P2
	if _cascade_timer >= cascade_cd:
		_cascade_timer = 0.0
		_fire_void_cascade()

	if not _is_beaming:
		_beam_timer += delta
		var beam_cd := BEAM_COOLDOWN_P1 if current_phase == 1 else BEAM_COOLDOWN_P2
		if _beam_timer >= beam_cd:
			_beam_timer = 0.0
			_trigger_void_beam()

	if not _is_black_hole:
		_black_hole_timer += delta
		var black_hole_cd := BLACK_HOLE_COOLDOWN_P1 if current_phase == 1 else BLACK_HOLE_COOLDOWN_P2
		if _black_hole_timer >= black_hole_cd:
			_black_hole_timer = 0.0
			_trigger_black_hole()

	_minion_timer += delta
	var minion_cd := MINION_COOLDOWN_P1 if current_phase == 1 else MINION_COOLDOWN_P2
	if _minion_timer >= minion_cd:
		_minion_timer = 0.0
		_summon_void_minions()

	if current_phase == 2 and not _is_collapsing:
		_collapse_timer += delta
		if _collapse_timer >= COLLAPSE_COOLDOWN:
			_collapse_timer = 0.0
			_trigger_reality_collapse()


func _fire_void_cascade() -> void:
	if not _get_target():
		return
	var count := 20
	for i in count:
		var angle := TAU * i / float(count)
		var dir := Vector2(cos(angle), sin(angle))
		var proj := Projectile.acquire(_PROJ_SCENE)
		if proj == null or not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		var proj_sprite := proj.get_node_or_null("Sprite2D")
		if proj_sprite:
			proj_sprite.modulate = Color(0.9, 0.05, 0.15)
		proj.launch(dir, 14.0 * outgoing_damage_multiplier, 80.0)


func _trigger_void_beam() -> void:
	if _is_beaming or _dying:
		return
	_is_beaming = true
	_do_void_beam_coroutine()


func _do_void_beam_coroutine() -> void:
	if not _get_target():
		_is_beaming = false
		return

	const LASER_LENGTH := 500.0
	const TELEGRAPH_TIME := 1.5
	const ACTIVE_TIME := 1.2

	var start_angle := get_direction_to_player().angle()

	var telegraph := Line2D.new()
	telegraph.width = 4.0
	telegraph.default_color = Color(1.0, 0.5, 0.0, 0.7)
	telegraph.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
	telegraph.rotation = start_angle
	add_child(telegraph)
	_active_beams.append(telegraph)

	var tw_tel := create_tween()
	tw_tel.tween_property(telegraph, "rotation",
		start_angle + TAU, TELEGRAPH_TIME)

	await tw_tel.finished
	if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
		if is_instance_valid(telegraph):
			_active_beams.erase(telegraph)
			telegraph.queue_free()
		_is_beaming = false
		return
	if _dying:
		if is_instance_valid(telegraph):
			_active_beams.erase(telegraph)
			telegraph.queue_free()
		_is_beaming = false
		return

	_active_beams.erase(telegraph)
	if is_instance_valid(telegraph):
		telegraph.queue_free()

	var beam := Line2D.new()
	beam.width = 20.0
	beam.default_color = Color(1.0, 0.05, 0.05, 0.95)
	beam.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
	beam.rotation = start_angle + TAU
	add_child(beam)
	_active_beams.append(beam)

	var tw_beam := create_tween()
	tw_beam.tween_property(beam, "rotation",
		start_angle + TAU + TAU, ACTIVE_TIME)

	# PERF-12: throttle damage check to 10 Hz (~12 checks) instead of every frame (~72).
	# Beam rotation is Tween-driven and stays smooth; only damage detection is coarsened.
	const DMG_INTERVAL := 0.1
	var elapsed := 0.0
	var dmg_cooldown := 0.0
	while elapsed < ACTIVE_TIME:
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			if is_instance_valid(beam):
				_active_beams.erase(beam)
				beam.queue_free()
			_is_beaming = false
			return
		var dt := get_process_delta_time()
		elapsed += dt
		dmg_cooldown -= dt
		if dmg_cooldown <= 0.0 and is_instance_valid(beam):
			dmg_cooldown = DMG_INTERVAL
			var beam_dir := Vector2(cos(beam.global_rotation), sin(beam.global_rotation))
			for p in EnemyBase.get_live_players(target):
				var to_player := p.global_position - global_position
				var dist_sq := to_player.length_squared()
				if dist_sq >= LASER_LENGTH * LASER_LENGTH:
					continue
				if dist_sq < 0.0001 or beam_dir.dot(to_player / sqrt(dist_sq)) > 0.97:
					_damage_player_node(p, 35.0)
		var tree := get_tree()
		if not tree:
			break
		await tree.process_frame
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			if is_instance_valid(beam):
				_active_beams.erase(beam)
				beam.queue_free()
			_is_beaming = false
			return

	_active_beams.erase(beam)
	if is_instance_valid(beam):
		beam.queue_free()

	_is_beaming = false


func _trigger_black_hole() -> void:
	if _dying:
		return
	_is_black_hole = true
	_do_black_hole_coroutine()


## Kosmisches Schwarzes Loch: zieht den Spieler unaufhaltsam ins Zentrum (PULL) und macht
## Kernschaden. Begleitet vom Squash&Stretch des Sprites (Gravitationskraft mechanisch).
func _do_black_hole_coroutine() -> void:
	if not is_inside_tree() or _dying:
		_is_black_hole = false
		return
	var root := get_tree().current_scene
	if not root:
		_is_black_hole = false
		return

	_show_boss_quote("GRAVITATIONS-SINGULARITÄT")

	## Vortex-Visual: dunkle, gegenlaeufig rotierende Ringe am Boss-Zentrum.
	var vortex := Node2D.new()
	vortex.z_as_relative = false
	vortex.z_index = 40
	add_child(vortex)
	var rings: Array[Line2D] = []
	for r in 3:
		var ring := Line2D.new()
		ring.width = 4.0 - float(r) * 0.8
		ring.default_color = Color(0.4, 0.0, 0.5, 0.7 - float(r) * 0.15)
		ring.closed = true
		var ring_pts := PackedVector2Array()
		var ring_radius := 40.0 + float(r) * 45.0
		for i in 28:
			var a := TAU * i / 28.0
			ring_pts.append(Vector2(cos(a), sin(a)) * ring_radius)
		ring.points = ring_pts
		vortex.add_child(ring)
		rings.append(ring)

	_start_squash_stretch()

	const DURATION := 4.0
	const PULL_SPEED := 115.0  # px/s — "unaufhaltsam", mit eigener move_speed teils kompensierbar
	const CORE_RADIUS := 65.0
	const DMG_INTERVAL := 0.5

	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var elapsed := 0.0
	var dmg_acc := 0.0
	while elapsed < DURATION:
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			_stop_squash_stretch()
			if is_instance_valid(vortex):
				vortex.queue_free()
			_is_black_hole = false
			return
		var dt := get_process_delta_time()
		elapsed += dt
		if not reduced_motion:
			for ri in rings.size():
				if is_instance_valid(rings[ri]):
					rings[ri].rotation += dt * (1.5 if ri % 2 == 0 else -1.5)
		dmg_acc += dt
		var do_tick := dmg_acc >= DMG_INTERVAL
		if do_tick:
			dmg_acc -= DMG_INTERVAL
		for p in EnemyBase.get_live_players(target):
			var to_center := global_position - p.global_position
			var dist := to_center.length()
			if dist > 4.0:
				var pull_dir := to_center / dist
				if p.has_method("add_external_pull"):
					# Physik-Kanal (move_and_slide) respektiert Waende und Cloud void_chasm.
					p.add_external_pull(pull_dir * PULL_SPEED)
				else:
					var step := pull_dir * PULL_SPEED * dt
					var next_pos := p.global_position + step
					if WrapMapData.active_map_data == null or WrapMapData.active_map_data.is_point_walkable(next_pos, 16.0):
						p.global_position += step
			if do_tick and dist <= CORE_RADIUS:
				_damage_player_node(p, 30.0)
		var tree := get_tree()
		if not tree:
			break
		await tree.process_frame
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			_stop_squash_stretch()
			if is_instance_valid(vortex):
				vortex.queue_free()
			_is_black_hole = false
			return

	_stop_squash_stretch()
	if is_instance_valid(vortex):
		var tw := vortex.create_tween()
		tw.tween_property(vortex, "modulate:a", 0.0, 0.3)
		tw.tween_callback(vortex.queue_free)

	_is_black_hole = false


## Squash & Stretch: Sprite zyklisch auf X +15% / Y -15% und zurueck. Skaliert NUR den
## Sprite-Node (nicht self → die Hitbox bliebe sonst mit-skaliert).
func _start_squash_stretch() -> void:
	if not sprite or not (sprite is Node2D):
		return
	var sp := sprite as Node2D
	_sprite_base_scale = sp.scale
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
		_squash_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	var stretched := Vector2(_sprite_base_scale.x * 1.15, _sprite_base_scale.y * 0.85)
	_squash_tween = create_tween().set_loops()
	_squash_tween.tween_property(sp, "scale", stretched, 0.35).set_trans(Tween.TRANS_SINE)
	_squash_tween.tween_property(sp, "scale", _sprite_base_scale, 0.35).set_trans(Tween.TRANS_SINE)


func _stop_squash_stretch() -> void:
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = null
	if sprite and sprite is Node2D:
		(sprite as Node2D).scale = _sprite_base_scale


func _summon_void_minions() -> void:
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	if not root:
		return

	var red_tint := Color(1.0, 0.4, 0.4)
	var spawns := [
		[_DS_KORRUMPIERT, 3],
		[_DS_INTEGRITAET, 2],
		[_DS_DATENPAKET, 1],
	]
	var total := 0
	for entry in spawns:
		var count: int = entry[1]
		for i in count:
			var minion := (entry[0] as PackedScene).instantiate() as Node2D
			var angle := TAU * total / 6.0
			var spawn_pos := global_position + Vector2(cos(angle), sin(angle)) * 90.0
			if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
				spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 60.0, 140.0, 28.0)
			minion.position = spawn_pos
			if not EnemyBase.spawn_into_scene(get_tree(), minion):
				return
			minion.modulate = red_tint
			total += 1


func _trigger_reality_collapse() -> void:
	if _dying or not _get_target():
		return
	_is_collapsing = true
	_do_reality_collapse_coroutine()


func _do_reality_collapse_coroutine() -> void:
	if not is_inside_tree() or _dying:
		_is_collapsing = false
		return
	_show_boss_quote("REALITÄT KOLLABIERT")

	var root := get_tree().current_scene
	if not root:
		_is_collapsing = false
		return

	## Dichter, prozedural scrollender Nebel ueber die Arena (ground_smoke.gd).
	_spawn_collapse_fog(root)
	## Exponierter Bosskern laedt fuer die bevorstehende Entladung gleissend weiss auf.
	_start_core_charge()

	if is_instance_valid(_collapse_area):
		_collapse_area.queue_free()
	_collapse_area = Area2D.new()
	if not EnemyBase.spawn_into_scene(get_tree(), _collapse_area):
		_collapse_area = null
		_is_collapsing = false
		return
	_collapse_area.global_position = global_position

	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(0.6, 0.0, 0.1, 0.4)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0
		pts.append(Vector2(cos(a), sin(a)) * 300.0)
	ring.points = pts
	_collapse_area.add_child(ring)

	const DURATION := 4.0
	const DAMAGE_INTERVAL := 1.0
	const SLOW_RADIUS := 300.0
	## Prozentualer Schaden pro Tick — basierend auf der maximalen Spieler-HP (Spec).
	## Vorher faelschlich auf Boss-max_hp (≈600/Tick = Instakill); jetzt 8% der Player-Max-HP.
	const COLLAPSE_HP_PCT := 0.08

	var elapsed := 0.0
	var dmg_acc := 0.0

	while elapsed < DURATION:
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			_restore_all_collapse_slows()
			return
		var dt := get_process_delta_time()
		elapsed += dt
		dmg_acc += dt

		var do_tick := dmg_acc >= DAMAGE_INTERVAL
		if do_tick:
			dmg_acc -= DAMAGE_INTERVAL

		var inside_ids: Dictionary = {}
		if is_instance_valid(_collapse_area):
			var area_pos := _collapse_area.global_position
			for p in EnemyBase.get_live_players(target):
				if p.global_position.distance_to(area_pos) <= SLOW_RADIUS:
					var pid := p.get_instance_id()
					inside_ids[pid] = true
					_apply_collapse_slow_for(p)
					if do_tick:
						_damage_player_node(p, _player_max_hp_for(p) * COLLAPSE_HP_PCT)

		for pid in _collapse_slowed_stats.keys():
			if not inside_ids.has(pid):
				_restore_collapse_slow_id(pid)

		var tree := get_tree()
		if not tree:
			break
		await tree.process_frame
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			_restore_all_collapse_slows()
			return

	_restore_all_collapse_slows()
	_stop_core_charge()

	if is_instance_valid(_collapse_area):
		_collapse_area.queue_free()
	_collapse_area = null

	_is_collapsing = false


## Reality-Collapse-Slow ueber stats.move_speed (×0.3). Der Player-Body hat KEIN
## move_speed_multiplier (das war der alte No-op-Bug) — Slow MUSS ueber stats laufen.
const COLLAPSE_SLOW: float = 0.3

func _apply_collapse_slow_for(player_node: Node2D) -> void:
	if not is_instance_valid(player_node):
		return
	var pid := player_node.get_instance_id()
	if _collapse_slowed_stats.has(pid):
		return
	var st: CharacterStats = player_node.get("stats") as CharacterStats
	if not st:
		return
	st.move_speed *= COLLAPSE_SLOW
	_collapse_slowed_stats[pid] = st
	_collapse_slowed = true


func _restore_collapse_slow_id(pid: int) -> void:
	if not _collapse_slowed_stats.has(pid):
		return
	var st_raw: Variant = _collapse_slowed_stats[pid]
	_collapse_slowed_stats.erase(pid)
	if is_instance_valid(st_raw) and st_raw is CharacterStats:
		(st_raw as CharacterStats).move_speed /= COLLAPSE_SLOW
	_collapse_slowed = not _collapse_slowed_stats.is_empty()


func _restore_all_collapse_slows() -> void:
	for pid in _collapse_slowed_stats.keys():
		_restore_collapse_slow_id(pid)
	_collapse_slowed_stats.clear()
	_collapse_slowed = false


func _set_collapse_slow(on: bool) -> void:
	if on:
		_apply_collapse_slow_for(target)
	else:
		_restore_all_collapse_slows()


## Maximale Spieler-HP (Autoritaet: stats.max_hp, Fallback HealthComponent, sonst 100).
func _player_max_hp() -> float:
	return _player_max_hp_for(target)


func _player_max_hp_for(player_node: Node2D) -> float:
	if is_instance_valid(player_node):
		var st: CharacterStats = player_node.get("stats") as CharacterStats
		if st and st.max_hp > 0.0:
			return st.max_hp
		var hc := player_node.get_node_or_null("HealthComponent") as HealthComponent
		if hc and hc.max_hp > 0.0:
			return hc.max_hp
	return 100.0


## Dichter Nebel ueber die Arena: mehrere ground_smoke-Instanzen verteilt um den Boss.
func _spawn_collapse_fog(root: Node) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	for i in 6:
		var smoke := _GROUND_SMOKE.instantiate()
		root.add_child(smoke)
		var ang := TAU * float(i) / 6.0
		smoke.global_position = global_position + Vector2(cos(ang), sin(ang)) * randf_range(120.0, 360.0)
		if smoke is CanvasItem:
			(smoke as CanvasItem).modulate.a *= vfx_scale
		if smoke.has_method("setup"):
			smoke.setup(240.0, 5.0)


## Bosskern laedt gleissend weiss auf (Entladungs-Telegraph). Pausiert den Phasen-Puls.
func _start_core_charge() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	if _core_charge_tween and _core_charge_tween.is_valid():
		_core_charge_tween.kill()
		_core_charge_tween = null
	var target_col := Color(1.4, 1.4, 1.4, 1.0) if (SettingsManager and SettingsManager.get_reduced_motion()) else Color(3.0, 3.0, 3.0, 1.0)
	_core_charge_tween = create_tween()
	_core_charge_tween.tween_property(self, "modulate", target_col, 1.5).set_ease(Tween.EASE_IN)


func _stop_core_charge() -> void:
	if _core_charge_tween and _core_charge_tween.is_valid():
		_core_charge_tween.kill()
	_core_charge_tween = null
	## Phasen-Puls wieder aufnehmen (Phase 2 = orange).
	if current_phase >= 2:
		_start_pulse_tween(Color(1.0, 0.3, 0.0, 1.0), Color(0.4, 0.05, 0.0, 1.0))
	else:
		_start_pulse_tween(Color(0.8, 0.05, 0.2, 1.0), Color(0.2, 0.0, 0.05, 1.0))


func _on_health_changed(_old: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(_old, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)

	if current_phase == 1 and max_hp > 0.0 and new_val > 0.0 and new_val <= max_hp * 0.5:
		_enter_phase_2(max_hp)


func _enter_phase_2(_max_hp: float) -> void:
	current_phase = 2

	_do_screen_flash(Color(0.5, 0.0, 0.0, 0.9), 1.2)
	_show_boss_quote("SINGULARITÄTS-PROTOKOLL AKTIVIERT")

	var simulate: bool = not CoopManager or CoopManager.should_simulate()
	if simulate:
		if enemy_data:
			enemy_data.move_speed = MOVE_SPEED_BASE * 1.5
		_cascade_timer = 0.0
		_beam_timer = 0.0
		_black_hole_timer = 0.0
		_minion_timer = 0.0
		_collapse_timer = 0.0

	_start_pulse_tween(Color(1.0, 0.3, 0.0, 1.0), Color(0.4, 0.05, 0.0, 1.0))

	phase_changed.emit(2)


func _exit_tree() -> void:
	_dying = true
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	_cleanup_beams()
	_cleanup_p3_effects()
	super._exit_tree()


## Stirbt der Boss mitten im Collapse/Black-Hole: Player-Slow zuruecknehmen (sonst
## bleibt stats.move_speed permanent reduziert) und Tweens killen.
func _cleanup_p3_effects() -> void:
	_restore_all_collapse_slows()
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
	_pulse_tween = null
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = null
	if _core_charge_tween and _core_charge_tween.is_valid():
		_core_charge_tween.kill()
	_core_charge_tween = null
	if is_instance_valid(_collapse_area):
		_collapse_area.queue_free()
		_collapse_area = null


func _on_died() -> void:
	_dying = true
	_cleanup_beams()
	_cleanup_p3_effects()
	_do_screen_flash(Color(1.0, 1.0, 1.0, 1.0), 2.5)
	_show_boss_quote("PROTOKOLL... BEENDET.")
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()


func _cleanup_beams() -> void:
	for beam in _active_beams:
		if is_instance_valid(beam):
			beam.queue_free()
	_active_beams.clear()


func _do_screen_flash(color: Color, duration: float) -> void:
	# GD-REV P1.3 / ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion).
	ScreenFX.flash(self, color, duration)


func _show_boss_quote(text: String) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.0, 0.0, 0.9)
	sb.set_content_margin_all(10.0)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_color = Color(0.9, 0.1, 0.1)
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	panel.add_child(label)
	panel.position = Vector2(90.0, -120.0)
	panel.z_index = 100
	add_child(panel)
	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(panel.queue_free)


func _damage_player(amount: float) -> void:
	_damage_player_node(target, amount)


func _damage_player_node(player_node: Node2D, amount: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not EnemyBase.is_live_player(player_node):
		return
	## SWARM-BUG-04: Player-Pfad statt direkter HealthComponent-Zugriff.
	if player_node.has_method("take_damage"):
		player_node.take_damage(amount * outgoing_damage_multiplier, self)

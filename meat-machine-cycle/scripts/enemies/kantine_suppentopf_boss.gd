class_name KantineSuppentopfBoss
extends EnemyBase

const _PROJ_SCENE := preload("res://scenes/weapons/kantine_cauldron_projectile.tscn")
const _MINION_SCENE := preload("res://scenes/enemies/04_cafeteria/kt_meat_grinder.tscn")

const PROJ_DMG_P1 := 9.0
const PROJ_DMG_P2 := 13.0
const PROJ_DMG_P3 := 16.0
const PROJ_SPEED := 145.0
const SLAM_DMG := 18.0
const SLAM_RADIUS := 100.0
const STEAM_TELEGRAPH := 0.9

var _current_phase: int = 1
var _shoot_timer: float = 0.0
var _minion_timer: float = 0.0
var _slam_timer: float = 0.0
var _carpet_timer: float = 0.0
var _base_move_speed: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# Geteilte enemy_data-.tres nicht mutieren: _advance_phase schreibt in move_speed,
	# ohne Kopie persistiert der Multiplikator über Spawns/Runs hinweg (wie ceo_mech, Bug #4).
	if enemy_data:
		enemy_data = enemy_data.duplicate()
		_base_move_speed = enemy_data.move_speed
	sprite = get_node_or_null("Sprite2D")
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var hc := get_node_or_null("HealthComponent")
	if hc:
		EventBus.boss_spawned.emit(self, hc.max_hp, "SUPPENTOPF-UNGETÜM")
	SFX.play("boss_spawn" if SFX.has_sound("boss_spawn") else "explosion", -1.0)
	MusicManager.play_boss()


func _physics_process(delta: float) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		super._physics_process(delta)
		return
	if health_component and health_component.is_dead:
		return
	var tgt := _get_target()
	if not tgt:
		return

	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var dir := get_navigation_direction_to_player()
	var spd := (enemy_data.move_speed * move_speed_multiplier) if enemy_data else (55.0 * move_speed_multiplier)
	velocity = dir * spd * decoration_speed_multiplier
	move_and_slide()

	_shoot_timer -= delta
	_minion_timer -= delta
	_slam_timer -= delta
	_carpet_timer -= delta

	match _current_phase:
		1:
			if _shoot_timer <= 0.0:
				_shoot_timer = 4.5
				_fire_soup_fan(5, deg_to_rad(34.0), PROJ_DMG_P1)
			if _minion_timer <= 0.0:
				_minion_timer = 14.0
				_spawn_minions(2, 4)
		2:
			if _shoot_timer <= 0.0:
				_shoot_timer = 3.0
				_fire_soup_fan(7, deg_to_rad(34.0), PROJ_DMG_P2)
			if _slam_timer <= 0.0:
				_slam_timer = 5.5
				_steam_explosion(tgt.global_position)
		3:
			if _shoot_timer <= 0.0:
				_shoot_timer = 2.2
				_fire_radial_ring(9, PROJ_DMG_P3)
			if _carpet_timer <= 0.0:
				_carpet_timer = 3.8
				_steam_carpet()
			if _minion_timer <= 0.0:
				_minion_timer = 9.0
				_spawn_minions(3, 9999)


func _on_health_changed(old: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _current_phase == 1 and pct <= 0.60:
		_advance_phase(2)
	if _current_phase == 2 and pct <= 0.30:
		_advance_phase(3)


func _on_died() -> void:
	_cleanup_markers()
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()


func _advance_phase(new_phase: int) -> void:
	_current_phase = new_phase
	var simulate: bool = not CoopManager or CoopManager.should_simulate()
	if simulate:
		_shoot_timer = 0.0
	match new_phase:
		2:
			if simulate and enemy_data:
				enemy_data.move_speed = _base_move_speed * 1.5
			_glitch_flash(Color(1.0, 0.4, 0.0))
			_show_phase_quote("Heute auf der Karte: IHR UNTERGANG")
		3:
			if simulate and enemy_data:
				enemy_data.move_speed = _base_move_speed * 1.05
			_shock_flash(Color(1.0, 0.0, 0.0))
			_show_phase_quote("WARNUNG: SIEDEPUNKT ÜBERSCHRITTEN")


func _fire_soup_fan(count: int, spread: float, dmg: float) -> void:
	if not _get_target():
		return
	var base_dir := get_direction_to_player()
	var base_angle := base_dir.angle()
	var half := spread * (count - 1) / 2.0
	for i in count:
		var angle := base_angle - half + spread * i
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null or not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		proj.launch(dir, dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _fire_radial_ring(count: int, dmg: float) -> void:
	if not _get_target():
		return
	for i in count:
		var angle := TAU * i / float(count)
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null or not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		proj.launch(dir, dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _steam_explosion(pos: Vector2) -> void:
	_steam_strike(pos, SLAM_DMG, SLAM_RADIUS, Color(0.7, 0.9, 1.0, 0.9), true)


func _steam_carpet() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	for i in 4:
		var offset := Vector2(randf_range(-180.0, 180.0), randf_range(-180.0, 180.0))
		var pos := tgt.global_position + offset
		_steam_strike(pos, SLAM_DMG * 0.8, SLAM_RADIUS * 0.85, Color(0.6, 0.9, 1.0, 0.85), false)


## Telegraph + Impact als Coroutine: Position ist eingefroren, der Warn-Ring pulsiert
## STEAM_TELEGRAPH lang — erst danach fällt der Schaden (vorher war er instant und
## damit nicht ausweichbar).
func _steam_strike(pos: Vector2, dmg: float, radius: float, color: Color, flash: bool) -> void:
	var root := get_tree().current_scene
	if not root:
		return
	var ring := _spawn_warning_ring(pos, radius, color, root)
	await get_tree().create_timer(STEAM_TELEGRAPH).timeout
	if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
		return
	root = get_tree().current_scene
	if not root:
		return
	var impact_pos := ring.global_position if is_instance_valid(ring) else pos
	_spawn_aoe_ring(impact_pos, radius, color, root)
	_damage_player_at(impact_pos, dmg, radius)
	if flash:
		_screen_flash(Color(0.8, 0.8, 1.0, 0.25), 0.3)


var _active_markers: Array[Node] = []


## Pulsierender Warn-Ring (Muster: server_cloud_boss_p1._spawn_warning_ring); räumt sich
## sowohl sofort beim Boss-Tod als auch über den eigenen Tween selbst auf.
func _spawn_warning_ring(pos: Vector2, radius: float, color: Color, root: Node) -> Line2D:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return null
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var ring := Line2D.new()
	ring.global_position = pos
	ring.width = 3.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * vfx_scale)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	ring.points = pts
	root.add_child(ring)
	_active_markers.append(ring)
	var tw := ring.create_tween().bind_node(ring)
	if SettingsManager and SettingsManager.get_reduced_motion():
		ring.modulate.a = 0.85
		tw.tween_interval(STEAM_TELEGRAPH + 0.05)
	else:
		for i in 3:
			tw.tween_property(ring, "modulate:a", 0.2, STEAM_TELEGRAPH / 6.0)
			tw.tween_property(ring, "modulate:a", 1.0, STEAM_TELEGRAPH / 6.0)
		tw.tween_interval(0.05)
	tw.tween_callback(func():
		_active_markers.erase(ring)
		if is_instance_valid(ring):
			ring.queue_free()
	)
	return ring


func _cleanup_markers() -> void:
	for m in _active_markers:
		if is_instance_valid(m):
			m.queue_free()
	_active_markers.clear()


func _exit_tree() -> void:
	_cleanup_markers()
	super._exit_tree()


func _spawn_minions(count: int, cap: int) -> void:
	if health_component and health_component.is_dead:
		return
	var active := get_tree().get_nodes_in_group("kt_meat_grinder").size()
	if active >= cap:
		return
	for i in count:
		if active + i >= cap:
			break
		var m: Node2D = _MINION_SCENE.instantiate() as Node2D
		m.add_to_group(&"kt_meat_grinder")
		var spawn_pos := global_position + Vector2(randf_range(-80.0, 80.0), randf_range(-80.0, 80.0))
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
			spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 50.0, 140.0, 28.0)
		m.position = spawn_pos
		if not EnemyBase.spawn_into_scene(get_tree(), m):
			break


func _spawn_aoe_ring(pos: Vector2, radius: float, color: Color, root: Node) -> void:
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var ring := Line2D.new()
	ring.global_position = pos
	ring.width = 3.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * vfx_scale)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 8.0)
	ring.points = pts
	root.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE * (radius / 8.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)


func _damage_player_at(pos: Vector2, dmg: float, radius: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	dmg *= outgoing_damage_multiplier
	var r_sq := radius * radius
	for p in EnemyBase.get_live_players(target):
		if p.global_position.distance_squared_to(pos) <= r_sq:
			# Über target.take_damage statt HealthComponent direkt, damit die
			# Spieler-Schadenspipeline (Events/Stats) greift.
			if p == target and target.has_method("take_damage"):
				target.take_damage(dmg, self)
			elif p.has_method("take_damage"):
				p.take_damage(dmg, self)


func _damage_player(damage: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not EnemyBase.is_live_player(target):
		return
	## SWARM-BUG-04: Player-Pfad statt direkter HealthComponent-Zugriff.
	if target.has_method("take_damage"):
		target.take_damage(damage * outgoing_damage_multiplier, self)


func _screen_flash(flash_color: Color, duration: float) -> void:
	# GD-REV P1.3 / ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion).
	ScreenFX.flash(self, flash_color, duration)


func _show_phase_quote(text: String) -> void:
	print("[SuppentopfBoss] ", text)


func _glitch_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.08)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)


func _shock_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.06)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.22)

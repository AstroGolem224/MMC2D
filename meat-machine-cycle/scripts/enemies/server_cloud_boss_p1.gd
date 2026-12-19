class_name ServerCloudBossP1
extends EnemyBase

signal phase_transition_ready

const _PROJ_SCENE := preload("res://scenes/weapons/en1_proj_voidcube.tscn")
const _DS_KORRUMPIERT := preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn")
const _DS_INTEGRITAET := preload("res://scenes/enemies/09_cloud/ds_integritaet.tscn")
const _CORRUPTION_PUDDLE := preload("res://scenes/weapons/corruption_puddle.tscn")
const _SHIELD_SCENE := preload("res://scenes/enemies/09_cloud/korruption_schild.tscn")

const HP: float = 5000.0
const MOVE_SPEED_OVERRIDE: float = 48.0

## Pfuetzen-Cap — "dauerhaft" mit Obergrenze, sonst flutet die Bombe die Arena.
const MAX_PUDDLES: int = 8
## Schutz-Sphaeren: alle SHIELD_COOLDOWN s ein frischer Pulk (nur wenn keiner mehr lebt).
const SHIELD_COOLDOWN: float = 15.0
const SHIELD_COUNT: int = 4
## Schadensreduktion des Bosses solange >=1 Schild lebt (nicht 0.0 → kein Soft-Lock).
const SHIELDED_DR: float = 0.1

var _stream_timer: float = 0.0
var _firewall_timer: float = 0.0
var _firewall_delay: float = 8.0
var _bomb_timer: float = 0.0
var _minion_timer: float = 0.0
var _shield_timer: float = 0.0

var _is_firewalling: bool = false
var _dying: bool = false
var _pulse_tween: Tween = null
var _active_beams: Array[Line2D] = []
var _active_warning_rings: Array[Node] = []
var _shields: Array[Node] = []
var _puddles: Array[Node] = []


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	if enemy_data:
		enemy_data = enemy_data.duplicate()
		enemy_data.move_speed = MOVE_SPEED_OVERRIDE
	modulate = Color(1.0, 1.2, 1.4)

	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	_sync_pulse_tween()

	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return

	var hc := get_node_or_null("HealthComponent") as HealthComponent
	if hc and EventBus:
		EventBus.boss_spawned.emit(self, hc.max_hp, "DIE KORRUPTION")


func _on_reduced_motion_changed(_enabled: bool) -> void:
	_sync_pulse_tween()


func _sync_pulse_tween() -> void:
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	modulate = Color(1.0, 1.2, 1.4)
	if _dying or (SettingsManager and SettingsManager.get_reduced_motion()):
		return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(self, "modulate", Color(1.4, 1.6, 1.8), 1.0).set_ease(Tween.EASE_IN_OUT)
	_pulse_tween.tween_property(self, "modulate", Color(1.0, 1.2, 1.4), 1.0).set_ease(Tween.EASE_IN_OUT)


## PERF-08: _physics_process for deterministic timing (was _process).
func _physics_process(delta: float) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		super._physics_process(delta)
		return
	if _dying:
		return
	_stream_timer += delta
	if _stream_timer >= 3.5:
		_stream_timer = 0.0
		_fire_data_stream()

	if _firewall_delay > 0.0:
		_firewall_delay -= delta
	else:
		_firewall_timer += delta
		if _firewall_timer >= 6.0 and not _is_firewalling:
			_firewall_timer = 0.0
			_trigger_firewall()

	_bomb_timer += delta
	if _bomb_timer >= 7.0:
		_bomb_timer = 0.0
		_trigger_corruption_bomb()

	_minion_timer += delta
	if _minion_timer >= 12.0:
		_minion_timer = 0.0
		_summon_data_minions()

	## Schutz-Sphaeren nur nachschieben, wenn der alte Pulk komplett zerstoert ist.
	_shield_timer += delta
	if _shield_timer >= SHIELD_COOLDOWN and _shields.is_empty():
		_shield_timer = 0.0
		_summon_shields()


func _fire_data_stream() -> void:
	if not _get_target():
		return
	# PERF-08: batch-spawn across 4 frames (4 per frame) instead of 16 in one frame.
	_do_spawn_stream_batched()


func _do_spawn_stream_batched() -> void:
	var dir_to_player := get_direction_to_player()
	var base_angle := dir_to_player.angle()
	var spread := deg_to_rad(90.0)
	const COUNT := 16
	const BATCH := 4
	var root := get_tree().current_scene
	if not root:
		return
	for i in COUNT:
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			return
		var t := float(i) / float(COUNT - 1)
		var angle := base_angle - spread * 0.5 + spread * t
		var dir := Vector2(cos(angle), sin(angle))
		var proj := Projectile.acquire(_PROJ_SCENE)
		if proj == null or not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		var proj_sprite := proj.get_node_or_null("Sprite2D")
		if proj_sprite:
			proj_sprite.modulate = Color(0.6, 1.0, 1.4)
		proj.launch(dir, 12.0 * outgoing_damage_multiplier, 220.0)
		if (i + 1) % BATCH == 0 and i < COUNT - 1:
			await get_tree().process_frame
			if not is_instance_valid(self) or not is_inside_tree() or _dying:
				return


func _trigger_firewall() -> void:
	_is_firewalling = true
	_do_firewall_coroutine()


func _do_firewall_coroutine() -> void:
	if not _get_target():
		_is_firewalling = false
		return

	const BEAM_COUNT := 3
	const TELEGRAPH_TIME := 1.2
	const ACTIVE_TIME := 0.8
	const LASER_LENGTH := 400.0

	var start_angles: Array[float] = []
	for i in BEAM_COUNT:
		start_angles.append(deg_to_rad(float(i) * 120.0))

	var telegraphs: Array[Line2D] = []
	for i in BEAM_COUNT:
		var beam := Line2D.new()
		beam.width = 4.0
		beam.default_color = Color(1.0, 0.6, 0.0, 0.7)
		beam.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
		beam.rotation = start_angles[i]
		add_child(beam)
		telegraphs.append(beam)
		_active_beams.append(beam)

	var tw := create_tween()
	for i in BEAM_COUNT:
		tw.parallel().tween_property(telegraphs[i], "rotation",
			start_angles[i] + deg_to_rad(180.0), TELEGRAPH_TIME)

	await tw.finished
	if not is_instance_valid(self) or not is_inside_tree() or _dying:
		for beam in telegraphs:
			if is_instance_valid(beam):
				_active_beams.erase(beam)
				beam.queue_free()
		_is_firewalling = false
		return

	for beam in telegraphs:
		if is_instance_valid(beam):
			_active_beams.erase(beam)
			beam.queue_free()
	telegraphs.clear()

	var active_beams_local: Array[Line2D] = []
	for i in BEAM_COUNT:
		var beam := Line2D.new()
		beam.width = 14.0
		beam.default_color = Color(1.0, 0.1, 0.1, 0.9)
		beam.points = PackedVector2Array([Vector2.ZERO, Vector2(LASER_LENGTH, 0.0)])
		beam.rotation = start_angles[i] + deg_to_rad(180.0)
		add_child(beam)
		active_beams_local.append(beam)
		_active_beams.append(beam)

	var end_angles_active: Array[float] = []
	for i in BEAM_COUNT:
		end_angles_active.append(start_angles[i] + deg_to_rad(360.0))

	var tw2 := create_tween()
	for i in BEAM_COUNT:
		tw2.parallel().tween_property(active_beams_local[i], "rotation",
			end_angles_active[i], ACTIVE_TIME)

	# PERF-08: throttle damage check to 10 Hz instead of every frame (~8 checks vs ~48).
	const DMG_INTERVAL := 0.1
	var dmg_timer := 0.0
	var dmg_cooldown := 0.0
	while dmg_timer < ACTIVE_TIME:
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			break
		var dt := get_process_delta_time()
		dmg_timer += dt
		dmg_cooldown -= dt
		if dmg_cooldown <= 0.0:
			dmg_cooldown = DMG_INTERVAL
			var live_players := EnemyBase.get_live_players(target)
			for p in live_players:
				var to_player := p.global_position - global_position
				var dist_sq := to_player.length_squared()
				if dist_sq >= LASER_LENGTH * LASER_LENGTH:
					continue
				var hit := dist_sq < 0.0001
				if not hit:
					var to_player_norm := to_player / sqrt(dist_sq)
					for beam in active_beams_local:
						if not is_instance_valid(beam):
							continue
						var beam_dir := Vector2(cos(beam.global_rotation), sin(beam.global_rotation))
						if beam_dir.dot(to_player_norm) > 0.97:
							hit = true
							break
				if hit:
					if p == target:
						_damage_player(22.0 * outgoing_damage_multiplier)
					else:
						_damage_player_node(p, 22.0 * outgoing_damage_multiplier)
		var tree := get_tree()
		if not tree:
			break
		await tree.process_frame
		if not is_instance_valid(self) or not is_inside_tree() or _dying:
			for beam in active_beams_local:
				if is_instance_valid(beam):
					_active_beams.erase(beam)
					beam.queue_free()
			_is_firewalling = false
			return

	if tw2 and tw2.is_valid() and tw2.is_running():
		await tw2.finished
	if not is_instance_valid(self) or not is_inside_tree() or _dying:
		for beam in active_beams_local:
			if is_instance_valid(beam):
				_active_beams.erase(beam)
				beam.queue_free()
		_is_firewalling = false
		return

	for beam in active_beams_local:
		if is_instance_valid(beam):
			_active_beams.erase(beam)
			beam.queue_free()

	_is_firewalling = false


func _trigger_corruption_bomb() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	for i in 5:
		var offset := Vector2(randf_range(-200.0, 200.0), randf_range(-200.0, 200.0))
		var pos := tgt.global_position + offset
		_spawn_warning_ring(pos, 60.0, Color(0.2, 0.9, 1.0, 0.6), 16.0)


func _spawn_warning_ring(pos: Vector2, radius: float, color: Color, dmg: float) -> void:
	if _dying:
		return
	var root := get_tree().current_scene
	if not root:
		return

	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var ring := Line2D.new()
	ring.global_position = pos
	ring.width = 3.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * vfx_scale)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a)) * (radius * 0.5))
	ring.points = pts
	if not EnemyBase.spawn_into_scene(get_tree(), ring):
		return
	_active_warning_rings.append(ring)

	var pulse_tw: Tween = null
	if not (SettingsManager and SettingsManager.get_reduced_motion()):
		pulse_tw = ring.create_tween().set_loops(4).bind_node(ring)
		pulse_tw.tween_property(ring, "modulate:a", 0.2, 0.1)
		pulse_tw.tween_property(ring, "modulate:a", 1.0, 0.1)
	var ttl := ring.create_tween().bind_node(ring)
	ttl.tween_interval(0.95)
	ttl.tween_callback(ring.queue_free)

	await get_tree().create_timer(0.8).timeout
	_active_warning_rings.erase(ring)
	if not is_instance_valid(ring):
		return
	if pulse_tw and pulse_tw.is_valid():
		pulse_tw.kill()
	if not is_instance_valid(self) or not is_inside_tree() or _dying:
		ring.queue_free()
		return

	var impact_pos := ring.global_position
	_spawn_aoe_ring(impact_pos, radius, color, dmg)
	## Die Bombe hinterlaesst aetzenden Datenmuell: eine persistente Korruptions-Pfuetze.
	_spawn_corruption_puddle(impact_pos)
	ring.queue_free()


func _spawn_aoe_ring(pos: Vector2, radius: float, color: Color, dmg: float) -> void:
	for p in EnemyBase.get_live_players(target):
		if p.global_position.distance_to(pos) <= radius:
			_damage_player_node(p, dmg)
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
	if not EnemyBase.spawn_into_scene(get_tree(), ring):
		return
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE * (radius / 8.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)


func _summon_data_minions() -> void:
	for i in 4:
		var minion := _DS_KORRUMPIERT.instantiate() as Node2D
		var angle := TAU * i / 4.0
		var spawn_pos := global_position + Vector2(cos(angle), sin(angle)) * 80.0
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
			spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 55.0, 140.0, 28.0)
		minion.position = spawn_pos
		if not EnemyBase.spawn_into_scene(get_tree(), minion):
			return

	for i in 2:
		var minion := _DS_INTEGRITAET.instantiate() as Node2D
		var angle := TAU * i / 2.0 + PI * 0.25
		var spawn_pos := global_position + Vector2(cos(angle), sin(angle)) * 100.0
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
			spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 65.0, 160.0, 28.0)
		minion.position = spawn_pos
		if not EnemyBase.spawn_into_scene(get_tree(), minion):
			return


## Persistente Korruptions-Pfuetze mit Cap: aelteste wird gefreed, sobald MAX_PUDDLES
## ueberschritten — sonst kleistert die Bombe ueber die Zeit die ganze Arena zu.
func _spawn_corruption_puddle(pos: Vector2) -> void:
	var puddle := _CORRUPTION_PUDDLE.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), puddle):
		return
	puddle.global_position = pos
	# M5 Koop: Hazard für Clients sichtbar machen (visuelle Kopie; Schaden bleibt host-autoritativ
	# über Overlap-Damage + Spieler-HP-Sync). Läuft nur host-seitig (Boss-AI host-only).
	if CoopManager.is_coop() and CoopManager.is_host():
		var _arena := get_tree().get_first_node_in_group("wave_arena")
		if _arena and _arena.has_method("_coop_spawn_effect"):
			_arena.call("_coop_spawn_effect", _CORRUPTION_PUDDLE.resource_path, pos, {})
	_puddles.append(puddle)
	## Tote Eintraege ausmisten (Pfuetzen self-expiren nach LIFETIME). Expliziter Loop statt
	## .filter(): typisiertes Lambda auf Array[Node] wirft zur Laufzeit + .filter() liefert
	## untypisiertes Array zurueck (kann nicht an Array[Node] zugewiesen werden).
	var alive_puddles: Array[Node] = []
	for p in _puddles:
		if is_instance_valid(p):
			alive_puddles.append(p)
	_puddles = alive_puddles
	while _puddles.size() > MAX_PUDDLES:
		var oldest: Node = _puddles.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()


## Schutz-Sphaeren beschwoeren: orbitierender Pulk. Solange >=1 lebt, ist der Boss
## stark schadensreduziert (special_damage_multiplier) — alle zerstoeren = exposed.
func _summon_shields() -> void:
	## Expliziter Loop statt .filter() (typisiertes Lambda/Array[Node]-Footgun, s. _spawn_corruption_puddle).
	var alive_shields: Array[Node] = []
	for s in _shields:
		if is_instance_valid(s):
			alive_shields.append(s)
	_shields = alive_shields
	for i in SHIELD_COUNT:
		var shield := _SHIELD_SCENE.instantiate()
		var angle := TAU * float(i) / float(SHIELD_COUNT)
		if not EnemyBase.spawn_into_scene(get_tree(), shield):
			## break statt return: bereits gespawnte Schilde aktivieren unten trotzdem die DR
			## (sonst orbitieren 1-3 Schilde, aber der Boss bliebe ungeschützt).
			break
		shield.global_position = global_position + Vector2(cos(angle), sin(angle)) * 95.0
		if shield.has_method("setup"):
			shield.setup(self, angle, 95.0, 1.4)
		if shield.has_signal("shield_destroyed"):
			shield.shield_destroyed.connect(_on_shield_destroyed.bind(shield))
		_shields.append(shield)
	if not _shields.is_empty():
		special_damage_multiplier = SHIELDED_DR


func _on_shield_destroyed(shield: Node) -> void:
	_shields.erase(shield)
	if _shields.is_empty():
		special_damage_multiplier = 1.0
		_shield_timer = 0.0  # Re-Summon-Cooldown startet erst jetzt (nach dem Break).
		_do_screen_flash(Color(0.2, 1.0, 1.0, 0.4), 0.4)


func _cleanup_shields() -> void:
	for s in _shields:
		if is_instance_valid(s):
			s.queue_free()
	_shields.clear()
	special_damage_multiplier = 1.0


func _on_health_changed(_old: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(_old, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)


func _exit_tree() -> void:
	_dying = true
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
			and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	_cleanup_beams()
	_cleanup_warning_rings()
	_cleanup_shields()
	super._exit_tree()


func _on_died() -> void:
	_dying = true
	if _pulse_tween and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	_cleanup_beams()
	_cleanup_warning_rings()
	_cleanup_shields()
	_do_screen_flash(Color(1.0, 1.0, 1.0, 0.95), 1.5)
	phase_transition_ready.emit()
	super._on_died()


func _cleanup_warning_rings() -> void:
	for ring in _active_warning_rings:
		if is_instance_valid(ring):
			ring.queue_free()
	_active_warning_rings.clear()


func _cleanup_beams() -> void:
	for beam in _active_beams:
		if is_instance_valid(beam):
			beam.queue_free()
	_active_beams.clear()


func _do_screen_flash(color: Color, duration: float) -> void:
	# GD-REV P1.3 / ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion).
	ScreenFX.flash(self, color, duration)


func _damage_player(amount: float) -> void:
	_damage_player_node(target, amount)


func _damage_player_node(player_node: Node2D, amount: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not EnemyBase.is_live_player(player_node):
		return
	## SWARM-BUG-04: Player-Pfad statt direkter HealthComponent-Zugriff.
	if player_node.has_method("take_damage"):
		player_node.take_damage(amount, self)

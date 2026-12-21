## ceo_mech.gd — CEO-Mech Boss-Fight (GDD §10)
## Phase 1 (100–50%): Laser-Sweep + Projektil-Salve
## Phase 2 (50–20%): Speed +50%, Cubicle Drones, Ground Slam
## Phase 3 (<20%):   Goldener Fallschirm — Aerial Bombardment

class_name CEOMech
extends EnemyBase

signal phase_changed(phase: int)

const WALK_FPS: float = 8.0
const WALK_TOTAL_FRAMES: int = 9
## Walk-Sheet 3x3 Grid in row-major (Godot-Default) — 9 Walk-Frames (0–8).
## Wird in allen Phasen verwendet (Hauptsprite); Phase-Indication via FPS-Skalierung
## und Phase-3-Modulate-Tween statt Sprite-Swap.
const WALK_FRAME_ORDER: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
## FPS pro Phase — späte Phasen wirken intensiver/frenetischer ohne separates Sheet.
const PHASE_WALK_FPS: Array[float] = [8.0, 12.0, 16.0]
const _BOSS_PROJECTILE_SCENE := preload("res://scenes/weapons/en1_proj_rocket.tscn")
const _DRONE_SCENE := preload("res://scenes/enemies/01_office/cubicle_drone.tscn")
## Phase-1-Laser-Sweep: dediziertes Lasercutter-Asset (roter Schnittstrahl, 1781×173)
## statt der frueher zweckentfremdeten Paperstorm-Textur. Der symmetrische Beam braucht
## keinen Flip-Hack mehr — Bewegung kommt jetzt aus Aufladen (Telegraph) + Flackern (aktiv).
const _LASERCUTTER_TEX := preload("res://assets/weapons/CEO_Mech_lasercutter.png")
## Phase-Glow Shader: addiert pulsierende Farbe auf das Sprite ab Phase 2.
const _PHASE_GLOW_SHADER := preload("res://assets/shaders/ceo_mech_phase_glow.gdshader")
const _COLOR_PHASE2_GLOW: Color = Color(1.0, 0.5, 0.0, 1.0)   # orange — "Eskalation"
const _COLOR_PHASE3_GLOW: Color = Color(1.0, 0.15, 0.05, 1.0) # rot — "Endphase"
const _PHASE3_PULSE_SPEED: float = 4.0                         # Phase 3 pulst schneller

const LASER_LENGTH: float = 380.0
const LASER_DMG: float = 18.0
const SALVO_DMG: float = 8.0
## GDD: radiale 8er-Projektilsalve (vorher 4 gezielte).
const SALVO_COUNT: int = 8
## Phase 2: Cubicle Drones werden regelmaessig als Kugelfaenger nachgerufen (vorher einmalig).
const DRONE_RESPAWN_INTERVAL: float = 12.0
const SLAM_RADIUS: float = 120.0
const SLAM_DMG: float = 22.0
const BOMB_RADIUS: float = 60.0
const BOMB_DMG: float = 30.0
const BOMB_TELEGRAPH: float = 2.0          ## Vorwarnzeit = Fallzeit der Bombe
const BOMB_FALL_HEIGHT: float = 720.0      ## Starthöhe der fallenden Bombe über dem Ziel (px)
const BOMB_DISPLAY_SIZE: float = 96.0      ## Ziel-Durchmesser am Einschlag (px)
const _BOMB_TEX := preload("res://assets/weapons/CEO_Mech_Bomb_ v2.png")
const UNTOUCHABLE_COOLDOWN: float = 10.0
const _UNTOUCHABLE_AURA_RADIUS: float = 78.0

## Phase config: [speed_mult, laser_interval, salvo_interval]
const PHASE_CONFIG: Array = [
	[1.0, 7.0, 3.5],
	[1.5, 5.0, 2.5],
	[1.0, 0.0, 0.0],
]

const PHASE_QUOTES: Array[String] = [
	"",
	"Das eskaliere ich jetzt!",
	"IHR SEID ALLE GEFEUERT!",
]

var current_phase: int = 1
var _base_move_speed: float = 0.0
var _walk_sprite: Sprite2D
var _frame_timer: float = 0.0
var _current_fps: float = WALK_FPS
var _walk_step: int = 0

var _laser_timer: float = 5.0
var _salvo_timer: float = 2.5
var _slam_timer: float = 8.0
var _drone_respawn_timer: float = DRONE_RESPAWN_INTERVAL
var _laser_dmg_cooldown: float = 0.0

var _is_attacking: bool = false
var _is_aerial: bool = false
var _drones_spawned: bool = false
var _phase3_loop_active: bool = false
var _phase3_tween: Tween = null
var _aerial_up_tween: Tween = null
var _aerial_down_tween: Tween = null
var _untouchable_tween: Tween = null
var _slam_glow_tween: Tween = null
var _untouchable_aura: Node2D = null
var _dying: bool = false
var _active_beams: Array[Sprite2D] = []
var _active_bomb_nodes: Array[Node] = []
var _phase_glow_speed: float = 0.0

@onready var explosion_vfx: Sprite2D = get_node_or_null("ExplosionVFX")


## BUG-06: MMCHud calls this to get the correct pip count for multi-phase bosses.
func get_total_phases() -> int:
	return PHASE_CONFIG.size()


func get_phase_thresholds() -> Array[float]:
	return [0.50, 0.20]


## Setzt das Phase-Glow ShaderMaterial auf den Hauptsprite. Erzeugt bei jedem
## Aufruf ein neues Material, damit Phase-2 und Phase-3 nicht uniformi-mixen.
func _apply_phase_glow(color: Color, pulse_speed: float) -> void:
	if not _walk_sprite:
		return
	_phase_glow_speed = pulse_speed
	var mat := ShaderMaterial.new()
	mat.shader = _PHASE_GLOW_SHADER
	mat.set_shader_parameter("glow_color", color)
	var eff_pulse: float = 0.0 if (SettingsManager and SettingsManager.get_reduced_motion()) else pulse_speed
	mat.set_shader_parameter("pulse_speed", eff_pulse)
	_walk_sprite.material = mat
	if SettingsManager and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)


func _on_reduced_motion_changed(enabled: bool) -> void:
	if not is_instance_valid(_walk_sprite):
		return
	var mat := _walk_sprite.material as ShaderMaterial
	if mat:
		mat.set_shader_parameter("pulse_speed", 0.0 if enabled else _phase_glow_speed)


## ELEG-09: single source of truth for the "am I still alive and in-tree?" check
## that was copy-pasted 10+ times across coroutines as bare conditionals.
func _is_valid_and_alive() -> bool:
	# R3: is_inside_tree() MIT prüfen — ein valider, aber aus dem Tree entfernter Mech
	# (Tod/Victory-Transition) liefert get_tree()==null; await get_tree().process_frame
	# suspendet dann nicht → die Coroutine-Loops spinnen (91% CPU / Blackscreen).
	return not _dying and is_instance_valid(self) and is_inside_tree()


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	_cleanup_beams()
	_cleanup_bombs()
	super._exit_tree()


func _cleanup_beams() -> void:
	for beam in _active_beams:
		if is_instance_valid(beam):
			beam.queue_free()
	_active_beams.clear()


func _cleanup_bombs() -> void:
	for node in _active_bomb_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_active_bomb_nodes.clear()


func _ready() -> void:
	super._ready()
	# R3-Fix: CEO-Mech fehlte die "boss"-Gruppe (alle anderen Bosse haben sie). Ohne sie
	# erfasst der BossIndicator-Safety-Net-Sweep + der MMCHud-Panel-Validity-Sweep die Mechs
	# nicht robust → bei ZWEI Mechs konnte der 2. Richtungspfeil fehlen. Beide Mechs joinen jetzt.
	add_to_group("boss")
	# Bug #4: Boss-Welle 3 spawnt ZWEI CEO-Mechs, die sich sonst EINE geteilte
	# enemy_data-Resource teilen (ExtResource wird nur einmal geladen). _advance_to_phase,
	# Ground-Slam und Aerial schreiben in enemy_data.move_speed — die Instanzen
	# überschreiben sich gegenseitig. Sobald einer in die Aerial-Phase geht (move_speed=0),
	# friert der andere off-screen am Spawn-Ring ein und erreicht den Spieler nie
	# ("der zweite Mech fehlt"). Eigene Kopie pro Instanz entkoppelt sie.
	if enemy_data:
		enemy_data = enemy_data.duplicate()
		_base_move_speed = enemy_data.move_speed
	_walk_sprite = get_node_or_null("WalkSprite") as Sprite2D
	if _walk_sprite:
		_walk_sprite.visible = true
		_walk_sprite.frame = 0
	if explosion_vfx:
		explosion_vfx.visible = false
	sprite = _walk_sprite
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var hc := get_node_or_null("HealthComponent")
	if hc and EventBus:
		EventBus.boss_spawned.emit(self, hc.max_hp, "CEO-MECH")
	SFX.play("boss_ceo_spawn", -1.0)


const _OFFSCREEN_PAUSE_DIST_SQ: float = 2400.0 * 2400.0

func _process(delta: float) -> void:
	super._process(delta)
	if _dying:
		return
	# Sprite animation: v4 4x4 Walk-Loop — gleiches Sheet in allen Phasen, nur FPS skaliert.
	if _walk_sprite:
		_frame_timer += delta
		var frame_dur := 1.0 / _current_fps
		if _frame_timer >= frame_dur:
			_frame_timer -= frame_dur
			_walk_step = (_walk_step + 1) % WALK_FRAME_ORDER.size()
			_walk_sprite.frame = WALK_FRAME_ORDER[_walk_step]

	if CoopManager._active and not is_multiplayer_authority():
		return

	if _laser_dmg_cooldown > 0.0:
		_laser_dmg_cooldown -= delta

	if _is_aerial or _is_attacking or current_phase == 3:
		return
	if target and is_instance_valid(target) and \
			global_position.distance_squared_to(target.global_position) > _OFFSCREEN_PAUSE_DIST_SQ:
		return

	_laser_timer -= delta
	_salvo_timer -= delta

	if _laser_timer <= 0.0:
		var cfg: Array = PHASE_CONFIG[current_phase - 1]
		_laser_timer = cfg[1]
		_start_laser_sweep()
		return

	if _salvo_timer <= 0.0:
		var cfg: Array = PHASE_CONFIG[current_phase - 1]
		_salvo_timer = cfg[2]
		_fire_spread_salvo()
		return

	if current_phase == 2:
		_slam_timer -= delta
		if _slam_timer <= 0.0:
			_slam_timer = 8.0
			_do_ground_slam()
		_drone_respawn_timer -= delta
		if _drone_respawn_timer <= 0.0:
			_drone_respawn_timer = DRONE_RESPAWN_INTERVAL
			_spawn_cubicle_drones()


func _on_health_changed(old: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0 or _dying:
		return
	var hp_pct := new_val / max_hp
	var new_phase: int
	if hp_pct <= 0.20:
		new_phase = 3
	elif hp_pct <= 0.50:
		new_phase = 2
	else:
		new_phase = 1
	if new_phase > current_phase:
		_advance_to_phase(new_phase)


func _advance_to_phase(new_phase: int) -> void:
	current_phase = new_phase
	var simulate: bool = not CoopManager or CoopManager.should_simulate()
	if simulate and enemy_data:
		enemy_data.move_speed = _base_move_speed * PHASE_CONFIG[new_phase - 1][0]

	# Hauptsprite v4 in allen Phasen — nur FPS skaliert (8 → 12 → 16) für
	# zunehmende visuelle Intensität ohne Sprite-Swap.
	var fps_idx: int = clampi(new_phase - 1, 0, PHASE_WALK_FPS.size() - 1)
	_current_fps = PHASE_WALK_FPS[fps_idx]

	# Phase-Glow: Phase 2 = orange, Phase 3 = rot (schnellerer Pulse).
	match new_phase:
		2:
			_apply_phase_glow(_COLOR_PHASE2_GLOW, 2.5)
		3:
			_apply_phase_glow(_COLOR_PHASE3_GLOW, _PHASE3_PULSE_SPEED)

	var quote: String = PHASE_QUOTES[clampi(new_phase - 1, 0, 2)]
	if quote != "":
		_show_boss_quote(quote)

	phase_changed.emit(new_phase)

	match new_phase:
		2:
			SFX.play("boss_ceo_phase2", -1.0)
			_do_freeze_frame(0.3)
			_do_screen_flash(Color(1.0, 0.6, 0.0, 0.5), 0.5)
			if simulate:
				if not _drones_spawned:
					_drones_spawned = true
					_spawn_cubicle_drones()
				_drone_respawn_timer = DRONE_RESPAWN_INTERVAL
		3:
			SFX.play("boss_ceo_phase3", -1.0)
			_do_freeze_frame(0.5)
			## GDD: greller, farbinvertierter Screen-Flash beim Phase-3-Einstieg (Golden Parachute).
			ScreenFX.invert_flash(self, 0.28)
			# Phase-3-Glow läuft jetzt über Shader (siehe _apply_phase_glow oben).
			# Der bläuliche modulate-Pulse-Tween (vor 2026-05-28) wurde entfernt —
			# Shader pulst selbst via TIME und in der vom Design vorgegebenen Farbe (rot).
			if simulate and not _phase3_loop_active:
				_phase3_loop_active = true
				_run_aerial_loop()


# ── Phase 1: Laser Sweep ──────────────────────────────────────────────────────

func _start_laser_sweep() -> void:
	_is_attacking = true
	SFX.play_varied("boss_ceo_laser", -2.0, 0.05)
	_do_laser_sweep_coroutine()


func _do_laser_sweep_coroutine() -> void:
	const TELEGRAPH_TIME := 1.5
	const ACTIVE_TIME := 0.6
	var tree := get_tree()
	var root: Node = tree.current_scene if tree else null
	if not root or not is_instance_valid(self):
		_is_attacking = false
		return

	_cleanup_beams()
	var beams: Array[Sprite2D] = []
	var tex_w := float(_LASERCUTTER_TEX.get_width())
	var sprite_scale := LASER_LENGTH / tex_w
	for i in 3:
		var beam := Sprite2D.new()
		beam.texture = _LASERCUTTER_TEX
		# Pivot an die linke Sprite-Kante: Origin liegt am Bossrand, Sprite erstreckt sich nach +x.
		beam.centered = true
		beam.offset = Vector2(tex_w * 0.5, 0.0)
		beam.scale = Vector2(sprite_scale, sprite_scale)
		beam.modulate = Color(1.0, 1.0, 1.0, 0.65)
		beam.z_index = 50
		root.add_child(beam)
		beams.append(beam)
	_active_beams = beams

	var start_angle := randf() * TAU
	var total_time := TELEGRAPH_TIME + ACTIVE_TIME
	var elapsed := 0.0

	# Telegraph: der Schnittstrahl "laedt auf" — von duenn+matt (Zielstrahl) bis fast voll.
	while elapsed < TELEGRAPH_TIME and _is_valid_and_alive():
		var angle := start_angle + (elapsed / total_time) * TAU
		var charge := elapsed / TELEGRAPH_TIME
		var thickness := lerpf(0.22, 0.7, charge)
		var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
		var alpha := lerpf(0.3, 0.75, charge) * vfx_scale
		for i in beams.size():
			var beam := beams[i]
			if not is_instance_valid(beam):
				continue
			beam.global_position = global_position
			beam.rotation = angle + TAU / 3.0 * i
			beam.scale = Vector2(sprite_scale, sprite_scale * thickness)
			beam.modulate = Color(1.0, 1.0, 1.0, alpha)
		elapsed += get_process_delta_time()
		await tree.process_frame

	var active_elapsed := 0.0
	while active_elapsed < ACTIVE_TIME and _is_valid_and_alive():
		var angle := start_angle + ((TELEGRAPH_TIME + active_elapsed) / total_time) * TAU
		var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
		var beam_alpha := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
		# Aktiver Schnitt: voller, in der Dicke flackernder Strahl (Energie; ruhig unter Reduced Motion).
		var flicker := 1.0 if reduced_motion else (0.85 + 0.15 * sin(active_elapsed * 55.0))
		var live_players := EnemyBase.get_live_players(target)
		var hit_players: Array[Node2D] = []
		for i in beams.size():
			var beam := beams[i]
			if not is_instance_valid(beam):
				continue
			var beam_angle := angle + TAU / 3.0 * i
			var dir := Vector2(cos(beam_angle), sin(beam_angle))
			beam.global_position = global_position
			beam.rotation = beam_angle
			beam.scale = Vector2(sprite_scale, sprite_scale * flicker)
			beam.modulate = Color(1.0, 1.0, 1.0, beam_alpha)
			if _laser_dmg_cooldown <= 0.0:
				var seg_end := global_position + dir * LASER_LENGTH
				for p in live_players:
					if not (p in hit_players) and _dist_to_segment(p.global_position, global_position, seg_end) < 22.0:
						hit_players.append(p)
		if not hit_players.is_empty() and _laser_dmg_cooldown <= 0.0:
			for p in hit_players:
				_damage_player_node(p, LASER_DMG)
			_laser_dmg_cooldown = 0.4
		active_elapsed += get_process_delta_time()
		await tree.process_frame

	_cleanup_beams()
	if is_instance_valid(self):
		_is_attacking = false


# ── Phase 1: Spread Salvo ─────────────────────────────────────────────────────

func _fire_spread_salvo() -> void:
	SFX.play_varied("boss_ceo_salvo", -2.0, 0.08)
	if not target or not is_instance_valid(target):
		return
	## Radiale 8er-Salve (GDD §10, Phase 1/2): gleichmaessig ueber 360°, am Spieler ausgerichtet.
	var base_angle := get_direction_to_player().angle()
	for i in SALVO_COUNT:
		var angle := base_angle + TAU * float(i) / float(SALVO_COUNT)
		var proj: Node2D = Projectile.acquire(_BOSS_PROJECTILE_SCENE)
		if proj == null:
			proj = _BOSS_PROJECTILE_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), SALVO_DMG * outgoing_damage_multiplier, 200.0)


# ── Phase 2: Ground Slam ──────────────────────────────────────────────────────

func _do_ground_slam() -> void:
	_is_attacking = true
	SFX.play("boss_ceo_slam", -1.0)
	_do_ground_slam_coroutine()


func _do_ground_slam_coroutine() -> void:
	if enemy_data:
		enemy_data.move_speed = 0.0

	if _slam_glow_tween and _slam_glow_tween.is_valid():
		_slam_glow_tween.kill()
		_slam_glow_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		modulate = Color(1.3, 1.2, 0.7)
	else:
		_slam_glow_tween = create_tween().set_loops(3).bind_node(self)
		_slam_glow_tween.tween_property(self, "modulate", Color(2.0, 1.8, 0.5), 0.2)
		_slam_glow_tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0), 0.2)

	# Relativer Sprung/Aufschlag statt absolutem orig_pos — bleibt bei Wrap-Map-Shift stabil.
	var tw_jump := create_tween().bind_node(self)
	tw_jump.tween_property(self, "position", Vector2(0.0, -80.0), 0.45).as_relative().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await tw_jump.finished
	if not _is_valid_and_alive():  # ELEG-09
		return
	await get_tree().create_timer(0.25).timeout
	if not _is_valid_and_alive():  # ELEG-09
		return

	if _slam_glow_tween and _slam_glow_tween.is_valid():
		_slam_glow_tween.kill()
	_slam_glow_tween = null
	position += Vector2(0.0, 80.0)
	modulate = Color.WHITE
	_do_screen_flash(Color(1.0, 0.5, 0.0, 0.35), 0.3)
	_spawn_aoe_ring(global_position, SLAM_RADIUS, Color(1.0, 0.5, 0.1, 0.85))
	_aoe_damage_at(global_position, SLAM_RADIUS, SLAM_DMG)

	if enemy_data:
		enemy_data.move_speed = _base_move_speed * PHASE_CONFIG[current_phase - 1][0]
	await get_tree().create_timer(0.4).timeout
	if not _is_valid_and_alive():  # ELEG-09
		return
	_is_attacking = false


# ── Phase 2: Spawn Drones ─────────────────────────────────────────────────────

func _spawn_cubicle_drones() -> void:
	SFX.play("boss_ceo_drones", -2.0)
	if not is_inside_tree():
		return
	_do_add_drones.call_deferred()


func _do_add_drones() -> void:
	if not _is_valid_and_alive():
		return
	for i in 3:
		var angle := TAU * i / 3.0
		var drone: Node2D = _DRONE_SCENE.instantiate() as Node2D
		if not drone:
			continue
		var spawn_pos := global_position + Vector2(cos(angle), sin(angle)) * 120.0
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
			spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 80.0, 180.0, 28.0)
		drone.position = spawn_pos
		if not EnemyBase.spawn_into_scene(get_tree(), drone):
			break


# ── Phase 3: Aerial Bombardment ───────────────────────────────────────────────

func _run_aerial_loop() -> void:
	while is_instance_valid(self) and current_phase == 3 and not _dying and is_inside_tree():
		await _do_aerial_wave()
		if not _is_valid_and_alive() or current_phase != 3:  # ELEG-09
			break
		# Untouchable-Cooldown: nach jeder Aerial-Wave 10s ungeschuetzt am Boden.
		await get_tree().create_timer(UNTOUCHABLE_COOLDOWN).timeout


func _do_aerial_wave() -> void:
	_is_aerial = true
	if enemy_data:
		enemy_data.move_speed = 0.0

	var _hb := get_node_or_null("Hurtbox")
	if _hb:
		_hb.set_deferred("monitoring", false)
		_hb.set_deferred("monitorable", false)
	_start_untouchable_visual()

	# Aerial-Tween entfernt (User-Wunsch): der Mech hebt nicht mehr ab, sondern bleibt am
	# Boden. Während der Bombardierung wird er kurz untouchable und wirft Marker-Bomben auf
	# den Spielerbereich — ohne Positions-Tween (kein Off-Screen-/Layer-Risiko mehr).
	if not _is_valid_and_alive():  # ELEG-09
		if is_instance_valid(self):
			_end_aerial_wave()
		return

	_show_boss_quote("Goldener Fallschirm!")

	for _wave_i in 3:
		if not _is_valid_and_alive():  # ELEG-09
			if is_instance_valid(self):
				_end_aerial_wave()
			return
		var bomb_positions: Array[Vector2] = []
		var markers: Array[Node] = []
		var bombs: Array[Node] = []
		var center := target.global_position if (target and is_instance_valid(target)) else global_position
		for j in 6:
			var angle := TAU * j / 6.0 + randf_range(-0.3, 0.3)
			var bpos := center + Vector2(cos(angle), sin(angle)) * randf_range(60.0, 220.0)
			bomb_positions.append(bpos)
			var m := _create_bomb_marker(bpos)
			markers.append(m)
			var fb := _create_falling_bomb(bpos)
			if fb:
				bombs.append(fb)

		if not is_inside_tree():
			for m in markers:
				if is_instance_valid(m):
					m.queue_free()
			for b in bombs:
				if is_instance_valid(b):
					b.queue_free()
			return
		await get_tree().create_timer(BOMB_TELEGRAPH).timeout
		if not is_instance_valid(self):
			for m in markers:
				if is_instance_valid(m):
					m.queue_free()
			for b in bombs:
				if is_instance_valid(b):
					b.queue_free()
			return
		# Aktuelle Marker-Positionen vor dem Freigeben ablesen (Wrap-Shift-synchron!)
		var impact_positions: Array[Vector2] = []
		for idx in bomb_positions.size():
			var m: Node = markers[idx] if idx < markers.size() else null
			if is_instance_valid(m) and m is Node2D:
				impact_positions.append((m as Node2D).global_position)
			else:
				impact_positions.append(bomb_positions[idx])
		for m in markers:
			_active_bomb_nodes.erase(m)
			if is_instance_valid(m):
				m.queue_free()
		for b in bombs:
			_active_bomb_nodes.erase(b)
			if is_instance_valid(b):
				b.queue_free()  # Bombe ist eingeschlagen / oder abgebrochen bei Boss-Tod
		if not _is_valid_and_alive():
			_cleanup_bombs()
			_end_aerial_wave()
			return
		for bpos in impact_positions:
			if is_instance_valid(self):
				_explode_at(bpos)
		await get_tree().create_timer(0.5).timeout
		if not _is_valid_and_alive():
			if is_instance_valid(self):
				_cleanup_bombs()
				_end_aerial_wave()
			return

	# Aerial-Down-Tween entfernt — der Mech war nie oben, es gibt nichts abzusenken.
	if not _is_valid_and_alive():  # ELEG-09
		if is_instance_valid(self):
			_cleanup_bombs()
			_end_aerial_wave()
		return
	_end_aerial_wave()
	_do_screen_flash(Color(0.3, 0.6, 1.0, 0.4), 0.4)


## Playtest 2026-06-12: JEDER Exit der Aerial-Wave muss hier durch. Die frueheren
## Early-Returns liessen Hurtbox aus, _is_aerial an und move_speed auf 0 zurueck —
## der Mech blieb dann dauerhaft unverwundbar/eingefroren (wirft weiter Bomben,
## Biom nicht abschliessbar). move_speed-Restore: sonst kann der Chase-State den
## Mech in Phase 3 nie wieder bewegen (R3-Fix, Ground-Slam macht es genauso).
func _end_aerial_wave() -> void:
	_stop_untouchable_visual()
	_is_aerial = false
	if hurtbox and is_instance_valid(hurtbox):
		hurtbox.set_deferred("monitoring", true)
		hurtbox.set_deferred("monitorable", true)
	if enemy_data:
		enemy_data.move_speed = _base_move_speed * PHASE_CONFIG[current_phase - 1][0]


## Untouchable-Visual: ersetzt das Phase-3-Pulsieren temporaer durch rotes Glühen +
## pulsierende Aura, damit der Spieler die unverwundbare Phase eindeutig erkennt.
func _start_untouchable_visual() -> void:
	if _phase3_tween:
		_phase3_tween.kill()
		_phase3_tween = null
	if _untouchable_tween:
		_untouchable_tween.kill()
		_untouchable_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		modulate = Color(1.4, 0.3, 0.3)
	else:
		_untouchable_tween = create_tween().set_loops().bind_node(self)
		_untouchable_tween.tween_property(self, "modulate", Color(2.6, 0.35, 0.35), 0.30)
		_untouchable_tween.tween_property(self, "modulate", Color(1.6, 0.18, 0.18), 0.30)

	if _untouchable_aura and is_instance_valid(_untouchable_aura):
		_untouchable_aura.queue_free()
	_untouchable_aura = _build_untouchable_aura()
	add_child(_untouchable_aura)


func _stop_untouchable_visual() -> void:
	if _untouchable_tween:
		_untouchable_tween.kill()
		_untouchable_tween = null
	if _untouchable_aura and is_instance_valid(_untouchable_aura):
		_untouchable_aura.queue_free()
	_untouchable_aura = null
	modulate = Color.WHITE
	# Phase-3-Glow läuft permanent via Shader (`_apply_phase_glow`), kein
	# zusätzlicher modulate-Tween mehr nötig nach untouchable-Ende.


func _build_untouchable_aura() -> Node2D:
	var container := Node2D.new()
	container.z_index = -1
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	for ring_r: float in [_UNTOUCHABLE_AURA_RADIUS, _UNTOUCHABLE_AURA_RADIUS * 0.65]:
		var ring := Line2D.new()
		ring.width = 4.0
		ring.default_color = Color(1.0, 0.15, 0.08, 0.75 * vfx_scale)
		ring.closed = true
		var pts := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			pts.append(Vector2(cos(a), sin(a)) * ring_r)
		ring.points = pts
		container.add_child(ring)
	if not (SettingsManager and SettingsManager.get_reduced_motion()):
		var tw := container.create_tween().set_loops().bind_node(container)
		tw.tween_property(container, "scale", Vector2.ONE * 1.18, 0.45).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(container, "modulate:a", 0.45, 0.45)
		tw.tween_property(container, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(container, "modulate:a", 1.0, 0.45)
	return container


func _create_bomb_marker(pos: Vector2) -> Node2D:
	var root := get_tree().current_scene
	if not root:
		return null
	var container := Node2D.new()
	container.global_position = pos
	root.add_child(container)
	_active_bomb_nodes.append(container)
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0

	for ring_r: float in [BOMB_RADIUS, BOMB_RADIUS * 0.4]:
		var ring := Line2D.new()
		ring.width = 2.5
		ring.default_color = Color(1.0, 0.25, 0.0, 0.85 * vfx_scale)
		ring.closed = true
		var pts := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			pts.append(Vector2(cos(a), sin(a)) * ring_r)
		ring.points = pts
		container.add_child(ring)

	for dir: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, 1.0)]:
		var line := Line2D.new()
		line.width = 1.5
		line.default_color = Color(1.0, 0.5, 0.0, 0.7 * vfx_scale)
		line.points = PackedVector2Array([-dir * BOMB_RADIUS * 0.5, dir * BOMB_RADIUS * 0.5])
		container.add_child(line)

	if not (SettingsManager and SettingsManager.get_reduced_motion()):
		var tw := container.create_tween().set_loops().bind_node(container)
		tw.tween_property(container, "modulate:a", 0.2, 0.28)
		tw.tween_property(container, "modulate:a", 1.0, 0.28)
	# Safety-net auto-cleanup so a marker can never hang even if the boss is freed mid-telegraph
	var ttl := container.create_tween().bind_node(container)
	ttl.tween_interval(BOMB_TELEGRAPH + 0.25)
	ttl.tween_callback(container.queue_free)
	return container


## Lässt die CEO-Bombe über die Telegraph-Dauer langsam von oben auf die Zielposition fallen
## und dort einschlagen. Rein visuell — Schaden/AoE macht _explode_at(). Der Sprite wird beim
## Einschlag (Welle-Ende), beim Boss-Tod oder spätestens über den Safety-Net-Tween freigegeben.
func _create_falling_bomb(target_pos: Vector2) -> Node2D:
	var root := get_tree().current_scene
	if not root:
		return null
	var spr := Sprite2D.new()
	spr.texture = _BOMB_TEX
	var tex_w := float(_BOMB_TEX.get_width())
	var land_scale := (BOMB_DISPLAY_SIZE / tex_w) if tex_w > 0.0 else 1.0
	spr.z_as_relative = false
	spr.z_index = 4000  # über dem Spielfeld (Bombe ist in der Luft); HUD bleibt drüber (eigener CanvasLayer)
	spr.global_position = target_pos + Vector2(0.0, -BOMB_FALL_HEIGHT)
	spr.scale = Vector2.ONE * land_scale * 0.5  # weiter oben kleiner (Perspektive)
	spr.modulate.a = maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	root.add_child(spr)
	_active_bomb_nodes.append(spr)
	var tw := spr.create_tween().bind_node(spr)
	# Relativer Fall (+BOMB_FALL_HEIGHT) statt absolutem target_pos → bleibt bei Wrap-Map-Shift stabil.
	tw.tween_property(spr, "global_position", Vector2(0.0, BOMB_FALL_HEIGHT), BOMB_TELEGRAPH).as_relative() \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(spr, "scale", Vector2.ONE * land_scale, BOMB_TELEGRAPH) \
		.set_ease(Tween.EASE_IN)
	# Safety-net: falls der Boss während des Falls stirbt/freigegeben wird, nie auf dem Boden einfrieren.
	tw.tween_interval(0.20)
	tw.tween_callback(spr.queue_free)
	return spr


func _explode_at(pos: Vector2) -> void:
	_aoe_damage_at(pos, BOMB_RADIUS, BOMB_DMG)
	_spawn_aoe_ring(pos, BOMB_RADIUS, Color(1.0, 0.4, 0.0, 0.9))
	_do_screen_flash(Color(1.0, 0.4, 0.0, 0.12), 0.22)


# ── Shared helpers ────────────────────────────────────────────────────────────

func _aoe_damage_at(center: Vector2, radius: float, damage: float) -> void:
	for p in EnemyBase.get_live_players(target):
		if p.global_position.distance_to(center) <= radius:
			_damage_player_node(p, damage)


func _damage_player(damage: float) -> void:
	_damage_player_node(target, damage)


func _damage_player_node(player_node: Node2D, damage: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not EnemyBase.is_live_player(player_node):
		return
	var scaled: float = damage * outgoing_damage_multiplier
	## SWARM-BUG-04: Player-Pfad statt direkter HealthComponent-Zugriff —
	## respektiert I-Frames, Armor, Dodge und Revive-on-Lethal.
	if player_node.has_method("take_damage"):
		player_node.take_damage(scaled, self)
	if is_inside_tree() and get_tree().current_scene:
		DamageNumber.spawn(get_tree().current_scene, player_node.global_position, scaled, false)


func _spawn_aoe_ring(center: Vector2, radius: float, color: Color) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tree := get_tree()
	var root := tree.current_scene if tree else null
	if not is_instance_valid(root) or not root.is_inside_tree():
		return
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var ring := Line2D.new()
	ring.global_position = center
	ring.width = 3.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * vfx_scale)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 8.0)
	ring.points = pts
	root.add_child(ring)
	# Tween am Ring statt am Mech binden: stirbt der Boss vor Tween-Ende, würde ein
	# self-gebundener Tween mitgekillt und der Ring bliebe permanent in der Arena stehen.
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE * (radius / 8.0), 0.35).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)


func _dist_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len_sq := ab.length_squared()
	if len_sq < 0.0001:
		return point.distance_to(a)
	return point.distance_to(a + ab * clampf((point - a).dot(ab) / len_sq, 0.0, 1.0))


func _show_boss_quote(text: String) -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.04, 0.14, 0.88)
	sb.set_content_margin_all(10.0)
	sb.set_corner_radius_all(6)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_color = Color(0.3, 0.6, 1.0)
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	panel.add_child(label)
	panel.position = Vector2(90.0, -110.0)
	panel.z_index = 100
	add_child(panel)
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(panel, "modulate:a", 0.0, 0.5)
	tw.tween_callback(panel.queue_free)


func _do_freeze_frame(duration: float) -> void:
	if ScreenShakeSystem:
		ScreenShakeSystem.shake(clampf(duration * 1.4, 0.35, 0.70))
		ScreenShakeSystem.zoom_kick(clampf(duration * 0.08, 0.025, 0.045), 140)


func _do_screen_flash(flash_color: Color, duration: float) -> void:
	# GD-REV P1.3 / ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion).
	ScreenFX.flash(self, flash_color, duration)


func _on_died() -> void:
	if _dying:
		return
	_dying = true
	_cleanup_beams()
	_cleanup_bombs()
	if _phase3_tween:
		_phase3_tween.kill()
		_phase3_tween = null
	if _aerial_up_tween:
		_aerial_up_tween.kill()
		_aerial_up_tween = null
	if _aerial_down_tween:
		_aerial_down_tween.kill()
		_aerial_down_tween = null
	if _untouchable_tween:
		_untouchable_tween.kill()
		_untouchable_tween = null
	if _slam_glow_tween:
		_slam_glow_tween.kill()
		_slam_glow_tween = null
	if _untouchable_aura and is_instance_valid(_untouchable_aura):
		_untouchable_aura.queue_free()
		_untouchable_aura = null
	_phase3_loop_active = false
	modulate = Color.WHITE
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	if explosion_vfx:
		explosion_vfx.visible = true
	super._on_died()

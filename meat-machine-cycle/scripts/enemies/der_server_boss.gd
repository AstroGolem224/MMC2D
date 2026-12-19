## der_server_boss.gd — Der Server, KI-Finale (GDD §12)
## Finaler Boss nach allen 4 Biomen. 3 Phasen mit wechselnden Angriffs-Patterns.
##
## Phase 1 (100-60%): Datenstrom-Salvo + Glitch-Teleport
## Phase 2 (60-25%): + Minion-Spawn (DS-Typen), Daten-Kaefig, beschleunigt
## Phase 3 (<25%):   + Daten-Sturm (Rapid-Ring), Ueberlast-Flash (Invuln-Burst)

class_name DerServerBoss
extends EnemyBase

signal phase_changed(phase: int)

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

## Salvo — gezielte Projektil-Welle auf den Spieler
const SALVO_INTERVAL_P1 := 3.5
const SALVO_INTERVAL_P2 := 2.2
const SALVO_INTERVAL_P3 := 1.8
const SALVO_COUNT       := 7
const SALVO_SPREAD_DEG  := 35.0

## Glitch-Teleport
const GLITCH_INTERVAL    := 9.0
const GLITCH_DISTANCE    := 280.0

## Ring-Angriff (Phase 2+)
const RING_INTERVAL_P2   := 5.0
const RING_INTERVAL_P3   := 2.0
const RING_COUNT         := 10

## Minion-Spawn (Phase 2+)
const MINION_INTERVAL    := 12.0
const MINION_COUNT_P2    := 2
const MINION_COUNT_P3    := 3

## Ueberlast (Phase 3)
const UEBERLAST_INTERVAL := 14.0
const UEBERLAST_DURATION := 1.8

const _PROJ_SCENE := preload("res://scenes/weapons/server_enemy_projectile.tscn")
const _DS_DATENPAKET  := preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn")
const _DS_KORRUMPIERT := preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn")

var _phase: int = 1
var _salvo_timer: float = 2.0
var _ring_timer: float  = 0.0
var _glitch_timer: float = GLITCH_INTERVAL * 0.5
var _minion_timer: float = MINION_INTERVAL
var _ueberlast_timer: float = UEBERLAST_INTERVAL
var _is_overloaded: bool = false
var _ueberlast_countdown: float = 0.0
var _boss_died_emitted: bool = false
var _is_teleporting: bool = false
var _teleport_tween: Tween = null

## Bounds des Arena-Raums (werden von der Arena gesetzt)
var arena_top_y: float    = -320.0
var arena_bottom_y: float =  320.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_add_boss_hitbox(20.0, 140.0)
	if MetaProgression and health_component:
		var total: int = MetaProgression.hp_upgrades_bought 			+ MetaProgression.speed_upgrades_bought 			+ MetaProgression.attack_speed_upgrades 			+ MetaProgression.luck_upgrades_bought 			+ MetaProgression.aoe_upgrades_bought 			+ MetaProgression.damage_upgrades_bought 			+ MetaProgression.xp_upgrades_bought
		var mult := 1.0 + float(total) * 0.02
		health_component.set_max_hp(health_component.max_hp * mult, true)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "Der Server")


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if new_val <= 0.0 or max_hp <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_enter_phase2()
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_enter_phase3()


func _on_died() -> void:
	if not _boss_died_emitted and EventBus and (not CoopManager or CoopManager.should_simulate()):
		_boss_died_emitted = true
		EventBus.boss_died.emit()
	super._on_died()


func _enter_phase2() -> void:
	_phase = 2
	phase_changed.emit(2)
	if not CoopManager or CoopManager.should_simulate():
		## SWARM-BUG-05: Phasen-Speed auf eigenem Slot — SLOW-Expiry clampt sonst
		## move_speed_multiplier auf 1.0 und löscht den Boost.
		phase_speed_multiplier = 1.3
		_ring_timer = 1.5
		_minion_timer = 4.0
	_glitch_flash(Color(0.2, 0.8, 1.0))
	SFX.play("boss_server_phase2", -1.0)


func _enter_phase3() -> void:
	_phase = 3
	phase_changed.emit(3)
	if not CoopManager or CoopManager.should_simulate():
		phase_speed_multiplier = 1.7
		_ring_timer = 0.5
		_ueberlast_timer = 8.0
	_glitch_flash(Color(1.0, 0.3, 0.1))
	SFX.play("boss_server_phase3", 0.0)


func _physics_process(delta: float) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		super._physics_process(delta)
		return
	if _is_overloaded:
		_ueberlast_countdown -= delta
		if _ueberlast_countdown <= 0.0:
			_is_overloaded = false
			## SWARM-BUG-05: Boss-Invuln/Phasen-Speed auf eigenen Slots —
			## kollidiert nicht mehr mit dem Status-System.
			special_damage_multiplier = 1.0
			phase_speed_multiplier = 1.7 if _phase >= 3 else (1.3 if _phase == 2 else 1.0)
	super._physics_process(delta)

	var salvo_interval := SALVO_INTERVAL_P1
	if _phase == 2: salvo_interval = SALVO_INTERVAL_P2
	elif _phase >= 3: salvo_interval = SALVO_INTERVAL_P3

	_salvo_timer -= delta
	if _salvo_timer <= 0.0:
		_salvo_timer = salvo_interval
		_fire_salvo()

	_glitch_timer -= delta
	if _glitch_timer <= 0.0:
		_glitch_timer = GLITCH_INTERVAL
		_glitch_teleport()

	if _phase >= 2:
		var ring_interval := RING_INTERVAL_P2 if _phase == 2 else RING_INTERVAL_P3
		_ring_timer -= delta
		if _ring_timer <= 0.0:
			_ring_timer = ring_interval
			_fire_ring()

		_minion_timer -= delta
		if _minion_timer <= 0.0:
			_minion_timer = MINION_INTERVAL
			_spawn_minions()

	if _phase >= 3 and not _is_overloaded:
		_ueberlast_timer -= delta
		if _ueberlast_timer <= 0.0:
			_ueberlast_timer = UEBERLAST_INTERVAL
			_trigger_ueberlast()


func _fire_salvo() -> void:
	SFX.play_varied("boss_server_salvo", -2.0, 0.05)
	var player := get_nearest_live_player()
	var base_dir := Vector2.RIGHT
	if player:
		var delta_vec := player.global_position - global_position
		if delta_vec.length_squared() > 0.0:
			base_dir = delta_vec.normalized()
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 20.0) * 0.65
	var spread := deg_to_rad(SALVO_SPREAD_DEG)
	for i in SALVO_COUNT:
		var t := float(i) / float(SALVO_COUNT - 1) - 0.5
		var dir := base_dir.rotated(spread * t)
		_shoot_projectile(dir, dmg, 290.0)


func _fire_ring() -> void:
	SFX.play_varied("boss_server_ring", -3.0, 0.04)
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 20.0) * 0.55
	var speed := 240.0 if _phase == 2 else 280.0
	for i in RING_COUNT:
		var angle := (TAU / RING_COUNT) * float(i)
		_shoot_projectile(Vector2(cos(angle), sin(angle)), dmg, speed)


func _shoot_projectile(dir: Vector2, dmg: float, speed: float) -> void:
	var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
	if proj == null:
		proj = _PROJ_SCENE.instantiate() as Node2D
	if not EnemyBase.spawn_into_scene(get_tree(), proj):
		return
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, dmg * outgoing_damage_multiplier, speed)


func _spawn_minions() -> void:
	SFX.play_varied("boss_server_spawn", -2.0, 0.08)
	var count := MINION_COUNT_P2 if _phase == 2 else MINION_COUNT_P3
	var scenes := [_DS_DATENPAKET, _DS_KORRUMPIERT]
	for i in count:
		var scene: PackedScene = scenes[i % scenes.size()]
		var minion: Node = scene.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), minion):
			return
		var angle := (TAU / count) * float(i)
		minion.global_position = global_position + Vector2(cos(angle), sin(angle)) * 80.0


func _glitch_teleport() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_is_teleporting = true
	SFX.play_varied("boss_server_teleport", -2.0, 0.1)
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
		_flash_tween = null
	if _teleport_tween and _teleport_tween.is_valid():
		_teleport_tween.kill()
	## Schneller Teleport-Zyklus: Sprite in 0.1s ausfaden ...
	if sprite and is_instance_valid(sprite):
		_teleport_tween = create_tween()
		_teleport_tween.tween_property(sprite, "modulate:a", 0.0, 0.1)
		await _teleport_tween.finished
	else:
		await get_tree().create_timer(0.1).timeout
	if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
		_is_teleporting = false
		return
	## Ziel erst NACH dem await berechnen (Wrap-Shift-sicher) und gegen WrapMapData/void_chasm pruefen.
	var player := get_nearest_live_player()
	var target_pos := global_position
	if is_instance_valid(player):
		if WrapMapData.active_map_data != null:
			target_pos = WrapMapData.active_map_data.find_safe_near_position(player.global_position, 160.0, GLITCH_DISTANCE, 48.0)
		else:
			var angle := randf() * TAU
			target_pos = player.global_position + Vector2(cos(angle), sin(angle)) * randf_range(160.0, GLITCH_DISTANCE)
			target_pos.y = clampf(target_pos.y, arena_top_y + 40.0, arena_bottom_y - 40.0)
	## ... an der Zielposition wieder einblenden, gefolgt von einem radialen Daten-Flash.
	global_position = target_pos
	_spawn_data_flash(target_pos)
	if sprite and is_instance_valid(sprite):
		if _teleport_tween and _teleport_tween.is_valid():
			_teleport_tween.kill()
		_teleport_tween = create_tween()
		_teleport_tween.tween_property(sprite, "modulate:a", 1.0, 0.1)
		_teleport_tween.tween_callback(func() -> void: _is_teleporting = false)
	else:
		_is_teleporting = false


## Radialer Daten-Flash am Teleport-Ziel: expandierender Ring + nach aussen schiessende
## Daten-Streaks. Rein kosmetisch (z über den Entities).
func _spawn_data_flash(pos: Vector2) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var root := get_tree().current_scene
	if not root:
		return
	var vfx_scale := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 3.0
	ring.default_color = Color(0.2, 0.9, 1.0, 0.9 * vfx_scale)
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a)) * 8.0)
	ring.points = pts
	ring.global_position = pos
	ring.z_as_relative = false
	ring.z_index = 50
	root.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE * 6.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.3)
	tw.tween_callback(ring.queue_free)

	for i in 8:
		var streak := Line2D.new()
		var ang := TAU * float(i) / 8.0
		var dir := Vector2(cos(ang), sin(ang))
		streak.points = PackedVector2Array([dir * 10.0, dir * 40.0])
		streak.width = 2.0
		streak.default_color = Color(0.5, 1.0, 1.0, 0.9 * vfx_scale)
		streak.global_position = pos
		streak.z_as_relative = false
		streak.z_index = 50
		root.add_child(streak)
		var tws := streak.create_tween()
		tws.tween_property(streak, "position", dir * 60.0, 0.25).as_relative().set_ease(Tween.EASE_OUT)
		tws.parallel().tween_property(streak, "modulate:a", 0.0, 0.25)
		tws.tween_callback(streak.queue_free)


func _trigger_ueberlast() -> void:
	SFX.play("boss_server_ueberlast", 0.0)
	_is_overloaded = true
	_ueberlast_countdown = UEBERLAST_DURATION
	## SWARM-BUG-05: Invuln/Speed-Burst auf den Special-Slots.
	special_damage_multiplier = 0.0
	phase_speed_multiplier = 3.5
	_glitch_flash(Color(2.0, 0.5, 0.1))
	# Daten-Sturm: 3 schnelle Ringe
	for i in 3:
		await get_tree().create_timer(0.18 * float(i)).timeout
		if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
			return
		_fire_ring()


func _glitch_flash(color: Color) -> void:
	if _is_teleporting or not sprite or not is_instance_valid(sprite):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.08)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.25)

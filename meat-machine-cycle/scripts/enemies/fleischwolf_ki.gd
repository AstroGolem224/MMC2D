class_name FleischwolfKI
extends EnemyBase

const PHASE2_HP_PCT      := 0.60
const PHASE3_HP_PCT      := 0.25
const SPAWN_INTERVAL     := 8.0
const RING_INTERVAL      := 2.5
const RING_COUNT         := 8
const SALVE_INTERVAL     := 3.0
const SALVE_COUNT        := 6
const SALVE_SPREAD_DEG   := 30.0
const UEBERLAST_INTERVAL := 12.0
const UEBERLAST_DURATION := 1.5

const _PROJ_SCENE := preload("res://scenes/weapons/enemy_projectile.tscn")
const _RECYCLED: Array[PackedScene] = [
	preload("res://scenes/enemies/01_office/cubicle_drone.tscn"),
	preload("res://scenes/enemies/01_office/spam_bot.tscn"),
	preload("res://scenes/enemies/01_office/corpo_drone.tscn"),
]

var _phase: int = 1
var _spawn_timer: float = SPAWN_INTERVAL
var _ring_timer: float = RING_INTERVAL
var _salve_timer: float = SALVE_INTERVAL
var _ueberlast_timer: float = UEBERLAST_INTERVAL
var _is_overloaded: bool = false
var _ueberlast_countdown: float = 0.0
var _boss_died_emitted: bool = false

## Frame-Animation (4x2 Spritesheet)
const _FRAME_FPS: float = 8.0
var _anim_timer: float = 0.0


func _ready() -> void:
	super._ready()
	## "boss"-Gruppe ist Pflicht: HUD-Multi-Boss-Leisten, Boss-Indikator-Pfeil und
	## Validity-Sweep hängen daran (vgl. CEO-Mitose-Fix).
	add_to_group("boss")
	add_to_group("fleischwolf_ki")
	_add_boss_hitbox(18.0, 120.0)
	if MetaProgression and health_component:
		var total_upgrades: int = MetaProgression.hp_upgrades_bought 			+ MetaProgression.speed_upgrades_bought 			+ MetaProgression.attack_speed_upgrades 			+ MetaProgression.luck_upgrades_bought 			+ MetaProgression.aoe_upgrades_bought 			+ MetaProgression.damage_upgrades_bought 			+ MetaProgression.xp_upgrades_bought
		var upgrade_mult := 1.0 + float(total_upgrades) * 0.02
		health_component.set_max_hp(health_component.max_hp * upgrade_mult, true)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "Fleischwolf-KI")
	SFX.play("boss_fleisch_spawn", -1.0)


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
	SFX.play("boss_fleisch_phase2", -1.0)
	var walk := get_node_or_null("Sprite")
	var dmg  := get_node_or_null("DamageSprite")
	if walk:
		walk.visible = false
	if dmg:
		dmg.visible = true
		sprite = dmg
	## SWARM-BUG-05: Phasen-Speed auf eigenem Slot — SLOW-Expiry clampt sonst
	## move_speed_multiplier auf 1.0 und löscht den Boost.
	phase_speed_multiplier = 1.4
	_spawn_timer = 0.5
	_salve_timer = 1.0


func _enter_phase3() -> void:
	_phase = 3
	SFX.play("boss_fleisch_phase3", -1.0)
	phase_speed_multiplier = 1.8
	_ring_timer = 1.0
	_ueberlast_timer = 6.0


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	# Ueberlastungs-Countdown
	if _is_overloaded:
		_ueberlast_countdown -= delta
		if _ueberlast_countdown <= 0.0:
			_is_overloaded = false
			## SWARM-BUG-05: Boss-Invuln/Phasen-Speed auf eigenen Slots —
			## kollidiert nicht mehr mit dem Status-System.
			special_damage_multiplier = 1.0
			phase_speed_multiplier = 1.8
	super._physics_process(delta)
	if _phase < 2:
		return

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = SPAWN_INTERVAL
		_spawn_recycled_enemy()

	_salve_timer -= delta
	if _salve_timer <= 0.0:
		_salve_timer = SALVE_INTERVAL
		_fire_salve()

	if _phase >= 3:
		_ring_timer -= delta
		if _ring_timer <= 0.0:
			_ring_timer = RING_INTERVAL
			_fire_ring()
		if not _is_overloaded:
			_ueberlast_timer -= delta
			if _ueberlast_timer <= 0.0:
				_ueberlast_timer = UEBERLAST_INTERVAL
				_trigger_ueberlast()


func _spawn_recycled_enemy() -> void:
	SFX.play_varied("boss_fleisch_spawn_enemy", -3.0, 0.1)
	var scene: PackedScene = _RECYCLED[randi() % _RECYCLED.size()]
	var e: Node = scene.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), e):
		return
	var angle := randf() * TAU
	e.global_position = global_position + Vector2(cos(angle), sin(angle)) * 90.0


func _fire_ring() -> void:
	SFX.play_varied("boss_fleisch_ring", -3.0, 0.06)
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 18.0) * 0.6 * outgoing_damage_multiplier
	for i in RING_COUNT:
		var angle := (TAU / RING_COUNT) * float(i)
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), dmg, 220.0)


func _fire_salve() -> void:
	SFX.play_varied("boss_fleisch_salve", -3.0, 0.08)
	var player := get_nearest_live_player()
	var base_dir := Vector2.RIGHT
	if player:
		var delta_vec := player.global_position - global_position
		if delta_vec.length_squared() > 0.0:
			base_dir = delta_vec.normalized()
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 18.0) * 0.7 * outgoing_damage_multiplier
	var spread := deg_to_rad(SALVE_SPREAD_DEG)
	for i in SALVE_COUNT:
		var t := float(i) / float(SALVE_COUNT - 1) - 0.5
		var dir := base_dir.rotated(spread * t)
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, dmg, 280.0)


func _tick_sprite_anim(delta: float) -> void:
	var spr := sprite as Sprite2D
	if not is_instance_valid(spr) or spr.hframes <= 0:
		return
	_anim_timer += delta
	if _anim_timer >= 1.0 / _FRAME_FPS:
		_anim_timer -= 1.0 / _FRAME_FPS
		spr.frame = (spr.frame + 1) % maxi(spr.hframes * spr.vframes, 1)


func _trigger_ueberlast() -> void:
	SFX.play("boss_fleisch_ueberlast", -1.0)
	_is_overloaded = true
	_ueberlast_countdown = UEBERLAST_DURATION
	## SWARM-BUG-05: Invuln/Speed-Burst auf den Special-Slots.
	special_damage_multiplier = 0.0
	phase_speed_multiplier = 3.0
	if sprite and is_instance_valid(sprite):
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(2.0, 0.6, 0.1), 0.15)
		tw.tween_property(sprite, "modulate", Color(1.5, 1.0, 1.0), UEBERLAST_DURATION - 0.15)
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0), 0.2)

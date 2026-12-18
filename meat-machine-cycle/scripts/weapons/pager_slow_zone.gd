class_name PagerSlowZone
extends AOEZoneBase
## Pager-Bombe Slow-Field: verlangsamt Gegner um 50% fuer DURATION Sekunden.
## Keine Kollision noetig fuer Slow — per area_entered/exited.

const SLOW_FACTOR: float = 0.5
const ANIM_SLOW_FACTOR: float = 0.4
const _SLOWED := preload("res://resources/status_effects/slowed_status.tres")
const _VFX_SHEET := preload("res://assets/sfx/vfx_USB_and_pager.png")

var _slowed_enemies: Array = []
var _zone_sprite: Sprite2D = null
var _base_zone_scale: float = 0.0


func _ready() -> void:
	super._ready()
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _exit_tree() -> void:
	_restore_all_slowed()


func configure(p_dps: float, p_radius: float, p_size_scale: float = 1.0) -> void:
	super.setup(p_dps, p_radius, 3.5, p_size_scale, _SLOWED)
	## z_index kommt aus AOEZoneBase._ready (-4095, absolut).
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	const _ADD_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")
	_zone_sprite = Sprite2D.new()
	_zone_sprite.texture = _VFX_SHEET
	_zone_sprite.hframes = 2
	_zone_sprite.vframes = 2
	_zone_sprite.frame = 3
	_zone_sprite.material = _ADD_MAT
	_zone_sprite.modulate.a = 0.25
	var diam := radius * 2.0
	_base_zone_scale = diam / (float(_VFX_SHEET.get_width()) / 2.0)
	_zone_sprite.scale = Vector2.ONE * _base_zone_scale
	add_child(_zone_sprite)


func _process(delta: float) -> void:
	super._process(delta)
	if not (_zone_sprite and is_instance_valid(_zone_sprite)):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		_zone_sprite.modulate = Color(1.0, 1.0, 1.0, 0.28)
		_zone_sprite.scale = Vector2.ONE * _base_zone_scale
		return
	# Herzschlag: 2 Peaks pro Zyklus bei ~1.3 Hz
	var t := fmod(_elapsed * 1.3, 1.0)
	var pulse := 0.0
	if t < 0.10:     pulse = t / 0.10
	elif t < 0.20:   pulse = 1.0 - (t - 0.10) / 0.10
	elif t < 0.28:   pulse = (t - 0.20) / 0.08 * 0.55
	elif t < 0.38:   pulse = 0.55 - (t - 0.28) / 0.10 * 0.55
	_zone_sprite.modulate = Color(1.0, 1.0, 1.0, 0.20 + pulse * 0.35)
	_zone_sprite.scale = Vector2.ONE * _base_zone_scale * (1.0 + pulse * 0.07)


func _on_area_entered(area: Area2D) -> void:
	if not CoopManager.should_simulate():
		return
	if not (area is Hurtbox) or (area as Hurtbox).is_player:
		return
	var enemy := (area as Hurtbox).get_parent()
	if enemy is EnemyBase and enemy not in _slowed_enemies:
		_slowed_enemies.append(enemy)
		# SWARM-BUG-53: multiplikativ statt Absolut-Write — kollidiert sonst mit
		# der SLOWED-Delta-Buchhaltung des StatusEffectComponent.
		(enemy as EnemyBase).move_speed_multiplier = maxf(
				StatusEffectComponent.MIN_SPEED_MULTIPLIER,
				(enemy as EnemyBase).move_speed_multiplier * SLOW_FACTOR)
		_slow_enemy_anims(enemy)


func _on_area_exited(area: Area2D) -> void:
	if not (area is Hurtbox) or (area as Hurtbox).is_player:
		return
	var enemy := (area as Hurtbox).get_parent()
	_restore_speed(enemy)


func _slow_enemy_anims(enemy: Node) -> void:
	for node in enemy.find_children("*", "AnimationPlayer", true, false):
		(node as AnimationPlayer).speed_scale = ANIM_SLOW_FACTOR
	for node in enemy.find_children("*", "AnimatedSprite2D", true, false):
		(node as AnimatedSprite2D).speed_scale = ANIM_SLOW_FACTOR


func _restore_enemy_anims(enemy: Node) -> void:
	if not is_instance_valid(enemy):
		return
	for node in enemy.find_children("*", "AnimationPlayer", true, false):
		(node as AnimationPlayer).speed_scale = 1.0
	for node in enemy.find_children("*", "AnimatedSprite2D", true, false):
		(node as AnimatedSprite2D).speed_scale = 1.0


func _restore_speed(enemy_raw: Variant) -> void:
	var was_slowed := _slowed_enemies.has(enemy_raw)
	_slowed_enemies.erase(enemy_raw)
	if was_slowed and is_instance_valid(enemy_raw) and (enemy_raw is EnemyBase):
		var enemy := enemy_raw as EnemyBase
		# SWARM-BUG-53: genau den eigenen Faktor zurückrechnen, geclampt auf 1.0.
		enemy.move_speed_multiplier = minf(1.0,
				enemy.move_speed_multiplier / SLOW_FACTOR)
		_restore_enemy_anims(enemy)


func _restore_all_slowed() -> void:
	for enemy_raw: Variant in _slowed_enemies.duplicate():
		_restore_speed(enemy_raw)
	_slowed_enemies.clear()


func _on_expire() -> void:
	_restore_all_slowed()

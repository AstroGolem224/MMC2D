## Mikrowellen-Zone: Strahlungs-AOE mit DoT + Burning-Status + Abschluss-Explosion.
## Slow (50%) auf Gegner in der Zone via area_entered/area_exited.
## Erweitert AOEZoneBase. Wird von MikrowelleWeapon instanziiert.
class_name MikrowelleZone
extends AOEZoneBase

const EXPLOSION_DMG: float = 36.0
const SLOW_FACTOR: float = 0.5
const _BURNING    := preload("res://resources/status_effects/burning_data.tres")
const _TEXTURE    := preload("res://assets/weapons/microwave_v2.png")
const _RAD_TEX    := preload("res://assets/weapons/microwave_radiation_v2.png")
const _DEATH_VFX  := preload("res://scenes/vfx/death_explosion.tscn")
const _FADE_SHADER := preload("res://assets/shaders/microwave_zone_fade.gdshader")

static var _shared_rad_mat: ShaderMaterial = null
var _radiation_sprite: Sprite2D = null
var _slowed_enemies: Array = []
var _vis_acc: float = 0.0


static func _get_rad_material() -> ShaderMaterial:
	if _shared_rad_mat == null:
		_shared_rad_mat = ShaderMaterial.new()
		_shared_rad_mat.shader = _FADE_SHADER
	return _shared_rad_mat


func _ready() -> void:
	super._ready()
	# Mikrowellen-Gerät-Sprite (Charakter-Visual, oben)
	var sprite := Sprite2D.new()
	sprite.texture = _TEXTURE
	sprite.scale = Vector2(0.293, 0.293)  # microwave_v2 128x89 -> ~37px breit (wie zuvor)
	sprite.z_index = 2
	add_child(sprite)
	# Strahlungs-AOE Sprite (knapp über Tiles, unter allen anderen Sprites)
	_radiation_sprite = Sprite2D.new()
	_radiation_sprite.texture = _RAD_TEX
	_radiation_sprite.z_as_relative = false
	_radiation_sprite.z_index = -4095
	# Shared ShaderMaterial so all active microwave radiation discs batch cleanly.
	_radiation_sprite.material = _get_rad_material()
	add_child(_radiation_sprite)


func _on_tick_enemies(hits: Array[Node2D]) -> void:
	var i := _slowed_enemies.size() - 1
	while i >= 0:
		var er: Variant = _slowed_enemies[i]
		if not is_instance_valid(er) or not hits.has(er):
			_restore_speed(er)
		i -= 1
	for e: Node2D in hits:
		if is_instance_valid(e) and e is EnemyBase and not _slowed_enemies.has(e):
			_slowed_enemies.append(e)
			(e as EnemyBase).move_speed_multiplier = maxf(
					StatusEffectComponent.MIN_SPEED_MULTIPLIER,
					(e as EnemyBase).move_speed_multiplier * SLOW_FACTOR)


func configure(p_dps: float, p_size_scale: float = 1.0) -> void:
	super.setup(p_dps, 88.0, 4.0, p_size_scale, _BURNING)
	# radius ist jetzt gesetzt — Sprite auf AOE-Durchmesser skalieren
	if _radiation_sprite:
		var diam := radius * 2.0
		_radiation_sprite.scale = Vector2.ONE * (diam / 384.0)  # microwave_radiation_v2 = 384px


func _process(delta: float) -> void:
	super._process(delta)
	_vis_acc += delta
	if _vis_acc < 0.05:
		return
	var dt_vis := _vis_acc
	_vis_acc = 0.0
	if is_instance_valid(_radiation_sprite):
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		_radiation_sprite.visible = vfx_scale > 0.001
		if not _radiation_sprite.visible:
			return
		if SettingsManager and SettingsManager.get_reduced_motion():
			_radiation_sprite.modulate.a = 0.26 * vfx_scale
		else:
			var t := absf(sin(_elapsed * 2.0))  # langsameres Pulsieren (war 6.0)
			# +25% transparenter (0.21..0.49 -> 0.16..0.37); radialer Verlauf via Shader
			_radiation_sprite.modulate.a = lerpf(0.16, 0.37, t) * vfx_scale
			_radiation_sprite.rotation += dt_vis * 0.45


func _exit_tree() -> void:
	for enemy_raw: Variant in _slowed_enemies.duplicate():
		_restore_speed(enemy_raw)
	_slowed_enemies.clear()


func _on_area_entered(area: Area2D) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(area) or not (area is Hurtbox) or (area as Hurtbox).is_player:
		return
	var enemy := (area as Hurtbox).get_parent()
	if is_instance_valid(enemy) and enemy is EnemyBase and not _slowed_enemies.has(enemy):
		# SWARM-BUG-53: multiplikativ statt Absolut-Write — kollidiert sonst mit
		# der SLOWED-Delta-Buchhaltung des StatusEffectComponent.
		_slowed_enemies.append(enemy)
		(enemy as EnemyBase).move_speed_multiplier = maxf(
				StatusEffectComponent.MIN_SPEED_MULTIPLIER,
				(enemy as EnemyBase).move_speed_multiplier * SLOW_FACTOR)


func _on_area_exited(area: Area2D) -> void:
	if not is_instance_valid(area) or not (area is Hurtbox) or (area as Hurtbox).is_player:
		return
	_restore_speed((area as Hurtbox).get_parent())


## SWARM-BUG-53: nimmt genau den eigenen Slow-Faktor wieder raus (einmalig pro
## Gegner, geclampt auf 1.0) statt move_speed_multiplier hart zu überschreiben.
func _restore_speed(enemy_raw: Variant) -> void:
	var was_slowed := _slowed_enemies.has(enemy_raw)
	_slowed_enemies.erase(enemy_raw)
	if was_slowed and is_instance_valid(enemy_raw) and enemy_raw is EnemyBase:
		(enemy_raw as EnemyBase).move_speed_multiplier = minf(1.0,
				(enemy_raw as EnemyBase).move_speed_multiplier / SLOW_FACTOR)


func _on_expire() -> void:
	for enemy_raw: Variant in _slowed_enemies.duplicate():
		_restore_speed(enemy_raw)
	_slowed_enemies.clear()
	if CoopManager.should_simulate() and EnemyQueryCache:
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n := mini(enemies.size(), positions.size())
		var ox := global_position.x
		var oy := global_position.y
		var r := radius + 20.0
		var r_sq := r * r
		var hits: Array[Hurtbox] = []
		for i in n:
			var ep := positions[i]
			var dx := ep.x - ox
			if dx > r or dx < -r: continue
			var dy := ep.y - oy
			if dy > r or dy < -r: continue
			if dx * dx + dy * dy > r_sq: continue
			var enemy := enemies[i]
			if not is_instance_valid(enemy) or enemy.is_queued_for_deletion(): continue
			var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
			if is_instance_valid(hb) and not hb.is_player:
				hits.append(hb)
		for hb: Hurtbox in hits:
			if is_instance_valid(hb):
				hb.receive_hit(EXPLOSION_DMG, 60.0, Vector2.ZERO, self)
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx := _DEATH_VFX.instantiate()
	vfx.global_position = global_position
	# R3-STAB-01: Szenenwechsel-sicher (current_scene kann 1 Frame null sein).
	if not SceneHelper.spawn_into_scene(get_tree(), vfx):
		return



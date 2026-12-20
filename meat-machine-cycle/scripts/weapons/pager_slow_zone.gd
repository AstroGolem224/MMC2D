class_name PagerSlowZone
extends AOEZoneBase
## Pager-Bombe Slow-Field: verlangsamt Gegner um 50% fuer DURATION Sekunden.
## Keine Kollision noetig fuer Slow — per area_entered/exited.

const SLOW_FACTOR: float = 0.5
const ANIM_SLOW_FACTOR: float = 0.4
const _MAX_ACTIVE: int = 12
const _MERGE_DIST_SQ: float = 72.0 * 72.0
const _MAX_STACKS: int = 4
const _SLOWED := preload("res://resources/status_effects/slowed_status.tres")
const _VFX_SHEET := preload("res://assets/sfx/vfx_USB_and_pager.png")
const _ADD_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")

static var _active: Array[PagerSlowZone] = []

var _slowed_enemies: Array = []
var _zone_sprite: Sprite2D = null
var _base_zone_scale: float = 0.0
var _vis_acc: float = 0.0
var _base_dps: float = 0.0
var _stacks: int = 1


static func clear_registry() -> void:
	_active.clear()


static func _get_layer(tree: SceneTree) -> Node:
	if tree == null or tree.current_scene == null:
		return null
	var root := tree.current_scene
	var existing := root.get_node_or_null("PagerSlowZoneLayer")
	if existing != null:
		return existing
	var layer := Node2D.new()
	layer.name = "PagerSlowZoneLayer"
	# NOT in "wrap_map_container": WrapWorldController shifts world-space zone children seamlessly.
	layer.z_as_relative = false
	layer.z_index = -4095
	root.add_child(layer)
	return layer


static func spawn_or_merge(tree: SceneTree, pos: Vector2, scene: PackedScene, p_dps: float, p_radius: float, p_size_scale: float, p_owner: Node) -> PagerSlowZone:
	var i := _active.size() - 1
	var nearest: PagerSlowZone = null
	var nearest_d := INF
	while i >= 0:
		var z: PagerSlowZone = _active[i]
		if not is_instance_valid(z) or not z.is_inside_tree() or z.is_queued_for_deletion():
			_active.remove_at(i)
			i -= 1
			continue
		var d_sq := z.global_position.distance_squared_to(pos)
		if d_sq <= _MERGE_DIST_SQ:
			z._merge_stack(p_dps)
			return z
		if d_sq < nearest_d:
			nearest_d = d_sq
			nearest = z
		i -= 1
	if _active.size() >= _MAX_ACTIVE and is_instance_valid(nearest):
		nearest._merge_stack(p_dps)
		return nearest
	var layer := _get_layer(tree)
	if layer == null or scene == null:
		return null
	var zone := scene.instantiate() as PagerSlowZone
	if zone == null:
		return null
	zone.global_position = pos
	zone._owner_player = p_owner
	layer.add_child(zone)
	zone.configure(p_dps, p_radius, p_size_scale)
	return zone


func _merge_stack(p_dps: float) -> void:
	_elapsed = 0.0
	modulate.a = 1.0
	if _stacks < _MAX_STACKS:
		_stacks += 1
		dps = _base_dps * (1.0 + 0.35 * float(_stacks - 1))


func _ready() -> void:
	super._ready()
	if not _active.has(self):
		_active.append(self)


func _exit_tree() -> void:
	_active.erase(self)
	_restore_all_slowed()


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
			_slow_enemy_anims(e)


func configure(p_dps: float, p_radius: float, p_size_scale: float = 1.0) -> void:
	_base_dps = p_dps
	_stacks = 1
	super.setup(p_dps, p_radius, 3.5, p_size_scale, _SLOWED)
	## z_index kommt aus AOEZoneBase._ready (-4095, absolut).
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if _zone_sprite == null:
		_zone_sprite = Sprite2D.new()
		_zone_sprite.texture = _VFX_SHEET
		_zone_sprite.hframes = 2
		_zone_sprite.vframes = 2
		_zone_sprite.frame = 3
		_zone_sprite.material = _ADD_MAT
		_zone_sprite.modulate.a = 0.25
		add_child(_zone_sprite)
	var diam := radius * 2.0
	_base_zone_scale = diam / (float(_VFX_SHEET.get_width()) / 2.0)
	_zone_sprite.scale = Vector2.ONE * _base_zone_scale


func _process(delta: float) -> void:
	super._process(delta)
	_vis_acc += delta
	if _vis_acc < 0.05:
		return
	_vis_acc = 0.0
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
	for ch in enemy.get_children():
		if ch is AnimationPlayer:
			(ch as AnimationPlayer).speed_scale = ANIM_SLOW_FACTOR
		elif ch is AnimatedSprite2D:
			(ch as AnimatedSprite2D).speed_scale = ANIM_SLOW_FACTOR


func _restore_enemy_anims(enemy: Node) -> void:
	if not is_instance_valid(enemy):
		return
	for ch in enemy.get_children():
		if ch is AnimationPlayer:
			(ch as AnimationPlayer).speed_scale = 1.0
		elif ch is AnimatedSprite2D:
			(ch as AnimatedSprite2D).speed_scale = 1.0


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

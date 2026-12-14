class_name BiohazardZone
extends Area2D
## Giftfeld bei Projektil-Aufprall. Verursacht Status-Schaden an Gegnern fuer LIFETIME Sekunden.

const _GROUND_SMOKE := preload("res://scenes/vfx/ground_smoke.tscn")
const LIFETIME: float = 2.0
const TICK_INTERVAL: float = 0.5
const ZONE_DAMAGE: float = 2.0

var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _status_effect: StatusEffectData = null
var _glow: Sprite2D = null


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 16
	monitoring = true
	_glow = get_node_or_null("Glow") as Sprite2D
	_spawn_ground_smoke()


func _spawn_ground_smoke() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not col or not col.shape is CircleShape2D:
		return
	var radius := (col.shape as CircleShape2D).radius
	var smoke: GroundSmoke = _GROUND_SMOKE.instantiate()
	# R3-STAB-01: Szenenwechsel-sicher (current_scene kann 1 Frame null sein).
	if not SceneHelper.spawn_into_scene(get_tree(), smoke):
		return
	smoke.global_position = global_position
	smoke.setup(radius, LIFETIME)


func setup(status: StatusEffectData) -> void:
	_status_effect = status


func _process(delta: float) -> void:
	_elapsed += delta
	_tick_timer += delta
	if _glow:
		var t := _elapsed / LIFETIME
		_glow.modulate.a = 0.5 * (1.0 - t)
	if _tick_timer >= TICK_INTERVAL:
		_tick_timer = 0.0
		_apply_tick()
	if _elapsed >= LIFETIME:
		queue_free()


func _apply_tick() -> void:
	for area in get_overlapping_areas():
		if not (area is Hurtbox):
			continue
		var enemy := area.get_parent()
		if not is_instance_valid(enemy):
			continue
		(area as Hurtbox).receive_hit(ZONE_DAMAGE, 0.0, Vector2.ZERO, self)
		if _status_effect and enemy.has_method("apply_status"):
			enemy.apply_status(_status_effect, self)

func apply_size_scale(sc: float) -> void:
	if is_equal_approx(sc, 1.0):
		return
	for child in get_children():
		if child is CollisionShape2D:
			var col := child as CollisionShape2D
			if col.shape is CircleShape2D:
				col.shape = col.shape.duplicate()
				(col.shape as CircleShape2D).radius *= sc
			elif col.shape is RectangleShape2D:
				col.shape = col.shape.duplicate()
				(col.shape as RectangleShape2D).size *= sc
		elif child is Sprite2D:
			(child as Sprite2D).scale *= Vector2(sc, sc)

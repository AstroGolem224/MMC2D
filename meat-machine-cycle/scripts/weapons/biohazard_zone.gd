class_name BiohazardZone
extends Area2D
## Giftfeld bei Projektil-Aufprall. Verursacht Status-Schaden an Gegnern fuer LIFETIME Sekunden.

const _GROUND_SMOKE := preload("res://scenes/vfx/ground_smoke.tscn")
const LIFETIME: float = 2.0
const TICK_INTERVAL: float = 0.5
const ZONE_DAMAGE: float = 2.0

var is_player_projectile: bool = true
var _owner_player: Node = null
var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _redraw_accum: float = 0.0
var _status_effect: StatusEffectData = null
var _glow: Sprite2D = null
var _visual_radius: float = 45.0


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 16
	monitoring = true
	_glow = get_node_or_null("Glow") as Sprite2D
	if _glow:
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		_glow.visible = vfx_scale > 0.001
		_glow.modulate.a = 0.82 * vfx_scale
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is CircleShape2D:
		_visual_radius = (col.shape as CircleShape2D).radius
	_spawn_ground_smoke()
	queue_redraw()


func _spawn_ground_smoke() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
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
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		var t := clampf(_elapsed / LIFETIME, 0.0, 1.0)
		var fade := 1.0 if t < 0.65 else clampf((1.0 - t) / 0.35, 0.0, 1.0)
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
		if _glow:
			_glow.visible = vfx_scale > 0.001
			if _glow.visible:
				var pulse := 0.95 if reduced else (0.92 + 0.08 * sin(_elapsed * 7.5))
				_glow.modulate.a = 0.82 * fade * pulse * vfx_scale
		queue_redraw()
	if _tick_timer >= TICK_INTERVAL:
		_tick_timer = 0.0
		_apply_tick()
	if _elapsed >= LIFETIME:
		queue_free()


func _draw() -> void:
	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	if vfx_scale <= 0.001:
		return
	var t := clampf(_elapsed / LIFETIME, 0.0, 1.0)
	var fade := 1.0 if t < 0.65 else clampf((1.0 - t) / 0.35, 0.0, 1.0)
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var pulse := 0.92 if reduced else (0.85 + 0.15 * sin(_elapsed * 6.5))
	var fill_col := Color(0.28, 0.95, 0.14, 0.16 * fade * pulse * vfx_scale)
	var ring_col := Color(0.55, 1.0, 0.22, 0.68 * fade * pulse * vfx_scale)
	draw_circle(Vector2.ZERO, _visual_radius, fill_col)
	draw_arc(Vector2.ZERO, _visual_radius, 0.0, TAU, 36, ring_col, 2.0, false)


func _apply_tick() -> void:
	if not CoopManager.should_simulate():
		return
	for area_raw: Variant in get_overlapping_areas().duplicate():
		if not is_instance_valid(area_raw) or not (area_raw is Hurtbox):
			continue
		var hb := area_raw as Hurtbox
		if hb.is_player:
			continue
		var enemy := hb.get_parent()
		if not is_instance_valid(enemy):
			continue
		hb.receive_hit(ZONE_DAMAGE, 0.0, Vector2.ZERO, self)
		if _status_effect and is_instance_valid(enemy) and enemy.has_method("apply_status"):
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
				_visual_radius = (col.shape as CircleShape2D).radius
			elif col.shape is RectangleShape2D:
				col.shape = col.shape.duplicate()
				(col.shape as RectangleShape2D).size *= sc
		elif child is Sprite2D:
			(child as Sprite2D).scale *= Vector2(sc, sc)
	queue_redraw()

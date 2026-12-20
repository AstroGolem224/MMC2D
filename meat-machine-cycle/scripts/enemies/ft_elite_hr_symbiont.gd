## ft_elite_hr_symbiont.gd
## Elite "HR-Symbiont" (Biom 07, Rusher/Assassin).
## Leap & Pin: springt ueber weite Distanzen auf den Spieler (State "Attack" =
## ft_symbiont_leap.gd). Waehrend des Sprungs laeuft ein Ghost-Sprite-Motion-Trail.
## Crit-Treffer waehrend des Flugs: roter Blutspritzer-Burst via GPUParticles2D
## mit additivem Blending.

class_name FtEliteHrSymbiont
extends EnemyBase

const GHOST_FADE_TIME: float = 0.35
const GHOST_COLOR := Color(1.0, 0.45, 0.45, 0.55)
const _GHOST_GROUP := &"symbiont_ghost"
const _MAX_GHOSTS: int = 16
const _MAX_BLOOD: int = 6
static var _active_blood: int = 0
static var _blood_ramp_tex: GradientTexture1D = null
static var _blood_canvas_mat: CanvasItemMaterial = null

## Vom Leap-State gesetzt, solange der Symbiont in der Luft ist.
var is_leaping: bool = false


static func _on_blood_exiting() -> void:
	_active_blood = maxi(0, _active_blood - 1)


func _ready() -> void:
	super._ready()
	# Kontaktschaden nur waehrend des Leaps (Assassin) — Hitbox startet inaktiv,
	# der Leap-State aktiviert sie fuer die Flugphase.
	var hb := get_node_or_null("Hitbox") as Hitbox
	if hb:
		hb.set_active(false)


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node) -> void:
	super._on_hit_received(damage, knockback_force, direction, source)
	if is_leaping and last_hit_was_crit:
		_spawn_crit_blood(direction)


## Ghost-Kopie des aktuellen Sprite-Frames, fadet aus — Motion-Trail im Sprung.
func spawn_ghost() -> void:
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	if not is_instance_valid(sprite) or not (sprite is Sprite2D) or not (sprite as Sprite2D).texture:
		return
	var tree := get_tree()
	if tree and tree.get_node_count_in_group(_GHOST_GROUP) >= _MAX_GHOSTS:
		return
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr := sprite as Sprite2D
	var ghost := Sprite2D.new()
	ghost.add_to_group(_GHOST_GROUP)
	ghost.texture = spr.texture
	ghost.hframes = spr.hframes
	ghost.vframes = spr.vframes
	ghost.frame = spr.frame
	ghost.flip_h = spr.flip_h
	ghost.scale = spr.global_scale
	ghost.modulate = Color(GHOST_COLOR.r, GHOST_COLOR.g, GHOST_COLOR.b, GHOST_COLOR.a * vfx_a)
	ghost.z_as_relative = false
	ghost.z_index = z_index - 1
	if not EnemyBase.spawn_into_scene(tree, ghost):
		return
	ghost.global_position = spr.global_position
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, GHOST_FADE_TIME)
	tween.tween_callback(ghost.queue_free)


## Intensiver roter Blutspritzer-Burst (additive), one-shot, freed sich selbst.
func _spawn_crit_blood(hit_direction: Vector2) -> void:
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	if _active_blood >= _MAX_BLOOD:
		return
	if _blood_ramp_tex == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.15, 0.1, 1.0))
		ramp.set_color(1, Color(0.6, 0.0, 0.0, 0.0))
		_blood_ramp_tex = GradientTexture1D.new()
		_blood_ramp_tex.gradient = ramp
	if _blood_canvas_mat == null:
		_blood_canvas_mat = CanvasItemMaterial.new()
		_blood_canvas_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var ps := GPUParticles2D.new()
	ps.one_shot = true
	ps.emitting = true
	ps.amount = 48
	ps.lifetime = 0.55
	ps.explosiveness = 0.95
	ps.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(hit_direction.x, hit_direction.y, 0.0)
	mat.spread = 70.0
	mat.initial_velocity_min = 120.0
	mat.initial_velocity_max = 340.0
	mat.gravity = Vector3(0.0, 480.0, 0.0)
	mat.damping_min = 40.0
	mat.damping_max = 90.0
	mat.scale_min = 2.0
	mat.scale_max = 4.5
	mat.color = Color(1.0, 0.08, 0.05, vfx_a)
	mat.color_ramp = _blood_ramp_tex
	ps.process_material = mat
	ps.material = _blood_canvas_mat
	if not EnemyBase.spawn_into_scene(get_tree(), ps):
		return
	_active_blood += 1
	ps.tree_exiting.connect(_on_blood_exiting, CONNECT_ONE_SHOT)
	ps.global_position = global_position
	var tw := ps.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(ps.queue_free)

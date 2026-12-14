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

## Vom Leap-State gesetzt, solange der Symbiont in der Luft ist.
var is_leaping: bool = false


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
	if not sprite or not sprite.texture:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.scale = sprite.global_scale
	ghost.modulate = GHOST_COLOR
	ghost.z_as_relative = false
	ghost.z_index = z_index - 1
	if not EnemyBase.spawn_into_scene(get_tree(), ghost):
		return
	ghost.global_position = sprite.global_position
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, GHOST_FADE_TIME)
	tween.tween_callback(ghost.queue_free)


## Intensiver roter Blutspritzer-Burst (additive), one-shot, freed sich selbst.
func _spawn_crit_blood(hit_direction: Vector2) -> void:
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
	mat.color = Color(1.0, 0.08, 0.05, 1.0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.15, 0.1, 1.0))
	ramp.set_color(1, Color(0.6, 0.0, 0.0, 0.0))
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	mat.color_ramp = ramp_tex
	ps.process_material = mat
	var canvas_mat := CanvasItemMaterial.new()
	canvas_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ps.material = canvas_mat
	if not EnemyBase.spawn_into_scene(get_tree(), ps):
		return
	ps.global_position = global_position
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(ps):
			ps.queue_free()
	)

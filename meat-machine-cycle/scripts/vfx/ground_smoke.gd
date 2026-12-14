class_name GroundSmoke
extends Node2D
## Boden-Rauch-VFX fuer AoE-Zonen und Treffer-Effekte.
## Prozedural gezeichnet (kein Nebel.png mehr). Weiche Kreise mit Drift.

const _PARTICLE_COUNT: int = 5
const _FADE_IN: float = 0.25
const _FADE_OUT: float = 0.6

var _duration: float = 3.0
var _radius: float = 80.0
var _particles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _vfx_alpha: float = 1.0


func setup(p_radius: float, p_duration: float = 3.0) -> void:
	# LOWEND-05: Rein kosmetischer Boden-Rauch — bei vfx_alpha~0 gar nicht aufbauen.
	if SettingsManager and SettingsManager.vfx_disabled():
		queue_free()
		return
	_radius = p_radius
	_duration = p_duration
	_vfx_alpha = SettingsManager.get_vfx_alpha()
	SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)
	# Boden-Effekt: absolut unter allen y-sortierten Entities (Gegner/Player
	# laufen -4095..4096), aber ueber Floor-Tiles (-4096) und AoE-Zonen (-4095).
	# Vorher relativ z=-1 -> verdeckte alle Gegner mit negativem Welt-y.
	z_as_relative = false
	z_index = -4093

	for i in _PARTICLE_COUNT:
		var angle := TAU * float(i) / float(_PARTICLE_COUNT) + randf_range(-0.3, 0.3)
		var dist := p_radius * randf_range(0.1, 0.4)
		var pos := Vector2(cos(angle), sin(angle)) * dist
		var r := p_radius * randf_range(0.4, 0.8)
		var drift := Vector2(randf_range(-1.0, 1.0), randf_range(-1.5, -0.5)) * 14.0
		var delay := float(i) * 0.06
		_particles.append({
			"pos": pos, "radius": r, "drift": drift,
			"delay": delay, "alpha": 0.0, "scale": 0.0
		})

	var cleanup := create_tween()
	cleanup.tween_interval(_duration + 0.2)
	cleanup.tween_callback(queue_free)


func _on_vfx_alpha_changed(v: float) -> void:
	_vfx_alpha = v


## STAB-101: SettingsManager (Autoload) ueberlebt dieses VFX — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func _process(delta: float) -> void:
	_elapsed += delta
	for p in _particles:
		var t: float = _elapsed - float(p["delay"])
		if t < 0.0:
			continue
		var total: float = _duration - float(p["delay"])
		var fade_in_end: float = _FADE_IN
		var fade_out_start: float = total - _FADE_OUT

		if t < fade_in_end:
			var f: float = t / fade_in_end
			p["alpha"] = f * randf_range(0.2, 0.35) * _vfx_alpha
			p["scale"] = f
		elif t < fade_out_start:
			p["alpha"] = randf_range(0.2, 0.35) * _vfx_alpha
			p["scale"] = lerpf(1.0, 1.25, (t - fade_in_end) / (fade_out_start - fade_in_end))
		else:
			var f: float = 1.0 - (t - fade_out_start) / _FADE_OUT
			p["alpha"] = maxf(0.0, f * 0.3 * _vfx_alpha)
			p["scale"] = lerpf(1.25, 1.4, 1.0 - f)

		var drift_progress: float = clampf(t / total, 0.0, 1.0)
		p["pos"] = Vector2(p["pos"]) + Vector2(p["drift"]) * delta * drift_progress

	queue_redraw()


func _draw() -> void:
	for p in _particles:
		var a: float = float(p["alpha"])
		if a <= 0.01:
			continue
		var r: float = float(p["radius"]) * float(p["scale"])
		var pos: Vector2 = Vector2(p["pos"])
		# Soft smoke circles — dark grey-green, multiple rings for softness
		draw_circle(pos, r, Color(0.18, 0.22, 0.15, a * 0.5))
		draw_circle(pos, r * 0.7, Color(0.22, 0.28, 0.18, a * 0.7))
		draw_circle(pos, r * 0.4, Color(0.25, 0.32, 0.2, a * 0.9))

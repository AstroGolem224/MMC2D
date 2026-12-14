class_name BurnFlames
extends Node2D
## Loopende Brand-Flammen für brennende Gegner (BURNING-Status).
## Prozedural gezeichnet (kein Texture-Asset). Wird vom StatusEffectComponent als
## Kind des Gegners gespawnt und beim Ablauf des Brands wieder freigegeben.
## Quality-gated + global gecappt — bei vielen brennenden Gegnern bleibt es billig.

const _PARTICLE_COUNT: int = 6
const _LIFE_MIN: float = 0.35
const _LIFE_MAX: float = 0.6
const _RISE: float = 34.0          ## px pro Sekunde Aufstieg
const _MAX_ACTIVE: int = 24        ## globaler Cap (wie Projektil-VFX)

static var _active_count: int = 0

var _spread: float = 14.0
var _flames: Array[Dictionary] = []
var _vfx_alpha: float = 1.0
var _counted: bool = false


## Liefert false, wenn VFX deaktiviert oder Cap erreicht — Aufrufer spawnt dann nichts.
static func can_spawn() -> bool:
	if SettingsManager and SettingsManager.vfx_disabled():
		return false
	return _active_count < _MAX_ACTIVE


func setup(p_spread: float = 14.0) -> void:
	_spread = maxf(6.0, p_spread)
	_vfx_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	if SettingsManager:
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)
	z_as_relative = true
	z_index = 1                      ## knapp über dem Gegner-Sprite
	_active_count += 1
	_counted = true
	for i in _PARTICLE_COUNT:
		_flames.append(_spawn_flame(randf_range(0.0, _LIFE_MAX)))


func _spawn_flame(start_age: float = 0.0) -> Dictionary:
	return {
		"x": randf_range(-_spread, _spread),
		"base_r": randf_range(_spread * 0.35, _spread * 0.6),
		"life": randf_range(_LIFE_MIN, _LIFE_MAX),
		"age": start_age,
		"wobble": randf_range(0.0, TAU),
	}


func _on_vfx_alpha_changed(v: float) -> void:
	_vfx_alpha = v


func _exit_tree() -> void:
	if _counted:
		_active_count = maxi(0, _active_count - 1)
		_counted = false
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func _process(delta: float) -> void:
	for f in _flames:
		f["age"] += delta
		if f["age"] >= f["life"]:
			# respawnen → Dauerbrand-Loop
			var nf := _spawn_flame()
			f["x"] = nf["x"]; f["base_r"] = nf["base_r"]
			f["life"] = nf["life"]; f["age"] = 0.0; f["wobble"] = nf["wobble"]
	queue_redraw()


func _draw() -> void:
	for f in _flames:
		var t: float = float(f["age"]) / float(f["life"])      ## 0..1
		var rise: float = -t * _RISE                            ## steigt nach oben
		var wob: float = sin(float(f["wobble"]) + t * 8.0) * 3.0
		var pos := Vector2(float(f["x"]) + wob, rise)
		var r: float = float(f["base_r"]) * (1.0 - t * 0.7)    ## schrumpft
		var a: float = (1.0 - t) * 0.85 * _vfx_alpha
		if a <= 0.01 or r <= 0.5:
			continue
		# Außen rot, Mitte orange, Kern gelb-weiß — Flammen-Verlauf
		draw_circle(pos, r,        Color(0.95, 0.25, 0.05, a * 0.5))
		draw_circle(pos, r * 0.65, Color(1.0,  0.55, 0.12, a * 0.75))
		draw_circle(pos, r * 0.32, Color(1.0,  0.9,  0.5,  a))

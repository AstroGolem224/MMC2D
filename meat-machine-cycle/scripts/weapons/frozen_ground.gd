## Gefrorener Boden: Cyan-weisses Eisfeld mit Frozen-Debuff (+30% eingehender Schaden).
class_name FrozenGround
extends AOEZoneBase

const _TEX := preload("res://assets/weapons/zones/tkff_frostzone.png")
const _VFX_BASE_ALPHA: float = 0.65

var _vfx_spr: Sprite2D = null

func setup(p_dps: float, p_radius: float, p_dur: float,
		p_size_scale: float = 1.0, p_status: StatusEffectData = null) -> void:
	super.setup(p_dps, p_radius, p_dur, p_size_scale, p_status)
	var tex := _TEX
	if tex:
		_vfx_spr = Sprite2D.new()
		_vfx_spr.texture = tex
		_vfx_spr.z_index = -1
		_vfx_spr.scale = Vector2.ONE * ((radius * 2.0) / float(tex.get_width()))
		_vfx_spr.modulate.a = _VFX_BASE_ALPHA * SettingsManager.get_vfx_alpha()
		add_child(_vfx_spr)
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)


func _on_vfx_alpha_changed(v: float) -> void:
	if is_instance_valid(_vfx_spr):
		_vfx_spr.modulate.a = _VFX_BASE_ALPHA * v


## STAB-101: SettingsManager (Autoload) ueberlebt diese Zone — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func _draw() -> void:
	var t := absf(sin(_elapsed * 2.0))
	draw_circle(Vector2.ZERO, radius, Color(0.4, 0.8, 1.0, 0.08))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(0.8, 0.95, 1.0, lerpf(0.35, 0.7, t)), 1.5)

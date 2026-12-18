extends Projectile
## Kabel-Peitsche Projektil: spielt 4-Frame-Spritesheet synchron zur Flugdistanz ab.

const _BLITZ_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_blitz.png")
const _HIT_VFX := preload("res://scripts/vfx/sprite_hit_vfx.gd")


var _cable_spr: Sprite2D = null


func _ready() -> void:
	super._ready()
	_cable_spr = get_node_or_null("Sprite") as Sprite2D


func _on_area_entered(area: Area2D) -> void:
	if not _hit and area is Hurtbox and not (area as Hurtbox).is_player:
		if not (area.get_instance_id() in _hit_rids) and not (SettingsManager and SettingsManager.vfx_disabled()):
			var vfx := _HIT_VFX.new()
			vfx.setup(_BLITZ_TEX, 44.0)
			vfx.global_position = global_position
			SceneHelper.spawn_into_scene(get_tree(), vfx)
	super._on_area_entered(area)


func _physics_process(delta: float) -> void:
	super(delta)
	if _cable_spr and max_distance > 0.0:
		_cable_spr.frame = mini(int((_traveled / max_distance) * 4.0), 3)

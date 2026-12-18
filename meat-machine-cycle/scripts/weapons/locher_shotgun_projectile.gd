extends Projectile
## Locher-Shotgun Projektil: spawnt Schrotfeuer-VFX bei Treffer.

const _SCHROT_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_schrot_feuer.png")
const _HIT_VFX := preload("res://scripts/vfx/sprite_hit_vfx.gd")


func _on_area_entered(area: Area2D) -> void:
	if not _hit and area is Hurtbox and not (area as Hurtbox).is_player:
		if not (SettingsManager and SettingsManager.vfx_disabled()):
			var vfx := _HIT_VFX.new()
			vfx.setup(_SCHROT_TEX, 42.0)
			vfx.global_position = global_position
			SceneHelper.spawn_into_scene(get_tree(), vfx)
	super._on_area_entered(area)

class_name MikrowelleWeapon
extends WeaponBase

const _ZONE_SCENE := preload("res://scenes/weapons/mikrowelle_zone.tscn")


## Cap auf 1.0: verhindert dass Attack-Speed-Buffs den 2s-Floor unterlaufen.
## Slows wirken weiterhin (< 1.0).
func _get_attack_speed() -> float:
	return minf(super._get_attack_speed(), 1.0)


func _fire_impl(_direction: Vector2) -> void:
	var zone: MikrowelleZone = _ZONE_SCENE.instantiate()
	zone._owner_player = _owner_body if is_instance_valid(_owner_body) else null
	if not SceneHelper.spawn_into_scene(get_tree(), zone):
		return  # R3-STAB-02: Szenenwechsel-sicher
	zone.global_position = _owner_body.global_position
	var size_scale := 1.0
	var st = _owner_body.get("stats") if _owner_body else null
	if st:
		size_scale = st.aoe_size_scale
	zone.configure(weapon_data.damage, size_scale)

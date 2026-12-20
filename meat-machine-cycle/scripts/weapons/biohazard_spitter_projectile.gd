class_name BiohazardSpitterProjectile
extends Projectile

const _GAS_CLOUD := preload("res://scenes/weapons/gas9_cloud.tscn")


func _despawn() -> void:
	# Auch wenn das Bio-Projektil am Ende seiner Flugbahn auf den Boden aufschlaegt
	# (ohne vorher Gegner/Wand getroffen zu haben), spawnt es seine sichtbare Gift-Zone.
	if not _hit and _traveled >= max_distance and is_inside_tree():
		_hit = true
		_spawn_impact(-1)
	super._despawn()


func _spawn_impact_zone(root: Node) -> void:
	BiohazardZone.spawn_or_merge(
		root,
		global_position,
		_status_effect,
		_aoe_size_scale,
		_owner_player if is_instance_valid(_owner_player) else null,
		spawn_on_impact
	)


func _spawn_impact(enemy_category: int = -1) -> void:
	super._spawn_impact(enemy_category)
	if not is_inside_tree():
		return
	var root := get_tree().current_scene
	if not is_instance_valid(root):
		return
	var spawn_pos := global_position
	var cloud := Gas9Cloud.spawn_or_merge(
		root,
		spawn_pos,
		damage,
		_owner_player if is_instance_valid(_owner_player) else null,
		_GAS_CLOUD
	)
	if cloud != null and not cloud.is_inside_tree() and not cloud._queued_attach:
		cloud._owner_player = _owner_player if is_instance_valid(_owner_player) else null
		cloud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		SceneHelper.add_child_deferred_safe(root, cloud, spawn_pos)

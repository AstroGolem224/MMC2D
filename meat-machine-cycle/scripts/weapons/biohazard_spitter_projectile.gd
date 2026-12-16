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


func _spawn_impact(enemy_category: int = -1) -> void:
	super._spawn_impact(enemy_category)
	if not is_inside_tree():
		return
	var spawn_pos := global_position
	var cloud := _GAS_CLOUD.instantiate() as Gas9Cloud
	cloud.setup(damage)
	cloud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var scene_root := get_tree().current_scene
	if not scene_root:
		cloud.queue_free()
		return
	(func() -> void:
		if is_instance_valid(scene_root) and is_instance_valid(cloud):
			scene_root.add_child(cloud)
			cloud.global_position = spawn_pos
		elif is_instance_valid(cloud):
			cloud.queue_free()
	).call_deferred()

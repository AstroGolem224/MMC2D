class_name FirewallEnemy
extends EnemyBase


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, _source: Node) -> void:
	super._on_hit_received(damage, knockback_force, direction, _source)
	_flash_cyan()


func _flash_cyan() -> void:
	if not sprite or not sprite is CanvasItem:
		return
	var spr := sprite as CanvasItem
	var tw := create_tween()
	tw.tween_property(spr, "modulate", Color(0.0, 1.0, 1.0, 1.0), 0.02)
	tw.tween_property(spr, "modulate", Color.WHITE, 0.08)

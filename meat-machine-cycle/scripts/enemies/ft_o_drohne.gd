class_name FtODrohne
extends EnemyBase


func _ready() -> void:
	super._ready()
	EnemyIdleAnim.start_bob(sprite as Node2D, 1.0, 0.9)

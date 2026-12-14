## pl_akten_zombie.gd
## Direction-locked Charger. Visiert Player beim Sehen an, läuft stur weiter.

class_name PlAktenZombie
extends EnemyBase


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.5, 1.0)

## pl_festplatten_spucker.gd
## Schwerer Robot mit Festplatten-Burst (3x Splitter pro Salve).
## Verhalten kommt aus EnemyData (burst_count, burst_interval) + enemy_attack_ranged.

class_name PlFestplattenSpucker
extends EnemyBase


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 0.8, 1.4)

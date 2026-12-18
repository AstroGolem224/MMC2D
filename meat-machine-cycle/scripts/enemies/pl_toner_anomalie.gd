## pl_toner_anomalie.gd
## Langsamer Blob. Hinterlässt alle 2.5s eine Toner-Pfütze (Slow + Tick-DMG).

class_name PlTonerAnomalie
extends EnemyBase

const PUDDLE_SCENE := preload("res://scenes/enemies/06_recycling/pl_toner_puddle.tscn")
const PUDDLE_INTERVAL: float = 2.5

var _puddle_timer: float = 1.0


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.0, 1.2)


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_puddle_timer -= delta
	if _puddle_timer <= 0.0:
		_puddle_timer = PUDDLE_INTERVAL
		_drop_puddle()


func _drop_puddle() -> void:
	var parent := get_parent()
	if not parent:
		return
	var puddle := PUDDLE_SCENE.instantiate()
	var spawn_pos := global_position
	parent.call_deferred("add_child", puddle)
	puddle.set_deferred("global_position", spawn_pos)

## ds_datenpaket.gd
## Ranged-Enemy. Schnelles Datenpaket. Teleportiert beim Spawn nah an den Spieler.
## Schiesst in Bursts (3x kurz hintereinander), dann lange Pause.
class_name DsDatenpaket
extends EnemyBase

const BURST_COUNT: int = 3
const BURST_INTERVAL: float = 0.25
const BURST_PAUSE: float = 2.5
const TELEPORT_OFFSET_MAX: float = 280.0


func _ready() -> void:
	super._ready()
	_glitch_spawn()


func _glitch_spawn() -> void:
	if not (CoopManager._active and not is_multiplayer_authority()):
		var pl := PlayerQueryCache.get_player()
		if pl:
			if WrapMapData.active_map_data != null:
				global_position = WrapMapData.active_map_data.find_safe_near_position(pl.global_position, 180.0, TELEPORT_OFFSET_MAX, 28.0)
			else:
				var angle := randf() * TAU
				var dist := randf_range(180.0, TELEPORT_OFFSET_MAX)
				global_position = pl.global_position + Vector2(cos(angle), sin(angle)) * dist
	if sprite:
		sprite.modulate = Color(0.0, 1.0, 1.2, 0.0)
		var tween := create_tween()
		tween.tween_property(sprite, "modulate:a", 1.0, 0.4).set_ease(Tween.EASE_OUT)

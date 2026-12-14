## cl_ping_anomalie.gd
## Stealth-Assassin. Unsichtbar bis der Spieler auf 80px herankommt.
## Beim Enttarnen: kurzer Glitch-Flash, dann Angriff.
class_name ClPingAnomalie
extends EnemyBase

const DETECT_RADIUS: float = 80.0
const HIDDEN_ALPHA: float = 0.0
const VISIBLE_ALPHA: float = 1.0

var _revealed: bool = false


func _process(_delta: float) -> void:
	if _revealed:
		return
	var pl := PlayerQueryCache.get_player()
	if pl and global_position.distance_to(pl.global_position) <= DETECT_RADIUS:
		_reveal()


func _ready() -> void:
	super._ready()
	if sprite:
		sprite.modulate.a = HIDDEN_ALPHA


func _reveal() -> void:
	_revealed = true
	if sprite:
		var tween := create_tween()
		tween.tween_property(sprite, "modulate:a", VISIBLE_ALPHA, 0.15)
		tween.parallel().tween_property(sprite, "modulate", Color(0.4, 1.0, 0.6, 1.0), 0.08)
		tween.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.12)

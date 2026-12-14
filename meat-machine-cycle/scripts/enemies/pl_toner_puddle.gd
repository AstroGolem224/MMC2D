## pl_toner_puddle.gd
## Bleibende Toner-Zone. Slow + Tick-DMG auf Spieler im Radius.
## Lifetime 4s, dann queue_free. Slow wird auf _exit_tree garantiert zurückgesetzt.
## VFX: statisches Toner-Sprite, fadet im letzten Viertel der Lifetime aus.

class_name PlTonerPuddle
extends Area2D

const LIFETIME: float = 4.0
const TICK_INTERVAL: float = 0.5
const TICK_DAMAGE: float = 6.0
const SLOW_MULT: float = 0.5
const RADIUS: float = 60.0
const FADE_OUT_FRACTION: float = 0.25  ## Letztes Viertel der Lifetime fadet aus

var _elapsed: float = 0.0
var _tick: float = 0.0
var _player_inside: Node = null
@onready var _burn: Sprite2D = $Burn


func _ready() -> void:
	## z_index + z_as_relative kommen aus der Szene (z=-4095, absolut),
	## damit die Zone direkt über den Floor-Tiles (z=-4096) liegt und
	## unter allen Decorations/Enemies/Effekten bleibt.
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	_animate_fade()
	if not _player_inside or not is_instance_valid(_player_inside):
		return
	_tick += delta
	if _tick >= TICK_INTERVAL:
		_tick = 0.0
		if _player_inside.has_method("take_damage"):
			## SWARM-BUG-04: is_dot=true — Tick erzeugt keine I-Frames/Hurt-State.
			_player_inside.take_damage(TICK_DAMAGE, self, true)


func _animate_fade() -> void:
	if not _burn:
		return
	## Fade-out im letzten Viertel der Lifetime.
	var t := _elapsed / LIFETIME
	var alpha := 1.0
	if t > 1.0 - FADE_OUT_FRACTION:
		alpha = (1.0 - t) / FADE_OUT_FRACTION
	_burn.modulate.a = clampf(alpha, 0.0, 1.0)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if _player_inside == body:
		return
	## Defensive: alten Slow zurücksetzen falls ein anderer Player-Body noch trackt.
	if _player_inside and is_instance_valid(_player_inside):
		_modify_speed(_player_inside, 1.0 / SLOW_MULT)
	_player_inside = body
	_modify_speed(body, SLOW_MULT)


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		_modify_speed(body, 1.0 / SLOW_MULT)
		_player_inside = null


func _exit_tree() -> void:
	if _player_inside and is_instance_valid(_player_inside):
		_modify_speed(_player_inside, 1.0 / SLOW_MULT)
		_player_inside = null


## Spieler-Slow läuft über stats.move_speed (multiplikativ, stacking-sicher) —
## der Player-Body hat KEIN move_speed_multiplier (nur EnemyBase).
func _modify_speed(body: Node, factor: float) -> void:
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= factor

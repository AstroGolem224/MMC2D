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
var _players_inside: Array[Node] = []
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
	if not CoopManager.should_simulate() or _players_inside.is_empty():
		return
	_tick += delta
	if _tick >= TICK_INTERVAL:
		_tick = 0.0
		var idx := _players_inside.size() - 1
		while idx >= 0:
			var p := _players_inside[idx]
			if not is_instance_valid(p):
				_players_inside.remove_at(idx)
			elif EnemyBase.is_live_player(p) and p.has_method("take_damage"):
				## SWARM-BUG-04: is_dot=true — Tick erzeugt keine I-Frames/Hurt-State.
				p.take_damage(TICK_DAMAGE, self, true)
			idx -= 1


func _animate_fade() -> void:
	if not _burn:
		return
	## Fade-out im letzten Viertel der Lifetime (mit VFX-Deckkraft-Floor 0.25).
	var t := _elapsed / LIFETIME
	var alpha := 1.0
	if t > 1.0 - FADE_OUT_FRACTION:
		alpha = (1.0 - t) / FADE_OUT_FRACTION
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	_burn.modulate.a = clampf(alpha, 0.0, 1.0) * vfx_scale


func _on_body_entered(body: Node) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body) or body in _players_inside:
		return
	_players_inside.append(body)
	_modify_speed(body, SLOW_MULT)


func _on_body_exited(body: Node) -> void:
	if body in _players_inside:
		_players_inside.erase(body)
		_modify_speed(body, 1.0 / SLOW_MULT)


func _exit_tree() -> void:
	for p in _players_inside:
		if is_instance_valid(p):
			_modify_speed(p, 1.0 / SLOW_MULT)
	_players_inside.clear()


## Spieler-Slow läuft über stats.move_speed (multiplikativ, stacking-sicher) —
## der Player-Body hat KEIN move_speed_multiplier (nur EnemyBase).
func _modify_speed(body: Node, factor: float) -> void:
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= factor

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
const _MAX_ACTIVE: int = 16
const _SCAN_INTERVAL: float = 0.1
const _RADIUS_SQ: float = (RADIUS + 14.0) * (RADIUS + 14.0)

static var _active: Array[PlTonerPuddle] = []

var _elapsed: float = 0.0
var _tick: float = 0.0
var _scan_accum: float = 0.0
var _players_inside: Array[Node] = []
@onready var _burn: Sprite2D = $Burn


static func clear_registry() -> void:
	_active.clear()


func _ready() -> void:
	## z_index + z_as_relative kommen aus der Szene (z=-4095, absolut),
	## damit die Zone direkt über den Floor-Tiles (z=-4096) liegt und
	## unter allen Decorations/Enemies/Effekten bleibt.
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.disabled = true
	var i := _active.size() - 1
	while i >= 0:
		var z := _active[i]
		if not is_instance_valid(z) or not z.is_inside_tree() or z.is_queued_for_deletion():
			_active.remove_at(i)
		i -= 1
	while _active.size() >= _MAX_ACTIVE:
		var oldest: PlTonerPuddle = _active.pop_front()
		if is_instance_valid(oldest) and not oldest.is_queued_for_deletion():
			oldest.queue_free()
	_active.append(self)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	if _elapsed > LIFETIME * (1.0 - FADE_OUT_FRACTION):
		_animate_fade()
	if not CoopManager.should_simulate():
		return
	_scan_accum += delta
	if _scan_accum >= _SCAN_INTERVAL:
		_scan_accum = 0.0
		_sync_players_flat()
	if _players_inside.is_empty():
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


func _sync_players_flat() -> void:
	var live_players := EnemyBase.get_live_players()
	var my_pos := global_position
	var i := _players_inside.size() - 1
	while i >= 0:
		var p := _players_inside[i]
		if not is_instance_valid(p) or not EnemyBase.is_live_player(p) or not (p is Node2D) \
				or my_pos.distance_squared_to((p as Node2D).global_position) > _RADIUS_SQ:
			_on_body_exited(p)
		i -= 1
	for lp: Node2D in live_players:
		if my_pos.distance_squared_to(lp.global_position) <= _RADIUS_SQ:
			_on_body_entered(lp)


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
	_active.erase(self)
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

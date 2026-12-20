## Basis fuer persistente Boden-Effekt-Zonen (Mikrowelle, Saeurepool, Brennender Boden, etc.)
## Subklassen ueberschreiben _draw() fuer eigene Optik und _on_expire() fuer Endeffekte.
class_name AOEZoneBase
extends Area2D

const TICK_RATE: float = 0.25

var is_player_projectile: bool = true
var _owner_player: Node = null
var dps: float = 0.0
var duration: float = 4.0
var radius: float = 80.0
var status_to_apply: StatusEffectData = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _redraw_accum: float = 0.0
var _hits_buf: Array[Node2D] = []


## Boden-Zonen rendern absolut direkt über den Floor-Tiles (z=-4096) und damit
## unter ALLEN Decorations, Charakteren, Gegnern, VFX. Subklassen die _ready
## ueberschreiben muessen super._ready() aufrufen.
func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	# All AOEZoneBase subclasses use flat EnemyQueryCache distance scans — disable Physics2D BVH work.
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	for child in get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true
		elif child is CollisionPolygon2D:
			(child as CollisionPolygon2D).disabled = true


## p_size_scale: kommt aus CharacterStats.aoe_size_scale (AOE Expander Powerup)
## p_status: StatusEffectData das bei jedem Tick auf Gegner angewendet wird
func setup(p_dps: float, p_radius: float, p_dur: float,
		p_size_scale: float = 1.0, p_status: StatusEffectData = null) -> void:
	dps = p_dps
	radius = p_radius * p_size_scale
	duration = p_dur
	status_to_apply = p_status
	_resize_collision()


func _resize_collision() -> void:
	# Shapes are disabled for BVH-free flat scans; keep helper as safe no-op if subclass expects override.
	return


const _FADE_OUT_DUR: float = 0.35

func _process(delta: float) -> void:
	_elapsed += delta
	_tick_timer += delta
	var rem := duration - _elapsed
	if rem < _FADE_OUT_DUR and rem > 0.0:
		modulate.a = clampf(rem / _FADE_OUT_DUR, 0.0, 1.0)
	# SWARM-PERF-03: Redraw auf 20Hz gedrosselt statt pro Frame — Sekundentakt-Puls
	# der Zonen braucht kein 60Hz-Re-Record (Vorbild: MMCHud._DirectionIndicators).
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		queue_redraw()
	if _tick_timer >= TICK_RATE:
		_tick_timer -= TICK_RATE
		_apply_tick()
	if _elapsed >= duration:
		_on_expire()
		queue_free()


func _apply_tick() -> void:
	if not CoopManager.should_simulate():
		return
	var tick_dmg := dps * TICK_RATE
	if not EnemyQueryCache:
		return
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	var ox := global_position.x
	var oy := global_position.y
	var r := radius + 20.0
	var r_sq := r * r
	_hits_buf.clear()
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > r or dx < -r: continue
		var dy := ep.y - oy
		if dy > r or dy < -r: continue
		if dx * dx + dy * dy > r_sq: continue
		var e := enemies[i]
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			_hits_buf.append(e)
	_on_tick_enemies(_hits_buf)
	for enemy: Node2D in _hits_buf:
		if not is_instance_valid(enemy):
			continue
		var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
		if not is_instance_valid(hb) or hb.is_player:
			continue
		if tick_dmg > 0.0:
			hb.receive_hit(tick_dmg, 0.0, Vector2.ZERO, self)
		if status_to_apply and is_instance_valid(enemy) and enemy.has_method("apply_status"):
			enemy.apply_status(status_to_apply, self)


## Virtual hook invoked each tick with all live enemies inside radius + 20px.
func _on_tick_enemies(_hits: Array[Node2D]) -> void:
	pass


## Override fuer Effekte beim Ablauf (z.B. Explosion bei Mikrowelle)
func _on_expire() -> void:
	pass

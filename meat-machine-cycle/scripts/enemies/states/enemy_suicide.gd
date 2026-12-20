## enemy_suicide.gd
## Patch Tuesday: Rennt auf Spieler zu und explodiert bei Kontakt.
##
## Abhängigkeiten: State, EnemyBase, EventBus.
## Kein Wechsel zurück – entweder Explosion bei 30px oder weiterjagen.
## _exploded-Flag verhindert doppelte Explosion falls physics_update mehrfach vor queue_free läuft.

extends State

var _enemy: EnemyBase
var _exploded: bool = false
const EXPLOSION_RADIUS: float = 60.0
const EXPLOSION_DAMAGE: float = 25.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_exploded = false


func physics_update(_delta: float) -> void:
	if not _enemy or _exploded:
		return
	var kb := _enemy.knockback_velocity
	var offscreen_lod := (not _enemy.is_on_screen_cached()) and kb == Vector2.ZERO
	if offscreen_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq <= 900.0:
		_explode()
		return
	var dir := _enemy.get_navigation_direction_to_player(dist_sq)
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 320.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	var base_vel := dir * speed + kb
	if offscreen_lod:
		_enemy.velocity = base_vel * 2.0
		_enemy.move_and_slide()
		_enemy.velocity = base_vel
	else:
		_enemy.velocity = base_vel
		_enemy.move_and_slide()


func _explode() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	_exploded = true
	## Death-Race-Guard: Gegner als tot markieren + Hurtbox deaktivieren, sonst kann
	## ein Treffer im selben Frame health died → _on_died → doppelte Drops ausloesen.
	if _enemy.health_component:
		if _enemy.health_component.is_dead:
			return
		_enemy.health_component.is_dead = true
	var hb := _enemy.get_node_or_null("Hurtbox") as Hurtbox
	if hb:
		hb.set_deferred("monitoring", false)
		hb.set_deferred("monitorable", false)
	var blast_dmg: float = EXPLOSION_DAMAGE * _enemy.outgoing_damage_multiplier
	for p: Node2D in EnemyBase.get_live_players(_enemy.target):
		if _enemy.global_position.distance_squared_to(p.global_position) <= EXPLOSION_RADIUS * EXPLOSION_RADIUS:
			if p.has_method("take_damage"):
				p.take_damage(blast_dmg, _enemy)
	if EventBus:
		EventBus.enemy_killed.emit(_enemy, _enemy.global_position)
	_enemy._drop_scrap()
	_enemy._drop_xp_gems()
	_enemy._drop_meatcoins()
	if _enemy.get_parent():
		HealthPickup.try_drop(_enemy.get_parent(), _enemy.global_position)
		MagnetPickup.try_drop(_enemy.get_parent(), _enemy.global_position)
	_enemy._spawn_death_vfx()
	_enemy._play_death_sound()
	# M4-D-Review FIX 1: Suizid-Despawn über host-autoritativen Pfad leiten.
	# Im Koop umgeht _explode() den health_component.died-Pfad → kein _rpc_die → Client-Geist.
	# Lösung: Host sendet _rpc_die explizit (Client despawnt synchron), dann lokales queue_free.
	# SP-Pfad (is_coop=false): unverändertes queue_free.
	if CoopManager.is_coop() and CoopManager.is_host():
		_enemy.rpc("_rpc_die")
	_enemy.set_physics_process(false)
	_enemy.set_process(false)
	_enemy.queue_free()

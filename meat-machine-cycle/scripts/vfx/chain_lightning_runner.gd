class_name ChainLightningRunner
extends Node2D
## Fuehrt einen Kettenblitz aus: springt von initial_target zu nahegelegenen Gegnern,
## ruft Hurtbox.receive_hit auf, spawnt Blitz-Segmente, freed sich danach.
##
## Kein Dedup: nur der unmittelbar letzte Gegner wird ausgeschlossen (Ping-Pong erlaubt).
## Quelle: kabel_peitsche_weapon.gd Overclock-Volley.

const _SEGMENT := preload("res://scenes/vfx/chain_lightning_segment.tscn")

const HOP_DELAY: float = 0.06
const JUMP_RADIUS: float = 220.0
const JUMP_RADIUS_SQ: float = JUMP_RADIUS * JUMP_RADIUS

var is_player_projectile: bool = true
var _owner_player: Node = null


## Startet die Kette. initial_target = bereits getroffener Start-Gegner (Sprung 1 sucht ab hier).
## status (optional): wird auf jeden gesprungenen Gegner via apply_status() angewandt (z.B. SHOCK).
func start(initial_target: Node2D, jumps: int, dmg_per_jump: float, is_crit: bool, status: StatusEffectData = null) -> void:
	if not is_instance_valid(initial_target) or jumps <= 0:
		queue_free()
		return

	var current: Node2D = initial_target
	var current_pos: Vector2 = initial_target.global_position

	for _i in range(jumps):
		var next := _find_nearest_other(current_pos, current)
		if next == null:
			break
		var next_pos := next.global_position
		_spawn_segment(current_pos, next_pos)
		var hb := _get_hurtbox(next)
		if CoopManager.should_simulate() and hb and not hb.invincible:
			var dir := (next_pos - current_pos).normalized()
			hb.receive_hit(dmg_per_jump, 0.0, dir, self, is_crit)
			if is_instance_valid(next) and status and next.has_method("apply_status"):
				next.apply_status(status, self)
		if not is_instance_valid(self):
			return
		if not is_inside_tree():
			queue_free()
			return
		await get_tree().create_timer(HOP_DELAY).timeout
		# Freed-Guard nach await (Pattern wie impact_vfx.gd): Szenenwechsel waehrend
		# der Kette freed den Runner, der SceneTreeTimer resumed die Coroutine trotzdem.
		if not is_instance_valid(self):
			return
		if not is_inside_tree():
			queue_free()
			return
		# is_instance_valid Check: Ziel-Gegner koennte zwischen Hit und Timer sterben.
		if is_instance_valid(next):
			current = next
			current_pos = next.global_position
		else:
			# Gegner tot — Position behalten, current als "tote Referenz" markieren
			# damit naechster Sprung ihn nicht als Quelle exkludiert (er ist eh weg).
			current = null
	queue_free()


func _find_nearest_other(from_pos: Vector2, exclude: Node) -> Node2D:
	var best: Node2D = null
	var best_d := JUMP_RADIUS_SQ + 1.0
	for e_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D) or e_raw == exclude:
			continue
		if e_raw is EnemyBase and (e_raw as EnemyBase).health_component and (e_raw as EnemyBase).health_component.is_dead:
			continue
		var e := e_raw as Node2D
		var d := e.global_position.distance_squared_to(from_pos)
		if d < best_d:
			best_d = d
			best = e
	return best


func _get_hurtbox(enemy: Node) -> Hurtbox:
	for child in enemy.get_children():
		if child is Hurtbox:
			return child as Hurtbox
	return null


func _spawn_segment(a: Vector2, b: Vector2) -> void:
	if not is_inside_tree() or (SettingsManager and SettingsManager.vfx_disabled()):
		return
	var scene := get_tree().current_scene
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	var seg := _SEGMENT.instantiate()
	# Wichtig: setup() VOR add_child(), sonst läuft _ready() bevor _from/_to gesetzt sind
	# und das Segment freed sich wegen distance=0 sofort selbst.
	if seg.has_method("setup"):
		seg.setup(a, b)
	scene.add_child(seg)

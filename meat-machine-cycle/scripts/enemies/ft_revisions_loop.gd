## ft_revisions_loop.gd
## Support-Gegner — Reanimiert einmal pro Kampf einen toten Gegner mit 40% HP.
## Haelt Abstand, weicht aus wenn Spieler zielt (Annaeherung unter MIN_DISTANCE).
## SILENCED: deaktiviert Reanimierung permanent (auch nach Ablauf des Status).
## Prioritaet: groesste tote Einheit (hoechste max_health) in 8m Radius.

class_name FtRevisionLoop
extends EnemyBase

const REANIMATE_RADIUS: float = 800.0   ## px = ca. 8m in Spielwelt
const REANIMATE_HP_FRACTION: float = 0.4
const REANIMATE_CHARGE_TIME: float = 4.0
const REANIMATE_COOLDOWN_POST: float = 2.5
const MIN_KEEP_DISTANCE: float = 250.0  ## Weicht aus wenn Spieler naeher kommt
const EVADE_SPEED_MULT: float = 0.85

var _reanimate_used: bool = false
var _reanimate_disabled: bool = false
var _charge_timer: float = 0.0
var _is_charging: bool = false
var _post_reanimate_timer: float = 0.0

## Bestes bekanntes Reanimierungs-Ziel: {scene, pos, max_hp}
var _best_candidate: Dictionary = {}


func _ready() -> void:
	super._ready()
	add_to_group(&"wrap_shift_listener")
	EnemyIdleAnim.start_bob(sprite as Node2D, 1.3, 1.2)
	if EventBus:
		EventBus.enemy_killed.connect(_on_enemy_killed)


func on_wrap_world_shift(shift: Vector2) -> void:
	if _best_candidate.has("pos"):
		_best_candidate["pos"] = (_best_candidate["pos"] as Vector2) + shift


## STAB-101: EventBus ueberlebt diese Instanz — Connection beim Freigeben trennen,
## sonst feuert enemy_killed nach queue_free() auf eine tote Instanz.
func _exit_tree() -> void:
	super._exit_tree()
	if EventBus and EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	## SILENCED: permanent deaktivieren
	if not can_attack and not _reanimate_disabled:
		_reanimate_disabled = true
		_is_charging = false
		_best_candidate = {}

	if _reanimate_used or _reanimate_disabled:
		return

	if _post_reanimate_timer > 0.0:
		_post_reanimate_timer -= delta
		return

	if _best_candidate.is_empty():
		return

	## Auflade-Animation (4s) — Reanimierung triggert danach
	_is_charging = true
	_charge_timer += delta
	if _charge_timer >= REANIMATE_CHARGE_TIME:
		_trigger_reanimate()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_update_movement(delta)


func _update_movement(delta: float) -> void:
	if not target or not is_instance_valid(target):
		return
	var speed: float = (enemy_data.move_speed if enemy_data else 130.0) * move_speed_multiplier
	var dist := get_distance_to_player()
	var dir: Vector2
	var vel: Vector2

	if dist < MIN_KEEP_DISTANCE:
		## Weicht vom Spieler weg
		dir = -get_direction_to_player()
		vel = dir * speed * EVADE_SPEED_MULT + knockback_velocity
	else:
		## Haelt Distanz — kreist leicht um den Spieler
		var to_player := get_direction_to_player()
		var perpendicular := Vector2(-to_player.y, to_player.x)
		dir = (perpendicular + to_player * 0.2).normalized()
		vel = dir * speed * 0.6 + knockback_velocity

	move_with_fast_path(vel, delta, false)


func _on_enemy_killed(enemy: Node, pos: Vector2) -> void:
	if _reanimate_used or _reanimate_disabled:
		return
	if not is_instance_valid(enemy) or enemy == self:
		return
	if not (enemy is EnemyBase):
		return
	var eb := enemy as EnemyBase
	if not eb.enemy_data or eb.enemy_data.scene_path.is_empty():
		return
	if global_position.distance_squared_to(pos) > REANIMATE_RADIUS * REANIMATE_RADIUS:
		return
	## Nur groesste Einheit merken — Pfad statt sofortigem load() bei jedem Kill im Radius.
	var hp: float = eb.enemy_data.max_health
	if _best_candidate.is_empty() or hp > _best_candidate.get("max_hp", 0.0):
		_best_candidate = {
			"scene_path": eb.enemy_data.scene_path,
			"pos": pos,
			"max_hp": hp,
		}
		## Lade-Timer NUR bei Kandidaten-Wechsel zuruecksetzen — sonst resettet
		## jeder Kill im Radius den Timer und die Reanimation feuert nie.
		_charge_timer = 0.0


func _trigger_reanimate() -> void:
	_reanimate_used = true
	_is_charging = false
	_charge_timer = 0.0
	var scene_path: String = str(_best_candidate.get("scene_path", ""))
	var spawn_pos: Vector2 = _best_candidate.get("pos", global_position)
	_best_candidate = {}

	if scene_path.is_empty():
		return
	if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(spawn_pos, 28.0):
		spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 40.0, 140.0, 28.0)

	var revived: Node = null
	if CoopManager and CoopManager.is_coop():
		if not CoopManager.is_host() or not is_inside_tree():
			return
		var tree := get_tree()
		var arena := tree.get_first_node_in_group("wave_arena") if tree else null
		if arena and arena.has_method("_coop_spawn_split_boss"):
			revived = arena.call("_coop_spawn_split_boss", scene_path, spawn_pos, {})
		if not is_instance_valid(revived):
			return
	else:
		var packed: PackedScene = load(scene_path) as PackedScene
		if not packed:
			return
		var parent := get_parent()
		if not parent:
			return
		revived = packed.instantiate()
		if revived is Node2D:
			(revived as Node2D).position = spawn_pos
		parent.add_child(revived)

	## HP auf 40% setzen nach _ready()
	var hc := revived.get_node_or_null("HealthComponent") as HealthComponent
	if hc:
		hc.set_hp_from_fraction(REANIMATE_HP_FRACTION)

	## Visueller Pulse-Effekt
	if is_instance_valid(sprite) and not (SettingsManager and SettingsManager.get_reduced_motion()):
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(0.3, 1.0, 0.5, 1.0), 0.15)
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.3)

	_post_reanimate_timer = REANIMATE_COOLDOWN_POST

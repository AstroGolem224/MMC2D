## gym_aktionaer.gd
## Individual AGO board member. HP 1500, stationary.
## Tischprojektion every 15s: marks player for 5s (+30% dmg received).
## Emits aktionaer_died when HP reaches 0.
class_name GymAktionaer
extends EnemyBase

signal aktionaer_died

const PROJECTION_INTERVAL: float = 15.0
const PROJECTION_DURATION: float = 5.0
const PROJECTION_DMG_AMPLIFY: float = 0.30

var _projection_timer: float = 0.0
var _marked_player: Node = null
var _mark_timer: float = 0.0

## Stagger start timers so all 4 don't fire simultaneously
@export var projection_timer_offset: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_projection_timer = projection_timer_offset
	health_component.died.connect(_on_died_emit)
	## Stationary — disable movement
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_projection_timer += delta
	if _projection_timer >= PROJECTION_INTERVAL:
		_projection_timer = 0.0
		_trigger_projection()

	## Tick down mark
	if _marked_player != null:
		_mark_timer -= delta
		if _mark_timer <= 0.0:
			_remove_mark()

	## Stationary — no movement or physics slide needed
	velocity = Vector2.ZERO


func _trigger_projection() -> void:
	var player := _get_target()
	if not player or not is_instance_valid(player):
		return
	## Remove existing mark before re-applying
	if _marked_player != null:
		_remove_mark()
	_marked_player = player
	_mark_timer = PROJECTION_DURATION
	## SWARM-BUG-10: Amplify lebt auf player.stats (der Player-Body hat kein
	## incoming_damage_multiplier — der alte Zugriff war ein No-op).
	var stats: Object = player.get("stats")
	if stats != null and stats.get("incoming_damage_multiplier") != null:
		stats.incoming_damage_multiplier += PROJECTION_DMG_AMPLIFY
	## Signal for VFX
	if EventBus.has_signal("enemy_damaged"):
		pass  ## Placeholder — VFX system picks up via EventBus if needed


func _remove_mark() -> void:
	if _marked_player != null and is_instance_valid(_marked_player):
		## SWARM-BUG-10: symmetrisch zu _trigger_projection auf player.stats.
		var stats: Object = _marked_player.get("stats")
		if stats != null and stats.get("incoming_damage_multiplier") != null:
			stats.incoming_damage_multiplier -= PROJECTION_DMG_AMPLIFY
	_marked_player = null
	_mark_timer = 0.0


func _exit_tree() -> void:
	## SWARM-BUG-10: Debuff darf den Aktionaer nicht überleben (Room-Cleanup ohne died).
	_remove_mark()
	super._exit_tree()


func _on_died_emit() -> void:
	_remove_mark()
	aktionaer_died.emit()

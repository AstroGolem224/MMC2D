## ft_o_bohr_laeufer.gd
## Enrage-Mechanik: Unter 25% HP verdoppelt sich die Bewegungsgeschwindigkeit.
## Visuelles Feedback: Sprite-Modulate wechselt zu rotem Tint beim Enrage.

class_name FtOBohrLaeufer
extends EnemyBase

const ENRAGE_HP_THRESHOLD: float = 0.25
const ENRAGE_SPEED_MULT: float = 2.0

var _enraged: bool = false


func _ready() -> void:
	super._ready()
	if health_component:
		health_component.health_changed.connect(_check_enrage)


func _check_enrage(_old_hp: float, _new_hp: float, _max_hp: float) -> void:
	if _enraged:
		return
	if not health_component or health_component.max_hp <= 0.0:
		return
	var fraction: float = health_component.current_hp / health_component.max_hp
	if fraction <= ENRAGE_HP_THRESHOLD:
		_trigger_enrage()


func _trigger_enrage() -> void:
	_enraged = true
	move_speed_multiplier *= ENRAGE_SPEED_MULT
	if sprite:
		sprite.modulate = Color(1.5, 0.3, 0.2, 1.0)
	# M5-Politur: Enrage-Tint an Clients (das health_changed-Signal feuert dort nie; Speed bleibt
	# host-autoritativ via Position-Sync).
	var tree := get_tree()
	var _arena := tree.get_first_node_in_group("wave_arena") if tree else null
	if _arena and _arena.has_method("_coop_boss_vfx"):
		_arena.call("_coop_boss_vfx", String(name), &"enrage")


## M5-Politur: rein visuelles Enrage-Tint-Replikat (vom Host via _rpc_boss_vfx getriggert).
func apply_coop_vfx(vfx_id: StringName, _params: Dictionary) -> void:
	if vfx_id == &"enrage" and sprite:
		sprite.modulate = Color(1.5, 0.3, 0.2, 1.0)

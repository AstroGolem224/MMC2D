## cl_krypto_miner.gd
## Tank mit Area Denial. Legt alle 5s eine Slow-Zone (150px Radius) auf den Boden.
## Zone verlangsamt den Spieler auf 40% und blockiert Dashes fuer 3.5s.
class_name ClKryptoMiner
extends EnemyBase

const ZONE_INTERVAL: float = 5.0
const ZONE_SCENE: String = "res://scenes/enemies/09_cloud/cl_krypto_miner_zone.tscn"
const _ZONE_PACKED: PackedScene = preload("res://scenes/enemies/09_cloud/cl_krypto_miner_zone.tscn")

var _zone_timer: float = ZONE_INTERVAL * 0.5


func _ready() -> void:
	super._ready()


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_zone_timer -= delta
	if _zone_timer <= 0.0:
		_zone_timer = ZONE_INTERVAL
		_drop_zone()


func _drop_zone() -> void:
	var parent := get_parent()
	if not _ZONE_PACKED or not is_instance_valid(parent):
		return
	var zone: Node2D = _ZONE_PACKED.instantiate()
	var drop_pos := global_position
	parent.call_deferred("add_child", zone)
	zone.set_deferred("global_position", drop_pos)

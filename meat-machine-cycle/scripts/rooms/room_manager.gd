class_name RoomManager
extends Node
## Verwaltet aktuellen Raum: Spawns, Clear-Bedingung, Transitions.

signal room_cleared
signal all_enemies_defeated

var _enemies_alive: int = 0
var _room_cleared: bool = false
var _room_type: DungeonGenerator.RoomType = DungeonGenerator.RoomType.COMBAT


func _ready() -> void:
	if EventBus:
		EventBus.enemy_killed.connect(_on_enemy_killed)


func _exit_tree() -> void:
	if EventBus and EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)


func setup_room(room_type: DungeonGenerator.RoomType) -> void:
	_room_type = room_type
	_enemies_alive = 0
	_room_cleared = false
	var is_combat := room_type == DungeonGenerator.RoomType.COMBAT \
		or room_type == DungeonGenerator.RoomType.BOSS \
		or room_type == DungeonGenerator.RoomType.ELITE
	# EVENT, SECRET, SHOP, REST rooms complete manually via complete_room() after the player interacts
	var is_manual := room_type == DungeonGenerator.RoomType.EVENT \
		or room_type == DungeonGenerator.RoomType.SECRET \
		or room_type == DungeonGenerator.RoomType.SHOP \
		or room_type == DungeonGenerator.RoomType.REST
	if not is_combat and not is_manual:
		_room_cleared = true
		room_cleared.emit.call_deferred()


## Called by _show_event() after the player has resolved the in-run event.
func complete_room() -> void:
	if not _room_cleared:
		_room_cleared = true
		if EventBus:
			EventBus.room_cleared.emit()
		room_cleared.emit()


func set_enemy_count(count: int) -> void:
	_enemies_alive = maxi(0, count)
	_room_cleared = false


func register_enemy() -> void:
	_enemies_alive += 1


func _is_combat_room() -> bool:
	return _room_type == DungeonGenerator.RoomType.COMBAT \
		or _room_type == DungeonGenerator.RoomType.BOSS \
		or _room_type == DungeonGenerator.RoomType.ELITE


func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	if _room_cleared or not _is_combat_room():
		return
	_enemies_alive -= 1
	if _enemies_alive <= 0:
		_enemies_alive = 0
		_room_cleared = true
		all_enemies_defeated.emit()
		if EventBus:
			EventBus.room_cleared.emit()
		room_cleared.emit()


func is_cleared() -> bool:
	return _room_cleared

class_name MainframeStabWeapon
extends WeaponBase

const SPAWN_INTERVAL := 5.0
const MAX_DAEMONS_BASE := 3
const DAEMON_DAMAGE_MULT := 1.2

const _DAEMON_SCENE := preload("res://scenes/weapons/akten_daemon_ally.tscn")

var _spawn_timer: float = 0.5
var _current_level: int = 1


func _ready() -> void:
	auto_fire = false
	if EventBus:
		EventBus.player_leveled_up.connect(_on_player_leveled_up)


func _on_player_leveled_up(new_level: int) -> void:
	if EventBus and not EventBus.is_event_for_player(_owner_body):
		return
	_current_level = new_level


## STAB-101: EventBus (Autoload) ueberlebt diese Waffe (stirbt mit dem Spieler) —
## Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if EventBus and EventBus.player_leveled_up.is_connected(_on_player_leveled_up):
		EventBus.player_leveled_up.disconnect(_on_player_leveled_up)


func _process(delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = SPAWN_INTERVAL
		_try_spawn_daemons()


func _get_max_daemons() -> int:
	var st = _owner_body.get("stats") if (_owner_body and is_instance_valid(_owner_body)) else null
	var extra: int = maxi(0, (st.projectile_count - 1) if st else 0)
	return MAX_DAEMONS_BASE + extra


func _count_owned_daemons() -> int:
	var count := 0
	for d_raw: Variant in get_tree().get_nodes_in_group("akten_daemon"):
		if not is_instance_valid(d_raw):
			continue
		if d_raw.get("_owner_player") == _owner_body:
			count += 1
	return count


func _try_spawn_daemons() -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	var current := _count_owned_daemons()
	var cap := _get_max_daemons()
	if current >= cap:
		return
	var to_spawn := cap - current
	var base_dmg := weapon_data.damage if weapon_data else 10.0
	for i in range(to_spawn):
		var daemon := _DAEMON_SCENE.instantiate() as AktenDaemonAlly
		daemon.setup(_owner_body, base_dmg * DAEMON_DAMAGE_MULT, _current_level)
		if not SceneHelper.spawn_into_scene(get_tree(), daemon):
			return  # R3-STAB-02: Szenenwechsel-sicher
		daemon.global_position = _pick_walkable_spawn_pos(_owner_body.global_position, 52.0)
	if ScreenShakeSystem:
		ScreenShakeSystem.shake(0.3)


func _pick_walkable_spawn_pos(origin: Vector2, radius: float) -> Vector2:
	var base_angle := randf() * TAU
	var map_data := WrapMapData.active_map_data
	var router := WrapMapRouter.active
	var world := get_world_2d()
	var space := world.direct_space_state if world != null else null
	var probe_shape: CircleShape2D = null
	var probe_params: PhysicsShapeQueryParameters2D = null
	if space != null:
		probe_shape = CircleShape2D.new()
		probe_shape.radius = AktenDaemonAlly.BODY_COLLISION_RADIUS
		probe_params = PhysicsShapeQueryParameters2D.new()
		probe_params.shape = probe_shape
		probe_params.collision_mask = 1  # World walls, furniture & destructibles
	for step in 12:
		var angle := base_angle + float(step) * (TAU / 12.0)
		var cand := origin + Vector2(cos(angle), sin(angle)) * radius
		if map_data != null and not map_data.is_point_walkable(cand, AktenDaemonAlly.BODY_COLLISION_RADIUS):
			continue
		if router != null and router.map_data != null and not router.is_segment_walkable(origin, cand, 16.0):
			continue
		if space != null and probe_params != null:
			probe_params.transform = Transform2D(0.0, cand)
			if not space.intersect_shape(probe_params, 1).is_empty():
				continue
		return cand
	if map_data != null:
		var safe := map_data.find_safe_near_position(origin, 24.0, 140.0, AktenDaemonAlly.BODY_COLLISION_RADIUS)
		if map_data.is_point_walkable(safe, AktenDaemonAlly.BODY_COLLISION_RADIUS):
			return safe
	return origin

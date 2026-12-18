class_name MeetingProtokollWeapon
extends WeaponBase

const SPAWN_INTERVAL := 4.0
const MAX_ALLIES := 2
const ALLY_DAMAGE_MULT := 1.5

const _ALLY_SCENE := preload("res://scenes/enemies/shared/ally_drone.tscn")

var _spawn_timer: float = 1.0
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
		_try_spawn_ally()


func _get_max_allies() -> int:
	var st = _owner_body.get("stats") if (_owner_body and is_instance_valid(_owner_body)) else null
	var extra: int = maxi(0, (st.projectile_count - 1) if st else 0)
	return MAX_ALLIES + extra


func _count_owned_allies() -> int:
	var count := 0
	for d_raw: Variant in get_tree().get_nodes_in_group("ally_drone"):
		if not is_instance_valid(d_raw):
			continue
		if d_raw.get("_owner_player") == _owner_body:
			count += 1
	return count


func _try_spawn_ally() -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	# Nur eigene Drohnen zählen — sonst sprengen andere Minion-Waffen oder der Koop-Partner
	# den Cap und Multishot wirkt nicht.
	var current := _count_owned_allies()
	if current >= _get_max_allies():
		return
	var drone: AllyDrone = _ALLY_SCENE.instantiate() as AllyDrone
	var base_dmg := weapon_data.damage if weapon_data else 6.0
	# +15% Schaden pro zusätzlichem projectile_count-Stack (Multishot-Upgrades + Albune-Passive).
	var st = _owner_body.get("stats") if _owner_body else null
	var extra_stacks: int = maxi(0, (st.projectile_count - 1) if st else 0)
	var multishot_dmg_bonus := 1.0 + 0.15 * extra_stacks
	drone.setup(_owner_body, base_dmg * ALLY_DAMAGE_MULT * multishot_dmg_bonus, _current_level)
	if not SceneHelper.spawn_into_scene(get_tree(), drone):
		return  # R3-STAB-02: Szenenwechsel-sicher
	var angle := randf() * TAU
	drone.global_position = _owner_body.global_position + Vector2(cos(angle), sin(angle)) * 48.0

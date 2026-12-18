class_name AusbildungsleiterWeapon
extends WeaponBase

const SPAWN_INTERVAL_BASE := 5.0
const MAX_INTERNS_BASE := 3
const INTERN_DAMAGE_MULT := 1.0

const _INTERN_SCENE := preload("res://scenes/weapons/intern_minion.tscn")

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
		_spawn_timer = _get_spawn_interval()
		_try_spawn_intern()


func _get_spawn_interval() -> float:
	var st = _owner_body.get("stats") if (_owner_body and is_instance_valid(_owner_body)) else null
	var atk_spd: float = st.get_effective_attack_speed() if (st is CharacterStats) else 1.0
	if not is_finite(atk_spd):
		atk_spd = 1.0
	return SPAWN_INTERVAL_BASE / maxf(0.1, atk_spd)


func _get_max_interns() -> int:
	var st = _owner_body.get("stats") if (_owner_body and is_instance_valid(_owner_body)) else null
	var extra: int = maxi(0, (st.projectile_count - 1) if st else 0)
	return MAX_INTERNS_BASE + extra


func _count_owned_interns() -> int:
	var count := 0
	for m_raw: Variant in get_tree().get_nodes_in_group("intern_minion"):
		if not is_instance_valid(m_raw):
			continue
		if m_raw.get("_owner_player") == _owner_body:
			count += 1
	return count


func _try_spawn_intern() -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	var current := _count_owned_interns()
	if current >= _get_max_interns():
		return
	var intern := _INTERN_SCENE.instantiate() as InternMinion
	var base_dmg := weapon_data.damage if weapon_data else 6.0
	intern.setup(_owner_body, base_dmg * INTERN_DAMAGE_MULT, _current_level)
	if not SceneHelper.spawn_into_scene(get_tree(), intern):
		return  # R3-STAB-02: Szenenwechsel-sicher
	var angle := randf() * TAU
	intern.global_position = _owner_body.global_position + Vector2(cos(angle), sin(angle)) * 40.0

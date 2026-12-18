class_name AutomatischeHeftmaschineWeapon
extends WeaponBase

const SPAWN_COOLDOWN: float = 5.0
const MAX_TURRETS: int = 3

const _TURRET_SCENE := preload("res://scenes/weapons/tacker_turret.tscn")

var _spawn_timer: float = 1.0


func _ready() -> void:
	auto_fire = false


func _process(delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = SPAWN_COOLDOWN
		_try_spawn_turret()


func _try_spawn_turret() -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	var st = _owner_body.get("stats")
	var extra: int = maxi(0, (st.projectile_count - 1) if st else 0)
	var current := get_tree().get_nodes_in_group("tacker_turret").size()
	if current >= MAX_TURRETS + extra:
		return
	var base_dmg := weapon_data.damage if weapon_data else 6.0
	var ap: float = weapon_data.armor_pierce if weapon_data else 0.0
	var split: int = st.projectile_split if st else 0
	var turret := _TURRET_SCENE.instantiate() as TackerTurret
	turret.setup(base_dmg, ap, split, _owner_body)
	var angle := randf() * TAU
	turret.position = _owner_body.global_position + Vector2(cos(angle), sin(angle)) * 80.0
	if not SceneHelper.spawn_into_scene(get_tree(), turret):
		return  # R3-STAB-02: Szenenwechsel-sicher
	if EventBus:
		EventBus.weapon_fired.emit(self, Vector2.ZERO)

## gy_mirror_clone.gd
class_name GyMirrorClone
extends EnemyBase

# Lazy static cache der Klon-Szene statt sync load() pro Tod (R2-STAB-03):
# Ein `const preload(...)` derselben .tscn wuerde einen zyklischen Import
# erzeugen, da diese Szene genau dieses Script als Root-Node-Script nutzt.
# Daher Lazy-Cache: load() wird real nur einmal ausgefuehrt (Disk-Hitch nur
# beim ersten Tod), ohne Zyklus-Risiko.
const _CLONE_SCENE_PATH := "res://scenes/enemies/08_gym/gy_mirror_clone.tscn"
static var _clone_scene: PackedScene

var _is_clone: bool = false

func _ready() -> void:
	if has_meta("is_clone"):
		_is_clone = bool(get_meta("is_clone"))
	super._ready()
	if _is_clone and health_component:
		var hp_mult: float = (float(CoopManager.run_state_value("enemy_hp_multiplier", 1.0)) * CoopManager.hp_scale_factor()) if CoopManager.is_coop() \
				else (RunManager.enemy_hp_multiplier if RunManager else 1.0)
		health_component.set_max_hp(50.0 * hp_mult, true)
	if sprite:
		sprite.modulate = Color(0.7, 0.85, 1.0, 1.0)
	if has_meta("spawn_pos"):
		global_position = get_meta("spawn_pos")

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager.is_coop() and not is_multiplayer_authority():
		return
	var player := _get_target()
	if not player or is_target_stealthed():
		if knockback_velocity != Vector2.ZERO:
			move_with_fast_path(knockback_velocity, delta, false)
		else:
			velocity = Vector2.ZERO
		return
	move_with_fast_path(get_navigation_direction_to_player() * (enemy_data.move_speed if enemy_data else 94.5) * move_speed_multiplier + knockback_velocity, delta, false)

func _on_died() -> void:
	# Parent kann waehrend Run-Teardown/Arena-Wechsel bereits geloest sein →
	# Guard verhindert null.add_child-Crash (R2-STAB-03).
	var parent := get_parent()
	if not _is_clone and parent != null and CoopManager.should_simulate():
		if CoopManager.is_coop():
			if is_inside_tree():
				var tree := get_tree()
				var arena := tree.get_first_node_in_group("wave_arena") if tree else null
				if arena and arena.has_method("_coop_spawn_split_boss"):
					for i in range(2):
						var cpos: Vector2
						if WrapMapData.active_map_data != null:
							cpos = WrapMapData.active_map_data.find_safe_near_position(global_position, 28.0, 72.0, 22.0)
						else:
							cpos = global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0))
						arena.call_deferred("_coop_spawn_split_boss", _CLONE_SCENE_PATH, cpos, {"_is_clone": true})
			super._on_died()
			return
		if _clone_scene == null:
			_clone_scene = load(_CLONE_SCENE_PATH) as PackedScene
		if _clone_scene:
			for i in range(2):
				var c: Node = _clone_scene.instantiate()
				c.set_meta("is_clone", true)
				var cpos: Vector2
				if WrapMapData.active_map_data != null:
					cpos = WrapMapData.active_map_data.find_safe_near_position(global_position, 28.0, 72.0, 22.0)
				else:
					cpos = global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0))
				c.set_meta("spawn_pos", cpos)
				# _on_died() läuft im Physics-Flush (Treffer-Query) → add_child würde
				# "Can't change state while flushing queries" werfen. Deferred einhängen,
				# Position + 50-HP-Override setzt der Klon selbst in _ready() nach super._ready().
				SceneHelper.add_child_deferred_safe(parent, c)
	super._on_died()

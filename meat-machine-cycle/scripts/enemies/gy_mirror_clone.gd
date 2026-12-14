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
	super._ready()
	if sprite:
		sprite.modulate = Color(0.7, 0.85, 1.0, 1.0)
	if has_meta("is_clone"):
		_is_clone = get_meta("is_clone")
	if has_meta("spawn_pos"):
		global_position = get_meta("spawn_pos")

func _physics_process(_delta: float) -> void:
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * (enemy_data.move_speed if enemy_data else 94.5) * move_speed_multiplier
	move_and_slide()

func _on_died() -> void:
	# Parent kann waehrend Run-Teardown/Arena-Wechsel bereits geloest sein →
	# Guard verhindert null.add_child-Crash (R2-STAB-03).
	var parent := get_parent()
	if not _is_clone and parent != null:
		if _clone_scene == null:
			_clone_scene = load(_CLONE_SCENE_PATH) as PackedScene
		if _clone_scene:
			for i in range(2):
				var c: Node = _clone_scene.instantiate()
				c.set_meta("is_clone", true)
				c.set_meta("spawn_pos", global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0)))
				var hc := c.get_node_or_null("HealthComponent") as HealthComponent
				if hc:
					hc.max_hp = 50.0
					hc.current_hp = 50.0
				# _on_died() läuft im Physics-Flush (Treffer-Query) → add_child würde
				# "Can't change state while flushing queries" werfen. Deferred einhängen,
				# Position setzt der Klon selbst in _ready aus dem spawn_pos-Meta.
				parent.call_deferred("add_child", c)
	super._on_died()

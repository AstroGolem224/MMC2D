extends Sprite2D
## Patch Tuesday: 4x4 Walk-Loop (12 FPS).
##
## Beim Tod des Enemys (parent.tree_exiting) wird automatisch eine
## standalone Overload-Explosion-VFX an der Position gespawnt — funktioniert
## auch ohne Änderung an enemy_suicide.gd, das den Enemy sofort queue_freed.

const WALK_FPS: float = 8.0
const COLS: int = 3
const ROWS: int = 3
const TOTAL_FRAMES: int = 9
const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")
const _EXPLOSION_SCENE := preload("res://scenes/effects/patch_tuesday_explosion.tscn")
## Bug #16 (2026-05-28): Death-AoE — Patch Tuesday explodiert bei jedem Tod
## (egal ob via Suicide oder durch Spieler-Damage gekillt). Player bekommt vollen
## Damage, andere Enemies den halben (friendly fire zwischen Enemies).
const DEATH_AOE_RADIUS: float = 70.0
const DEATH_AOE_DAMAGE_PLAYER: float = 25.0
const DEATH_AOE_DAMAGE_ENEMY: float = 12.5  # half of player damage

## GPU-03: Ein geteiltes ShaderMaterial pro (hframes, vframes)-Kombination statt
## pro Instanz — gleiche Material-RID erlaubt 2D-Batching bei dichten Wellen.
static var _shadow_materials: Dictionary = {}

@export var overload_texture: Texture2D

var _frame_timer: float = 0.0
var _shadow: Sprite2D = null
var _explosion_spawned: bool = false


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	_setup_shadow()
	var parent := get_parent()
	if parent and not parent.tree_exiting.is_connected(_on_parent_exiting):
		parent.tree_exiting.connect(_on_parent_exiting)


func _setup_shadow() -> void:
	if not texture:
		return
	var frame_h := float(texture.get_height()) / float(vframes)
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.vframes = vframes
	s.frame = frame
	s.scale = Vector2(1.28, 1.03)
	s.position = Vector2(0.0, -frame_h * 0.05)
	s.material = _get_shadow_material(hframes, vframes)
	s.show_behind_parent = true
	add_child(s)
	_shadow = s


## Cache-Lookup analog _get_frosted_material() (upgrade_selection_controller.gd).
## frame_uv ist der einzige variierende Shader-Parameter und haengt nur von
## (hframes, vframes) ab — das Material ist damit pro Grid-Layout wiederverwendbar.
static func _get_shadow_material(h: int, v: int) -> ShaderMaterial:
	var key := Vector2i(h, v)
	var mat: ShaderMaterial = _shadow_materials.get(key)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _SHADOW_SHADER
		mat.set_shader_parameter("frame_uv", Vector2(1.0 / float(maxi(h, 1)), 1.0 / float(maxi(v, 1))))
		_shadow_materials[key] = mat
	return mat


func _physics_process(delta: float) -> void:
	_frame_timer += delta
	var frame_dur: float = 1.0 / WALK_FPS
	if _frame_timer < frame_dur:
		return
	_frame_timer -= frame_dur
	frame = (frame + 1) % TOTAL_FRAMES
	if _shadow:
		_shadow.frame = frame


func _on_parent_exiting() -> void:
	if _explosion_spawned:
		return
	_explosion_spawned = true
	## Tree kann null sein wenn der Enemy stirbt während die Szene abgebaut wird
	## (z.B. Quit-to-Main-Menu mit aktiven Patch-Tuesday-Instanzen). Ohne diesen
	## Guard crasht get_tree() mit "Parameter 'data.tree' is null". Bug-Trace
	## aus 2026-05-28 Session (pause_menu_controller → game_manager.quit_to_main_menu).
	## R3: is_inside_tree() ZUERST prüfen — get_tree() auf einem nicht-eingehängten Node
	## druckt den "data.tree is null"-Fehler selbst, bevor die Null-Prüfung greift.
	if not is_inside_tree():
		return
	var tree := get_tree()
	if not tree:
		return
	var scene_root := tree.current_scene
	if not scene_root:
		return
	var death_pos := global_position
	_apply_death_aoe(tree, death_pos)
	if not _EXPLOSION_SCENE:
		return
	var vfx := _EXPLOSION_SCENE.instantiate() as Node2D
	if not vfx:
		return
	vfx.global_position = death_pos
	if overload_texture and "texture" in vfx:
		vfx.texture = overload_texture
	scene_root.call_deferred("add_child", vfx)


## Bug #16: Death-AoE — Spieler (voll) + andere Enemies (halb) in DEATH_AOE_RADIUS.
## Wird auch beim Suicide-Tod nochmal aufgerufen; die zusätzliche Player-Damage
## ist Design-Choice ("explodiert immer" macht das Verhalten konsistent).
func _apply_death_aoe(tree: SceneTree, center: Vector2) -> void:
	var r_sq: float = DEATH_AOE_RADIUS * DEATH_AOE_RADIUS
	# 1) Spieler
	for player: Node in tree.get_nodes_in_group("player"):
		if not (player is Node2D):
			continue
		var p := player as Node2D
		if p.global_position.distance_squared_to(center) > r_sq:
			continue
		if p.has_method("take_damage"):
			p.take_damage(DEATH_AOE_DAMAGE_PLAYER, get_parent())
	# 2) Andere Enemies (nicht der sterbende selbst)
	var self_parent := get_parent()
	for enemy: Node in tree.get_nodes_in_group("enemy"):
		if enemy == self_parent or not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		if (enemy as Node2D).global_position.distance_squared_to(center) > r_sq:
			continue
		var hb := enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hb and hb.has_method("receive_hit"):
			hb.receive_hit(DEATH_AOE_DAMAGE_ENEMY, 0.0, Vector2.ZERO, self_parent)

extends Sprite2D
## Patch Tuesday: 4x4 Walk-Loop (12 FPS).
##
## Beim Tod des Enemys (parent.tree_exiting) wird automatisch eine
## standalone Overload-Explosion-VFX an der Position gespawnt — funktioniert
## auch ohne Änderung an enemy_suicide.gd, das den Enemy sofort queue_freed.

const WALK_FPS: float = 8.0
const _FRAME_DUR: float = 1.0 / WALK_FPS
const COLS: int = 3
const ROWS: int = 3
const TOTAL_FRAMES: int = 9
const _EXPLOSION_SCENE := preload("res://scenes/effects/patch_tuesday_explosion.tscn")
## Bug #16 (2026-05-28): Death-AoE — Patch Tuesday explodiert bei jedem Tod
## (egal ob via Suicide oder durch Spieler-Damage gekillt). Player bekommt vollen
## Damage, andere Enemies den halben (friendly fire zwischen Enemies).
const DEATH_AOE_RADIUS: float = 70.0
const DEATH_AOE_DAMAGE_PLAYER: float = 25.0
const DEATH_AOE_DAMAGE_ENEMY: float = 12.5  # half of player damage

@export var overload_texture: Texture2D

var _frame_timer: float = 0.0
var _explosion_spawned: bool = false
var _enemy_parent: EnemyBase = null


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	var parent := get_parent()
	if parent is EnemyBase:
		_enemy_parent = parent as EnemyBase
	if parent and not parent.tree_exiting.is_connected(_on_parent_exiting):
		parent.tree_exiting.connect(_on_parent_exiting)


func _physics_process(delta: float) -> void:
	var step_dt := delta
	if _enemy_parent != null:
		if (int(Engine.get_physics_frames()) & 1) != (_enemy_parent._sep_phase & 1):
			return
		if not _enemy_parent.is_on_screen_cached():
			return
		step_dt = delta * 2.0
	step_anim(step_dt)


func step_anim(step_dt: float) -> void:
	_frame_timer += step_dt
	if _frame_timer < _FRAME_DUR:
		return
	_frame_timer -= _FRAME_DUR
	frame = (frame + 1) % TOTAL_FRAMES


func _on_parent_exiting() -> void:
	if _explosion_spawned:
		return
	if _enemy_parent and _enemy_parent.health_component and not _enemy_parent.health_component.is_dead:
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
	if CoopManager.should_simulate():
		_apply_death_aoe(tree, death_pos)
	if not _EXPLOSION_SCENE or (SettingsManager and SettingsManager.vfx_disabled()):
		return
	var vfx := _EXPLOSION_SCENE.instantiate() as Node2D
	if not vfx:
		return
	vfx.global_position = death_pos
	if overload_texture and "texture" in vfx:
		vfx.texture = overload_texture
	(func() -> void:
		if not is_instance_valid(vfx):
			return
		if is_instance_valid(scene_root) and scene_root.is_inside_tree():
			scene_root.add_child(vfx)
		else:
			vfx.queue_free()
	).call_deferred()


## Bug #16: Death-AoE — Spieler (voll) + andere Enemies (halb) in DEATH_AOE_RADIUS.
## Wird auch beim Suicide-Tod nochmal aufgerufen; die zusätzliche Player-Damage
## ist Design-Choice ("explodiert immer" macht das Verhalten konsistent).
func _apply_death_aoe(tree: SceneTree, center: Vector2) -> void:
	var r_sq: float = DEATH_AOE_RADIUS * DEATH_AOE_RADIUS
	# 1) Spieler
	if not CoopManager or not CoopManager.is_coop():
		var p: Node2D = PlayerQueryCache.get_player() if PlayerQueryCache else null
		if is_instance_valid(p) and p.global_position.distance_squared_to(center) <= r_sq and p.has_method("take_damage"):
			p.take_damage(DEATH_AOE_DAMAGE_PLAYER, get_parent())
	else:
		for player: Variant in tree.get_nodes_in_group("player"):
			if not is_instance_valid(player) or not (player is Node2D):
				continue
			var p := player as Node2D
			if p.global_position.distance_squared_to(center) > r_sq:
				continue
			if p.has_method("take_damage"):
				p.take_damage(DEATH_AOE_DAMAGE_PLAYER, get_parent())
	# 2) Andere Enemies (nicht der sterbende selbst)
	var self_parent := get_parent()
	var enemies: Array = EnemyQueryCache.get_enemy_nodes_2d().duplicate() if EnemyQueryCache else tree.get_nodes_in_group("enemy")
	for enemy in enemies:
		if enemy == self_parent or not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		if (enemy as Node2D).global_position.distance_squared_to(center) > r_sq:
			continue
		var hb := (enemy as EnemyBase).hurtbox if enemy is EnemyBase else enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hb and hb.has_method("receive_hit"):
			hb.receive_hit(DEATH_AOE_DAMAGE_ENEMY, 0.0, Vector2.ZERO, self_parent)

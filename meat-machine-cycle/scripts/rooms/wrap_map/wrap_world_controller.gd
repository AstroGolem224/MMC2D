## WrapWorldController — Seamless camera-centered Torus/Tube wrap-around coordinator.
##
## Strategy (zero visual seam, zero broken Euclidean AI/weapons/beams):
## 1) The static map & colliders are tiled identically across [-W, 2W) x [-H, 2H) (Torus)
##    or [-W, 2W) x [0, H) (Tube).
## 2) Whenever the local player crosses outside [0, W) (or [0, H) in Torus), we atomically
##    shift the player AND all dynamic scene entities by the exact integer multiple +-W / +-H.
##    Because the surrounding tiles are pixel-identical, the transition has 0.00 px visual jump!
## 3) Offscreen enemies/pickups/destructibles farther than W/2 (or H/2) from the player are
##    wrapped modulo (W, H) back into [-W/2, +W/2) around the player so pursuit stays circular.
class_name WrapWorldController
extends Node

var map_data: WrapMapData = null
var room: Node2D = null
var player: CharacterBody2D = null
var renderer: WrapMapRenderer = null

var _destructibles: Array[Node2D] = []


func setup(p_room: Node2D, p_player: CharacterBody2D, p_data: WrapMapData, p_renderer: WrapMapRenderer) -> void:
	room = p_room
	player = p_player
	map_data = p_data
	renderer = p_renderer
	process_physics_priority = -50

	if is_instance_valid(player) and map_data:
		player.global_position = map_data.player_spawn
		_configure_camera(player)

	_spawn_destructibles()


func _configure_camera(p: CharacterBody2D) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if not cam or not map_data:
		return
	cam.limit_left = -1000000
	cam.limit_right = 1000000
	if map_data.wrap_y:
		cam.limit_top = -1000000
		cam.limit_bottom = 1000000
	else:
		cam.limit_top = 0
		cam.limit_bottom = int(map_data.height)
	if ScreenShakeSystem:
		ScreenShakeSystem.register_camera(cam)


func _spawn_destructibles() -> void:
	if not map_data or not is_instance_valid(room):
		return
	for slot in map_data.destructible_slots:
		var tex_path: String = str(slot.get("tex", ""))
		var tex := _load_tex(tex_path)
		if not tex:
			continue
		var kind: String = str(slot.get("kind", "water"))
		var drop_type := DestructibleDecoration.DropType.HEALTH if kind == "water" else DestructibleDecoration.DropType.XP_GEM
		var target_sz := float(slot.get("size", 58.0))
		var tsize := tex.get_size()
		var norm_scale := target_sz / maxf(1.0, maxf(tsize.x, tsize.y))
		var pos := Vector2(float(slot.get("x", 0.0)), float(slot.get("y", 0.0)))

		var dest := DestructibleDecoration.new()
		dest.position = pos
		dest.z_index = clampi(int(pos.y * 0.25), -4095, 4095)
		dest.setup(tex, norm_scale, drop_type, Callable())
		room.add_child(dest)
		_destructibles.append(dest)


func _load_tex(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var r := ResourceLoader.load(res_path)
		if r is Texture2D:
			return r as Texture2D
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _physics_process(_delta: float) -> void:
	if not map_data or not is_instance_valid(room):
		return
	if not is_instance_valid(player):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is CharacterBody2D:
			player = players[0] as CharacterBody2D
			_configure_camera(player)
		else:
			return

	var w := map_data.width
	var h := map_data.height
	var ppos := player.global_position
	if not is_finite(ppos.x) or not is_finite(ppos.y):
		return

	# 1) Atomic World-Shift when local player crosses canonical [0, W) x [0, H) seam
	var shift := Vector2.ZERO
	if ppos.x < 0.0:
		shift.x = w * ceilf(-ppos.x / w)
	elif ppos.x >= w:
		shift.x = -w * floorf(ppos.x / w)

	if map_data.wrap_y:
		if ppos.y < 0.0:
			shift.y = h * ceilf(-ppos.y / h)
		elif ppos.y >= h:
			shift.y = -h * floorf(ppos.y / h)

	if shift != Vector2.ZERO:
		_apply_world_shift(shift)
		ppos = player.global_position
		if not is_finite(ppos.x) or not is_finite(ppos.y):
			return

	# 2) Offscreen relative entity wrapping so enemies & pickups stay within [-W/2, +W/2) of player
	var half_w := w * 0.5
	var half_h := h * 0.5
	var wrapped_any_enemy := false

	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en := e as Node2D
		if not is_finite(en.global_position.x) or not is_finite(en.global_position.y):
			continue
		var d := _wrap_delta_into_window(en.global_position - ppos, w, h, half_w, half_h)
		if d != Vector2.ZERO:
			en.global_position += d
			wrapped_any_enemy = true

	for grp in ["xp_gem", "pickup", "meatcoin", "magnet_pickup", "quest_poi"]:
		for n in get_tree().get_nodes_in_group(grp):
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var n2 := n as Node2D
			if not is_finite(n2.global_position.x) or not is_finite(n2.global_position.y):
				continue
			var d := _wrap_delta_into_window(n2.global_position - ppos, w, h, half_w, half_h)
			if d != Vector2.ZERO:
				n2.global_position += d

	var idx := _destructibles.size() - 1
	while idx >= 0:
		var dest := _destructibles[idx]
		if not is_instance_valid(dest):
			_destructibles.remove_at(idx)
		elif is_finite(dest.global_position.x) and is_finite(dest.global_position.y):
			var d := _wrap_delta_into_window(dest.global_position - ppos, w, h, half_w, half_h)
			if d != Vector2.ZERO:
				dest.global_position += d
		idx -= 1

	if wrapped_any_enemy and EnemyQueryCache:
		EnemyQueryCache.invalidate()


func _wrap_delta_into_window(rel: Vector2, w: float, h: float, half_w: float, half_h: float) -> Vector2:
	var adj := Vector2.ZERO
	if rel.x > half_w:
		adj.x = -w
	elif rel.x < -half_w:
		adj.x = w
	if map_data.wrap_y:
		if rel.y > half_h:
			adj.y = -h
		elif rel.y < -half_h:
			adj.y = h
	return adj


func _apply_world_shift(shift: Vector2) -> void:
	# Shift all dynamic Node2D children of room (leaving static WrapMapRenderer anchored at 0,0)
	var shifted_ids: Dictionary = {}
	for child in room.get_children():
		if not is_instance_valid(child) or not (child is Node2D):
			continue
		if child == renderer or child.is_in_group("wrap_map_renderer") or child.is_in_group("arena_floor") or child.is_in_group("wrap_map_container"):
			continue
		if child is RoomManager:
			continue
		(child as Node2D).global_position += shift
		shifted_ids[child.get_instance_id()] = true

	# Also shift any dynamic scene-root projectiles/VFX/enemies that might be parented outside $Room
	var scene := get_tree().current_scene
	if is_instance_valid(scene):
		for child in scene.get_children():
			if child == room or not is_instance_valid(child) or not (child is Node2D):
				continue
			if child.is_in_group("wrap_map_renderer") or child.is_in_group("arena_floor") or child.is_in_group("wrap_map_container"):
				continue
			var cid := child.get_instance_id()
			if not shifted_ids.has(cid):
				(child as Node2D).global_position += shift
				shifted_ids[cid] = true

	# Shift active QuestPOIs directly (their parent MapQuestSpawner stays anchored at 0,0)
	for poi in get_tree().get_nodes_in_group("quest_poi"):
		if not is_instance_valid(poi) or not (poi is Node2D):
			continue
		var pid := poi.get_instance_id()
		if not shifted_ids.has(pid):
			(poi as Node2D).global_position += shift
			shifted_ids[pid] = true

	# Keep camera locked instantaneously without smoothing lag
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing()

	if EnemyQueryCache:
		EnemyQueryCache.invalidate()
	if DecorationQueryCache:
		DecorationQueryCache.invalidate()

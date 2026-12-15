## WrapFlowField — O(1) enemy & boss wayfinding flow-field for seamless 2D Torus/Tube wrap maps.
##
## Architecture:
## - Builds a 32 px walkability grid once per biome (96x96 Torus / 96x36 Tube) separating:
##     CELL_FREE (0): open floor
##     CELL_PROP (1): low baked-in props (plants, desks, racks -> blocks normal enemies; bosses may pass)
##     CELL_WALL (2): architectural walls, Tube north/south bounds, and Cloud void_chasms (blocks ALL)
## - Runs Dial's 4-bucket shortest-path sweep (cost 2 ortho / 3 diag with strict corner-cutting guard)
##   whenever the target player changes grid cell (~4-6 Hz, < 0.6 ms).
## - Provides O(1) `sample_direction(from, to, is_boss)` with fast direct-LOS bypass on open ground,
##   2-step corner-safe lookahead around walls/props, and instant corner-escape from blocked margin cells.
class_name WrapFlowField
extends Node

const CELL_SIZE: float = 32.0        # Exact divisor of 3072 (96) and 1152 (36)
const WALL_MARGIN: float = 18.0      # Clearance around solid walls so enemies never snag wall corners
const PROP_MARGIN: float = 16.0      # Clearance around plants, desks, racks, tables
const DIRECT_CLOSE_SQ: float = 24.0 * 24.0
const DIRECT_LOS_MAX_SQ: float = 760.0 * 760.0
const LOS_STEP: float = 16.0
const UPDATE_MIN_INTERVAL: float = 0.08
const INF_DIST: int = 0x3fffffff

const CELL_FREE: int = 0
const CELL_PROP: int = 1
const CELL_WALL: int = 2

const COST_ORTHO: int = 2
const COST_DIAG: int = 3

## Fast scene-local reference queried by EnemyBase without group allocation per tick.
static var active: WrapFlowField = null

var map_data: WrapMapData = null
var _player: Node2D = null
var grid_w: int = 0
var grid_h: int = 0

var _cell_type: PackedByteArray = PackedByteArray()
var _dist_normal: PackedInt32Array = PackedInt32Array()
var _dist_boss: PackedInt32Array = PackedInt32Array()

var _last_player_cell: Vector2i = Vector2i(-999, -999)
var _update_accum: float = UPDATE_MIN_INTERVAL
var _dirty: bool = true

# Reusable 4-bucket Dial queues (reference-type Arrays avoid PackedInt32Array CoW pitfalls).
var _buckets: Array = []


func _ready() -> void:
	add_to_group("wrap_flow_field")
	process_physics_priority = -40 # Run right after WrapWorldController (-50), before enemies (0/1)
	_buckets = [[], [], [], []]


func _exit_tree() -> void:
	if active == self:
		active = null


func setup(p_player: Node2D, p_data: WrapMapData) -> void:
	_player = p_player
	map_data = p_data
	active = self
	_build_grid()
	_dirty = true
	_last_player_cell = Vector2i(-999, -999)
	if is_instance_valid(_player) and map_data != null:
		rebuild_for_world_pos(_player.global_position)


func _build_grid() -> void:
	if map_data == null:
		grid_w = 0
		grid_h = 0
		_cell_type.clear()
		_dist_normal.clear()
		_dist_boss.clear()
		return
	grid_w = maxi(1, int(roundf(map_data.width / CELL_SIZE)))
	grid_h = maxi(1, int(roundf(map_data.height / CELL_SIZE)))
	var total := grid_w * grid_h
	_cell_type.resize(total)
	_dist_normal.resize(total)
	_dist_boss.resize(total)
	_dist_normal.fill(INF_DIST)
	_dist_boss.fill(INF_DIST)

	for cy in grid_h:
		var wy := (float(cy) + 0.5) * CELL_SIZE
		for cx in grid_w:
			var wx := (float(cx) + 0.5) * CELL_SIZE
			_cell_type[cy * grid_w + cx] = _classify_point(Vector2(wx, wy))


func _classify_point(p: Vector2) -> int:
	if not map_data.wrap_y:
		if p.y < WALL_MARGIN or p.y > map_data.height - WALL_MARGIN:
			return CELL_WALL
	for r in map_data.wall_rects:
		if map_data._rect_contains_wrapped(r, p, WALL_MARGIN):
			return CELL_WALL
	for i in map_data.low_prop_rects.size():
		var r := map_data.low_prop_rects[i]
		var kind := map_data.low_prop_kinds[i] if i < map_data.low_prop_kinds.size() else "prop"
		if kind == "void_chasm":
			if map_data._rect_contains_wrapped(r, p, WALL_MARGIN):
				return CELL_WALL
		elif map_data._rect_contains_wrapped(r, p, PROP_MARGIN):
			return CELL_PROP
	return CELL_FREE


func _physics_process(delta: float) -> void:
	if map_data == null or grid_w <= 0:
		return
	if not is_instance_valid(_player):
		_player = _find_target_player()
		if not is_instance_valid(_player):
			return
	_update_accum += delta
	var pcell := world_to_cell(_player.global_position)
	if _dirty or (pcell != _last_player_cell and _update_accum >= UPDATE_MIN_INTERVAL):
		rebuild_for_world_pos(_player.global_position)


func _find_target_player() -> Node2D:
	if PlayerQueryCache:
		var p := PlayerQueryCache.get_player()
		if is_instance_valid(p):
			return p
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		return players[0] as Node2D
	return null


func rebuild_for_world_pos(target_world_pos: Vector2) -> void:
	if map_data == null or grid_w <= 0 or grid_h <= 0:
		return
	var raw_cell := world_to_cell(target_world_pos)
	_last_player_cell = raw_cell
	_update_accum = 0.0
	_dirty = false

	var start_normal := _nearest_cell_of_max_type(raw_cell, CELL_FREE)
	if start_normal.x >= 0:
		_run_dial_sweep(start_normal, CELL_FREE, _dist_normal)
	else:
		_dist_normal.fill(INF_DIST)

	var start_boss := _nearest_cell_of_max_type(raw_cell, CELL_PROP)
	if start_boss.x >= 0:
		_run_dial_sweep(start_boss, CELL_PROP, _dist_boss)
	else:
		_dist_boss.fill(INF_DIST)


func world_to_cell(pos: Vector2) -> Vector2i:
	var p := map_data.wrap_point(pos)
	var cx := posmod(int(floorf(p.x / CELL_SIZE)), grid_w)
	var cy: int
	if map_data.wrap_y:
		cy = posmod(int(floorf(p.y / CELL_SIZE)), grid_h)
	else:
		cy = clampi(int(floorf(p.y / CELL_SIZE)), 0, grid_h - 1)
	return Vector2i(cx, cy)


func cell_to_world(cx: int, cy: int) -> Vector2:
	return Vector2((float(cx) + 0.5) * CELL_SIZE, (float(cy) + 0.5) * CELL_SIZE)


## Quick O(1) check used by separation steering so enemies are never nudged into walls/props.
func is_pos_clear(world_pos: Vector2, is_boss: bool = false) -> bool:
	if map_data == null or grid_w <= 0:
		return true
	var c := world_to_cell(world_pos)
	var max_type := CELL_PROP if is_boss else CELL_FREE
	return _cell_type[c.y * grid_w + c.x] <= max_type


## Fast grid raymarch along shortest wrap delta to detect unobstructed direct pursuit.
func has_grid_los(from_pos: Vector2, to_pos: Vector2, max_type: int = CELL_FREE) -> bool:
	if map_data == null or grid_w <= 0:
		return true
	var delta := map_data.shortest_delta(from_pos, to_pos)
	var dist := delta.length()
	if dist <= CELL_SIZE * 0.5:
		return true
	var steps := maxi(2, int(ceilf(dist / LOS_STEP)))
	var prev_cx := -1
	var prev_cy := -1
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var pt := from_pos + delta * t
		var c := world_to_cell(pt)
		var ct := _cell_type[c.y * grid_w + c.x]
		if ct > max_type:
			return false
		# Diagonal corner guard along ray: if both X and Y stepped simultaneously, check orthogonal corners.
		if prev_cx >= 0 and c.x != prev_cx and c.y != prev_cy:
			if _cell_type[prev_cy * grid_w + c.x] > max_type or _cell_type[c.y * grid_w + prev_cx] > max_type:
				return false
		prev_cx = c.x
		prev_cy = c.y
	return true


## Checks whether a direct line between two points is unobstructed by solid architectural walls
## (low props do NOT block projectiles, so only raw wall_rects are tested).
func has_wall_los(from_pos: Vector2, to_pos: Vector2) -> bool:
	if map_data == null or map_data.wall_rects.is_empty():
		return true
	var delta := map_data.shortest_delta(from_pos, to_pos)
	var dist := delta.length()
	if dist <= 12.0:
		return true
	var steps := maxi(2, int(ceilf(dist / 24.0)))
	for i in range(1, steps):
		var p := map_data.wrap_point(from_pos + delta * (float(i) / float(steps)))
		for r in map_data.wall_rects:
			if r.has_point(p):
				return false
	return true


## O(1) steering direction from `from_pos` toward `to_pos`, routing smoothly around walls & props.
func sample_direction(from_pos: Vector2, to_pos: Vector2, is_boss: bool = false) -> Vector2:
	if map_data == null or grid_w <= 0:
		return from_pos.direction_to(to_pos)

	var direct := map_data.shortest_delta(from_pos, to_pos)
	var d2 := direct.length_squared()
	if d2 < 0.0001:
		return Vector2.ZERO
	if d2 <= DIRECT_CLOSE_SQ and has_wall_los(from_pos, to_pos):
		return direct / sqrt(d2)

	var max_type := CELL_PROP if is_boss else CELL_FREE
	# Open-ground fast path: unobstructed straight line directly to player.
	if d2 <= DIRECT_LOS_MAX_SQ and has_grid_los(from_pos, to_pos, max_type):
		return direct / sqrt(d2)

	# Ensure flow field matches current target cell if queried before first physics tick (e.g. unit tests),
	# while throttling rebuilds to prevent multi-target ping-pong in Co-op.
	var target_cell := world_to_cell(to_pos)
	if _dirty or (target_cell != _last_player_cell and (_update_accum >= UPDATE_MIN_INTERVAL or not is_inside_tree())):
		rebuild_for_world_pos(to_pos)

	var dist_arr := _dist_boss if is_boss else _dist_normal
	var start := world_to_cell(from_pos)
	var start_idx := start.y * grid_w + start.x

	# Escape path: enemy was pushed into a tight margin/blocked cell -> pull out to best reachable neighbor!
	if _cell_type[start_idx] > max_type or dist_arr[start_idx] >= INF_DIST:
		var esc := _find_escape_cell(start, dist_arr, max_type)
		if esc.x >= 0:
			var wp_esc := cell_to_world(esc.x, esc.y)
			var d_esc := map_data.shortest_delta(from_pos, wp_esc)
			if d_esc.length_squared() > 1.0:
				return d_esc.normalized()
		return direct / sqrt(d2)

	# 1-step & 2-step steepest descent along the octile integration field for smooth corner rounding.
	var s1 := _best_neighbor(start.x, start.y, dist_arr, max_type)
	if s1 == start:
		return direct / sqrt(d2)
	var s2 := _best_neighbor(s1.x, s1.y, dist_arr, max_type)
	var wp := cell_to_world(s1.x, s1.y)
	if s2 != s1:
		var wp2 := cell_to_world(s2.x, s2.y)
		if has_grid_los(from_pos, wp2, max_type):
			wp = wp2

	var step_delta := map_data.shortest_delta(from_pos, wp)
	if step_delta.length_squared() > 1.0:
		return step_delta.normalized()
	return direct / sqrt(d2)


func _best_neighbor(cx: int, cy: int, dist_arr: PackedInt32Array, max_type: int) -> Vector2i:
	var best_x := cx
	var best_y := cy
	var best_score := dist_arr[cy * grid_w + cx] * 10

	const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
	const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]
	for i in 8:
		var nx := posmod(cx + DX[i], grid_w)
		var ny := cy + DY[i]
		if map_data.wrap_y:
			ny = posmod(ny, grid_h)
		elif ny < 0 or ny >= grid_h:
			continue

		var n_idx := ny * grid_w + nx
		if _cell_type[n_idx] > max_type:
			continue
		var nd := dist_arr[n_idx]
		if nd >= INF_DIST:
			continue

		# Strict diagonal corner guard: never cut across an obstacle corner.
		if i >= 4:
			if _cell_type[cy * grid_w + nx] > max_type or _cell_type[ny * grid_w + cx] > max_type:
				continue

		# Slight preference for open-center cells away from walls so corridors flow cleanly down the middle.
		var score := nd * 10
		if _has_adjacent_obstacle(nx, ny, max_type):
			score += 2
		if score < best_score:
			best_score = score
			best_x = nx
			best_y = ny

	return Vector2i(best_x, best_y)


func _has_adjacent_obstacle(cx: int, cy: int, max_type: int) -> bool:
	var rx := posmod(cx + 1, grid_w)
	var lx := posmod(cx - 1, grid_w)
	if _cell_type[cy * grid_w + rx] > max_type or _cell_type[cy * grid_w + lx] > max_type:
		return true
	var uy := cy - 1
	var dy := cy + 1
	if map_data.wrap_y:
		uy = posmod(uy, grid_h)
		dy = posmod(dy, grid_h)
		return _cell_type[uy * grid_w + cx] > max_type or _cell_type[dy * grid_w + cx] > max_type
	if uy >= 0 and _cell_type[uy * grid_w + cx] > max_type:
		return true
	if dy < grid_h and _cell_type[dy * grid_w + cx] > max_type:
		return true
	return false


func _find_escape_cell(origin: Vector2i, dist_arr: PackedInt32Array, max_type: int) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF_DIST
	for radius in range(1, 5):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) != radius and absi(dy) != radius:
					continue
				var nx := posmod(origin.x + dx, grid_w)
				var ny := origin.y + dy
				if map_data.wrap_y:
					ny = posmod(ny, grid_h)
				elif ny < 0 or ny >= grid_h:
					continue
				var idx := ny * grid_w + nx
				if _cell_type[idx] <= max_type and dist_arr[idx] < best_d:
					best_d = dist_arr[idx]
					best = Vector2i(nx, ny)
		if best.x >= 0:
			return best
	return best


func _nearest_cell_of_max_type(origin: Vector2i, max_type: int) -> Vector2i:
	if _cell_type[origin.y * grid_w + origin.x] <= max_type:
		return origin
	for radius in range(1, 7):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if absi(dx) != radius and absi(dy) != radius:
					continue
				var nx := posmod(origin.x + dx, grid_w)
				var ny := origin.y + dy
				if map_data.wrap_y:
					ny = posmod(ny, grid_h)
				elif ny < 0 or ny >= grid_h:
					continue
				if _cell_type[ny * grid_w + nx] <= max_type:
					return Vector2i(nx, ny)
	return Vector2i(-1, -1)


## Dial's 4-bucket shortest-path sweep (cost 2 ortho, cost 3 diag) — exact octile distances in O(V).
func _run_dial_sweep(start: Vector2i, max_type: int, out_dist: PackedInt32Array) -> void:
	out_dist.fill(INF_DIST)
	if _buckets.size() != 4:
		_buckets = [[], [], [], []]
	for i in 4:
		(_buckets[i] as Array).clear()

	var start_idx := start.y * grid_w + start.x
	out_dist[start_idx] = 0
	(_buckets[0] as Array).append(start_idx)

	var remaining := 1
	var cur_d := 0
	var w := grid_w
	var h := grid_h
	var wy := map_data.wrap_y

	const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
	const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]

	while remaining > 0:
		var b_idx := cur_d & 3
		var bucket: Array = _buckets[b_idx]
		if bucket.is_empty():
			cur_d += 1
			continue

		var head := 0
		while head < bucket.size():
			var idx: int = bucket[head]
			head += 1
			remaining -= 1
			if out_dist[idx] != cur_d:
				continue

			var cx := idx % w
			@warning_ignore("integer_division")
			var cy := idx / w

			for d_i in 8:
				var nx := cx + DX[d_i]
				if nx < 0:
					nx += w
				elif nx >= w:
					nx -= w
				var ny := cy + DY[d_i]
				if wy:
					if ny < 0:
						ny += h
					elif ny >= h:
						ny -= h
				elif ny < 0 or ny >= h:
					continue

				var n_idx := ny * w + nx
				if _cell_type[n_idx] > max_type:
					continue

				var nd := cur_d + COST_ORTHO
				if d_i >= 4:
					if _cell_type[cy * w + nx] > max_type or _cell_type[ny * w + cx] > max_type:
						continue
					nd = cur_d + COST_DIAG

				if nd < out_dist[n_idx]:
					out_dist[n_idx] = nd
					(_buckets[nd & 3] as Array).append(n_idx)
					remaining += 1

		bucket.clear()
		cur_d += 1

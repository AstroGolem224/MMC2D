## WrapMapRouter — Walkable A* routing & per-target route cache on 2D Torus/Tube wrap maps.
## Adapted from MMC's TargetRoute / RoomMap.find_path for MMC2D_v0.4.
class_name WrapMapRouter
extends RefCounted

const CELL_SIZE: float = 48.0       # Exact divisor of 3072 (64) and 1152 (24)
const OBSTACLE_MARGIN: float = 18.0 # Half player clearance so corridors stay open and walls never leak
const LOS_STEP: float = 20.0
const REPATH_MS: int = 500
const DRIFT_REPATH_SQ: float = 160.0 * 160.0
const COST_ORTHO: int = 10
const COST_DIAG: int = 14
const INF_COST: int = 0x3fffffff

var map_data: WrapMapData = null
var grid_w: int = 0
var grid_h: int = 0
var _blocked: PackedByteArray = PackedByteArray()
var _cache: Dictionary = {} # int(instance_id) -> {at_ms, from, to, points}


func _init(p_data: WrapMapData = null) -> void:
	if p_data != null:
		build(p_data)


func build(p_data: WrapMapData) -> void:
	map_data = p_data
	_cache.clear()
	if map_data == null:
		grid_w = 0
		grid_h = 0
		_blocked.clear()
		return
	grid_w = maxi(1, int(roundf(map_data.width / CELL_SIZE)))
	grid_h = maxi(1, int(roundf(map_data.height / CELL_SIZE)))
	_blocked.resize(grid_w * grid_h)
	for cy in grid_h:
		var wy := (float(cy) + 0.5) * CELL_SIZE
		for cx in grid_w:
			var wx := (float(cx) + 0.5) * CELL_SIZE
			var walkable := map_data.is_point_walkable(Vector2(wx, wy), OBSTACLE_MARGIN)
			_blocked[cy * grid_w + cx] = 0 if walkable else 1


func invalidate_cache() -> void:
	_cache.clear()


func is_cell_walkable(cx: int, cy: int) -> bool:
	if grid_w <= 0 or grid_h <= 0:
		return false
	var wx := posmod(cx, grid_w)
	var wy := cy
	if map_data.wrap_y:
		wy = posmod(cy, grid_h)
	elif wy < 0 or wy >= grid_h:
		return false
	return _blocked[wy * grid_w + wx] == 0


func world_to_cell(pos: Vector2) -> Vector2i:
	var p := map_data.wrap_point(pos)
	var cx := posmod(int(floorf(p.x / CELL_SIZE)), grid_w)
	var cy: int
	if map_data.wrap_y:
		cy = posmod(int(floorf(p.y / CELL_SIZE)), grid_h)
	else:
		cy = clampi(int(floorf(p.y / CELL_SIZE)), 0, grid_h - 1)
	return Vector2i(cx, cy)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * CELL_SIZE, (float(cell.y) + 0.5) * CELL_SIZE)


## Checks straight-line walkability between two points in continuous (unwrapped) coordinates.
func is_segment_walkable(a: Vector2, b: Vector2, margin: float = OBSTACLE_MARGIN) -> bool:
	if map_data == null:
		return true
	var delta := b - a
	var dist := delta.length()
	if dist <= 1.0:
		return map_data.is_point_walkable(b, margin)
	var steps := maxi(2, int(ceilf(dist / LOS_STEP)))
	for i in range(1, steps):
		var t := float(i) / float(steps)
		if not map_data.is_point_walkable(a + delta * t, margin):
			return false
	return true


## Returns a cached unwrapped path (waypoints starting after `from_pos`, ending at `to_pos`).
func cached_path(from_pos: Vector2, target: Node2D, to_pos: Vector2) -> PackedVector2Array:
	if not is_instance_valid(target):
		return find_path(from_pos, to_pos)
	var key := target.get_instance_id()
	var now := Time.get_ticks_msec()
	if _cache.has(key):
		var entry: Dictionary = _cache[key]
		var age: int = now - int(entry["at_ms"])
		var prev_from: Vector2 = entry["from"]
		var prev_to: Vector2 = entry["to"]
		if age < REPATH_MS \
				and prev_from.distance_squared_to(from_pos) <= DRIFT_REPATH_SQ \
				and prev_to.distance_squared_to(to_pos) <= DRIFT_REPATH_SQ:
			return entry["points"] as PackedVector2Array
	var pts := find_path(from_pos, to_pos)
	_cache[key] = {
		"at_ms": now,
		"from": from_pos,
		"to": to_pos,
		"points": pts,
	}
	if _cache.size() > 32:
		_prune_cache(now)
	return pts


## Normalized 2D heading from `from_pos` toward the first walkable waypoint on the route to `target`.
func heading_for(from_pos: Vector2, target: Node2D, to_pos: Vector2) -> Vector2:
	var pts := cached_path(from_pos, target, to_pos)
	if not pts.is_empty():
		for wp in pts:
			var d := wp - from_pos
			if d.length_squared() > 256.0: # > 16 px away
				return d.normalized()
		var last_d := pts[pts.size() - 1] - from_pos
		if last_d.length_squared() > 0.001:
			return last_d.normalized()
	var direct := map_data.shortest_delta(from_pos, to_pos) if map_data != null else (to_pos - from_pos)
	return direct.normalized() if direct.length_squared() > 0.001 else Vector2.RIGHT


## Computes an unwrapped walkable route starting after `from_pos` and ending at the nearest
## periodic copy of `to_pos`. Returns empty array only if the map is uninitialized or unreachable.
func find_path(from_pos: Vector2, to_pos: Vector2) -> PackedVector2Array:
	if map_data == null or grid_w <= 0 or grid_h <= 0:
		return PackedVector2Array([to_pos])

	# Fast path: unobstructed straight line across shortest periodic delta.
	var direct_delta := map_data.shortest_delta(from_pos, to_pos)
	var direct_end := from_pos + direct_delta
	if direct_delta.length_squared() <= 1024.0: # <= 32 px
		return PackedVector2Array([direct_end])
	if is_segment_walkable(from_pos, direct_end, OBSTACLE_MARGIN):
		return PackedVector2Array([direct_end])

	var start := _nearest_walkable_cell(world_to_cell(from_pos))
	var goal := _nearest_walkable_cell(world_to_cell(to_pos))
	if start.x < 0 or goal.x < 0:
		return PackedVector2Array([direct_end])
	if start == goal:
		return PackedVector2Array([direct_end])

	var total := grid_w * grid_h
	var start_idx := start.y * grid_w + start.x
	var goal_idx := goal.y * grid_w + goal.x

	var g_score := PackedInt32Array()
	g_score.resize(total)
	g_score.fill(INF_COST)
	var came_from := PackedInt32Array()
	came_from.resize(total)
	came_from.fill(-1)
	var closed := PackedByteArray()
	closed.resize(total)

	# Parallel binary min-heap arrays (node index & f-score) — fast and allocation-light.
	var heap_nodes := PackedInt32Array()
	var heap_f := PackedInt32Array()

	g_score[start_idx] = 0
	_heap_push(heap_nodes, heap_f, start_idx, _heuristic(start.x, start.y, goal.x, goal.y))

	const DIRS: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
	]

	var found := false
	while heap_nodes.size() > 0:
		var cur := _heap_pop(heap_nodes, heap_f)
		if cur == goal_idx:
			found = true
			break
		if closed[cur] != 0:
			continue
		closed[cur] = 1

		var cx := cur % grid_w
		@warning_ignore("integer_division")
		var cy := cur / grid_w
		var cur_g := g_score[cur]

		for d_i in DIRS.size():
			var d := DIRS[d_i]
			var nx := posmod(cx + d.x, grid_w)
			var ny := cy + d.y
			if map_data.wrap_y:
				ny = posmod(ny, grid_h)
			elif ny < 0 or ny >= grid_h:
				continue

			var n_idx := ny * grid_w + nx
			if closed[n_idx] != 0 or _blocked[n_idx] != 0:
				continue

			# Diagonal corner-cutting guard: both orthogonal neighbors must be walkable.
			var step_cost := COST_ORTHO
			if d_i >= 4:
				step_cost = COST_DIAG
				if _blocked[cy * grid_w + nx] != 0 or _blocked[ny * grid_w + cx] != 0:
					continue

			var tentative_g := cur_g + step_cost
			if tentative_g < g_score[n_idx]:
				came_from[n_idx] = cur
				g_score[n_idx] = tentative_g
				var f := tentative_g + _heuristic(nx, ny, goal.x, goal.y)
				_heap_push(heap_nodes, heap_f, n_idx, f)

	if not found:
		return PackedVector2Array([direct_end])

	# Reconstruct cell indices from start -> goal
	var rev_cells: Array[int] = []
	var walk := goal_idx
	while walk != -1 and walk != start_idx:
		rev_cells.append(walk)
		walk = came_from[walk]
	rev_cells.reverse()

	# Unwrap continuously starting from `from_pos`
	var raw_pts := PackedVector2Array()
	var prev := from_pos
	for idx in rev_cells:
		var wx := idx % grid_w
		@warning_ignore("integer_division")
		var wy := idx / grid_w
		var center := cell_to_world(Vector2i(wx, wy))
		var step := map_data.shortest_delta(prev, center)
		prev = prev + step
		raw_pts.append(prev)

	# End precisely on the exact unwrapped target position
	var final_pos := prev + map_data.shortest_delta(prev, to_pos)
	if raw_pts.is_empty() or raw_pts[raw_pts.size() - 1].distance_squared_to(final_pos) > 4.0:
		raw_pts.append(final_pos)

	return _smooth_path(from_pos, raw_pts)


func _smooth_path(from_pos: Vector2, raw_pts: PackedVector2Array) -> PackedVector2Array:
	if raw_pts.size() <= 1:
		return raw_pts
	var smoothed := PackedVector2Array()
	var anchor := from_pos
	var i := 0
	var n := raw_pts.size()
	while i < n:
		var furthest := i
		# Look ahead greedily for the furthest visible waypoint (with cap to prevent wrapping ambiguity).
		var max_look := mini(n - 1, i + 40)
		var j := max_look
		while j > i:
			if anchor.distance_squared_to(raw_pts[j]) <= 2200.0 * 2200.0 \
					and is_segment_walkable(anchor, raw_pts[j], OBSTACLE_MARGIN):
				furthest = j
				break
			j -= 1
		anchor = raw_pts[furthest]
		smoothed.append(anchor)
		i = furthest + 1
	return smoothed


func _nearest_walkable_cell(origin: Vector2i) -> Vector2i:
	if is_cell_walkable(origin.x, origin.y):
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
				if _blocked[ny * grid_w + nx] == 0:
					return Vector2i(nx, ny)
	return Vector2i(-1, -1)


func _heuristic(cx: int, cy: int, gx: int, gy: int) -> int:
	var dx := absi(cx - gx)
	dx = mini(dx, grid_w - dx)
	var dy := absi(cy - gy)
	if map_data.wrap_y:
		dy = mini(dy, grid_h - dy)
	var lo := mini(dx, dy)
	var hi := maxi(dx, dy)
	return COST_DIAG * lo + COST_ORTHO * (hi - lo)


func _heap_push(nodes: PackedInt32Array, f_vals: PackedInt32Array, node: int, f: int) -> void:
	nodes.append(node)
	f_vals.append(f)
	var i := nodes.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var parent := (i - 1) / 2
		if f_vals[i] >= f_vals[parent]:
			break
		var tn := nodes[i]
		nodes[i] = nodes[parent]
		nodes[parent] = tn
		var tf := f_vals[i]
		f_vals[i] = f_vals[parent]
		f_vals[parent] = tf
		i = parent


func _heap_pop(nodes: PackedInt32Array, f_vals: PackedInt32Array) -> int:
	var top := nodes[0]
	var last_i := nodes.size() - 1
	if last_i == 0:
		nodes.resize(0)
		f_vals.resize(0)
		return top
	nodes[0] = nodes[last_i]
	f_vals[0] = f_vals[last_i]
	nodes.resize(last_i)
	f_vals.resize(last_i)
	var i := 0
	var size := last_i
	while true:
		var left := i * 2 + 1
		var right := left + 1
		var smallest := i
		if left < size and f_vals[left] < f_vals[smallest]:
			smallest = left
		if right < size and f_vals[right] < f_vals[smallest]:
			smallest = right
		if smallest == i:
			break
		var tn := nodes[i]
		nodes[i] = nodes[smallest]
		nodes[smallest] = tn
		var tf := f_vals[i]
		f_vals[i] = f_vals[smallest]
		f_vals[smallest] = tf
		i = smallest
	return top


func _prune_cache(now: int) -> void:
	var stale: Array = []
	for k in _cache.keys():
		if now - int(_cache[k]["at_ms"]) > REPATH_MS * 4:
			stale.append(k)
	for k in stale:
		_cache.erase(k)

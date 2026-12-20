## WrapMapRouter — Walkable A* routing & per-target route cache on 2D Torus/Tube wrap maps.
## Optimized with precomputed flat A* adjacency, spatial obstacle cell grid for O(1) LOS checks,
## and reusable reference-type heap/scratch buffers (zero per-repath allocations or CoW copies).
class_name WrapMapRouter
extends RefCounted

const CELL_SIZE: float = 48.0       # Exact divisor of 3072 (64) and 1152 (24)
const INV_CELL_SIZE: float = 1.0 / 48.0
const OBSTACLE_MARGIN: float = 18.0 # Half player clearance so corridors stay open and walls never leak
const LOS_STEP: float = 20.0
const REPATH_MS: int = 500
const DRIFT_REPATH_SQ: float = 160.0 * 160.0
const COST_ORTHO: int = 10
const COST_DIAG: int = 14
const INF_COST: int = 0x3fffffff

## Active arena router (set by WaveArenaMain._setup_map_quests, cleared in _exit_tree).
static var active: WrapMapRouter = null

var map_data: WrapMapData = null
var grid_w: int = 0
var grid_h: int = 0
var _map_w: float = 3072.0
var _map_h: float = 3072.0
var _wrap_y: bool = true
var _blocked: PackedByteArray = PackedByteArray()
var _cache: Dictionary = {} # int(instance_id) -> {at_ms, from, to, points}

## Precomputed flat A* adjacency lists (built once in build()).
var _adj_start: PackedInt32Array = PackedInt32Array()
var _adj_ortho_end: PackedInt32Array = PackedInt32Array()
var _adj_nbrs: PackedInt32Array = PackedInt32Array()

## Spatial index of all obstacles (wall_rects + low_prop_rects) grown by OBSTACLE_MARGIN.
## Cells with _cell_has_obs[idx] == 0 skip all 90+ rect checks in O(1) during LOS smoothing.
var _cell_has_obs: PackedByteArray = PackedByteArray()
var _cell_obs_raw: Dictionary = {}      # cell_idx -> Array[Rect2] (unexpanded raw rects)
var _cell_obs_expanded: Dictionary = {} # cell_idx -> Array[Rect2] (pre-grown by OBSTACLE_MARGIN, wrapped copies)

## Reusable A* scratch buffers (eliminates per-find_path allocations and PackedArray CoW copies).
var _g_score: PackedInt32Array = PackedInt32Array()
var _came_from: PackedInt32Array = PackedInt32Array()
var _closed: PackedByteArray = PackedByteArray()
var _heap_nodes: Array[int] = []
var _heap_f: Array[int] = []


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
		_cell_has_obs.clear()
		_cell_obs_raw.clear()
		_cell_obs_expanded.clear()
		return
	_map_w = map_data.width
	_map_h = map_data.height
	_wrap_y = map_data.wrap_y
	grid_w = maxi(1, int(roundf(_map_w / CELL_SIZE)))
	grid_h = maxi(1, int(roundf(_map_h / CELL_SIZE)))
	var total := grid_w * grid_h

	_blocked.resize(total)
	_g_score.resize(total)
	_came_from.resize(total)
	_closed.resize(total)

	_blocked.fill(0)
	if not _wrap_y:
		for cy in grid_h:
			var wy := (float(cy) + 0.5) * CELL_SIZE
			if wy < OBSTACLE_MARGIN or wy > _map_h - OBSTACLE_MARGIN:
				var row_off := cy * grid_w
				for cx in grid_w:
					_blocked[row_off + cx] = 1
	for r in map_data.wall_rects:
		_rasterize_blocked(r, OBSTACLE_MARGIN)
	for r in map_data.low_prop_rects:
		_rasterize_blocked(r, OBSTACLE_MARGIN)

	_build_adjacency()
	_build_obstacle_spatial_grid()


## Exact half-open [pos, end) rasterization matching WrapMapData.is_point_walkable().
func _rasterize_blocked(r: Rect2, margin: float) -> void:
	var x_min_f := r.position.x - margin
	var x_max_f := r.end.x + margin
	var y_min_f := r.position.y - margin
	var y_max_f := r.end.y + margin

	var cx_min := int(ceilf(x_min_f * INV_CELL_SIZE - 0.5))
	var cx_max := int(ceilf(x_max_f * INV_CELL_SIZE - 0.5)) - 1
	while (float(cx_min) + 0.5) * CELL_SIZE < x_min_f:
		cx_min += 1
	while (float(cx_min - 1) + 0.5) * CELL_SIZE >= x_min_f:
		cx_min -= 1
	while (float(cx_max) + 0.5) * CELL_SIZE >= x_max_f:
		cx_max -= 1
	while (float(cx_max + 1) + 0.5) * CELL_SIZE < x_max_f:
		cx_max += 1
	if cx_min > cx_max:
		return

	var cy_min := int(ceilf(y_min_f * INV_CELL_SIZE - 0.5))
	var cy_max := int(ceilf(y_max_f * INV_CELL_SIZE - 0.5)) - 1
	while (float(cy_min) + 0.5) * CELL_SIZE < y_min_f:
		cy_min += 1
	while (float(cy_min - 1) + 0.5) * CELL_SIZE >= y_min_f:
		cy_min -= 1
	while (float(cy_max) + 0.5) * CELL_SIZE >= y_max_f:
		cy_max -= 1
	while (float(cy_max + 1) + 0.5) * CELL_SIZE < y_max_f:
		cy_max += 1
	if not _wrap_y:
		cy_min = maxi(0, cy_min)
		cy_max = mini(grid_h - 1, cy_max)
	if cy_min > cy_max:
		return

	var w := grid_w
	var h := grid_h
	var wy_wrap := _wrap_y
	if cx_max - cx_min + 1 >= w:
		cx_min = 0
		cx_max = w - 1
	if wy_wrap and cy_max - cy_min + 1 >= h:
		cy_min = 0
		cy_max = h - 1

	for cy_raw in range(cy_min, cy_max + 1):
		var cy := posmod(cy_raw, h) if wy_wrap else cy_raw
		var row_off := cy * w
		for cx_raw in range(cx_min, cx_max + 1):
			_blocked[row_off + posmod(cx_raw, w)] = 1


func _build_adjacency() -> void:
	var w := grid_w
	var h := grid_h
	var total := w * h
	var wy := _wrap_y
	var blk := _blocked

	_adj_start.resize(total + 1)
	_adj_ortho_end.resize(total)
	var nbr_tmp: Array[int] = []
	const ODX: Array[int] = [1, -1, 0, 0]
	const ODY: Array[int] = [0, 0, 1, -1]
	const DDX: Array[int] = [1, 1, -1, -1]
	const DDY: Array[int] = [1, -1, 1, -1]

	for cy in h:
		var row_off := cy * w
		for cx in w:
			var idx := row_off + cx
			_adj_start[idx] = nbr_tmp.size()
			if blk[idx] != 0:
				_adj_ortho_end[idx] = nbr_tmp.size()
				continue
			for i in 4:
				var nx := cx + ODX[i]
				if nx < 0:
					nx += w
				elif nx >= w:
					nx -= w
				var ny := cy + ODY[i]
				if wy:
					if ny < 0:
						ny += h
					elif ny >= h:
						ny -= h
				elif ny < 0 or ny >= h:
					continue
				var n_idx := ny * w + nx
				if blk[n_idx] == 0:
					nbr_tmp.append(n_idx)
			_adj_ortho_end[idx] = nbr_tmp.size()
			for i in 4:
				var nx := cx + DDX[i]
				if nx < 0:
					nx += w
				elif nx >= w:
					nx -= w
				var ny := cy + DDY[i]
				if wy:
					if ny < 0:
						ny += h
					elif ny >= h:
						ny -= h
				elif ny < 0 or ny >= h:
					continue
				var n_idx := ny * w + nx
				if blk[n_idx] == 0 and blk[row_off + nx] == 0 and blk[ny * w + cx] == 0:
					nbr_tmp.append(n_idx)

	_adj_start[total] = nbr_tmp.size()
	_adj_nbrs.resize(nbr_tmp.size())
	for k in nbr_tmp.size():
		_adj_nbrs[k] = nbr_tmp[k]


func _build_obstacle_spatial_grid() -> void:
	var total := grid_w * grid_h
	_cell_has_obs.resize(total)
	_cell_has_obs.fill(0)
	_cell_obs_raw.clear()
	_cell_obs_expanded.clear()

	var all_rects: Array[Rect2] = []
	for r in map_data.wall_rects:
		all_rects.append(r)
	for r in map_data.low_prop_rects:
		all_rects.append(r)

	for r in all_rects:
		var exp_r := r.grow(OBSTACLE_MARGIN)
		# Register periodic shifted copies of exp_r when it straddles 0 or W/H seams
		var x_shifts: Array[float] = [0.0]
		if exp_r.position.x < 0.0:
			x_shifts.append(_map_w)
		if exp_r.end.x > _map_w:
			x_shifts.append(-_map_w)
		var y_shifts: Array[float] = [0.0]
		if _wrap_y:
			if exp_r.position.y < 0.0:
				y_shifts.append(_map_h)
			if exp_r.end.y > _map_h:
				y_shifts.append(-_map_h)

		for sx in x_shifts:
			for sy in y_shifts:
				var shifted_exp := Rect2(exp_r.position + Vector2(sx, sy), exp_r.size)
				var shifted_raw := Rect2(r.position + Vector2(sx, sy), r.size)
				var x0 := clampi(int(floorf(shifted_exp.position.x * INV_CELL_SIZE)), 0, grid_w - 1)
				var x1 := clampi(int(floorf(shifted_exp.end.x * INV_CELL_SIZE)), 0, grid_w - 1)
				var y0 := clampi(int(floorf(shifted_exp.position.y * INV_CELL_SIZE)), 0, grid_h - 1)
				var y1 := clampi(int(floorf(shifted_exp.end.y * INV_CELL_SIZE)), 0, grid_h - 1)
				for cy in range(y0, y1 + 1):
					var row_off := cy * grid_w
					for cx in range(x0, x1 + 1):
						var idx := row_off + cx
						_cell_has_obs[idx] = 1
						var eb = _cell_obs_expanded.get(idx)
						if eb == null:
							_cell_obs_expanded[idx] = [shifted_exp]
							_cell_obs_raw[idx] = [shifted_raw]
						else:
							(eb as Array).append(shifted_exp)
							(_cell_obs_raw[idx] as Array).append(shifted_raw)


func invalidate_cache() -> void:
	_cache.clear()


func is_cell_walkable(cx: int, cy: int) -> bool:
	if grid_w <= 0 or grid_h <= 0:
		return false
	var wx := posmod(cx, grid_w)
	var wy := cy
	if _wrap_y:
		wy = posmod(cy, grid_h)
	elif wy < 0 or wy >= grid_h:
		return false
	return _blocked[wy * grid_w + wx] == 0


func world_to_cell(pos: Vector2) -> Vector2i:
	if grid_w <= 0 or grid_h <= 0 or not is_finite(pos.x) or not is_finite(pos.y):
		return Vector2i.ZERO
	var px := pos.x
	if px < 0.0 or px >= _map_w:
		px = fposmod(px, _map_w)
	var cx := clampi(int(px * INV_CELL_SIZE), 0, grid_w - 1)
	var py := pos.y
	var cy: int
	if _wrap_y:
		if py < 0.0 or py >= _map_h:
			py = fposmod(py, _map_h)
		cy = clampi(int(py * INV_CELL_SIZE), 0, grid_h - 1)
	else:
		cy = clampi(int(floorf(py * INV_CELL_SIZE)), 0, grid_h - 1)
	return Vector2i(cx, cy)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * CELL_SIZE, (float(cell.y) + 0.5) * CELL_SIZE)


func _is_point_walkable_fast(p: Vector2, margin: float) -> bool:
	if grid_w <= 0 or grid_h <= 0 or not is_finite(p.x) or not is_finite(p.y) or not is_finite(margin):
		return false
	var px := p.x
	if px < 0.0 or px >= _map_w:
		px = fposmod(px, _map_w)
	var py := p.y
	if _wrap_y:
		if py < 0.0 or py >= _map_h:
			py = fposmod(py, _map_h)
	else:
		if py < margin or py > _map_h - margin:
			return false

	var cx := int(px * INV_CELL_SIZE)
	if cx >= grid_w:
		cx = grid_w - 1
	elif cx < 0:
		cx = 0
	var cy := int(py * INV_CELL_SIZE)
	if cy >= grid_h:
		cy = grid_h - 1
	elif cy < 0:
		cy = 0

	var idx := cy * grid_w + cx
	if _cell_has_obs[idx] == 0:
		return true

	var wp := Vector2(px, py)
	if is_equal_approx(margin, OBSTACLE_MARGIN):
		var rects: Array = _cell_obs_expanded[idx]
		for r: Rect2 in rects:
			if r.has_point(wp):
				return false
		return true

	if margin < OBSTACLE_MARGIN:
		var raw_rects: Array = _cell_obs_raw[idx]
		for r: Rect2 in raw_rects:
			if r.grow(margin).has_point(wp):
				return false
		return true

	return map_data.is_point_walkable(wp, margin)


## Checks straight-line walkability between two points in continuous (unwrapped) coordinates.
func is_segment_walkable(a: Vector2, b: Vector2, margin: float = OBSTACLE_MARGIN) -> bool:
	if map_data == null:
		return true
	if not is_finite(a.x) or not is_finite(a.y) or not is_finite(b.x) or not is_finite(b.y) or not is_finite(margin):
		return false
	var delta := b - a
	var dist_sq := delta.x * delta.x + delta.y * delta.y
	if dist_sq <= 1.0:
		return _is_point_walkable_fast(b, margin)
	var dist := sqrt(dist_sq)
	var steps := maxi(2, int(ceilf(dist / LOS_STEP)))
	var inv_steps := 1.0 / float(steps)
	var sx := delta.x * inv_steps
	var sy := delta.y * inv_steps
	var x := a.x
	var y := a.y
	for i in range(1, steps):
		x += sx
		y += sy
		if not _is_point_walkable_fast(Vector2(x, y), margin):
			return false
	return true


## Returns a cached unwrapped path (waypoints starting after `from_pos`, ending at `to_pos`).
func cached_path(from_pos: Vector2, target: Node2D, to_pos: Vector2) -> PackedVector2Array:
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return PackedVector2Array()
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
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return Vector2.RIGHT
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
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return PackedVector2Array()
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

	var w := grid_w
	var h := grid_h
	var wy := _wrap_y
	var gx := goal.x
	var gy := goal.y
	var start_idx := start.y * w + start.x
	var goal_idx := gy * w + gx

	_g_score.fill(INF_COST)
	_came_from.fill(-1)
	_closed.fill(0)
	_heap_nodes.clear()
	_heap_f.clear()

	_g_score[start_idx] = 0
	_heap_push(start_idx, _heuristic(start.x, start.y, gx, gy))

	var found := false
	while not _heap_nodes.is_empty():
		var cur := _heap_pop()
		if cur == goal_idx:
			found = true
			break
		if _closed[cur] != 0:
			continue
		_closed[cur] = 1

		var cur_g: int = _g_score[cur]
		var s: int = _adj_start[cur]
		var m: int = _adj_ortho_end[cur]
		var e: int = _adj_start[cur + 1]
		var k := s
		while k < e:
			var n_idx: int = _adj_nbrs[k]
			if _closed[n_idx] == 0:
				var tentative_g := cur_g + (COST_ORTHO if k < m else COST_DIAG)
				if tentative_g < _g_score[n_idx]:
					_came_from[n_idx] = cur
					_g_score[n_idx] = tentative_g
					var nx := n_idx % w
					@warning_ignore("integer_division")
					var ny := n_idx / w
					var dx := absi(nx - gx)
					if w - dx < dx:
						dx = w - dx
					var dy := absi(ny - gy)
					if wy and h - dy < dy:
						dy = h - dy
					var lo := dx if dx < dy else dy
					var hi := dy if dx < dy else dx
					_heap_push(n_idx, tentative_g + COST_DIAG * lo + COST_ORTHO * (hi - lo))
			k += 1

	if not found:
		return PackedVector2Array([direct_end])

	# Reconstruct cell indices from start -> goal
	var rev_cells: Array[int] = []
	var walk := goal_idx
	while walk != -1 and walk != start_idx:
		rev_cells.append(walk)
		walk = _came_from[walk]
	rev_cells.reverse()

	# Unwrap continuously starting from `from_pos`
	var raw_pts := PackedVector2Array()
	var prev := from_pos
	for idx in rev_cells:
		var wx := idx % w
		@warning_ignore("integer_division")
		var wy_c := idx / w
		var center := Vector2((float(wx) + 0.5) * CELL_SIZE, (float(wy_c) + 0.5) * CELL_SIZE)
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
				if _wrap_y:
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
	if _wrap_y:
		dy = mini(dy, grid_h - dy)
	var lo := mini(dx, dy)
	var hi := maxi(dx, dy)
	return COST_DIAG * lo + COST_ORTHO * (hi - lo)


func _heap_push(node: int, f: int) -> void:
	var nodes := _heap_nodes
	var f_vals := _heap_f
	nodes.append(node)
	f_vals.append(f)
	var i := nodes.size() - 1
	while i > 0:
		@warning_ignore("integer_division")
		var parent := (i - 1) >> 1
		if f_vals[i] >= f_vals[parent]:
			break
		var tn := nodes[i]
		nodes[i] = nodes[parent]
		nodes[parent] = tn
		var tf := f_vals[i]
		f_vals[i] = f_vals[parent]
		f_vals[parent] = tf
		i = parent


func _heap_pop() -> int:
	var nodes := _heap_nodes
	var f_vals := _heap_f
	var top := nodes[0]
	var last_i := nodes.size() - 1
	if last_i == 0:
		nodes.clear()
		f_vals.clear()
		return top
	nodes[0] = nodes[last_i]
	f_vals[0] = f_vals[last_i]
	nodes.pop_back()
	f_vals.pop_back()
	var i := 0
	var size := last_i
	while true:
		var left := (i << 1) + 1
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

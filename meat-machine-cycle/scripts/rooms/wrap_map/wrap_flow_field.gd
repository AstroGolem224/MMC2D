## WrapFlowField — O(1) enemy & boss wayfinding flow-field for seamless 2D Torus/Tube wrap maps.
##
## Architecture:
## - Builds a 32 px walkability grid once per biome (96x96 Torus / 96x36 Tube) with precomputed
##   flat adjacency lists (ortho + corner-safe diagonal), obstacle-adjacency flags, and per-cell
##   raw wall-rect spatial lookup for O(1) wall LOS queries.
## - Runs a double-buffered, time-sliced Dial 4-bucket sweep in _physics_process() so live
##   player movement NEVER causes multi-millisecond frame spikes (~0.35 ms/tick budget, atomic swap).
## - Boss flow field is built lazily only when a boss exists (or synchronously via rebuild_for_world_pos()).
## - Caches per-cell best-neighbor lookups per flow generation and uses fast inline grid-space LOS.
class_name WrapFlowField
extends Node

const CELL_SIZE: float = 32.0        # Exact divisor of 3072 (96) and 1152 (36)
const INV_CELL_SIZE: float = 1.0 / 32.0
const WALL_MARGIN: float = 18.0      # Clearance around solid walls so enemies never snag wall corners
const PROP_MARGIN: float = 16.0      # Clearance around plants, desks, racks, tables
const DIRECT_CLOSE_SQ: float = 24.0 * 24.0
const DIRECT_LOS_MAX_SQ: float = 384.0 * 384.0
const LOS_STEP: float = 24.0
const UPDATE_MIN_INTERVAL: float = 0.28
const SWEEP_CELL_BUDGET: int = 450   # Max popped cells per physics tick (~0.18 ms, spreads sweep smoothly)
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
var _map_w: float = 3072.0
var _map_h: float = 3072.0
var _half_w: float = 1536.0
var _half_h: float = 1536.0
var _wrap_y: bool = true

var _cell_type: PackedByteArray = PackedByteArray()
var _dist_normal: PackedInt32Array = PackedInt32Array()
var _dist_boss: PackedInt32Array = PackedInt32Array()
var _dist_normal_work: PackedInt32Array = PackedInt32Array()
var _dist_boss_work: PackedInt32Array = PackedInt32Array()

## Per-cell lazily cached steepest-descent neighbor index (-1 = uncomputed for current generation).
var _best_nbr_normal: PackedInt32Array = PackedInt32Array()
var _best_nbr_boss: PackedInt32Array = PackedInt32Array()
var flow_gen: int = 1

## Precomputed static flat adjacency lists (built once per biome in _build_grid()).
## For cell idx: [start..ortho_end) = ortho neighbors (+2), [ortho_end..start[idx+1]) = corner-safe diag (+3).
var _adj_n_start: PackedInt32Array = PackedInt32Array()
var _adj_n_ortho_end: PackedInt32Array = PackedInt32Array()
var _adj_n_nbrs: PackedInt32Array = PackedInt32Array()
var _adj_obs_n: PackedByteArray = PackedByteArray()

var _adj_b_start: PackedInt32Array = PackedInt32Array()
var _adj_b_ortho_end: PackedInt32Array = PackedInt32Array()
var _adj_b_nbrs: PackedInt32Array = PackedInt32Array()
var _adj_obs_b: PackedByteArray = PackedByteArray()

## Spatial index for raw architectural wall_rects (no margin) -> O(1) has_wall_los skip on open cells.
var _cell_has_raw_wall: PackedByteArray = PackedByteArray()
var _cell_wall_rects: Dictionary = {} # cell_idx:int -> Array[Rect2]

var _last_player_cell: Vector2i = Vector2i(-999, -999)
var _update_accum: float = UPDATE_MIN_INTERVAL
var _dirty: bool = true
var _boss_dirty: bool = false

## Double-buffered incremental sweep state (0 = idle, 1 = normal, 2 = boss).
## Single flat PackedInt32Array (4 * _bucket_stride) eliminates Variant boxing AND PackedArray CoW clones.
var _sweep_mode: int = 0
var _bucket_stride: int = 0
var _sweep_buf: PackedInt32Array = PackedInt32Array()
var _sweep_lens: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
var _sweep_cur_d: int = 0
var _sweep_head: int = 0
var _sweep_remaining: int = 0

## Dedicated flat PackedInt32Array buckets for synchronous rebuild_for_world_pos().
var _sync_buf: PackedInt32Array = PackedInt32Array()
var _sync_lens: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])


func _ready() -> void:
	add_to_group("wrap_flow_field")
	process_physics_priority = -40 # Run right after WrapWorldController (-50), before enemies (0/1)
	_sweep_lens = PackedInt32Array([0, 0, 0, 0])
	_sync_lens = PackedInt32Array([0, 0, 0, 0])


func _exit_tree() -> void:
	if active == self:
		active = null


func setup(p_player: Node2D, p_data: WrapMapData) -> void:
	_player = p_player
	map_data = p_data
	active = self
	_build_grid()
	_dirty = true
	_boss_dirty = false
	_sweep_mode = 0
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
		_dist_normal_work.clear()
		_dist_boss_work.clear()
		_best_nbr_normal.clear()
		_best_nbr_boss.clear()
		return

	_map_w = map_data.width
	_map_h = map_data.height
	_half_w = _map_w * 0.5
	_half_h = _map_h * 0.5
	_wrap_y = map_data.wrap_y

	grid_w = maxi(1, int(roundf(_map_w / CELL_SIZE)))
	grid_h = maxi(1, int(roundf(_map_h / CELL_SIZE)))
	var total := grid_w * grid_h

	_cell_type.resize(total)
	_dist_normal.resize(total)
	_dist_boss.resize(total)
	_dist_normal_work.resize(total)
	_dist_boss_work.resize(total)
	_best_nbr_normal.resize(total)
	_best_nbr_boss.resize(total)
	_dist_normal.fill(INF_DIST)
	_dist_boss.fill(INF_DIST)
	_dist_normal_work.fill(INF_DIST)
	_dist_boss_work.fill(INF_DIST)
	_best_nbr_normal.fill(-1)
	_best_nbr_boss.fill(-1)

	# Upper bound per Dial bucket: a cell can be pushed at most twice (diag then ortho).
	_bucket_stride = maxi(64, total * 2)
	var needed := _bucket_stride * 4
	if _sweep_buf.size() < needed:
		_sweep_buf.resize(needed)
		_sync_buf.resize(needed)

	_cell_type.fill(CELL_FREE)
	if not _wrap_y:
		for cy in grid_h:
			var wy := (float(cy) + 0.5) * CELL_SIZE
			if wy < WALL_MARGIN or wy > _map_h - WALL_MARGIN:
				var row_off := cy * grid_w
				for cx in grid_w:
					_cell_type[row_off + cx] = CELL_WALL

	# Rasterize non-chasm low props first (CELL_PROP), then void_chasm & walls (CELL_WALL)
	# so CELL_WALL always takes priority over CELL_PROP (exact match to _classify_point()).
	var low_rects := map_data.low_prop_rects
	var low_kinds := map_data.low_prop_kinds
	var low_kinds_sz := low_kinds.size()
	for i in low_rects.size():
		var kind := low_kinds[i] if i < low_kinds_sz else "prop"
		if kind != "void_chasm":
			_rasterize_rect(low_rects[i], PROP_MARGIN, CELL_PROP, true)
	for i in low_rects.size():
		var kind := low_kinds[i] if i < low_kinds_sz else "prop"
		if kind == "void_chasm":
			_rasterize_rect(low_rects[i], WALL_MARGIN, CELL_WALL, false)
	for r in map_data.wall_rects:
		_rasterize_rect(r, WALL_MARGIN, CELL_WALL, false)

	_build_adjacency(CELL_FREE, _adj_n_start, _adj_n_ortho_end, _adj_n_nbrs, _adj_obs_n)
	_build_adjacency(CELL_PROP, _adj_b_start, _adj_b_ortho_end, _adj_b_nbrs, _adj_obs_b)
	_build_wall_rect_grid()


## Exact half-open [pos, end) rasterization matching WrapMapData._rect_contains_wrapped().
func _rasterize_rect(r: Rect2, margin: float, cell_val: int, only_if_free: bool) -> void:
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
		if only_if_free:
			for cx_raw in range(cx_min, cx_max + 1):
				var idx := row_off + posmod(cx_raw, w)
				if _cell_type[idx] == CELL_FREE:
					_cell_type[idx] = cell_val
		else:
			for cx_raw in range(cx_min, cx_max + 1):
				_cell_type[row_off + posmod(cx_raw, w)] = cell_val


func _build_adjacency(max_type: int, out_start: PackedInt32Array, out_ortho_end: PackedInt32Array, out_nbrs: PackedInt32Array, out_obs: PackedByteArray) -> void:
	var w := grid_w
	var h := grid_h
	var total := w * h
	var wy := _wrap_y
	var ct := _cell_type

	out_start.resize(total + 1)
	out_ortho_end.resize(total)
	out_obs.resize(total)
	out_obs.fill(0)

	var nbr_tmp: Array[int] = []
	const ODX: Array[int] = [1, -1, 0, 0]
	const ODY: Array[int] = [0, 0, 1, -1]
	const DDX: Array[int] = [1, 1, -1, -1]
	const DDY: Array[int] = [1, -1, 1, -1]

	for cy in h:
		var row_off := cy * w
		for cx in w:
			var idx := row_off + cx
			out_start[idx] = nbr_tmp.size()
			if ct[idx] > max_type:
				out_ortho_end[idx] = nbr_tmp.size()
				continue

			# 4 orthogonal neighbors + adjacent-obstacle flag
			var has_obs := 0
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
				if ct[n_idx] <= max_type:
					nbr_tmp.append(n_idx)
				else:
					has_obs = 1
			out_obs[idx] = has_obs
			out_ortho_end[idx] = nbr_tmp.size()

			# 4 diagonal neighbors with strict orthogonal corner guard baked in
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
				if ct[n_idx] > max_type:
					continue
				if ct[row_off + nx] > max_type or ct[ny * w + cx] > max_type:
					continue
				nbr_tmp.append(n_idx)

	out_start[total] = nbr_tmp.size()
	out_nbrs.resize(nbr_tmp.size())
	for k in nbr_tmp.size():
		out_nbrs[k] = nbr_tmp[k]


func _build_wall_rect_grid() -> void:
	var total := grid_w * grid_h
	_cell_has_raw_wall.resize(total)
	_cell_has_raw_wall.fill(0)
	_cell_wall_rects.clear()
	if map_data == null or map_data.wall_rects.is_empty():
		return

	for r in map_data.wall_rects:
		var x0 := int(floorf(r.position.x * INV_CELL_SIZE))
		var x1 := int(floorf(r.end.x * INV_CELL_SIZE))
		var y0 := int(floorf(r.position.y * INV_CELL_SIZE))
		var y1 := int(floorf(r.end.y * INV_CELL_SIZE))
		for cy_raw in range(y0, y1 + 1):
			var cy: int
			if _wrap_y:
				cy = posmod(cy_raw, grid_h)
			else:
				if cy_raw < 0 or cy_raw >= grid_h:
					continue
				cy = cy_raw
			var row_off := cy * grid_w
			for cx_raw in range(x0, x1 + 1):
				var cx := posmod(cx_raw, grid_w)
				var idx := row_off + cx
				_cell_has_raw_wall[idx] = 1
				var bucket = _cell_wall_rects.get(idx)
				if bucket == null:
					_cell_wall_rects[idx] = [r]
				else:
					(bucket as Array).append(r)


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
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	if not _is_player_alive(_player):
		var next_player := _find_target_player()
		if is_instance_valid(next_player):
			if next_player != _player:
				_player = next_player
				_dirty = true
				_boss_dirty = true
		elif not is_instance_valid(_player):
			return

	_update_accum += delta

	# Advance active double-buffered incremental sweep within per-tick CPU budget.
	if _sweep_mode != 0:
		_step_incremental_sweep(SWEEP_CELL_BUDGET)
		return

	# Lazily start boss sweep only if a boss actually exists in the arena.
	if _boss_dirty and _has_active_boss():
		_begin_incremental_sweep(2, _last_player_cell)
		_step_incremental_sweep(SWEEP_CELL_BUDGET)
		return

	var ppos := _player.global_position
	if not is_finite(ppos.x) or not is_finite(ppos.y):
		return
	var pcell := world_to_cell(ppos)
	if _dirty:
		_last_player_cell = pcell
		_update_accum = 0.0
		_dirty = false
		_boss_dirty = true
		_begin_incremental_sweep(1, pcell)
		_step_incremental_sweep(SWEEP_CELL_BUDGET)
	elif _update_accum >= UPDATE_MIN_INTERVAL and pcell != _last_player_cell:
		var dx := absi(pcell.x - _last_player_cell.x)
		dx = mini(dx, grid_w - dx)
		var dy := absi(pcell.y - _last_player_cell.y)
		if _wrap_y:
			dy = mini(dy, grid_h - dy)
		if maxi(dx, dy) >= 2:
			_last_player_cell = pcell
			_update_accum = 0.0
			_boss_dirty = true
			_begin_incremental_sweep(1, pcell)
			_step_incremental_sweep(SWEEP_CELL_BUDGET)


func _has_active_boss() -> bool:
	var tree := get_tree()
	return tree != null and tree.get_node_count_in_group(&"boss") > 0


static func _is_player_alive(p: Variant) -> bool:
	if not is_instance_valid(p) or not (p is Node2D):
		return false
	var pnode := p as Node
	if pnode.is_queued_for_deletion():
		return false
	if pnode is CharacterController:
		var cc := pnode as CharacterController
		return not (is_instance_valid(cc.health_component) and cc.health_component.is_dead)
	if pnode.get("is_downed") == true:
		return false
	var hc := pnode.get_node_or_null("HealthComponent")
	if is_instance_valid(hc) and hc.get("is_dead") == true:
		return false
	return true


func _find_target_player() -> Node2D:
	var fallback: Node2D = null
	if PlayerQueryCache:
		var p := PlayerQueryCache.get_player()
		if _is_player_alive(p):
			return p
		if is_instance_valid(p):
			fallback = p
	var tree := get_tree()
	if tree == null:
		return fallback
	var players := tree.get_nodes_in_group("player")
	for cand in players:
		if _is_player_alive(cand):
			return cand as Node2D
		if fallback == null and is_instance_valid(cand) and cand is Node2D:
			fallback = cand as Node2D
	return fallback


## Synchronous full rebuild of both normal & boss distance fields (used by setup() and unit tests).
func rebuild_for_world_pos(target_world_pos: Vector2) -> void:
	if map_data == null or grid_w <= 0 or grid_h <= 0:
		return
	if not is_finite(target_world_pos.x) or not is_finite(target_world_pos.y):
		return
	_sweep_mode = 0
	var raw_cell := world_to_cell(target_world_pos)
	_last_player_cell = raw_cell
	_update_accum = 0.0
	_dirty = false
	_boss_dirty = false

	var start_normal := _nearest_cell_of_max_type(raw_cell, CELL_FREE)
	if start_normal.x >= 0:
		_run_dial_sweep_full(start_normal.y * grid_w + start_normal.x, _adj_n_start, _adj_n_ortho_end, _adj_n_nbrs, _dist_normal)
	else:
		_dist_normal.fill(INF_DIST)
	_best_nbr_normal.fill(-1)

	var start_boss := _nearest_cell_of_max_type(raw_cell, CELL_PROP)
	if start_boss.x >= 0:
		_run_dial_sweep_full(start_boss.y * grid_w + start_boss.x, _adj_b_start, _adj_b_ortho_end, _adj_b_nbrs, _dist_boss)
	else:
		_dist_boss.fill(INF_DIST)
	_best_nbr_boss.fill(-1)
	flow_gen += 1


func _begin_incremental_sweep(mode: int, raw_cell: Vector2i) -> void:
	var max_type := CELL_FREE if mode == 1 else CELL_PROP
	var start := _nearest_cell_of_max_type(raw_cell, max_type)
	var work_dist := _dist_normal_work if mode == 1 else _dist_boss_work
	work_dist.fill(INF_DIST)
	_sweep_lens[0] = 0
	_sweep_lens[1] = 0
	_sweep_lens[2] = 0
	_sweep_lens[3] = 0

	if start.x < 0:
		if mode == 1:
			var tmp := _dist_normal
			_dist_normal = _dist_normal_work
			_dist_normal_work = tmp
			_best_nbr_normal.fill(-1)
		else:
			var tmp_b := _dist_boss
			_dist_boss = _dist_boss_work
			_dist_boss_work = tmp_b
			_best_nbr_boss.fill(-1)
			_boss_dirty = false
		flow_gen += 1
		_sweep_mode = 0
		return

	var start_idx := start.y * grid_w + start.x
	work_dist[start_idx] = 0
	_sweep_buf[0] = start_idx
	_sweep_lens[0] = 1
	_sweep_cur_d = 0
	_sweep_head = 0
	_sweep_remaining = 1
	_sweep_mode = mode


func _step_incremental_sweep(budget: int) -> void:
	var mode := _sweep_mode
	if mode == 0:
		return

	var out_dist := _dist_normal_work if mode == 1 else _dist_boss_work
	var adj_start := _adj_n_start if mode == 1 else _adj_b_start
	var adj_ortho_end := _adj_n_ortho_end if mode == 1 else _adj_b_ortho_end
	var adj_nbrs := _adj_n_nbrs if mode == 1 else _adj_b_nbrs

	var buf := _sweep_buf
	var lens := _sweep_lens
	var stride := _bucket_stride
	var cur_d := _sweep_cur_d
	var head := _sweep_head
	var remaining := _sweep_remaining
	var processed := 0

	while remaining > 0 and processed < budget:
		var slot := cur_d & 3
		var b_size: int = lens[slot]
		if head >= b_size:
			lens[slot] = 0
			head = 0
			cur_d += 1
			continue

		var base_cur := slot * stride
		var nd_o := cur_d + COST_ORTHO
		var nd_d := cur_d + COST_DIAG
		var slot_o := nd_o & 3
		var slot_d := nd_d & 3
		var base_o := slot_o * stride
		var base_d := slot_d * stride
		var bo_len: int = lens[slot_o]
		var bd_len: int = lens[slot_d]

		while head < b_size and processed < budget:
			var idx: int = buf[base_cur + head]
			head += 1
			remaining -= 1
			if out_dist[idx] != cur_d:
				continue
			processed += 1

			var s: int = adj_start[idx]
			var m: int = adj_ortho_end[idx]
			var e: int = adj_start[idx + 1]
			var k := s
			while k < m:
				var n_idx: int = adj_nbrs[k]
				if nd_o < out_dist[n_idx]:
					out_dist[n_idx] = nd_o
					buf[base_o + bo_len] = n_idx
					bo_len += 1
					remaining += 1
				k += 1
			while k < e:
				var n_idx: int = adj_nbrs[k]
				if nd_d < out_dist[n_idx]:
					out_dist[n_idx] = nd_d
					buf[base_d + bd_len] = n_idx
					bd_len += 1
					remaining += 1
				k += 1

		lens[slot_o] = bo_len
		lens[slot_d] = bd_len

		if head >= b_size:
			lens[slot] = 0
			head = 0
			cur_d += 1

	_sweep_cur_d = cur_d
	_sweep_head = head
	_sweep_remaining = remaining

	if remaining <= 0:
		# Atomic buffer swap — readers always see a complete, consistent distance field.
		if mode == 1:
			var tmp := _dist_normal
			_dist_normal = _dist_normal_work
			_dist_normal_work = tmp
			_best_nbr_normal.fill(-1)
		else:
			var tmp_b := _dist_boss
			_dist_boss = _dist_boss_work
			_dist_boss_work = tmp_b
			_best_nbr_boss.fill(-1)
			_boss_dirty = false
		flow_gen += 1
		_sweep_mode = 0


func world_to_cell(pos: Vector2) -> Vector2i:
	if grid_w <= 0 or grid_h <= 0 or not is_finite(pos.x) or not is_finite(pos.y):
		return Vector2i.ZERO
	var px := pos.x
	if px < 0.0 or px >= _map_w:
		px = fposmod(px, _map_w)
	var cx := int(px * INV_CELL_SIZE)
	if cx >= grid_w:
		cx = grid_w - 1
	elif cx < 0:
		cx = 0

	var py := pos.y
	var cy: int
	if _wrap_y:
		if py < 0.0 or py >= _map_h:
			py = fposmod(py, _map_h)
		cy = int(py * INV_CELL_SIZE)
		if cy >= grid_h:
			cy = grid_h - 1
		elif cy < 0:
			cy = 0
	else:
		cy = clampi(int(floorf(py * INV_CELL_SIZE)), 0, grid_h - 1)
	return Vector2i(cx, cy)


func cell_to_world(cx: int, cy: int) -> Vector2:
	return Vector2((float(cx) + 0.5) * CELL_SIZE, (float(cy) + 0.5) * CELL_SIZE)


func _inline_shortest_delta(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return Vector2.ZERO
	var dx := to_pos.x - from_pos.x
	if dx > _half_w:
		dx -= _map_w
		if dx > _half_w or dx < -_half_w:
			dx = fposmod(to_pos.x - from_pos.x + _half_w, _map_w) - _half_w
	elif dx < -_half_w:
		dx += _map_w
		if dx > _half_w or dx < -_half_w:
			dx = fposmod(to_pos.x - from_pos.x + _half_w, _map_w) - _half_w

	var dy := to_pos.y - from_pos.y
	if _wrap_y:
		if dy > _half_h:
			dy -= _map_h
			if dy > _half_h or dy < -_half_h:
				dy = fposmod(to_pos.y - from_pos.y + _half_h, _map_h) - _half_h
		elif dy < -_half_h:
			dy += _map_h
			if dy > _half_h or dy < -_half_h:
				dy = fposmod(to_pos.y - from_pos.y + _half_h, _map_h) - _half_h
	return Vector2(dx, dy)


## Quick O(1) check used by separation steering so enemies are never nudged into walls/props.
func is_pos_clear(world_pos: Vector2, is_boss: bool = false) -> bool:
	if map_data == null or grid_w <= 0:
		return true
	if not is_finite(world_pos.x) or not is_finite(world_pos.y):
		return false
	var px := world_pos.x
	if px < 0.0 or px >= _map_w:
		px = fposmod(px, _map_w)
	var cx := int(px * INV_CELL_SIZE)
	if cx >= grid_w:
		cx = grid_w - 1
	var py := world_pos.y
	var cy: int
	if _wrap_y:
		if py < 0.0 or py >= _map_h:
			py = fposmod(py, _map_h)
		cy = int(py * INV_CELL_SIZE)
		if cy >= grid_h:
			cy = grid_h - 1
	else:
		cy = clampi(int(floorf(py * INV_CELL_SIZE)), 0, grid_h - 1)
	var max_type := CELL_PROP if is_boss else CELL_FREE
	return _cell_type[cy * grid_w + cx] <= max_type


## Fast O(1) 4-corner walkability check used by EnemyBase.move_with_fast_path() to bypass
## CharacterBody2D.move_and_slide() BVH scans in open floor space away from walls & static props.
func is_radius_clear(world_pos: Vector2, pad: float = 12.0) -> bool:
	if map_data == null or grid_w <= 0:
		return false
	if not is_finite(world_pos.x) or not is_finite(world_pos.y):
		return false
	var px := world_pos.x
	var py := world_pos.y
	var w := grid_w
	var h := grid_h
	var mw := _map_w
	var mh := _map_h
	var inv := INV_CELL_SIZE
	var wy := _wrap_y
	var ct := _cell_type
	# Check min/max X and Y corners (at most 4 cells; pad is smaller than CELL_SIZE=32).
	var x0 := px - pad
	if x0 < 0.0: x0 += mw
	elif x0 >= mw: x0 -= mw
	var x1 := px + pad
	if x1 < 0.0: x1 += mw
	elif x1 >= mw: x1 -= mw
	var cx0 := int(x0 * inv)
	var cx1 := int(x1 * inv)
	if cx0 < 0 or cx0 >= w or cx1 < 0 or cx1 >= w:
		return false
	var y0 := py - pad
	var y1 := py + pad
	var cy0: int
	var cy1: int
	if wy:
		if y0 < 0.0: y0 += mh
		elif y0 >= mh: y0 -= mh
		if y1 < 0.0: y1 += mh
		elif y1 >= mh: y1 -= mh
		cy0 = int(y0 * inv)
		cy1 = int(y1 * inv)
		if cy0 < 0 or cy0 >= h or cy1 < 0 or cy1 >= h:
			return false
	else:
		if y0 < 0.0 or y1 >= mh:
			return false
		cy0 = int(y0 * inv)
		cy1 = int(y1 * inv)
		if cy0 < 0 or cy0 >= h or cy1 < 0 or cy1 >= h:
			return false
	var r0 := cy0 * w
	var r1 := cy1 * w
	return ct[r0 + cx0] == CELL_FREE and ct[r0 + cx1] == CELL_FREE \
		and ct[r1 + cx0] == CELL_FREE and ct[r1 + cx1] == CELL_FREE


## Fast inline grid raymarch along shortest wrap delta to detect unobstructed direct pursuit.
## Zero world_to_cell / fposmod calls inside the stepping loop.
func has_grid_los(from_pos: Vector2, to_pos: Vector2, max_type: int = CELL_FREE) -> bool:
	if map_data == null or grid_w <= 0:
		return true
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return false
	var delta := _inline_shortest_delta(from_pos, to_pos)
	var dist_sq := delta.x * delta.x + delta.y * delta.y
	if dist_sq <= 256.0: # <= CELL_SIZE * 0.5
		return true
	var dist := sqrt(dist_sq)
	var steps := maxi(2, int(ceilf(dist / LOS_STEP)))
	var inv_steps := 1.0 / float(steps)

	var w := grid_w
	var h := grid_h
	var wy := _wrap_y
	var ct := _cell_type

	# Start in wrapped cell-space floats once, then step linearly with cheap single wrap checks.
	var fx := from_pos.x
	if fx < 0.0 or fx >= _map_w:
		fx = fposmod(fx, _map_w)
	var fy := from_pos.y
	if wy and (fy < 0.0 or fy >= _map_h):
		fy = fposmod(fy, _map_h)

	var gx := fx * INV_CELL_SIZE
	var gy := fy * INV_CELL_SIZE
	var step_gx := (delta.x * inv_steps) * INV_CELL_SIZE
	var step_gy := (delta.y * inv_steps) * INV_CELL_SIZE
	var wf := float(w)
	var hf := float(h)

	var prev_cx := -1
	var prev_cy := -1
	for i in range(1, steps):
		gx += step_gx
		if gx < 0.0:
			gx += wf
		elif gx >= wf:
			gx -= wf
		gy += step_gy
		if wy:
			if gy < 0.0:
				gy += hf
			elif gy >= hf:
				gy -= hf

		var cx := int(gx)
		if cx >= w:
			cx = w - 1
		elif cx < 0:
			cx = 0
		var cy: int
		if wy:
			cy = int(gy)
			if cy >= h:
				cy = h - 1
			elif cy < 0:
				cy = 0
		else:
			cy = clampi(int(floorf(gy)), 0, h - 1)

		if cx == prev_cx and cy == prev_cy:
			continue

		if ct[cy * w + cx] > max_type:
			return false
		# Diagonal corner guard along ray
		if prev_cx >= 0 and cx != prev_cx and cy != prev_cy:
			if ct[prev_cy * w + cx] > max_type or ct[cy * w + prev_cx] > max_type:
				return false
		prev_cx = cx
		prev_cy = cy
	return true


## Checks whether a direct line between two points is unobstructed by solid architectural walls
## (low props do NOT block projectiles, so only raw wall_rects are tested via spatial cell grid).
func has_wall_los(from_pos: Vector2, to_pos: Vector2) -> bool:
	if map_data == null or map_data.wall_rects.is_empty():
		return true
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return false
	var delta := _inline_shortest_delta(from_pos, to_pos)
	var dist_sq := delta.x * delta.x + delta.y * delta.y
	if dist_sq <= 144.0:
		return true
	var dist := sqrt(dist_sq)
	var steps := maxi(2, int(ceilf(dist / 24.0)))
	var inv_steps := 1.0 / float(steps)

	var fx := from_pos.x
	if fx < 0.0 or fx >= _map_w:
		fx = fposmod(fx, _map_w)
	var fy := from_pos.y
	if _wrap_y and (fy < 0.0 or fy >= _map_h):
		fy = fposmod(fy, _map_h)
	var sx := delta.x * inv_steps
	var sy := delta.y * inv_steps
	var w := grid_w
	var h := grid_h
	var has_raw := _cell_has_raw_wall

	for i in range(1, steps):
		fx += sx
		if fx < 0.0:
			fx += _map_w
		elif fx >= _map_w:
			fx -= _map_w
		fy += sy
		if _wrap_y:
			if fy < 0.0:
				fy += _map_h
			elif fy >= _map_h:
				fy -= _map_h

		var cx := int(fx * INV_CELL_SIZE)
		if cx >= w:
			cx = w - 1
		elif cx < 0:
			cx = 0
		var cy := int(fy * INV_CELL_SIZE) if _wrap_y else clampi(int(floorf(fy * INV_CELL_SIZE)), 0, h - 1)
		if cy >= h:
			cy = h - 1
		elif cy < 0:
			cy = 0

		var c_idx := cy * w + cx
		if has_raw[c_idx] == 0:
			continue
		var p := Vector2(fx, fy)
		var rects: Array = _cell_wall_rects[c_idx]
		for r: Rect2 in rects:
			if r.has_point(p):
				return false
	return true


## O(1) steering direction from `from_pos` toward `to_pos`, routing smoothly around walls & props.
func sample_direction(from_pos: Vector2, to_pos: Vector2, is_boss: bool = false) -> Vector2:
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return Vector2.ZERO
	if map_data == null or grid_w <= 0:
		return from_pos.direction_to(to_pos)

	var direct := _inline_shortest_delta(from_pos, to_pos)
	var d2 := direct.x * direct.x + direct.y * direct.y
	if d2 < 0.0001:
		return Vector2.ZERO
	if d2 <= DIRECT_CLOSE_SQ and has_wall_los(from_pos, to_pos):
		return direct / sqrt(d2)

	var max_type := CELL_PROP if is_boss else CELL_FREE
	# Open-ground fast path: unobstructed straight line directly to player.
	if d2 <= DIRECT_LOS_MAX_SQ and has_grid_los(from_pos, to_pos, max_type):
		return direct / sqrt(d2)

	# Unit-test / off-tree path: ensure flow field matches target immediately.
	if not is_inside_tree():
		var target_cell := world_to_cell(to_pos)
		if _dirty or target_cell != _last_player_cell:
			rebuild_for_world_pos(to_pos)
	elif is_boss and _boss_dirty and _sweep_mode == 0:
		_begin_incremental_sweep(2, _last_player_cell)

	var dist_arr := _dist_boss if is_boss else _dist_normal
	var start := world_to_cell(from_pos)
	var start_idx := start.y * grid_w + start.x

	# Escape path: enemy was pushed into a tight margin/blocked cell -> pull out to best reachable neighbor!
	if _cell_type[start_idx] > max_type or dist_arr[start_idx] >= INF_DIST:
		var esc := _find_escape_cell(start, dist_arr, max_type)
		if esc.x >= 0:
			var wp_esc := cell_to_world(esc.x, esc.y)
			var d_esc := _inline_shortest_delta(from_pos, wp_esc)
			var d_esc_sq := d_esc.x * d_esc.x + d_esc.y * d_esc.y
			if d_esc_sq > 1.0:
				return d_esc / sqrt(d_esc_sq)
		return direct / sqrt(d2)

	# 1-step & 2-step cached steepest descent along octile integration field for smooth corner rounding.
	var adj_start := _adj_b_start if is_boss else _adj_n_start
	var adj_nbrs := _adj_b_nbrs if is_boss else _adj_n_nbrs
	var adj_obs := _adj_obs_b if is_boss else _adj_obs_n
	var nbr_cache := _best_nbr_boss if is_boss else _best_nbr_normal

	var s1_idx := _best_neighbor_idx(start_idx, dist_arr, adj_start, adj_nbrs, adj_obs, nbr_cache)
	if s1_idx == start_idx:
		return direct / sqrt(d2)
	var s2_idx := _best_neighbor_idx(s1_idx, dist_arr, adj_start, adj_nbrs, adj_obs, nbr_cache)

	@warning_ignore("integer_division")
	var s1_x := s1_idx % grid_w
	@warning_ignore("integer_division")
	var s1_y := s1_idx / grid_w
	var wp := cell_to_world(s1_x, s1_y)
	if s2_idx != s1_idx:
		@warning_ignore("integer_division")
		var s2_x := s2_idx % grid_w
		@warning_ignore("integer_division")
		var s2_y := s2_idx / grid_w
		var wp2 := cell_to_world(s2_x, s2_y)
		var d1x := s1_x - start.x
		var d1y := s1_y - start.y
		var d2x := s2_x - s1_x
		var d2y := s2_y - s1_y
		if (not is_boss) and d1x == d2x and d1y == d2y and absi(d1x) <= 1 and absi(d1y) <= 1:
			wp = wp2
		elif has_grid_los(from_pos, wp2, max_type):
			wp = wp2

	var step_delta := _inline_shortest_delta(from_pos, wp)
	var sd2 := step_delta.x * step_delta.x + step_delta.y * step_delta.y
	if sd2 > 1.0:
		return step_delta / sqrt(sd2)
	return direct / sqrt(d2)


func _best_neighbor_idx(
	cell_idx: int,
	dist_arr: PackedInt32Array,
	adj_start: PackedInt32Array,
	adj_nbrs: PackedInt32Array,
	adj_obs: PackedByteArray,
	cache: PackedInt32Array
) -> int:
	var cached: int = cache[cell_idx]
	if cached >= 0:
		return cached

	var best_idx := cell_idx
	var best_score := dist_arr[cell_idx] * 10
	var s := adj_start[cell_idx]
	var e := adj_start[cell_idx + 1]
	var k := s
	while k < e:
		var n_idx: int = adj_nbrs[k]
		var nd: int = dist_arr[n_idx]
		if nd < INF_DIST:
			var score := nd * 10 + (2 if adj_obs[n_idx] != 0 else 0)
			if score < best_score:
				best_score = score
				best_idx = n_idx
		k += 1

	cache[cell_idx] = best_idx
	return best_idx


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
				if _wrap_y:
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
				if _wrap_y:
					ny = posmod(ny, grid_h)
				elif ny < 0 or ny >= grid_h:
					continue
				if _cell_type[ny * grid_w + nx] <= max_type:
					return Vector2i(nx, ny)
	return Vector2i(-1, -1)


## Synchronous flat-adjacency Dial's 4-bucket sweep (cost 2 ortho, cost 3 diag) — exact octile distances in O(V).
func _run_dial_sweep_full(
	start_idx: int,
	adj_start: PackedInt32Array,
	adj_ortho_end: PackedInt32Array,
	adj_nbrs: PackedInt32Array,
	out_dist: PackedInt32Array
) -> void:
	out_dist.fill(INF_DIST)
	var buf := _sync_buf
	var lens := _sync_lens
	var stride := _bucket_stride
	lens[0] = 0
	lens[1] = 0
	lens[2] = 0
	lens[3] = 0

	out_dist[start_idx] = 0
	buf[0] = start_idx
	lens[0] = 1

	var remaining := 1
	var cur_d := 0

	while remaining > 0:
		var slot := cur_d & 3
		var b_size: int = lens[slot]
		if b_size == 0:
			cur_d += 1
			continue

		var base_cur := slot * stride
		var nd_o := cur_d + COST_ORTHO
		var nd_d := cur_d + COST_DIAG
		var slot_o := nd_o & 3
		var slot_d := nd_d & 3
		var base_o := slot_o * stride
		var base_d := slot_d * stride
		var bo_len: int = lens[slot_o]
		var bd_len: int = lens[slot_d]
		var head := 0

		while head < b_size:
			var idx: int = buf[base_cur + head]
			head += 1
			remaining -= 1
			if out_dist[idx] != cur_d:
				continue

			var s: int = adj_start[idx]
			var m: int = adj_ortho_end[idx]
			var e: int = adj_start[idx + 1]
			var k := s
			while k < m:
				var n_idx: int = adj_nbrs[k]
				if nd_o < out_dist[n_idx]:
					out_dist[n_idx] = nd_o
					buf[base_o + bo_len] = n_idx
					bo_len += 1
					remaining += 1
				k += 1
			while k < e:
				var n_idx: int = adj_nbrs[k]
				if nd_d < out_dist[n_idx]:
					out_dist[n_idx] = nd_d
					buf[base_d + bd_len] = n_idx
					bd_len += 1
					remaining += 1
				k += 1

		lens[slot_o] = bo_len
		lens[slot_d] = bd_len
		lens[slot] = 0
		cur_d += 1

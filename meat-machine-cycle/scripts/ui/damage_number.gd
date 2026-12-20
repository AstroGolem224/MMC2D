## Floating Damage Number — spawnt an Position, schwebt hoch, faded aus.
## Crit-Hits sind groeßer und orange. Normale Hits weiß.
## Batched Single-Canvas Renderer: 1 Node2D pro Szene rendert alle aktiven Zahlen
## in 4 font-/outline-sortierten Passes (normal outline -> normal fill -> bold outline -> bold fill),
## statt pro Zahl Font-/Outline-Atlanten zu wechseln (~121 -> ~4 Draw-Calls im Peak).

class_name DamageNumber
extends Node2D

const FLOAT_SPEED: float = 60.0
const DURATION: float = 0.8
const SPREAD_X: float = 15.0
const SPREAD_Y: float = 10.0
const CUSTOM_FONT_SIZE: int = 26
const GLITCH_JITTER_PX: float = 5.0
const _POOL_MAX: int = 40
const _MAX_ACTIVE: int = 96
const _CULL_MARGIN: float = 64.0
const _REDRAW_INTERVAL: float = 1.0 / 120.0

const _COL_NORMAL := Color(1.0, 1.0, 1.0, 0.95)
const _COL_CRIT := Color(1.0, 0.55, 0.0, 1.0)
const _COL_OUTLINE := Color(0.0, 0.0, 0.0, 0.8)
const _COL_OUTLINE_CUSTOM := Color(0.0, 0.0, 0.0, 0.9)

static var _pool: Array[DamageNumber] = []
static var _active_overlay: DamageNumber = null
static var _BOLD_FONT: Font = preload("res://assets/fonts/orbitron_bold.woff2")
static var _str_size_cache: Dictionary = {}

var _count: int = 0
var _redraw_accum: float = 0.0
var _pos: PackedVector2Array = PackedVector2Array()
var _text: PackedStringArray = PackedStringArray()
var _color: PackedColorArray = PackedColorArray()
var _outline_color: PackedColorArray = PackedColorArray()
var _font_size: PackedInt32Array = PackedInt32Array()
var _outline_size: PackedInt32Array = PackedInt32Array()
var _use_bold: PackedByteArray = PackedByteArray()
var _jitter: PackedByteArray = PackedByteArray()
var _timer: PackedFloat32Array = PackedFloat32Array()
var _pop_from: PackedFloat32Array = PackedFloat32Array()
var _pop_to: PackedFloat32Array = PackedFloat32Array()
var _pop_dur: PackedFloat32Array = PackedFloat32Array()
var _half_w: PackedFloat32Array = PackedFloat32Array()
var _ascent_half: PackedFloat32Array = PackedFloat32Array()

# Reusable draw-pass scratch buffers (zero per-frame allocations)
var _norm_idx: PackedInt32Array = PackedInt32Array()
var _bold_idx: PackedInt32Array = PackedInt32Array()
var _draw_pos: PackedVector2Array = PackedVector2Array()
var _draw_scale: PackedFloat32Array = PackedFloat32Array()
var _draw_alpha: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	name = "DamageNumberOverlay"
	add_to_group("wrap_map_container")
	add_to_group("wrap_shift_listener")
	z_as_relative = false
	z_index = 4096
	set_process(false)


func on_wrap_world_shift(shift: Vector2) -> void:
	if _count <= 0:
		return
	for i in _count:
		_pos[i] += shift
	queue_redraw()


func _exit_tree() -> void:
	_count = 0
	if _active_overlay == self:
		_active_overlay = null


static func spawn(parent: Node, pos: Vector2, amount: float, is_crit: bool = false) -> void:
	if SettingsManager and not SettingsManager.get_show_damage_numbers():
		return
	if not is_finite(amount) or not is_finite(pos.x) or not is_finite(pos.y):
		return
	if not is_instance_valid(parent):
		return
	var instance := _acquire()
	if instance.get_parent() != parent:
		if instance.get_parent() != null:
			instance.get_parent().remove_child(instance)
		parent.add_child(instance)
	var spawn_pos := pos + Vector2(randf_range(-SPREAD_X, SPREAD_X), randf_range(-SPREAD_Y, SPREAD_Y))
	var txt := (str(roundi(amount)) + "!") if is_crit else str(roundi(amount))
	instance._push_entry(
		spawn_pos,
		txt,
		_COL_CRIT if is_crit else _COL_NORMAL,
		_COL_OUTLINE,
		22 if is_crit else 14,
		2,
		is_crit,
		false,
		0.5,
		1.0,
		0.1
	)


static func spawn_custom(parent: Node, pos: Vector2, text: String, color: Color,
		target_scale: float = 1.0, glitch_jitter: bool = false) -> void:
	if SettingsManager and not SettingsManager.get_show_damage_numbers():
		return
	if not is_finite(pos.x) or not is_finite(pos.y):
		return
	if not is_instance_valid(parent):
		return
	var safe_scale := clampf(target_scale, 0.2, 4.0) if is_finite(target_scale) else 1.0
	var instance := _acquire()
	if instance.get_parent() != parent:
		if instance.get_parent() != null:
			instance.get_parent().remove_child(instance)
		parent.add_child(instance)
	var spawn_pos := pos + Vector2(randf_range(-SPREAD_X, SPREAD_X), randf_range(-SPREAD_Y, SPREAD_Y))
	instance._push_entry(
		spawn_pos,
		text,
		color,
		_COL_OUTLINE_CUSTOM,
		CUSTOM_FONT_SIZE,
		4,
		true,
		glitch_jitter,
		0.35,
		safe_scale,
		0.16
	)


static func _acquire() -> DamageNumber:
	if is_instance_valid(_active_overlay) and not _active_overlay.is_queued_for_deletion():
		_active_overlay.visible = true
		return _active_overlay
	while not _pool.is_empty():
		var raw: Variant = _pool.pop_back()
		if is_instance_valid(raw) and raw is DamageNumber:
			var n := raw as DamageNumber
			if not n.is_queued_for_deletion():
				n.visible = true
				_active_overlay = n
				return n
	var ov := DamageNumber.new()
	_active_overlay = ov
	return ov


func _ensure_buffers() -> void:
	if _pos.size() >= _MAX_ACTIVE:
		return
	_pos.resize(_MAX_ACTIVE)
	_text.resize(_MAX_ACTIVE)
	_color.resize(_MAX_ACTIVE)
	_outline_color.resize(_MAX_ACTIVE)
	_font_size.resize(_MAX_ACTIVE)
	_outline_size.resize(_MAX_ACTIVE)
	_use_bold.resize(_MAX_ACTIVE)
	_jitter.resize(_MAX_ACTIVE)
	_timer.resize(_MAX_ACTIVE)
	_pop_from.resize(_MAX_ACTIVE)
	_pop_to.resize(_MAX_ACTIVE)
	_pop_dur.resize(_MAX_ACTIVE)
	_half_w.resize(_MAX_ACTIVE)
	_ascent_half.resize(_MAX_ACTIVE)
	_norm_idx.resize(_MAX_ACTIVE)
	_bold_idx.resize(_MAX_ACTIVE)
	_draw_pos.resize(_MAX_ACTIVE)
	_draw_scale.resize(_MAX_ACTIVE)
	_draw_alpha.resize(_MAX_ACTIVE)


func _push_entry(
	p: Vector2,
	txt: String,
	col: Color,
	ocol: Color,
	fsize: int,
	osize: int,
	bold: bool,
	jit: bool,
	p_from: float,
	p_to: float,
	p_dur: float
) -> void:
	_ensure_buffers()
	var slot: int
	if _count < _MAX_ACTIVE:
		slot = _count
		_count += 1
	else:
		slot = 0
		var max_t := _timer[0]
		for i in range(1, _MAX_ACTIVE):
			if _timer[i] > max_t:
				max_t = _timer[i]
				slot = i
	var skey := "%s|%d|%d" % [txt, fsize, 1 if bold else 0]
	var metrics: Vector2
	if _str_size_cache.has(skey):
		metrics = _str_size_cache[skey]
	else:
		var font: Font = _BOLD_FONT if bold else ThemeDB.fallback_font
		var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		metrics = Vector2(sz.x * 0.5, font.get_ascent(fsize) * 0.35)
		if _str_size_cache.size() < 512:
			_str_size_cache[skey] = metrics
	_pos[slot] = p
	_text[slot] = txt
	_color[slot] = col
	_outline_color[slot] = ocol
	_font_size[slot] = fsize
	_outline_size[slot] = osize
	_use_bold[slot] = 1 if bold else 0
	_jitter[slot] = 1 if jit else 0
	_timer[slot] = 0.0
	_pop_from[slot] = p_from
	_pop_to[slot] = p_to
	_pop_dur[slot] = p_dur
	_half_w[slot] = metrics.x
	_ascent_half[slot] = metrics.y
	if not is_processing():
		set_process(true)
		_redraw_accum = _REDRAW_INTERVAL


func _process(delta: float) -> void:
	if _count <= 0:
		set_process(false)
		queue_redraw()
		return
	var dy := FLOAT_SPEED * delta
	var i := 0
	while i < _count:
		var t := _timer[i] + delta
		if t >= DURATION:
			_count -= 1
			if i != _count:
				_pos[i] = _pos[_count]
				_text[i] = _text[_count]
				_color[i] = _color[_count]
				_outline_color[i] = _outline_color[_count]
				_font_size[i] = _font_size[_count]
				_outline_size[i] = _outline_size[_count]
				_use_bold[i] = _use_bold[_count]
				_jitter[i] = _jitter[_count]
				_timer[i] = _timer[_count]
				_pop_from[i] = _pop_from[_count]
				_pop_to[i] = _pop_to[_count]
				_pop_dur[i] = _pop_dur[_count]
				_half_w[i] = _half_w[_count]
				_ascent_half[i] = _ascent_half[_count]
			continue
		_timer[i] = t
		var p := _pos[i]
		p.y -= dy
		_pos[i] = p
		i += 1
	if _count <= 0:
		set_process(false)
		queue_redraw()
		return
	_redraw_accum += delta
	if _redraw_accum >= _REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	if _count <= 0:
		return
	var has_cull := false
	var min_x := -INF
	var max_x := INF
	var min_y := -INF
	var max_y := INF
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_2d()
		if cam != null:
			var vp_sz := vp.get_visible_rect().size
			var hw := (vp_sz.x * 0.5) / maxf(0.1, cam.zoom.x) + _CULL_MARGIN
			var hh := (vp_sz.y * 0.5) / maxf(0.1, cam.zoom.y) + _CULL_MARGIN
			var c := cam.get_screen_center_position()
			min_x = c.x - hw
			max_x = c.x + hw
			min_y = c.y - hh
			max_y = c.y + hh
			has_cull = true

	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var n_norm := 0
	var n_bold := 0
	for i in _count:
		var p := _pos[i]
		if has_cull and (p.x < min_x or p.x > max_x or p.y < min_y or p.y > max_y):
			continue
		var t := _timer[i]
		var alpha := clampf(1.0 - t / DURATION, 0.0, 1.0)
		if alpha <= 0.01:
			continue
		var p_dur := _pop_dur[i]
		var sc: float
		if t < p_dur:
			var u := t / p_dur
			var um := u - 1.0
			var eased := 1.0 + 2.70158 * um * um * um + 1.70158 * um * um
			sc = _pop_from[i] + (_pop_to[i] - _pop_from[i]) * eased
		else:
			sc = _pop_to[i]
		if _jitter[i] != 0 and not reduced_motion:
			p += Vector2(randf_range(-GLITCH_JITTER_PX, GLITCH_JITTER_PX), randf_range(-2.0, 2.0))
		_draw_pos[i] = p
		_draw_scale[i] = sc
		_draw_alpha[i] = alpha
		if _use_bold[i] != 0:
			_bold_idx[n_bold] = i
			n_bold += 1
		else:
			_norm_idx[n_norm] = i
			n_norm += 1

	var fallback_font := ThemeDB.fallback_font
	if n_norm > 0:
		_draw_batch(fallback_font, _norm_idx, n_norm, true)
		_draw_batch(fallback_font, _norm_idx, n_norm, false)
	if n_bold > 0:
		_draw_batch(_BOLD_FONT, _bold_idx, n_bold, true)
		_draw_batch(_BOLD_FONT, _bold_idx, n_bold, false)
	draw_set_transform(Vector2.ZERO)


func _draw_batch(font: Font, indices: PackedInt32Array, count: int, is_outline: bool) -> void:
	var has_xform := false
	for k in count:
		var i := indices[k]
		var sc := _draw_scale[i]
		var p := _draw_pos[i]
		var alpha := _draw_alpha[i]
		var offset := Vector2(-_half_w[i], _ascent_half[i])
		var pos_use: Vector2
		if is_equal_approx(sc, 1.0):
			if has_xform:
				draw_set_transform(Vector2.ZERO)
				has_xform = false
			pos_use = p + offset
		else:
			draw_set_transform(p, 0.0, Vector2(sc, sc))
			has_xform = true
			pos_use = offset
		if is_outline:
			var ocol := _outline_color[i]
			draw_string_outline(font, pos_use, _text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size[i], _outline_size[i],
				Color(ocol.r, ocol.g, ocol.b, ocol.a * alpha))
		else:
			var col := _color[i]
			draw_string(font, pos_use, _text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size[i],
				Color(col.r, col.g, col.b, col.a * alpha))
	if has_xform:
		draw_set_transform(Vector2.ZERO)


static func clear_pool() -> void:
	_str_size_cache.clear()
	if is_instance_valid(_active_overlay):
		_active_overlay._count = 0
		if _active_overlay.get_parent() == null:
			_active_overlay.free()
		_active_overlay = null
	for candidate: Variant in _pool:
		if is_instance_valid(candidate) and candidate is Node:
			(candidate as Node).free()
	_pool.clear()

## Floating Damage Number — spawnt an Position, schwebt hoch, faded aus.
## Crit-Hits sind groeßer und orange. Normale Hits weiß.
## Pool: bis zu _POOL_MAX Nodes werden wiederverwendet statt freed+neu allokiert.

class_name DamageNumber
extends Node2D

const FLOAT_SPEED: float = 60.0
const DURATION: float = 0.8
const SPREAD_X: float = 15.0
const SPREAD_Y: float = 10.0
const CUSTOM_FONT_SIZE: int = 26
const GLITCH_JITTER_PX: float = 5.0
const _POOL_MAX: int = 40

static var _pool: Array[DamageNumber] = []
static var _BOLD_FONT: Font = preload("res://assets/fonts/orbitron_bold.woff2")

var _label: Label
var _timer: float = 0.0
var _glitch_jitter: bool = false
var _base_label_position: Vector2 = Vector2.ZERO
var _style_mode: int = 0   # 0=unset, 1=normal, 2=crit, 3=custom
var _pop_from: float = 0.5
var _pop_to: float = 1.0
var _pop_dur: float = 0.1


func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


static func spawn(parent: Node, pos: Vector2, amount: float, is_crit: bool = false) -> void:
	if SettingsManager and not SettingsManager.get_show_damage_numbers():
		return
	## LOAD-401: current_scene ist beim threaded Szenenwechsel 1 Frame lang null —
	## Guard VOR _acquire(), sonst leakt die Pool-Instanz.
	if not is_instance_valid(parent):
		return
	var instance := _acquire()
	parent.add_child(instance)
	instance.global_position = pos + Vector2(randf_range(-SPREAD_X, SPREAD_X), randf_range(-SPREAD_Y, SPREAD_Y))
	instance._setup(amount, is_crit)


static func spawn_custom(parent: Node, pos: Vector2, text: String, color: Color,
		target_scale: float = 1.0, glitch_jitter: bool = false) -> void:
	if SettingsManager and not SettingsManager.get_show_damage_numbers():
		return
	if not is_instance_valid(parent):
		return
	var instance := _acquire()
	parent.add_child(instance)
	instance.global_position = pos + Vector2(randf_range(-SPREAD_X, SPREAD_X), randf_range(-SPREAD_Y, SPREAD_Y))
	instance._setup_custom(text, color, target_scale, glitch_jitter)


static func _acquire() -> DamageNumber:
	if not _pool.is_empty():
		var n: DamageNumber = _pool.pop_back() as DamageNumber
		n.visible = true
		return n
	return DamageNumber.new()


func _setup(amount: float, is_crit: bool) -> void:
	_timer = 0.0
	_glitch_jitter = false
	modulate.a = 1.0
	_label.position = Vector2(-20, -10)
	_base_label_position = Vector2.ZERO
	_label.text = (str(roundi(amount)) + "!") if is_crit else str(roundi(amount))
	var target_mode := 2 if is_crit else 1
	if _style_mode != target_mode:
		_style_mode = target_mode
		if is_crit:
			_label.add_theme_font_override("font", _BOLD_FONT)
			_label.add_theme_font_size_override("font_size", 22)
			_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.0))
			_label.add_theme_constant_override("outline_size", 2)
			_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		else:
			_label.remove_theme_font_override("font")
			_label.add_theme_font_size_override("font_size", 14)
			_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.95))
			_label.add_theme_constant_override("outline_size", 2)
			_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_pop_from = 0.5
	_pop_to = 1.0
	_pop_dur = 0.1
	scale = Vector2(0.5, 0.5)


func _setup_custom(text: String, color: Color, target_scale: float, glitch_jitter: bool) -> void:
	_timer = 0.0
	_glitch_jitter = glitch_jitter
	modulate.a = 1.0
	_label.position = Vector2(-28, -14)
	_base_label_position = _label.position
	_label.text = text
	if _style_mode != 3:
		_style_mode = 3
		_label.add_theme_font_override("font", _BOLD_FONT)
		_label.add_theme_font_size_override("font_size", CUSTOM_FONT_SIZE)
		_label.add_theme_constant_override("outline_size", 4)
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_color_override("font_color", color)
	_pop_from = 0.35
	_pop_to = target_scale
	_pop_dur = 0.16
	scale = Vector2(0.35, 0.35)


func _process(delta: float) -> void:
	_timer += delta
	position.y -= FLOAT_SPEED * delta
	if _timer < _pop_dur:
		var u := _timer / _pop_dur
		# Ease-out Back curve matching Tween.TRANS_BACK (c1=1.70158)
		var um := u - 1.0
		var eased := 1.0 + 2.70158 * um * um * um + 1.70158 * um * um
		var sc := _pop_from + (_pop_to - _pop_from) * eased
		scale = Vector2(sc, sc)
	elif scale.x != _pop_to:
		scale = Vector2(_pop_to, _pop_to)
	if _glitch_jitter and _label:
		_label.position = _base_label_position + Vector2(
			randf_range(-GLITCH_JITTER_PX, GLITCH_JITTER_PX),
			randf_range(-2.0, 2.0)
		)
	modulate.a = 1.0 - (_timer / DURATION)
	if _timer >= DURATION:
		_return_to_pool()


## STAB-103: geparkte DamageNumbers sind parentlos und werden bei Quit/Reset NICHT
## zuverlässig vom Tree mitgefreet → Orphans/Leak über Run-Grenzen. clear_pool() gibt
## alle geparkten Nodes explizit frei (free() korrekt, da parentlos).
static func clear_pool() -> void:
	for candidate: Object in _pool:
		if candidate is Node and is_instance_valid(candidate):
			(candidate as Node).free()
	_pool.clear()


func _return_to_pool() -> void:
	visible = false
	if get_parent():
		get_parent().remove_child(self)
	if DamageNumber._pool.size() < _POOL_MAX:
		DamageNumber._pool.append(self)
	else:
		queue_free()

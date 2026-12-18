class_name ChainLightningSegment
extends Node2D
## Blitz-Segment zwischen zwei Punkten — Sprite-Sheet-Variante.
## Streckt das 4-Frame-Sheet chain_lightning.png zwischen from_pos und to_pos
## und spielt die Frames (Ignition → Strike → Crackle → Fade) in 0.15 s ab.

const DURATION: float = 0.35
## Anteil der Lifetime in dem die 4 Frames laufen (Rest = Fade-Out auf Frame 3).
const ANIM_FRACTION: float = 0.7
const _TEX: Texture2D = preload("res://assets/vfx/chain_lightning.png")
const SHEET_HFRAMES: int = 4
## Native Cell-Maße im Sheet (siehe Reflow: 2392x262 / 4 → 598x262).
const FRAME_WIDTH: float = 598.0
const FRAME_HEIGHT: float = 262.0
## Gerenderte Blitz-Dicke in Welt-Pixeln (skaliert FRAME_HEIGHT runter).
const TARGET_BOLT_THICKNESS_PX: float = 36.0
## Godot CANVAS_ITEM_Z_MAX = 4096 — alles darüber wird nicht gerendert.
const Z_TOP: int = 4096
const _MAX_ACTIVE: int = 32

static var _active_count: int = 0

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _spr: Sprite2D = null
var _counted_active: bool = false


func setup(from_pos: Vector2, to_pos: Vector2) -> void:
	_from = from_pos
	_to = to_pos


func _ready() -> void:
	z_as_relative = false
	z_index = Z_TOP

	if (SettingsManager and SettingsManager.vfx_disabled()) or _active_count >= _MAX_ACTIVE:
		queue_free()
		return

	var delta := _to - _from
	var distance := delta.length()
	if distance < 0.5:
		queue_free()
		return

	_counted_active = true
	_active_count += 1

	# Sprite zentriert auf Mittelpunkt, gedreht entlang der Segment-Achse.
	global_position = (_from + _to) * 0.5
	rotation = delta.angle()

	_spr = Sprite2D.new()
	_spr.texture = _TEX
	_spr.hframes = SHEET_HFRAMES
	_spr.vframes = 1
	_spr.frame = 0
	_spr.centered = true
	# Horizontal: Cell-Breite auf Segment-Länge strecken.
	# Vertikal: native Cell-Höhe auf gewünschte Blitz-Dicke skalieren.
	_spr.scale = Vector2(distance / FRAME_WIDTH, TARGET_BOLT_THICKNESS_PX / FRAME_HEIGHT)
	add_child(_spr)

	var base_alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	modulate.a = clampf(base_alpha, 0.0, 1.0)

	# Frames laufen sequentiell, danach Fade-Out auf Frame 3 — sustained visual.
	var anim_time := DURATION * ANIM_FRACTION
	var fade_time := DURATION - anim_time
	var tw := create_tween()
	tw.tween_method(_set_frame, 0.0, float(SHEET_HFRAMES) - 0.001, anim_time)
	tw.tween_property(self, "modulate:a", 0.0, fade_time)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if _counted_active:
		_counted_active = false
		_active_count = maxi(0, _active_count - 1)


func _set_frame(f: float) -> void:
	if is_instance_valid(_spr):
		_spr.frame = int(f)

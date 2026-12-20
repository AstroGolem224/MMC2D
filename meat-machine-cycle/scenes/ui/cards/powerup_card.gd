## PowerupCard — wiederverwendbare Karten-UI.
## Verwendung:
##   var card := POWERUP_CARD_SCENE.instantiate()
##   card.setup(CardView.from_upgrade(my_upgrade))
##   parent.add_child(card)
class_name PowerupCard
extends Control

const _TITLE_FONT: Font = preload("res://assets/fonts/orbitron_bold.woff2")
const _TITLE_MAX_SIZE: int = 24
const _TITLE_MIN_SIZE: int = 12
const _TITLE_ZONE_WIDTH: float = 302.0  # offset_right(346) - offset_left(44) in .tscn

const _RARITY_FRAME_PATHS: Array[String] = [
	"res://assets/ui/powerups/sliced/cards/card_common.png",
	"res://assets/ui/powerups/sliced/cards/card_uncommon.png",
	"res://assets/ui/powerups/sliced/cards/card_rare.png",
	"res://assets/ui/powerups/sliced/cards/card_epic.png",
	"res://assets/ui/powerups/sliced/cards/card_legendary.png",
	"res://assets/ui/powerups/sliced/cards/card_cursed.png",
	"res://assets/ui/powerups/sliced/cards/card_unique.png",
]

@onready var _bg: TextureRect    = $Background
@onready var _title: Label       = $TitleLabel
@onready var _icon: TextureRect  = $IconRect
@onready var _tag: Label         = $InfoPanel/TagLabel
@onready var _effect: Label      = $InfoPanel/EffectLabel
@onready var _flavor: Label      = $InfoPanel/FlavorLabel

var _view: CardView = null

func _ready() -> void:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_signal("language_changed"):
		if not loc.language_changed.is_connected(_on_language_changed):
			loc.language_changed.connect(_on_language_changed)
	# Wenn setup() vor _ready() aufgerufen wurde, jetzt anwenden.
	if _view != null:
		_apply_all()


func _exit_tree() -> void:
	var loc := get_node_or_null("/root/Loc")
	if loc != null and loc.has_signal("language_changed") and loc.language_changed.is_connected(_on_language_changed):
		loc.language_changed.disconnect(_on_language_changed)

func setup(view: CardView) -> void:
	_view = view
	if view == null:
		push_error("PowerupCard.setup: view is null")
		visible = false
		return
	visible = true
	# @onready-Nodes sind erst nach _ready() verfuegbar.
	if is_node_ready():
		_apply_all()
	# Sonst: _ready() ruft _apply_all() selbst auf.

func _apply_all() -> void:
	_apply_rarity_frame()
	_apply_icon()
	_apply_colors()
	_apply_tag_visibility()
	_refresh_text()

func _apply_rarity_frame() -> void:
	var idx := clampi(_view.rarity, 0, _RARITY_FRAME_PATHS.size() - 1)
	var path := _RARITY_FRAME_PATHS[idx]
	if not ResourceLoader.exists(path):
		push_error("PowerupCard: rarity frame missing: %s" % path)
		path = _RARITY_FRAME_PATHS[0]
	_bg.texture = load(path)

## Icon-Zonen-Maße (matchen offset_right - offset_left etc. in der .tscn).
const _ICON_ZONE: Vector2 = Vector2(302.0, 200.0)

func _apply_icon() -> void:
	_icon.texture = _view.icon  # null ist ok -> leerer Rect
	# Shrink-to-fit: kleine Icons in nativer Pixelgröße zeigen,
	# nur große Icons proportional runterskalieren damit sie nicht
	# aus dem Rahmen rausragen (z.B. YOLO 196×232 > Zone 302×200).
	if _view.icon == null:
		return
	var tex_size := _view.icon.get_size()
	if tex_size.x > _ICON_ZONE.x or tex_size.y > _ICON_ZONE.y:
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED

func _apply_colors() -> void:
	_title.add_theme_color_override("font_color", _view.rarity_color)
	if _view.tag_color.a > 0.01:
		_tag.add_theme_color_override("font_color", _view.tag_color)

func _apply_tag_visibility() -> void:
	_tag.visible = _view.tag_key != "" or _view.tag_fallback != ""

const _EFFECT_FONT: Font = preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const _EFFECT_MAX_SIZE: int = 14
const _EFFECT_MIN_SIZE: int = 10
const _EFFECT_ZONE: Vector2 = Vector2(284.0, 52.0)  # InfoPanel/EffectLabel (298-14) x (94-40-2)

func _refresh_text() -> void:
	if _view == null:
		return
	_title.text  = _resolve(_view.title_key,  _view.title_fallback)
	_effect.text = _resolve(_view.effect_key, _view.effect_fallback)
	_flavor.text = _resolve(_view.flavor_key, _view.flavor_fallback)
	if _tag.visible:
		var tag_text := _resolve(_view.tag_key, _view.tag_fallback)
		_tag.text = "SYNERGY-TAG: %s" % tag_text
	_fit_title_to_zone()
	_fit_effect_to_zone()

## Schrumpft die Titel-Font solange in 1pt-Schritten, bis der gerenderte
## Text in die Titel-Zone (302 px) passt. Verhindert dass lange Titel
## wie "Ueberstunden-Stimulans S" über den Rahmen ragen.
func _fit_title_to_zone() -> void:
	if _title.text.is_empty():
		return
	var font_size := _TITLE_MAX_SIZE
	while font_size > _TITLE_MIN_SIZE:
		var w: float = _TITLE_FONT.get_string_size(
			_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size
		).x
		if w <= _TITLE_ZONE_WIDTH:
			break
		font_size -= 1
	_title.add_theme_font_size_override("font_size", font_size)

## Schrumpft die Effekt-Font bei langen Übersetzungen, damit EffectLabel nie
## in das FlavorLabel hineinragt (z.B. "Stack Overflow").
func _fit_effect_to_zone() -> void:
	if _effect.text.is_empty():
		return
	var font_size := _EFFECT_MAX_SIZE
	while font_size > _EFFECT_MIN_SIZE:
		var h: float = _EFFECT_FONT.get_multiline_string_size(
			_effect.text, HORIZONTAL_ALIGNMENT_LEFT, _EFFECT_ZONE.x, font_size
		).y
		if h <= _EFFECT_ZONE.y:
			break
		font_size -= 1
	_effect.add_theme_font_size_override("font_size", font_size)

func _resolve(key: String, fallback: String) -> String:
	if key.is_empty():
		return fallback
	var loc := get_node_or_null("/root/Loc")
	if loc == null:
		return fallback
	var translated: String = loc.t(key)
	if translated == key:
		return fallback
	return translated

func _on_language_changed(_new_lang: String) -> void:
	_refresh_text()

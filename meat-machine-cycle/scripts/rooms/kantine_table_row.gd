class_name KantineTableRow
extends Node2D
## Zeichnet eine Tisch-Reihe in der Kantine mit korrektem Y-Sort.
## Tische verhalten sich wie normale Decorations: Klaus verschwindet dahinter,
## wenn er oberhalb der Hit-Line (Sortpunkt) ist.
##
## Zwei Modi:
##   continuous  = ja -> Reihe füllt die gesamte Kamera-Breite lueckenlos (fuer
##                      Korridor-Waende top/bot).
##   continuous  = nein -> Reihe zeichnet nur an Spalten, fuer die `has_table_cb`
##                         true liefert (fuer die segmentierte Mitte).

const Z_SORT_SCALE: float = 0.25
const SORT_LINE_FRACTION: float = 0.33
const Z_INDEX_BIAS: int = 2  ## Tables always render in front of same-Y decorations

var textures: Array[Texture2D] = []
var row_y: float = 0.0
var draw_size: float = 59.0
var continuous: bool = true
var has_table_cb: Callable = Callable()
## Visueller Scale-Mult — vergroessert das Sprite ohne Grid-Rasterabstand zu aendern.
var visual_scale: float = 1.56
## Zusatz-Offset der Hit-Line (px nach unten). Positiv -> Klaus verschwindet erst
## spaeter hinter dem Tisch (Hit-Line tiefer).
var hitline_offset_y: float = 30.0

var _last_draw_pos: Vector2 = Vector2(INF, INF)
const _REDRAW_THRESHOLD: float = 32.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	# Sort-Line bei 1/3 von oben plus optionaler Offset nach unten.
	var sort_offset_y: float = -draw_size * (0.5 - SORT_LINE_FRACTION) + hitline_offset_y
	z_index = clampi(int((row_y + sort_offset_y) * Z_SORT_SCALE) + Z_INDEX_BIAS, -4095, 4096)


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	if cam.global_position.distance_to(_last_draw_pos) > _REDRAW_THRESHOLD:
		_last_draw_pos = cam.global_position
		queue_redraw()


func _draw() -> void:
	if textures.is_empty():
		return
	var vp := get_viewport()
	if not vp:
		return
	var cam := vp.get_camera_2d()
	if not cam:
		return
	var vp_size := get_viewport_rect().size
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half_x: float = vp_size.x / (2.0 * zoom.x)

	## Tile-Stride entspricht der skalierten Groesse → Tische liegen luekkenlos
	## nebeneinander statt zu ueberlappen. Y-Hoehe bleibt auf draw_size (eine Tile-Reihe).
	var size_scaled: float = maxf(1.0, draw_size * visual_scale)
	var margin: float = size_scaled * 3.0
	var x_min := int(floorf((cam.global_position.x - view_half_x - margin) / size_scaled))
	var x_max := int(ceilf((cam.global_position.x + view_half_x + margin) / size_scaled))
	var y_top := row_y - size_scaled * 0.5
	for tx in range(x_min, x_max + 1):
		if not continuous and has_table_cb.is_valid() and not has_table_cb.call(tx):
			continue
		var tex := textures[_hash_tx(tx) % textures.size()]
		var dst := Rect2(
			Vector2(tx * size_scaled, y_top),
			Vector2(size_scaled + 1.0, size_scaled + 1.0)
		)
		draw_texture_rect(tex, dst, false)


func _hash_tx(x: int) -> int:
	var h: int = x ^ (x << 13)
	h = (h >> 7) ^ h
	h = (h << 5) ^ h
	return absi(h)

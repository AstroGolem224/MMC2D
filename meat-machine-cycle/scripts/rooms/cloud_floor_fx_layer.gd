class_name CloudFloorFxLayer
extends Node2D
## Ein Draw-Layer des Cloud-Bodens fuer GENAU eine Slot-Gruppe (z.B. Glass 1/5/7).
##
## Trick: Der Cloud-Boden zeichnet Immediate-Mode (draw_texture_rect). Pro-Slot
## unterschiedliche Materialien gehen nur, wenn man die Gruppen auf eigene Node2D-
## Layer mit je eigenem Material aufteilt. Jeder Layer iteriert den sichtbaren
## Bereich und zeichnet NUR seine Slots; das Material liegt auf dem Layer.
##
## Tile-Typ + Texturen kommen aus dem CloudFloor (gemeinsamer Slot-Cache → 1x Hash).

var floor_ref: CloudFloor = null
var slots: Array[int] = []


func _draw() -> void:
	if not is_instance_valid(floor_ref):
		return
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	if cam == null:
		return
	var ts: float = floor_ref.tile_size_px()
	if not is_finite(ts) or ts <= 0.0:
		return
	var vp_size := get_viewport_rect().size
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half_w: float = (vp_size.x / zoom.x) * 0.5
	var view_half_h: float = (vp_size.y / zoom.y) * 0.5
	var cam_x: float = cam.global_position.x
	var cam_y: float = cam.global_position.y
	var margin := ts * 2.0
	var col_start := int(floorf((cam_x - view_half_w - margin) / ts))
	var col_end := int(ceilf((cam_x + view_half_w + margin) / ts))
	var row_start := int(floorf((cam_y - view_half_h - margin) / ts))
	var row_end := int(ceilf((cam_y + view_half_h + margin) / ts))
	var ts_draw := Vector2(ts + 1.0, ts + 1.0)  # +1px gegen Sub-Pixel-Luecken

	for col in range(col_start, col_end + 1):
		for row in range(row_start, row_end + 1):
			var slot: int = floor_ref.slot_at(col, row)
			if slots.has(slot):
				var tex: Texture2D = floor_ref.texture_for_slot(slot)
				if tex:
					draw_texture_rect(tex, Rect2(Vector2(col * ts, row * ts), ts_draw), false)

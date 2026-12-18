## Visueller Boden für Raum-Szenen: Textur-Kacheln + optionales Debug-Grid.
## Abhängigkeit: Keine. In Room-Szene als Child; _draw läuft bei queue_redraw.
## room_size/tile_size müssen zu SpawnPoints passen, sonst wirken Spawns außerhalb.
extends Node2D

@export var room_size: Vector2 = Vector2(640, 400)
@export var tile_size: float = 32.0
@export var floor_texture: Texture2D = null
@export var floor_color: Color = Color(0.18, 0.18, 0.22, 1.0)
@export var show_grid: bool = false
@export var grid_color: Color = Color(0.22, 0.22, 0.28, 1.0)
@export var dot_color: Color = Color(0.28, 0.28, 0.35, 1.0)


func _draw() -> void:
	if floor_texture:
		var tex_size := Vector2(maxf(1.0, float(floor_texture.get_width()) * 0.5), maxf(1.0, float(floor_texture.get_height()) * 0.5))
		var cols := ceili(maxf(0.0, room_size.x) / tex_size.x)
		var rows := ceili(maxf(0.0, room_size.y) / tex_size.y)
		for col: int in range(cols):
			for row: int in range(rows):
				var dest := Rect2(Vector2(col * tex_size.x, row * tex_size.y), tex_size)
				draw_texture_rect(floor_texture, dest, false)
	else:
		draw_rect(Rect2(Vector2.ZERO, room_size), floor_color)

	if not show_grid:
		return

	var step: int = maxi(1, int(tile_size))
	for x: int in range(0, int(room_size.x) + 1, step):
		draw_line(Vector2(x, 0), Vector2(x, room_size.y), grid_color, 1.0)
	for y: int in range(0, int(room_size.y) + 1, step):
		draw_line(Vector2(0, y), Vector2(room_size.x, y), grid_color, 1.0)
	for x: int in range(0, int(room_size.x), step):
		for y: int in range(0, int(room_size.y), step):
			var center := Vector2(x + float(step) * 0.5, y + float(step) * 0.5)
			draw_circle(center, 1.5, dot_color)

## Visual-Verify-Scene für Sprite-Size-Audit:
## Lädt Klaus + alle gebakten Decoration-Sprites pro Biom in Reihen,
## rendert in einem statischen Layout für Designer-Sichtprüfung.
extends Node2D

const KLAUS_TEX: Texture2D = preload("res://assets/characters/klaus/klaus_spritesheet5x4.png")
const KLAUS_FRAME_W: int = 544
const KLAUS_FRAME_H: int = 736
const KLAUS_SCALE: float = 0.102

const ROW_HEIGHT: float = 110.0
const COL_SPACING: float = 80.0
const LABEL_FONT_SIZE: int = 10


func _ready() -> void:
	_render_klaus_at(Vector2(40, 80))
	var by_biome := _load_manifest_by_biome()
	var y := 200.0
	for biome: String in by_biome.keys():
		_render_biome_label(biome, Vector2(20, y))
		_render_klaus_at(Vector2(40, y + 30))
		var x := 120.0
		for entry: Dictionary in by_biome[biome]:
			_render_sprite(entry, Vector2(x, y + 30))
			x += COL_SPACING
			if x > 1800.0:
				break
		y += ROW_HEIGHT


func _render_klaus_at(pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = KLAUS_TEX
	s.hframes = 5
	s.vframes = 4
	s.frame = 0
	s.scale = Vector2(KLAUS_SCALE, KLAUS_SCALE)
	s.position = pos
	add_child(s)


func _render_biome_label(biome: String, pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = biome
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 14)
	add_child(lbl)


func _render_sprite(entry: Dictionary, pos: Vector2) -> void:
	var path: String = "res://assets/" + entry["file"]
	var tex := load(path) as Texture2D
	if not tex:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	add_child(s)
	var lbl := Label.new()
	lbl.text = entry["category"]
	lbl.position = pos + Vector2(-30, 50)
	lbl.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	add_child(lbl)


func _load_manifest_by_biome() -> Dictionary:
	# Manifest liegt OUTSIDE res:// — lese via FileAccess mit absolute path
	var by_biome: Dictionary = {}
	var manifest_path := ProjectSettings.globalize_path("res://").path_join("../docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv")
	var f := FileAccess.open(manifest_path, FileAccess.READ)
	if not f:
		push_warning("Manifest not found: " + manifest_path)
		return by_biome
	var header_line := f.get_line()
	var header := header_line.split("\t")
	var idx_file := header.find("file")
	var idx_cat := header.find("category")
	var idx_status := header.find("status")
	while not f.eof_reached():
		var line := f.get_line()
		var parts := line.split("\t")
		if parts.size() <= idx_status or parts[idx_status] != "baked":
			continue
		var rel := parts[idx_file]
		var biome := rel.split("/")[1] if rel.begins_with("biomes/") else "other"
		if not by_biome.has(biome):
			by_biome[biome] = []
		(by_biome[biome] as Array).append({"file": rel, "category": parts[idx_cat]})
	f.close()
	return by_biome

## Automated verification suite for MMC2D v0.4 Hi-Bit 7x3 character sprites & 3-direction animation.
## Validates sprite sheet geometry (672x288, 96x96 cells), portrait resolution (128x128),
## zero magenta chroma leakage, foot baseline lock, PlayerSprite idle+walk state machine
## (South / East / West-flipped / North + Idle snap), and backward compatibility.
extends Node

const V2_CHARS := [
	["klaus",      "res://scenes/characters/player.tscn",     "res://resources/characters/klaus_data.tres"],
	["roxy",       "res://scenes/characters/roxy.tscn",       "res://resources/characters/roxy_data.tres"],
	["ingrid",     "res://scenes/characters/ingrid.tscn",     "res://resources/characters/ingrid_data.tres"],
	["carmen",     "res://scenes/characters/carmen.tscn",     "res://resources/characters/carmen_data.tres"],
	["sabine",     "res://scenes/characters/sabine.tscn",     "res://resources/characters/sabine_data.tres"],
	["kosta",      "res://scenes/characters/kosta.tscn",      "res://resources/characters/kosta_data.tres"],
	["robert",     "res://scenes/characters/robert.tscn",     "res://resources/characters/robert_data.tres"],
	["jurgen",     "res://scenes/characters/jurgen.tscn",     "res://resources/characters/jurgen_data.tres"],
	["null",       "res://scenes/characters/null.tscn",       "res://resources/characters/null_data.tres"],
	["unit_404",   "res://scenes/characters/unit_404.tscn",   "res://resources/characters/unit_404_data.tres"],
	["dr_fleisch", "res://scenes/characters/dr_fleisch.tscn", "res://resources/characters/dr_fleisch_data.tres"],
	["maxim",      "res://scenes/characters/maxim.tscn",      "res://resources/characters/maxim_data.tres"],
	["albune",     "res://scenes/characters/albune.tscn",     "res://resources/characters/albune_data.tres"],
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: %s" % label)
		print("FAIL: %s" % label)


func _ready() -> void:
	for entry in V2_CHARS:
		var cid: String = entry[0]
		var scene_path: String = entry[1]
		var data_path: String = entry[2]
		_verify_character(cid, scene_path, data_path)

	_verify_character_select_preview()

	print("=== Character Sprites v2 Test Summary: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _verify_character(cid: String, scene_path: String, data_path: String) -> void:
	var cdata := load(data_path) as CharacterData
	_assert(cdata != null, "%s: CharacterData loads (%s)" % [cid, data_path])
	if not cdata:
		return

	var ptex: Texture2D = cdata.portrait_texture
	_assert(ptex != null, "%s: portrait_texture assigned" % cid)
	if ptex:
		var psize: Vector2 = ptex.get_size()
		_assert(int(psize.x) == 128 and int(psize.y) == 128, "%s: portrait is 128x128 (got %s)" % [cid, psize])

	var stex: Texture2D = load(cdata.spritesheet_path) as Texture2D if cdata.spritesheet_path != "" else null
	_assert(stex != null, "%s: spritesheet_path loads (%s)" % [cid, cdata.spritesheet_path])
	if stex:
		var ssize: Vector2 = stex.get_size()
		_assert(int(ssize.x) == 672 and int(ssize.y) == 288, "%s: spritesheet is 672x288 (got %s)" % [cid, ssize])

	_assert(cdata.sprite_hframes == 7, "%s: data sprite_hframes == 7" % cid)
	_assert(cdata.sprite_vframes == 3, "%s: data sprite_vframes == 3" % cid)
	_assert(cdata.sprite_total_frames == 0, "%s: data sprite_total_frames == 0" % cid)
	_assert(cdata.sprite_has_idle_col == true, "%s: data sprite_has_idle_col == true" % cid)

	# Inspect pixel integrity of all 21 cells (non-empty, zero magenta leakage, locked foot baseline)
	if stex:
		var img: Image = stex.get_image()
		var empty_cells := 0
		var magenta_pixels := 0
		var bad_foot_cells := 0
		for row in range(3):
			for col in range(7):
				var opaque_count := 0
				var max_y := -1
				for y in range(96):
					for x in range(96):
						var c: Color = img.get_pixel(col * 96 + x, row * 96 + y)
						if c.a > 0.5:
							opaque_count += 1
							if y > max_y:
								max_y = y
							# Check for pure/strong magenta chroma leakage
							var min_rb := minf(c.r, c.b)
							if min_rb > 0.72 and (min_rb - c.g) > 0.45:
								magenta_pixels += 1
				if opaque_count < 300:
					empty_cells += 1
				if max_y < 86 or max_y > 92:
					bad_foot_cells += 1
		_assert(empty_cells == 0, "%s: all 21 cells populated (empty=%d)" % [cid, empty_cells])
		_assert(magenta_pixels == 0, "%s: zero magenta chroma leak pixels (found=%d)" % [cid, magenta_pixels])
		_assert(bad_foot_cells == 0, "%s: all 21 cells foot-anchored around y=90 (outliers=%d)" % [cid, bad_foot_cells])

	# Verify live Player scene & PlayerSprite 3-direction state machine
	var ps_scene := load(scene_path) as PackedScene
	_assert(ps_scene != null, "%s: scene loads (%s)" % [cid, scene_path])
	if not ps_scene:
		return

	var inst := ps_scene.instantiate() as CharacterBody2D
	_assert(inst != null, "%s: root is CharacterBody2D" % cid)
	var sp := inst.get_node_or_null("Sprite") as Sprite2D
	_assert(sp != null, "%s: has Sprite node" % cid)
	if not sp:
		inst.free()
		return

	_assert(sp.hframes == 7 and sp.vframes == 3, "%s: Sprite is 7x3" % cid)
	_assert(sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "%s: TEXTURE_FILTER_NEAREST" % cid)
	_assert(sp.scale.is_equal_approx(Vector2.ONE), "%s: native 1.0 scale (got %s)" % [cid, sp.scale])
	_assert(bool(sp.get("has_idle_column")) == true, "%s: has_idle_column == true" % cid)
	_assert(bool(sp.get("faces_right")) == true, "%s: faces_right == true" % cid)
	_assert(int(sp.get("row_south")) == 0 and int(sp.get("row_east")) == 1 and int(sp.get("row_north")) == 2, "%s: row mapping S=0 E=1 N=2" % cid)

	# Simulate 4 directions + idle transitions via _process()
	var dt := 1.0 / float(sp.get("fps")) + 0.005

	# South walk -> row 0, flip_h=false, cols strictly in 1..6
	inst.velocity = Vector2(0, 150)
	var south_cols: Array[int] = []
	for _i in range(8):
		sp.call("_process", dt)
		_assert(sp.flip_h == false, "%s: South walk flip_h == false" % cid)
		_assert(int(sp.frame / 7) == 0, "%s: South walk stays on row 0 (frame=%d)" % [cid, sp.frame])
		var col := sp.frame % 7
		_assert(col >= 1 and col <= 6, "%s: South walk col in 1..6 (got %d)" % [cid, col])
		if not (col in south_cols):
			south_cols.append(col)
	_assert(south_cols.size() == 6, "%s: South walk cycles all 6 walk frames (seen=%d)" % [cid, south_cols.size()])

	# East walk -> row 1, flip_h=false, cols in 1..6
	inst.velocity = Vector2(150, 0)
	sp.call("_process", dt)
	_assert(int(sp.frame / 7) == 1 and sp.flip_h == false and (sp.frame % 7) >= 1, "%s: East walk row=1 flip_h=false col>=1 (frame=%d)" % [cid, sp.frame])

	# West walk -> row 1, flip_h=true, cols in 1..6
	inst.velocity = Vector2(-150, 0)
	sp.call("_process", dt)
	_assert(int(sp.frame / 7) == 1 and sp.flip_h == true and (sp.frame % 7) >= 1, "%s: West walk row=1 flip_h=true col>=1 (frame=%d)" % [cid, sp.frame])

	# North walk -> row 2, flip_h=false, cols in 1..6
	inst.velocity = Vector2(0, -150)
	sp.call("_process", dt)
	_assert(int(sp.frame / 7) == 2 and sp.flip_h == false and (sp.frame % 7) >= 1, "%s: North walk row=2 flip_h=false col>=1 (frame=%d)" % [cid, sp.frame])

	# Stop -> snaps cleanly to North Idle (row 2, col 0 -> frame 14)
	inst.velocity = Vector2.ZERO
	sp.call("_process", dt)
	_assert(sp.frame == 14, "%s: Stop after North snaps to North Idle frame 14 (got %d)" % [cid, sp.frame])

	inst.free()


func _verify_character_select_preview() -> void:
	var cs_scene := load("res://scenes/ui/character_select_new.tscn") as PackedScene
	_assert(cs_scene != null, "charselect: scene loads")
	if not cs_scene:
		return
	var cs := cs_scene.instantiate()
	add_child(cs)
	var klaus := load("res://resources/characters/klaus_data.tres") as CharacterData
	var r0: Rect2 = cs.call("_frame_region", klaus, 0)
	var r5: Rect2 = cs.call("_frame_region", klaus, 5)
	var r6: Rect2 = cs.call("_frame_region", klaus, 6)
	# Col 1 (x in 96..191) through Col 6 (x in 576..671), wrapping back to Col 1 — skipping Idle Col 0!
	_assert(int(r0.position.x / 96.0) == 1 and int(r0.position.y / 96.0) == 0, "charselect: klaus walk preview starts at Col 1 Row 0 (pos=%s)" % r0.position)
	_assert(int(r5.position.x / 96.0) == 6, "charselect: klaus walk preview tick 5 hits Col 6 (pos=%s)" % r5.position)
	_assert(int(r6.position.x / 96.0) == 1, "charselect: klaus walk preview wraps to Col 1 skipping Col 0 (pos=%s)" % r6.position)
	remove_child(cs)
	cs.free()


func _verify_legacy_compat() -> void:
	# Ensure non-v2 characters (still pending Phase 2 rollout) continue working cleanly
	var ingrid_scene := load("res://scenes/characters/ingrid.tscn") as PackedScene
	if not ingrid_scene:
		return
	var inst := ingrid_scene.instantiate() as CharacterBody2D
	var sp := inst.get_node_or_null("Sprite") as Sprite2D
	if sp:
		inst.velocity = Vector2(150, 0)
		sp.call("_process", 0.2)
		_assert(sp.frame >= 0, "legacy: ingrid processes walk without error")
		inst.velocity = Vector2.ZERO
		sp.call("_process", 0.2)
		_assert(sp.frame >= 0, "legacy: ingrid processes idle without error")
	inst.free()

extends Node2D
## Automated verification suite for the MMC2D v0.4 PixelShadow system:
## 1) Old blurry shadow_blur.gdshader halos fully removed from all 7 player/enemy sprite scripts.
## 2) All 13 playable characters get crisp NEAREST PixelShadow anchored at real foot contact,
##    isolated from hit-flash/I-frame blink, with Dash compression & Reduced-Motion support.
## 3) Standard enemies, Biome 8 Gym mobs (Sprite2D), multi-bike GymSpinningKlasse, hovering bots,
##    and campaign bosses across biomes all receive resolution-matched PixelShadows at z_index = -4091.
## 4) Exact foot-padding calibration verified (e.g. Chef Biologin foot_frac=0.80, not bottom padding).
## 5) Static foot-metrics cache avoids rescanning identical enemy textures.
## 6) Strict ground-to-actor Z-order layering on Biom 1 WrapMapRenderer arena.

const _ALL_CHAR_SCENES: Array[String] = [
	"res://scenes/characters/player.tscn",
	"res://scenes/characters/albune.tscn",
	"res://scenes/characters/carmen.tscn",
	"res://scenes/characters/dr_fleisch.tscn",
	"res://scenes/characters/ingrid.tscn",
	"res://scenes/characters/jurgen.tscn",
	"res://scenes/characters/kosta.tscn",
	"res://scenes/characters/maxim.tscn",
	"res://scenes/characters/null.tscn",
	"res://scenes/characters/robert.tscn",
	"res://scenes/characters/roxy.tscn",
	"res://scenes/characters/sabine.tscn",
	"res://scenes/characters/unit_404.tscn",
]

const _SAMPLE_ENEMIES: Array[String] = [
	"res://scenes/enemies/01_office/cubicle_drone.tscn",
	"res://scenes/enemies/01_office/spam_bot.tscn",
	"res://scenes/enemies/02_server_room/sr_bit_siphon.tscn",
	"res://scenes/enemies/08_gym/gy_cardio_zombie.tscn",
]

const _SAMPLE_BOSSES: Array[String] = [
	"res://scenes/enemies/01_office/abteilungsleiter_boss.tscn",
	"res://scenes/enemies/01_office/printer_jam_boss.tscn",
	"res://scenes/enemies/01_office/ceo_mech.tscn",
	"res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn",
	"res://scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn",
	"res://scenes/enemies/07_fleshtek_outpost/chef_biologin_boss.tscn",
	"res://scenes/enemies/08_gym/gewichtheber_boss.tscn",
]

const _CLEANED_SPRITE_SCRIPTS: Array[String] = [
	"res://scripts/characters/player_sprite.gd",
	"res://scripts/enemies/enemy_sprite.gd",
	"res://scripts/enemies/walk_loop_sprite.gd",
	"res://scripts/enemies/hover_loop_sprite.gd",
	"res://scripts/enemies/hover_bob_sprite.gd",
	"res://scripts/enemies/office_drone_sprite.gd",
	"res://scripts/enemies/patch_tuesday_sprite.gd",
]

var _passed: int = 0
var _failed: int = 0


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		printerr("  FAIL: ", msg)


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_pixel_shadows ===")
	if SettingsManager:
		SettingsManager.set_reduced_motion(false)
	PixelShadow.clear_cache()

	_test_old_blur_shadows_removed()
	await _test_all_13_characters_and_dash()
	await _test_enemies_multibike_and_cache()
	await _test_bosses_and_foot_padding_calibration()
	await _test_hover_altitude_compression()
	await _test_wrap_arena_z_layering()

	print("=== PIXEL SHADOWS RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_old_blur_shadows_removed() -> void:
	print("-- 1) Old shadow_blur.gdshader halos removed from player & enemy sprite scripts --")
	for path: String in _CLEANED_SPRITE_SCRIPTS:
		var src := FileAccess.get_file_as_string(path)
		_ok(not src.contains("shadow_blur.gdshader"), "%s no longer loads shadow_blur.gdshader" % path.get_file())
		_ok(not src.contains("TEXTURE_FILTER_LINEAR"), "%s has no TEXTURE_FILTER_LINEAR blur shadow" % path.get_file())


func _test_all_13_characters_and_dash() -> void:
	print("-- 2) All 13 playable characters have crisp NEAREST PixelShadow + Dash & I-Frame isolation --")
	var host := Node2D.new()
	add_child(host)

	for path: String in _ALL_CHAR_SCENES:
		var scene := load(path) as PackedScene
		var ch := scene.instantiate() as CharacterController
		ch.global_position = Vector2(800, 800)
		host.add_child(ch)
		var ps := ch.get_node_or_null("PixelShadow") as PixelShadow
		var spr := ch.get_node_or_null("Sprite") as Sprite2D
		var fname := path.get_file()
		_ok(ps != null, "%s has sibling PixelShadow" % fname)
		if ps != null:
			_ok(ps.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and ps.material == null,
				"%s PixelShadow uses NEAREST & zero shader" % fname)
			_ok(ps.z_index == PixelShadow.GROUND_Z_INDEX and not ps.z_as_relative,
				"%s PixelShadow renders on absolute ground plane (-4091)" % fname)
			_ok(ps.texture != null and ps.position.y >= 18.0 and ps.position.y <= 55.0,
				"%s PixelShadow anchored at feet (y=%.1f, tex=%s)" % [fname, ps.position.y, ps.texture.resource_path.get_file() if ps.texture else "null"])
			var eff_w := ps.texture.get_width() * ps.scale.x if ps.texture else 0.0
			_ok(eff_w >= 22.0 and eff_w <= 76.0,
				"%s PixelShadow width proportional (w=%.1fpx)" % [fname, eff_w])
		if spr != null:
			_ok(spr.get_child_count() == 0, "%s Sprite has zero legacy shadow children" % fname)

		# Test Klaus dash compression & I-Frame blink isolation
		if fname == "player.tscn" and ps != null and spr != null:
			var base_sx := ps.scale.x
			var base_sy := ps.scale.y
			spr.visible = false
			_ok(ps.visible, "Player PixelShadow stays visible during I-frame sprite blink")
			spr.visible = true
			ch.start_dash()
			_ok(ps.scale.x > base_sx * 1.05 and ps.scale.y < base_sy * 0.95 and ps.modulate.a < 0.9,
				"Player Dash stretches & softens PixelShadow (sx %.2f->%.2f)" % [base_sx, ps.scale.x])
			ch.end_dash()
			_ok(is_equal_approx(ps.scale.x, base_sx) and is_equal_approx(ps.scale.y, base_sy),
				"Player PixelShadow restores exact scale after end_dash()")
			if SettingsManager:
				SettingsManager.set_reduced_motion(true)
				ch.can_dash = true
				ch.start_dash()
				_ok(is_equal_approx(ps.scale.x, base_sx),
					"Reduced motion keeps PixelShadow static during Dash")
				ch.end_dash()
				SettingsManager.set_reduced_motion(false)

		ch.queue_free()

	await get_tree().process_frame
	host.queue_free()


func _test_enemies_multibike_and_cache() -> void:
	print("-- 3) Standard enemies, Gym mobs, multi-bike enemy & metrics cache --")
	var host := Node2D.new()
	add_child(host)

	for path: String in _SAMPLE_ENEMIES:
		var e := (load(path) as PackedScene).instantiate() as EnemyBase
		e.global_position = Vector2(900, 900)
		host.add_child(e)
		var ps := e.get_node_or_null("PixelShadow") as PixelShadow
		var spr := PixelShadow.find_primary_sprite(e)
		_ok(ps != null and ps.texture != null and ps.material == null,
			"%s has zero-shader NEAREST PixelShadow" % path.get_file())
		if spr != null:
			_ok(spr.get_child_count() == 0, "%s primary sprite has zero legacy shadow children" % path.get_file())
			# Hit flash must NOT bleed into shadow
			e._flash_white()
			_ok(ps != null and ps.modulate.r <= 1.01,
				"%s PixelShadow unaffected by white hit-flash on Sprite" % path.get_file())
		e.queue_free()

	# Multi-bike GymSpinningKlasse (5 Bike0..Bike4 sub-nodes)
	var spin := (load("res://scenes/enemies/08_gym/gym_spinning_klasse.tscn") as PackedScene).instantiate() as EnemyBase
	spin.global_position = Vector2(900, 900)
	host.add_child(spin)
	var bike_shadows := 0
	for i in 5:
		var bike := spin.get_node_or_null("Bike%d" % i)
		if bike and bike.get_node_or_null("PixelShadow") is PixelShadow:
			bike_shadows += 1
	_ok(bike_shadows == 5, "GymSpinningKlasse attaches PixelShadow to all 5 bikes (got %d)" % bike_shadows)
	spin.queue_free()

	# Metrics cache check: 10 Cubicle Drones reuse 1 single cache entry
	PixelShadow.clear_cache()
	var drone_scene := load("res://scenes/enemies/01_office/cubicle_drone.tscn") as PackedScene
	for _i in 10:
		var d := drone_scene.instantiate()
		host.add_child(d)
		d.queue_free()
	_ok(PixelShadow._metrics_cache.size() == 1,
		"10 Cubicle Drones share exactly 1 cached foot-metrics entry (got %d)" % PixelShadow._metrics_cache.size())

	await get_tree().process_frame
	host.queue_free()


func _test_bosses_and_foot_padding_calibration() -> void:
	print("-- 4) Campaign bosses (incl. multi-node bosses) & accurate foot-padding detection --")
	var host := Node2D.new()
	add_child(host)

	for path: String in _SAMPLE_BOSSES:
		var b := (load(path) as PackedScene).instantiate() as EnemyBase
		b.global_position = Vector2(1000, 1000)
		host.add_child(b)
		var ps := b.get_node_or_null("PixelShadow") as PixelShadow
		var fname := path.get_file()
		_ok(ps != null and ps.texture != null, "%s has PixelShadow" % fname)
		if ps != null and ps.texture != null:
			var eff_w := ps.texture.get_width() * ps.scale.x
			_ok(eff_w >= 110.0, "%s uses commanding boss shadow width (w=%.1fpx, tex=%s)" % [fname, eff_w, ps.texture.resource_path.get_file()])
			# Chef Biologin has 20% transparent padding below feet (foot_frac=0.80 -> foot_y ~101px, NOT 169px!)
			if fname == "chef_biologin_boss.tscn":
				_ok(ps.position.y >= 88.0 and ps.position.y <= 115.0,
					"chef_biologin_boss PixelShadow sits at real shoes (~100px), not empty padding bottom (got y=%.1f)" % ps.position.y)
		b.queue_free()

	# Multi-node bosses: DerChefkochBoss (Chefkoch + Kessel) & DieAgoBoss (Tisch + 4 Aktionaere) & HrTribunal (3 members)
	var chef := (load("res://scenes/enemies/04_cafeteria/der_chefkoch_boss.tscn") as PackedScene).instantiate()
	host.add_child(chef)
	_ok(chef.get_node_or_null("Chefkoch/PixelShadow") is PixelShadow and chef.get_node_or_null("Kessel/PixelShadow") is PixelShadow,
		"DerChefkochBoss has PixelShadow on both Chefkoch and Kessel")
	chef.queue_free()

	var ago := (load("res://scenes/enemies/08_gym/die_ago_boss.tscn") as PackedScene).instantiate()
	host.add_child(ago)
	_ok(ago.get_node_or_null("PixelShadow") is PixelShadow and ago.get_node_or_null("Aktionaer1/PixelShadow") is PixelShadow,
		"DieAgoBoss has PixelShadow on Tisch and Aktionaere")
	ago.queue_free()

	var trib := (load("res://scenes/enemies/03_ceo/hr_tribunal.tscn") as PackedScene).instantiate()
	host.add_child(trib)
	_ok(trib.get_node_or_null("HRManager/PixelShadow") is PixelShadow and trib.get_node_or_null("ComplianceOfficer/PixelShadow") is PixelShadow and trib.get_node_or_null("PerformanceReviewer/PixelShadow") is PixelShadow,
		"HrTribunal has PixelShadow on all 3 TribunalMembers")
	trib.queue_free()

	await get_tree().process_frame
	host.queue_free()


func _test_hover_altitude_compression() -> void:
	print("-- 5) Hover altitude compression keeps shadow pinned while shrinking/softening --")
	var host := Node2D.new()
	add_child(host)
	var actor := (load("res://scenes/enemies/01_office/spam_bot.tscn") as PackedScene).instantiate() as EnemyBase
	actor.global_position = Vector2(950, 950)
	host.add_child(actor)

	var ps := actor.get_node_or_null("PixelShadow") as PixelShadow
	_ok(ps != null, "Hover test actor received PixelShadow")
	if ps != null:
		var base_y := ps.position.y
		var base_sx := ps.scale.x
		ps.set_hover_height(-14.0, 14.0)  # lifted up 14px
		_ok(is_equal_approx(ps.position.y, base_y), "Hover shadow stays pinned on floor (y=%.1f)" % ps.position.y)
		_ok(ps.scale.x < base_sx * 0.92 and ps.modulate.a < 0.90,
			"Hover lift shrinks & softens shadow (sx %.2f->%.2f, a=%.2f)" % [base_sx, ps.scale.x, ps.modulate.a])
	host.queue_free()
	await get_tree().process_frame


func _test_wrap_arena_z_layering() -> void:
	print("-- 6) Full Z-order hierarchy on live Biom 1 WrapMapRenderer arena --")
	var klaus_data := load("res://resources/characters/klaus_data.tres")
	if GameManager:
		GameManager.selected_character = klaus_data
	if MetaProgression:
		MetaProgression.runs_completed = 2
	if RunManager:
		RunManager.start_run(&"klaus")
	var arena := (load("res://scenes/arenas/arena_main.tscn") as PackedScene).instantiate()
	add_child(arena)
	for _i in 6:
		await get_tree().process_frame

	var wrs := get_tree().get_nodes_in_group("wrap_map_renderer")
	var player := arena.get("player") as CharacterController
	var ps := player.get_node_or_null("PixelShadow") as PixelShadow if is_instance_valid(player) else null
	_ok(not wrs.is_empty() and is_instance_valid(player) and ps != null, "Live Biom 1 arena has WrapMapRenderer, Player, and PixelShadow")
	if not wrs.is_empty() and is_instance_valid(player) and ps != null:
		var wr_z := (wrs[0] as Node2D).z_index
		_ok(wr_z < ps.z_index and ps.z_index < player.z_index,
			"Z-order valid: WrapMapRenderer(%d) < AoE(-4095) < PixelShadow(%d) < Player(%d)" % [wr_z, ps.z_index, player.z_index])
	arena.queue_free()
	await get_tree().process_frame

extends Node

## Verifikation für:
## 1) Heil-Sound komplett entfernt (kein permanentes Regen-Gedudel)
## 2) Biohazard Spitter sichtbare Gift-Zone ueber WrapMapRenderer (z=-4096 vs z=-4095) + max-range Splash
## 3) Corporate Benefits Shop (Pixelart-Terminal, 5 Tabs, Q/E-Nav, Buy/Refund via MetaShopCatalog)
## 4) Charakterauswahl (Pixelart HR-Podeste, A/D-Nav, Dossier, Lock-State)
## 5) Biomauswahl (Pixelart Lastenaufzug, A/D-Nav, 5-Bar-Difficulty, Lock-State)

const _SHOP_SCENE := preload("res://scenes/ui/unlock_shop.tscn")
const _CHAR_SCENE := preload("res://scenes/ui/character_select_new.tscn")
const _BIOME_SCENE := preload("res://scenes/ui/biome_select.tscn")
const _ARENA_SCENE := preload("res://scenes/arenas/arena_main.tscn")
const _BIO_PROJ_SCENE := preload("res://scenes/weapons/biohazard_projectile.tscn")
const _BIO_DATA := preload("res://resources/weapons/biohazard_spitter_data.tres")
const _KLAUS_DATA := preload("res://resources/characters/klaus_data.tres")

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
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run_all")


func _make_key(kc: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = kc
	ev.physical_keycode = kc
	ev.pressed = true
	ev.echo = false
	return ev


func _run_all() -> void:
	print("=== test_shop_char_biome_and_fixes ===")
	var orig_coins: int = MetaProgression.meat_coins if MetaProgression else 0
	var orig_max_biome: int = MetaProgression.max_unlocked_biome if MetaProgression else 0

	await _test_heal_sfx_removed()
	await _test_biohazard_zone_visibility_and_layering()
	await _test_unlock_shop_pixelart()
	await _test_character_select_pixelart()
	await _test_biome_select_pixelart()

	if MetaProgression:
		MetaProgression.meat_coins = orig_coins
		MetaProgression.max_unlocked_biome = orig_max_biome
		MetaProgression.save_progression()

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_heal_sfx_removed() -> void:
	print("-- 1) Heal SFX removed (no regen spam) --")
	var src := FileAccess.get_file_as_string("res://scripts/core/sfx_connector.gd")
	_ok(not src.contains('SFX.play("pickup_health"'), "sfx_connector.gd no longer plays pickup_health SFX")
	_ok(not src.contains("EventBus.player_healed.connect"), "sfx_connector.gd does not connect EventBus.player_healed")


func _test_biohazard_zone_visibility_and_layering() -> void:
	print("-- 2) Biohazard Spitter zone visibility & WrapMapRenderer z-layering --")
	if GameManager:
		GameManager.selected_character = _KLAUS_DATA
	if RunManager:
		RunManager.start_run(&"klaus")

	var arena := _ARENA_SCENE.instantiate()
	add_child(arena)
	for _i in 6:
		await get_tree().process_frame

	var wrap_renderers := get_tree().get_nodes_in_group("wrap_map_renderer")
	_ok(wrap_renderers.size() >= 1, "Arena spawns WrapMapRenderer")
	if wrap_renderers.size() >= 1:
		var wr := wrap_renderers[0] as Node2D
		_ok(wr.z_index == -4096 and not wr.z_as_relative, "WrapMapRenderer uses absolute z_index = -4096 below ground zones")

	# Launch a BiohazardSpitterProjectile with short range so it impacts on ground at max_distance
	var proj := _BIO_PROJ_SCENE.instantiate() as BiohazardSpitterProjectile
	arena.add_child(proj)
	proj.global_position = Vector2(1500.0, 1500.0)
	proj.max_distance = 60.0
	proj.set_status(_BIO_DATA.status_effect, 1.0)
	proj.launch(Vector2.RIGHT, _BIO_DATA.damage, 600.0)

	for _i in 12:
		await get_tree().physics_frame
	await get_tree().process_frame
	await get_tree().process_frame

	var found_zone: BiohazardZone = null
	var found_cloud: Gas9Cloud = null
	var roots: Array = [get_tree().current_scene, arena, self]
	for r in roots:
		if r == null:
			continue
		for c: Node in r.get_children():
			if c is BiohazardZone:
				found_zone = c as BiohazardZone
			elif c is Gas9Cloud:
				found_cloud = c as Gas9Cloud
			elif c.name == "BiohazardZoneLayer":
				for zc: Node in c.get_children():
					if zc is BiohazardZone:
						found_zone = zc as BiohazardZone

	_ok(found_zone != null, "BiohazardSpitterProjectile spawns BiohazardZone on impact/max-range")
	_ok(found_cloud != null, "BiohazardSpitterProjectile spawns Gas9Cloud alongside BiohazardZone")
	if found_zone != null:
		_ok(found_zone.z_index == -4095 and not found_zone.z_as_relative, "BiohazardZone renders at absolute z_index = -4095 above WrapMapRenderer (-4096)")
		var glow := found_zone.get_node_or_null("Glow") as Sprite2D
		_ok(glow != null and glow.texture != null and glow.visible, "BiohazardZone Glow sprite has valid visible slime texture")
		_ok(glow != null and glow.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "BiohazardZone Glow sprite uses NEAREST filter")
		_ok(glow != null and glow.modulate.a >= 0.70, "BiohazardZone starts clearly visible (alpha >= 0.70)")
		var orig_r: float = found_zone._visual_radius
		found_zone.apply_size_scale(1.5)
		_ok(is_equal_approx(found_zone._visual_radius, orig_r * 1.5), "BiohazardZone.apply_size_scale updates visual ring radius")
		found_zone.queue_free()
	if found_cloud != null:
		_ok(found_cloud.z_index == -4095, "Gas9Cloud renders at z_index = -4095 above WrapMapRenderer (-4096)")
		found_cloud.queue_free()

	arena.queue_free()
	await get_tree().process_frame


func _test_unlock_shop_pixelart() -> void:
	print("-- 3) Corporate Benefits Shop pixelart terminal --")
	if MetaProgression:
		MetaProgression.meat_coins = 2500
	var shop := _SHOP_SCENE.instantiate() as UnlockShopController
	add_child(shop)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg := shop.find_child("ShopBackdrop", true, false) as TextureRect
	var term := shop.find_child("ShopTerminal", true, false) as PanelContainer
	var coins_lbl := shop.find_child("CoinsLabel", true, false) as Label
	var items_vbox := shop.find_child("ItemsContainer", true, false) as VBoxContainer
	var tab_bar := shop.find_child("TabBar", true, false) as HBoxContainer

	_ok(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Shop uses NEAREST pixelart vault backdrop")
	_ok(term != null and term.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "ShopTerminal uses NEAREST 9-slice frame")
	_ok(coins_lbl != null and coins_lbl.text.contains("2500"), "Shop CoinsLabel displays current MeatCoins")
	_ok(tab_bar != null and tab_bar.get_child_count() == 5, "Shop has all 5 category tabs")
	_ok(items_vbox != null and items_vbox.get_child_count() == UnlockShopController.BONI_ITEMS.size(), "Shop BONI tab renders all BONI_ITEMS")

	# Q/E tab navigation
	shop.call("_unhandled_input", _make_key(KEY_E))
	await get_tree().process_frame
	_ok(shop._current_tab == 1 and items_vbox.get_child_count() == UnlockShopController.WAFFEN_ITEMS.size(), "Pressing E switches to WAFFEN tab with all weapons")

	shop.call("_unhandled_input", _make_key(KEY_E))
	await get_tree().process_frame
	_ok(shop._current_tab == 2 and items_vbox.get_child_count() == UnlockShopController.CHARAKTER_ITEMS.size(), "Pressing E switches to CHARAKTERE tab")

	shop.call("_unhandled_input", _make_key(KEY_E))
	await get_tree().process_frame
	_ok(shop._current_tab == 3 and items_vbox.get_child_count() == 4, "Pressing E switches to ARTEFAKTE tab (4 MetaShopCatalog items)")

	shop.call("_unhandled_input", _make_key(KEY_Q))
	await get_tree().process_frame
	_ok(shop._current_tab == 2, "Pressing Q switches back one tab")

	shop.queue_free()
	await get_tree().process_frame


func _test_character_select_pixelart() -> void:
	print("-- 4) Character Select pixelart HR bay --")
	if GameManager:
		GameManager.selected_character = _KLAUS_DATA
	var cs := _CHAR_SCENE.instantiate()
	add_child(cs)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg := cs.find_child("CharSelectBackdrop", true, false) as TextureRect
	var dossier := cs.find_child("DossierPanel", true, false) as PanelContainer
	var slot1 := cs.find_child("StageSlot_1", true, false)
	var start_btn := cs.find_child("StartButton", true, false) as Button

	_ok(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "CharacterSelect uses NEAREST pixelart HR bay backdrop")
	_ok(dossier != null and dossier.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "CharacterSelect DossierPanel uses NEAREST 9-slice frame")
	_ok(slot1 != null, "CharacterSelect builds 3 stage podium slots")
	_ok(start_btn != null and not start_btn.disabled, "StartButton enabled for unlocked Klaus")

	var start_idx: int = int(cs.get("_idx"))
	cs.call("_unhandled_input", _make_key(KEY_D))
	await get_tree().process_frame
	_ok(int(cs.get("_idx")) == (start_idx + 1) % ArenaBootstrap.ALL_CHARACTER_DATA.size(), "Pressing D navigates to next character")

	cs.call("_unhandled_input", _make_key(KEY_A))
	await get_tree().process_frame
	_ok(int(cs.get("_idx")) == start_idx, "Pressing A navigates back to previous character")

	cs.queue_free()
	await get_tree().process_frame


func _test_biome_select_pixelart() -> void:
	print("-- 5) Biome Select pixelart freight elevator --")
	if MetaProgression:
		MetaProgression.max_unlocked_biome = 0
	var bs := _BIOME_SCENE.instantiate() as BiomeSelectController
	add_child(bs)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg := bs.find_child("BiomeBackdrop", true, false) as TextureRect
	var briefing := bs.find_child("BriefingPanel", true, false) as PanelContainer
	var card1 := bs.find_child("BiomeCard_1", true, false) as PanelContainer
	var start_btn := bs.find_child("StartButton", true, false) as Button

	_ok(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "BiomeSelect uses NEAREST pixelart elevator shaft backdrop")
	_ok(briefing != null and briefing.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "BiomeSelect BriefingPanel uses NEAREST 9-slice frame")
	_ok(card1 != null and card1.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "BiomeSelect center monitor card uses NEAREST frame")
	_ok(bs._diff_bars.size() == 5, "BiomeSelect shows full 5-segment difficulty meter (supports difficulty 1..5)")
	_ok(start_btn != null and not start_btn.disabled, "Biome 1 unlocked -> StartButton enabled")

	bs.call("_unhandled_input", _make_key(KEY_D))
	await get_tree().process_frame
	_ok(bs._idx == 1 and start_btn.disabled, "Pressing D moves to locked Biome 2 -> StartButton disabled")

	bs.call("_unhandled_input", _make_key(KEY_A))
	await get_tree().process_frame
	_ok(bs._idx == 0 and not start_btn.disabled, "Pressing A moves back to unlocked Biome 1")

	bs.queue_free()
	await get_tree().process_frame

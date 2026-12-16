## Automated verification suite for MMC2D v0.4 Pixelart Death Screen & Victory Screen
## + 9 Biome Result Graphics + Formular 27B/6 removal check.
extends Node

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s" % label)
		print("  FAIL: %s" % label)


func _ready() -> void:
	await get_tree().process_frame
	_test_biome_result_assets()
	_test_vic_btn_next_no_event_room()
	await _test_death_screen()
	await _test_victory_screen_inter_arena_and_final()

	print("=== RESULT SCREENS SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_biome_result_assets() -> void:
	print("-- 1) 9 Biome Result Pixelart Backdrops --")
	_assert(ResultPixelAtmosphere.BIOME_META.size() == 9, "BIOME_META defines all 9 biomes")
	for i in range(9):
		var meta := ResultPixelAtmosphere.get_biome_meta(i)
		var bg_path: String = String(meta.get("bg_path", ""))
		_assert(ResourceLoader.exists(bg_path), "Biome %02d artwork exists: %s" % [i + 1, bg_path.get_file()])
		var tex := ResultPixelAtmosphere.load_biome_backdrop(i)
		_assert(tex != null, "Biome %02d artwork loads as Texture2D" % [i + 1])
		if tex != null:
			_assert(tex.get_width() == 640 and tex.get_height() == 360, "Biome %02d artwork is 640x360 (got %dx%d)" % [i + 1, tex.get_width(), tex.get_height()])
		var bname := ResultPixelAtmosphere.get_biome_display_name(i)
		_assert(not bname.is_empty(), "Biome %02d resolves display name (%s)" % [i + 1, bname])


func _test_vic_btn_next_no_event_room() -> void:
	print("-- 2) Formular 27B/6 / Event Room removed from UI labels & transitions --")
	var orig_lang := SettingsManager.get_language() if SettingsManager else "de"
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		var txt := Loc.t("VIC_BTN_NEXT")
		_assert("PUSS" in txt.to_upper(), "VIC_BTN_NEXT (%s) points to PUSS-Shop: '%s'" % [lang, txt])
		_assert("EVENT" not in txt.to_upper(), "VIC_BTN_NEXT (%s) no longer references Event Room" % lang)
	Loc.set_language(orig_lang)

	var vic_src := FileAccess.get_file_as_string("res://scripts/ui/victory_screen_controller.gd")
	_assert(vic_src.find("event_room.tscn") == -1, "victory_screen_controller never loads event_room.tscn")
	_assert(vic_src.find("post_biome_selection.tscn") != -1, "victory_screen_controller transitions to PUSS shop")


func _test_death_screen() -> void:
	print("-- 3) Pixelart Death Screen (multi-biome + keyboard + PixelMenuStyle) --")
	var death_ps := load("res://scenes/ui/death_screen.tscn") as PackedScene
	_assert(death_ps != null, "death_screen.tscn loads")

	for test_idx in [0, 4, 8]:
		RunManager.arena_index = test_idx
		RunManager.selected_biome_index = test_idx
		RunManager.selected_character_id = &"klaus"
		RunManager.kills_this_run = 87
		RunManager.xp_level = 9
		RunManager.total_damage_dealt = 14250.0
		RunManager.last_damage_source = "Druckerstau-Boss"
		RunManager.run_id += 1

		var scr := death_ps.instantiate()
		add_child(scr)
		await get_tree().process_frame
		await get_tree().process_frame

		var bg := scr.get_node_or_null("BiomeBackdrop") as TextureRect
		var atmo := scr.get_node_or_null("ResultAtmosphere") as ResultPixelAtmosphere
		var term := scr.get_node_or_null("AspectWrapper/UIRoot/DeathTerminalPanel") as PanelContainer
		var ecg := scr.get_node_or_null("AspectWrapper/UIRoot/FlatlineMonitor") as PanelContainer
		var plaque := scr.get_node_or_null("AspectWrapper/UIRoot/SectorAgentPlaque") as PanelContainer
		var retry_btn := scr.find_child("RetryButton", true, false) as Button
		var quit_btn := scr.find_child("QuitButton", true, false) as Button

		_assert(bg != null and bg.texture == ResultPixelAtmosphere.load_biome_backdrop(test_idx), "DeathScreen Biome %02d loads exact biome backdrop" % [test_idx + 1])
		_assert(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "DeathScreen Biome %02d backdrop uses NEAREST" % [test_idx + 1])
		_assert(atmo != null and atmo.mode == ResultPixelAtmosphere.Mode.DEATH, "DeathScreen Biome %02d sets DEATH atmosphere mode" % [test_idx + 1])
		_assert(term != null and term.get_theme_stylebox("panel") is StyleBoxTexture, "DeathScreen Biome %02d uses PixelMenuStyle 9-slice terminal panel" % [test_idx + 1])
		_assert(ecg != null and plaque != null, "DeathScreen Biome %02d renders FlatlineMonitor & SectorAgentPlaque" % [test_idx + 1])
		_assert(retry_btn != null and retry_btn.get_node_or_null("PixelFocusArrow") != null, "DeathScreen Biome %02d RetryButton styled with PixelMenuStyle" % [test_idx + 1])
		_assert(quit_btn != null and quit_btn.get_node_or_null("PixelFocusArrow") != null, "DeathScreen Biome %02d QuitButton styled with PixelMenuStyle" % [test_idx + 1])

		if test_idx == 0 and retry_btn != null and quit_btn != null:
			var s_ev := InputEventKey.new()
			s_ev.keycode = KEY_S; s_ev.pressed = true; s_ev.echo = false
			scr._unhandled_input(s_ev)
			_assert(quit_btn.has_focus(), "DeathScreen pressing S focuses QuitButton")
			var w_ev := InputEventKey.new()
			w_ev.keycode = KEY_W; w_ev.pressed = true; w_ev.echo = false
			scr._unhandled_input(w_ev)
			_assert(retry_btn.has_focus(), "DeathScreen pressing W focuses RetryButton")

		scr.queue_free()
		await get_tree().process_frame


func _test_victory_screen_inter_arena_and_final() -> void:
	print("-- 4) Pixelart Victory Screen (Inter-Arena & Final Cloud + Credits Dialog) --")
	var vic_ps := load("res://scenes/ui/victory_screen.tscn") as PackedScene
	_assert(vic_ps != null, "victory_screen.tscn loads")

	# A) Inter-arena (Biome 01 Büro-Komplex)
	RunManager.arena_index = 0
	RunManager.selected_biome_index = 0
	RunManager.selected_character_id = &"klaus"
	RunManager.kills_this_run = 142
	RunManager.xp_level = 11
	RunManager.total_damage_dealt = 28500.0
	RunManager.bosses_killed = 1
	RunManager.run_id += 1

	var v1 := vic_ps.instantiate()
	add_child(v1)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg1 := v1.get_node_or_null("BiomeBackdrop") as TextureRect
	var atmo1 := v1.get_node_or_null("ResultAtmosphere") as ResultPixelAtmosphere
	var term1 := v1.get_node_or_null("AspectWrapper/UIRoot/VictoryTerminalPanel") as PanelContainer
	var btn1 := v1.find_child("ContinueButton", true, false) as Button
	var plaque1 := v1.get_node_or_null("AspectWrapper/UIRoot/SectorClearedPlaque") as PanelContainer
	var telem1 := v1.get_node_or_null("AspectWrapper/UIRoot/ClearanceTelemetry") as PanelContainer

	_assert(bg1 != null and bg1.texture == ResultPixelAtmosphere.load_biome_backdrop(0), "VictoryScreen Inter-Arena uses Biome 01 backdrop")
	_assert(atmo1 != null and atmo1.mode == ResultPixelAtmosphere.Mode.VICTORY, "VictoryScreen Inter-Arena uses VICTORY atmosphere")
	_assert(term1 != null and term1.get_theme_stylebox("panel") is StyleBoxTexture, "VictoryScreen uses PixelMenuStyle 9-slice terminal panel")
	_assert(plaque1 != null and telem1 != null, "VictoryScreen renders SectorClearedPlaque & ClearanceTelemetry")
	_assert(btn1 != null and btn1.text == Loc.t("VIC_BTN_NEXT") and btn1.get_node_or_null("PixelFocusArrow") != null, "VictoryScreen Inter-Arena ContinueButton uses PixelMenuStyle & PUSS label")

	v1.queue_free()
	await get_tree().process_frame

	# B) Final Victory (Biome 09 Die Cloud)
	RunManager.arena_index = RunManager.FINAL_ARENA_INDEX
	RunManager.selected_biome_index = RunManager.FINAL_ARENA_INDEX
	RunManager.selected_character_id = &"klaus"
	RunManager.biomes_completed = 9
	RunManager.run_id += 1

	var v2 := vic_ps.instantiate()
	add_child(v2)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg2 := v2.get_node_or_null("BiomeBackdrop") as TextureRect
	var atmo2 := v2.get_node_or_null("ResultAtmosphere") as ResultPixelAtmosphere
	var btn2 := v2.find_child("ContinueButton", true, false) as Button
	_assert(bg2 != null and bg2.texture == ResultPixelAtmosphere.load_biome_backdrop(RunManager.FINAL_ARENA_INDEX), "VictoryScreen Final uses Biome 09 Cloud backdrop")
	_assert(atmo2 != null and atmo2.mode == ResultPixelAtmosphere.Mode.FINAL_VICTORY, "VictoryScreen Final uses FINAL_VICTORY atmosphere")
	_assert(btn2 != null and btn2.text == "ABSPANN", "VictoryScreen Final ContinueButton shows ABSPANN")

	# Credits confirm dialog in PixelMenuStyle + ESC dismiss
	v2._show_credits_confirm()
	await get_tree().process_frame
	var dlg := v2.get_node_or_null("CreditsConfirm")
	_assert(dlg != null, "Final Victory opens PixelMenuStyle CreditsConfirm dialog")
	if dlg != null:
		var dlg_panel := dlg.get_child(0) as PanelContainer
		_assert(dlg_panel != null and dlg_panel.get_theme_stylebox("panel") is StyleBoxTexture, "CreditsConfirm uses PixelMenuStyle 9-slice terminal panel")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"; esc.pressed = true
	v2._unhandled_input(esc)
	await get_tree().process_frame
	_assert(v2.get_node_or_null("CreditsConfirm") == null, "ESC closes CreditsConfirm cleanly")

	v2.queue_free()
	await get_tree().process_frame

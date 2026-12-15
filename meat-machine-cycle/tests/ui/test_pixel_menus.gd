extends Node

## Verifikation der neuen Pixelart-Menues (MMC2D v0.4):
## 1) PixelMenuStyle-Assets, 9-Slice-Texturen & NEAREST-Filter
## 2) MainMenu: Pixelart-Backdrop, Logo, AtmosphereFX, 6 Buttons, W/S+Pfeile-Fokus,
##    Focus-Arrow-Indikator, Best-Run-Terminal, alle 5 Sprachen, Debug-Cheat give5000
## 3) PauseMenu: 2-Spalten-Pixel-Terminal in Live-Arena, 5 Buttons + W/S-Fokus,
##    ESC-Resume, SWARM-BUG-20 (OptionsMenu blockt ESC), SWARM-BUG-65 (Confirm-Dialog),
##    11 Live-Stat-Zellen + aktive Waffen-Anzeige + alle 5 Sprachen

const _MAIN_MENU_SCENE := preload("res://scenes/ui/main_menu.tscn")
const _PAUSE_MENU_SCENE := preload("res://scenes/ui/pause_menu.tscn")
const _ARENA_SCENE := preload("res://scenes/arenas/arena_main.tscn")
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


func _make_key(keycode: Key, unicode_val: int = 0) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	ev.unicode = unicode_val
	ev.pressed = true
	ev.echo = false
	return ev


func _run_all() -> void:
	print("=== test_pixel_menus ===")
	var orig_lang: String = Loc.get_language() if Loc else "de"
	var orig_runs: int = MetaProgression.runs_completed if MetaProgression else 0
	var orig_coins: int = MetaProgression.meat_coins if MetaProgression else 0
	var orig_kills: int = MetaProgression.best_kills if MetaProgression else 0
	var orig_lvl: int = MetaProgression.best_level if MetaProgression else 0

	await _test_pixel_assets_and_style_helper()
	await _test_main_menu_structure_nav_and_loc()
	await _test_main_menu_best_run_and_cheat()
	await _test_pause_menu_two_column_live_arena()

	# Restore clean state
	if GameManager:
		GameManager.resume_game()
	if Loc:
		Loc.set_language(orig_lang)
	if MetaProgression:
		MetaProgression.runs_completed = orig_runs
		MetaProgression.meat_coins = orig_coins
		MetaProgression.best_kills = orig_kills
		MetaProgression.best_level = orig_lvl
		MetaProgression.save_progression()

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_pixel_assets_and_style_helper() -> void:
	print("-- 1) PixelMenuStyle & Assets --")
	_ok(ResourceLoader.exists("res://assets/ui/pixel_menu/menu_bg_pixel.png"), "menu_bg_pixel.png exists")
	_ok(ResourceLoader.exists("res://assets/ui/pixel_menu/menu_logo_pixel.png"), "menu_logo_pixel.png exists")
	var bg_tex := load("res://assets/ui/pixel_menu/menu_bg_pixel.png") as Texture2D
	var logo_tex := load("res://assets/ui/pixel_menu/menu_logo_pixel.png") as Texture2D
	_ok(bg_tex != null and bg_tex.get_size() == Vector2(640, 360), "menu_bg_pixel.png is 640x360 matching PUSS style")
	_ok(logo_tex != null and logo_tex.get_width() >= 300 and logo_tex.get_height() >= 180, "menu_logo_pixel.png valid dimensions")

	var sb_term := PixelMenuStyle.make_terminal_panel()
	var sb_inset := PixelMenuStyle.make_inset_panel()
	var sb_badge := PixelMenuStyle.make_badge_panel(true)
	_ok(sb_term.texture == PixelMenuStyle.TEX_PANEL_TERMINAL and sb_term.texture_margin_left == 30.0, "9-slice terminal panel configured")
	_ok(sb_inset.texture == PixelMenuStyle.TEX_PANEL_INSET and sb_inset.texture_margin_left == 21.0, "9-slice inset panel configured")
	_ok(sb_badge.texture == PixelMenuStyle.TEX_BADGE_AMBER, "amber badge stylebox configured")

	var test_btn := Button.new()
	add_child(test_btn)
	PixelMenuStyle.apply_pixel_button(test_btn, &"amber", 20, 64.0)
	_ok(test_btn.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "apply_pixel_button sets NEAREST filter")
	_ok(test_btn.get_node_or_null("PixelFocusArrow") != null, "apply_pixel_button attaches PixelFocusArrow")
	test_btn.queue_free()
	await get_tree().process_frame


func _test_main_menu_structure_nav_and_loc() -> void:
	print("-- 2) Main Menu structure, W/S nav, and 5-language localization --")
	if MetaProgression:
		MetaProgression.runs_completed = 0
		MetaProgression.meat_coins = 321
	if Loc:
		Loc.set_language("de")

	var mm := _MAIN_MENU_SCENE.instantiate()
	add_child(mm)
	await get_tree().process_frame
	await get_tree().process_frame

	var bg := mm.find_child("BgTexture", true, false) as TextureRect
	var atmo := mm.find_child("AtmosphereFX", true, false)
	var logo := mm.find_child("TitleImage", true, false) as TextureRect
	var new_run := mm.find_child("NewRunButton", true, false) as Button
	var coop := mm.find_child("CoopButton", true, false) as Button
	var shop := mm.find_child("ShopButton", true, false) as Button
	var opts := mm.find_child("OptionsButton", true, false) as Button
	var creds := mm.find_child("CreditsButton", true, false) as Button
	var quit_btn := mm.find_child("QuitButton", true, false) as Button
	var coins_lbl := mm.find_child("CoinsLabel", true, false) as Label
	var save_btn := mm.find_child("SaveMgmtButton", true, false) as Button

	_ok(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "MainMenu BgTexture uses NEAREST filter")
	_ok(atmo is MenuPixelAtmosphere, "MainMenu AtmosphereFX is MenuPixelAtmosphere")
	_ok(logo != null and logo.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "MainMenu TitleImage uses NEAREST filter")
	_ok(new_run != null and coop != null and shop != null and opts != null and creds != null and quit_btn != null, "All 6 main menu buttons present")
	_ok(coins_lbl != null and coins_lbl.text.contains("321"), "CoinsLabel reflects MetaProgression.meat_coins")
	_ok(save_btn != null, "SaveMgmtButton present")
	_ok(new_run != null and new_run.has_focus(), "NewRunButton grabs initial focus")

	var arrow_new := new_run.get_node_or_null("PixelFocusArrow") as Control
	var arrow_coop := coop.get_node_or_null("PixelFocusArrow") as Control
	_ok(arrow_new != null and arrow_new.visible, "Focused NewRunButton shows PixelFocusArrow")
	_ok(arrow_coop != null and not arrow_coop.visible, "Unfocused CoopButton hides PixelFocusArrow")

	# Navigate down with S -> CoopButton, then wrap up with W -> NewRunButton -> QuitButton
	mm.call("_input", _make_key(KEY_S))
	await get_tree().process_frame
	_ok(coop.has_focus(), "Pressing S moves focus from NewRunButton to CoopButton")
	_ok(arrow_coop.visible and not arrow_new.visible, "Focus arrow moves cleanly to CoopButton")

	mm.call("_input", _make_key(KEY_W))
	await get_tree().process_frame
	_ok(new_run.has_focus(), "Pressing W moves focus back to NewRunButton")

	mm.call("_input", _make_key(KEY_W))
	await get_tree().process_frame
	_ok(quit_btn.has_focus(), "Pressing W on first button wraps around to QuitButton")

	mm.call("_input", _make_key(KEY_S))
	await get_tree().process_frame
	_ok(new_run.has_focus(), "Pressing S on last button wraps around to NewRunButton")

	# Check all 5 languages update button texts cleanly
	for lang: String in ["en", "fr", "it", "es", "de"]:
		Loc.set_language(lang)
		await get_tree().process_frame
		_ok(new_run.text == Loc.t("MENU_NEW_RUN") and not new_run.text.is_empty(), "MainMenu NewRunButton localized for " + lang)
		_ok(quit_btn.text == Loc.t("MENU_RESIGN") and not quit_btn.text.is_empty(), "MainMenu QuitButton localized for " + lang)

	mm.queue_free()
	await get_tree().process_frame


func _test_main_menu_best_run_and_cheat() -> void:
	print("-- 3) Main Menu Best-Run terminal & debug cheat --")
	if MetaProgression:
		MetaProgression.runs_completed = 4
		MetaProgression.best_kills = 250
		MetaProgression.best_level = 19
		MetaProgression.meat_coins = 100

	var mm := _MAIN_MENU_SCENE.instantiate()
	add_child(mm)
	await get_tree().process_frame
	await get_tree().process_frame

	var best_panel := mm.find_child("BestRunPanel", true, false) as PanelContainer
	_ok(best_panel != null and best_panel.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "BestRunPanel renders with pixelart terminal when runs_completed > 0")

	if OS.is_debug_build():
		var expected_coins: int = 100 + MetaProgression.get_coin_gain_amount(5000)
		for ch: String in ["g", "i", "v", "e", "5", "0", "0", "0"]:
			mm.call("_unhandled_input", _make_key(KEY_NONE, ch.unicode_at(0)))
		await get_tree().process_frame
		_ok(MetaProgression.meat_coins == expected_coins, "Debug cheat give5000 adds MetaProgression.get_coin_gain_amount(5000) MeatCoins")
		var coins_lbl := mm.find_child("CoinsLabel", true, false) as Label
		_ok(coins_lbl != null and coins_lbl.text.contains(str(expected_coins)), "CoinsLabel updates after give5000 cheat")

	mm.queue_free()
	await get_tree().process_frame


func _test_pause_menu_two_column_live_arena() -> void:
	print("-- 4) Pause Menu 2-column pixelart terminal in live arena --")
	if GameManager:
		GameManager.selected_character = _KLAUS_DATA
	if RunManager:
		RunManager.start_run(&"klaus")
		RunManager.xp_level = 11
		RunManager.kills_this_run = 77
		RunManager.run_start_time = (float(Time.get_ticks_msec()) / 1000.0) - 135.0
		RunManager.selected_biome_index = 0
		RunManager.saved_weapon_ids = [&"tacker", &"kaffeebecher"]
	if Loc:
		Loc.set_language("de")

	var arena := _ARENA_SCENE.instantiate()
	add_child(arena)
	for _i in 6:
		await get_tree().process_frame

	var pm := arena.get_node_or_null("UI/PauseMenu") as Control
	_ok(pm != null, "Arena instantiates PauseMenu under UI/PauseMenu")
	_ok(not pm.visible, "PauseMenu starts hidden")

	# Ensure player has known stats
	var p: Node = arena.get("player") as Node
	if p and p.get("health_component"):
		var hc: Node = p.get("health_component") as Node
		hc.set("max_hp", 100.0)
		hc.set("current_hp", 75.0)
	if RunManager:
		RunManager.xp_level = 11
		RunManager.kills_this_run = 77
		RunManager.run_start_time = (float(Time.get_ticks_msec()) / 1000.0) - 135.0

	# Open via GameManager.pause_game() -> EventBus.pause_toggled
	GameManager.pause_game()
	await get_tree().process_frame
	await get_tree().process_frame

	_ok(pm.visible, "PauseMenu becomes visible when GameManager.pause_game() fires")
	_ok(get_tree().paused, "SceneTree is paused")

	var modal := pm.find_child("Modal", true, false) as PanelContainer
	var right_panel := pm.find_child("RightPanel", true, false) as PanelContainer
	var stats_lbl := pm.find_child("StatsLabel", true, false) as Label
	var context_lbl := pm.find_child("ContextLabel", true, false) as Label
	var char_grid := pm.find_child("CharStatsGrid", true, false) as GridContainer
	var weapons_row := pm.find_child("WeaponsRow", true, false) as HBoxContainer
	var resume_btn := pm.find_child("ResumeButton", true, false) as Button
	var restart_btn := pm.find_child("RestartButton", true, false) as Button
	var quit_desktop_btn := pm.find_child("QuitDesktopButton", true, false) as Button

	_ok(modal != null and modal.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "PauseMenu Modal uses NEAREST pixelart frame")
	_ok(right_panel != null and right_panel.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "PauseMenu RightPanel inset exists")
	_ok(char_grid != null and char_grid.get_child_count() == 11, "PauseMenu CharStatsGrid renders all 11 character stat cells")
	_ok(stats_lbl != null and stats_lbl.text.contains("02:15") and stats_lbl.text.contains("77") and stats_lbl.text.contains("11"), "PauseMenu StatsLabel shows live time, kills, and level")
	_ok(context_lbl != null and context_lbl.text.contains("KLAUS"), "PauseMenu ContextLabel shows active character name")
	_ok(weapons_row != null and weapons_row.get_child_count() >= 1, "PauseMenu WeaponsRow shows active weapon chips")
	_ok(resume_btn != null and resume_btn.has_focus(), "PauseMenu focuses ResumeButton on open")

	# W/S navigation + wrap-around inside PauseMenu
	pm.call("_input", _make_key(KEY_S))
	await get_tree().process_frame
	_ok(restart_btn.has_focus(), "PauseMenu S moves focus to RestartButton")
	pm.call("_input", _make_key(KEY_W))
	await get_tree().process_frame
	pm.call("_input", _make_key(KEY_W))
	await get_tree().process_frame
	_ok(quit_desktop_btn.has_focus(), "PauseMenu W wraps around to QuitDesktopButton")

	# SWARM-BUG-20: ESC must NOT close PauseMenu while OptionsMenu is open
	if OptionsMenu:
		OptionsMenu.visible = true
		var esc_ev := InputEventAction.new()
		esc_ev.action = &"pause"
		esc_ev.pressed = true
		pm.call("_input", esc_ev)
		await get_tree().process_frame
		_ok(pm.visible, "SWARM-BUG-20: PauseMenu ignores pause/ESC while OptionsMenu is visible")
		OptionsMenu.visible = false

	# SWARM-BUG-65: Quit-to-menu spawns a ConfirmationDialog & blocks ESC behind it
	pm.call("_on_quit_to_menu_pressed")
	await get_tree().process_frame
	var confirm_dlg: ConfirmationDialog = null
	for ch: Node in pm.get_children():
		if ch is ConfirmationDialog:
			confirm_dlg = ch as ConfirmationDialog
	_ok(confirm_dlg != null and confirm_dlg.visible, "SWARM-BUG-65: Quit-to-menu opens ConfirmationDialog")
	var esc_behind_dlg := InputEventAction.new()
	esc_behind_dlg.action = &"pause"
	esc_behind_dlg.pressed = true
	pm.call("_input", esc_behind_dlg)
	await get_tree().process_frame
	_ok(pm.visible, "PauseMenu ignores ESC while ConfirmationDialog is open")
	if confirm_dlg:
		confirm_dlg.emit_signal("canceled")
	await get_tree().process_frame

	# Check all 5 languages in PauseMenu
	for lang: String in ["en", "fr", "it", "es", "de"]:
		Loc.set_language(lang)
		await get_tree().process_frame
		_ok(resume_btn.text == Loc.t("HUD_RESUME"), "PauseMenu ResumeButton localized for " + lang)

	# ESC now resumes cleanly
	var esc_resume := InputEventAction.new()
	esc_resume.action = &"pause"
	esc_resume.pressed = true
	pm.call("_input", esc_resume)
	await get_tree().process_frame
	_ok(not pm.visible and not get_tree().paused, "Pressing ESC resumes game and hides PauseMenu")

	arena.queue_free()
	await get_tree().process_frame

## Automated verification suite for all remaining MMC2D v0.4 PixelMenuStyle menus,
## overlays, and modals (Options, SaveManagement, CoopLobby, CoopConnected,
## EpilepsyWarning, Credits, TitleScreen, FirstRunOverlay, WeaponSwapPanel, UpgradeSelection).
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
	await _test_options_menu()
	await _test_save_management()
	await _test_coop_lobby()
	await _test_coop_connected()
	await _test_epilepsy_warning()
	await _test_credits_screen()
	await _test_title_screen()
	await _test_first_run_overlay()
	await _test_weapon_swap_panel()
	await _test_upgrade_selection()
	await _test_balance_debug_overlay()

	print("=== REMAINING MENUS SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_options_menu() -> void:
	print("-- 1) MMCOptions (OptionsMenu Autoload) --")
	var opts := get_node_or_null("/root/OptionsMenu")
	_assert(opts != null, "OptionsMenu autoload exists")
	if opts == null:
		return
	opts.open()
	await get_tree().process_frame
	_assert(opts.visible, "OptionsMenu opens cleanly")
	_assert(opts.find_child("Scanlines", true, false) == null, "Legacy CRT Scanlines node removed from MMCOptions")

	var panel := opts.find_child("Panel", true, false) as PanelContainer
	var sidebar := opts.find_child("Sidebar", true, false) as PanelContainer
	var close_btn := opts.find_child("CloseBtn", true, false) as Button
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "MMCOptions main Panel uses PixelMenuStyle StyleBoxTexture")
	_assert(sidebar != null and sidebar.get_theme_stylebox("panel") is StyleBoxTexture, "MMCOptions Sidebar uses PixelMenuStyle StyleBoxTexture")
	_assert(close_btn != null and close_btn.get_node_or_null("PixelFocusArrow") != null, "MMCOptions CloseBtn has PixelFocusArrow")
	_assert(opts.find_child("HazardStrip", true, false) != null, "MMCOptions has HazardStrip")

	var tabs: Array[String] = ["audio", "video", "controls", "gameplay", "accessibility", "bugreport"]
	var rows_node := opts.find_child("Rows", true, false) as VBoxContainer
	for tab_id in tabs:
		opts.set_tab(tab_id)
		await get_tree().process_frame
		_assert(rows_node != null and rows_node.get_child_count() > 0, "MMCOptions tab '%s' builds rows (%d)" % [tab_id, rows_node.get_child_count() if rows_node else 0])

	# Verify Bug-Report tab controls exist and are styled
	var found_te := false
	var found_submit := false
	for node in _all_descendants(rows_node):
		if node is TextEdit:
			found_te = true
		elif node is Button and node.get_node_or_null("PixelFocusArrow") != null:
			found_submit = true
	_assert(found_te, "MMCOptions Bug-Report tab contains TextEdit")
	_assert(found_submit, "MMCOptions Bug-Report tab contains PixelMenuStyle Button")

	# Test Q/E tab cycle via InputEventKey
	opts.set_tab("audio")
	var ev_e := InputEventKey.new()
	ev_e.keycode = KEY_E
	ev_e.physical_keycode = KEY_E
	ev_e.pressed = true
	opts.call("_input", ev_e)
	_assert(String(opts.get("current_tab")) == "video", "MMCOptions E key switches audio -> video")
	await get_tree().process_frame

	# Verify Video tab Postprocess Master hierarchy & dependent toggle locking/dimming
	var orig_pp: bool = SettingsManager.get_postprocess_enabled() if SettingsManager else true
	var orig_hdr: bool = SettingsManager.get_hdr_2d_enabled() if SettingsManager else true
	var orig_crt: bool = SettingsManager.get_scanlines_enabled() if SettingsManager else true
	if SettingsManager:
		SettingsManager.set_postprocess_enabled(true)
		SettingsManager.set_hdr_2d_enabled(true)
		SettingsManager.set_scanlines_enabled(true)
	opts.call("_pull_from_settings_manager")
	opts.set_tab("video")
	await get_tree().process_frame

	var row_keys: Array[String] = []
	for child in rows_node.get_children():
		if child.has_meta("setting_key"):
			row_keys.append(str(child.get_meta("setting_key")))
	var idx_pp := row_keys.find("postprocess")
	var idx_hdr := row_keys.find("hdr_2d")
	var idx_crt := row_keys.find("scanlines")
	_assert(idx_pp >= 0 and idx_hdr == idx_pp + 1 and idx_crt == idx_pp + 2,
		"MMCOptions Video tab orders postprocess master directly above hdr_2d and scanlines (keys=%s)" % str(row_keys))

	var find_toggle := func(k: String) -> BaseButton:
		for n in _all_descendants(rows_node):
			if n is BaseButton and n.has_meta("setting_key") and str(n.get_meta("setting_key")) == k:
				return n as BaseButton
		return null
	var find_row_hbox := func(k: String) -> Control:
		for n in _all_descendants(rows_node):
			if n is HBoxContainer and n.has_meta("setting_key") and str(n.get_meta("setting_key")) == k:
				return n as Control
		return null

	var tg_pp := find_toggle.call("postprocess") as BaseButton
	var tg_hdr := find_toggle.call("hdr_2d") as BaseButton
	var tg_crt := find_toggle.call("scanlines") as BaseButton
	_assert(tg_pp != null and tg_hdr != null and tg_crt != null, "MMCOptions Video tab finds postprocess, hdr_2d & scanlines CyberToggles")
	if tg_pp != null and tg_hdr != null and tg_crt != null:
		_assert(not tg_hdr.disabled and not tg_crt.disabled and tg_hdr.button_pressed and tg_crt.button_pressed,
			"MMCOptions dependent toggles start enabled & ON when postprocess is ON")
		# Turn Postprocess OFF -> children must disable, dim, visually flip OFF, and preserve saved intent
		tg_pp.button_pressed = false
		await get_tree().process_frame
		await get_tree().process_frame
		tg_pp = find_toggle.call("postprocess") as BaseButton
		tg_hdr = find_toggle.call("hdr_2d") as BaseButton
		tg_crt = find_toggle.call("scanlines") as BaseButton
		var row_hdr := find_row_hbox.call("hdr_2d") as Control
		var row_crt := find_row_hbox.call("scanlines") as Control
		var cur_settings: Dictionary = opts.get_settings()
		_assert(tg_hdr != null and tg_hdr.disabled and not tg_hdr.button_pressed and tg_hdr.focus_mode == Control.FOCUS_NONE,
			"MMCOptions disables & hides focus on hdr_2d when postprocess is OFF")
		_assert(tg_crt != null and tg_crt.disabled and not tg_crt.button_pressed and tg_crt.focus_mode == Control.FOCUS_NONE,
			"MMCOptions disables & hides focus on scanlines when postprocess is OFF")
		_assert(row_hdr != null and row_hdr.modulate.a < 0.6 and row_crt != null and row_crt.modulate.a < 0.6,
			"MMCOptions dims hdr_2d & scanlines rows when postprocess is OFF")
		_assert(bool(cur_settings.get("hdr_2d", false)) and bool(cur_settings.get("scanlines", false)),
			"MMCOptions preserves saved hdr_2d & scanlines preferences while postprocess is OFF")
		# Turn Postprocess back ON -> children re-enable & visually restore their saved ON state
		tg_pp.button_pressed = true
		await get_tree().process_frame
		await get_tree().process_frame
		tg_hdr = find_toggle.call("hdr_2d") as BaseButton
		tg_crt = find_toggle.call("scanlines") as BaseButton
		row_hdr = find_row_hbox.call("hdr_2d") as Control
		row_crt = find_row_hbox.call("scanlines") as Control
		_assert(tg_hdr != null and not tg_hdr.disabled and tg_hdr.button_pressed and tg_hdr.focus_mode == Control.FOCUS_ALL,
			"MMCOptions restores hdr_2d enabled & ON when postprocess is turned back ON")
		_assert(tg_crt != null and not tg_crt.disabled and tg_crt.button_pressed and tg_crt.focus_mode == Control.FOCUS_ALL,
			"MMCOptions restores scanlines enabled & ON when postprocess is turned back ON")
		_assert(row_hdr != null and is_equal_approx(row_hdr.modulate.a, 1.0) and row_crt != null and is_equal_approx(row_crt.modulate.a, 1.0),
			"MMCOptions restores full alpha on hdr_2d & scanlines rows when postprocess is ON")

	if SettingsManager:
		SettingsManager.set_hdr_2d_enabled(orig_hdr)
		SettingsManager.set_scanlines_enabled(orig_crt)
		SettingsManager.set_postprocess_enabled(orig_pp)

	# Verify Audio tab Track dropdown displays active track even when global_music is OFF
	if MusicManager and SettingsManager:
		var orig_gm_enabled: bool = SettingsManager.get_global_music_enabled()
		var orig_gm_idx: int = SettingsManager.get_global_music_track_index()
		var orig_arena_tracks: Array[AudioStream] = MusicManager.arena_tracks.duplicate()
		var orig_boss_tracks: Array[AudioStream] = MusicManager.boss_tracks.duplicate()
		var orig_menu_track: AudioStream = MusicManager.menu_track

		var silent_pcm := PackedByteArray()
		silent_pcm.resize(16000)
		var s_biome_a := AudioStreamWAV.new()
		s_biome_a.format = AudioStreamWAV.FORMAT_8_BITS
		s_biome_a.mix_rate = 16000
		s_biome_a.data = silent_pcm
		s_biome_a.resource_name = "biome_track_alpha"
		var s_biome_b := AudioStreamWAV.new()
		s_biome_b.format = AudioStreamWAV.FORMAT_8_BITS
		s_biome_b.mix_rate = 16000
		s_biome_b.data = silent_pcm
		s_biome_b.resource_name = "biome_track_beta"
		var s_boss := AudioStreamWAV.new()
		s_boss.format = AudioStreamWAV.FORMAT_8_BITS
		s_boss.mix_rate = 16000
		s_boss.data = silent_pcm
		s_boss.resource_name = "boss_track_omega"
		var s_menu := AudioStreamWAV.new()
		s_menu.format = AudioStreamWAV.FORMAT_8_BITS
		s_menu.mix_rate = 16000
		s_menu.data = silent_pcm
		s_menu.resource_name = "menu_track_main"

		SettingsManager.set_global_music_enabled(false)
		SettingsManager.set_global_music_track_index(0)
		MusicManager.arena_tracks = [s_biome_a, s_biome_b]
		MusicManager.boss_tracks = [s_boss]
		MusicManager.menu_track = s_menu
		MusicManager.play_specific_track(0)

		opts.call("_pull_from_settings_manager")
		opts.set_tab("audio")
		await get_tree().process_frame

		var find_track_ob := func() -> OptionButton:
			for n in _all_descendants(rows_node):
				if n is OptionButton and n.has_meta("setting_key") and str(n.get_meta("setting_key")) == "music_track":
					return n as OptionButton
			return null
		var track_ob := find_track_ob.call() as OptionButton
		var track_row := find_row_hbox.call("music_track") as Control
		var track_desc := track_row.find_child("DescLabel", true, false) as Label if track_row else null
		var tg_global := find_toggle.call("global_music") as BaseButton

		_assert(track_ob != null and not track_ob.disabled, "MMCOptions Audio tab creates active music_track OptionButton")
		if track_ob != null:
			_assert(track_ob.get_item_text(track_ob.selected) == "biome_track_alpha" and track_ob.item_count == 2,
				"MMCOptions Audio tab shows active biome track when global_music is OFF (got '%s', count=%d)" % [track_ob.get_item_text(track_ob.selected), track_ob.item_count])
			_assert(track_desc != null and track_desc.text == Loc.t("OPT_DESC_TRACK_CURRENT"),
				"MMCOptions Audio tab shows current-track description when global_music is OFF")

			MusicManager.next_track()
			await get_tree().process_frame
			_assert(track_ob.get_item_text(track_ob.selected) == "biome_track_beta",
				"MMCOptions Audio tab live-updates track dropdown on MusicManager.next_track()")

			track_ob.select(0)
			track_ob.item_selected.emit(0)
			await get_tree().process_frame
			_assert(MusicManager.get_current_track_name() == "biome_track_alpha",
				"MMCOptions Audio tab selects biome track via play_specific_track when global_music is OFF")

			MusicManager.play_boss()
			await get_tree().process_frame
			_assert(track_ob.get_item_text(track_ob.selected) == "boss_track_omega",
				"MMCOptions Audio tab live-updates to active boss track")

			MusicManager.play_menu()
			await get_tree().process_frame
			_assert(track_ob.get_item_text(track_ob.selected) == "menu_track_main",
				"MMCOptions Audio tab live-updates to active menu track")

			MusicManager.stop_all()
			await get_tree().process_frame
			_assert(track_ob.get_item_text(track_ob.selected) == "—",
				"MMCOptions Audio tab displays '—' when music is stopped")

			MusicManager.play_specific_track(1)
			await get_tree().process_frame
			if tg_global != null:
				tg_global.button_pressed = true
				await get_tree().process_frame
				var global_names := MusicManager.get_global_track_display_names()
				_assert(track_ob.item_count == global_names.size() and track_desc != null and track_desc.text == Loc.t("OPT_DESC_TRACK"),
					"MMCOptions Audio tab switches to global track list when global_music is toggled ON")
				_assert(track_ob.get_item_text(track_ob.selected) == MusicManager.get_current_track_name(),
					"MMCOptions Audio tab selects active global track when global_music is ON")

				track_ob.select(2)
				track_ob.item_selected.emit(2)
				await get_tree().process_frame
				_assert(int(opts.get_settings().get("global_music_track", -1)) == 2 and MusicManager.get_current_track_index() == 2,
					"MMCOptions Audio tab changes global track when selected in global mode")

				tg_global.button_pressed = false
				await get_tree().process_frame
				var cur_biome := MusicManager.get_current_track_name()
				_assert(track_desc != null and track_desc.text == Loc.t("OPT_DESC_TRACK_CURRENT") \
						and track_ob.get_item_text(track_ob.selected) == cur_biome \
						and (cur_biome == "biome_track_alpha" or cur_biome == "biome_track_beta"),
					"MMCOptions Audio tab returns to active biome track when global_music is toggled OFF (got '%s')" % cur_biome)

		MusicManager.stop_all()
		MusicManager.arena_tracks = orig_arena_tracks
		MusicManager.boss_tracks = orig_boss_tracks
		MusicManager.menu_track = orig_menu_track
		SettingsManager.set_global_music_track_index(orig_gm_idx)
		SettingsManager.set_global_music_enabled(orig_gm_enabled)

	opts.close()
	await opts.closed
	_assert(not opts.visible, "OptionsMenu closes cleanly")


func _test_save_management() -> void:
	print("-- 2) SaveManagementPanel --")
	var sm := SaveManagementPanel.new()
	add_child(sm)
	await get_tree().process_frame
	var panel := sm.find_child("SaveTerminalPanel", true, false) as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "SaveManagement SaveTerminalPanel uses StyleBoxTexture")
	_assert(sm.find_child("HazardStrip", true, false) != null, "SaveManagement has HazardStrip")

	var pixel_btns := 0
	var dialogs := 0
	for node in _all_descendants(sm):
		if node is Button and node.get_node_or_null("PixelFocusArrow") != null:
			pixel_btns += 1
		elif node is ConfirmationDialog and node.theme != null:
			dialogs += 1
	_assert(pixel_btns >= 4, "SaveManagement has >= 4 PixelMenuStyle buttons (got %d)" % pixel_btns)
	_assert(dialogs == 2, "SaveManagement themes both ConfirmationDialogs (got %d)" % dialogs)

	var closed_flag := [false]
	sm.closed.connect(func() -> void: closed_flag[0] = true)
	sm.call("_close")
	await get_tree().process_frame
	_assert(closed_flag[0], "SaveManagement._close() emits closed signal")


func _test_coop_lobby() -> void:
	print("-- 3) CoopLobby --")
	var packed := load("res://scenes/ui/coop_lobby.tscn") as PackedScene
	_assert(packed != null, "coop_lobby.tscn loads")
	var lobby := packed.instantiate()
	add_child(lobby)
	await get_tree().process_frame

	var bg := lobby.get_node_or_null("CoopBackdrop") as TextureRect
	_assert(bg != null and bg.texture != null, "CoopLobby loads pixelart serverroom backdrop")
	_assert(bg != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "CoopLobby backdrop uses TEXTURE_FILTER_NEAREST")

	var panel := lobby.get_node_or_null("Panel") as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "CoopLobby Panel uses StyleBoxTexture")
	_assert(lobby.find_child("HazardStrip", true, false) != null, "CoopLobby has HazardStrip")

	for btn_path in [
		"Panel/VBox/ButtonRow/HostButton",
		"Panel/VBox/ButtonRow/JoinButton",
		"Panel/VBox/ButtonRow/ReadyButton",
		"Panel/VBox/ButtonRow/StartButton",
		"Panel/VBox/ButtonRow/BackButton",
	]:
		var btn := lobby.get_node_or_null(btn_path) as Button
		_assert(btn != null and btn.get_node_or_null("PixelFocusArrow") != null, "CoopLobby %s styled with PixelMenuStyle" % btn_path.get_file())

	lobby.queue_free()
	await get_tree().process_frame


func _test_coop_connected() -> void:
	print("-- 4) CoopConnected --")
	var packed := load("res://scenes/ui/coop_connected.tscn") as PackedScene
	_assert(packed != null, "coop_connected.tscn loads")
	var inst := packed.instantiate()
	add_child(inst)
	await get_tree().process_frame

	var bg := inst.get_node_or_null("CoopBackdrop") as TextureRect
	_assert(bg != null and bg.texture != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "CoopConnected loads NEAREST pixel backdrop")
	var panel := inst.get_node_or_null("Panel") as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "CoopConnected Panel uses StyleBoxTexture")
	var back := inst.get_node_or_null("Panel/VBox/BackButton") as Button
	_assert(back != null and back.get_node_or_null("PixelFocusArrow") != null, "CoopConnected BackButton styled with PixelMenuStyle")

	inst.queue_free()
	await get_tree().process_frame


func _test_epilepsy_warning() -> void:
	print("-- 5) EpilepsyWarningScreen --")
	var packed := load("res://scenes/ui/epilepsy_warning_screen.tscn") as PackedScene
	_assert(packed != null, "epilepsy_warning_screen.tscn loads")
	var scr := packed.instantiate()
	add_child(scr)
	await get_tree().process_frame

	var panel := scr.find_child("WarningTerminalPanel", true, false) as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "EpilepsyWarning wrapped in PixelMenuStyle WarningTerminalPanel")
	_assert(scr.find_child("HazardStrip", true, false) != null, "EpilepsyWarning has HazardStrip")
	var title := scr.find_child("TitleLabel", true, false) as Label
	_assert(title != null and title.get_theme_font("font") == PixelMenuStyle.FONT_PIXEL_BOLD, "EpilepsyWarning TitleLabel uses Silkscreen Bold")
	var body := scr.find_child("BodyLabel", true, false) as Label
	_assert(body != null and body.get_theme_font("font") == PixelMenuStyle.FONT_MONO, "EpilepsyWarning BodyLabel uses JetBrainsMono")

	scr.queue_free()
	await get_tree().process_frame


func _test_credits_screen() -> void:
	print("-- 6) CreditsScreen --")
	var cred := CreditsScreen.new()
	add_child(cred)
	await get_tree().process_frame

	var bg := cred.get_node_or_null("PixelBackdrop") as TextureRect
	_assert(bg != null and bg.texture != null and bg.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "CreditsScreen renders NEAREST pixelart backdrop")
	_assert(cred.get_node_or_null("Bg") != null, "CreditsScreen keeps clickable Bg node")
	_assert(cred.find_child("HazardStrip", true, false) != null, "CreditsScreen has HazardStrip chrome")

	cred.queue_free()
	await get_tree().process_frame


func _test_title_screen() -> void:
	print("-- 7) TitleScreen --")
	var packed := load("res://scenes/ui/title_screen.tscn") as PackedScene
	_assert(packed != null, "title_screen.tscn loads")
	var ts := packed.instantiate()
	add_child(ts)
	await get_tree().process_frame
	await get_tree().process_frame

	var press_lbl := ts.find_child("PressAnyKey", true, false) as Label
	_assert(press_lbl != null, "TitleScreen PressAnyKey exists")
	if press_lbl != null:
		_assert(press_lbl.get_theme_font("font") == PixelMenuStyle.FONT_PIXEL_BOLD, "TitleScreen PressAnyKey uses Silkscreen Bold")
		_assert(press_lbl.get_theme_stylebox("normal") is StyleBoxTexture, "TitleScreen PressAnyKey uses PixelMenuStyle badge")
	var legacy_ver := ts.find_child("VersionLabel", true, false) as Control
	var pixel_ver := ts.find_child("PixelVersionLabel", true, false) as Label
	_assert(legacy_ver == null or not legacy_ver.visible, "TitleScreen hides stale v0.1.0 scene VersionLabel")
	_assert(pixel_ver != null and pixel_ver.get_theme_font("font") == PixelMenuStyle.FONT_MONO, "TitleScreen shows PixelVersionLabel in JetBrainsMono")

	ts.queue_free()
	await get_tree().process_frame


func _test_first_run_overlay() -> void:
	print("-- 8) FirstRunOverlay --")
	var script := load("res://scripts/ui/first_run_overlay.gd") as GDScript
	var fro: CanvasLayer = script.new()
	add_child(fro)
	await get_tree().process_frame

	_assert(get_tree().paused, "FirstRunOverlay pauses tree on open")
	var panel := fro.find_child("BriefingTerminalPanel", true, false) as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "FirstRunOverlay uses StyleBoxTexture terminal panel")
	_assert(fro.find_child("HazardStrip", true, false) != null, "FirstRunOverlay has HazardStrip")

	fro.call("_dismiss")
	_assert(not get_tree().paused, "FirstRunOverlay _dismiss unpauses tree")
	fro.queue_free()
	await get_tree().process_frame


func _test_weapon_swap_panel() -> void:
	print("-- 9) WeaponSwapPanel --")
	var mock_player := Node.new()
	mock_player.name = "MockPlayer"
	var wm_script := GDScript.new()
	wm_script.source_code = "extends Node\nvar _weapons: Array = []\n"
	wm_script.reload()
	var wm := Node.new()
	wm.name = "WeaponManager"
	wm.set_script(wm_script)
	mock_player.add_child(wm)
	add_child(mock_player)

	var w0 := WeaponData.new()
	w0.weapon_id = &"stapler"
	w0.weapon_name = "Tacker-9000"
	var w1 := WeaponData.new()
	w1.weapon_id = &"nailgun"
	w1.weapon_name = "Nagelpistole"
	var w_new := WeaponData.new()
	w_new.weapon_id = &"plasma_cutter"
	w_new.weapon_name = "Plasma-Cutter"

	var w_script := GDScript.new()
	w_script.source_code = "extends Node\nvar weapon_data: WeaponData\n"
	w_script.reload()
	var n0 := Node.new()
	n0.set_script(w_script)
	n0.set("weapon_data", w0)
	wm.add_child(n0)
	var n1 := Node.new()
	n1.set_script(w_script)
	n1.set("weapon_data", w1)
	wm.add_child(n1)
	wm.set("_weapons", [n0, n1])

	var swap := WeaponSwapPanel.new()
	add_child(swap)
	swap.setup(mock_player)
	await get_tree().process_frame

	swap.call("_on_swap_offered", w_new)
	await get_tree().process_frame

	_assert(swap.visible, "WeaponSwapPanel opens on offer")
	var panel := swap.find_child("SwapTerminalPanel", true, false) as PanelContainer
	_assert(panel != null and panel.get_theme_stylebox("panel") is StyleBoxTexture, "WeaponSwapPanel uses StyleBoxTexture terminal panel")
	_assert(swap.find_child("HazardStrip", true, false) != null, "WeaponSwapPanel has HazardStrip")
	var btns: Array = swap.get("_buttons")
	_assert(btns.size() == 2, "WeaponSwapPanel creates Replace + Decline buttons (got %d)" % btns.size())
	for b in btns:
		_assert((b as Button).get_node_or_null("PixelFocusArrow") != null, "WeaponSwapPanel option button has PixelFocusArrow")

	swap.cancel_all()
	_assert(not swap.visible and not get_tree().paused, "WeaponSwapPanel cancel_all closes & unpauses cleanly")

	swap.queue_free()
	mock_player.queue_free()
	await get_tree().process_frame


func _test_upgrade_selection() -> void:
	print("-- 10) UpgradeSelection --")
	var packed := load("res://scenes/ui/upgrade_selection.tscn") as PackedScene
	_assert(packed != null, "upgrade_selection.tscn loads")
	var us := packed.instantiate()
	add_child(us)
	await get_tree().process_frame

	_assert(us.find_child("PixelHazardTop", true, false) != null, "UpgradeSelection adds PixelHazardTop strip")
	_assert(us.find_child("PixelHeaderDiv", true, false) != null, "UpgradeSelection adds PixelHeaderDiv")
	var title := us.get_node_or_null("CenterContainer/OuterVBox/TitleLabel") as Label
	_assert(title != null and title.get_theme_font("font") == PixelMenuStyle.FONT_PIXEL_BOLD, "UpgradeSelection TitleLabel uses Silkscreen Bold")
	var rec := us.get("_recycle_btn") as Button
	_assert(rec != null and rec.get_node_or_null("PixelFocusArrow") != null, "UpgradeSelection Recycle button uses PixelMenuStyle")

	us.queue_free()
	await get_tree().process_frame


func _test_balance_debug_overlay() -> void:
	print("-- 11) BalanceDebugOverlay (ß Ingame Debug Sliders) --")
	var dbg := get_node_or_null("/root/BalanceDebugOverlay")
	_assert(dbg != null, "BalanceDebugOverlay autoload exists")
	if dbg == null:
		return

	dbg.reset_defaults()
	dbg.close()
	await get_tree().process_frame
	_assert(not dbg.is_open() and not dbg.is_processing(), "BalanceDebugOverlay starts closed and idle (0 _process cost)")
	_assert(is_equal_approx(dbg.get_spawn_rate_mult(), 1.0) and is_equal_approx(dbg.get_xp_mult(), 1.0),
		"BalanceDebugOverlay defaults to 1.0x spawnrate and 1.0x XP")

	# Toggle open via German 'ß' Unicode (0x00DF)
	var ev_ss := InputEventKey.new()
	ev_ss.pressed = true
	ev_ss.unicode = 0x00DF
	dbg.call("_unhandled_input", ev_ss)
	await get_tree().process_frame
	_assert(dbg.is_open() and dbg.is_processing(), "Pressing ß (unicode 0x00DF) opens BalanceDebugOverlay and wakes refresh loop")

	var spawn_sl := dbg.find_child("SpawnRateSlider", true, false) as Control
	var xp_sl := dbg.find_child("XpMultSlider", true, false) as Control
	var reset_btn := dbg.find_child("ResetBalanceBtn", true, false) as Button
	_assert(spawn_sl != null and xp_sl != null and reset_btn != null,
		"BalanceDebugOverlay builds SpawnRateSlider, XpMultSlider and ResetBalanceBtn")
	if spawn_sl != null and xp_sl != null:
		var inner_spawn := spawn_sl.get("_slider") as Control
		var inner_xp := xp_sl.get("_slider") as Control
		_assert(inner_spawn != null and inner_spawn.focus_mode == Control.FOCUS_NONE \
				and inner_xp != null and inner_xp.focus_mode == Control.FOCUS_NONE,
			"BalanceDebugOverlay sliders use FOCUS_NONE so WASD/Space gameplay input is never stolen")

	# ß must NOT toggle while a TextEdit has focus (e.g. typing in Bug-Report)
	var te := TextEdit.new()
	add_child(te)
	te.grab_focus()
	await get_tree().process_frame
	dbg.call("_unhandled_input", ev_ss)
	_assert(dbg.is_open(), "BalanceDebugOverlay ignores ß while TextEdit has focus")
	te.release_focus()
	te.queue_free()
	await get_tree().process_frame

	# Slider changes update multipliers and emit values_changed
	var sig_hits := [0]
	var cb := func(_s: float, _x: float) -> void:
		sig_hits[0] += 1
	dbg.values_changed.connect(cb)
	if spawn_sl != null:
		spawn_sl.emit_signal("value_changed", 2.0)
	if xp_sl != null:
		xp_sl.emit_signal("value_changed", 0.5)
	_assert(is_equal_approx(dbg.get_spawn_rate_mult(), 2.0) and is_equal_approx(dbg.get_spawn_cap_mult(), 2.0) \
			and is_equal_approx(dbg.get_xp_mult(), 0.5) and sig_hits[0] == 2,
		"BalanceDebugOverlay sliders update spawn_rate_mult, spawn_cap_mult & xp_mult and emit values_changed")

	# Cap multiplier clamps at 3.0x even at 5.0x spawnrate
	dbg.set_spawn_rate_mult(5.0)
	_assert(is_equal_approx(dbg.get_spawn_rate_mult(), 5.0) and is_equal_approx(dbg.get_spawn_cap_mult(), 3.0),
		"BalanceDebugOverlay clamps spawn_cap_mult to 3.0x at 5.0x spawnrate")

	# Closing via physical KEY_MINUS (DE-QWERTZ ß physical key) stops _process and shows compact active badge
	var ev_phys := InputEventKey.new()
	ev_phys.pressed = true
	ev_phys.physical_keycode = KEY_MINUS
	dbg.call("_unhandled_input", ev_phys)
	await get_tree().process_frame
	var badge := dbg.find_child("BalanceDebugBadge", true, false) as Control
	_assert(not dbg.is_open() and not dbg.is_processing() and badge != null and badge.visible,
		"Pressing physical KEY_MINUS (ß) closes panel, stops _process, and shows active override badge")

	# Live XPManager integration: 1.0x vs 2.0x vs 0.0x
	var orig_arena_idx: int = RunManager.arena_index if RunManager else 0
	var orig_biome_xp: float = RunManager.biome_xp_multiplier if RunManager else 1.0
	if RunManager:
		RunManager.arena_index = 2
		RunManager.biome_xp_multiplier = 1.0

	var xpm1 := XPManager.new()
	xpm1.setup_attributed()
	add_child(xpm1)
	dbg.set_xp_mult(1.0)
	xpm1.add_xp(20)
	var gain_1x := xpm1.current_xp

	var xpm2 := XPManager.new()
	xpm2.setup_attributed()
	add_child(xpm2)
	dbg.set_xp_mult(2.0)
	xpm2.add_xp(20)
	var gain_2x := xpm2.current_xp

	var xpm0 := XPManager.new()
	xpm0.setup_attributed()
	add_child(xpm0)
	dbg.set_xp_mult(0.0)
	xpm0.add_xp(20)
	var gain_0x := xpm0.current_xp

	_assert(gain_1x > 0 and gain_2x == gain_1x * 2 and gain_0x == 0,
		"XPManager scales XP gain by BalanceDebugOverlay.xp_mult (1x=%d, 2x=%d, 0x=%d)" % [gain_1x, gain_2x, gain_0x])
	xpm1.queue_free()
	xpm2.queue_free()
	xpm0.queue_free()
	if RunManager:
		RunManager.arena_index = orig_arena_idx
		RunManager.biome_xp_multiplier = orig_biome_xp

	# Live WaveArenaMain cap scaling integration
	var wa_script := load("res://scripts/rooms/wave_arena_main.gd") as GDScript
	var wa_inst: Node = wa_script.new()
	dbg.set_spawn_rate_mult(1.0)
	var cap_1x: int = int(wa_inst.call("_scaled_cap", 40))
	dbg.set_spawn_rate_mult(2.0)
	var cap_2x: int = int(wa_inst.call("_scaled_cap", 40))
	dbg.set_spawn_rate_mult(5.0)
	var cap_5x: int = int(wa_inst.call("_scaled_cap", 40))
	_assert(cap_2x == cap_1x * 2 and cap_5x == cap_1x * 3,
		"WaveArenaMain._scaled_cap scales with BalanceDebugOverlay spawn_rate_mult (1x=%d, 2x=%d, 5x=%d)" % [cap_1x, cap_2x, cap_5x])
	wa_inst.free()

	# Reset button / reset_defaults restores 1.0x and hides corner badge
	dbg.reset_defaults()
	await get_tree().process_frame
	_assert(is_equal_approx(dbg.get_spawn_rate_mult(), 1.0) and is_equal_approx(dbg.get_xp_mult(), 1.0) \
			and (badge == null or not badge.visible),
		"BalanceDebugOverlay.reset_defaults() restores 1.0x multipliers and hides override badge")
	if dbg.values_changed.is_connected(cb):
		dbg.values_changed.disconnect(cb)


func _all_descendants(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in root.get_children():
		out.append(child)
		out.append_array(_all_descendants(child))
	return out

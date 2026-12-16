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


func _all_descendants(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	for child in root.get_children():
		out.append(child)
		out.append_array(_all_descendants(child))
	return out

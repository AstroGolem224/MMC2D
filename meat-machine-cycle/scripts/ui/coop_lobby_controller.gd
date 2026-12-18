## Koop-Lobby — Pixelart-Terminal (MMC2D v0.4): Host starten / per IP oder Room-Code joinen /
## Charakter waehlen / Spielerliste / Ready / Start.
## Reiner Consumer von CoopManager-Signalen — keine eigene Netzwerk-Logik.
extends Control

const _BG_SERVER := preload("res://assets/ui/pixel_menu/biome_results/biome_result_02_server.png")
const _CyberDropdown := preload("res://ui/cyber/CyberDropdown.gd")

@onready var _panel: PanelContainer = $Panel
@onready var _title_lbl: Label = $Panel/VBox/Title
@onready var _ip_edit: LineEdit = $Panel/VBox/JoinRow/IpEdit
@onready var _ip_label: Label = $Panel/VBox/JoinRow/IpLabel
@onready var _host_btn: Button = $Panel/VBox/ButtonRow/HostButton
@onready var _join_btn: Button = $Panel/VBox/ButtonRow/JoinButton
@onready var _ready_btn: Button = $Panel/VBox/ButtonRow/ReadyButton
@onready var _start_btn: Button = $Panel/VBox/ButtonRow/StartButton
@onready var _back_btn: Button = $Panel/VBox/ButtonRow/BackButton
@onready var _status: Label = $Panel/VBox/StatusLabel
@onready var _player_list: VBoxContainer = $Panel/VBox/PlayerList

## Phase 3.3: Charakter-Auswahl (programmatisch eingehaengt) + lokaler Ready-Toggle.
var _char_dd: OptionButton
var _is_ready: bool = false
## Koop-Internet (WebRTC+Supabase): Toggle zwischen LAN (IP) und Internet (Room-Code).
var _internet_mode: bool = false
var _net_toggle: CyberToggle
var _net_state_lbl: Label = null
var _mode_badge: Label = null
var _sys_tag_lbl: Label = null
var _beta_lbl: Label = null
var _net_mode_lbl: Label = null
var _hint_lbl: Label = null


func _t(key: String, fallback: String) -> String:
	if Loc:
		return Loc.t(key)
	return fallback


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_host_btn.pressed.connect(_on_host)
	_join_btn.pressed.connect(_on_join)
	_ready_btn.pressed.connect(_on_ready)
	_start_btn.pressed.connect(_on_start)
	_back_btn.pressed.connect(_on_back)

	CoopManager.lobby_changed.connect(_refresh)
	CoopManager.connection_succeeded.connect(_on_connected)
	CoopManager.connection_failed.connect(_on_failed)
	CoopManager.session_ended.connect(_on_session_ended)
	if Loc and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)

	_status.text = _t("COOP_STATUS_INIT", "Bereit. Host starten oder per IP beitreten.")
	_setup_beta_notice()
	_setup_character_picker()
	_setup_net_toggle()
	_apply_pixelart_styling()
	_apply_localized_texts()
	_refresh()
	_host_btn.grab_focus.call_deferred()


## STAB-101 (GC-01): CoopManager (Autoload) ueberlebt diese szenengebundene Lobby — Connections
## beim Szenenwechsel trennen, sonst haengt jeder Lobby-Besuch tote Closures an den Autoload.
func _exit_tree() -> void:
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if CoopManager:
		if CoopManager.lobby_changed.is_connected(_refresh):
			CoopManager.lobby_changed.disconnect(_refresh)
		if CoopManager.connection_succeeded.is_connected(_on_connected):
			CoopManager.connection_succeeded.disconnect(_on_connected)
		if CoopManager.connection_failed.is_connected(_on_failed):
			CoopManager.connection_failed.disconnect(_on_failed)
		if CoopManager.session_ended.is_connected(_on_session_ended):
			CoopManager.session_ended.disconnect(_on_session_ended)


func _on_language_changed(_lang: String) -> void:
	_apply_localized_texts()
	_refresh()


func _apply_localized_texts() -> void:
	if is_instance_valid(_sys_tag_lbl):
		_sys_tag_lbl.text = _t("COOP_SYS_TAG", "// MEAT CORP · NETZWERK-TERMINAL //")
	if is_instance_valid(_title_lbl):
		_title_lbl.text = _t("COOP_TITLE", "KOOP-LOBBY (BETA)")
	if is_instance_valid(_beta_lbl):
		_beta_lbl.text = "%s\n%s\n%s" % [Loc.t("COOP_BETA_NOTICE"), Loc.t("COOP_BETA_TURN"), Loc.t("COOP_BETA_HOST")]
	if is_instance_valid(_net_mode_lbl):
		_net_mode_lbl.text = _t("COOP_NET_TOGGLE", "UEBERS INTERNET (ROOM-CODE)")
	if is_instance_valid(_net_state_lbl):
		_net_state_lbl.text = _t("COOP_ON", "AN") if _internet_mode else _t("COOP_OFF", "AUS")
	if is_instance_valid(_mode_badge):
		_mode_badge.text = _t("COOP_MODE_INTERNET", "[INTERNET · WEBRTC]") if _internet_mode else _t("COOP_MODE_LAN", "[LAN · ENET]")
	if is_instance_valid(_ip_label):
		_ip_label.text = _t("COOP_LBL_ROOM_CODE", "ROOM-CODE:") if _internet_mode else _t("COOP_LBL_HOST_IP", "HOST-IP:")
	if is_instance_valid(_ip_edit):
		_ip_edit.placeholder_text = _t("COOP_PH_ROOM_CODE", "z.B. ABC234") if _internet_mode else "127.0.0.1"
	if is_instance_valid(_host_btn):
		_host_btn.text = _t("COOP_BTN_HOST", "HOST")
	if is_instance_valid(_join_btn):
		_join_btn.text = _t("COOP_BTN_JOIN", "BEITRETEN")
	if is_instance_valid(_ready_btn):
		_ready_btn.text = _t("COOP_BTN_READY_ON", "BEREIT ✓") if _is_ready else _t("COOP_BTN_READY", "BEREIT")
	if is_instance_valid(_start_btn):
		_start_btn.text = _t("COOP_BTN_START", "START")
	if is_instance_valid(_back_btn):
		_back_btn.text = _t("COOP_BTN_BACK", "ZURÜCK")
	if is_instance_valid(_hint_lbl):
		_hint_lbl.text = _t("COOP_HINT_BAR", "[TAB / PFEILE] NAVIGATION  ·  [SPACE / ENTER] AKTION  ·  [ESC] HAUPTMENUE")


func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_ip_edit) and _ip_edit.has_focus():
			_ip_edit.release_focus()
			if not _host_btn.disabled:
				_host_btn.grab_focus()
			elif is_instance_valid(_back_btn):
				_back_btn.grab_focus()
			return
		_on_back()


func _apply_pixelart_styling() -> void:
	# 1) Full-bleed Server-Katakomben Pixelart-Backdrop + Lesbarkeits-Dimmer hinter $Panel
	var bg_tex := TextureRect.new()
	bg_tex.name = "CoopBackdrop"
	bg_tex.texture = _BG_SERVER
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)
	move_child(bg_tex, 0)

	var dimmer := ColorRect.new()
	dimmer.name = "BackdropDimmer"
	dimmer.color = Color(0.014, 0.022, 0.038, 0.72)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimmer)
	move_child(dimmer, 1)

	# 2) Haupt-Terminal-Panel im PixelMenuStyle (Node-Pfade $Panel/VBox/... bleiben intakt!)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.anchor_left = 0.5; _panel.anchor_right = 0.5
	_panel.anchor_top = 0.5; _panel.anchor_bottom = 0.5
	_panel.offset_left = -480.0; _panel.offset_right = 480.0
	_panel.offset_top = -360.0; _panel.offset_bottom = 360.0
	_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(32.0, 26.0))

	var vbox := _panel.get_node("VBox") as VBoxContainer
	vbox.add_theme_constant_override("separation", 14)

	# Hazard-Strip + Header-Zeile ganz oben im VBox
	var hz := PixelMenuStyle.make_hazard_bar(12.0)
	vbox.add_child(hz)
	vbox.move_child(hz, 0)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr_row)
	vbox.move_child(hdr_row, 1)

	_sys_tag_lbl = Label.new()
	_sys_tag_lbl.text = _t("COOP_SYS_TAG", "// MEAT CORP · NETZWERK-TERMINAL //")
	_sys_tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sys_tag_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	_sys_tag_lbl.add_theme_font_size_override("font_size", 14)
	_sys_tag_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	hdr_row.add_child(_sys_tag_lbl)

	_mode_badge = Label.new()
	_mode_badge.text = _t("COOP_MODE_LAN", "[LAN · ENET]")
	_mode_badge.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_mode_badge.add_theme_font_size_override("font_size", 14)
	_mode_badge.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	hdr_row.add_child(_mode_badge)

	_title_lbl.text = _t("COOP_TITLE", "KOOP-LOBBY (BETA)")
	_title_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)

	# Statuszeile
	_status.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN_BRIGHT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# IP-Zeile
	_ip_label.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_ip_label.add_theme_font_size_override("font_size", 15)
	_ip_label.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL)
	_ip_label.custom_minimum_size = Vector2(150.0, 0.0)
	_ip_edit.custom_minimum_size = Vector2(0.0, 42.0)
	PixelMenuStyle.style_pixel_line_edit(_ip_edit, 17)

	# Charakter-Dropdown
	if _char_dd:
		_CyberDropdown.apply(_char_dd)

	# Spielerliste-Header & Mindestgroesse
	_player_list.add_theme_constant_override("separation", 6)
	_player_list.custom_minimum_size = Vector2(0.0, 96.0)
	_player_list.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Action-Buttons im PixelMenuStyle
	var btn_row := _host_btn.get_parent() as HBoxContainer
	btn_row.add_theme_constant_override("separation", 12)
	PixelMenuStyle.apply_pixel_button(_host_btn, &"amber", 16, 52.0)
	PixelMenuStyle.apply_pixel_button(_join_btn, &"cyan", 16, 52.0)
	PixelMenuStyle.apply_pixel_button(_ready_btn, &"green", 16, 52.0)
	PixelMenuStyle.apply_pixel_button(_start_btn, &"amber", 16, 52.0)
	PixelMenuStyle.apply_pixel_button(_back_btn, &"danger", 16, 52.0)
	for b: Button in [_host_btn, _join_btn, _ready_btn, _start_btn, _back_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_hint_lbl = Label.new()
	_hint_lbl.text = _t("COOP_HINT_BAR", "[TAB / PFEILE] NAVIGATION  ·  [SPACE / ENTER] AKTION  ·  [ESC] HAUPTMENUE")
	_hint_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_hint_lbl)


## Koop ist Beta: WebRTC laeuft STUN-only (kein TURN — scheitert systematisch hinter
## CGNAT/Mobilfunk) und es gibt keine Host-Migration. Hinweis programmatisch ueber der
## Statuszeile einhaengen (kein .tscn-Edit), Text ueber die Loc-Tabelle.
func _setup_beta_notice() -> void:
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.08, 0.02, 0.88)
	sb.border_color = PixelMenuStyle.COL_AMBER
	sb.border_width_left = 4
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 14.0; sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0; sb.content_margin_bottom = 10.0
	box.add_theme_stylebox_override("panel", sb)

	_beta_lbl = Label.new()
	_beta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_beta_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_beta_lbl.add_theme_font_size_override("font_size", 13)
	_beta_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	_beta_lbl.text = "%s\n%s\n%s" % [Loc.t("COOP_BETA_NOTICE"), Loc.t("COOP_BETA_TURN"), Loc.t("COOP_BETA_HOST")]
	box.add_child(_beta_lbl)

	var vbox := _status.get_parent()
	vbox.add_child(box)
	vbox.move_child(box, _status.get_index())


## Koop-Internet: LAN/Internet-Umschalter programmatisch ueber die Join-Zeile einhaengen
## (kein .tscn-Edit). LAN = IP-Feld (default), Internet = Room-Code-Feld (WebRTC+Supabase).
func _setup_net_toggle() -> void:
	var row := HBoxContainer.new()
	row.name = "NetModeRow"
	row.add_theme_constant_override("separation", 14)

	_net_mode_lbl = Label.new()
	_net_mode_lbl.text = _t("COOP_NET_TOGGLE", "UEBERS INTERNET (ROOM-CODE)")
	_net_mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_mode_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_net_mode_lbl.add_theme_font_size_override("font_size", 14)
	_net_mode_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_PAPER)
	row.add_child(_net_mode_lbl)

	_net_toggle = CyberToggle.new()
	_net_toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_net_toggle.toggled.connect(_on_net_mode_toggled)
	row.add_child(_net_toggle)

	_net_state_lbl = Label.new()
	_net_state_lbl.text = _t("COOP_OFF", "AUS")
	_net_state_lbl.custom_minimum_size = Vector2(44.0, 0.0)
	_net_state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_net_state_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_net_state_lbl.add_theme_font_size_override("font_size", 14)
	_net_state_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	row.add_child(_net_state_lbl)

	var join_row := _ip_edit.get_parent()
	var vbox := join_row.get_parent()
	vbox.add_child(row)
	vbox.move_child(row, join_row.get_index())


func _on_net_mode_toggled(on: bool) -> void:
	_internet_mode = on
	_ip_edit.text = ""
	if _net_state_lbl:
		_net_state_lbl.text = _t("COOP_ON", "AN") if on else _t("COOP_OFF", "AUS")
		_net_state_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN if on else PixelMenuStyle.COL_STEEL_DIM)
	if _mode_badge:
		_mode_badge.text = _t("COOP_MODE_INTERNET", "[INTERNET · WEBRTC]") if on else _t("COOP_MODE_LAN", "[LAN · ENET]")
		_mode_badge.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN if on else PixelMenuStyle.COL_AMBER_BRIGHT)
	if on:
		_ip_label.text = _t("COOP_LBL_ROOM_CODE", "ROOM-CODE:")
		_ip_edit.placeholder_text = _t("COOP_PH_ROOM_CODE", "z.B. ABC234")
		_status.text = _t("COOP_STATUS_INET_HINT", "Internet-Modus: HOST erzeugt einen Code, Mitspieler tippen ihn bei BEITRETEN.")
	else:
		_ip_label.text = _t("COOP_LBL_HOST_IP", "HOST-IP:")
		_ip_edit.placeholder_text = "127.0.0.1"
		_status.text = _t("COOP_STATUS_LAN_HINT", "LAN-Modus: Host starten oder per IP beitreten.")


## Phase 3.3: Charakter-Dropdown aus ArenaBootstrap.ALL_CHARACTER_DATA, ueber der Spielerliste.
func _setup_character_picker() -> void:
	_char_dd = OptionButton.new()
	for i in ArenaBootstrap.ALL_CHARACTER_DATA.size():
		var cd: CharacterData = ArenaBootstrap.ALL_CHARACTER_DATA[i]
		if cd == null:
			continue
		_char_dd.add_item(cd.character_id.capitalize(), i)
		if cd.character_id == CoopManager.local_character_id:
			_char_dd.select(_char_dd.item_count - 1)
	_char_dd.item_selected.connect(_on_char_selected)
	var parent := _player_list.get_parent()
	parent.add_child(_char_dd)
	parent.move_child(_char_dd, _player_list.get_index())


func _on_char_selected(idx: int) -> void:
	var i := _char_dd.get_item_id(idx)
	if i < 0 or i >= ArenaBootstrap.ALL_CHARACTER_DATA.size():
		return
	var cd: CharacterData = ArenaBootstrap.ALL_CHARACTER_DATA[i]
	if cd:
		CoopManager.set_local_character(cd.character_id)


func _on_host() -> void:
	if SFX: SFX.play("menu_select", -6.0)
	if _internet_mode:
		var code := CoopManager.generate_room_code()
		if CoopManager.host_game_internet(code):
			_ip_edit.text = code
			_status.text = _t("COOP_STATUS_INET_HOST", "Internet-Host laeuft. Room-Code: %s — an Mitspieler weitergeben.") % code
		else:
			_status.text = _t("COOP_STATUS_INET_HOST_FAIL", "Internet-Host fehlgeschlagen (Supabase-Config fehlt?).")
	else:
		if CoopManager.host_game():
			_status.text = _t("COOP_STATUS_LAN_HOST", "Host laeuft. Deine LAN-IP: %s — an Mitspieler weitergeben.") % _local_ip()
		else:
			_status.text = _t("COOP_STATUS_LAN_HOST_FAIL", "Host-Start fehlgeschlagen.")
	_refresh()


var _starting: bool = false


func _on_join() -> void:
	if SFX: SFX.play("menu_select", -6.0)
	if CoopManager.is_coop():
		return
	if _internet_mode:
		var code := _ip_edit.text.strip_edges().to_upper()
		if code.is_empty():
			_status.text = _t("COOP_STATUS_ENTER_CODE", "Room-Code eingeben.")
			return
		_status.text = _t("COOP_STATUS_JOINING_INET", "Verbinde via Internet (Code %s) …") % code
		CoopManager.join_game_internet(code)
	else:
		var ip := _ip_edit.text.strip_edges()
		if ip.is_empty():
			ip = "127.0.0.1"
		_status.text = _t("COOP_STATUS_JOINING_LAN", "Verbinde zu %s …") % ip
		CoopManager.join_game(ip)
	_refresh()


func _on_connected() -> void:
	_status.text = _t("COOP_STATUS_CONNECTED_WAIT", "Verbunden. Auf Host warten.")
	_refresh()


func _on_failed(reason: String) -> void:
	_starting = false
	_is_ready = false
	if is_instance_valid(_ready_btn):
		_ready_btn.text = _t("COOP_BTN_READY", "BEREIT")
	_status.text = _t("COOP_STATUS_FAILED", "Verbindung fehlgeschlagen: %s") % reason
	_refresh()


func _on_session_ended(reason: String) -> void:
	_starting = false
	_is_ready = false
	if is_instance_valid(_ready_btn):
		_ready_btn.text = _t("COOP_BTN_READY", "BEREIT")
	_status.text = _t("COOP_STATUS_ENDED", "Sitzung beendet: %s") % reason
	_refresh()


func _on_ready() -> void:
	if SFX: SFX.play("menu_select", -6.0)
	# Phase 3.3: Ready-Toggle (Client) -> an Host gemeldet + an alle gespiegelt.
	_is_ready = not _is_ready
	CoopManager.set_local_ready(_is_ready)
	_ready_btn.text = _t("COOP_BTN_READY_ON", "BEREIT ✓") if _is_ready else _t("COOP_BTN_READY", "BEREIT")


func _on_start() -> void:
	if _starting:
		return
	if SFX: SFX.play("menu_select", -4.0)
	# Phase 3.3: echter Kampagnen-Start (statt Spielwiese). Host startet den Run + laedt arena[0].
	if _leaving or _starting or not CoopManager.is_host():
		return
	_starting = true
	if is_instance_valid(_start_btn):
		_start_btn.disabled = true
	var cid := String(CoopManager.local_character_id)
	if GameManager:
		for cd: CharacterData in ArenaBootstrap.ALL_CHARACTER_DATA:
			if cd != null and String(cd.character_id) == cid:
				GameManager.selected_character = cd
				break
	if RunManager:
		RunManager.force_reset_run()
		RunManager.start_run(StringName(cid))
	var first: String = RunManager.get_next_arena_scene() if RunManager else ""
	if first.is_empty():
		first = "res://scenes/arenas/arena_main.tscn"
	CoopManager.host_start_session(first)


var _leaving: bool = false


func _on_back() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	_starting = false
	if SFX: SFX.play("menu_select", -6.0)
	CoopManager.leave()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _refresh() -> void:
	var coop := CoopManager.is_coop()
	var host := CoopManager.is_host()
	_host_btn.disabled = coop
	_join_btn.disabled = coop
	_start_btn.visible = host
	# Phase 3.3: Start erst freigegeben, wenn alle Peers ready sind (und kein Start bereits laeuft).
	_start_btn.disabled = _starting or (host and not CoopManager.all_peers_ready())
	_ready_btn.visible = coop and not host
	_ready_btn.disabled = not coop
	if _char_dd:
		_char_dd.visible = coop
	if _net_toggle:
		_net_toggle.disabled = coop
	# Fokus retten, falls der aktuell fokussierte Button gerade deaktiviert/versteckt wurde
	var vp := get_viewport()
	if vp:
		var focused := vp.gui_get_focus_owner()
		var lost := focused == null or not focused.is_visible_in_tree() or (focused is BaseButton and (focused as BaseButton).disabled)
		if lost:
			for cand: Control in [_start_btn, _ready_btn, _host_btn, _back_btn]:
				if is_instance_valid(cand) and cand.is_visible_in_tree() and not (cand is BaseButton and (cand as BaseButton).disabled):
					cand.grab_focus.call_deferred()
					break
	# Spielerliste neu aufbauen (Name + Charakter + Ready) im PixelMenuStyle.
	for child in _player_list.get_children():
		child.queue_free()
	if CoopManager._peers.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = _t("COOP_EMPTY_PLAYERS", "// KEINE VERBUNDENEN MITARBEITER //")
		empty_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
		_player_list.add_child(empty_lbl)
		return
	var def_player := _t("COOP_PLAYER_DEFAULT", "Spieler")
	var host_tag := _t("COOP_TAG_HOST", "  (HOST)")
	var ready_tag := _t("COOP_TAG_READY", "  ✓ BEREIT")
	for pid in CoopManager._peers:
		var entry: Dictionary = CoopManager._peers[pid]
		var cid: String = entry.get("character_id", "klaus")
		var rdy: bool = entry.get("ready", false)
		var row := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.032, 0.052, 0.082, 0.90)
		rsb.border_color = PixelMenuStyle.COL_GREEN if rdy else Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.42)
		rsb.border_width_left = 3
		rsb.border_width_top = 1; rsb.border_width_right = 1; rsb.border_width_bottom = 1
		rsb.content_margin_left = 12.0; rsb.content_margin_right = 12.0
		rsb.content_margin_top = 7.0; rsb.content_margin_bottom = 7.0
		row.add_theme_stylebox_override("panel", rsb)
		var char_key := "CHAR_NAME_%s" % cid.to_upper()
		var char_tr := Loc.t(char_key) if Loc else char_key
		var char_disp := cid.replace("_", " ").to_upper() if char_tr == char_key else char_tr
		var lbl := Label.new()
		lbl.text = "▸ %s [%s]%s%s" % [entry.get("name", def_player), char_disp, host_tag if pid == 1 else "", ready_tag if rdy else ""]
		lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN_BRIGHT if rdy else PixelMenuStyle.COL_PAPER)
		row.add_child(lbl)
		_player_list.add_child(row)


func _local_ip() -> String:
	for addr in IP.get_local_addresses():
		# IPv4, kein Loopback.
		if addr.count(".") == 3 and not addr.begins_with("127."):
			return addr
	return "127.0.0.1"

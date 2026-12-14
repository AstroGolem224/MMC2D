## Koop-Lobby: Host starten / per IP joinen / Spielerliste / Ready / Start.
## Reiner Consumer von CoopManager-Signalen — keine eigene Netzwerk-Logik.
extends Control

@onready var _ip_edit: LineEdit = $Panel/VBox/JoinRow/IpEdit
@onready var _ip_label: Label = $Panel/VBox/JoinRow/IpLabel
@onready var _host_btn: Button = $Panel/VBox/ButtonRow/HostButton
@onready var _join_btn: Button = $Panel/VBox/ButtonRow/JoinButton
@onready var _ready_btn: Button = $Panel/VBox/ButtonRow/ReadyButton
@onready var _start_btn: Button = $Panel/VBox/ButtonRow/StartButton
@onready var _back_btn: Button = $Panel/VBox/ButtonRow/BackButton
@onready var _status: Label = $Panel/VBox/StatusLabel
@onready var _player_list: VBoxContainer = $Panel/VBox/PlayerList

## Phase 3.3: Charakter-Auswahl (programmatisch eingehängt) + lokaler Ready-Toggle.
var _char_dd: OptionButton
var _is_ready: bool = false
## Koop-Internet (WebRTC+Supabase): Toggle zwischen LAN (IP) und Internet (Room-Code).
var _internet_mode: bool = false
var _net_toggle: CheckButton

func _ready() -> void:
	_host_btn.pressed.connect(_on_host)
	_join_btn.pressed.connect(_on_join)
	_ready_btn.pressed.connect(_on_ready)
	_start_btn.pressed.connect(_on_start)
	_back_btn.pressed.connect(_on_back)

	CoopManager.lobby_changed.connect(_refresh)
	CoopManager.connection_succeeded.connect(_on_connected)
	CoopManager.connection_failed.connect(_on_failed)
	CoopManager.session_ended.connect(_on_session_ended)

	_status.text = "Bereit. Host starten oder per IP beitreten."
	_setup_beta_notice()
	_setup_character_picker()
	_setup_net_toggle()
	_refresh()

## STAB-101 (GC-01): CoopManager (Autoload) ueberlebt diese szenengebundene Lobby — Connections
## beim Szenenwechsel trennen, sonst haengt jeder Lobby-Besuch tote Closures an den Autoload.
func _exit_tree() -> void:
	if CoopManager:
		if CoopManager.lobby_changed.is_connected(_refresh):
			CoopManager.lobby_changed.disconnect(_refresh)
		if CoopManager.connection_succeeded.is_connected(_on_connected):
			CoopManager.connection_succeeded.disconnect(_on_connected)
		if CoopManager.connection_failed.is_connected(_on_failed):
			CoopManager.connection_failed.disconnect(_on_failed)
		if CoopManager.session_ended.is_connected(_on_session_ended):
			CoopManager.session_ended.disconnect(_on_session_ended)

## Koop ist Beta: WebRTC laeuft STUN-only (kein TURN — scheitert systematisch hinter
## CGNAT/Mobilfunk) und es gibt keine Host-Migration. Hinweis programmatisch ueber der
## Statuszeile einhaengen (kein .tscn-Edit), Text ueber die Loc-Tabelle.
func _setup_beta_notice() -> void:
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.15))
	lbl.text = "%s\n%s\n%s" % [Loc.t("COOP_BETA_NOTICE"), Loc.t("COOP_BETA_TURN"), Loc.t("COOP_BETA_HOST")]
	var vbox := _status.get_parent()
	vbox.add_child(lbl)
	vbox.move_child(lbl, _status.get_index())

## Koop-Internet: LAN/Internet-Umschalter programmatisch über die Join-Zeile einhängen
## (kein .tscn-Edit). LAN = IP-Feld (default), Internet = Room-Code-Feld (WebRTC+Supabase).
func _setup_net_toggle() -> void:
	_net_toggle = CheckButton.new()
	_net_toggle.text = "Übers Internet (Room-Code)"
	_net_toggle.toggled.connect(_on_net_mode_toggled)
	var join_row := _ip_edit.get_parent()
	var vbox := join_row.get_parent()
	vbox.add_child(_net_toggle)
	vbox.move_child(_net_toggle, join_row.get_index())

func _on_net_mode_toggled(on: bool) -> void:
	_internet_mode = on
	_ip_edit.text = ""
	if on:
		_ip_label.text = "Room-Code:"
		_ip_edit.placeholder_text = "z.B. ABC234"
		_status.text = "Internet-Modus: HOST erzeugt einen Code, Mitspieler tippen ihn bei BEITRETEN."
	else:
		_ip_label.text = "Host-IP:"
		_ip_edit.placeholder_text = "127.0.0.1"
		_status.text = "LAN-Modus: Host starten oder per IP beitreten."

## Phase 3.3: Charakter-Dropdown aus ArenaBootstrap.ALL_CHARACTER_DATA, über der Spielerliste.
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
	if _internet_mode:
		var code := CoopManager.generate_room_code()
		if CoopManager.host_game_internet(code):
			_ip_edit.text = code
			_status.text = "Internet-Host läuft. Room-Code: %s — an Mitspieler weitergeben." % code
		else:
			_status.text = "Internet-Host fehlgeschlagen (Supabase-Config fehlt?)."
	else:
		if CoopManager.host_game():
			_status.text = "Host läuft. Deine LAN-IP: %s — an Mitspieler weitergeben." % _local_ip()
		else:
			_status.text = "Host-Start fehlgeschlagen."
	_refresh()

func _on_join() -> void:
	if _internet_mode:
		var code := _ip_edit.text.strip_edges().to_upper()
		if code.is_empty():
			_status.text = "Room-Code eingeben."
			return
		_status.text = "Verbinde via Internet (Code %s) …" % code
		CoopManager.join_game_internet(code)
	else:
		var ip := _ip_edit.text.strip_edges()
		if ip.is_empty():
			ip = "127.0.0.1"
		_status.text = "Verbinde zu %s …" % ip
		CoopManager.join_game(ip)

func _on_connected() -> void:
	_status.text = "Verbunden. Auf Host warten."
	_refresh()

func _on_failed(reason: String) -> void:
	_status.text = "Verbindung fehlgeschlagen: %s" % reason
	_refresh()

func _on_session_ended(reason: String) -> void:
	_status.text = "Sitzung beendet: %s" % reason
	_refresh()

func _on_ready() -> void:
	# Phase 3.3: Ready-Toggle (Client) → an Host gemeldet + an alle gespiegelt.
	_is_ready = not _is_ready
	CoopManager.set_local_ready(_is_ready)
	_ready_btn.text = "Bereit ✓" if _is_ready else "Bereit"

func _on_start() -> void:
	# Phase 3.3: echter Kampagnen-Start (statt Spielwiese). Host startet den Run + lädt arena[0].
	# Per-Peer-Charaktere kommen via _broadcast_peer_list (in host_start_session) auf allen Peers an.
	if not CoopManager.is_host():
		return
	if RunManager and not RunManager._run_active:
		RunManager.start_run(StringName(CoopManager.local_character_id))
	# start_run setzt nur arena_index; die Szene kommt aus get_next_arena_scene() (ARENA_SEQUENCE[0]).
	var first: String = RunManager.get_next_arena_scene() if RunManager else ""
	if first.is_empty():
		first = "res://scenes/arenas/arena_main.tscn"
	CoopManager.host_start_session(first)

func _on_back() -> void:
	CoopManager.leave()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _refresh() -> void:
	var coop := CoopManager.is_coop()
	var host := CoopManager.is_host()
	_host_btn.disabled = coop
	_join_btn.disabled = coop
	_start_btn.visible = host
	# Phase 3.3: Start erst freigegeben, wenn alle Peers ready sind.
	_start_btn.disabled = host and not CoopManager.all_peers_ready()
	_ready_btn.visible = coop and not host
	_ready_btn.disabled = not coop
	if _char_dd:
		_char_dd.visible = coop
	# Modus nicht mitten in einer Session umschaltbar.
	if _net_toggle:
		_net_toggle.disabled = coop
	# Spielerliste neu aufbauen (Name + Charakter + Ready).
	for child in _player_list.get_children():
		child.queue_free()
	for pid in CoopManager._peers:
		var entry: Dictionary = CoopManager._peers[pid]
		var cid: String = entry.get("character_id", "klaus")
		var rdy: bool = entry.get("ready", false)
		var lbl := Label.new()
		lbl.text = "• %s [%s]%s%s" % [entry.get("name", "Spieler"), cid.capitalize(), "  (Host)" if pid == 1 else "", "  ✓ bereit" if rdy else ""]
		_player_list.add_child(lbl)

func _local_ip() -> String:
	for addr in IP.get_local_addresses():
		# IPv4, kein Loopback.
		if addr.count(".") == 3 and not addr.begins_with("127."):
			return addr
	return "127.0.0.1"

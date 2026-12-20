## Upgrade-Auswahl nach Raum-Clear: 1 aus 3, Spiel pausiert bis zur Auswahl.
## PROCESS_MODE_ALWAYS, damit UI bei get_tree().paused = true noch reagiert.
## Phase-4-Refaktor: Karten werden via PowerupCard.instantiate() + CardView erzeugt.
extends Control

signal upgrade_chosen(upgrade_data: UpgradeData)

const FROSTED_GLASS_SHADER := preload("res://assets/shaders/frosted_glass.gdshader")

const POWERUP_CARD_SCENE: PackedScene = preload("res://scenes/ui/cards/powerup_card.tscn")

const MAX_CARDS: int = 4

@onready var _overlay: ColorRect = $Overlay
@onready var _title: Label = $CenterContainer/OuterVBox/TitleLabel
@onready var _sub: Label = $CenterContainer/OuterVBox/SubLabel
@onready var _cards_hbox: HBoxContainer = $CenterContainer/OuterVBox/CardsHBox

var _choices: Array[UpgradeData] = []
var _card_roots: Array[Control] = []
var _card_tweens: Array = []
var _weapon_choices: Array[Resource] = []
var _mode: String = "upgrade"
## Angebots-Warteschlange: mehrere Level-Ups in einem Frame (z.B. Boss-XP-Sprung
## ueber eine %5-Grenze) feuern synchron mehrere *_offered-Signale. Ohne Queue
## ueberschreibt das spaetere Angebot das fruehere → das Waffen-Angebot (Level %5)
## verschwand hinter dem direkt folgenden Upgrade-Angebot. Eintraege: {kind, payload}.
var _pending_offers: Array[Dictionary] = []
var _recycle_btn: Button = null
var _focused_index: int = -1
var _input_enabled: bool = false
var _offer_epoch: int = 0
var _hint_label: Label = null

## M4-D.4: Koop-Verdrahtung — lokaler Spieler dieses Peers.
var _coop_local_player: Node = null

## RENDER-305: Frosted-Glass-Material wird einmalig gecacht und nur bei
## aktivem Postprocess am Overlay verwendet (siehe _apply_overlay_effect).
var _frosted_material: ShaderMaterial = null

## Flat-Tint-Farbe des Overlays (Low-End-Fallback ohne Shader).
## Wird auch als tint-Uniform des Shaders gespiegelt, damit der Look identisch bleibt.
const OVERLAY_TINT := Color(0.031, 0.051, 0.075, 0.88)


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _cards_hbox:
		_cards_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_apply_overlay_effect()
	_style_header()
	if EventBus:
		EventBus.upgrade_choice_offered.connect(_on_choices_offered)
		EventBus.weapon_choice_offered.connect(_on_weapons_offered)
	## M4-D.4: Im Koop zusaetzlich den lokalen Spieler finden + an dessen
	## coop_upgrade_offered haengen. Deferred, weil die Arena-Player erst in
	## WaveArenaMain._ready() gespawnt werden (nach diesem _ready()).
	if CoopManager.is_coop():
		call_deferred("_coop_connect_local_player")
	_build_cards()
	_build_input_hints()
	_build_recycle_button()
	if Loc and Loc.has_signal(&"language_changed") and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_fit_cards_to_viewport):
		vp.size_changed.connect(_fit_cards_to_viewport)
	_fit_cards_to_viewport()


## STAB-101: Autoload- und Viewport-Connections beim Szenenwechsel sauber trennen.
func _exit_tree() -> void:
	_offer_epoch += 1
	_input_enabled = false
	_pending_offers.clear()
	for i in range(_card_tweens.size()):
		if _card_tweens[i] and is_instance_valid(_card_tweens[i]):
			(_card_tweens[i] as Tween).kill()
		_card_tweens[i] = null
	if visible:
		visible = false
		_set_crt_haze(true)
		var tree := get_tree()
		if tree and not CoopManager.is_coop() and not (OptionsMenu and OptionsMenu.visible):
			tree.paused = false
	var vp := get_viewport()
	if vp and vp.size_changed.is_connected(_fit_cards_to_viewport):
		vp.size_changed.disconnect(_fit_cards_to_viewport)
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if EventBus:
		if EventBus.upgrade_choice_offered.is_connected(_on_choices_offered):
			EventBus.upgrade_choice_offered.disconnect(_on_choices_offered)
		if EventBus.weapon_choice_offered.is_connected(_on_weapons_offered):
			EventBus.weapon_choice_offered.disconnect(_on_weapons_offered)
	## M4-D.4: Koop-Verbindung loesen.
	if _coop_local_player and is_instance_valid(_coop_local_player):
		if _coop_local_player.has_signal("coop_upgrade_offered") and \
				_coop_local_player.coop_upgrade_offered.is_connected(_on_coop_upgrade_offered):
			_coop_local_player.coop_upgrade_offered.disconnect(_on_coop_upgrade_offered)
		if _coop_local_player.has_signal("coop_weapon_offered") and \
				_coop_local_player.coop_weapon_offered.is_connected(_on_coop_weapon_offered):
			_coop_local_player.coop_weapon_offered.disconnect(_on_coop_weapon_offered)


func _on_language_changed(_lang: String) -> void:
	_update_input_hints()
	if _recycle_btn and is_instance_valid(_recycle_btn):
		_recycle_btn.text = Loc.t("UPGRADE_RECYCLE")


## M4-D.4: Deferred — laeuft am Frame-Ende, nach dem vollstaendigen _ready()-Cascade
## der Arena (inkl. Player-Spawn). Sucht den lokalen Spieler dieses Peers + verbindet
## sein coop_upgrade_offered-Signal.
func _coop_connect_local_player() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if not tree:
		return
	for p: Variant in tree.get_nodes_in_group("player"):
		if is_instance_valid(p) and p is Node and (p as Node).has_method("_is_my_coop_player") and bool((p as Node).call("_is_my_coop_player")):
			_coop_local_player = p as Node
			break
	if is_instance_valid(_coop_local_player) and _coop_local_player.has_signal("coop_upgrade_offered"):
		if not _coop_local_player.coop_upgrade_offered.is_connected(_on_coop_upgrade_offered):
			_coop_local_player.coop_upgrade_offered.connect(_on_coop_upgrade_offered)
	if is_instance_valid(_coop_local_player) and _coop_local_player.has_signal("coop_weapon_offered"):
		if not _coop_local_player.coop_weapon_offered.is_connected(_on_coop_weapon_offered):
			_coop_local_player.coop_weapon_offered.connect(_on_coop_weapon_offered)


## M4-D.4: Koop-Level-Up-Angebot empfangen. upgrade_ids (StringNames als Strings) →
## UpgradeData via Registry-Pool → normaler _on_choices_offered-Flow.
func _on_coop_upgrade_offered(upgrade_ids: PackedStringArray) -> void:
	var choices: Array[Resource] = []
	for id in upgrade_ids:
		var ud := _coop_lookup_upgrade(id)
		if ud:
			choices.append(ud)
	if not choices.is_empty():
		_on_choices_offered(choices)
	elif is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_upgrade"):
		# Kein gültiges Upgrade auflösbar → Host-Offer freigeben, damit die Queue nicht blockiert.
		_coop_local_player.coop_pick_upgrade("")


func _on_coop_weapon_offered(weapon_ids: PackedStringArray) -> void:
	var choices: Array[Resource] = []
	for id in weapon_ids:
		var wd := _coop_lookup_weapon(id)
		if wd:
			choices.append(wd)
	if not choices.is_empty():
		_on_weapons_offered(choices)
	elif is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_weapon"):
		# Keine gültige Waffe auflösbar → Recycle-Fallback auf Upgrade-Angebot.
		_coop_local_player.coop_pick_weapon("")


func _coop_lookup_weapon(id: String) -> WeaponData:
	for wd: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		if wd and String(wd.weapon_id) == id:
			return wd
	return null


## M4-D.4: id -> UpgradeData direkt via UpgradeRegistry (GC-02: Pool-Cache liegt
## zentral als static var in der Registry, kein eigener Cache-Mechanismus mehr).
func _coop_lookup_upgrade(id: String) -> UpgradeData:
	for ud in UpgradeRegistry.build_standard_pool():
		if String(ud.upgrade_id) == id:
			return ud
	for ud in UpgradeRegistry.build_unique_pool():
		if String(ud.upgrade_id) == id:
			return ud
	return null


## M4-B: Koop pausiert NICHT global (sonst frieren alle Spieler ein, wenn einer levelt).
## Im SP exakt wie bisher (get_tree().paused). Das Overlay hat ohnehin PROCESS_MODE_ALWAYS.
func _set_tree_paused(p: bool) -> void:
	if not CoopManager.is_coop() and is_inside_tree():
		get_tree().paused = p


## Roten Magenta-Haze im globalen CRT-Overlay aus-/einschalten.
## Während der Upgrade-/Weapon-Auswahl wirkt der Haze gegen den dunklen
## Overlay-Hintergrund als störender roter Schimmer.
func _set_crt_haze(enabled: bool) -> void:
	var fx := get_node_or_null("/root/MMCFxOverlay")
	if fx and fx.has_method("set_crt_haze_enabled"):
		fx.set_crt_haze_enabled(enabled)


## Skaliert den Kartenstrip runter, wenn das Viewport zu schmal für 4 Karten ist.
## 4×399 + 3×20 = 1656 benötigt — darunter wird skaliert.
func _fit_cards_to_viewport() -> void:
	if not _cards_hbox:
		return
	var vp := get_viewport()
	if not vp:
		return
	var vp_w := float(vp.get_visible_rect().size.x)
	const REQUIRED := 1656.0
	const HORIZONTAL_MARGIN := 64.0   # Puffer für Rand + Center-Container
	var available := vp_w - HORIZONTAL_MARGIN
	var scale_factor := 1.0
	if available < REQUIRED:
		scale_factor = maxf(0.6, available / REQUIRED)
	_cards_hbox.scale = Vector2(scale_factor, scale_factor)
	_cards_hbox.pivot_offset = _cards_hbox.size * 0.5


## RENDER-305: Setzt den Overlay-Effekt hinter dem Upgrade-/Weapon-Screen.
## High/Medium (Postprocess an): Frosted-Glass-Shader blurt das Gameplay dahinter.
## Low (Postprocess aus): byte-identischer Flat-Tint wie zuvor, kein Material,
## kein SCREEN_TEXTURE-/BackBuffer-Kostenpunkt.
func _apply_overlay_effect() -> void:
	var heavy := SettingsManager and SettingsManager.get_postprocess_enabled()
	if heavy:
		_overlay.material = _get_frosted_material()
		# Der Shader liefert das fertige RGB (Blur + Tint) und multipliziert mit COLOR.a.
		# Daher muss die ColorRect voll opak gezeichnet werden (alpha = 1.0), sonst
		# wird der Blur weggeblendet. Die Tönung steckt komplett im Shader-Uniform.
		_overlay.color = Color(1.0, 1.0, 1.0, 1.0)
	else:
		# Low-End-Pfad: exakt das alte Verhalten — Flat-Tint, kein Shader.
		_overlay.material = null
		_overlay.color = OVERLAY_TINT


## Lazily erzeugtes, wiederverwendetes ShaderMaterial (nicht pro Show neu allozieren).
func _get_frosted_material() -> ShaderMaterial:
	if _frosted_material == null:
		_frosted_material = ShaderMaterial.new()
		_frosted_material.shader = FROSTED_GLASS_SHADER
		_frosted_material.set_shader_parameter("blur_radius", 3.0)
		# Tönung an den alten Flat-Tint angleichen, damit der Look identisch bleibt.
		_frosted_material.set_shader_parameter("tint", OVERLAY_TINT)
	return _frosted_material


func _style_header() -> void:
	var outer_vbox := $CenterContainer/OuterVBox as VBoxContainer
	if outer_vbox and outer_vbox.get_node_or_null("PixelHazardTop") == null:
		var hz := PixelMenuStyle.make_hazard_bar(10.0)
		hz.name = "PixelHazardTop"
		hz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer_vbox.add_child(hz)
		outer_vbox.move_child(hz, 0)
	_title.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_title.add_theme_font_size_override("font_size", 38)
	_title.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	_title.add_theme_constant_override("outline_size", 4)
	_title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.96))
	_sub.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_sub.add_theme_font_size_override("font_size", 16)
	_sub.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN_BRIGHT)
	if outer_vbox and outer_vbox.get_node_or_null("PixelHeaderDiv") == null:
		var div := PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.42))
		div.name = "PixelHeaderDiv"
		outer_vbox.add_child(div)
		outer_vbox.move_child(div, _sub.get_index() + 1)


func _build_cards() -> void:
	_card_tweens.resize(MAX_CARDS)
	for i in range(MAX_CARDS):
		var card := _make_card(i)
		_card_roots.append(card)
		_cards_hbox.add_child(card)


## Erzeugt den Shell-Container für einen Karten-Slot.
## Die eigentliche Karten-UI kommt per _populate_card / _populate_weapon_card
## als PowerupCard-Instanz rein.
func _make_card(index: int) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(399, 482)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var idx := index
	card.mouse_entered.connect(func() -> void: _on_card_hover(idx, true))
	card.mouse_exited.connect(func() -> void: _on_card_hover(idx, false))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_on_choice_clicked(idx)
	)

	return card


func _on_choices_offered(choices: Array[Resource]) -> void:
	# Bereits ein Angebot offen → einreihen statt ueberschreiben (siehe _pending_offers).
	if visible:
		_pending_offers.append({"kind": "upgrade", "payload": choices})
		return
	_mode = "upgrade"
	if _recycle_btn:
		_recycle_btn.visible = false
	_choices.clear()
	var is_coop := CoopManager != null and CoopManager.is_coop()
	for c: Resource in choices:
		if c is UpgradeData:
			var ud := c as UpgradeData
			# Im Koop sind Angebote host-autoritativ — lokale MetaProgression-Filterung
			# duerfte keinen Host-Unique wegfiltern und die Offer-Queue blockieren.
			if not is_coop and ud.rarity == UpgradeData.Rarity.UNIQUE and MetaProgression and not MetaProgression.is_unique_unlocked(ud.upgrade_id):
				continue
			_choices.append(ud)

	if _choices.is_empty():
		if is_coop and is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_upgrade"):
			_coop_local_player.coop_pick_upgrade("")
		_advance_room()
		return

	# Mehr Choices als Karten-Slots (RAM-Extra-Slot + Unique-Queue): auf sichtbare
	# Slots cappen, sonst entsteht eine unsichtbare, per Gamepad waehlbare Karte.
	# Uniques aus dem Overflow vorher in den sichtbaren Bereich tauschen.
	var max_slots := _card_roots.size()
	if _choices.size() > max_slots:
		for i in range(max_slots, _choices.size()):
			if _choices[i].rarity == UpgradeData.Rarity.UNIQUE:
				for j in range(max_slots):
					if _choices[j].rarity != UpgradeData.Rarity.UNIQUE:
						var tmp := _choices[j]
						_choices[j] = _choices[i]
						_choices[i] = tmp
						break
		_choices.resize(max_slots)

	# Pruefe ob ein UNIQUE in der Auswahl ist
	var has_unique := false
	for c in _choices:
		if c.rarity == UpgradeData.Rarity.UNIQUE:
			has_unique = true
			break

	for i in range(_card_roots.size()):
		if i < _choices.size():
			_populate_card(i, _choices[i])
			var card_i := _card_roots[i]
			card_i.visible = true
			var base_alpha := 1.0
			if has_unique and _choices[i].rarity != UpgradeData.Rarity.UNIQUE:
				base_alpha = 0.4
			card_i.modulate = Color(1.0, 1.0, 1.0, base_alpha)
			card_i.set_meta(&"_base_alpha", base_alpha)
		else:
			var unused := _card_roots[i]
			unused.visible = false
			unused.modulate = Color.WHITE
			unused.scale = Vector2.ONE

	_apply_overlay_effect()  # RENDER-305: Postprocess-Setting kann sich zur Laufzeit geändert haben.
	visible = true
	_set_tree_paused(true)
	_input_enabled = false
	_set_crt_haze(false)
	_update_input_hints()
	_set_focus(0)
	_entrance_done()


func _populate_card(index: int, data: UpgradeData) -> void:
	var card := _card_roots[index]
	card.set_meta("upgrade_id", data.upgrade_id)

	# Alte PowerupCard-Instanz entfernen (Focus-Rahmen behalten)
	for child in card.get_children():
		if child.name != "FocusBorder":
			child.queue_free()

	var powerup_card := POWERUP_CARD_SCENE.instantiate() as PowerupCard
	card.add_child(powerup_card)
	card.move_child(powerup_card, 0)
	powerup_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	powerup_card.setup(CardView.from_upgrade(data))
	_ensure_focus_border(card)
	_build_synergy_pill(card, data)

	_reset_card_transform(card)


func _get_local_upgrade_manager() -> UpgradeManager:
	if CoopManager and CoopManager.is_coop() and is_instance_valid(_coop_local_player):
		for child in _coop_local_player.get_children():
			if child is UpgradeManager:
				return child as UpgradeManager
	var tree := get_tree()
	if tree:
		var node := tree.get_first_node_in_group(&"upgrade_manager")
		if node is UpgradeManager:
			return node as UpgradeManager
	return null


func _build_synergy_pill(card: Control, data: UpgradeData) -> void:
	var um := _get_local_upgrade_manager()
	if um == null or data == null:
		return
	var tag_idx: int = int(data.primary_tag)
	var cur: int = um.get_tag_count(data.primary_tag)
	var next_count: int = cur + 1
	var tag_key := "TAG_%s" % CardView._TAG_NAMES[clampi(tag_idx, 0, CardView._TAG_NAMES.size() - 1)]
	var tag_name := Loc.t(tag_key) if Loc else CardView._TAG_NAMES[clampi(tag_idx, 0, CardView._TAG_NAMES.size() - 1)]
	var is_glitch := data.primary_tag == UpgradeData.Tag.GLITCH
	var triggers_now := (not is_glitch and next_count % 3 == 0) or (is_glitch and next_count == 3)
	var label_text := ""
	if is_glitch:
		if cur >= 3:
			label_text = (Loc.t("SYNERGY_ACTIVE_BADGE") % [tag_name, cur]) if Loc else ("%s · %d" % [tag_name, cur])
		elif next_count == 3:
			label_text = (Loc.t("SYNERGY_CAPSTONE_BADGE") % [tag_name, cur, next_count]) if Loc else ("★ %s %d→%d · CAPSTONE!" % [tag_name, cur, next_count])
		else:
			label_text = (Loc.t("SYNERGY_COUNT_BADGE") % [tag_name, cur]) if Loc else ("%s · %d/3" % [tag_name, cur])
	else:
		if triggers_now:
			label_text = (Loc.t("SYNERGY_NEXT_BADGE") % [tag_name, cur, next_count]) if Loc else ("★ %s %d→%d · SYNERGIE!" % [tag_name, cur, next_count])
		else:
			label_text = (Loc.t("SYNERGY_COUNT_BADGE") % [tag_name, cur % 3]) if Loc else ("%s · %d/3" % [tag_name, cur % 3])

	var tag_col: Color = CardColors.tag_color(tag_idx)
	var pill := PanelContainer.new()
	pill.name = "SynergyPill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 1.0
	pill.anchor_bottom = 1.0
	pill.offset_left = -152.0
	pill.offset_right = 152.0
	pill.offset_top = -26.0
	pill.offset_bottom = 2.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(tag_col.r * 0.28, tag_col.g * 0.28, tag_col.b * 0.28, 0.98) if triggers_now else Color(0.05, 0.06, 0.10, 0.96)
	sb.border_color = tag_col if triggers_now else Color(tag_col.r, tag_col.g, tag_col.b, 0.78)
	sb.set_border_width_all(2 if triggers_now else 1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", tag_col.lightened(0.35) if triggers_now else tag_col)
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	pill.add_child(lbl)
	card.add_child(pill)


func _animate_entry() -> void:
	_entrance_done()


## Kurzes Input-Delay + Release-Guard: im Kampf gehaltenes Space (= Dash) / Enter / Klick
## darf nicht in den frisch geoeffneten Screen durchschlagen.
func _entrance_done() -> void:
	if not is_inside_tree():
		return
	_offer_epoch += 1
	var my_epoch: int = _offer_epoch
	await get_tree().create_timer(0.15, true).timeout
	while is_instance_valid(self) and is_inside_tree() and visible and _offer_epoch == my_epoch and (
		Input.is_physical_key_pressed(KEY_SPACE) or Input.is_action_pressed(&"ui_accept")
	):
		await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree() or not visible or _offer_epoch != my_epoch:
		return
	_input_enabled = true


func _on_card_hover(index: int, is_hovering: bool) -> void:
	if index >= _card_roots.size():
		return
	if is_hovering:
		_set_focus(index)


func _on_choice_clicked(index: int) -> void:
	if not _input_enabled:
		return
	if _mode == "weapon":
		if index < 0 or index >= _weapon_choices.size():
			return
		_input_enabled = false
		_offer_epoch += 1
		var chosen_w := _weapon_choices[index] as WeaponData
		visible = false
		_set_tree_paused(false)
		_set_crt_haze(true)
		if CoopManager.is_coop() and is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_weapon") and chosen_w != null:
			_coop_local_player.coop_pick_weapon(String(chosen_w.weapon_id))
		elif EventBus:
			EventBus.weapon_chosen.emit(_weapon_choices[index])
		if not CoopManager.is_coop():
			_advance_room()
		_process_next_offer()
		return
	if index < 0 or index >= _choices.size():
		return
	_input_enabled = false
	_offer_epoch += 1
	var chosen := _choices[index]
	visible = false
	_set_tree_paused(false)
	_set_crt_haze(true)
	## M4-D.4: Im Koop Wahl an den lokalen Spieler schicken (→ Host via RPC → apply_chosen).
	## SP-Pfad (is_coop false) unveraendert.
	if CoopManager.is_coop() and is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_upgrade"):
		_coop_local_player.coop_pick_upgrade(String(chosen.upgrade_id))
		## M5-Politur: gewähltes Mod sofort ins lokale HUD-Powerup-Panel (im Koop feuert kein
		## globales upgrade_collected — die Wahl liegt hier vor, also optimistisch direkt anzeigen).
		var tree := get_tree()
		var hud := tree.get_first_node_in_group("mmc_hud") if tree else null
		if hud and hud.has_method("notify_coop_upgrade"):
			hud.notify_coop_upgrade(chosen)
	else:
		upgrade_chosen.emit(chosen)
		if EventBus:
			EventBus.upgrade_collected.emit(chosen)
	## M4-D.4: Im Koop kein _advance_room() — das ist SP-Room-Clear-Logik.
	if not CoopManager.is_coop():
		_advance_room()
	_process_next_offer()


func _build_input_hints() -> void:
	_hint_label = Label.new()
	_hint_label.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var outer_vbox := $CenterContainer/OuterVBox
	outer_vbox.add_child(_hint_label)
	_update_input_hints()


func _update_input_hints() -> void:
	if not _hint_label:
		return
	var can_skip := _mode == "weapon" and _recycle_btn != null and _recycle_btn.visible
	if GamepadManager and GamepadManager.using_gamepad():
		_hint_label.text = Loc.t("UPGRADE_HINT_GAMEPAD" if can_skip else "UPGRADE_HINT_GAMEPAD_NOSKIP")
	else:
		_hint_label.text = Loc.t("UPGRADE_HINT_KB" if can_skip else "UPGRADE_HINT_KB_NOSKIP")


func _build_recycle_button() -> void:
	_recycle_btn = Button.new()
	_recycle_btn.focus_mode = Control.FOCUS_NONE
	_recycle_btn.text = Loc.t("UPGRADE_RECYCLE")
	_recycle_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_recycle_btn.custom_minimum_size = Vector2(360.0, 54.0)
	PixelMenuStyle.apply_pixel_button(_recycle_btn, &"green", 18, 54.0)
	_recycle_btn.visible = false
	_recycle_btn.pressed.connect(_on_recycle_pressed)
	var outer_vbox := $CenterContainer/OuterVBox
	outer_vbox.add_child(_recycle_btn)


## Returns the StringName IDs of weapons the player currently holds.
## Uses group lookup so it works from any scene context.
func _get_player_weapon_ids() -> Array[StringName]:
	var player: Node = null
	if CoopManager.is_coop() and is_instance_valid(_coop_local_player):
		player = _coop_local_player
	elif is_inside_tree():
		player = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		return []
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	if not wm:
		return []
	return wm.get_weapon_ids()


func _on_weapons_offered(weapons: Array[Resource]) -> void:
	# Bereits ein Angebot offen → einreihen statt ueberschreiben (siehe _pending_offers).
	if visible:
		_pending_offers.append({"kind": "weapon", "payload": weapons})
		return
	_mode = "weapon"
	_weapon_choices.clear()
	var owned := _get_player_weapon_ids()
	for w in weapons:
		if w is WeaponData:
			var wd := w as WeaponData
			if wd.weapon_id in owned:
				continue  # already owned – skip silently
			# Defense-in-depth: gesperrte Waffen aus dem Unlock-Shop niemals anzeigen.
			if MetaProgression and not MetaProgression.has_weapon_unlocked(wd.weapon_id):
				continue
			_weapon_choices.append(w)

	# Alle angebotenen Waffen bereits owned oder gesperrt → Fallback auf normale Powerups.
	if _weapon_choices.is_empty():
		if CoopManager.is_coop() and is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_weapon"):
			_coop_local_player.coop_pick_weapon("")
		elif EventBus:
			EventBus.weapon_choice_recycled.emit()
		return

	var max_slots := _card_roots.size()
	if _weapon_choices.size() > max_slots:
		_weapon_choices.resize(max_slots)

	for i in range(_card_roots.size()):
		if i < _weapon_choices.size() and _weapon_choices[i] is WeaponData:
			_populate_weapon_card(i, _weapon_choices[i] as WeaponData)
			var cw := _card_roots[i]
			cw.visible = true
			cw.modulate = Color.WHITE
			cw.set_meta(&"_base_alpha", 1.0)
		else:
			var unused_w := _card_roots[i]
			unused_w.visible = false
			unused_w.modulate = Color.WHITE
			unused_w.scale = Vector2.ONE

	if _recycle_btn:
		_recycle_btn.visible = true
	_apply_overlay_effect()  # RENDER-305: Postprocess-Setting kann sich zur Laufzeit geändert haben.
	visible = true
	_set_tree_paused(true)
	_input_enabled = false
	_set_crt_haze(false)
	_update_input_hints()
	_set_focus(0)
	_animate_entry()


func _populate_weapon_card(index: int, wd: WeaponData) -> void:
	var card := _card_roots[index]
	card.set_meta("upgrade_id", &"")

	# Alte PowerupCard-Instanz entfernen (Focus-Rahmen behalten)
	for child in card.get_children():
		if child.name != "FocusBorder":
			child.queue_free()

	var powerup_card := POWERUP_CARD_SCENE.instantiate() as PowerupCard
	card.add_child(powerup_card)
	card.move_child(powerup_card, 0)
	powerup_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	powerup_card.setup(CardView.from_weapon(wd))
	_ensure_focus_border(card)

	_reset_card_transform(card)


func _on_recycle_pressed() -> void:
	if not _input_enabled:
		return
	_input_enabled = false
	_offer_epoch += 1
	visible = false
	_set_tree_paused(false)
	_set_crt_haze(true)
	if Achievements:
		Achievements.notify_offer_declined()
	if CoopManager.is_coop() and is_instance_valid(_coop_local_player) and _coop_local_player.has_method("coop_pick_weapon"):
		_coop_local_player.coop_pick_weapon("")
	elif EventBus:
		EventBus.weapon_choice_recycled.emit()
	_process_next_offer()


func _advance_room() -> void:
	if EventBus:
		EventBus.advance_room_requested.emit()


## Naechstes eingereihtes Angebot anzeigen, sobald das aktuelle aufgeloest ist.
## No-op wenn ein Angebot offen ist (visible) oder die Queue leer ist.
func _process_next_offer() -> void:
	if visible or _pending_offers.is_empty():
		return
	var next: Dictionary = _pending_offers.pop_front()
	if next.get("kind", "") == "weapon":
		_on_weapons_offered(next["payload"])
	else:
		_on_choices_offered(next["payload"])


## Tastatur- (A/D + Space, Pfeile + Enter) & Gamepad-Navigation
func _unhandled_input(event: InputEvent) -> void:
	if not visible or (OptionsMenu and OptionsMenu.visible):
		return
	var count := _choices.size() if _mode == "upgrade" else _weapon_choices.size()
	if count == 0:
		return
	if event.is_echo():
		return
	var is_left := event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left") or _is_phys_key(event, KEY_A)
	var is_right := event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right") or _is_phys_key(event, KEY_D)
	if is_left:
		var cur := _focused_index if _focused_index >= 0 else 0
		_set_focus((cur - 1 + count) % count)
		get_viewport().set_input_as_handled()
	elif is_right:
		var cur := _focused_index if _focused_index >= 0 else 0
		_set_focus((cur + 1) % count)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_accept") or _is_phys_key(event, KEY_SPACE):
		var pick := _focused_index if _focused_index >= 0 else 0
		if _input_enabled:
			_on_choice_clicked(pick)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		if _recycle_btn and _recycle_btn.visible and _input_enabled:
			_on_recycle_pressed()
		get_viewport().set_input_as_handled()


func _is_phys_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == keycode


func _ensure_focus_border(card: Control) -> Panel:
	var border := card.get_node_or_null("FocusBorder") as Panel
	if border == null:
		border = Panel.new()
		border.name = "FocusBorder"
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = PixelMenuStyle.COL_AMBER_BRIGHT
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(0)
		border.add_theme_stylebox_override("panel", sb)
		border.visible = false
		card.add_child(border)
	return border


func _set_focus(index: int) -> void:
	var count := _choices.size() if _mode == "upgrade" else _weapon_choices.size()
	if count <= 0:
		_focused_index = -1
		return
	_focused_index = clampi(index, 0, count - 1)
	var reduced := SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	for i in range(mini(count, _card_roots.size())):
		var card := _card_roots[i]
		card.pivot_offset = card.custom_minimum_size / 2.0
		if i < _card_tweens.size() and _card_tweens[i] and is_instance_valid(_card_tweens[i]):
			(_card_tweens[i] as Tween).kill()
			_card_tweens[i] = null
		var is_focused := (i == _focused_index)
		var scale_tgt := Vector2(1.045, 1.045) if is_focused else Vector2.ONE
		var border := _ensure_focus_border(card)
		border.visible = is_focused
		if reduced or not is_inside_tree():
			card.scale = scale_tgt
		else:
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_card_tweens[i] = tw
			tw.tween_property(card, "scale", scale_tgt, 0.12)


func _reset_card_transform(card: Control) -> void:
	card.pivot_offset = card.custom_minimum_size / 2.0
	card.scale = Vector2.ONE

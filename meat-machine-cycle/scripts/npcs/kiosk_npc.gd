## Kiosk-Automat — Safe-Zone NPC.
## Verkauft Einmal-Use-Items fuer Scrap. Jedes Item einmalig kaufbar pro Besuch.

class_name KioskNpc
extends NpcBase

const NPC_COLOR := Color(0.55, 0.95, 0.35, 1.0)

# Verfuegbare Items: [id, name_key, scrap_cost, desc_key, gekauft]
var _items: Array[Dictionary] = [
	{"id": "granate", "name_key": "NPC_KIOSK_GRANATE_NAME", "cost": 8,
	 "desc_key": "NPC_KIOSK_GRANATE_DESC", "bought": false},
	{"id": "schild", "name_key": "NPC_KIOSK_SCHILD_NAME", "cost": 12,
	 "desc_key": "NPC_KIOSK_SCHILD_DESC", "bought": false},
	{"id": "koffein", "name_key": "NPC_KIOSK_KOFFEIN_NAME", "cost": 5,
	 "desc_key": "NPC_KIOSK_KOFFEIN_DESC", "bought": false},
	{"id": "pille", "name_key": "NPC_KIOSK_PILLE_NAME", "cost": 15,
	 "desc_key": "NPC_KIOSK_PILLE_DESC", "bought": false},
]

var _dialog_panel: PanelContainer = null
var _item_buttons: Array[Dictionary] = []  # [{btn, item_id, cost}]


func _ready() -> void:
	npc_display_name = "Kiosk-Automat"
	super._ready()


func _create_visual() -> void:
	var icon := ColorRect.new()
	icon.color = Color(0.05, 0.2, 0.05, 0.9)
	icon.custom_minimum_size = Vector2(32, 40)
	icon.position = Vector2(-16, -40)
	add_child(icon)

	var label := Label.new()
	label.text = "$"
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", NPC_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(-16, -40)
	label.custom_minimum_size = Vector2(32, 40)
	add_child(label)


func _on_interacted() -> void:
	super._on_interacted()
	_show_dialog()


func _show_dialog() -> void:
	if _dialog_panel and is_instance_valid(_dialog_panel):
		_close_dialog()
		return

	_item_buttons.clear()
	_dialog_panel = _build_panel()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_dialog_panel.add_child(vbox)

	var title := Label.new()
	title.text = Loc.t("NPC_KIOSK_TITLE")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", NPC_COLOR)
	vbox.add_child(title)

	var scrap_lbl := Label.new()
	scrap_lbl.name = "ScrapLabel"
	scrap_lbl.text = Loc.t("NPC_KIOSK_SCRAP") % (RunManager.scrap if RunManager else 0)
	scrap_lbl.add_theme_font_size_override("font_size", 11)
	scrap_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	vbox.add_child(scrap_lbl)

	for item: Dictionary in _items:
		var row := _build_item_row(item, scrap_lbl)
		vbox.add_child(row)

	var btn_close := _build_button(Loc.t("NPC_CLOSE"), Color(0.5, 0.5, 0.5))
	btn_close.name = "CloseButton"
	btn_close.pressed.connect(_close_dialog)
	vbox.add_child(btn_close)

	add_child(_dialog_panel)
	_acquire_npc_pause()
	_focus_first_available_button(btn_close)


func _is_dialog_open() -> bool:
	return is_instance_valid(_dialog_panel)


func _close_dialog_from_cancel() -> void:
	_close_dialog()


func _focus_first_available_button(fallback: Button = null) -> void:
	for entry: Dictionary in _item_buttons:
		var b: Button = entry.get("btn") as Button
		if is_instance_valid(b) and not b.disabled:
			b.grab_focus.call_deferred()
			return
	if is_instance_valid(fallback):
		fallback.grab_focus.call_deferred()
	elif is_instance_valid(_dialog_panel):
		var close_btn := _dialog_panel.find_child("CloseButton", true, false) as Button
		if is_instance_valid(close_btn):
			close_btn.grab_focus.call_deferred()


func _build_item_row(item: Dictionary, scrap_lbl: Label) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var info := Label.new()
	info.text = "%s\n%s" % [Loc.t(item["name_key"]), Loc.t(item["desc_key"])]
	info.add_theme_font_size_override("font_size", 11)
	info.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(info)

	var btn_text: String = "%d Scrap" % item["cost"] if not item["bought"] else Loc.t("NPC_KIOSK_BOUGHT")
	var btn := _build_button(btn_text, NPC_COLOR if not item["bought"] else Color(0.4, 0.4, 0.4))
	btn.disabled = item["bought"] or (RunManager != null and RunManager.scrap < (item["cost"] as int))
	btn.custom_minimum_size = Vector2(90, 0)

	var item_id: String = item["id"]
	var item_cost: int = item["cost"]
	_item_buttons.append({"btn": btn, "item_id": item_id, "cost": item_cost})
	btn.pressed.connect(func() -> void: _on_buy_item(item_id, item_cost, btn, scrap_lbl))
	row.add_child(btn)
	return row


func _on_buy_item(item_id: String, cost: int, btn: Button, scrap_lbl: Label) -> void:
	if not RunManager or RunManager.scrap < cost:
		return

	# Scrap abziehen
	EventBus.scrap_gained.emit(-cost)

	# Item als gekauft markieren
	for item: Dictionary in _items:
		if item["id"] == item_id:
			item["bought"] = true
			break

	btn.text = Loc.t("NPC_KIOSK_BOUGHT")
	btn.disabled = true
	if scrap_lbl:
		scrap_lbl.text = Loc.t("NPC_KIOSK_SCRAP") % (RunManager.scrap if RunManager else 0)
	_refresh_button_states()
	_focus_first_available_button()

	# Item-Effekt anwenden
	_apply_item_effect(item_id)


func _refresh_button_states() -> void:
	var current_scrap: int = RunManager.scrap if RunManager else 0
	for entry: Dictionary in _item_buttons:
		var btn: Button = entry["btn"]
		if not is_instance_valid(btn) or btn.disabled:
			continue
		btn.disabled = current_scrap < (entry["cost"] as int)


func _apply_item_effect(item_id: String) -> void:
	var player: Node2D = PlayerQueryCache.get_local_player() if PlayerQueryCache else null
	if not is_instance_valid(player):
		return

	match item_id:
		"granate":
			_apply_granate(player)
		"schild":
			_apply_schild(player)
		"koffein":
			_apply_koffein(player)
		"pille":
			_apply_pille(player)


func _apply_granate(player: Node) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player) or not (player is Node2D):
		return
	var p2d := player as Node2D
	# AOE-Schaden um den Spieler (Radius 120, 40 Dmg) — .duplicate() schuetzt vor Live-Cache-Mutation
	var enemies := EnemyQueryCache.get_enemies().duplicate()
	for enemy_raw: Variant in enemies:
		if not is_instance_valid(enemy_raw) or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		# Opt: Use squared distance to avoid expensive square root calculation in hot loop
		var dist: float = enemy.global_position.distance_squared_to(p2d.global_position)
		if dist > 14400.0:
			continue
		if enemy.has_method("take_damage"):
			enemy.take_damage(40.0, p2d)
		else:
			var hb = enemy.get("hurtbox")
			if not is_instance_valid(hb):
				hb = enemy.get_node_or_null("Hurtbox")
			if is_instance_valid(hb) and hb.has_method("receive_hit"):
				var hit_dir := p2d.global_position.direction_to(enemy.global_position)
				hb.receive_hit(40.0, 0.0, hit_dir, p2d, false)
			else:
				var hc = enemy.get("health_component")
				if not is_instance_valid(hc):
					hc = enemy.get_node_or_null("HealthComponent")
				if is_instance_valid(hc) and hc.has_method("take_damage"):
					hc.take_damage(40.0, p2d)
	# Visuelles Feedback via EventBus
	if EventBus:
		EventBus.damage_dealt.emit(40.0, p2d.global_position, false)


func _apply_schild(player: Node) -> void:
	if player.has_method("start_invincibility"):
		player.call("start_invincibility", 3.0)
		return
	if not ("invincible" in player):
		return
	player.invincible = true
	var tree := get_tree()
	if tree:
		tree.create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(player):
				player.invincible = false
		)


func _apply_koffein(player: Node) -> void:
	if not player is CharacterController:
		return
	var cc := player as CharacterController
	var stats: CharacterStats = cc.stats
	if not stats:
		return
	# Multiplikativ (*1.5 / 1.5), damit externe Speed-Upgrades/Slows waehrend 20s erhalten bleiben.
	stats.move_speed *= 1.5
	var tree := get_tree()
	if tree:
		tree.create_timer(20.0).timeout.connect(func() -> void:
			if is_instance_valid(cc) and cc.stats:
				cc.stats.move_speed /= 1.5
		)


func _apply_pille(player: Node) -> void:
	if not player is CharacterController:
		return
	var cc := player as CharacterController
	var stats: CharacterStats = cc.stats
	if not stats:
		return
	stats.damage_multiplier *= 1.4
	if EventBus:
		EventBus.room_cleared.connect(
			func() -> void:
				if is_instance_valid(cc) and cc.stats:
					cc.stats.damage_multiplier /= 1.4
		, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if _dialog_panel and is_instance_valid(_dialog_panel):
		_close_dialog()
	else:
		_release_npc_pause()


func _close_dialog() -> void:
	var was_open := _dialog_panel != null and is_instance_valid(_dialog_panel)
	_release_npc_pause(was_open)
	if was_open:
		_dialog_panel.queue_free()
		_dialog_panel = null
	_item_buttons.clear()


func _build_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(-155, -210)
	panel.custom_minimum_size = Vector2(310, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.08, 0.03, 0.96)
	style.border_color = NPC_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	return panel


func _build_button(text: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 11)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r * 0.15, color.g * 0.15, color.b * 0.15, 0.9)
	style.border_color = color
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", color)
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	return btn

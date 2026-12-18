## Automated test suite for:
##  1. A/D + Space keyboard selection across UpgradeSelectionController, WeaponSwapPanel, and PUSS Shop.
##  2. Strict Unlock-Shop gating for weapons & Unique power-ups (no locked fallback!).
##  3. Merged Überdruck-Kaliber card (Massekaliber + Überdruckventil S/M/L -> 1 card, dual effect, 5-lang Loc, new icon).
extends Node

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s" % label)
		print("FAIL: %s" % label)


func _ready() -> void:
	await get_tree().process_frame
	_test_combined_card_registry_effects_and_loc()
	_test_strict_unlock_gating_pools()
	await _test_ad_space_upgrade_and_weapon_selection()
	await _test_ad_space_weapon_swap_panel()
	await _test_ad_space_puss_shop()

	print("=== SELECTION, UNLOCKS & MERGE SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _key_event(keycode: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	ev.keycode = keycode
	ev.pressed = true
	return ev


func _test_combined_card_registry_effects_and_loc() -> void:
	var errs := UpgradeRegistry.validate()
	_assert(errs.is_empty(), "UpgradeRegistry.validate() clean (%s)" % str(errs))

	var pool := UpgradeRegistry.build_standard_pool()
	var merged: UpgradeData = null
	var legacy_count := 0
	for ud: UpgradeData in pool:
		if ud.upgrade_id == &"projektil_groesse":
			merged = ud
		elif ud.upgrade_id in [&"aoe_expander_s", &"aoe_expander_m", &"aoe_expander_l"]:
			legacy_count += 1

	_assert(merged != null, "Combined projektil_groesse card exists in standard pool")
	_assert(legacy_count == 0, "Old aoe_expander_s/m/l cards removed from standard pool (found=%d)" % legacy_count)
	if merged == null:
		return

	_assert(merged.rarity == UpgradeData.Rarity.RARE, "Überdruck-Kaliber rarity is RARE")
	_assert(merged.primary_tag == UpgradeData.Tag.CHROME, "Überdruck-Kaliber tag is CHROME")
	_assert(is_equal_approx(merged.bonus_aoe_size_percent, 15.0), "Überdruck-Kaliber has +15% bonus_aoe_size_percent")
	_assert(merged.effect_script != null, "Überdruck-Kaliber carries ProjectileSizeEffect script")

	# CardView icon + 5-language localization check
	var cv := CardView.from_upgrade(merged)
	_assert(cv != null and cv.icon != null, "CardView resolves new powerup_icon_ueberdruck_kaliber.png")
	if cv and cv.icon:
		_assert(cv.icon.get_width() == 208 and cv.icon.get_height() == 208,
			"New Überdruck-Kaliber icon is 208x208 (%dx%d)" % [cv.icon.get_width(), cv.icon.get_height()])

	var orig_lang := SettingsManager.get_language() if SettingsManager else "de"
	for lang: String in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		var title := Loc.t(cv.title_key)
		var desc := Loc.t(cv.effect_key)
		var flavor := Loc.t(cv.flavor_key)
		_assert(title != cv.title_key and not title.is_empty(), "Title localized for %s (%s)" % [lang, title])
		_assert(desc.contains("25%") and desc.contains("15%"), "Combined desc includes both +25%% and +15%% for %s (%s)" % [lang, desc])
		_assert(flavor != cv.flavor_key and not flavor.is_empty(), "Flavor localized for %s" % lang)
		var kb_hint := Loc.t("UPGRADE_HINT_KB")
		_assert(kb_hint.contains("A/D"), "UPGRADE_HINT_KB mentions A/D in %s" % lang)
		var puss_hint := Loc.t("PUSS_HINT_KEYS")
		_assert(puss_hint.contains("A/D"), "PUSS_HINT_KEYS mentions A/D in %s" % lang)
	Loc.set_language(orig_lang)

	# Verify BOTH effects apply together on stack 1 and stack 2!
	var stats := CharacterStats.new()
	var um := UpgradeManager.new()
	um.setup_attributed()
	um.setup(stats)
	_assert(is_equal_approx(stats.projectile_size_scale, 1.0), "Base projectile_size_scale == 1.0")
	_assert(is_equal_approx(stats.aoe_size_scale, 1.0), "Base aoe_size_scale == 1.0")

	um.apply_chosen(merged)
	_assert(is_equal_approx(stats.projectile_size_scale, 1.25), "Stack 1 increases projectile_size_scale to 1.25 (got %.3f)" % stats.projectile_size_scale)
	_assert(is_equal_approx(stats.aoe_size_scale, 1.15), "Stack 1 increases aoe_size_scale to 1.15 (got %.3f)" % stats.aoe_size_scale)

	um.apply_chosen(merged)
	_assert(is_equal_approx(stats.projectile_size_scale, 1.50), "Stack 2 increases projectile_size_scale to 1.50 (got %.3f)" % stats.projectile_size_scale)
	_assert(is_equal_approx(stats.aoe_size_scale, 1.15 * 1.15), "Stack 2 scales aoe_size_scale to 1.3225 (got %.4f)" % stats.aoe_size_scale)

	# Legacy ID normalization in restore_upgrades / find_upgrade_by_id
	_assert(um.find_upgrade_by_id(&"aoe_expander_m") == merged, "Legacy aoe_expander_m resolves to combined card")
	var stats2 := CharacterStats.new()
	var um2 := UpgradeManager.new()
	um2.setup_attributed()
	um2.setup(stats2)
	um2.restore_upgrades([&"aoe_expander_s"])
	_assert(is_equal_approx(stats2.projectile_size_scale, 1.25) and is_equal_approx(stats2.aoe_size_scale, 1.15),
		"Restoring legacy aoe_expander_s applies combined dual effect")
	um.free()
	um2.free()


func _test_strict_unlock_gating_pools() -> void:
	var saved_weapons: Array[StringName] = MetaProgression.unlocked_weapon_ids.duplicate()
	var saved_chars: Array[StringName] = MetaProgression.unlocked_characters.duplicate()
	var saved_uniques: Array[StringName] = MetaProgression.unlocked_uniques.duplicate()

	# Fresh profile: ONLY Klaus unlocked -> ONLY toaster_arm unlocked, ZERO Uniques unlocked!
	MetaProgression.unlocked_characters.assign([&"klaus"])
	MetaProgression.unlocked_weapon_ids.assign([])
	MetaProgression.unlocked_uniques.assign([])

	_assert(MetaProgression.has_weapon_unlocked(&"toaster_arm"), "Klaus starter toaster_arm unlocked by default")
	_assert(not MetaProgression.has_weapon_unlocked(&"kettensaegen_regenschirm"), "Locked weapon returns false")
	_assert(not MetaProgression.is_unique_unlocked(&"golden_parachute"), "Locked unique returns false")

	# 1. ArenaBootstrap.apply_random_start_weapon respects unlocks strictly
	var player = load("res://scripts/characters/character_controller.gd").new()
	var wm := WeaponManager.new()
	wm.name = "WeaponManager"
	player.add_child(wm)
	wm.character = player
	var rolled: Array[StringName] = []
	for _i in 10:
		ArenaBootstrap.apply_random_start_weapon(player)
		for wid in wm.get_weapon_ids():
			if wid not in rolled:
				rolled.append(wid)
	_assert(rolled == [&"toaster_arm"], "Random start weapon ONLY rolls unlocked weapons (%s)" % str(rolled))
	player.free()

	# 2. UpgradeManager never offers locked Uniques even if injected into _unique_queue
	var stats := CharacterStats.new()
	var um := UpgradeManager.new()
	um.setup_attributed()
	um.setup(stats)
	var gp := um.find_upgrade_by_id(&"golden_parachute")
	_assert(gp != null, "golden_parachute exists in unique pool")
	um._unique_queue.append(gp)
	var choices := um.generate_choices(3)
	var leaked_locked_unique := false
	for c: UpgradeData in choices:
		if c.rarity == UpgradeData.Rarity.UNIQUE:
			leaked_locked_unique = true
	_assert(not leaked_locked_unique, "UpgradeManager blocks locked Unique even when queued")

	# Unlocking golden_parachute allows it to appear
	MetaProgression.unlocked_uniques.append(&"golden_parachute")
	um._unique_queue.append(gp)
	var choices_unlocked := um.generate_choices(3)
	var found_gp := false
	for c: UpgradeData in choices_unlocked:
		if c.upgrade_id == &"golden_parachute":
			found_gp = true
	_assert(found_gp, "Unlocked Unique appears when eligible")
	um.free()

	# 3. Verify all 3 arena offer builders have ZERO fallback to locked weapons
	for path: String in [
		"res://scripts/arena_main.gd",
		"res://scripts/rooms/wave_arena_main.gd",
		"res://scripts/main.gd",
	]:
		var f := FileAccess.open(path, FileAccess.READ)
		var src := f.get_as_text() if f != null else ""
		var start := src.find("func _offer_weapon_choice")
		var end := src.find("\nfunc ", start + 1)
		var body := src.substr(start, (end - start) if end != -1 else -1)
		_assert(body.contains("has_weapon_unlocked") and not body.contains("unowned"),
			"%s strictly gates weapon offers with zero locked fallback" % path.get_file())

	# Restore MetaProgression
	MetaProgression.unlocked_weapon_ids.assign(saved_weapons)
	MetaProgression.unlocked_characters.assign(saved_chars)
	MetaProgression.unlocked_uniques.assign(saved_uniques)


func _test_ad_space_upgrade_and_weapon_selection() -> void:
	var saved_weapons: Array[StringName] = MetaProgression.unlocked_weapon_ids.duplicate()
	var saved_chars: Array[StringName] = MetaProgression.unlocked_characters.duplicate()
	var saved_uniques: Array[StringName] = MetaProgression.unlocked_uniques.duplicate()

	MetaProgression.unlocked_characters.assign([&"klaus"])
	MetaProgression.unlocked_weapon_ids.assign([&"buro_tacker", &"staplerpistole", &"locher_shotgun"])
	MetaProgression.unlocked_uniques.assign([])

	var scene: PackedScene = load("res://scenes/ui/upgrade_selection.tscn")
	_assert(scene != null, "upgrade_selection.tscn loads")
	var ctrl := scene.instantiate()
	get_tree().root.add_child(ctrl)
	await get_tree().process_frame

	var chosen_upgrade: Array = []
	ctrl.upgrade_chosen.connect(func(ud: UpgradeData) -> void: chosen_upgrade.append(ud))

	var pool := UpgradeRegistry.build_standard_pool()
	var locked_unique := UpgradeRegistry.build_unique_pool()[1] # golden_parachute (locked!)
	var offer: Array[Resource] = [locked_unique, pool[0], pool[1], pool[2]]
	ctrl._on_choices_offered(offer)
	_assert(ctrl.visible, "UpgradeSelection visible on offer")
	_assert(ctrl._choices.size() == 3, "Locked Unique stripped in UpgradeSelection defense-in-depth (got %d)" % ctrl._choices.size())
	_assert(ctrl._focused_index == 0, "Card 0 focused immediately on open (KB mode)")
	var border0 := ctrl._card_roots[0].get_node_or_null("FocusBorder") as Control
	_assert(border0 != null and border0.visible, "FocusBorder visible on focused card 0")

	# Navigate with D and A
	ctrl._unhandled_input(_key_event(KEY_D))
	_assert(ctrl._focused_index == 1, "KEY_D advances focus 0 -> 1")
	ctrl._unhandled_input(_key_event(KEY_D))
	_assert(ctrl._focused_index == 2, "KEY_D advances focus 1 -> 2")
	ctrl._unhandled_input(_key_event(KEY_D))
	_assert(ctrl._focused_index == 0, "KEY_D wraps focus 2 -> 0")
	ctrl._unhandled_input(_key_event(KEY_A))
	_assert(ctrl._focused_index == 2, "KEY_A wraps focus 0 -> 2")
	ctrl._unhandled_input(_key_event(KEY_A))
	_assert(ctrl._focused_index == 1, "KEY_A moves focus 2 -> 1")

	# Confirm with Space
	ctrl._input_enabled = true
	ctrl._unhandled_input(_key_event(KEY_SPACE))
	_assert(not ctrl.visible, "KEY_SPACE confirms and closes UpgradeSelection")
	_assert(chosen_upgrade.size() == 1 and chosen_upgrade[0] == pool[1],
		"KEY_SPACE selected focused card 1 (%s)" % (chosen_upgrade[0].upgrade_id if not chosen_upgrade.is_empty() else "none"))

	# Weapon mode: locked weapons stripped, A/D + Space selects unlocked weapon
	var chosen_weapon: Array = []
	var w_cb := func(wd: Resource) -> void: chosen_weapon.append(wd)
	EventBus.weapon_chosen.connect(w_cb)

	var locked_w: WeaponData = null
	var unlocked_ws: Array[Resource] = []
	for wd: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		if wd.weapon_id == &"kettensaegen_regenschirm":
			locked_w = wd
		elif wd.weapon_id in [&"buro_tacker", &"staplerpistole", &"locher_shotgun"]:
			unlocked_ws.append(wd)
	var w_offer: Array[Resource] = [locked_w, unlocked_ws[0], unlocked_ws[1], unlocked_ws[2]]
	ctrl._on_weapons_offered(w_offer)
	_assert(ctrl.visible, "Weapon offer screen visible")
	_assert(ctrl._weapon_choices.size() == 3, "Locked weapon stripped in _on_weapons_offered (got %d)" % ctrl._weapon_choices.size())
	_assert(ctrl._focused_index == 0, "Weapon offer focuses card 0 immediately")

	ctrl._unhandled_input(_key_event(KEY_D))
	_assert(ctrl._focused_index == 1, "Weapon mode KEY_D moves focus 0 -> 1")
	ctrl._input_enabled = true
	ctrl._unhandled_input(_key_event(KEY_SPACE))
	_assert(chosen_weapon.size() == 1 and (chosen_weapon[0] as WeaponData).weapon_id == (unlocked_ws[1] as WeaponData).weapon_id,
		"Weapon mode KEY_SPACE confirms focused weapon 1")

	EventBus.weapon_chosen.disconnect(w_cb)
	get_tree().paused = false
	ctrl.queue_free()
	await get_tree().process_frame

	MetaProgression.unlocked_weapon_ids.assign(saved_weapons)
	MetaProgression.unlocked_characters.assign(saved_chars)
	MetaProgression.unlocked_uniques.assign(saved_uniques)


func _test_ad_space_weapon_swap_panel() -> void:
	var panel := WeaponSwapPanel.new()
	get_tree().root.add_child(panel)
	await get_tree().process_frame

	# Minimal dummy player with 2 weapons (Slot 0 starter, Slot 1 replaceable)
	var p := Node2D.new()
	var wm := WeaponManager.new()
	wm.name = "WeaponManager"
	p.add_child(wm)
	get_tree().root.add_child(p)
	var w0 := WeaponBase.new()
	w0.weapon_data = ArenaBootstrap.ALL_WEAPON_DATA[0]
	var w1 := WeaponBase.new()
	w1.weapon_data = ArenaBootstrap.ALL_WEAPON_DATA[1]
	wm.add_child(w0)
	wm.add_child(w1)
	wm._weapons.append(w0)
	wm._weapons.append(w1)
	panel.setup(p)

	var picked: Array[int] = []
	var cb := func(idx: int) -> void: picked.append(idx)
	EventBus.weapon_swap_chosen.connect(cb)

	panel._on_swap_offered(ArenaBootstrap.ALL_WEAPON_DATA[2])
	await get_tree().process_frame
	_assert(panel.visible and panel._buttons.size() == 2, "WeaponSwapPanel opened with 2 options (Replace + Decline)")
	for b: Button in panel._buttons:
		b.disabled = false
	panel._input_delay = 0.0

	panel._buttons[0].grab_focus()
	panel._input(_key_event(KEY_D))
	_assert(panel._focused_button_index() == 1, "WeaponSwapPanel KEY_D moves focus 0 -> 1 (Decline)")
	panel._input(_key_event(KEY_A))
	_assert(panel._focused_button_index() == 0, "WeaponSwapPanel KEY_A moves focus 1 -> 0 (Replace)")
	panel._input(_key_event(KEY_SPACE))
	_assert(picked == [1], "WeaponSwapPanel KEY_SPACE confirms Replace Slot 1 (%s)" % str(picked))

	EventBus.weapon_swap_chosen.disconnect(cb)
	get_tree().paused = false
	panel.queue_free()
	p.queue_free()
	await get_tree().process_frame


func _test_ad_space_puss_shop() -> void:
	var saved_scrap := RunManager.scrap
	var saved_drops := RunManager.biome_drops.duplicate()
	var saved_weapons := RunManager.saved_weapon_ids.duplicate()

	var pool := UpgradeRegistry.build_standard_pool()
	RunManager.scrap = 500
	RunManager.biome_drops.assign([pool[0], pool[1]])
	RunManager.saved_weapon_ids.assign(["toaster_arm", "buro_tacker"])

	var shop := PostBiomeSelectionController.new()
	get_tree().root.add_child(shop)
	await get_tree().process_frame
	await get_tree().process_frame

	_assert(shop._current_tab == 0, "PUSS shop starts on Tab 0 (OFFER)")
	shop._input(_key_event(KEY_D))
	_assert(shop._current_tab == 1, "PUSS shop KEY_D advances tab 0 -> 1")
	shop._input(_key_event(KEY_A))
	_assert(shop._current_tab == 0, "PUSS shop KEY_A returns tab 1 -> 0")
	await get_tree().process_frame

	shop._rows[0].grab_focus()
	shop._input(_key_event(KEY_S))
	_assert(get_viewport().gui_get_focus_owner() == shop._rows[1], "PUSS shop KEY_S moves focus row 0 -> 1")
	shop._input(_key_event(KEY_W))
	_assert(get_viewport().gui_get_focus_owner() == shop._rows[0], "PUSS shop KEY_W moves focus row 1 -> 0")

	var scrap_before := RunManager.scrap
	shop._input(_key_event(KEY_SPACE))
	_assert(RunManager.scrap < scrap_before and shop._bought.has(pool[0].upgrade_id),
		"PUSS shop KEY_SPACE buys focused power-up")

	shop.queue_free()
	await get_tree().process_frame
	RunManager.scrap = saved_scrap
	RunManager.biome_drops.assign(saved_drops)
	RunManager.saved_weapon_ids.assign(saved_weapons)

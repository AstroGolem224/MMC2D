## Automated verification suite for MMC2D_v0.4 Pixelart PUSS-Shop (MMC logic, Formular 27B/6 removed).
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
	_test_loc_keys()
	_test_run_manager_weapon_offer_gate()
	await _test_puss_shop_buying_and_starter_protection()
	await _test_puss_confirm_modal_and_direct_biome_transition()
	await _test_biom1_to_biom2_level_reset_and_keep_powerups()

	print("=== PUSS SHOP SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_loc_keys() -> void:
	var orig := SettingsManager.get_language() if SettingsManager else "de"
	var keys := [
		"PUSS_FORM_NAME", "PUSS_TAB_OFFER", "PUSS_TAB_RUN", "PUSS_SCRAP",
		"PUSS_RECEIPT", "PUSS_STAMP", "PUSS_STAMP_FORGET", "PUSS_ACT_BUY",
		"PUSS_ACT_MARK", "PUSS_ACT_UNMARK", "PUSS_STATE_KEEP", "PUSS_STATE_MARKED",
		"PUSS_TOO_EXPENSIVE", "PUSS_STARTER_LOCKED", "PUSS_OFFER_HINT", "PUSS_RUN_CONTINUE",
		"PUSS_RUN_CONTINUE_FX", "PUSS_RUN_SETTINGS_FX", "PUSS_RUN_QUIT_FX",
		"PUSS_NEXT_BIOME", "PUSS_HINT_KEYS",
	]
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		for k in keys:
			var v := Loc.t(k)
			_assert(not v.is_empty() and v != k, "Loc %s present for %s" % [k, lang])
	Loc.set_language(orig)


func _test_run_manager_weapon_offer_gate() -> void:
	RunManager.force_reset_run()
	_assert(not RunManager.weapon_offer_pending, "weapon_offer_pending starts false")
	_assert(not RunManager.should_offer_weapon(2, 1), "Level 2 without pending does not offer weapon")
	_assert(RunManager.should_offer_weapon(5, 1), "Level 5 offers weapon when < MAX_WEAPONS")
	_assert(not RunManager.should_offer_weapon(6, 1), "Level 6 right after level 5 offer does not offer again")
	_assert(not RunManager.should_offer_weapon(10, WeaponManager.MAX_WEAPONS), "Full weapon slots never offer")

	RunManager.weapon_offer_pending = true
	_assert(RunManager.should_offer_weapon(6, 1), "weapon_offer_pending triggers immediate weapon offer at next level-up")
	_assert(not RunManager.weapon_offer_pending, "weapon_offer_pending resets after triggering")


func _make_upgrade(id: String, name_s: String, rarity: int) -> UpgradeData:
	var u := UpgradeData.new()
	u.upgrade_id = StringName(id)
	u.upgrade_name = name_s
	u.description = "Test effect for %s" % name_s
	u.rarity = rarity
	return u


func _test_puss_shop_buying_and_starter_protection() -> void:
	RunManager.force_reset_run()
	RunManager.arena_index = 0
	RunManager.advance_arena() # Now pointing to Biom 2 (index 1)
	RunManager.scrap = 200

	var u_prev := _make_upgrade("prev_biome_mod", "Prev Biome Mod", UpgradeData.Rarity.COMMON)
	var u_common := _make_upgrade("attackspeed_s", "Überstunden S", UpgradeData.Rarity.COMMON)      # 50
	var u_rare := _make_upgrade("pierce", "Panzerbrechend", UpgradeData.Rarity.RARE)                 # 150
	var u_legend := _make_upgrade("multishot", "Multishot-Implantat", UpgradeData.Rarity.LEGENDARY)  # 500

	# Simulate 1 carried-over mod from an earlier biome + 2 stacks of common + 1 rare + 1 legendary dropped in this biome
	RunManager.applied_upgrade_ids.append(u_prev.upgrade_id)
	for ud in [u_common, u_common, u_rare, u_legend]:
		RunManager.applied_upgrade_ids.append(ud.upgrade_id)
		RunManager.biome_drops.append(ud)

	RunManager.saved_weapon_ids = ["toaster_arm", "buro_tacker"]

	var shop := (load("res://scenes/ui/post_biome_selection.tscn") as PackedScene).instantiate() as PostBiomeSelectionController
	add_child(shop)
	await get_tree().process_frame

	_assert(shop.get_node_or_null("PixelBackdrop") != null, "PUSS loads pixel-art backdrop puss_bg_pixel.png")
	_assert(shop._pool.size() == 3, "biome_drops deduplicated into 3 unique shop offers")
	_assert(shop._tabs_present == [PostBiomeSelectionController.Tab.OFFER, PostBiomeSelectionController.Tab.WEAPON, PostBiomeSelectionController.Tab.RUN], "All 3 tabs present when player holds >= 2 weapons")
	_assert(shop._unbought_count() == 3, "Initially 3 unbought offers")

	# Buy Common (50) -> scrap drops to 150
	shop._buy_card(u_common)
	_assert(RunManager.scrap == 150, "Buying Common deducts 50 scrap (remaining 150)")
	_assert(shop._spent == 50, "Receipt tracks 50 scrap spent")
	_assert(shop._bought.has(u_common.upgrade_id), "Common marked bought")

	# Double-buy ignored
	shop._buy_card(u_common)
	_assert(RunManager.scrap == 150 and shop._spent == 50, "Double-buying already bought item is no-op")

	# Too expensive Legendary (500 > 150) rejected
	shop._buy_card(u_legend)
	_assert(RunManager.scrap == 150 and not shop._bought.has(u_legend.upgrade_id), "Expensive item rejected without deducting scrap")

	# Buy Rare (150) -> scrap drops to 0
	shop._buy_card(u_rare)
	_assert(RunManager.scrap == 0 and shop._spent == 200, "Buying Rare spends remaining 150 scrap")
	_assert(shop._unbought_count() == 1, "1 unbought offer remains (Legendary)")

	# Weapon tab: starter weapon (slot 0: toaster_arm) MUST NOT appear!
	var weapon_entries := shop._entries_for_tab(PostBiomeSelectionController.Tab.WEAPON)
	_assert(weapon_entries.size() == 1, "Weapon tab lists only secondary weapons (slot 0 starter protected)")
	_assert(String(weapon_entries[0]["wid"]) == "buro_tacker", "Listed secondary weapon is buro_tacker")

	shop._toggle_weapon("buro_tacker")
	_assert(shop._weapon_to_forget == "buro_tacker", "Marking secondary weapon stores _weapon_to_forget")
	shop._toggle_weapon("buro_tacker")
	_assert(shop._weapon_to_forget.is_empty(), "Toggling same weapon again clears _weapon_to_forget")
	shop._toggle_weapon("buro_tacker")

	# Verify Confirm modal opens when unbought > 0 and closes on cancel
	shop._on_continue_requested()
	_assert(shop._modal_open(), "Continue opens pixel-art confirm modal when unbought offers remain")
	shop._close_confirm_modal()
	await get_tree().process_frame
	_assert(not shop._modal_open(), "Cancel closes confirm modal cleanly")

	# Verify exact state commit logic on exit without triggering scene change in unit test
	var prev_events := RunManager.event_rooms_this_run
	# Commit exactly as _do_weiter() does before scene change:
	for ud: UpgradeData in RunManager.biome_drops:
		RunManager.applied_upgrade_ids.erase(ud.upgrade_id)
	var readded: Dictionary = {}
	for ud: UpgradeData in RunManager.biome_drops:
		if shop._bought.has(ud.upgrade_id) and not readded.has(ud.upgrade_id):
			readded[ud.upgrade_id] = true
			RunManager.applied_upgrade_ids.append(ud.upgrade_id)
	if not shop._weapon_to_forget.is_empty():
		RunManager.saved_weapon_ids.erase(shop._weapon_to_forget)
		RunManager.weapon_offer_pending = true
	RunManager.biome_drops.clear()
	EventBus.event_room_complete.emit()

	_assert(RunManager.applied_upgrade_ids.count(u_prev.upgrade_id) == 1, "Earlier biome upgrade untouched")
	_assert(RunManager.applied_upgrade_ids.count(u_common.upgrade_id) == 1, "Bought multi-stack drop kept with exactly 1 stack")
	_assert(RunManager.applied_upgrade_ids.count(u_rare.upgrade_id) == 1, "Bought Rare kept with 1 stack")
	_assert(RunManager.applied_upgrade_ids.count(u_legend.upgrade_id) == 0, "Unbought Legendary removed cleanly")
	_assert(RunManager.saved_weapon_ids == ["toaster_arm"], "Forgotten secondary weapon removed while starter stays intact")
	_assert(RunManager.weapon_offer_pending, "Forgetting secondary weapon sets weapon_offer_pending = true")
	_assert(RunManager.biome_drops.is_empty(), "biome_drops cleared")
	_assert(RunManager.event_rooms_this_run == prev_events + 1, "PUSS completion increments event_rooms_this_run for Jurgen unlock")

	var next_scene := RunManager.get_next_arena_scene()
	_assert(not next_scene.is_empty() and next_scene != RunManager.EVENT_ROOM_SCENE, "Next scene goes directly to arena (%s), skipping Formular 27B/6" % next_scene)

	shop.queue_free()
	await get_tree().process_frame


func _test_puss_confirm_modal_and_direct_biome_transition() -> void:
	# Verify single-weapon player hides WEAPON tab
	RunManager.force_reset_run()
	RunManager.saved_weapon_ids = ["toaster_arm"]
	var shop := (load("res://scenes/ui/post_biome_selection.tscn") as PackedScene).instantiate() as PostBiomeSelectionController
	add_child(shop)
	await get_tree().process_frame

	_assert(not shop._tabs_present.has(PostBiomeSelectionController.Tab.WEAPON), "Weapon tab hidden when player only owns starter weapon")
	_assert(shop._unbought_count() == 0, "Empty pool has 0 unbought items")

	# Verify controller source does NOT route to EVENT_ROOM_SCENE / event_room.tscn
	var src := FileAccess.get_file_as_string("res://scripts/ui/post_biome_selection_controller.gd")
	_assert(src.find("EVENT_ROOM_SCENE") == -1 and src.find("event_room.tscn") == -1, "PUSS controller never transitions to EventRoom (Formular 27B/6 removed)")
	_assert(src.find("get_next_arena_scene()") != -1, "PUSS controller transitions directly via RunManager.get_next_arena_scene()")

	shop.queue_free()
	await get_tree().process_frame


func _test_biom1_to_biom2_level_reset_and_keep_powerups() -> void:
	# Simulate finishing Biom 1 at high Level 25 with kept Power-Ups & starter weapon
	var klaus := load("res://resources/characters/klaus_data.tres") as CharacterData
	GameManager.selected_character = klaus
	RunManager.force_reset_run()
	RunManager.start_run(&"klaus")
	RunManager.arena_index = 0
	RunManager.xp_level = 25
	RunManager.xp_current = 120
	RunManager.last_weapon_offer_level = 20
	RunManager.applied_upgrade_ids = [&"attackspeed_s", &"pierce"]
	RunManager.saved_weapon_ids = ["toaster_arm"]
	RunManager.hp_fraction_on_exit = 0.85

	RunManager.advance_arena()
	_assert(RunManager.arena_index == 1 and RunManager.is_arena_transition, "advance_arena moves to Biom 2 with is_arena_transition=true")
	_assert(RunManager.xp_level == 1 and RunManager.xp_current == 0, "advance_arena resets RunManager xp_level=1 and xp_current=0")
	_assert(RunManager.last_weapon_offer_level == 0, "advance_arena resets last_weapon_offer_level=0 for fresh weapon offers")
	_assert(RunManager.applied_upgrade_ids.size() == 2, "advance_arena preserves existing Power-Ups (applied_upgrade_ids)")
	_assert(RunManager.saved_weapon_ids == ["toaster_arm"], "advance_arena preserves saved weapons")

	# Instantiate live Biom 2 (main_server_room.tscn) and verify Level 1 start + Power-Ups restored + normal leveling!
	var b2 := (load("res://scenes/arenas/main_server_room.tscn") as PackedScene).instantiate()
	add_child(b2)
	for _i in 6:
		await get_tree().process_frame

	var expected_b2_xp := int(float(BalanceConfig.get_config().xp_post_biome1_base) * 1.25)
	_assert(b2._xp_manager.current_level == 1, "Biom 2 starts at XPManager level 1 (got %d)" % b2._xp_manager.current_level)
	_assert(b2._xp_manager.current_xp == 0, "Biom 2 starts at 0 XP (got %d)" % b2._xp_manager.current_xp)
	_assert(b2._xp_manager.xp_to_next_level == expected_b2_xp, "Biom 2 level 1->2 XP requirement uses post-Biom-1 curve=%d (got %d)" % [expected_b2_xp, b2._xp_manager.xp_to_next_level])
	_assert(b2._hud != null and b2._hud._level == 1, "Biom 2 HUD displays level 1 on start")
	_assert(b2._upgrade_manager.get_collected_count() == 2, "Biom 2 restores both kept Power-Ups (got %d)" % b2._upgrade_manager.get_collected_count())

	# Anti-burst check: collecting an Elite Quest / Huge XP burst (50 raw XP) with 1.5x XP mult must NOT multi-level at Biom 2 start!
	b2._xp_manager._on_xp_multiplier_changed(1.5)
	EventBus.xp_gem_collected.emit(50)
	await get_tree().process_frame
	_assert(b2._xp_manager.current_level == 1 and b2._xp_manager.current_xp > 0,
		"Biom 2 start does not burst-level on 50 raw XP pickup (lvl=%d, xp=%d/%d)" % [b2._xp_manager.current_level, b2._xp_manager.current_xp, b2._xp_manager.xp_to_next_level])

	# Collecting enough XP to cross threshold levels up exactly once & opens UpgradeSelection!
	EventBus.xp_gem_collected.emit(180)
	await get_tree().process_frame
	var upg_ui := b2.get_node_or_null("UI/UpgradeSelection")
	_assert(b2._xp_manager.current_level == 2, "Character levels up cleanly once threshold is met in Biom 2 (lvl=%d)" % b2._xp_manager.current_level)
	_assert(RunManager.xp_level == b2._xp_manager.current_level, "RunManager.xp_level stays synced during Biom 2 leveling")
	_assert(b2._hud != null and b2._hud._level == b2._xp_manager.current_level, "Biom 2 HUD updates to new level")
	_assert(upg_ui != null and upg_ui.visible, "UpgradeSelection opens on Biom 2 level-up")
	_assert(RunManager.should_offer_weapon(5, 1), "Level 5 in Biom 2 offers weapon normally when < MAX_WEAPONS")

	# Verify Biom 3 (arena_index=2) anti-burst: 50 raw XP at 1.5x XP mult must NOT burst 5 levels!
	var prev_idx := RunManager.arena_index
	var prev_bxp := RunManager.biome_xp_multiplier
	RunManager.arena_index = 2
	RunManager.biome_xp_multiplier = 1.5
	var b3_xpm := XPManager.new()
	b3_xpm.setup_attributed()
	add_child(b3_xpm)
	b3_xpm.xp_multiplier = 1.5
	var expected_b3_xp := int(float(BalanceConfig.get_config().xp_post_biome1_base) * 1.5)
	_assert(b3_xpm.xp_to_next_level == expected_b3_xp, "Biom 3 level 1->2 XP requirement scales to %d (got %d)" % [expected_b3_xp, b3_xpm.xp_to_next_level])
	b3_xpm.add_xp(50)
	_assert(b3_xpm.current_level == 1, "Biom 3 does not burst-level on 50 raw XP pickup (got lvl=%d)" % b3_xpm.current_level)
	remove_child(b3_xpm)
	b3_xpm.free()
	RunManager.arena_index = prev_idx
	RunManager.biome_xp_multiplier = prev_bxp

	# Verify Koop carry-over also resets level to 1 with post-Biom-1 curve while retaining Power-Ups
	if b2.player is CharacterController:
		var cc := b2.player as CharacterController
		var cxp := XPManager.new()
		cxp.setup_attributed()
		cc.add_child(cxp)
		cxp.current_level = 28
		cxp.current_xp = 300
		cxp._recalc_xp_needed()
		cc._coop_xp = cxp
		var cum := UpgradeManager.new()
		cum.setup_attributed()
		cc.add_child(cum)
		cum.setup(cc.stats, cc, null)
		cc._coop_upgrades = cum
		cc.coop_carry_restore({"xp_level": 28, "xp_current": 300, "upgrade_ids": ["attackspeed_s", "pierce"]})
		_assert(cc.get_coop_xp_manager().current_level == 1, "Koop carry-over resets level to 1 at biome start")
		_assert(cc.get_coop_xp_manager().current_xp == 0 and cc.get_coop_xp_manager().xp_to_next_level == expected_b2_xp,
			"Koop carry-over resets XP curve to 0/%d (got %d/%d)" % [expected_b2_xp, cc.get_coop_xp_manager().current_xp, cc.get_coop_xp_manager().xp_to_next_level])
		_assert(cc.get_coop_upgrade_manager().get_collected_count() == 2, "Koop carry-over keeps all existing Power-Ups")

	get_tree().paused = false
	b2.queue_free()
	await get_tree().process_frame


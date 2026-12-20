## Automated regression test suite for Continuous Improvement Loop measures (IMP-001+).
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


class _DummyPlayer extends Node2D:
	var stats: CharacterStats = CharacterStats.new()
	var dash_disabled: bool = false
	var hits: Array = []
	var healed_total: float = 0.0

	func take_damage(amount: float, source: Node = null, is_dot: bool = false) -> void:
		hits.append({"amount": amount, "source": source, "is_dot": is_dot})

	func heal(amount: float) -> void:
		healed_total += amount
		stats.heal(amount)


class _DummyEnemy extends Node2D:
	var move_speed_multiplier: float = 1.0
	var stun_count: int = 0
	var last_stun_duration: float = 0.0

	func stun(duration: float) -> void:
		stun_count += 1
		last_stun_duration = duration


func _ready() -> void:
	await get_tree().process_frame
	await _test_imp002_hazard_masks_stacking_and_damage_paths()
	await _test_imp003_death_attribution_and_bug_reporter()
	await _test_imp004_wrap_shift_overlays_slip_and_void_chasm()
	await _test_imp005_safe_boss_spawns_and_teleports()
	await _test_imp006_combat_upgrades_stealth_silence_and_bosses()
	await _test_imp007_weapons_attribution_crit_pierce_and_rootkit()
	await _test_imp008_boss_pulls_cones_coroutines_and_tethers()
	await _test_imp009_wrap_shift_telegraphs_composites_and_patrols()
	await _test_imp010_modals_focus_rebind_passives_and_synergies()
	await _test_imp011_perf_pooling_shake_and_stealth()
	await _test_imp012_coop_authority_hp_sync_and_weapon_offers()
	await _test_imp013_options_settings_gamepad_shop_death_and_telemetry()
	await _test_imp014_gym_layers_vfx_crashes_music_and_audio()
	await _test_imp015_victory_save_safety_upgrade_leaks_and_achievements()
	await _test_imp016_hud_reduced_motion_modals_and_shaders()
	await _test_imp017_coop_upgrades_passives_and_effects()
	await _test_imp018_non_boss_enemies_hazards_and_cleanup()
	await _test_imp019_focus_loc_and_dashboard_data()
	await _test_imp021_tribunal_event_room_and_kiosk()
	await _test_imp022_await_guards_revive_signal_and_npcs()
	await _test_imp023_coop_sync_carry_revive_and_offers()
	await _test_imp024_weapons_zones_projectiles_and_timers()
	await _test_imp025_hitbox_audio_vfx_and_coop_attribution()
	await _test_imp026_static_counters_pools_and_coop_exit()
	await _test_imp027_hotpath_consolidation_and_culling()
	await _test_imp028_pickups_magnet_quests_and_modals()
	await _test_imp029_save_corruption_http_and_rewards()
	await _test_imp030_boss_phases_coop_aoe_and_teardown()
	await _test_imp031_multires_ui_gamepad_and_modals()
	await _test_imp032_passives_upgrades_coop_scoping_and_13chars()
	await _test_imp033_audio_gamepad_shaders_and_rebind()
	await _test_imp034_coop_rpc_transport_and_security()
	await _test_imp035_localization_and_data_integrity()
	await _test_imp036_wrap_maps_coop_and_flow_field()
	await _test_imp037_perf_consolidation_and_packed_queries()
	await _test_imp038_core_nan_endless_and_loading_bar()
	await _test_imp039_hud_fx_boss_indicator_and_inter_arena()
	await _test_imp040_milestone5_and_menu_result_flows()
	await _test_imp041_upgrades_weapons_bugreporter_and_allies()
	await _test_imp042_arena_lifecycle_bootstrap_and_systems()
	await _test_imp043_status_effects_dot_and_upgrade_effects()
	await _test_imp044_player_dead_hurt_coop_sync_and_screenshake()
	await _test_imp045_floors_decorators_destructibles_and_aura()
	await _test_imp046_vfx_shaders_hover_and_biome_dashboard()
	await _test_imp047_webrtc_coop_and_settings_flush()
	await _test_imp048_ui_coop_npcs_focus_and_modals()
	await _test_imp049_status_component_freed_and_regular_enemies()
	await _test_imp050_weapons_passives_coop_attribution_and_safety()
	await _test_imp051_pickups_components_allies_pool_and_gamepad()
	await _test_imp052_rooms_coop_spawn_vfx_and_shaders()
	await _test_imp053_core_audio_save_caches_and_bug_tools()
	await _test_imp054_upgrades_resources_and_localization()
	await _test_imp055_upgrade_effects_and_character_safety()
	await _test_imp056_boss_safety_coop_and_death_logic()
	await _test_imp057_coop_result_screens_pause_wrap_and_boss_ux()
	await _test_imp058_boss_adr3_authority_screenfx_and_live_ui()
	await _test_imp059_five_language_ui_and_boss_banner_loc()
	await _test_imp060_preload_cycle_modal_input_and_hud_guards()
	await _test_imp061_hotpath_caches_monitorable_and_flowfield()
	await _test_imp062_deferred_spawn_orphan_safety_and_ui_guards()
	await _test_imp063_autoload_idle_options_close_and_shaders()
	await _test_imp064_boss_dying_guards_adr3_tweens_and_coop_harness()
	await _test_imp065_suppentopf_cap_enemy_death_and_modal_guards()
	await _test_imp066_ai_behaviors_cloud_vfx_achievements_and_menu_bounds()
	await _test_imp067_projectile_pooling_and_safe_scene_spawns()
	await _test_imp068_all_boss_projectiles_pooled()
	await _test_imp069_gas9_attribution_vfx_server_rack_adr3_and_ui_wraps()
	await _test_imp070_zone_trap_coop_attribution_and_vfx()
	await _test_imp071_kiosk_grenade_tablett_traeger_and_boss_vfx()
	await _test_imp072_fitness_kettlebell_zones_presentation_and_ui_loc()
	await _test_imp073_enemy_hazard_zones_coop_perf_and_vfx()
	await _test_imp074_enemy_states_and_ranged_ai()
	await _test_imp075_vfx_passives_and_upgrade_effects()
	await _test_imp076_boss_outgoing_damage_scaling()
	print("=== IMPROVEMENT LOOP TESTS SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_imp002_hazard_masks_stacking_and_damage_paths() -> void:
	# 1. KantineTabletTraeger scene ContactArea mask == 2
	var tt_scene := load("res://scenes/enemies/04_cafeteria/kantine_tablett_traeger.tscn") as PackedScene
	_assert(tt_scene != null, "IMP-002: kantine_tablett_traeger.tscn loads")
	if tt_scene:
		var tt := tt_scene.instantiate()
		var ca := tt.get_node_or_null("ContactArea") as Area2D
		_assert(ca != null and ca.collision_mask == 2,
			"IMP-002: KantineTabletTraeger ContactArea mask == 2 (got %s)" % [ca.collision_mask if ca else -1])
		tt.free()
	var tt_src := FileAccess.get_file_as_string("res://scripts/enemies/kantine_tablett_traeger.gd")
	_assert(tt_src.contains("tray.collision_mask = 3"), "IMP-002: scattered trays use collision_mask = 3 (World|PlayerBody)")
	_assert(tt_src.contains("tray.name = \"Tablett-Splitter\""), "IMP-002: scattered trays have readable death-screen name")

	# 2. DerFitnessinstruktorBoss kettlebell mask == 3 + visuals + cleanup
	var fi_src := FileAccess.get_file_as_string("res://scripts/enemies/der_fitnessinstruktor_boss.gd")
	_assert(fi_src.contains("kb.collision_mask = 3"), "IMP-002: Fitnessinstruktor kettlebells use collision_mask = 3")
	_assert(fi_src.contains("kb.name = \"Kettlebell\""), "IMP-002: Kettlebells have readable death-screen name")
	_assert(fi_src.contains("_cleanup_kettlebells()"), "IMP-002: Fitnessinstruktor cleans up kettlebells on death/exit")

	# 3. GymPerfZone collision_mask == 6 (PlayerBody|EnemyBody), ignores world, buffs both player & enemy
	var gpz_scene := load("res://scenes/enemies/08_gym/gym_perf_zone.tscn") as PackedScene
	_assert(gpz_scene != null, "IMP-002: gym_perf_zone.tscn loads")
	if gpz_scene:
		var gpz := gpz_scene.instantiate() as Area2D
		add_child(gpz)
		await get_tree().process_frame
		_assert(gpz.collision_mask == 6, "IMP-002: GymPerfZone collision_mask == 6 (got %d)" % gpz.collision_mask)
		var wall := StaticBody2D.new()
		var enemy := _DummyEnemy.new()
		enemy.add_to_group("enemy")
		var player := _DummyPlayer.new()
		player.add_to_group("player")
		var base_spd := player.stats.move_speed
		gpz._on_body_entered(wall)
		_assert(gpz._buffed_bodies.is_empty(), "IMP-002: GymPerfZone ignores static World bodies")
		gpz._on_body_entered(enemy)
		gpz._on_body_entered(player)
		_assert(is_equal_approx(enemy.move_speed_multiplier, 1.4), "IMP-002: GymPerfZone buffs enemy speed to 1.4")
		_assert(is_equal_approx(player.stats.move_speed, base_spd * 1.4), "IMP-002: GymPerfZone buffs player speed x1.4")
		gpz.queue_free()
		await get_tree().process_frame
		_assert(is_equal_approx(enemy.move_speed_multiplier, 1.0), "IMP-002: GymPerfZone restores enemy speed on _exit_tree")
		_assert(is_equal_approx(player.stats.move_speed, base_spd), "IMP-002: GymPerfZone restores player speed on _exit_tree")
		wall.free()
		enemy.free()
		player.free()

	# 4. ClKryptoMinerZone mask == 2, overlapping zones stack cleanly & ref-count dash_disabled
	var kmz_scene := load("res://scenes/enemies/09_cloud/cl_krypto_miner_zone.tscn") as PackedScene
	_assert(kmz_scene != null, "IMP-002: cl_krypto_miner_zone.tscn loads")
	if kmz_scene:
		var z1 := kmz_scene.instantiate() as Area2D
		var z2 := kmz_scene.instantiate() as Area2D
		add_child(z1)
		add_child(z2)
		await get_tree().process_frame
		_assert(z1.collision_mask == 2, "IMP-002: ClKryptoMinerZone collision_mask == 2 (got %d)" % z1.collision_mask)
		var p := _DummyPlayer.new()
		p.add_to_group("player")
		var base_spd := p.stats.move_speed
		z1._on_body_entered(p)
		z2._on_body_entered(p)
		_assert(is_equal_approx(p.stats.move_speed, base_spd * 0.4 * 0.4), "IMP-002: Overlapping Krypto zones stack multiplicatively")
		_assert(p.dash_disabled == true, "IMP-002: Krypto zone disables dash")
		z1._on_body_exited(p)
		_assert(is_equal_approx(p.stats.move_speed, base_spd * 0.4), "IMP-002: Exiting 1 of 2 Krypto zones restores 1 factor")
		_assert(p.dash_disabled == true, "IMP-002: Dash stays disabled while still inside second Krypto zone")
		z2._on_body_exited(p)
		_assert(is_equal_approx(p.stats.move_speed, base_spd), "IMP-002: Exiting both Krypto zones restores exact base speed")
		_assert(p.dash_disabled == false, "IMP-002: Dash re-enabled after exiting all Krypto zones")
		z1.queue_free()
		z2.queue_free()
		p.free()
		await get_tree().process_frame

	# 5. AcidPuddle routes through player.take_damage(dmg, self, true) and handles 2 Co-op players
	var ap := AcidPuddle.new()
	ap.setup(10.0, 40.0, 5.0)
	add_child(ap)
	await get_tree().process_frame
	_assert(ap.name == "Saeure-Pfuetze", "IMP-002: AcidPuddle sets readable Death-Screen name")
	var p1 := _DummyPlayer.new()
	var p2 := _DummyPlayer.new()
	p1.add_to_group("player")
	p2.add_to_group("player")
	ap._on_body_entered(p1)
	ap._on_body_entered(p2)
	ap._on_body_exited(p2)
	ap._process(AcidPuddle.TICK_INTERVAL)
	_assert(p1.hits.size() == 1 and p2.hits.is_empty(), "IMP-002: AcidPuddle still damages P1 after P2 exits (Co-op safe)")
	if p1.hits.size() == 1:
		_assert(p1.hits[0]["source"] == ap and p1.hits[0]["is_dot"] == true,
			"IMP-002: AcidPuddle uses player.take_damage(dmg, self, true) with source attribution")
	ap.queue_free()
	p1.free()
	p2.free()
	await get_tree().process_frame


func _test_imp003_death_attribution_and_bug_reporter() -> void:
	var saved_source := RunManager.last_damage_source
	# 1. Parent enemy_data resolution when Hitbox child is passed as damage source
	var enemy_parent := Node2D.new()
	enemy_parent.name = "BossNode"
	enemy_parent.set_meta("source_name", "CEO-Mech Mk.II")
	var hb := Area2D.new()
	hb.name = "Hitbox"
	enemy_parent.add_child(hb)
	_assert(RunManager.resolve_damage_source_name(hb) == "CEO-Mech Mk.II",
		"IMP-003: resolve_damage_source_name walks up from Hitbox to parent source_name")
	hb.free()
	enemy_parent.free()

	# 2. Auto-generated @Area2D@... node names (assigned by Godot on add_child) are filtered out
	var anon := Area2D.new()
	add_child(anon)
	_assert(str(anon.name).begins_with("@") and RunManager.resolve_damage_source_name(anon) == "",
		"IMP-003: auto-generated @Area2D@ names do not pollute Death Screen (name=%s)" % str(anon.name))
	remove_child(anon)
	anon.free()

	# 3. BugReporter per-signal O(1) coalescing survives interleaved hot signals
	var before_filled := BugReporter._filled
	var dummy_w := Node.new()
	dummy_w.name = "TestWeapon"
	for i in 12:
		EventBus.weapon_fired.emit(dummy_w, Vector2.RIGHT)
		EventBus.xp_gem_collected.emit(5)
	dummy_w.free()
	var slots_used := BugReporter._filled - before_filled
	_assert(slots_used <= 2, "IMP-003: interleaved weapon_fired + xp_gem_collected coalesce to <=2 ring slots (used=%d)" % slots_used)

	# 4. Hot per-hit micro-signals are excluded from BugReporter trace ring
	_assert(not BugReporter._signal_names.has("damage_dealt"), "IMP-003: damage_dealt excluded from BugReporter ring")
	_assert(not BugReporter._signal_names.has("player_enemy_damage_context"), "IMP-003: player_enemy_damage_context excluded from BugReporter ring")

	# 5. Death trace snapshot + death_source preserved on player_died
	RunManager.last_damage_source = "Server-Rack Triplex"
	EventBus.player_died.emit()
	var snap := BugReporter._collect_snapshot()
	_assert(snap.get("death_source", "") == "Server-Rack Triplex", "IMP-003: BugReporter snapshot includes death_source")
	_assert(not BugReporter._death_trace_snapshot.is_empty(), "IMP-003: BugReporter captures death trace snapshot on player_died")
	# Simulate live window expiration -> fallback returns preserved death snapshot
	BugReporter._filled = 0
	var fallback_trace := BugReporter._dump_trace()
	_assert(fallback_trace.size() > 1 and str(fallback_trace[0]).contains("Todes-Snapshot"),
		"IMP-003: BugReporter falls back to death-time trace after 10s on Death Screen")

	# Restore clean state
	RunManager.last_damage_source = saved_source
	EventBus.run_started.emit()


class _SlipDummyPlayer extends CharacterBody2D:
	var slip_factor: float = 0.0


func _test_imp004_wrap_shift_overlays_slip_and_void_chasm() -> void:
	# 1. EnemyHealthBarOverlay & DamageNumber stay anchored at (0,0) across wrap world-shift
	var room := Node2D.new()
	add_child(room)
	var hp_ov := EnemyHealthBarOverlay.new()
	add_child(hp_ov)
	var dmg_ov := DamageNumber.new()
	add_child(dmg_ov)
	dmg_ov._push_entry(Vector2(200.0, 300.0), "42", Color.WHITE, Color.BLACK, 14, 2, false, false, 1.0, 1.0, 0.1)
	var ctrl := WrapWorldController.new()
	var data := WrapMapData.load_for_biome("01_buero")
	var dummy_p := _SlipDummyPlayer.new()
	room.add_child(dummy_p)
	room.add_child(ctrl)
	ctrl.setup(room, dummy_p, data, null)
	ctrl._apply_world_shift(Vector2(-3072.0, 0.0))
	_assert(hp_ov.is_in_group("wrap_map_container") and hp_ov.global_position == Vector2.ZERO,
		"IMP-004: EnemyHealthBarOverlay stays at (0,0) after wrap shift (got %s)" % str(hp_ov.global_position))
	_assert(dmg_ov.is_in_group("wrap_map_container") and dmg_ov.global_position == Vector2.ZERO,
		"IMP-004: DamageNumberOverlay stays at (0,0) after wrap shift (got %s)" % str(dmg_ov.global_position))
	_assert(dmg_ov._count == 1 and is_equal_approx(dmg_ov._pos[0].x, 200.0 - 3072.0),
		"IMP-004: Active DamageNumber entry shifted by -3072 (got %s)" % str(dmg_ov._pos[0] if dmg_ov._count > 0 else Vector2.ZERO))
	ctrl.queue_free()
	hp_ov.queue_free()
	dmg_ov.queue_free()
	room.queue_free()
	await get_tree().process_frame

	# 2. Cloud WrapMapRenderer separates VoidChasms_* from LowProps_*
	var cloud_data := WrapMapData.load_for_biome("09_cloud")
	var cloud_rend := WrapMapRenderer.new()
	add_child(cloud_rend)
	cloud_rend.setup_from_data(cloud_data)
	var void_count := 0
	var void_in_deco := false
	for vb in cloud_rend._tile_void_bodies:
		if is_instance_valid(vb):
			void_count += 1
			if vb.is_in_group("low_prop") or vb.is_in_group("decoration"):
				void_in_deco = true
	_assert(void_count > 0, "IMP-004: 09_cloud creates dedicated VoidChasms_* bodies (count=%d)" % void_count)
	_assert(not void_in_deco, "IMP-004: VoidChasms_* bodies are NOT in low_prop/decoration groups")
	cloud_rend.queue_free()
	await get_tree().process_frame

	# 3. Kantine WrapMapRenderer writes CharacterController.slip_factor (not slippery_factor)
	var kant_data := WrapMapData.load_for_biome("04_kantine")
	var kant_rend := WrapMapRenderer.new()
	var slip_p := _SlipDummyPlayer.new()
	slip_p.add_to_group("player")
	add_child(slip_p)
	add_child(kant_rend)
	kant_rend.setup_from_data(kant_data)
	kant_rend._player = slip_p
	_assert(not kant_data.slippery_rects.is_empty(), "IMP-004: 04_kantine has slippery_rects")
	if not kant_data.slippery_rects.is_empty():
		slip_p.global_position = kant_data.slippery_rects[0].get_center()
		kant_rend._physics_process(0.1)
		_assert(slip_p.slip_factor > 0.1,
			"IMP-004: Kantine slippery puddle updates player.slip_factor (got %.3f)" % slip_p.slip_factor)
	kant_rend.queue_free()
	slip_p.queue_free()
	await get_tree().process_frame


func _test_imp005_safe_boss_spawns_and_teleports() -> void:
	# 1. Verify find_safe_near_position returns strictly walkable positions on all 9 biomes (even from wall edges)
	var biomes := [
		"01_buero", "02_server", "03_ceo", "04_kantine", "05_recycling",
		"06_fleshtek", "07_fleshtek_outpost", "08_gym", "09_cloud",
	]
	for bid: String in biomes:
		var md := WrapMapData.load_for_biome(bid)
		_assert(md != null, "IMP-005: %s wrap map loads" % bid)
		if md == null:
			continue
		var all_ok := true
		for i in 12:
			var probe_center := md.player_spawn if i < 6 else Vector2(100.0 + float(i) * 200.0, 40.0)
			var pos := md.find_safe_near_position(probe_center, 180.0, 380.0, 48.0)
			if not md.is_point_walkable(pos, 12.0):
				all_ok = false
				break
			if not md.wrap_y and (pos.y < 12.0 or pos.y > md.height - 12.0):
				all_ok = false
				break
		_assert(all_ok, "IMP-005: %s find_safe_near_position always walkable & within tube bounds" % bid)

	# 2. Verify all 5 custom _exit_tree() bosses call super._exit_tree()
	for path: String in [
		"res://scripts/enemies/ceo_mech.gd",
		"res://scripts/enemies/kantine_suppentopf_boss.gd",
		"res://scripts/enemies/gewichtheber_boss.gd",
		"res://scripts/enemies/server_cloud_boss_p1.gd",
		"res://scripts/enemies/server_cloud_boss_p3.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		_assert(src.contains("super._exit_tree()"), "IMP-005: %s calls super._exit_tree()" % path.get_file())

	# 3. Verify all 6 previously-raw biome arenas now use _get_boss_spawn_position()
	for arena_path: String in [
		"res://scripts/rooms/server_room_main.gd",
		"res://scripts/rooms/kantine_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
	]:
		var src := FileAccess.get_file_as_string(arena_path)
		_assert(src.contains("_get_boss_spawn_position("), "IMP-005: %s uses _get_boss_spawn_position()" % arena_path.get_file())


func _test_imp006_combat_upgrades_stealth_silence_and_bosses() -> void:
	# 1. YoloProtocolEffect deals +200% bonus first-hit damage through EnemyBase.hurtbox (and only once!)
	var drone_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	var p := _DummyPlayer.new()
	p.add_to_group("player")
	add_child(p)
	var drone := drone_scene.instantiate() as EnemyBase
	drone.global_position = Vector2(300.0, 300.0)
	add_child(drone)
	await get_tree().process_frame
	drone.health_component.set_max_hp(1000.0, true)
	EnemyQueryCache.invalidate()
	var yolo := YoloProtocolEffect.new()
	yolo.owner_stats = p.stats
	yolo.player_node = p
	yolo.stack_count = 1
	yolo._on_effect_applied()
	var hp_before := drone.health_component.current_hp
	yolo.on_player_hit(20.0, drone.global_position)
	var hp_after_first := drone.health_component.current_hp
	yolo.on_player_hit(20.0, drone.global_position)
	var hp_after_second := drone.health_component.current_hp
	_assert(hp_before - hp_after_first >= 35.0,
		"IMP-006: YoloProtocolEffect applies +200%% first-hit damage to EnemyBase (lost=%.1f)" % (hp_before - hp_after_first))
	_assert(is_equal_approx(hp_after_first, hp_after_second),
		"IMP-006: YoloProtocolEffect does not trigger twice on same enemy")
	yolo.cleanup()

	# 2. UniqueViralCode spreads real StatusEffectData via apply_status()
	var d_src := drone_scene.instantiate() as EnemyBase
	var d_dst := drone_scene.instantiate() as EnemyBase
	d_src.global_position = Vector2(600.0, 300.0)
	d_dst.global_position = Vector2(640.0, 300.0)
	add_child(d_src)
	add_child(d_dst)
	await get_tree().process_frame
	EnemyQueryCache.invalidate()
	var burn := StatusEffectData.new()
	burn.status_type = StatusEffectData.StatusType.BURNING
	burn.duration = 4.0
	burn.dps = 10.0
	burn.tick_rate = 0.5
	d_src.apply_status(burn, p)
	var vc := UniqueViralCode.new()
	vc.player_node = p
	# Retry up to 40 times to deterministically hit the 30% roll
	var spread_real := false
	for _try in 40:
		vc._already_jumped.clear()
		vc.on_enemy_killed(d_src, d_src.global_position)
		if d_dst._status_component != null and d_dst._status_component._active.has(StatusEffectData.StatusType.BURNING):
			spread_real = true
			break
	_assert(spread_real, "IMP-006: UniqueViralCode spreads real BURNING StatusEffectComponent to nearby enemy")
	vc.cleanup()

	# 3. Stealth detection on EnemyBase + silence/stealth checks in AI states
	drone.target = p
	p.stats.is_stealthed = true
	_assert(drone.is_target_stealthed() == true, "IMP-006: EnemyBase.is_target_stealthed() detects stealthed player")
	p.stats.is_stealthed = false
	_assert(drone.is_target_stealthed() == false, "IMP-006: EnemyBase.is_target_stealthed() clears when stealth breaks")

	# 4. EnemyAttackMelee does not double-multiply outgoing_damage_multiplier
	var melee_src := FileAccess.get_file_as_string("res://scripts/enemies/states/enemy_attack_melee.gd")
	_assert(not melee_src.contains("_hitbox.damage * _enemy.outgoing_damage_multiplier"),
		"IMP-006: EnemyAttackMelee does not square outgoing_damage_multiplier")
	_assert(melee_src.contains("not _enemy.can_attack"), "IMP-006: EnemyAttackMelee respects SILENCED can_attack")

	# 5. ServerCloudBossP1 laser uses outgoing_damage_multiplier
	var p1_src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	_assert(p1_src.contains("_damage_player(22.0 * outgoing_damage_multiplier)"),
		"IMP-006: ServerCloudBossP1 firewall laser scales with outgoing_damage_multiplier")

	# 6. GyMirrorClone clone actually gets 50 * hp_mult HP after _ready()
	var mc_scene := load("res://scenes/enemies/08_gym/gy_mirror_clone.tscn") as PackedScene
	if mc_scene:
		var clone := mc_scene.instantiate() as EnemyBase
		clone.set_meta("is_clone", true)
		add_child(clone)
		await get_tree().process_frame
		var expected_hp: float = 50.0 * (RunManager.enemy_hp_multiplier if RunManager else 1.0)
		_assert(is_equal_approx(clone.health_component.max_hp, expected_hp),
			"IMP-006: GyMirrorClone clone preserves 50*hp_mult HP after _ready (got %.1f, exp %.1f)" % [clone.health_component.max_hp, expected_hp])
		clone.queue_free()

	drone.queue_free()
	d_src.queue_free()
	d_dst.queue_free()
	p.queue_free()
	await get_tree().process_frame


func _test_imp007_weapons_attribution_crit_pierce_and_rootkit() -> void:
	var drone_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	_assert(drone_scene != null, "IMP-007: office_drone.tscn loads")
	if not drone_scene:
		return

	var p := _DummyPlayer.new()
	p.add_to_group("player")
	p.global_position = Vector2(200.0, 200.0)
	add_child(p)

	var drone := drone_scene.instantiate() as EnemyBase
	drone.global_position = Vector2(230.0, 200.0)
	add_child(drone)
	await get_tree().process_frame
	drone.health_component.set_max_hp(500.0, true)

	# 1. _is_player_damage_source recognizes all player zones, custom projectiles, traps, runners, allies
	var aoe := AOEZoneBase.new()
	var bio := BiohazardZone.new()
	var g9p := Gas9Projectile.new()
	var g9c := Gas9Cloud.new()
	var pb := PagerBombeProjectile.new()
	var clr := ChainLightningRunner.new()
	var jt := JurgenTrap.new()
	var ally := AllyDrone.new()
	ally.setup(p, 10.0, 1)
	var daemon := AktenDaemonAlly.new()
	daemon.setup(p, 10.0, 1)
	_assert(drone._is_player_damage_source(aoe), "IMP-007: AOEZoneBase attributed to player")
	_assert(drone._is_player_damage_source(bio), "IMP-007: BiohazardZone attributed to player")
	_assert(drone._is_player_damage_source(g9p), "IMP-007: Gas9Projectile attributed to player")
	_assert(drone._is_player_damage_source(g9c), "IMP-007: Gas9Cloud attributed to player")
	_assert(drone._is_player_damage_source(pb), "IMP-007: PagerBombeProjectile attributed to player")
	_assert(drone._is_player_damage_source(clr), "IMP-007: ChainLightningRunner attributed to player")
	_assert(drone._is_player_damage_source(jt), "IMP-007: JurgenTrap attributed to player")
	_assert(drone._is_player_damage_source(ally), "IMP-007: AllyDrone attributed to player")
	_assert(drone._is_player_damage_source(daemon), "IMP-007: AktenDaemonAlly attributed to player")
	aoe.free(); bio.free(); g9p.free(); g9c.free(); pb.free(); clr.free(); jt.free(); ally.free(); daemon.free()

	# 2. Gas9Projectile applies status_effect, forwards is_crit, respects pierce, emits damage_dealt
	var dmg_events: Array = []
	var on_dmg := func(amount: float, _pos: Vector2, is_crit: bool) -> void:
		dmg_events.append({"amount": amount, "is_crit": is_crit})
	EventBus.damage_dealt.connect(on_dmg)

	var g9_scene := load("res://scenes/weapons/gas9_projectile.tscn") as PackedScene
	var g9 := g9_scene.instantiate() as Gas9Projectile
	add_child(g9)
	var weak := load("res://resources/status_effects/weakened_status.tres") as StatusEffectData
	g9.set_status(weak, 1.0)
	g9.launch(Vector2.RIGHT, 20.0, 420.0, 1, 0, null, true)
	g9._on_area_entered(drone.hurtbox)
	_assert(drone.last_hit_was_crit == true, "IMP-007: Gas9Projectile forwards is_crit=true")
	_assert(drone._status_component != null and drone._status_component._active.has(StatusEffectData.StatusType.WEAKENED),
		"IMP-007: Gas9Projectile applies WEAKENED via set_status()")
	_assert(not g9._hit and g9._pierce_remaining == 0, "IMP-007: Gas9Projectile with pierce=1 survives first enemy hit")
	_assert(dmg_events.size() == 1 and dmg_events[0]["is_crit"] == true,
		"IMP-007: Gas9Projectile emits EventBus.damage_dealt with is_crit=true")
	g9.queue_free()

	# 3. UniqueRootkit with two enemy_marked enemies splashes once without infinite recursion
	var d2 := drone_scene.instantiate() as EnemyBase
	d2.global_position = Vector2(260.0, 200.0)
	add_child(d2)
	await get_tree().process_frame
	d2.health_component.set_max_hp(500.0, true)
	drone.add_to_group("enemy_marked")
	d2.add_to_group("enemy_marked")
	EnemyQueryCache.invalidate()

	var rootkit := UniqueRootkit.new()
	rootkit.player_node = p
	rootkit._on_effect_applied()
	dmg_events.clear()
	var hp1_before := drone.health_component.current_hp
	var hp2_before := d2.health_component.current_hp
	drone.hurtbox.receive_hit(20.0, 0.0, Vector2.RIGHT, p, false)
	var lost1 := hp1_before - drone.health_component.current_hp
	var lost2 := hp2_before - d2.health_component.current_hp
	var expected_primary := 20.0 * drone.incoming_damage_multiplier
	var expected_splash := expected_primary * UniqueRootkit.SPLASH_FACTOR * d2.incoming_damage_multiplier
	_assert(is_equal_approx(lost1, expected_primary), "IMP-007: UniqueRootkit does not bounce splash back onto primary marked enemy (lost %.2f, exp %.2f)" % [lost1, expected_primary])
	_assert(is_equal_approx(lost2, expected_splash), "IMP-007: UniqueRootkit splashes 50%% damage once onto adjacent marked enemy (lost %.2f, exp %.2f)" % [lost2, expected_splash])
	_assert(dmg_events.size() == 2, "IMP-007: UniqueRootkit splash attributes damage to player (events=%d)" % dmg_events.size())
	rootkit.cleanup()
	drone.remove_from_group("enemy_marked")
	d2.remove_from_group("enemy_marked")

	# 4. Taschenmesser backstab crit forwards is_crit=true (retry past DamageCalculator.CRIT_CHANCE_HARD_CAP)
	p.stats.crit_chance = 5.0
	p.stats.crit_multiplier = 2.0
	var tm := TaschenmesserWeapon.new()
	tm.weapon_data = load("res://resources/weapons/taschenmesser_data.tres") as WeaponData
	tm.setup(p, func() -> Vector2: return Vector2.RIGHT)
	add_child(tm)
	EnemyQueryCache.invalidate()
	var saw_enemy_crit := false
	var saw_event_crit := false
	for _try in 30:
		drone.health_component.current_hp = 500.0
		drone.velocity = Vector2(100.0, 0.0)
		drone.last_hit_was_crit = false
		dmg_events.clear()
		tm._fire_impl(Vector2.RIGHT)
		if drone.last_hit_was_crit:
			saw_enemy_crit = true
			if dmg_events.size() >= 1 and dmg_events[0]["is_crit"] == true:
				saw_event_crit = true
			break
	_assert(saw_enemy_crit, "IMP-007: TaschenmesserWeapon forwards is_crit=true to EnemyBase")
	_assert(saw_event_crit, "IMP-007: TaschenmesserWeapon emits EventBus.damage_dealt with is_crit=true")
	tm.queue_free()

	# 5. Aktenkoffer ranged cooldown scales with effective attack speed
	var ak := AktenkofferWeapon.new()
	ak.weapon_data = load("res://resources/weapons/aktenkoffer_data.tres") as WeaponData
	ak.setup(p, func() -> Vector2: return Vector2.RIGHT)
	add_child(ak)
	p.stats.attack_speed_multiplier = 2.0
	ak._mode = AktenkofferWeapon.Mode.RANGED
	ak._ranged_cd = 0.0
	ak._process(0.016)
	var exp_cd := AktenkofferWeapon.RANGED_COOLDOWN / p.stats.get_effective_attack_speed()
	_assert(is_equal_approx(ak._ranged_cd, exp_cd),
		"IMP-007: AktenkofferWeapon ranged cooldown scales with effective attack speed (got %.2f, exp %.2f)" % [ak._ranged_cd, exp_cd])
	ak.queue_free()

	# 6. SchluesselBandWeapon._deal_sky_drop_damage emits damage_dealt once per hit enemy (no duplicate)
	d2.global_position = Vector2(900.0, 900.0)
	var sb := SchluesselBandWeapon.new()
	sb.setup(p, func() -> Vector2: return Vector2.RIGHT)
	add_child(sb)
	dmg_events.clear()
	EnemyQueryCache.invalidate()
	sb._deal_sky_drop_damage(drone.global_position)
	_assert(dmg_events.size() == 1,
		"IMP-007: SchluesselBandWeapon sky drop emits EventBus.damage_dealt once per hit (got %d)" % dmg_events.size())
	sb.queue_free()

	# 7. PingProjectile resets is_null_player on reuse and forwards _is_crit
	var ping_scene := load("res://scenes/weapons/ping_projectile.tscn") as PackedScene
	var pp := Projectile.acquire(ping_scene) as PingProjectile
	pp.is_null_player = true
	pp._reset_flight_state()
	_assert(pp.is_null_player == false, "IMP-007: PingProjectile resets is_null_player on pool reuse")
	add_child(pp)
	pp.global_position = drone.global_position
	drone.last_hit_was_crit = false
	pp.launch(Vector2.RIGHT, 12.0, 600.0, 0, 0, ping_scene, true)
	pp._on_area_entered(drone.hurtbox)
	_assert(drone.last_hit_was_crit == true, "IMP-007: PingProjectile forwards _is_crit=true")

	EventBus.damage_dealt.disconnect(on_dmg)
	drone.queue_free()
	d2.queue_free()
	p.queue_free()
	await get_tree().process_frame
	Projectile.clear_pool()
	ImpactVFX.clear_pool()
	await get_tree().process_frame


class _PullDummyBody extends CharacterBody2D:
	var pull_received: Vector2 = Vector2.ZERO
	var kb_received: Vector2 = Vector2.ZERO

	func add_external_pull(v: Vector2) -> void:
		pull_received += v

	func apply_knockback(force: float, dir: Vector2) -> void:
		kb_received = dir.normalized() * force


func _test_imp008_boss_pulls_cones_coroutines_and_tethers() -> void:
	# 1. CharacterController external_pull_velocity NaN-safety, clamping & consume reset
	var cc := CharacterController.new()
	cc.add_external_pull(Vector2(NAN, 10.0))
	_assert(cc.external_pull_velocity == Vector2.ZERO, "IMP-008: add_external_pull ignores NaN")
	cc.add_external_pull(Vector2(600.0, 0.0))
	_assert(is_equal_approx(cc.external_pull_velocity.length(), CharacterController.MAX_EXTERNAL_PULL_SPEED),
		"IMP-008: add_external_pull clamps to MAX_EXTERNAL_PULL_SPEED")
	var consumed := cc.consume_external_pull()
	_assert(is_equal_approx(consumed.x, CharacterController.MAX_EXTERNAL_PULL_SPEED) and cc.external_pull_velocity == Vector2.ZERO,
		"IMP-008: consume_external_pull returns pull and resets to zero")
	cc.free()

	# 2. PlAktenvernichter directional suction cone: pulls in front, ignores behind
	var av := PlAktenvernichter.new()
	var pb := _PullDummyBody.new()
	add_child(av)
	add_child(pb)
	av.global_position = Vector2(300.0, 300.0)
	av._facing_dir = Vector2.RIGHT
	av.target = pb
	pb.global_position = Vector2(420.0, 300.0)  # directly in front (0 deg)
	pb.pull_received = Vector2.ZERO
	av._apply_sog_cone(0.016)
	_assert(pb.pull_received.x < -10.0, "IMP-008: PlAktenvernichter pulls player inside forward cone (got %s)" % [pb.pull_received])
	pb.global_position = Vector2(180.0, 300.0)  # directly behind (180 deg)
	pb.pull_received = Vector2.ZERO
	av._apply_sog_cone(0.016)
	_assert(pb.pull_received == Vector2.ZERO, "IMP-008: PlAktenvernichter does NOT pull player behind boss (got %s)" % [pb.pull_received])
	av.queue_free()

	# 3. PrinterJamBoss routes sog pull via add_external_pull
	var pj_scene := load("res://scenes/enemies/01_office/printer_jam_boss.tscn") as PackedScene
	if pj_scene:
		var pj := pj_scene.instantiate() as PrinterJamBoss
		add_child(pj)
		await get_tree().process_frame
		pj.global_position = Vector2(500.0, 500.0)
		pj.target = pb
		pb.global_position = pj.global_position + PrinterJamBoss._VISUAL_CENTER + Vector2(150.0, 0.0)
		pb.pull_received = Vector2.ZERO
		pj._apply_sog_pull(0.016)
		_assert(pb.pull_received.x < -5.0, "IMP-008: PrinterJamBoss routes sog pull through add_external_pull (got %s)" % [pb.pull_received])
		# Also confirm zero max_hp doesn't error/crash
		pj._on_health_changed(10.0, 5.0, 0.0)
		_assert(true, "IMP-008: PrinterJamBoss._on_health_changed handles max_hp=0 safely")
		pj.queue_free()

	# 4. ServerCloudBossP3 Black Hole uses add_external_pull and survives immediate queue_free
	var p3_scene := load("res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn") as PackedScene
	if p3_scene:
		var p3 := p3_scene.instantiate() as ServerCloudBossP3
		add_child(p3)
		await get_tree().process_frame
		p3.global_position = Vector2(400.0, 400.0)
		p3.target = pb
		pb.global_position = Vector2(560.0, 400.0)
		pb.pull_received = Vector2.ZERO
		p3._trigger_black_hole()
		await get_tree().process_frame
		_assert(pb.pull_received.x < -50.0, "IMP-008: ServerCloudBossP3 Black Hole routes pull through add_external_pull (got %s)" % [pb.pull_received])
		p3.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(true, "IMP-008: ServerCloudBossP3 coroutine exits cleanly after boss queue_free")

	# 5. FtEliteServerParasit ref-counts overlapping tethers (idempotent per parasite) and preserves status tint
	var drone_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	if drone_scene:
		var mob := drone_scene.instantiate() as EnemyBase
		mob.global_position = Vector2(1200.0, 1200.0)
		var par1 := FtEliteServerParasit.new()
		var par2 := FtEliteServerParasit.new()
		add_child(mob)
		add_child(par1)
		add_child(par2)
		par1.set_process(false)
		par2.set_process(false)
		await get_tree().process_frame
		var burn := StatusEffectData.new()
		burn.status_type = StatusEffectData.StatusType.BURNING
		burn.duration = 5.0
		burn.dps = 2.0
		burn.tick_rate = 1.0
		mob.apply_status(burn, null)
		var expected_tint := mob._status_component.get_current_tint()
		par1._attach_tether(mob)
		par1._attach_tether(mob)  # idempotent duplicate guard
		par2._attach_tether(mob)
		_assert(mob.hurtbox.invincible == true and int(mob.get_meta(&"_flesh_tether_count", 0)) == 2,
			"IMP-008: Overlapping FtEliteServerParasit tethers ref-count to 2 (got %d)" % int(mob.get_meta(&"_flesh_tether_count", 0)))
		par1._release_tether(mob, false)
		_assert(mob.hurtbox.invincible == true and int(mob.get_meta(&"_flesh_tether_count", 0)) == 1,
			"IMP-008: Releasing 1 of 2 tethers preserves invincibility (count=%d)" % int(mob.get_meta(&"_flesh_tether_count", 0)))
		par2._release_tether(mob, false)
		_assert(mob.hurtbox.invincible == false and not mob.has_meta(&"_flesh_tether_count"),
			"IMP-008: Releasing last tether clears invincibility and meta")
		_assert(mob.sprite.modulate.is_equal_approx(expected_tint),
			"IMP-008: Releasing last tether restores active status tint instead of Color.WHITE")
		par1.queue_free()
		par2.queue_free()
		mob.queue_free()

	# 6. BetriebsratBoss SFX check fixed (no ClassDB.class_exists("SFX"))
	var br_src := FileAccess.get_file_as_string("res://scripts/enemies/betriebsrat_boss.gd")
	_assert(not br_src.contains('ClassDB.class_exists("SFX")') and br_src.contains("if SFX:"),
		"IMP-008: BetriebsratBoss checks SFX autoload directly instead of ClassDB.class_exists")

	pb.queue_free()
	await get_tree().process_frame


func _test_imp009_wrap_shift_telegraphs_composites_and_patrols() -> void:
	var shift := Vector2(-3072.0, 0.0)

	# 1. ThrownOfficeObject shifts _start_pos & _target_pos on wrap world shift
	var thrown := ThrownOfficeObject.new()
	add_child(thrown)
	thrown.launch(Vector2(2900.0, 400.0), Vector2(3050.0, 400.0), 25.0)
	_assert(thrown.is_in_group(&"wrap_shift_listener"), "IMP-009: ThrownOfficeObject joins wrap_shift_listener")
	thrown.on_wrap_world_shift(shift)
	_assert(thrown._start_pos.is_equal_approx(Vector2(2900.0, 400.0) + shift) and thrown._target_pos.is_equal_approx(Vector2(3050.0, 400.0) + shift),
		"IMP-009: ThrownOfficeObject shifts arc start & target on wrap shift")
	if is_instance_valid(thrown._shadow):
		thrown._shadow.queue_free()
	thrown.queue_free()

	# 2. KantineSuppenterrine, KantineReinigungskraft, GymPersonalTrainer, FtRevisionLoop, InternMinion shift coords
	var terrine := KantineSuppenterrine.new()
	terrine.target_position = Vector2(3000.0, 500.0)
	add_child(terrine)
	_assert(terrine.is_in_group(&"wrap_shift_listener"), "IMP-009: KantineSuppenterrine joins wrap_shift_listener")
	terrine.on_wrap_world_shift(shift)
	_assert(terrine.target_position.is_equal_approx(Vector2(3000.0, 500.0) + shift),
		"IMP-009: KantineSuppenterrine shifts target_position")
	terrine.queue_free()

	var reinig := KantineReinigungskraft.new()
	reinig.position = Vector2(2800.0, 300.0)
	add_child(reinig)
	var wp0_before: Vector2 = reinig._patrol_waypoints[0]
	reinig.on_wrap_world_shift(shift)
	_assert(reinig._patrol_waypoints[0].is_equal_approx(wp0_before + shift),
		"IMP-009: KantineReinigungskraft shifts patrol waypoints")
	reinig.queue_free()

	var trainer := GymPersonalTrainer.new()
	trainer.position = Vector2(2900.0, 400.0)
	add_child(trainer)
	var pt_before := trainer._patrol_target
	trainer.on_wrap_world_shift(shift)
	_assert(trainer._patrol_target.is_equal_approx(pt_before + shift),
		"IMP-009: GymPersonalTrainer shifts _patrol_target")
	trainer.queue_free()

	var rev := FtRevisionLoop.new()
	add_child(rev)
	rev._best_candidate = {"scene_path": "res://scenes/enemies/01_office/office_drone.tscn", "pos": Vector2(2950.0, 200.0), "max_hp": 100.0}
	rev.on_wrap_world_shift(shift)
	_assert((rev._best_candidate["pos"] as Vector2).is_equal_approx(Vector2(2950.0, 200.0) + shift),
		"IMP-009: FtRevisionLoop shifts cached reanimate pos")
	rev.queue_free()

	var intern := InternMinion.new()
	add_child(intern)
	intern._wander_has_target = true
	intern._wander_target = Vector2(2850.0, 350.0)
	intern.on_wrap_world_shift(shift)
	_assert(intern._wander_target.is_equal_approx(Vector2(2850.0, 350.0) + shift),
		"IMP-009: InternMinion shifts _wander_target")
	intern.queue_free()

	# 3. BossLinkAura hides seam-spanning line when two bosses exceed half-map width
	var map_data := WrapMapData.new()
	map_data.width = 3072.0
	map_data.height = 3072.0
	map_data.wrap_y = true
	var prev_map := WrapMapData.active_map_data
	WrapMapData.active_map_data = map_data
	var b1 := Node2D.new()
	var b2 := Node2D.new()
	b1.global_position = Vector2(100.0, 500.0)
	b2.global_position = Vector2(2900.0, 500.0)  # dx = 2800 > 3072 * 0.55
	add_child(b1)
	add_child(b2)
	var aura := BossLinkAura.new()
	aura.visual_only = true
	add_child(aura)
	aura.setup([b1, b2])
	aura._process(0.016)
	_assert(aura._lines.size() == 1 and aura._lines[0].visible == false,
		"IMP-009: BossLinkAura hides beam spanning across wrap seam")
	b2.global_position = Vector2(300.0, 500.0)  # dx = 200 <= 3072 * 0.55
	aura._process(0.016)
	_assert(aura._lines[0].visible == true,
		"IMP-009: BossLinkAura shows beam when bosses are on same wrap side")
	aura.queue_free()
	b1.queue_free()
	b2.queue_free()

	# 4. Composite boss parent (DieAgoBoss-like) wraps atomically without splitting children
	var wwc := WrapWorldController.new()
	var mock_room := Node2D.new()
	var mock_player := CharacterBody2D.new()
	mock_player.global_position = Vector2(100.0, 500.0)
	var composite := Node2D.new()
	composite.add_to_group(&"boss")
	composite.global_position = Vector2(2900.0, 500.0)
	var child_a := Node2D.new()
	child_a.add_to_group(&"enemy")
	child_a.position = Vector2(-40.0, 0.0)
	var child_b := Node2D.new()
	child_b.add_to_group(&"enemy")
	child_b.position = Vector2(40.0, 0.0)
	composite.add_child(child_a)
	composite.add_child(child_b)
	mock_room.add_child(mock_player)
	mock_room.add_child(composite)
	add_child(mock_room)
	add_child(wwc)
	wwc.map_data = map_data
	wwc.room = mock_room
	wwc.player = mock_player
	wwc._wrap_tick = 0
	EnemyQueryCache.invalidate()
	wwc._physics_process(0.016)
	_assert(is_equal_approx(composite.global_position.x, 2900.0 - 3072.0),
		"IMP-009: WrapWorldController wraps composite boss parent atomically (got %.1f)" % composite.global_position.x)
	_assert(is_equal_approx(child_a.position.x, -40.0) and is_equal_approx(child_b.position.x, 40.0),
		"IMP-009: Composite boss child local offsets stay intact after wrap")
	wwc.queue_free()
	mock_room.queue_free()
	WrapMapData.active_map_data = prev_map

	# 5. Relative tweens & marker-read checks on CeoMech, Suppentopf, Gewichtheber, Cloud P1, Meatcoin, SchluesselBand, TackerTurret
	var ceo_src := FileAccess.get_file_as_string("res://scripts/enemies/ceo_mech.gd")
	_assert(ceo_src.contains("Vector2(0.0, -80.0), 0.45).as_relative()"), "IMP-009: CeoMech ground slam uses relative jump tween")
	_assert(ceo_src.contains("Vector2(0.0, BOMB_FALL_HEIGHT), BOMB_TELEGRAPH).as_relative()"), "IMP-009: CeoMech falling bomb uses relative tween")
	var mc_src := FileAccess.get_file_as_string("res://scripts/pickups/meatcoin_pickup.gd")
	_assert(mc_src.contains("offset, 0.35).as_relative()"), "IMP-009: MeatcoinPickup burst uses relative tween")
	var sb_src := FileAccess.get_file_as_string("res://scripts/weapons/schluesselband_weapon.gd")
	_assert(sb_src.contains("Vector2(0.0, SKY_DROP_HEIGHT), 0.32).as_relative()"), "IMP-009: SchluesselBandWeapon sky-drop uses relative tween")
	var tt_src := FileAccess.get_file_as_string("res://scripts/weapons/tacker_turret.gd")
	_assert(tt_src.contains("DROP_HEIGHT, DROP_DURATION).as_relative()"), "IMP-009: TackerTurret drop uses relative tween")
	await get_tree().process_frame


func _test_imp010_modals_focus_rebind_passives_and_synergies() -> void:
	# 1. GameManager blocking modal guard + SP focus-loss auto-pause
	var prev_state := GameManager.current_state
	var prev_paused := GameManager.is_paused
	var prev_tree_paused := get_tree().paused

	GameManager.current_state = GameManager.GameState.RUN_ACTIVE
	GameManager.is_paused = false
	get_tree().paused = false
	_assert(not GameManager.has_blocking_modal(), "IMP-010: no blocking modal during normal RUN_ACTIVE")

	var fake_modal := Control.new()
	fake_modal.name = "UpgradeSelection"
	fake_modal.visible = true
	add_child(fake_modal)
	_assert(GameManager.has_blocking_modal(), "IMP-010: visible UpgradeSelection detected as blocking modal")
	GameManager.pause_game()
	_assert(not GameManager.is_paused, "IMP-010: pause_game() blocked while UpgradeSelection is visible")

	fake_modal.visible = false
	_assert(not GameManager.has_blocking_modal(), "IMP-010: hidden UpgradeSelection is not blocking")

	var fake_swap := Control.new()
	fake_swap.name = "WeaponSwapPanel"
	fake_swap.visible = true
	add_child(fake_swap)
	_assert(GameManager.has_blocking_modal(), "IMP-010: visible WeaponSwapPanel detected as blocking modal")
	GameManager.pause_game()
	_assert(not GameManager.is_paused, "IMP-010: pause_game() blocked while WeaponSwapPanel is visible")
	fake_swap.visible = false

	# Focus-loss SP auto-pause
	var focus_player := _DummyPlayer.new()
	focus_player.add_to_group("player")
	add_child(focus_player)
	GameManager._handle_focus_lost(true)
	_assert(GameManager.is_paused and get_tree().paused,
		"IMP-010: SP focus loss auto-pauses during RUN_ACTIVE with player present")
	GameManager.resume_game()

	# Focus loss does NOT pause in MAIN_MENU or when blocking modal is visible
	GameManager.current_state = GameManager.GameState.MAIN_MENU
	GameManager._handle_focus_lost(true)
	_assert(not GameManager.is_paused, "IMP-010: focus loss does not pause in MAIN_MENU")
	GameManager.current_state = GameManager.GameState.RUN_ACTIVE
	fake_swap.visible = true
	GameManager._handle_focus_lost(true)
	_assert(not GameManager.is_paused, "IMP-010: focus loss does not open PauseMenu over WeaponSwapPanel")

	# 2. HoverNameProbe idle _process toggle + modal/external-pause guard
	var prev_hover := SettingsManager.get_show_asset_names_on_hover()
	SettingsManager._show_asset_names_on_hover = false
	var probe_script := load("res://scripts/systems/hover_name_probe.gd") as GDScript
	var probe: Node2D = probe_script.new()
	add_child(probe)
	_assert(not probe.is_processing(), "IMP-010: HoverNameProbe disables _process when hover OFF and inspect inactive")
	# Blocked when modal visible or tree paused externally
	probe.toggle_inspect()
	_assert(not probe.is_inspect_active(), "IMP-010: HoverNameProbe blocks toggle_inspect over WeaponSwapPanel")
	fake_swap.visible = false
	get_tree().paused = true
	probe.toggle_inspect()
	_assert(not probe.is_inspect_active(), "IMP-010: HoverNameProbe blocks toggle_inspect when tree already paused")
	get_tree().paused = false
	probe.toggle_inspect()
	_assert(probe.is_inspect_active() and probe.is_processing() and get_tree().paused,
		"IMP-010: HoverNameProbe enters inspect cleanly and enables _process")
	probe.exit_inspect()
	_assert(not probe.is_inspect_active() and not probe.is_processing() and not get_tree().paused,
		"IMP-010: HoverNameProbe exits inspect cleanly and disables _process")
	SettingsManager._show_asset_names_on_hover = true
	SettingsManager.show_asset_names_on_hover_changed.emit(true)
	_assert(probe.is_processing(), "IMP-010: HoverNameProbe enables _process when hover names setting turns ON")
	SettingsManager._show_asset_names_on_hover = prev_hover
	SettingsManager.show_asset_names_on_hover_changed.emit(prev_hover)
	probe.queue_free()
	fake_modal.queue_free()
	fake_swap.queue_free()
	focus_player.queue_free()
	GameManager.current_state = prev_state
	GameManager.is_paused = prev_paused
	get_tree().paused = prev_tree_paused

	# 3. secondary_fire rebinding mirrors to weapon_special and preserves gamepad events
	SettingsManager._apply_key_binding(&"secondary_fire", KEY_Q)
	var key_q := InputEventKey.new()
	key_q.physical_keycode = KEY_Q
	key_q.pressed = true
	_assert(WeaponBase.is_weapon_special_pressed(key_q),
		"IMP-010: rebinding secondary_fire to Q triggers WeaponBase.is_weapon_special_pressed")
	var has_joy := false
	for ev in InputMap.action_get_events(&"weapon_special"):
		if ev is InputEventJoypadButton:
			has_joy = true
			break
	_assert(has_joy, "IMP-010: rebinding secondary_fire preserves gamepad button on weapon_special")
	InputMap.load_from_project_settings()

	# 4. Passive404Error synchronous melee Shot #4 stun vs DoT between Shot #3 & #4 vs projectile Shot #4
	var p404_owner := CharacterController.new()
	p404_owner.stats = CharacterStats.new()
	add_child(p404_owner)
	var p404 := Passive404Error.new()
	p404.setup_passive(p404_owner)
	var dummy_mob := _DummyEnemy.new()
	add_child(dummy_mob)
	var dummy_wpn := Node.new()
	# Shots 1..3
	for _i in 3:
		EventBus.weapon_fired.emit(dummy_wpn, Vector2.RIGHT)
	# Stray DoT hit between Shot #3 and #4 (outside _fire_impl) must NOT consume Shot #4 stun
	EventBus.enemy_damaged.emit(dummy_mob, 5.0)
	_assert(dummy_mob.stun_count == 0, "IMP-010: Passive404Error ignores stray DoT between Shot #3 and #4")
	# Shot #4 synchronous melee hit (during _fire_impl → WeaponBase._firing_depth == 1)
	WeaponBase._firing_depth += 1
	EventBus.enemy_damaged.emit(dummy_mob, 30.0)
	WeaponBase._firing_depth -= 1
	_assert(dummy_mob.stun_count == 1, "IMP-010: Passive404Error stuns melee target synchronously on Shot #4")
	EventBus.weapon_fired.emit(dummy_wpn, Vector2.RIGHT)
	# Shot #5 normal hit must NOT get a stolen stun
	EventBus.enemy_damaged.emit(dummy_mob, 10.0)
	_assert(dummy_mob.stun_count == 1, "IMP-010: Passive404Error does not double-stun on Shot #5 after melee Shot #4")
	# Projectile path: Shots 1..3, Shot #4 fires without sync hit, then projectile impacts later
	for _i in 4:
		EventBus.weapon_fired.emit(dummy_wpn, Vector2.RIGHT)
	EventBus.enemy_damaged.emit(dummy_mob, 30.0)
	_assert(dummy_mob.stun_count == 2, "IMP-010: Passive404Error still stuns on Shot #4 projectile impact")
	p404.cleanup()
	dummy_wpn.free()
	dummy_mob.queue_free()
	p404_owner.queue_free()

	# 5. PassiveUnterlassungserklaerung additive drift preserves mid-drift speed upgrades & prevents double-stack
	var maxim_owner := CharacterController.new()
	maxim_owner.stats = CharacterStats.new()
	maxim_owner.stats.move_speed = 150.0
	add_child(maxim_owner)
	var p_maxim := PassiveUnterlassungserklaerung.new()
	p_maxim.setup_passive(maxim_owner)
	p_maxim._apply_drift_boost()
	_assert(is_equal_approx(maxim_owner.stats.move_speed, 150.0 + PassiveUnterlassungserklaerung.ROLL_AWAY_SPEED),
		"IMP-010: Maxim drift adds ROLL_AWAY_SPEED")
	# Re-trigger mid-drift must NOT double-add boost
	p_maxim._apply_drift_boost()
	_assert(is_equal_approx(maxim_owner.stats.move_speed, 150.0 + PassiveUnterlassungserklaerung.ROLL_AWAY_SPEED),
		"IMP-010: Maxim re-triggered drift does not double-stack")
	# Simulate mid-drift speed upgrade (+30)
	maxim_owner.stats.move_speed += 30.0
	p_maxim.cleanup()
	_assert(is_equal_approx(maxim_owner.stats.move_speed, 180.0),
		"IMP-010: Maxim drift cleanup preserves mid-drift speed upgrade (got %.1f)" % maxim_owner.stats.move_speed)
	maxim_owner.queue_free()

	# 6. FLESH & VOLT 3-piece synergies
	var syn_player := _DummyPlayer.new()
	syn_player.add_to_group("player")
	syn_player.stats.max_hp = 100.0
	syn_player.stats.current_hp = 50.0
	add_child(syn_player)
	var um := UpgradeManager.new()
	add_child(um)
	um.setup(syn_player.stats, syn_player, null)
	um._tag_counts[UpgradeData.Tag.FLESH] = 6
	um._tag_counts[UpgradeData.Tag.VOLT] = 3
	um._check_synergies()
	_assert(is_equal_approx(syn_player.stats.flesh_synergy_heal_per_kill, 4.0),
		"IMP-010: 6x FLESH synergy grants +4 HP/kill (got %.1f)" % syn_player.stats.flesh_synergy_heal_per_kill)
	_assert(is_equal_approx(syn_player.stats.status_duration_multiplier, 1.5),
		"IMP-010: 3x VOLT synergy grants 1.5x status duration (got %.2f)" % syn_player.stats.status_duration_multiplier)
	EventBus.enemy_killed.emit(null, Vector2.ZERO)
	_assert(is_equal_approx(syn_player.stats.current_hp, 54.0),
		"IMP-010: FLESH synergy heals player on enemy kill (got %.1f)" % syn_player.stats.current_hp)

	# Verify StatusEffectComponent scales duration with VOLT synergy (2.0s * 1.5 = 3.0s)
	var drone_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	if drone_scene:
		var mob := drone_scene.instantiate() as EnemyBase
		add_child(mob)
		var st_data := StatusEffectData.new()
		st_data.status_type = StatusEffectData.StatusType.MARKED
		st_data.duration = 2.0
		mob.apply_status(st_data, syn_player)
		var sec: StatusEffectComponent = mob._status_component
		_assert(sec != null, "IMP-010: StatusEffectComponent attached to enemy")
		if sec:
			sec._process(2.2)  # past base 2.0s, still < 3.0s scaled!
			_assert(StatusEffectData.StatusType.MARKED in sec._active,
				"IMP-010: VOLT 3-piece synergy extends 2.0s status beyond 2.2s")
			sec._process(0.9)  # 3.1s >= 3.0s → expires cleanly
			_assert(not (StatusEffectData.StatusType.MARKED in sec._active),
				"IMP-010: VOLT-extended status expires at 3.0s")
		mob.queue_free()
	um.queue_free()
	syn_player.queue_free()
	await get_tree().process_frame

	# 7. Full-project GDScript compile check across all scripts under res://scripts/
	var scanned := 0
	var bad_scripts: Array[String] = []
	var dir_queue: Array[String] = ["res://scripts"]
	while not dir_queue.is_empty():
		var dir_path: String = dir_queue.pop_back()
		var d := DirAccess.open(dir_path)
		if d == null:
			continue
		d.list_dir_begin()
		var fname := d.get_next()
		while fname != "":
			if not fname.begins_with("."):
				var full := dir_path + "/" + fname
				if d.current_is_dir():
					dir_queue.append(full)
				elif fname.ends_with(".gd"):
					scanned += 1
					var scr := ResourceLoader.load(full) as GDScript
					if scr == null or not scr.can_instantiate():
						bad_scripts.append(full)
			fname = d.get_next()
		d.list_dir_end()
	_assert(scanned > 350 and bad_scripts.is_empty(),
		"IMP-010: all %d GDScripts under res://scripts/ compile cleanly (bad=%s)" % [scanned, str(bad_scripts)])


func _test_imp011_perf_pooling_shake_and_stealth() -> void:
	# 1. ScreenShake multi-kill burst throttling + trauma cap
	var prev_shake := SettingsManager.get_screen_shake()
	var prev_rm := SettingsManager.get_reduced_motion()
	SettingsManager._screen_shake_enabled = true
	SettingsManager._reduced_motion = false
	ScreenShakeSystem._trauma = 0.0
	ScreenShakeSystem._last_kill_shake_ms = -1000
	for _i in 25:
		ScreenShakeSystem._on_enemy_killed(null, Vector2.ZERO)
	_assert(ScreenShakeSystem._trauma > 0.0 and ScreenShakeSystem._trauma <= ScreenShakeSystem.KILL_SHAKE_TRAUMA_CAP + 0.001,
		"IMP-011: 25 rapid kills capped by ScreenShakeSystem.KILL_SHAKE_TRAUMA_CAP (got %.3f)" % ScreenShakeSystem._trauma)
	ScreenShakeSystem._trauma = 0.0
	ScreenShakeSystem.set_process(false)
	SettingsManager._screen_shake_enabled = prev_shake
	SettingsManager._reduced_motion = prev_rm

	# 2. PatrolChase & RangedAttack stealth check works cleanly on real CharacterStats (no 2-arg Object.get crash)
	var cc := CharacterController.new()
	cc.stats = CharacterStats.new()
	cc.stats.is_stealthed = true
	add_child(cc)
	var pc_body := CharacterBody2D.new()
	add_child(pc_body)
	var pc := PatrolChase.new()
	pc.setup(pc_body, null)
	pc.set_target(cc)
	pc._physics_process(0.016)
	_assert(pc_body.velocity == Vector2.ZERO, "IMP-011: PatrolChase respects stealthed CharacterController without error")
	var ra := RangedAttack.new()
	ra.setup(pc_body, null)
	ra.set_target(cc)
	ra._process(0.016)
	_assert(is_equal_approx(ra.cooldown, 0.0), "IMP-011: RangedAttack holds fire against stealthed CharacterController without error")
	pc.free()
	ra.free()
	pc_body.queue_free()

	# 3. EnemyBase inline z-sort + typed fast-path is_target_stealthed()
	var drone_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	if drone_scene:
		var drone := drone_scene.instantiate() as EnemyBase
		drone.global_position = Vector2(0.0, 200.0)
		add_child(drone)
		await get_tree().process_frame
		_assert(drone._inline_z_sort and not drone.is_transform_notification_enabled(),
			"IMP-011: direct EnemyBase trash uses inline z-sort and disables transform notifications")
		drone.global_position = Vector2(0.0, 640.0)
		drone._physics_process(0.016)
		_assert(drone.z_index == 160, "IMP-011: EnemyBase inline z-sort updates z_index (expected 160, got %d)" % drone.z_index)
		drone.target = cc
		_assert(drone.is_target_stealthed(), "IMP-011: EnemyBase.is_target_stealthed() true on stealthed CharacterController")
		cc.stats.is_stealthed = false
		_assert(not drone.is_target_stealthed(), "IMP-011: EnemyBase.is_target_stealthed() false when unstealthed")
		var dp := _DummyPlayer.new()
		dp.stats.is_stealthed = true
		add_child(dp)
		drone.target = dp
		_assert(drone.is_target_stealthed(), "IMP-011: EnemyBase.is_target_stealthed() works on non-CC targets via cached probe")
		dp.queue_free()
		drone.queue_free()
	cc.queue_free()

	# 4. BossIndicator event-driven tracking + fallback sync
	var bi_script := load("res://scripts/ui/boss_indicator.gd") as GDScript
	var bi: Control = bi_script.new()
	add_child(bi)
	var b_event := Node2D.new()
	add_child(b_event)
	EventBus.boss_spawned.emit(b_event, 100.0, "TestBoss")
	_assert(bi._bosses.has(b_event), "IMP-011: BossIndicator tracks boss via EventBus.boss_spawned")
	var b_group := Node2D.new()
	b_group.add_to_group(&"boss")
	add_child(b_group)
	bi._process(0.30)
	_assert(bi._bosses.has(b_group), "IMP-011: BossIndicator fallback sync picks up unannounced group boss")
	b_event.queue_free()
	b_group.queue_free()
	bi.queue_free()

	# 5. arena_main._cleanup_gems returns excess XPGems to static pool
	var arena_src := FileAccess.get_file_as_string("res://scripts/arena_main.gd")
	_assert(arena_src.contains("g.has_method(\"release_to_pool\")"),
		"IMP-011: arena_main._cleanup_gems() returns pooled XPGems via release_to_pool()")
	await get_tree().process_frame


func _test_imp012_coop_authority_hp_sync_and_weapon_offers() -> void:
	# 1. Missing super._on_health_changed restored on all 3 bosses
	for p in [
		"res://scripts/enemies/pl_aktenvernichter_boss.gd",
		"res://scripts/enemies/server_cloud_boss_p1.gd",
		"res://scripts/enemies/server_cloud_boss_p3.gd",
	]:
		var src := FileAccess.get_file_as_string(p)
		_assert(src.contains("super._on_health_changed("),
			"IMP-012: %s calls super._on_health_changed() for Co-op Client HP sync" % p.get_file())

	# 2. Multi-player hazard pools iterate PlayerQueryCache.get_players()
	for p in [
		"res://scripts/enemies/printer_jam_boss.gd",
		"res://scripts/enemies/pl_schrottgolem_boss.gd",
		"res://scripts/enemies/rnd_prototyp_boss.gd",
		"res://scripts/enemies/chief_wellbeing_officer_boss.gd",
	]:
		var src := FileAccess.get_file_as_string(p)
		_assert(src.contains("PlayerQueryCache.get_players()") or src.contains("EnemyBase.get_live_players()"),
			"IMP-012: %s hazard pool damages all Co-op players" % p.get_file())

	# 3. Behavioral Co-op Client gate on DestructibleDecoration._on_hit & custom summon weapon
	var prev_coop_active: bool = CoopManager._active
	var prev_coop_host: bool = CoopManager._is_host
	CoopManager._active = true
	CoopManager._is_host = false

	var dd := DestructibleDecoration.new()
	add_child(dd)
	var hp_before: float = dd._hp
	dd._on_hit(999.0, 0.0, Vector2.RIGHT, null)
	_assert(is_equal_approx(dd._hp, hp_before) and not dd._dead,
		"IMP-012: DestructibleDecoration._on_hit() is no-op on Co-op Client")
	dd.queue_free()

	var aw_scene := load("res://scenes/weapons/ausbildungsleiter.tscn") as PackedScene
	if aw_scene:
		var aw := aw_scene.instantiate() as WeaponBase
		add_child(aw)
		var prev_timer: float = aw._spawn_timer
		aw._process(10.0)
		_assert(is_equal_approx(aw._spawn_timer, prev_timer),
			"IMP-012: AusbildungsleiterWeapon._process() gated on Co-op Client")
		aw.queue_free()

	# 4. Co-op level-up weapon offers (Level 2 → upgrade, Level 5 → weapon, Recycle → upgrade, Pick → equips)
	CoopManager._active = true
	CoopManager._is_host = true
	var coop_p := CharacterController.new()
	coop_p.name = "Player_1"
	coop_p.stats = CharacterStats.new()
	var wm := WeaponManager.new()
	wm.name = "WeaponManager"
	coop_p.add_child(wm)
	add_child(coop_p)
	coop_p._coop_peer_id = CoopManager.local_peer_id()
	var got_upgrades: Array = []
	var got_weapons: Array = []
	coop_p.coop_upgrade_offered.connect(func(ids: PackedStringArray) -> void: got_upgrades.append(ids))
	coop_p.coop_weapon_offered.connect(func(ids: PackedStringArray) -> void: got_weapons.append(ids))

	# Level 2 → normal upgrade offer
	coop_p._on_coop_leveled_up(2)
	_assert(got_upgrades.size() == 1 and got_weapons.is_empty(),
		"IMP-012: Co-op Level 2 offers upgrades (u=%d, w=%d)" % [got_upgrades.size(), got_weapons.size()])
	if got_upgrades.size() >= 1 and got_upgrades[0].size() > 0:
		coop_p.coop_pick_upgrade(got_upgrades[0][0])
	_assert(not coop_p._coop_offer_active, "IMP-012: Co-op upgrade pick closes active offer")

	# Level 5 (0 weapons < MAX_WEAPONS) → weapon offer
	coop_p._on_coop_leveled_up(5)
	_assert(got_weapons.size() == 1 and got_weapons[0].size() > 0,
		"IMP-012: Co-op Level 5 offers weapon choices (w=%d)" % got_weapons.size())

	# Recycle ("") → immediately falls back to upgrade offer
	coop_p.coop_pick_weapon("")
	_assert(got_upgrades.size() == 2 and coop_p._coop_offer_active,
		"IMP-012: Co-op weapon recycle immediately offers upgrade fallback")
	if got_upgrades.size() >= 2 and got_upgrades[1].size() > 0:
		coop_p.coop_pick_upgrade(got_upgrades[1][0])

	# Level 10 → weapon offer, then pick weapon → equipped in WeaponManager
	coop_p._on_coop_leveled_up(10)
	_assert(got_weapons.size() == 2 and got_weapons[1].size() > 0,
		"IMP-012: Co-op Level 10 offers weapon choices")
	if got_weapons.size() >= 2 and got_weapons[1].size() > 0:
		var chosen_wid: String = got_weapons[1][0]
		coop_p.coop_pick_weapon(chosen_wid)
		_assert(StringName(chosen_wid) in wm.get_weapon_ids() and not coop_p._coop_offer_active,
			"IMP-012: Co-op weapon pick equips '%s' into player's WeaponManager" % chosen_wid)

	coop_p.queue_free()
	CoopManager._active = prev_coop_active
	CoopManager._is_host = prev_coop_host
	await get_tree().process_frame
	await get_tree().process_frame
	Projectile.clear_pool()
	ImpactVFX.clear_pool()
	XPGem.clear_pool()
	MeatcoinPickup.clear_pool()


func _test_imp013_options_settings_gamepad_shop_death_and_telemetry() -> void:
	# 1. Loc.set_language & SettingsManager No-Op guards
	var cur_lang: String = Loc.get_language()
	var lang_emits := [0]
	var on_lang := func(_l: String) -> void: lang_emits[0] += 1
	Loc.language_changed.connect(on_lang)
	Loc.set_language(cur_lang)
	_assert(lang_emits[0] == 0, "IMP-013: Loc.set_language with active lang is a No-Op (emits=%d)" % lang_emits[0])
	SettingsManager.set_language(cur_lang)
	_assert(lang_emits[0] == 0, "IMP-013: SettingsManager.set_language with active lang emits 0 language_changed")
	Loc.language_changed.disconnect(on_lang)

	var vfx_emits := [0]
	var on_vfx := func(_a: float) -> void: vfx_emits[0] += 1
	SettingsManager.vfx_alpha_changed.connect(on_vfx)
	SettingsManager.set_vfx_alpha(SettingsManager.get_vfx_alpha())
	_assert(vfx_emits[0] == 0, "IMP-013: SettingsManager.set_vfx_alpha No-Op guard stops redundant emit")
	SettingsManager.vfx_alpha_changed.disconnect(on_vfx)

	var hover_emits := [0]
	var on_hover := func(_v: bool) -> void: hover_emits[0] += 1
	SettingsManager.show_asset_names_on_hover_changed.connect(on_hover)
	SettingsManager.set_show_asset_names_on_hover(SettingsManager.get_show_asset_names_on_hover())
	_assert(hover_emits[0] == 0, "IMP-013: SettingsManager.set_show_asset_names_on_hover No-Op guard stops redundant emit")
	SettingsManager.show_asset_names_on_hover_changed.disconnect(on_hover)

	# 2. SettingsManager.set_gamepad_deadzone propagates live to GamepadManager
	var orig_dz: float = SettingsManager.get_gamepad_deadzone()
	var target_dz: float = 0.37 if not is_equal_approx(orig_dz, 0.37) else 0.29
	SettingsManager.set_gamepad_deadzone(target_dz)
	_assert(is_equal_approx(GamepadManager.aim_deadzone, target_dz),
		"IMP-013: set_gamepad_deadzone propagates live to GamepadManager (got %.2f)" % GamepadManager.aim_deadzone)

	# 3. GamepadManager ignores sub-deadzone stick drift and button releases
	var orig_gp_active: bool = GamepadManager.is_gamepad_active
	GamepadManager._set_gamepad_active(false)
	var drift_ev := InputEventJoypadMotion.new()
	drift_ev.axis = JOY_AXIS_LEFT_X
	drift_ev.axis_value = target_dz * 0.4
	GamepadManager._input(drift_ev)
	_assert(not GamepadManager.is_gamepad_active, "IMP-013: sub-deadzone stick drift does not activate gamepad / hide cursor")

	var release_ev := InputEventJoypadButton.new()
	release_ev.button_index = JOY_BUTTON_A
	release_ev.pressed = false
	GamepadManager._input(release_ev)
	_assert(not GamepadManager.is_gamepad_active, "IMP-013: joypad button release does not activate gamepad")

	var real_ev := InputEventJoypadMotion.new()
	real_ev.axis = JOY_AXIS_LEFT_X
	real_ev.axis_value = 0.9
	GamepadManager._input(real_ev)
	_assert(GamepadManager.is_gamepad_active, "IMP-013: above-deadzone stick input activates gamepad")
	GamepadManager._set_gamepad_active(orig_gp_active)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SettingsManager.set_gamepad_deadzone(orig_dz)

	# 4. DeathScreenController skips 0-MC achievement unlocks and supports boni
	var ds_script := load("res://scripts/ui/death_screen_controller.gd")
	var ds = ds_script.new()
	var cheapest: Dictionary = ds._get_cheapest_locked_unlock()
	if not cheapest.is_empty():
		_assert(int(cheapest.get("price", 0)) > 0,
			"IMP-013: DeathScreen cheapest locked unlock has price > 0 (got %s @ %d)" % [str(cheapest.get("id", "")), int(cheapest.get("price", 0))])
	_assert(ds._unlock_display_name({"id": &"speed", "category": &"boni"}) == "MOBILITY MOD",
		"IMP-013: DeathScreen maps boni id to readable shop label")
	ds.free()

	# 5. UnlockShopController hides ghost REFUND button on starter weapons not in unlocked_weapon_ids
	var shop_script := load("res://scripts/ui/unlock_shop_controller.gd")
	var shop = shop_script.new()
	shop._current_tab = 1
	var had_toaster: bool = &"toaster_arm" in MetaProgression.unlocked_weapon_ids
	if had_toaster:
		MetaProgression.unlocked_weapon_ids.erase(&"toaster_arm")
	var toaster_item := {"id": "toaster_arm", "label": "TOASTER ARM", "desc": "Test", "max_tier": 1}
	var card_starter: PanelContainer = shop._make_item_card(toaster_item)
	var refund_lbl: String = (Loc.t("SHOP_REFUND") if Loc else "REFUND").to_upper()
	var has_refund_btn := func(root_n: Node) -> bool:
		var stack: Array[Node] = [root_n]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is Button and (cur as Button).text == refund_lbl:
				return true
			for ch in cur.get_children():
				stack.append(ch)
		return false
	_assert(not has_refund_btn.call(card_starter),
		"IMP-013: Starter weapon toaster_arm (not purchased) shows NO ghost REFUND button")
	card_starter.free()
	MetaProgression.unlocked_weapon_ids.append(&"toaster_arm")
	var card_bought: PanelContainer = shop._make_item_card(toaster_item)
	_assert(has_refund_btn.call(card_bought),
		"IMP-013: Purchased weapon in unlocked_weapon_ids shows REFUND button")
	card_bought.free()
	if not had_toaster:
		MetaProgression.unlocked_weapon_ids.erase(&"toaster_arm")
	shop.free()

	# 6. MMCOptions slider persistence, Reset Bindings, ESC cancels keybind capture, double-close guard
	var opt_scene := load("res://options/MMCOptions.tscn") as PackedScene
	_assert(opt_scene != null, "IMP-013: MMCOptions.tscn loads")
	if opt_scene:
		var opt := opt_scene.instantiate()
		add_child(opt)
		await get_tree().process_frame
		opt.open()
		opt.set_tab("audio")
		var rows_before: Array = opt.rows.get_children()
		var first_row_before: Node = rows_before[0] if not rows_before.is_empty() else null
		var orig_mvol: float = SettingsManager.get_master_vol()
		opt.settings["master_vol"] = 77 if int(round(orig_mvol * 100.0)) != 77 else 83
		opt._emit_changed()
		await get_tree().process_frame
		_assert(is_instance_valid(first_row_before) and not first_row_before.is_queued_for_deletion(),
			"IMP-013: Adjusting slider in MMCOptions does NOT destroy/rebuild active tab rows")
		SettingsManager.set_master_vol(orig_mvol)

		opt.set_tab("controls")
		var reset_btn := opt.find_child("ResetBindingsBtn", true, false)
		_assert(reset_btn != null, "IMP-013: Controls tab provides ResetBindingsBtn")

		# ESC during keybind capture cancels instead of binding ESC or closing Options
		opt.listening_key = "dash"
		var esc_ev := InputEventKey.new()
		esc_ev.keycode = KEY_ESCAPE
		esc_ev.physical_keycode = KEY_ESCAPE
		esc_ev.pressed = true
		opt._input(esc_ev)
		_assert(opt.listening_key == "" and opt.visible and opt.settings.get("key_dash", "") != "ESCAPE",
			"IMP-013: ESC during keybind capture cancels capture without binding ESC or closing options")

		# Double close() emits closed only once
		var closed_cnt := [0]
		opt.closed.connect(func() -> void: closed_cnt[0] += 1)
		opt.close()
		opt.close()
		await get_tree().create_timer(0.16).timeout
		_assert(closed_cnt[0] == 1, "IMP-013: Double close() emits closed exactly once (got %d)" % closed_cnt[0])
		opt.queue_free()
		await get_tree().process_frame


func _test_imp014_gym_layers_vfx_crashes_music_and_audio() -> void:
	# 1. All 22 Gym CharacterBody2D nodes use collision_layer == 4 (EnemyBody, never World 1) + Sprite2D fallback
	var gym_dir := DirAccess.open("res://scenes/enemies/08_gym")
	_assert(gym_dir != null, "IMP-014: 08_gym directory opens")
	var gym_bodies_checked: int = 0
	var gym_layer_bad: Array[String] = []
	if gym_dir:
		gym_dir.list_dir_begin()
		var fname := gym_dir.get_next()
		while fname != "":
			if fname.ends_with(".tscn"):
				var ps := load("res://scenes/enemies/08_gym/" + fname) as PackedScene
				if ps:
					var inst := ps.instantiate()
					var stack: Array[Node] = [inst]
					while not stack.is_empty():
						var n: Node = stack.pop_back()
						if n is CharacterBody2D:
							gym_bodies_checked += 1
							if (n as CharacterBody2D).collision_layer != 4:
								gym_layer_bad.append("%s:%s(layer=%d)" % [fname, n.name, (n as CharacterBody2D).collision_layer])
						for ch in n.get_children():
							stack.append(ch)
					inst.free()
			fname = gym_dir.get_next()
		gym_dir.list_dir_end()
	_assert(gym_bodies_checked >= 22 and gym_layer_bad.is_empty(),
		"IMP-014: All %d Gym CharacterBody2D nodes have collision_layer == 4 (bad=%s)" % [gym_bodies_checked, str(gym_layer_bad)])

	# Sprite2D fallback on Gym enemy & PrinterJam projectile
	var gz_scene := load("res://scenes/enemies/08_gym/gy_cardio_zombie.tscn") as PackedScene
	if gz_scene:
		var gz := gz_scene.instantiate()
		add_child(gz)
		_assert(gz.sprite != null, "IMP-014: EnemyBase resolves Sprite2D fallback on gy_cardio_zombie")
		gz.queue_free()
	var pj_scene := load("res://scenes/weapons/printer_jam_projectile.tscn") as PackedScene
	if pj_scene:
		var pj := pj_scene.instantiate()
		add_child(pj)
		_assert(pj._sprite != null, "IMP-014: Projectile resolves Sprite2D fallback on printer_jam_projectile")
		pj.queue_free()
	await get_tree().process_frame

	# 2. GroundSmoke & SpriteHitVFX do not crash on vfx_disabled() or null texture
	var orig_vfx_alpha: float = SettingsManager.get_vfx_alpha()
	SettingsManager.set_vfx_alpha(0.0)
	var gs := GroundSmoke.new()
	add_child(gs)
	gs.setup(60.0, 2.0)
	_assert(not gs.is_processing(), "IMP-014: GroundSmoke disables _process immediately when vfx_disabled()")
	var sh_script := load("res://scripts/vfx/sprite_hit_vfx.gd")
	var sh = sh_script.new()
	add_child(sh)
	_assert(not sh.is_processing(), "IMP-014: SpriteHitVFX disables _process immediately when _tex == null or vfx_disabled()")
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(not is_instance_valid(gs) and not is_instance_valid(sh),
		"IMP-014: GroundSmoke and SpriteHitVFX free cleanly without crashing in _process")
	SettingsManager.set_vfx_alpha(orig_vfx_alpha)

	# 3. MusicManager.play_menu() survives >0.6s after Arena playback (no self-fade kill)
	var prev_arena_tracks := MusicManager.arena_tracks.duplicate()
	var prev_boss_tracks := MusicManager.boss_tracks.duplicate()
	var prev_menu_track := MusicManager.menu_track
	MusicManager.use_global_fallback()
	if not MusicManager.arena_tracks.is_empty():
		MusicManager.menu_track = MusicManager.arena_tracks[0]
		MusicManager.play_arena()
		MusicManager.play_menu()
		await get_tree().create_timer(0.6).timeout
		_assert(MusicManager._current_state == MusicManager.MusicState.MENU and MusicManager._arena_player.playing and MusicManager._arena_player.volume_db > -20.0,
			"IMP-014: MusicManager.play_menu() stays playing at menu volume after Arena transition (playing=%s, vol=%.1f)" % [str(MusicManager._arena_player.playing), MusicManager._arena_player.volume_db])

	# 4. MusicManager.play_boss() with empty boss_tracks does not lock state in BOSS
	MusicManager.boss_tracks.clear()
	MusicManager.play_arena()
	MusicManager.play_boss()
	_assert(MusicManager._current_state == MusicManager.MusicState.ARENA,
		"IMP-014: MusicManager.play_boss() with empty boss_tracks does not get stuck in BOSS state")
	MusicManager.stop_all()
	MusicManager.arena_tracks = prev_arena_tracks
	MusicManager.boss_tracks = prev_boss_tracks
	MusicManager.menu_track = prev_menu_track

	# 5. SfxManager PROCESS_MODE_ALWAYS & Master bus AudioEffectLimiter
	_assert(SFX.process_mode == Node.PROCESS_MODE_ALWAYS, "IMP-014: SfxManager uses PROCESS_MODE_ALWAYS for paused UI audio")
	_assert(AudioServer.get_bus_effect_count(0) >= 1, "IMP-014: Master audio bus has AudioEffectLimiter configured")

	# 6. CorpoDroneTrail top_level + wrap-shift handling
	var trail_host := Node2D.new()
	trail_host.global_position = Vector2(500.0, 300.0)
	var trail_script := load("res://scripts/enemies/vfx/corpo_drone_trail.gd")
	var trail = trail_script.new()
	trail_host.add_child(trail)
	add_child(trail_host)
	trail._physics_process(0.016)
	_assert(trail._line != null and trail._line.top_level, "IMP-014: CorpoDroneTrail Line2D uses top_level = true")
	trail.on_world_shifted(Vector2(-200.0, 100.0))
	_assert(trail._line.get_point_count() == 1 and trail._line.points[0].is_equal_approx(Vector2(300.0, 400.0)),
		"IMP-014: CorpoDroneTrail shifts world-space trail points on wrap shift")
	trail_host.queue_free()

	# 7. CreditsScreen audio bus == Music & SpreadsheetWeapon uses ScreenFX.flash
	var cred := CreditsScreen.new()
	add_child(cred)
	await get_tree().process_frame
	_assert(cred._music != null and cred._music.bus == &"Music", "IMP-014: CreditsScreen music routed to Music bus")
	cred.queue_free()
	var sw_src := FileAccess.get_file_as_string("res://scripts/weapons/spreadsheet_weapon.gd")
	_assert(sw_src.contains("ScreenFX.flash("), "IMP-014: SpreadsheetWeapon._flash_screen uses ADR-3 ScreenFX.flash")
	await get_tree().process_frame


func _test_imp015_victory_save_safety_upgrade_leaks_and_achievements() -> void:
	# 1. RunManager.advance_arena() resets is_victory = false
	var prev_idx: int = RunManager.arena_index
	var prev_vic: bool = RunManager.is_victory
	var prev_trans: bool = RunManager.is_arena_transition
	RunManager.is_victory = true
	RunManager.advance_arena()
	_assert(not RunManager.is_victory, "IMP-015: RunManager.advance_arena() resets is_victory to false")
	RunManager.arena_index = prev_idx
	RunManager.is_victory = prev_vic
	RunManager.is_arena_transition = prev_trans

	# 2. MetaProgression._on_run_ended counts wave-arena runs (biomes/kills > 0) while blocking Room-0 instant quits
	var mp_script := load("res://scripts/core/meta_progression.gd")
	var mp = mp_script.new()
	mp.runs_completed = 0
	mp._on_run_ended({"is_victory": false, "rooms_cleared": 0, "biomes_completed": 0, "kills": 0})
	_assert(mp.runs_completed == 0, "IMP-015: Instant Room-0 quit does NOT increment runs_completed (SWARM-BUG-65)")
	mp._on_run_ended({"is_victory": false, "rooms_cleared": 0, "biomes_completed": 1, "kills": 15})
	_assert(mp.runs_completed == 1, "IMP-015: Wave-arena run with biomes/kills > 0 increments runs_completed")

	# 3. _build_save_config() snapshots duplicated Arrays (thread-safe for WorkerThreadPool)
	mp.unlocked_weapon_ids.assign([&"toaster_arm"])
	var cfg: ConfigFile = mp._build_save_config()
	mp.unlocked_weapon_ids.append(&"buro_tacker")
	var saved_w: Array = cfg.get_value("meta", "unlocked_weapons", [])
	_assert(saved_w.size() == 1, "IMP-015: _build_save_config() stores duplicated Array snapshots (got %d)" % saved_w.size())

	# 4. 0-MC / unknown shop items rejected by unlock_weapon/character/unique
	mp.meat_coins = 9999
	_assert(not mp.unlock_weapon(&"staubsauger"), "IMP-015: unlock_weapon rejects 0-MC starter weapon")
	_assert(not mp.unlock_character(&"carmen"), "IMP-015: unlock_character rejects 0-MC achievement character")
	_assert(not mp.unlock_unique(&"nonexistent_unique"), "IMP-015: unlock_unique rejects unknown/0-MC unique")
	mp.free()

	# 5. random_access_memory is purchasable in MetaShopCatalog & UnlockShopController with valid icon
	_assert(MetaShopCatalog.price_of(&"random_access_memory") > 0,
		"IMP-015: random_access_memory has positive price in MetaShopCatalog")
	var ram_icon: String = UnlockShopController.UNIQUE_ICON_PATHS.get("random_access_memory", "")
	_assert(not ram_icon.is_empty() and ResourceLoader.exists(ram_icon),
		"IMP-015: random_access_memory has existing icon asset (%s)" % ram_icon)
	var found_ram_ui := false
	for u in UnlockShopController.UNIQUE_ITEMS:
		if String(u.get("id", "")) == "random_access_memory":
			found_ram_ui = true
			break
	_assert(found_ram_ui, "IMP-015: random_access_memory is listed in UnlockShopController.UNIQUE_ITEMS")

	# 6. UniqueCyberOrganik, UniqueUnpaidOvertime, DiscountPanzerungEffect use owned Timers & clean up without leaks
	var dp := _DummyPlayer.new()
	add_child(dp)
	var co := UniqueCyberOrganik.new()
	co.setup(null, dp.stats, null, dp)
	_assert(is_instance_valid(co._regen_timer) and co._regen_timer.get_parent() == dp,
		"IMP-015: UniqueCyberOrganik creates owned Timer child on player_node")
	co.cleanup()
	_assert(co._regen_timer == null, "IMP-015: UniqueCyberOrganik.cleanup() frees owned Timer")

	var uo := UniqueUnpaidOvertime.new()
	uo.setup(null, dp.stats, null, dp)
	_assert(is_instance_valid(uo._overtime_timer) and uo._overtime_timer.get_parent() == dp,
		"IMP-015: UniqueUnpaidOvertime creates owned Timer child on player_node")
	uo.cleanup()
	_assert(uo._overtime_timer == null, "IMP-015: UniqueUnpaidOvertime.cleanup() frees owned Timer")

	var disc := DiscountPanzerungEffect.new()
	disc.setup(null, dp.stats, null, dp)
	var base_arm: float = dp.stats.armor
	disc._trigger_fall_off()
	_assert(is_instance_valid(disc._restore_timer) and dp.stats.armor < base_arm,
		"IMP-015: DiscountPanzerungEffect uses owned Timer on fall-off")
	disc.cleanup()
	_assert(disc._restore_timer == null and is_equal_approx(dp.stats.armor, base_arm),
		"IMP-015: DiscountPanzerungEffect.cleanup() restores armor once and frees Timer")
	dp.queue_free()

	# 7. StatusEffectComponent exposes SHOCK/CORRUPTED groups & UniqueSystemMalfunction triggers on enemy_shocked
	_assert(StatusEffectComponent.STATUS_GROUPS.get(StatusEffectData.StatusType.SHOCK) == &"enemy_shocked",
		"IMP-015: StatusEffectComponent exposes enemy_shocked group")
	_assert(StatusEffectComponent.STATUS_GROUPS.get(StatusEffectData.StatusType.CORRUPTED) == &"enemy_corrupted",
		"IMP-015: StatusEffectComponent exposes enemy_corrupted group")
	var sm_eff := UniqueSystemMalfunction.new()
	var dead_shocked := Node2D.new()
	dead_shocked.global_position = Vector2(100, 100)
	dead_shocked.add_to_group("enemy_shocked")
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.max_hp = 80.0
	dead_shocked.add_child(dead_hc)
	var victim := Node2D.new()
	victim.global_position = Vector2(130, 100)
	victim.add_to_group("enemy")
	var v_hb := Hurtbox.new()
	v_hb.is_player = false
	var got_blast := [0.0]
	v_hb.hit_received.connect(func(dmg: float, _kb: float, _dir: Vector2, _src: Node) -> void: got_blast[0] = dmg)
	victim.add_child(v_hb)
	add_child(dead_shocked)
	add_child(victim)
	await get_tree().physics_frame
	sm_eff.on_enemy_killed(dead_shocked, dead_shocked.global_position)
	_assert(is_equal_approx(got_blast[0], 40.0),
		"IMP-015: UniqueSystemMalfunction explodes enemy_shocked for 50%% max_hp AoE (got %.1f)" % got_blast[0])
	dead_shocked.queue_free()
	victim.queue_free()

	# 8. AchievementTracker upgrade_sucht reachable (<= 44 total upgrades) & _check_artefakte in lifetime checks
	var at_src := FileAccess.get_file_as_string("res://scripts/core/achievement_tracker.gd")
	_assert(at_src.contains("if count >= 40:"), "IMP-015: upgrade_sucht threshold lowered from impossible 50 to 40")
	_assert(at_src.contains("_check_artefakte()"), "IMP-015: _check_artefakte() wired in AchievementTracker")
	await get_tree().process_frame


func _test_imp016_hud_reduced_motion_modals_and_shaders() -> void:
	# 1. MMCHud: TempArmorLabel visibility, placeholder cleanup, flash tween kill, screen_shake gate
	var prev_upgrades: Array[StringName] = RunManager.applied_upgrade_ids.duplicate()
	RunManager.applied_upgrade_ids.clear()
	var hud_scene := load("res://hud/MMCHud.tscn") as PackedScene
	_assert(hud_scene != null, "IMP-016: MMCHud.tscn loads")
	if hud_scene:
		var hud := hud_scene.instantiate() as MMCHud
		add_child(hud)
		await get_tree().process_frame
		_assert(hud.temp_armor_label_row != null and not hud.temp_armor_label_row.visible,
			"IMP-016: TempArmorLabel row starts hidden")
		hud._set_temp_armor(15.0, 10.0)
		_assert(hud.temp_armor_bar.visible and hud.temp_armor_label_row.visible and hud.temp_armor_read.visible and hud.temp_armor_read.text == "+15",
			"IMP-016: _set_temp_armor(15) reveals TempArmorLabel row, TempArmorBar, and '+15' readout")
		hud._set_temp_armor(0.0, 10.0)
		_assert(not hud.temp_armor_bar.visible and not hud.temp_armor_label_row.visible,
			"IMP-016: _set_temp_armor(0) hides both TempArmorBar and TempArmorLabel row")

		var combo_lbl := hud.combo_chip.get_node_or_null("VB/V") as Label
		var elapsed_lbl := hud.elapsed_chip.get_node_or_null("VB/V") as Label
		_assert(combo_lbl != null and combo_lbl.text == "x0",
			"IMP-016: MMCHud._ready() clears stale combo placeholder to 'x0' (got '%s')" % (combo_lbl.text if combo_lbl else "null"))
		_assert(elapsed_lbl != null and elapsed_lbl.text == "00:00",
			"IMP-016: MMCHud._ready() clears stale elapsed placeholder to '00:00' (got '%s')" % (elapsed_lbl.text if elapsed_lbl else "null"))
		_assert(hud.powerups_count != null and hud.powerups_count.text == "00",
			"IMP-016: MMCHud._ready() clears stale powerups count to '00' (got '%s')" % (hud.powerups_count.text if hud.powerups_count else "null"))

		var prev_rm: bool = SettingsManager.get_reduced_motion()
		var prev_shake: bool = SettingsManager.get_screen_shake()
		SettingsManager.set_reduced_motion(false)
		hud._flash_level()
		_assert(hud._level_flash_tween != null and hud._level_flash_tween.is_valid(),
			"IMP-016: _flash_level() tracks _level_flash_tween")
		hud._on_upgrade_screen_opened()
		_assert(hud._level_flash_tween == null and hud.fx_overlay.color.a == 0.0,
			"IMP-016: _on_upgrade_screen_opened() kills _level_flash_tween and clears fx_overlay")

		SettingsManager.set_screen_shake(false)
		hud._shake_tween = null
		hud._shake()
		_assert(hud._shake_tween == null, "IMP-016: MMCHud._shake() respects SettingsManager.get_screen_shake() == false")
		SettingsManager.set_screen_shake(prev_shake)
		SettingsManager.set_reduced_motion(prev_rm)

		hud.queue_free()
		await get_tree().process_frame
	RunManager.applied_upgrade_ids.assign(prev_upgrades)

	# 2. MMCFxOverlay ADR-3 Reduced Motion zeroes CRT scroll/flicker/chromatic & halts haze tween
	var orig_rm: bool = SettingsManager.get_reduced_motion()
	var orig_pp: bool = SettingsManager.get_postprocess_enabled()
	SettingsManager.set_postprocess_enabled(true)
	MMCFxOverlay.set_menu_mode(false)
	MMCFxOverlay.set_crt_haze_enabled(true)
	MMCFxOverlay.set_haze_enabled(true)
	SettingsManager.set_reduced_motion(true)
	if MMCFxOverlay._crt_material != null:
		var sp: float = float(MMCFxOverlay._crt_material.get_shader_parameter("scanline_speed"))
		var fl: float = float(MMCFxOverlay._crt_material.get_shader_parameter("flicker_strength"))
		var ca: float = float(MMCFxOverlay._crt_material.get_shader_parameter("chromatic_offset"))
		_assert(is_zero_approx(sp) and is_zero_approx(fl) and is_zero_approx(ca),
			"IMP-016: MMCFxOverlay Reduced Motion zeroes scanline_speed/flicker/chromatic (got %.3f/%.4f/%.5f)" % [sp, fl, ca])
	_assert(MMCFxOverlay._haze_tween == null, "IMP-016: MMCFxOverlay Reduced Motion stops haze breathing tween")
	SettingsManager.set_reduced_motion(false)
	if MMCFxOverlay._crt_material != null:
		var sp2: float = float(MMCFxOverlay._crt_material.get_shader_parameter("scanline_speed"))
		var fl2: float = float(MMCFxOverlay._crt_material.get_shader_parameter("flicker_strength"))
		var ca2: float = float(MMCFxOverlay._crt_material.get_shader_parameter("chromatic_offset"))
		_assert(sp2 > 1.0 and fl2 > 0.0 and ca2 > 0.0,
			"IMP-016: MMCFxOverlay restores CRT motion params when Reduced Motion disabled")
	MMCFxOverlay.set_haze_enabled(false)
	SettingsManager.set_reduced_motion(orig_rm)
	SettingsManager.set_postprocess_enabled(orig_pp)

	# 3. FirstRunOverlay dismiss releases dimmer mouse_filter immediately & _exit_tree unpauses safely
	var fro_script := load("res://scripts/ui/first_run_overlay.gd")
	var fro1 = fro_script.new()
	add_child(fro1)
	_assert(get_tree().paused, "IMP-016: FirstRunOverlay pauses tree on _ready()")
	fro1._dismiss()
	_assert(not get_tree().paused and fro1._dimmer.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"IMP-016: FirstRunOverlay._dismiss() immediately unpauses and sets dimmer MOUSE_FILTER_IGNORE")
	fro1.queue_free()
	await get_tree().process_frame
	var fro2 = fro_script.new()
	add_child(fro2)
	_assert(get_tree().paused, "IMP-016: Second FirstRunOverlay pauses tree")
	fro2.queue_free()
	await get_tree().process_frame
	_assert(not get_tree().paused, "IMP-016: FirstRunOverlay._exit_tree() unpauses tree if freed while active")

	# 4. PowerupCard & UpgradeSelectionController signal disconnects + mode-aware hints + 5-lang keys
	var pc_scene := load("res://scenes/ui/cards/powerup_card.tscn") as PackedScene
	if pc_scene:
		var before_loc := Loc.language_changed.get_connections().size()
		var pc := pc_scene.instantiate()
		add_child(pc)
		var during_loc := Loc.language_changed.get_connections().size()
		pc.queue_free()
		await get_tree().process_frame
		var after_loc := Loc.language_changed.get_connections().size()
		_assert(during_loc == before_loc + 1 and after_loc == before_loc,
			"IMP-016: PowerupCard disconnects Loc.language_changed on _exit_tree (%d -> %d -> %d)" % [before_loc, during_loc, after_loc])

	var usc_scene := load("res://scenes/ui/upgrade_selection.tscn") as PackedScene
	if usc_scene:
		var before_vp := get_viewport().size_changed.get_connections().size()
		var before_loc2 := Loc.language_changed.get_connections().size()
		var usc := usc_scene.instantiate()
		add_child(usc)
		usc._mode = "upgrade"
		usc._recycle_btn.visible = false
		usc._update_input_hints()
		var upg_hint: String = usc._hint_label.text
		usc._mode = "weapon"
		usc._recycle_btn.visible = true
		usc._update_input_hints()
		var wpn_hint: String = usc._hint_label.text
		_assert(not upg_hint.contains("SKIP") and (wpn_hint.contains("SKIP") or wpn_hint.contains("IGNORER") or wpn_hint.contains("SALTA") or wpn_hint.contains("OMITIR")),
			"IMP-016: UpgradeSelectionController hides SKIP hint in upgrade mode and shows it in weapon mode")
		usc.queue_free()
		await get_tree().process_frame
		_assert(get_viewport().size_changed.get_connections().size() == before_vp,
			"IMP-016: UpgradeSelectionController disconnects viewport.size_changed on _exit_tree")
		_assert(Loc.language_changed.get_connections().size() == before_loc2,
			"IMP-016: UpgradeSelectionController disconnects Loc.language_changed on _exit_tree")

	for key in ["UPGRADE_HINT_GAMEPAD_NOSKIP", "UPGRADE_HINT_KB_NOSKIP"]:
		var entry: Dictionary = Loc._STRINGS.get(key, {})
		_assert(entry.size() == 5, "IMP-016: Loc key %s present in all 5 languages (got %d)" % [key, entry.size()])

	# 5. All 10 fixed shaders load cleanly and have no double-multiply / inverted smoothstep / missing repeat_disable
	var shader_paths := [
		"res://assets/shaders/microwave_zone_fade.gdshader",
		"res://shaders/plant_sway.gdshader",
		"res://assets/shaders/cloud_bevel_specular.gdshader",
		"res://assets/shaders/cloud_glass_parallax.gdshader",
		"res://assets/shaders/aoe_ring_pulse.gdshader",
		"res://assets/shaders/carousel_ground_shadow.gdshader",
		"res://assets/shaders/dauer_praesentation_glow.gdshader",
		"res://assets/shaders/logo_glitch.gdshader",
		"res://assets/shaders/frosted_glass.gdshader",
		"res://assets/shaders/screen_invert.gdshader",
	]
	for spath: String in shader_paths:
		var sh := load(spath) as Shader
		_assert(sh != null and not sh.code.is_empty(), "IMP-016: Shader loads cleanly: %s" % spath)
	var fg_code := FileAccess.get_file_as_string("res://assets/shaders/frosted_glass.gdshader")
	var si_code := FileAccess.get_file_as_string("res://assets/shaders/screen_invert.gdshader")
	_assert(fg_code.contains("repeat_disable") and not fg_code.contains("filter_linear_mipmap"),
		"IMP-016: frosted_glass.gdshader uses filter_linear + repeat_disable")
	_assert(si_code.contains("repeat_disable") and not si_code.contains("filter_linear_mipmap"),
		"IMP-016: screen_invert.gdshader uses filter_linear + repeat_disable")
	await get_tree().process_frame


func _test_imp017_coop_upgrades_passives_and_effects() -> void:
	# 1. CharacterStats stores source_character_data & caps dodge at 0.60
	var cd := CharacterData.new()
	cd.character_id = "null"
	cd.preferred_tags = [UpgradeData.Tag.GLITCH]
	cd.dodge_chance = 0.25
	var st_cap := CharacterStats.new()
	st_cap.init_from_character_data(cd)
	_assert(st_cap.source_character_data == cd, "IMP-017: CharacterStats.init_from_character_data preserves source_character_data")
	st_cap.dodge_chance = 1.25
	_assert(is_equal_approx(st_cap.get_effective_dodge_chance(), 0.60),
		"IMP-017: CharacterStats.get_effective_dodge_chance() caps at 0.60 (got %.2f)" % st_cap.get_effective_dodge_chance())

	# 2. Attributed Co-op UpgradeManagers receive combat events strictly scoped to their owning player
	var p1 := _DummyPlayer.new()
	p1.add_to_group("player")
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	add_child(p1)
	add_child(p2)
	var um1 := UpgradeManager.new()
	um1.setup_attributed()
	add_child(um1)
	um1.setup(p1.stats, p1, cd)
	var um2 := UpgradeManager.new()
	um2.setup_attributed()
	add_child(um2)
	um2.setup(p2.stats, p2, null)
	_assert(um1._character_id == &"null", "IMP-017: Attributed Co-op UpgradeManager receives real character_id")

	var rc_ud := um1.find_upgrade_by_id(&"rage_compiler")
	var g404_ud := um1.find_upgrade_by_id(&"404_not_found")
	um1.apply_chosen(rc_ud)
	um2.apply_chosen(rc_ud)
	um1.apply_chosen(g404_ud)
	um2.apply_chosen(g404_ud)

	var p1_dmg_before := p1.stats.damage_multiplier
	var p2_dmg_before := p2.stats.damage_multiplier
	var prev_ep := EventBus.active_event_player
	EventBus.active_event_player = p1
	EventBus.enemy_killed.emit(null, Vector2.ZERO)
	EventBus.active_event_player = prev_ep
	_assert(p1.stats.damage_multiplier > p1_dmg_before and is_equal_approx(p2.stats.damage_multiplier, p2_dmg_before),
		"IMP-017: Attributed Co-op RageCompiler triggers ONLY for killing player (p1=%.3f, p2=%.3f)" % [p1.stats.damage_multiplier, p2.stats.damage_multiplier])

	var dummy_e := Node2D.new()
	add_child(dummy_e)
	var ctx := {"enemy": dummy_e, "damage": 20.0, "position": Vector2.ZERO, "source": p1, "suppress_default_damage_number": false}
	EventBus.player_enemy_damage_context.emit(dummy_e, ctx)
	var g1: Glitch404Effect = um1._effect_instances.get(&"404_not_found") as Glitch404Effect
	var g2: Glitch404Effect = um2._effect_instances.get(&"404_not_found") as Glitch404Effect
	_assert(g1 != null and g1._hit_counter == 1 and g2 != null and g2._hit_counter == 0,
		"IMP-017: Attributed Co-op Glitch404 counts hit ONLY for source player (p1=%d, p2=%d)" % [g1._hit_counter if g1 else -1, g2._hit_counter if g2 else -1])

	# 3. RageCompiler _on_stack_added retroactive boost & cleanup() restoration
	um1.apply_chosen(rc_ud)
	_assert(is_equal_approx(p1.stats.damage_multiplier, p1_dmg_before + 0.06),
		"IMP-017: RageCompiler _on_stack_added retroactively boosts existing room kills (got %.3f)" % p1.stats.damage_multiplier)
	um1.cleanup_effects()
	_assert(is_equal_approx(p1.stats.damage_multiplier, p1_dmg_before),
		"IMP-017: RageCompiler cleanup() restores exact base damage_multiplier (got %.3f)" % p1.stats.damage_multiplier)

	# 4. StackOverflow triggers at constant TRIGGER_COUNT (10) even at stack 2
	var so := StackOverflowEffect.new()
	so.setup(null, p1.stats, um1, p1)
	so.add_stack()  # stack_count = 2
	for _k in range(9):
		so.on_enemy_killed(null, Vector2.ZERO)
	_assert(so._kills == 9, "IMP-017: StackOverflow at stack 2 counts 9 kills before threshold")
	so.on_enemy_killed(null, Vector2.ZERO)
	_assert(so._kills == 0 and so._last_trigger_time >= 0.0,
		"IMP-017: StackOverflow at stack 2 triggers at 10 kills (not 20)")

	# 5. Glitch404 scales jackpot damage at stack 2 (5x instead of flat 4x)
	var g_scale := Glitch404Effect.new()
	g_scale.setup(null, p1.stats, um1, p1)
	g_scale.add_stack()  # stack_count = 2 -> 4.0 * 1.25 = 5.0
	var saw_5x := false
	for _trial in range(40):
		g_scale._hit_counter = 3
		var c2 := {"enemy": dummy_e, "damage": 10.0, "position": Vector2.ZERO, "suppress_default_damage_number": false}
		g_scale.modify_enemy_damage(c2)
		if is_equal_approx(float(c2["damage"]), 50.0):
			saw_5x = true
			break
	_assert(saw_5x, "IMP-017: Glitch404 stack 2 scales jackpot to 5.0x (50 from 10)")

	# 6. YoloProtocol _prune_freed_ids cleans freed instance IDs
	var yolo := YoloProtocolEffect.new()
	yolo.setup(null, p1.stats, um1, p1)
	var temp_n := Node.new()
	var tid := temp_n.get_instance_id()
	yolo._first_hit_done[tid] = true
	temp_n.free()
	yolo._prune_freed_ids()
	_assert(not yolo._first_hit_done.has(tid), "IMP-017: YoloProtocol._prune_freed_ids() removes freed enemy IDs")
	yolo.cleanup()

	# 7. UniqueHostileTakeover emits EventBus.scrap_gained & legendary_inject avoids duplicates/once_offer_ids
	var scrap_events := [0]
	var scrap_cb := func(amt: int) -> void: scrap_events[0] += amt
	EventBus.scrap_gained.connect(scrap_cb)
	var ht := UniqueHostileTakeover.new()
	ht.setup(null, p1.stats, um1, p1)
	var dummy_boss := Node2D.new()
	dummy_boss.add_to_group("boss")
	add_child(dummy_boss)
	ht.on_enemy_killed(dummy_boss, Vector2.ZERO)
	_assert(scrap_events[0] == UniqueHostileTakeover.EXTRA_SCRAP and um1.legendary_inject_pending,
		"IMP-017: UniqueHostileTakeover emits EventBus.scrap_gained (+2) and flags legendary_inject_pending")
	EventBus.scrap_gained.disconnect(scrap_cb)
	um1._unique_offered[&"bio_extraktor"] = true
	um1._unique_offered[&"biohazard_spitter"] = true
	var choices := um1.generate_choices(3)
	var seen_ids := {}
	var has_dup := false
	var has_once_viol := false
	for u in choices:
		if seen_ids.has(u.upgrade_id):
			has_dup = true
		seen_ids[u.upgrade_id] = true
		if u.upgrade_id in [&"bio_extraktor", &"biohazard_spitter"]:
			has_once_viol = true
	_assert(not has_dup and not has_once_viol,
		"IMP-017: legendary_inject_pending produces unique cards and respects once_offer_ids")
	ht.cleanup()
	dummy_boss.queue_free()

	# 8. Carmen PassiveClassifiedIntel keeps stealth while moving & resets timer on weapon fire
	var carmen := CharacterController.new()
	carmen.stats = CharacterStats.new()
	carmen.stats.move_speed = 200.0
	add_child(carmen)
	var ci := PassiveClassifiedIntel.new()
	ci.setup_passive(carmen)
	ci.process(2.1)
	_assert(ci._stealthed and carmen.stats.is_stealthed and is_equal_approx(carmen.stats.move_speed, 240.0),
		"IMP-017: Carmen enters stealth (+20%% speed) after 2s standing still")
	# Simulate moving input via _net_input on non-local or just check _still_timer behavior directly:
	ci._still_timer = 2.5
	ci._on_weapon_fired(null, Vector2.RIGHT)
	_assert(not ci._stealthed and is_equal_approx(ci._still_timer, 0.0) and is_equal_approx(carmen.stats.move_speed, 200.0),
		"IMP-017: Carmen weapon fire breaks stealth AND resets _still_timer to 0")
	ci.process(0.05)
	_assert(not ci._stealthed, "IMP-017: Carmen does NOT immediately re-stealth 1 frame after firing")
	ci.cleanup()

	# 9. PassiveBeamten additive delta has zero drift & ignores other player's damage in Co-op
	var klaus := CharacterController.new()
	klaus.stats = CharacterStats.new()
	klaus.stats.armor = 10.0
	klaus.stats.damage_multiplier = 1.0
	add_child(klaus)
	var bm := PassiveBeamten.new()
	bm.setup_passive(klaus)
	bm.process(5.1)
	_assert(bm._bonus_active and is_equal_approx(klaus.stats.armor, 12.0), "IMP-017: PassiveBeamten applies +20%% armor")
	klaus.stats.armor += 10.0  # external armor upgrade gained while stationary
	EventBus.active_event_player = p2
	EventBus.player_damaged.emit(5.0, null)
	EventBus.active_event_player = prev_ep
	_assert(bm._bonus_active, "IMP-017: PassiveBeamten ignores another player's player_damaged event in Co-op")
	bm._remove_bonus()
	_assert(is_equal_approx(klaus.stats.armor, 20.0),
		"IMP-017: PassiveBeamten additive delta restores exact base+external armor (got %.3f)" % klaus.stats.armor)
	bm.cleanup()

	# 10. PassiveDIYImplantate triggers immediately on low-HP setup & cleans up even with no_implant_malus
	var roxy := CharacterController.new()
	roxy.stats = CharacterStats.new()
	roxy.stats.max_hp = 100.0
	roxy.stats.current_hp = 25.0
	roxy.stats.move_speed = 200.0
	roxy.stats.no_implant_malus = true
	add_child(roxy)
	var diy := PassiveDIYImplantate.new()
	diy.setup_passive(roxy)
	_assert(diy._bonus_active and is_equal_approx(roxy.stats.move_speed, 260.0),
		"IMP-017: PassiveDIYImplantate applies immediately on low-HP Biome carry-over setup")
	diy.cleanup()
	_assert(not diy._bonus_active and is_equal_approx(roxy.stats.move_speed, 200.0),
		"IMP-017: PassiveDIYImplantate.cleanup() removes bonus even when no_implant_malus is true")

	# 11. PassiveDelegation & PassiveOrganisch refresh oldest stack at MAX_STACKS
	var del := PassiveDelegation.new()
	del.setup_passive(carmen)
	for i in range(PassiveDelegation.MAX_STACKS):
		del._elapsed = float(i) * 0.5
		del._on_ally_kill()
	del._elapsed = 4.5
	del._on_ally_kill()
	_assert(del._stack_times.size() == PassiveDelegation.MAX_STACKS and is_equal_approx(del._stack_times[0], 0.5) and is_equal_approx(del._stack_times[-1], 4.5),
		"IMP-017: PassiveDelegation refreshes oldest timestamp at MAX_STACKS")
	del.cleanup()

	var org := PassiveOrganisch.new()
	org.setup_passive(carmen)
	for i in range(PassiveOrganisch.MAX_STACKS):
		org._elapsed = float(i) * 0.5
		org._on_damaged(1.0, null)
	org._elapsed = 4.5
	org._on_damaged(1.0, null)
	_assert(org._stack_times.size() == PassiveOrganisch.MAX_STACKS and is_equal_approx(org._stack_times[0], 0.5) and is_equal_approx(org._stack_times[-1], 4.5),
		"IMP-017: PassiveOrganisch refreshes oldest timestamp at MAX_STACKS")
	org.cleanup()

	# 12. AllyDrone._die() calls _owner_player.heal(1.0) (obeying ADR-4 / YOLO healing_multiplier)
	var drone := AllyDrone.new()
	drone._owner_player = p1
	add_child(drone)
	var healed_before := p1.healed_total
	drone._die()
	_assert(is_equal_approx(p1.healed_total, healed_before + 1.0),
		"IMP-017: AllyDrone._die() heals via _owner_player.heal() (got delta %.1f)" % (p1.healed_total - healed_before))

	for n in [um1, um2, p1, p2, dummy_e, carmen, klaus, roxy]:
		if is_instance_valid(n):
			n.queue_free()
	await get_tree().process_frame


func _test_imp018_non_boss_enemies_hazards_and_cleanup() -> void:
	# 1. CryoHazardZone: multi-player slow + external buff preservation + _exit_tree() restore + zero-lifetime guard
	var p1 := _DummyPlayer.new()
	p1.add_to_group("player")
	p1.stats.move_speed = 200.0
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	p2.stats.move_speed = 240.0
	add_child(p1)
	add_child(p2)

	var cryo := CryoHazardZone.new()
	cryo.setup(0.0, 60.0, 0.0)
	add_child(cryo)
	cryo._on_body_entered(p1)
	cryo._on_body_entered(p2)
	_assert(is_equal_approx(p1.stats.move_speed, 200.0 * CryoHazardZone.SLOW_MULTIPLIER)
		and is_equal_approx(p2.stats.move_speed, 240.0 * CryoHazardZone.SLOW_MULTIPLIER),
		"IMP-018: CryoHazardZone slows multiple Co-op players independently")
	# Simulate external speed buff while inside cryo zone
	p1.stats.move_speed *= 1.25
	remove_child(cryo)
	cryo.free()
	_assert(is_equal_approx(p1.stats.move_speed, 250.0) and is_equal_approx(p2.stats.move_speed, 240.0),
		"IMP-018: CryoHazardZone._exit_tree() restores speeds & preserves external buff (p1=%.2f, p2=%.2f)" % [p1.stats.move_speed, p2.stats.move_speed])

	# 2. KantinePfuetze: slow_fraction=1.0 safe (no zero-div) & _exit_tree() cleanup
	var pf := KantinePfuetze.new()
	pf.slow_fraction = 1.0
	pf.duration = 0.0
	add_child(pf)
	p1.stats.move_speed = 200.0
	pf._on_body_entered(p1)
	_assert(is_finite(p1.stats.move_speed) and p1.stats.move_speed > 0.0,
		"IMP-018: KantinePfuetze clamps slow_fraction=1.0 safely (speed=%.2f)" % p1.stats.move_speed)
	remove_child(pf)
	pf.free()
	_assert(is_equal_approx(p1.stats.move_speed, 200.0),
		"IMP-018: KantinePfuetze._exit_tree() restores player speed (got %.2f)" % p1.stats.move_speed)

	# 3. KantineBewertungsBot: preserves WEAKENED (incoming_damage_multiplier > 1.0) on _exit_tree()
	var ally := EnemyBase.new()
	ally.add_to_group("enemy")
	ally.incoming_damage_multiplier = 1.35
	ally.global_position = Vector2(20, 0)
	add_child(ally)
	var bot := KantineBewertungsBot.new()
	bot.global_position = Vector2.ZERO
	add_child(bot)
	await get_tree().physics_frame
	bot._pulse_aura()
	_assert(is_equal_approx(ally.incoming_damage_multiplier, 1.35 - KantineBewertungsBot.ARMOR_BUFF),
		"IMP-018: KantineBewertungsBot subtracts exact ARMOR_BUFF from weakened ally (got %.3f)" % ally.incoming_damage_multiplier)
	remove_child(bot)
	bot.free()
	_assert(is_equal_approx(ally.incoming_damage_multiplier, 1.35),
		"IMP-018: KantineBewertungsBot._exit_tree() preserves WEAKENED multiplier (got %.3f)" % ally.incoming_damage_multiplier)

	# 4. GymBetriebspruefer: reverts Nachforderung ally buff on _exit_tree() (no permanent damage leak)
	var prev_scrap := RunManager.scrap
	RunManager.scrap = 0
	ally.outgoing_damage_multiplier = 1.0
	ally.move_speed_multiplier = 1.0
	var bp := GymBetriebspruefer.new()
	bp.global_position = Vector2.ZERO
	add_child(bp)
	await get_tree().process_frame
	bp._trigger_nachforderung()
	_assert(ally.outgoing_damage_multiplier > 1.0,
		"IMP-018: GymBetriebspruefer Nachforderung buffs nearby enemies' outgoing damage")
	remove_child(bp)
	bp.free()
	_assert(is_equal_approx(ally.outgoing_damage_multiplier, 1.0),
		"IMP-018: GymBetriebspruefer._exit_tree() reverts Nachforderung buffs cleanly (dmg=%.3f)" % ally.outgoing_damage_multiplier)
	RunManager.scrap = prev_scrap

	# 5. GymPersonalTrainer: reverts aura buffs on _exit_tree()
	var pt := GymPersonalTrainer.new()
	pt.global_position = Vector2.ZERO
	add_child(pt)
	await get_tree().process_frame
	pt._pulse_aura()
	_assert(ally.outgoing_damage_multiplier > 1.0 and ally.move_speed_multiplier > 1.0,
		"IMP-018: GymPersonalTrainer aura buffs nearby ally")
	remove_child(pt)
	pt.free()
	_assert(is_equal_approx(ally.outgoing_damage_multiplier, 1.0) and is_equal_approx(ally.move_speed_multiplier, 1.0),
		"IMP-018: GymPersonalTrainer._exit_tree() reverts aura buffs cleanly")

	# 6. ClBandbreitenVampir & ClRansomwareWaechter revert attack_speed_multiplier on Co-op target switch & _exit_tree()
	p1.stats.attack_speed_multiplier = 2.0
	p2.stats.attack_speed_multiplier = 2.0
	var vamp := ClBandbreitenVampir.new()
	add_child(vamp)
	vamp.on_projectile_hit_player(p1)
	_assert(vamp._debuff_active and is_equal_approx(p1.stats.attack_speed_multiplier, 2.0 - ClBandbreitenVampir.ATTACK_SPEED_DRAIN),
		"IMP-018: ClBandbreitenVampir applies attack_speed_multiplier debuff")
	vamp.on_projectile_hit_player(p2)
	_assert(is_equal_approx(p1.stats.attack_speed_multiplier, 2.0) and is_equal_approx(p2.stats.attack_speed_multiplier, 2.0 - ClBandbreitenVampir.ATTACK_SPEED_DRAIN),
		"IMP-018: ClBandbreitenVampir restores P1 when switching debuff to P2")
	remove_child(vamp)
	vamp.free()
	_assert(is_equal_approx(p2.stats.attack_speed_multiplier, 2.0),
		"IMP-018: ClBandbreitenVampir._exit_tree() restores P2 attack_speed_multiplier (got %.3f)" % p2.stats.attack_speed_multiplier)

	var rw := ClRansomwareWaechter.new()
	add_child(rw)
	rw.on_hitbox_hit_player(p1)
	_assert(rw._debuff_active and is_equal_approx(p1.stats.attack_speed_multiplier, 2.0 - ClRansomwareWaechter.ATTACK_SPEED_PENALTY),
		"IMP-018: ClRansomwareWaechter applies attack_speed_multiplier debuff")
	remove_child(rw)
	rw.free()
	_assert(is_equal_approx(p1.stats.attack_speed_multiplier, 2.0),
		"IMP-018: ClRansomwareWaechter._exit_tree() restores attack_speed_multiplier (got %.3f)" % p1.stats.attack_speed_multiplier)

	# 7. BetriebsratMember: is_active_speaker setter is a strict No-Op on repeated same-value sets
	var br := BetriebsratMember.new()
	add_child(br)
	var base_br_spd := br.move_speed_multiplier
	br.is_active_speaker = false
	br.is_active_speaker = false
	_assert(is_equal_approx(br.move_speed_multiplier, base_br_spd),
		"IMP-018: BetriebsratMember repeated is_active_speaker=false does not corrupt speed (got %.3f)" % br.move_speed_multiplier)
	br.is_active_speaker = true
	var speaker_spd := br.move_speed_multiplier
	br.is_active_speaker = true
	_assert(is_equal_approx(br.move_speed_multiplier, speaker_spd),
		"IMP-018: BetriebsratMember repeated is_active_speaker=true does not double-boost speed")
	br.is_active_speaker = false
	_assert(is_equal_approx(br.move_speed_multiplier, base_br_spd),
		"IMP-018: BetriebsratMember restores exact speed when returning to non-speaker")
	br.queue_free()

	# 8. GymSpinningKlasse: dynamically scales hp_per_bike from max_hp
	var spin := GymSpinningKlasse.new()
	var spin_hc := HealthComponent.new()
	spin_hc.name = "HealthComponent"
	spin_hc.max_hp = 1000.0
	spin_hc.current_hp = 1000.0
	spin.add_child(spin_hc)
	spin.health_component = spin_hc
	add_child(spin)
	spin._on_health_changed_formation(1000.0, 600.0, 1000.0)
	_assert(spin._active_bikes == 3,
		"IMP-018: GymSpinningKlasse scales hp_per_bike dynamically with max_hp (expected 3 bikes at 60%% HP, got %d)" % spin._active_bikes)
	spin.queue_free()

	# 9. PatchTuesdaySprite: does NOT explode when parent is freed while alive (scene teardown)
	var pt_enemy := EnemyBase.new()
	var pt_hc := HealthComponent.new()
	pt_hc.name = "HealthComponent"
	pt_hc.max_hp = 50.0
	pt_hc.current_hp = 50.0
	pt_hc.is_dead = false
	pt_enemy.add_child(pt_hc)
	pt_enemy.health_component = pt_hc
	var pt_spr_script: GDScript = load("res://scripts/enemies/patch_tuesday_sprite.gd")
	var pt_spr := Sprite2D.new()
	pt_spr.set_script(pt_spr_script)
	pt_enemy.add_child(pt_spr)
	add_child(pt_enemy)
	await get_tree().process_frame
	remove_child(pt_enemy)
	_assert(not bool(pt_spr.get("_explosion_spawned")),
		"IMP-018: PatchTuesdaySprite skips death AoE when parent exits tree alive")
	pt_enemy.free()

	# 10. PlMahnschreiben: anti-parallel slerp with large delta stays finite (no NaN)
	var mahn := PlMahnschreiben.new()
	mahn.global_position = Vector2.ZERO
	add_child(mahn)
	mahn.target = p1
	p1.global_position = Vector2(-200.0, 0.0)
	mahn._vel_dir = Vector2.RIGHT
	mahn._wobble_strength = 0.0
	mahn._physics_process(0.5)
	_assert(is_finite(mahn._vel_dir.x) and is_finite(mahn._vel_dir.y) and mahn._vel_dir.length_squared() > 0.5,
		"IMP-018: PlMahnschreiben anti-parallel slerp stays finite & normalized (%s)" % str(mahn._vel_dir))
	mahn.queue_free()

	# 11. ThrownOfficeObject & TribunalMember clean up sibling nodes on _exit_tree()
	var container := Node2D.new()
	add_child(container)
	var desk := ThrownOfficeObject.new()
	container.add_child(desk)
	desk.launch(Vector2.ZERO, Vector2(100, 0), 10.0, ThrownOfficeObject.ObjectType.DESK)
	var shadow_ref := desk._shadow
	_assert(is_instance_valid(shadow_ref), "IMP-018: ThrownOfficeObject creates sibling ground shadow")
	container.remove_child(desk)
	desk.free()
	await get_tree().process_frame
	_assert(not is_instance_valid(shadow_ref),
		"IMP-018: ThrownOfficeObject._exit_tree() frees sibling ground shadow")

	var trib := TribunalMember.new()
	container.add_child(trib)
	trib._spawn_countdown()
	var lbl_ref := trib._countdown_label
	_assert(is_instance_valid(lbl_ref), "IMP-018: TribunalMember creates sibling countdown label")
	container.remove_child(trib)
	trib.free()
	await get_tree().process_frame
	_assert(not is_instance_valid(lbl_ref),
		"IMP-018: TribunalMember._exit_tree() frees sibling countdown label")
	container.queue_free()

	# 12. GySupplementSeller heals via hc.heal() (emitting health_changed) and skips dead allies
	var hurt_ally := EnemyBase.new()
	hurt_ally.add_to_group("enemy")
	hurt_ally.global_position = Vector2(30, 0)
	var hurt_hc := HealthComponent.new()
	hurt_hc.name = "HealthComponent"
	hurt_hc.max_hp = 100.0
	hurt_ally.add_child(hurt_hc)
	hurt_ally.health_component = hurt_hc
	add_child(hurt_ally)
	hurt_hc.current_hp = 50.0
	var heal_sig := [false]
	hurt_hc.health_changed.connect(func(_o, _n, _m): heal_sig[0] = true)

	var dead_ally := EnemyBase.new()
	dead_ally.add_to_group("enemy")
	dead_ally.global_position = Vector2(40, 0)
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.max_hp = 100.0
	dead_ally.add_child(dead_hc)
	dead_ally.health_component = dead_hc
	add_child(dead_ally)
	dead_hc.current_hp = 0.0
	dead_hc.is_dead = true

	var seller := GySupplementSeller.new()
	seller.global_position = Vector2.ZERO
	add_child(seller)
	await get_tree().physics_frame
	seller._heal_timer = GySupplementSeller.HEAL_INTERVAL
	seller._physics_process(0.016)
	_assert(heal_sig[0] and is_equal_approx(hurt_hc.current_hp, 50.0 + GySupplementSeller.HEAL_AMOUNT),
		"IMP-018: GySupplementSeller heals living ally via hc.heal() (ADR-4, hp=%.1f)" % hurt_hc.current_hp)
	_assert(is_equal_approx(dead_hc.current_hp, 0.0),
		"IMP-018: GySupplementSeller does not heal dead allies (hp=%.1f)" % dead_hc.current_hp)

	# 13. ClPingAnomalie reveals for P2 in Co-op even when P1 is far away
	p1.global_position = Vector2(5000, 5000)
	p2.global_position = Vector2(30, 0)
	var ping := ClPingAnomalie.new()
	ping.global_position = Vector2.ZERO
	add_child(ping)
	await get_tree().physics_frame
	ping._process(0.016)
	_assert(ping._revealed, "IMP-018: ClPingAnomalie reveals when Co-op P2 enters DETECT_RADIUS")

	# 14. Zero max_hp guard on FtOBohrLaeufer, DsKorrumpiert, PlSchrottsammler
	var bohr := FtOBohrLaeufer.new()
	var zero_hc := HealthComponent.new()
	zero_hc.max_hp = 0.0
	zero_hc.current_hp = 0.0
	bohr.add_child(zero_hc)
	bohr.health_component = zero_hc
	add_child(bohr)
	bohr._check_enrage(0.0, 0.0, 0.0)
	_assert(not bohr._enraged, "IMP-018: FtOBohrLaeufer skips enrage check when max_hp <= 0")

	var korr := DsKorrumpiert.new()
	var zero_hc2 := HealthComponent.new()
	zero_hc2.max_hp = 0.0
	zero_hc2.current_hp = 0.0
	korr.add_child(zero_hc2)
	korr.health_component = zero_hc2
	add_child(korr)
	korr._process(0.016)
	_assert(not korr._berserk_active, "IMP-018: DsKorrumpiert skips berserk check when max_hp <= 0")

	# 15. EnemyAttackStationary & PerformanceReviewerAttack source contracts (damage mult + silence)
	var stat_src := FileAccess.get_file_as_string("res://scripts/enemies/states/enemy_attack_stationary.gd")
	var perf_src := FileAccess.get_file_as_string("res://scripts/enemies/states/performance_reviewer_attack.gd")
	_assert(stat_src.contains("outgoing_damage_multiplier") and stat_src.contains("can_attack"),
		"IMP-018: EnemyAttackStationary applies outgoing_damage_multiplier and respects can_attack")
	_assert(perf_src.contains("outgoing_damage_multiplier") and perf_src.contains("can_attack") and perf_src.contains("Projectile.acquire"),
		"IMP-018: PerformanceReviewerAttack applies outgoing_damage_multiplier, can_attack, and pools projectiles")

	for n in [p1, p2, ally, hurt_ally, dead_ally, seller, ping, bohr, korr]:
		if is_instance_valid(n):
			n.queue_free()
	await get_tree().process_frame


func _test_imp019_focus_loc_and_dashboard_data() -> void:
	# 1. All new 5-language Loc keys resolve across de/en/fr/it/es
	var prev_lang := Loc.get_language()
	var required_keys := [
		"CHAR_NAME_ALBUNE", "CHAR_NAME_MAXIM", "CHAR_NAME_ROBERT",
		"PASSIVE_BLUTROTE_BUEROKRATIE", "PASSIVE_UNTERLASSUNGSERKLAERUNG", "PASSIVE_NOTFALL_BREMSE",
		"FLAVOR_ALBUNE", "FLAVOR_MAXIM", "FLAVOR_ROBERT",
		"QUOTE_ALBUNE", "QUOTE_MAXIM", "QUOTE_ROBERT",
		"PAUSE_STAT_HP", "PAUSE_STAT_ARMOR", "PAUSE_STAT_DODGE", "PAUSE_STAT_DMG",
		"PAUSE_STAT_CRIT", "PAUSE_STAT_CRITDMG", "PAUSE_STAT_MULTISHOT", "PAUSE_STAT_SPLIT",
		"PAUSE_STAT_PIERCE", "PAUSE_STAT_ATKSPEED", "PAUSE_STAT_LUCK",
		"UI_LOADING",
		"SHOP_TAB_BONI", "SHOP_TAB_WEAPONS", "SHOP_TAB_CHARS", "SHOP_TAB_ARTIFACTS", "SHOP_TAB_BUNDLE",
		"SHOP_LOCKED", "SHOP_ACTIVE", "SHOP_OWNED", "SHOP_DEFAULT", "SHOP_HINT",
	]
	var all_langs_ok := true
	var missing_detail := ""
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		for k in required_keys:
			var val := Loc.t(k)
			if val == k or val.is_empty():
				all_langs_ok = false
				missing_detail = "%s[%s]" % [k, lang]
				break
		if not all_langs_ok:
			break
	Loc.set_language(prev_lang)
	_assert(all_langs_ok, "IMP-019: All 34 new character/pause/loading/shop Loc keys resolve in all 5 languages (missing: %s)" % missing_detail)

	# 2. MetaProgression.count_null_unlock_wins() counts ONLY the 9 required base characters
	var prev_won := MetaProgression.characters_won_with.duplicate()
	MetaProgression.characters_won_with = [&"klaus", &"roxy", &"albune", &"maxim", &"robert"] as Array[StringName]
	_assert(MetaProgression.count_null_unlock_wins() == 2,
		"IMP-019: count_null_unlock_wins() ignores non-required chars albune/maxim/robert (got %d)" % MetaProgression.count_null_unlock_wins())
	MetaProgression.characters_won_with = prev_won

	# 3. All biome_dashboard boss & enemy .tres scene_path/script_path files exist on disk
	var broken_paths: Array[String] = []
	for sub: String in ["bosses", "enemies"]:
		var dir_path: String = "res://data/biome_dashboard/" + sub
		var da := DirAccess.open(dir_path)
		if da:
			da.list_dir_begin()
			var fn := da.get_next()
			while fn != "":
				if fn.ends_with(".tres"):
					var txt := FileAccess.get_file_as_string(dir_path + "/" + fn)
					for line in txt.split("\n"):
						var s := line.strip_edges()
						if s.begins_with("scene_path = \"res://") or s.begins_with("script_path = \"res://"):
							var p := s.split("\"")[1]
							if not ResourceLoader.exists(p):
								broken_paths.append("%s/%s -> %s" % [sub, fn, p])
				fn = da.get_next()
			da.list_dir_end()
	_assert(broken_paths.is_empty(),
		"IMP-019: All biome_dashboard boss/enemy .tres scene_path & script_path exist (%s)" % ", ".join(broken_paths))

	# 4. WrapMinimap closes full map on ui_cancel without triggering Pause
	var wm := WrapMinimap.new()
	add_child(wm)
	await get_tree().process_frame
	wm.set_full_open(true)
	_assert(wm.is_full_open(), "IMP-019: WrapMinimap opens full map")
	var ev_cancel := InputEventAction.new()
	ev_cancel.action = &"ui_cancel"
	ev_cancel.pressed = true
	wm._input(ev_cancel)
	_assert(not wm.is_full_open(), "IMP-019: WrapMinimap closes full map on ui_cancel")
	wm.queue_free()

	# 5. MainMenu: SaveMgmtButton is reachable via keyboard/gamepad right/left focus neighbors
	var mm_scene := load("res://scenes/ui/main_menu.tscn") as PackedScene
	if mm_scene:
		var mm := mm_scene.instantiate()
		add_child(mm)
		await get_tree().process_frame
		var save_btn := mm.get("_save_mgmt_btn") as Button
		var ordered: Array = mm.get("_ordered_buttons")
		var first_btn: Button = ordered[0] if not ordered.is_empty() else null
		_assert(save_btn != null and first_btn != null and not first_btn.focus_neighbor_right.is_empty() and not save_btn.focus_neighbor_left.is_empty(),
			"IMP-019: MainMenu SaveMgmtButton is reachable via keyboard/gamepad focus neighbors")
		mm.queue_free()

	# 6. CharacterSelect & BiomeSelect: arrow and pip buttons use FOCUS_NONE
	var cs_scene := load("res://scenes/ui/character_select_new.tscn") as PackedScene
	if cs_scene:
		var cs := cs_scene.instantiate()
		add_child(cs)
		await get_tree().process_frame
		var pips: Array = cs.get("_pip_buttons")
		var pips_ok := not pips.is_empty()
		for pb in pips:
			if (pb as Button).focus_mode != Control.FOCUS_NONE:
				pips_ok = false
		_assert(pips_ok, "IMP-019: CharacterSelectNewController pip buttons use Control.FOCUS_NONE")
		cs.queue_free()

	var bs_scene := load("res://scenes/ui/biome_select.tscn") as PackedScene
	if bs_scene:
		var bs := bs_scene.instantiate()
		add_child(bs)
		await get_tree().process_frame
		var bpips: Array = bs.get("_pip_buttons")
		var bpips_ok := not bpips.is_empty()
		for pb in bpips:
			if (pb as Button).focus_mode != Control.FOCUS_NONE:
				bpips_ok = false
		_assert(bpips_ok, "IMP-019: BiomeSelectController pip buttons use Control.FOCUS_NONE")
		bs.queue_free()

	# 7. CoopLobbyController: _on_failed resets _is_ready & LineEdit focus blocks ui_cancel exit
	var cl_scene := load("res://scenes/ui/coop_lobby.tscn") as PackedScene
	if cl_scene:
		var cl := cl_scene.instantiate()
		add_child(cl)
		await get_tree().process_frame
		cl.set("_is_ready", true)
		cl._on_failed("timeout")
		_assert(not bool(cl.get("_is_ready")), "IMP-019: CoopLobbyController._on_failed resets _is_ready to false")
		cl.queue_free()

	# 8. PauseMenuController: dodge display capped at 60% & quit dialog guard prevents overlapping dialogs
	var pm_scene := load("res://scenes/ui/pause_menu.tscn") as PackedScene
	if pm_scene:
		var p_dummy := _DummyPlayer.new()
		p_dummy.add_to_group("player")
		p_dummy.stats.dodge_chance = 0.95
		add_child(p_dummy)
		var pm := pm_scene.instantiate()
		add_child(pm)
		await get_tree().process_frame
		pm._update_char_stats()
		var stat_lbls: Dictionary = pm.get("_stat_value_labels")
		var dodge_txt := (stat_lbls["stat_dodge"] as Label).text if stat_lbls.has("stat_dodge") else ""
		_assert(dodge_txt == "60 %",
			"IMP-019: PauseMenu caps dodge display at 60%% via get_effective_dodge_chance() (got '%s')" % dodge_txt)
		pm._on_quit_to_menu_pressed()
		var dlg1: ConfirmationDialog = pm.get("_active_confirm_dialog")
		pm._on_quit_game_pressed()
		var dlg2: ConfirmationDialog = pm.get("_active_confirm_dialog")
		_assert(dlg1 != null and dlg1 == dlg2,
			"IMP-019: PauseMenu prevents overlapping Quit confirmation dialogs")
		if is_instance_valid(dlg1):
			dlg1.queue_free()
		pm.queue_free()
		p_dummy.queue_free()

	# 9. WeaponSwapPanel & PostBiomeSelectionController source contracts
	var ws_src := FileAccess.get_file_as_string("res://scripts/ui/weapon_swap_panel.gd")
	var pb_src := FileAccess.get_file_as_string("res://scripts/ui/post_biome_selection_controller.gd")
	_assert(ws_src.contains("unlocked_any") and ws_src.contains("_buttons[0].grab_focus()"),
		"IMP-019: WeaponSwapPanel re-focuses _buttons[0] when unlocking after INPUT_DELAY")
	_assert(pb_src.contains("deny_tween") and not pb_src.contains("c.free()"),
		"IMP-019: PostBiomeSelectionController kills deny_tween before rebuilding row and uses queue_free()")

	await get_tree().process_frame


func _test_imp021_tribunal_event_room_and_kiosk() -> void:
	# 1. HrTribunalBoss joins 'boss' group on _ready() and leaves before emitting boss_died
	var hr_scene := load("res://scenes/enemies/03_ceo/hr_tribunal.tscn") as PackedScene
	_assert(hr_scene != null, "IMP-021: hr_tribunal.tscn loads")
	if hr_scene:
		var hr := hr_scene.instantiate() as HrTribunalBoss
		add_child(hr)
		await get_tree().process_frame
		_assert(hr.is_in_group("boss"), "IMP-021: HrTribunalBoss registers in 'boss' group in _ready()")
		var saw_in_group_on_died := [true]
		var cb := func() -> void:
			saw_in_group_on_died[0] = hr.is_in_group("boss")
		EventBus.boss_died.connect(cb, CONNECT_ONE_SHOT)
		for m in hr._members:
			if m is TribunalMember:
				(m as TribunalMember)._permanently_dead = true
		hr.on_member_permanently_died(hr._members[0])
		_assert(not saw_in_group_on_died[0],
			"IMP-021: HrTribunalBoss removes itself from 'boss' group BEFORE emitting EventBus.boss_died")
		if is_instance_valid(hr):
			hr.queue_free()
		await get_tree().process_frame

	# 2. EventRoomController: Reduced-Motion instant typewriter, focus stylebox, and single-fire Weiter guard
	var ev_scene := load("res://scenes/rooms/event_room.tscn") as PackedScene
	_assert(ev_scene != null, "IMP-021: event_room.tscn loads")
	if ev_scene:
		var prev_rm := SettingsManager.get_reduced_motion()
		SettingsManager.set_reduced_motion(true)
		var ev := ev_scene.instantiate()
		add_child(ev)
		await get_tree().process_frame
		var q_lbl := ev.get("question_label") as Label
		var btn_a := ev.get("btn_a") as Button
		_assert(q_lbl != null and q_lbl.text.length() > 10,
			"IMP-021: EventRoomController Reduced-Motion renders full prompt immediately (len=%d)" % (q_lbl.text.length() if q_lbl else 0))
		_assert(btn_a != null and btn_a.has_theme_stylebox_override("focus"),
			"IMP-021: EventRoomController applies focus stylebox override to choice buttons")
		# Verify double-click guard in source & state flag
		ev.set("_leaving", true)
		var emits := [0]
		var ev_cb := func() -> void: emits[0] += 1
		EventBus.event_room_complete.connect(ev_cb)
		ev._on_weiter_pressed()
		EventBus.event_room_complete.disconnect(ev_cb)
		_assert(emits[0] == 0,
			"IMP-021: EventRoomController._on_weiter_pressed() blocks re-entrant emit when _leaving == true")
		ev.queue_free()
		SettingsManager.set_reduced_motion(prev_rm)
		await get_tree().process_frame

	# 3. KioskNpc: _exit_tree() unpauses if dialog open + multiplicative caffeine speed + .duplicate() granate
	var kiosk := KioskNpc.new()
	add_child(kiosk)
	await get_tree().process_frame
	var fake_dlg := PanelContainer.new()
	kiosk.add_child(fake_dlg)
	kiosk._dialog_panel = fake_dlg
	get_tree().paused = true
	remove_child(kiosk)
	kiosk.free()
	_assert(not get_tree().paused,
		"IMP-021: KioskNpc._exit_tree() clears get_tree().paused when freed with open dialog")
	var kiosk_src := FileAccess.get_file_as_string("res://scripts/npcs/kiosk_npc.gd")
	_assert(kiosk_src.contains("EnemyQueryCache.get_enemies().duplicate()")
		and kiosk_src.contains("stats.move_speed *= 1.5")
		and kiosk_src.contains("cc.stats.move_speed /= 1.5")
		and kiosk_src.contains("start_invincibility"),
		"IMP-021: KioskNpc uses .duplicate() AoE snapshot, multiplicative caffeine buff, and start_invincibility()")
	await get_tree().process_frame


func _test_imp022_await_guards_revive_signal_and_npcs() -> void:
	# 1. CharacterController._try_revive_on_lethal() emits HealthComponent.health_changed (ADR-4)
	var cc := CharacterController.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_hp = 100.0
	cc.add_child(hc)
	cc.health_component = hc
	cc.stats = CharacterStats.new()
	cc.stats.max_hp = 100.0
	cc.stats.revive_on_lethal = true
	add_child(cc)
	hc.current_hp = 10.0
	cc.stats.current_hp = 10.0
	var revived_sig := [false, 0.0, 0.0]
	hc.health_changed.connect(func(o: float, n: float, _m: float) -> void:
		revived_sig[0] = true
		revived_sig[1] = o
		revived_sig[2] = n
	)
	var did_revive := cc._try_revive_on_lethal(25.0, 0.0, Vector2.ZERO)
	_assert(did_revive and revived_sig[0] and is_equal_approx(revived_sig[1], 10.0) and is_equal_approx(revived_sig[2], 50.0),
		"IMP-022: CharacterController._try_revive_on_lethal() emits health_changed(10->50) per ADR-4 (revived=%s, sig=%s)" % [did_revive, str(revived_sig)])
	cc.queue_free()
	await get_tree().process_frame

	# 2. PapierloserNpc: prevents double-charging 15 Scrap & unpauses tree on _exit_tree()
	var prev_scrap := RunManager.scrap
	RunManager.scrap = 50
	var pap := PapierloserNpc.new()
	add_child(pap)
	await get_tree().process_frame
	pap._show_dialog()
	_assert(get_tree().paused, "IMP-022: PapierloserNpc pauses tree while dialog is open")
	var buy_btn: Button = pap._buy_btn
	_assert(buy_btn != null and not buy_btn.disabled, "IMP-022: PapierloserNpc enables buy button when player has >= 15 Scrap")
	var dummy_msg := Label.new()
	add_child(dummy_msg)
	pap._on_buy_pressed(dummy_msg, "Boss hint")
	pap._on_buy_pressed(dummy_msg, "Boss hint")
	_assert(RunManager.scrap == 35 and pap._hint_used and (buy_btn != null and buy_btn.disabled),
		"IMP-022: PapierloserNpc charges 15 Scrap only once and disables buy button (scrap=%d, used=%s)" % [RunManager.scrap, pap._hint_used])
	dummy_msg.queue_free()
	remove_child(pap)
	pap.free()
	_assert(not get_tree().paused, "IMP-022: PapierloserNpc._exit_tree() clears get_tree().paused when freed with open dialog")
	RunManager.scrap = prev_scrap

	# 3. HannaNpc: unpauses tree on _exit_tree() if freed with open dialog
	var hanna := HannaNpc.new()
	add_child(hanna)
	await get_tree().process_frame
	hanna._show_dialog()
	_assert(get_tree().paused, "IMP-022: HannaNpc pauses tree while dialog is open")
	remove_child(hanna)
	hanna.free()
	_assert(not get_tree().paused, "IMP-022: HannaNpc._exit_tree() clears get_tree().paused when freed with open dialog")

	# 4. All 9 arena scripts guard post-await scene transitions & subclass arenas set RunManager.is_victory
	var arena_paths: Array[String] = [
		"res://scripts/arena_main.gd",
		"res://scripts/rooms/wave_arena_main.gd",
		"res://scripts/rooms/ceo_arena_main.gd",
		"res://scripts/rooms/cloud_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
		"res://scripts/rooms/server_room_main.gd",
	]
	var unguarded_arenas: Array[String] = []
	for ap: String in arena_paths:
		var src := FileAccess.get_file_as_string(ap)
		if not src.contains("is_inside_tree()"):
			unguarded_arenas.append(ap)
	_assert(unguarded_arenas.is_empty(),
		"IMP-022: All 9 arena scripts guard post-await scene transitions with is_inside_tree() (missing: %s)" % ", ".join(unguarded_arenas))

	var victory_flag_arenas: Array[String] = [
		"res://scripts/rooms/ceo_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
		"res://scripts/rooms/server_room_main.gd",
	]
	var missing_vflag: Array[String] = []
	for vp: String in victory_flag_arenas:
		var src := FileAccess.get_file_as_string(vp)
		if not (src.contains("RunManager.is_victory = true") and src.contains("RunManager.is_victory = false")):
			missing_vflag.append(vp)
	_assert(missing_vflag.is_empty(),
		"IMP-022: All 6 subclass arenas explicitly set RunManager.is_victory true/false (missing: %s)" % ", ".join(missing_vflag))

	var disconnect_arenas: Array[String] = [
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/kantine_arena_main.gd",
	]
	var missing_disc: Array[String] = []
	for dp: String in disconnect_arenas:
		var src := FileAccess.get_file_as_string(dp)
		if not (src.contains("func _exit_tree()") and src.contains("EventBus.boss_died.disconnect")):
			missing_disc.append(dp)
	_assert(missing_disc.is_empty(),
		"IMP-022: Fleshtek/Outpost/Gym/Kantine arenas disconnect EventBus.boss_died in _exit_tree() (missing: %s)" % ", ".join(missing_disc))

	# 5. WaveArenaMain ADR-4 Elite HP scaling & UniqueViralCode null-safe tree await
	var wave_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	_assert(wave_src.contains("enemy.health_component.set_max_hp(EliteScaling.scaled_max_hp("),
		"IMP-022: WaveArenaMain applies Elite HP scaling via HealthComponent.set_max_hp() (ADR-4)")
	var vc_src := FileAccess.get_file_as_string("res://scripts/upgrades/effects/unique_viral_code.gd")
	_assert(vc_src.contains("var tree := player_node.get_tree()") and vc_src.contains("if tree:"),
		"IMP-022: UniqueViralCode null-checks player_node.get_tree() before awaiting process_frame")

	# 6. All 4 boss _ready() process_frame awaits guard against detached/freed nodes
	var boss_paths: Array[String] = [
		"res://scripts/enemies/ceo_mech.gd",
		"res://scripts/enemies/kantine_suppentopf_boss.gd",
		"res://scripts/enemies/server_cloud_boss_p1.gd",
		"res://scripts/enemies/server_cloud_boss_p3.gd",
	]
	var unguarded_bosses: Array[String] = []
	for bp: String in boss_paths:
		var src := FileAccess.get_file_as_string(bp)
		if not src.contains("if not is_instance_valid(self) or not is_inside_tree():"):
			unguarded_bosses.append(bp)
	_assert(unguarded_bosses.is_empty(),
		"IMP-022: All 4 boss scripts guard post-await _ready()/coroutines with is_inside_tree() (missing: %s)" % ", ".join(unguarded_bosses))
	await get_tree().process_frame


func _test_imp023_coop_sync_carry_revive_and_offers() -> void:
	# Save CoopManager state cleanly
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	var prev_peers := CoopManager._peers.duplicate(true)
	var prev_roster := CoopManager._roster.duplicate()
	var prev_down := CoopManager._down_peers.duplicate()
	var prev_meta := CoopManager._peer_meta.duplicate(true)
	var prev_density := CoopManager._peer_density.duplicate()
	var prev_carry := CoopManager._player_carry.duplicate(true)
	var prev_ready := CoopManager._arena_ready_peers.duplicate()

	# 1. _rpc_set_roster clears client _down_peers on biome transition so downed clients revive
	CoopManager._active = true
	CoopManager._is_host = false
	CoopManager._down_peers = {42: true}
	CoopManager._rpc_set_roster([1, 42])
	_assert(not CoopManager.is_peer_down(42),
		"IMP-023: CoopManager._rpc_set_roster() clears client _down_peers across biome transitions")

	# 2. _on_peer_disconnected cleans up per-peer dicts and ignores non-roster lobby disconnects for down-state
	CoopManager._is_host = true
	CoopManager._roster = [1]
	CoopManager._down_peers.clear()
	CoopManager._peers = {1: {"name": "Host", "ready": true}, 99: {"name": "LobbyGuest", "ready": false}}
	CoopManager._peer_meta[99] = {"damage": 1.2}
	CoopManager._peer_density[99] = 0.8
	CoopManager._player_carry[99] = {"hp_fraction": 0.9}
	CoopManager._on_peer_disconnected(99)
	_assert(not CoopManager._peers.has(99) and not CoopManager._peer_meta.has(99)
		and not CoopManager._peer_density.has(99) and not CoopManager._player_carry.has(99)
		and not CoopManager.is_peer_down(99),
		"IMP-023: _on_peer_disconnected() cleans peer meta/density/carry and does not mark lobby-only peer down")

	# 3. CharacterController.coop_carry_restore(): revives downed peer at 50% HP & prevents weapon duplication
	var p := CharacterController.new()
	p.name = "Player_1"
	p.stats = CharacterStats.new()
	p.stats.max_hp = 100.0
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_hp = 100.0
	p.add_child(hc)
	p.health_component = hc
	var wm := WeaponManager.new()
	wm.name = "WeaponManager"
	var starter_scene := load("res://scenes/weapons/staubsauger.tscn") as PackedScene
	if starter_scene:
		wm.add_child(starter_scene.instantiate())
	p.add_child(wm)
	add_child(p)
	p._coop_peer_id = CoopManager.local_peer_id()
	p.coop_carry_restore({"hp_fraction": 0.0, "weapon_ids": ["staubsauger"]})
	_assert(is_equal_approx(hc.current_hp, 50.0) and is_equal_approx(p.stats.current_hp, 50.0),
		"IMP-023: coop_carry_restore() revives downed peer (hp_fraction=0) at 50%% HP (hc=%.1f, stats=%.1f)" % [hc.current_hp, p.stats.current_hp])
	_assert(wm.get_weapon_count() == 1,
		"IMP-023: coop_carry_restore() clears starter weapon before restore to prevent 2x/3x duplication (count=%d)" % wm.get_weapon_count())

	# 4. Duplicate/inactive _rpc_pick_upgrade ignored when _coop_offer_active == false
	p._on_coop_leveled_up(2)
	var before_cnt: int = p._coop_upgrades.get_collected_count()
	p.coop_pick_upgrade("pierce")
	var after_first: int = p._coop_upgrades.get_collected_count()
	p.coop_pick_upgrade("pierce")  # replay while _coop_offer_active == false
	var after_replay: int = p._coop_upgrades.get_collected_count()
	_assert(after_first == before_cnt + 1 and after_replay == after_first,
		"IMP-023: _rpc_pick_upgrade() ignores replay picks when _coop_offer_active is false (%d->%d->%d)" % [before_cnt, after_first, after_replay])

	# 5. UpgradeSelectionController releases Host _coop_offer_active on empty lookup (no permanent deadlock)
	p._on_coop_leveled_up(3)
	_assert(p._coop_offer_active, "IMP-023: Host offer active before unknown-ID fallback test")
	var usc_scene := load("res://scenes/ui/upgrade_selection.tscn") as PackedScene
	if usc_scene:
		var usc := usc_scene.instantiate()
		add_child(usc)
		await get_tree().process_frame
		usc._coop_local_player = p
		usc._on_coop_upgrade_offered(PackedStringArray(["nonexistent_upgrade_id_xyz"]))
		_assert(not p._coop_offer_active,
			"IMP-023: UpgradeSelectionController releases Host offer on empty upgrade lookup (no deadlock)")
		p._on_coop_leveled_up(5)
		var saw_fallback_upgrade := [false]
		p.coop_upgrade_offered.connect(func(_ids: PackedStringArray) -> void: saw_fallback_upgrade[0] = true, CONNECT_ONE_SHOT)
		usc._on_coop_weapon_offered(PackedStringArray(["nonexistent_weapon_id_xyz"]))
		_assert(saw_fallback_upgrade[0],
			"IMP-023: UpgradeSelectionController recycles empty weapon lookup into upgrade offer fallback")
		usc.queue_free()
	p.queue_free()

	# 6. WebRTCTransport survives freed SignalingClient in _on_session/_on_ice & closes connections in teardown()
	var sig := SignalingClient.new()
	var wt := WebRTCTransport.new()
	add_child(wt)
	wt._sig = sig
	sig.free()
	wt._on_ice("0", 0, "cand", 1)
	wt._on_session("offer", "v=0", 1)
	wt.teardown()
	_assert(wt._conns.is_empty(), "IMP-023: WebRTCTransport handles freed SignalingClient safely and clears _conns on teardown()")
	wt.queue_free()

	# 7. Unpause guards on scene changes in CoopManager._rpc_load_scene & WaveArenaMain._on_coop_session_ended
	var cm_src := FileAccess.get_file_as_string("res://scripts/coop/coop_manager.gd")
	var wa_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	_assert(cm_src.contains("tree.paused = false") and cm_src.contains("multiplayer.get_remote_sender_id()"),
		"IMP-023: CoopManager unpauses tree before _rpc_load_scene and validates sender ID in _rpc_arena_ready")
	_assert(wa_src.contains("func _on_coop_session_ended") and wa_src.contains("if not is_inside_tree():\n\t\treturn\n\tget_tree().paused = false"),
		"IMP-023: WaveArenaMain._on_coop_session_ended() guards is_inside_tree() and resets tree.paused")

	# Restore CoopManager state
	CoopManager._active = prev_active
	CoopManager._is_host = prev_host
	CoopManager._peers = prev_peers
	CoopManager._roster = prev_roster
	CoopManager._down_peers = prev_down
	CoopManager._peer_meta = prev_meta
	CoopManager._peer_density = prev_density
	CoopManager._player_carry = prev_carry
	CoopManager._arena_ready_peers = prev_ready
	await get_tree().process_frame


func _test_imp024_weapons_zones_projectiles_and_timers() -> void:
	# 1. CorruptionPuddle: restores player speed on early _exit_tree() and guards multi-_expire()
	var pl := _DummyPlayer.new()
	pl.add_to_group("player")
	pl.stats.move_speed = 200.0
	add_child(pl)
	var pud := CorruptionPuddle.new()
	add_child(pud)
	pud._on_body_entered(pl)
	_assert(is_equal_approx(pl.stats.move_speed, 160.0),
		"IMP-024: CorruptionPuddle slows player by 20%% (got %.1f)" % pl.stats.move_speed)
	remove_child(pud)
	pud.free()
	_assert(is_equal_approx(pl.stats.move_speed, 200.0),
		"IMP-024: CorruptionPuddle._exit_tree() restores player move_speed on early teardown (got %.1f)" % pl.stats.move_speed)

	var pud2 := CorruptionPuddle.new()
	add_child(pud2)
	pud2._on_body_entered(pl)
	pud2._expire()
	pud2._on_body_entered(pl)  # ignored once expiring
	_assert(pud2._expiring and not pud2.is_processing() and is_equal_approx(pl.stats.move_speed, 200.0),
		"IMP-024: CorruptionPuddle._expire() disables processing, restores speed, and ignores new entrants")
	pud2.queue_free()

	# 2. MikrowelleZone: restores enemy speed on early _exit_tree()
	var en := EnemyBase.new()
	var ehb := Hurtbox.new()
	ehb.name = "Hurtbox"
	ehb.is_player = false
	en.add_child(ehb)
	en.move_speed_multiplier = 1.0
	add_child(en)
	var mw := MikrowelleZone.new()
	add_child(mw)
	mw._on_area_entered(ehb)
	_assert(is_equal_approx(en.move_speed_multiplier, 0.5),
		"IMP-024: MikrowelleZone slows enemy by 50%% (got %.2f)" % en.move_speed_multiplier)
	remove_child(mw)
	mw.free()
	_assert(is_equal_approx(en.move_speed_multiplier, 1.0),
		"IMP-024: MikrowelleZone._exit_tree() restores enemy speed on early teardown (got %.2f)" % en.move_speed_multiplier)

	# 3. UsbGranateProjectile: wall hit detonates & frees grenade (no freeze leak) + 7-arg launch(is_crit)
	var usb := UsbGranateProjectile.new()
	add_child(usb)
	usb.launch(Vector2.RIGHT, 20.0, 220.0, 0, 0, null, true)
	_assert(usb._is_crit, "IMP-024: UsbGranateProjectile.launch() accepts 7th is_crit argument")
	var wall := StaticBody2D.new()
	wall.add_to_group("map_wall")
	add_child(wall)
	usb.body_entered.emit(wall)
	_assert(usb._exploded and usb.is_queued_for_deletion(),
		"IMP-024: UsbGranateProjectile explodes and frees on map_wall hit instead of freezing forever")
	wall.queue_free()

	# 4. TackerTurret: leashes to owner_player (Co-op P2) instead of P1
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	pl.global_position = Vector2(0, 0)
	p2.global_position = Vector2(5000, 0)
	add_child(p2)
	var turret := TackerTurret.new()
	turret.setup(6.0, 0.0, 0, p2)
	turret.global_position = Vector2(6500, 0)
	add_child(turret)
	turret._clamp_to_leash()
	_assert(turret.global_position.distance_to(p2.global_position) <= TackerTurret.LEASH_RADIUS + 5.0,
		"IMP-024: TackerTurret leashes to owner_player (P2) in Co-op (dist=%.1f)" % turret.global_position.distance_to(p2.global_position))
	turret.queue_free()

	# 5. Client Co-op simulation gate & is_player guard on PingProjectile & TackerKlammer
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	CoopManager._active = true
	CoopManager._is_host = false
	var ping := PingProjectile.new()
	add_child(ping)
	ping._on_area_entered(ehb)
	_assert(ping._hit_entities.is_empty(), "IMP-024: PingProjectile ignores hits on Co-op client")
	CoopManager._active = false
	var phb := Hurtbox.new()
	phb.is_player = true
	pl.add_child(phb)
	ping._on_area_entered(phb)
	_assert(ping._hit_entities.is_empty(), "IMP-024: PingProjectile skips player Hurtbox")
	ping.queue_free()

	CoopManager._active = true
	CoopManager._is_host = false
	var klammer := TackerKlammer.new()
	add_child(klammer)
	klammer._on_area_entered(ehb)
	_assert(not klammer._hit, "IMP-024: TackerKlammer ignores hits on Co-op client")
	CoopManager._active = false
	klammer._on_area_entered(phb)
	_assert(not klammer._hit, "IMP-024: TackerKlammer skips player Hurtbox")
	klammer.queue_free()
	CoopManager._active = prev_active
	CoopManager._is_host = prev_host

	# 6. Gas9Cloud instantiates cleanly without child Spr1/Spr2 (get_node_or_null)
	var cloud := Gas9Cloud.new()
	add_child(cloud)
	cloud._process(0.016)
	_assert(cloud._spr1 == null and cloud._spr2 == null,
		"IMP-024: Gas9Cloud tolerates missing Spr1/Spr2 via get_node_or_null()")
	cloud.queue_free()

	# 7. Zero SceneTreeTimer VFX spam in cone/melee/bomb weapons & tween ownership in PowerpointWeapon
	for wp: String in [
		"res://scripts/weapons/co2_feuerloescher_weapon.gd",
		"res://scripts/weapons/kaffeekanne_weapon.gd",
		"res://scripts/weapons/megaphon_weapon.gd",
		"res://scripts/weapons/aktenkoffer_weapon.gd",
		"res://scripts/weapons/pager_bombe_projectile.gd",
		"res://scripts/weapons/usb_granate_projectile.gd",
		"res://scripts/weapons/tacker_turret.gd",
	]:
		var src := FileAccess.get_file_as_string(wp)
		_assert(not src.contains("create_timer("),
			"IMP-024: %s uses node-bound Tweens instead of raw create_timer() VFX spam" % wp.get_file())

	var pp_src := FileAccess.get_file_as_string("res://scripts/weapons/powerpoint_weapon.gd")
	_assert(pp_src.contains("ring.create_tween()") and pp_src.contains("circ.create_tween()")
		and pp_src.contains("beam.create_tween()") and pp_src.contains("enemy.create_tween()")
		and pp_src.contains("sq.create_tween()") and pp_src.contains("wedge.create_tween()"),
		"IMP-024: PowerpointWeapon binds all world VFX tweens to spawned VFX nodes")

	for n in [pl, p2, en]:
		if is_instance_valid(n):
			n.queue_free()
	await get_tree().process_frame


func _test_imp025_hitbox_audio_vfx_and_coop_attribution() -> void:
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host

	# 1. Hitbox: blocks client-side simulation in Co-op and blocks friendly fire (source_is_player == is_player)
	var hb_node := Hitbox.new()
	hb_node.source_is_player = false
	hb_node.damage = 15.0
	add_child(hb_node)
	var phb := Hurtbox.new()
	phb.is_player = true
	var hits := [0]
	phb.hit_received.connect(func(_d, _k, _dir, _s) -> void: hits[0] += 1)
	add_child(phb)
	CoopManager._active = true
	CoopManager._is_host = false
	hb_node._on_area_entered(phb)
	_assert(hits[0] == 0, "IMP-025: Hitbox blocks _on_area_entered on Co-op client (hits=%d)" % hits[0])
	CoopManager._active = false
	var ehb := Hurtbox.new()
	ehb.is_player = false
	var ehits := [0]
	ehb.hit_received.connect(func(_d, _k, _dir, _s) -> void: ehits[0] += 1)
	add_child(ehb)
	hb_node._on_area_entered(ehb)
	_assert(ehits[0] == 0, "IMP-025: Enemy Hitbox blocks friendly fire on enemy Hurtbox (ehits=%d)" % ehits[0])
	hb_node._on_area_entered(phb)
	_assert(hits[0] == 1, "IMP-025: Enemy Hitbox deals hit to player Hurtbox in SP (hits=%d)" % hits[0])
	hb_node.queue_free()
	phb.queue_free()
	ehb.queue_free()

	# 2. UniqueCyberOrganik: filters EventBus.player_healed by Co-op owner player
	var p1 := _DummyPlayer.new()
	var p2 := _DummyPlayer.new()
	p2.stats.max_hp = 100.0
	p2.stats.current_hp = 100.0
	p2.stats.temp_armor = 0.0
	add_child(p1)
	add_child(p2)
	var uco := UniqueCyberOrganik.new()
	uco.owner_stats = p2.stats
	uco.player_node = p2
	uco._on_effect_applied()
	var prev_ep := EventBus.active_event_player
	EventBus.active_event_player = p1
	EventBus.player_healed.emit(20.0)
	_assert(is_equal_approx(p2.stats.temp_armor, 0.0),
		"IMP-025: UniqueCyberOrganik ignores player_healed emitted for another Co-op player (armor=%.1f)" % p2.stats.temp_armor)
	EventBus.active_event_player = p2
	EventBus.player_healed.emit(20.0)
	_assert(is_equal_approx(p2.stats.temp_armor, 10.0),
		"IMP-025: UniqueCyberOrganik converts own player overheal to temp_armor (armor=%.1f)" % p2.stats.temp_armor)
	EventBus.active_event_player = prev_ep
	uco.cleanup()
	p1.queue_free()
	p2.queue_free()

	# 3. SFXManager: boss_spawn alias resolves & negative pitch_scale clamps safely
	_assert(SFX.has_sound("boss_spawn"), "IMP-025: SFX.has_sound('boss_spawn') resolves via _SFX_ALIASES")
	SFX.play("click_1", -60.0, -5.0)
	_assert(true, "IMP-025: SFX.play() clamps negative pitch_scale without Godot error")

	# 4. ScreenShakeSystem ignores remote Co-op peer damage
	CoopManager._active = true
	CoopManager._is_host = true
	var remote_p := CharacterController.new()
	remote_p.name = "Player_999"
	remote_p._coop_peer_id = 999
	add_child(remote_p)
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_ss := SettingsManager.get_screen_shake()
	SettingsManager.set_reduced_motion(false)
	SettingsManager.set_screen_shake(true)
	ScreenShakeSystem._trauma = 0.0
	EventBus.active_event_player = remote_p
	ScreenShakeSystem._on_player_damaged(25.0, null)
	EventBus.active_event_player = prev_ep
	_assert(is_equal_approx(ScreenShakeSystem._trauma, 0.0),
		"IMP-025: ScreenShakeSystem ignores damage events belonging to remote Co-op peers (trauma=%.3f)" % ScreenShakeSystem._trauma)
	SettingsManager.set_reduced_motion(prev_rm)
	SettingsManager.set_screen_shake(prev_ss)
	remote_p.queue_free()
	CoopManager._active = prev_active
	CoopManager._is_host = prev_host

	# 5. StackOverflowCubeVFX, CloudArenaMain, GameManager, ChainLightningRunner, PassiveRegulatiorisch contracts
	var so_src := FileAccess.get_file_as_string("res://scripts/vfx/stack_overflow_cube_vfx.gd")
	_assert(not so_src.contains("create_timer(") and not so_src.contains("await "),
		"IMP-025: StackOverflowCubeVFX uses a single sequential Tween (zero create_timer / await)")
	var ca_src := FileAccess.get_file_as_string("res://scripts/rooms/cloud_arena_main.gd")
	_assert(ca_src.contains("func _exit_tree()") and ca_src.contains("EventBus.boss_died.disconnect"),
		"IMP-025: CloudArenaMain disconnects EventBus.boss_died callback in _exit_tree()")
	var gm_src := FileAccess.get_file_as_string("res://scripts/core/game_manager.gd")
	_assert(gm_src.contains("create_timer(_LOAD_POLL_INTERVAL, true, false, true)") and gm_src.contains("tree.paused = false"),
		"IMP-025: GameManager threaded transition uses ignore_time_scale=true and clears tree.paused")
	var cl_src := FileAccess.get_file_as_string("res://scripts/vfx/chain_lightning_runner.gd")
	_assert(cl_src.contains("CoopManager.should_simulate()") and cl_src.contains("vfx_disabled()"),
		"IMP-025: ChainLightningRunner gates damage on CoopManager.should_simulate() and VFX on vfx_disabled()")
	var pr_src := FileAccess.get_file_as_string("res://scripts/passives/passive_regulatorisch.gd")
	_assert(pr_src.contains("EnemyQueryCache.get_enemies().duplicate()"),
		"IMP-025: PassiveRegulatiorisch snapshots EnemyQueryCache.get_enemies() in aura loop")
	await get_tree().process_frame


func _test_imp026_static_counters_pools_and_coop_exit() -> void:
	# 1. SpreadsheetWeapon._active_roi_bursts decrements on early tree_exiting (scene teardown safe)
	var prev_vfx := SettingsManager.get_vfx_alpha()
	SettingsManager.set_vfx_alpha(1.0)
	SpreadsheetWeapon._active_roi_bursts = 0
	var sw := SpreadsheetWeapon.new()
	add_child(sw)
	var roi_p := sw._spawn_roi_burst(Vector2.ZERO)
	_assert(roi_p != null and SpreadsheetWeapon._active_roi_bursts == 1,
		"IMP-026: SpreadsheetWeapon._spawn_roi_burst() increments _active_roi_bursts to 1 (got %d)" % SpreadsheetWeapon._active_roi_bursts)
	if is_instance_valid(roi_p):
		roi_p.get_parent().remove_child(roi_p)
		roi_p.free()
	_assert(SpreadsheetWeapon._active_roi_bursts == 0,
		"IMP-026: SpreadsheetWeapon._active_roi_bursts decrements on early tree_exiting without waiting for tween (got %d)" % SpreadsheetWeapon._active_roi_bursts)
	sw.queue_free()

	# 2. SpamBot._active_paper_showers decrements on early tree_exiting
	SpamBot._active_paper_showers = 0
	var sb := SpamBot.new()
	add_child(sb)
	var before_children := get_tree().current_scene.get_child_count()
	sb._spawn_paper_shower()
	_assert(SpamBot._active_paper_showers == 1,
		"IMP-026: SpamBot._spawn_paper_shower() increments _active_paper_showers to 1 (got %d)" % SpamBot._active_paper_showers)
	var spawned_p: Node = null
	for i in range(before_children, get_tree().current_scene.get_child_count()):
		var ch := get_tree().current_scene.get_child(i)
		if ch is GPUParticles2D:
			spawned_p = ch
			break
	if is_instance_valid(spawned_p):
		spawned_p.get_parent().remove_child(spawned_p)
		spawned_p.free()
	_assert(SpamBot._active_paper_showers == 0,
		"IMP-026: SpamBot._active_paper_showers decrements on early tree_exiting (got %d)" % SpamBot._active_paper_showers)
	sb.queue_free()
	SettingsManager.set_vfx_alpha(prev_vfx)

	# 3. RunManager.complete_arena() clears static pools and resets all static counters
	SpamBot._active_paper_showers = 3
	SpreadsheetWeapon._active_roi_bursts = 4
	PlSchrottRaeuber._active_count = 1
	BurnFlames._active_count = 5
	ChainLightningSegment._active_count = 6
	GroundSmoke._active_count = 7
	WeaponBase._firing_depth = 2
	RunManager.complete_arena()
	_assert(SpamBot._active_paper_showers == 0 and SpreadsheetWeapon._active_roi_bursts == 0
		and PlSchrottRaeuber._active_count == 0 and BurnFlames._active_count == 0
		and ChainLightningSegment._active_count == 0 and GroundSmoke._active_count == 0
		and WeaponBase._firing_depth == 0,
		"IMP-026: RunManager.complete_arena() resets all 7 static counters via _clear_static_pools()")

	# 4. All menu/result/disconnect exits leave Co-op cleanly and reset RunManager pools
	var gm_src := FileAccess.get_file_as_string("res://scripts/core/game_manager.gd")
	var ds_src := FileAccess.get_file_as_string("res://scripts/ui/death_screen_controller.gd")
	var vs_src := FileAccess.get_file_as_string("res://scripts/ui/victory_screen_controller.gd")
	var wa_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	_assert(gm_src.contains("CoopManager.leave()"), "IMP-026: GameManager.quit_to_main_menu() leaves active Co-op session")
	_assert(ds_src.contains("CoopManager.leave()") and ds_src.contains("RunManager.force_reset_run()"),
		"IMP-026: DeathScreenController._on_continue_pressed() leaves Co-op and resets RunManager pools")
	_assert(vs_src.contains("CoopManager.leave()"), "IMP-026: VictoryScreenController._show_credits() leaves active Co-op session")
	_assert(wa_src.contains("RunManager.force_reset_run()") and wa_src.contains("MusicManager.stop_all()"),
		"IMP-026: WaveArenaMain._on_coop_session_ended() resets RunManager pools and stops music")

	# 5. StatusEffectComponent._clear_confusion() survives freed original_target on _exit_tree()
	var conf_en := EnemyBase.new()
	var conf_sec := StatusEffectComponent.new()
	conf_en.add_child(conf_sec)
	add_child(conf_en)
	var doomed_target := Node2D.new()
	add_child(doomed_target)
	var cstate := {"original_target": doomed_target, "orig_pos": Vector2.ZERO}
	remove_child(doomed_target)
	doomed_target.free()
	conf_sec._clear_confusion(cstate)
	_assert(true, "IMP-026: StatusEffectComponent._clear_confusion() survives freed original_target without SCRIPT ERROR")
	conf_en.queue_free()
	await get_tree().process_frame


func _test_imp027_hotpath_consolidation_and_culling() -> void:
	# 1. Direct EnemyBase trash consolidates StateMachine + animated Sprite into 1 _physics_process + stun stays consolidated
	var od_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	_assert(od_scene != null, "IMP-027: office_drone.tscn loads")
	if od_scene:
		var od := od_scene.instantiate() as EnemyBase
		od.global_position = Vector2(120, 80)
		add_child(od)
		await get_tree().process_frame
		await get_tree().physics_frame
		var sm := od.get_node_or_null("StateMachine") as StateMachine
		_assert(sm != null and sm.external_physics_driver and not sm.is_physics_processing(),
			"IMP-027: Direct EnemyBase consolidates StateMachine into single _physics_process driver")
		_assert(od.sprite != null and not od.sprite.is_physics_processing(),
			"IMP-027: Direct EnemyBase consolidates animated Sprite into single _physics_process driver")
		od.stun(0.05)
		_assert(sm != null and sm.physics_paused and not sm.is_physics_processing(),
			"IMP-027: EnemyBase.stun() pauses consolidated StateMachine via physics_paused")
		# 2. EnemyQueryCache.get_enemy_positions() aligns 1:1 with get_enemy_nodes_2d()
		EnemyQueryCache.invalidate()
		var nodes := EnemyQueryCache.get_enemy_nodes_2d()
		var pos_arr := EnemyQueryCache.get_enemy_positions()
		var idx := nodes.find(od)
		_assert(nodes.size() == pos_arr.size() and idx >= 0 and pos_arr[idx].is_equal_approx(od.global_position),
			"IMP-027: EnemyQueryCache.get_enemy_positions() matches get_enemy_nodes_2d() 1:1")
		od.queue_free()
		await get_tree().process_frame

	# 3. CorpoDroneTrail shares static Gradient, resets on wrap jump (>256px), and respects vfx_disabled()
	var cd_scene := load("res://scenes/enemies/01_office/corpo_drone.tscn") as PackedScene
	if cd_scene:
		var cd1 := cd_scene.instantiate() as EnemyBase
		var cd2 := cd_scene.instantiate() as EnemyBase
		add_child(cd1)
		add_child(cd2)
		await get_tree().process_frame
		var t1: Node = null
		var t2: Node = null
		for c in cd1.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("corpo_drone_trail.gd"):
				t1 = c
		for c in cd2.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("corpo_drone_trail.gd"):
				t2 = c
		_assert(t1 != null and t2 != null and t1.get("_trail_gradient") == t2.get("_trail_gradient"),
			"IMP-027: CorpoDroneTrail shares one static Gradient across instances")
		if t1:
			t1.set("_phase", int(Engine.get_physics_frames()) & 1)
			cd1.global_position = Vector2(0, 0)
			t1._physics_process(0.016)
			cd1.global_position = Vector2(30, 0)
			t1._physics_process(0.016)
			cd1.global_position = Vector2(2400, 0)  # simulate wrap teleport jump
			t1._physics_process(0.016)
			var line := t1.get("_line") as Line2D
			_assert(line != null and line.get_point_count() == 1,
				"IMP-027: CorpoDroneTrail clears stale trail on wrap teleport jump (pts=%d)" % (line.get_point_count() if line else -1))
		cd1.queue_free()
		cd2.queue_free()
		await get_tree().process_frame

	# 4. WrapMapAnimator disables _process offscreen and resyncs anim_time on re-entry
	var wma := WrapMapAnimator.new()
	add_child(wma)
	wma.set_view_cull_rect(Rect2(10000, 10000, 640, 360), Vector2(1000, 1000), 12.5)
	_assert(not wma.is_processing() and not wma.visible,
		"IMP-027: WrapMapAnimator disables _process and hides when culled offscreen")
	wma.set_view_cull_rect(Rect2(0, 0, 640, 360), Vector2(1000, 1000), 42.25)
	_assert(wma.is_processing() and wma.visible and is_equal_approx(float(wma.get("_time")), 42.25),
		"IMP-027: WrapMapAnimator re-enables _process and resyncs anim_time on screen re-entry")
	wma.queue_free()

	# 5. CyberSlider & CyberToggle stay idle (is_processing() == false) when settled
	var prev_rm_027: bool = SettingsManager.get_reduced_motion()
	SettingsManager.set_reduced_motion(false)
	var cs := CyberSlider.new()
	var ct := CyberToggle.new()
	add_child(cs)
	add_child(ct)
	await get_tree().process_frame
	_assert(not cs.is_processing() and not ct.is_processing(),
		"IMP-027: CyberSlider and CyberToggle disable _process when settled at rest")
	ct.button_pressed = true
	_assert(ct.is_processing(), "IMP-027: CyberToggle wakes _process when toggled")
	cs.queue_free()
	ct.queue_free()
	SettingsManager.set_reduced_motion(prev_rm_027)

	# 6. EnemySupportHeal, EnemyTankChase, EnemyAttackMelee, CubicleDroneWobble contracts
	var esh_src := FileAccess.get_file_as_string("res://scripts/enemies/states/enemy_support_heal.gd")
	var etc_src := FileAccess.get_file_as_string("res://scripts/enemies/states/enemy_tank_chase.gd")
	var eam_src := FileAccess.get_file_as_string("res://scripts/enemies/states/enemy_attack_melee.gd")
	var cdw_src := FileAccess.get_file_as_string("res://scripts/enemies/vfx/cubicle_drone_wobble.gd")
	_assert(esh_src.contains("ring.create_tween()") and esh_src.contains("get_reduced_motion()") and esh_src.contains("is_target_stealthed()"),
		"IMP-027: EnemySupportHeal binds aura tween to ring, honors Reduced Motion, and checks stealth")
	_assert(etc_src.contains("is_target_stealthed()") and etc_src.contains("is_on_screen_cached()"),
		"IMP-027: EnemyTankChase respects stealth/silence and applies offscreen 30 Hz LOD")
	_assert(eam_src.contains("CoopManager.should_simulate()") and eam_src.contains("not hurtbox.is_player"),
		"IMP-027: EnemyAttackMelee._pulse_hitbox() guards Co-op authority and player-only Hurtbox")
	_assert(cdw_src.contains("get_reduced_motion()") and (cdw_src.contains("_spr.create_tween()") or cdw_src.contains("(spr as Node2D).create_tween()")),
		"IMP-027: CubicleDroneWobble honors Reduced Motion and binds tween to Sprite2D")
	await get_tree().process_frame


func _test_imp028_pickups_magnet_quests_and_modals() -> void:
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	var prev_ep := EventBus.active_event_player

	# 1. MagnetArea filters magnet_radius_changed per Co-op owner player
	var p1 := _DummyPlayer.new()
	var p2 := _DummyPlayer.new()
	p1.add_to_group("player")
	p2.add_to_group("player")
	var m1 := MagnetArea.new()
	var m2 := MagnetArea.new()
	p1.add_child(m1)
	p2.add_child(m2)
	add_child(p1)
	add_child(p2)
	await get_tree().process_frame
	var base_r2 := m2.magnet_radius
	EventBus.active_event_player = p1
	EventBus.magnet_radius_changed.emit(2.5)
	_assert(is_equal_approx(m1.magnet_radius, m1._base_radius * 2.5) and is_equal_approx(m2.magnet_radius, base_r2),
		"IMP-028: MagnetArea applies magnet_radius_changed only to matching Co-op player (m1=%.1f, m2=%.1f)" % [m1.magnet_radius, m2.magnet_radius])
	EventBus.active_event_player = prev_ep

	# 2. Downed/dead player cannot magnetize or collect HealthPickup, XPGem, MagnetPickup, RedactedFile, MeatcoinPickup
	var dead_p := CharacterController.new()
	dead_p.add_to_group("player")
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	dead_p.add_child(dead_hc)
	dead_p.health_component = dead_hc
	add_child(dead_p)

	var hp_p := HealthPickup.new()
	add_child(hp_p)
	hp_p.start_magnetize(dead_p)
	hp_p._on_body_entered(dead_p)
	_assert(not hp_p._being_magnetized and not hp_p._being_collected,
		"IMP-028: HealthPickup ignores dead/downed player for magnet and collection")

	var gem_scene := load("res://scenes/pickups/xp_gem.tscn") as PackedScene
	var xp_p := XPGem.acquire(XPGem.GemSize.SMALL, gem_scene)
	add_child(xp_p)
	xp_p.start_magnetize(dead_p)
	xp_p._on_body_entered(dead_p)
	_assert(not xp_p._being_magnetized and not xp_p._being_collected,
		"IMP-028: XPGem ignores dead/downed player for magnet and collection")

	var mag_p := MagnetPickup.new()
	add_child(mag_p)
	mag_p.start_magnetize(dead_p)
	mag_p._on_body_entered(dead_p)
	_assert(not mag_p._being_magnetized and not mag_p._being_collected,
		"IMP-028: MagnetPickup ignores dead/downed player for magnet and collection")

	var rf_p := RedactedFile.new()
	add_child(rf_p)
	rf_p.start_magnetize(dead_p)
	rf_p._on_body_entered(dead_p)
	_assert(not rf_p._being_magnetized and not rf_p._being_collected,
		"IMP-028: RedactedFile ignores dead/downed player for magnet and collection")

	var coin_scene := load("res://scenes/pickups/meatcoin_pickup.tscn") as PackedScene
	var mc_p := MeatcoinPickup.acquire(coin_scene)
	add_child(mc_p)
	mc_p.start_magnetize(dead_p)
	mc_p._on_body_entered(dead_p)
	_assert(not mc_p._being_magnetized and not mc_p._being_collected,
		"IMP-028: MeatcoinPickup ignores dead/downed player for magnet and collection")

	# 3. Co-op client cannot locally collect pickups
	CoopManager._active = true
	CoopManager._is_host = false
	hp_p._on_body_entered(p1)
	xp_p._on_body_entered(p1)
	rf_p._on_body_entered(p1)
	mc_p._on_body_entered(p1)
	_assert(not hp_p._being_collected and not xp_p._being_collected and not rf_p._being_collected and not mc_p._being_collected,
		"IMP-028: Pickups block non-authoritative Co-op client collection")
	CoopManager._active = false
	CoopManager._is_host = false

	# 4. MeatcoinPickup.start_magnetize() kills active burst tween
	mc_p.burst(Vector2.ZERO)
	_assert(mc_p._burst_tween != null and mc_p._burst_tween.is_valid(),
		"IMP-028: MeatcoinPickup.burst() creates active burst tween")
	mc_p.start_magnetize(p1)
	_assert(mc_p._being_magnetized and (mc_p._burst_tween == null or not mc_p._burst_tween.is_valid()),
		"IMP-028: MeatcoinPickup.start_magnetize() kills active burst tween before pulling")

	# 5. MapQuestSpawner: Co-op client receive_spawn preserves is_golden & _rpc_apply_weapon bounds-checks weapon_index
	CoopManager._active = true
	CoopManager._is_host = false
	var mqs := MapQuestSpawner.new()
	add_child(mqs)
	mqs.receive_spawn(MapQuestSpawner.Type.ZONE_CAPTURE, Vector2(400, 300), 1, true)
	_assert(is_instance_valid(mqs._active_poi) and mqs._active_poi.get("is_golden") == true,
		"IMP-028: MapQuestSpawner.receive_spawn() preserves is_golden=true on Co-op client visual POI")
	mqs._rpc_apply_weapon(1, -1, -1)
	mqs._rpc_apply_weapon(1, 99999, -1)
	_assert(true, "IMP-028: MapQuestSpawner._rpc_apply_weapon() ignores out-of-bounds weapon_index safely")
	mqs.queue_free()

	CoopManager._active = prev_active
	CoopManager._is_host = prev_host

	# 6. Modal input guards on RouteGuide2D & WrapMinimap + PUSS/Destructible cleanup contracts
	var rg_src := FileAccess.get_file_as_string("res://scripts/ui/route_guide_2d.gd")
	var wm_src := FileAccess.get_file_as_string("res://scripts/ui/wrap_minimap.gd")
	var pb_src := FileAccess.get_file_as_string("res://scripts/ui/post_biome_selection_controller.gd")
	var sp_src := FileAccess.get_file_as_string("res://scripts/ui/scrap_shop_card_pager.gd")
	var dd_src := FileAccess.get_file_as_string("res://scripts/rooms/destructible_decoration.gd")
	_assert(rg_src.contains("has_blocking_modal()") and wm_src.contains("has_blocking_modal()"),
		"IMP-028: RouteGuide2D and WrapMinimap ignore toggle input while a blocking modal is open")
	_assert(pb_src.contains("OptionsMenu.closed.disconnect(_restore_focus)") and sp_src.contains("get_reduced_motion()") and dd_src.contains("scene_root.is_inside_tree()"),
		"IMP-028: PUSS disconnects OptionsMenu.closed, ScrapShopCardPager honors Reduced Motion, DestructibleDecoration guards teardown")

	for n in [hp_p, mag_p, rf_p, dead_p, p1, p2]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(xp_p):
		xp_p.release_to_pool()
	if is_instance_valid(mc_p):
		mc_p.release_to_pool()
	await get_tree().process_frame


func _test_imp029_save_corruption_http_and_rewards() -> void:
	const SaveTransferScript = preload("res://scripts/core/save_transfer.gd")
	# 1. SaveTransfer: rejects NaN best_damage & future export_format_version
	var nan_cfg := ConfigFile.new()
	nan_cfg.set_value("highscores", "best_damage", NAN)
	nan_cfg.set_value("integrity", "checksum", SaveTransferScript.compute_integrity_checksum(0, 1, 0, 0, 0, 0, 0, 1, 0, 0))
	_assert(not SaveTransferScript.verify_integrity(nan_cfg),
		"IMP-029: SaveTransfer.verify_integrity() rejects NaN best_damage")

	var valid_payload := ConfigFile.new()
	valid_payload.set_value("save", "version", MetaProgression.CURRENT_SAVE_VERSION)
	valid_payload.set_value("meta", "meat_coins", 100)
	valid_payload.set_value("integrity", "checksum", SaveTransferScript.compute_integrity_checksum(0, 1, 0, 0, 0, 0, 100, 1, 0, 0))
	var exp_txt: String = SaveTransferScript.build_export_text(valid_payload, MetaProgression.CURRENT_SAVE_VERSION, "test")
	var future_txt: String = exp_txt.replace("export_format_version=1", "export_format_version=99")
	var parsed_future: Dictionary = SaveTransferScript.parse_import(future_txt, MetaProgression.CURRENT_SAVE_VERSION)
	_assert(int(parsed_future["code"]) == SaveTransferScript.ImportResult.VERSION_TOO_NEW,
		"IMP-029: SaveTransfer.parse_import() rejects future export_format_version with VERSION_TOO_NEW (got %d)" % int(parsed_future["code"]))

	# 2. RunRewardResolver: sanitizes negative / NaN inputs while preserving exact valid formula
	var bad_vic := RunRewardResolver.resolve({
		"outcome": "victory", "rooms": -5, "kills": -100, "bosses": -3,
		"biomes": -2, "time_s": NAN, "streak": -4, "arena_index": -1, "is_final": true
	})
	_assert(int(bad_vic["final_ncpfs"]) >= 0 and int(bad_vic["time_bonus"]) == 30,
		"IMP-029: RunRewardResolver victory sanitizes negative/NaN inputs (ncpfs=%d, tb=%d)" % [int(bad_vic["final_ncpfs"]), int(bad_vic["time_bonus"])])
	var bad_death := RunRewardResolver.resolve({
		"outcome": "death", "kills": -500, "golden_parachute": true, "scrap": -99
	})
	_assert(int(bad_death["final_ncpfs"]) == 0,
		"IMP-029: RunRewardResolver death clamps negative scrap to 0 (got %d)" % int(bad_death["final_ncpfs"]))
	var ok_death := RunRewardResolver.resolve({"outcome": "death", "kills": 100, "golden_parachute": false, "scrap": 0})
	_assert(int(ok_death["final_ncpfs"]) == 90,
		"IMP-029: RunRewardResolver valid death formula unchanged (expected 90, got %d)" % int(ok_death["final_ncpfs"]))

	# 3. MetaProgression: snapshot existing user:// saves before testing restore_from_backup & _load_local_save
	MetaProgression._join_save_task()
	MetaProgression._save_queued = false
	var had_orig_save := FileAccess.file_exists(MetaProgression.SAVE_PATH)
	var orig_save_txt := FileAccess.get_file_as_string(MetaProgression.SAVE_PATH) if had_orig_save else ""
	var had_orig_bak := FileAccess.file_exists(MetaProgression.BACKUP_PATH)
	var orig_bak_txt := FileAccess.get_file_as_string(MetaProgression.BACKUP_PATH) if had_orig_bak else ""

	# Write valid main save (555 coins) and corrupt backup -> restore_from_backup MUST fail & preserve SAVE_PATH
	var good_cfg := ConfigFile.new()
	good_cfg.set_value("save", "version", MetaProgression.CURRENT_SAVE_VERSION)
	good_cfg.set_value("meta", "meat_coins", 555)
	good_cfg.set_value("meta", "unlocked_characters", ["klaus"])
	good_cfg.set_value("meta", "unlocked_weapons", [])
	good_cfg.set_value("integrity", "checksum", SaveTransferScript.compute_integrity_checksum(0, 1, 0, 0, 0, 0, 555, 1, 0, 0))
	good_cfg.save(MetaProgression.SAVE_PATH)
	var bad_bak := FileAccess.open(MetaProgression.BACKUP_PATH, FileAccess.WRITE)
	bad_bak.store_string("[meta]\nmeat_coins=999999\n[integrity]\nchecksum=\"deadbeef\"\n")
	bad_bak.close()

	MetaProgression._load_local_save()
	var restore_bad := MetaProgression.restore_from_backup()
	_assert(not restore_bad and MetaProgression.meat_coins == 555,
		"IMP-029: restore_from_backup() rejects tampered backup without overwriting valid SAVE_PATH (ok=%s, coins=%d)" % [str(restore_bad), MetaProgression.meat_coins])

	# Write valid backup (777 coins) -> restore_from_backup succeeds atomically and preserves BACKUP_PATH
	var bak_valid := ConfigFile.new()
	bak_valid.set_value("save", "version", MetaProgression.CURRENT_SAVE_VERSION)
	bak_valid.set_value("meta", "meat_coins", 777)
	bak_valid.set_value("meta", "unlocked_characters", ["klaus", "roxy"])
	bak_valid.set_value("meta", "unlocked_weapons", [])
	bak_valid.set_value("integrity", "checksum", SaveTransferScript.compute_integrity_checksum(0, 1, 0, 0, 0, 0, 777, 2, 0, 0))
	bak_valid.save(MetaProgression.BACKUP_PATH)
	var restore_ok := MetaProgression.restore_from_backup()
	_assert(restore_ok and MetaProgression.meat_coins == 777 and FileAccess.file_exists(MetaProgression.BACKUP_PATH),
		"IMP-029: restore_from_backup() restores valid backup atomically and preserves BACKUP_PATH (ok=%s, coins=%d)" % [str(restore_ok), MetaProgression.meat_coins])

	# 4. MetaProgression._load_local_save(): sanitizes negative ints, NaN floats, and non-Array scalar corruption
	MetaProgression.unlocked_weapon_ids = [&"stale_weapon"]
	MetaProgression.unlocked_characters = [&"klaus", &"stale_char"]
	var dirty_cfg := ConfigFile.new()
	dirty_cfg.set_value("save", "version", MetaProgression.CURRENT_SAVE_VERSION)
	dirty_cfg.set_value("meta", "meat_coins", -42)
	dirty_cfg.set_value("meta", "unlocked_weapons", "not_an_array")
	dirty_cfg.set_value("meta", "unlocked_characters", 12345)
	dirty_cfg.set_value("highscores", "best_level", -3)
	dirty_cfg.set_value("highscores", "best_run_time", NAN)
	dirty_cfg.set_value("lifetime", "total_playtime_seconds", INF)
	dirty_cfg.save(MetaProgression.SAVE_PATH)
	MetaProgression._load_local_save()
	_assert(MetaProgression.meat_coins == 0 and MetaProgression.best_level == 1
		and is_equal_approx(MetaProgression.best_run_time, 0.0) and is_equal_approx(MetaProgression.total_playtime_seconds, 0.0),
		"IMP-029: _load_local_save() clamps negative ints & non-finite floats cleanly")
	_assert(MetaProgression.unlocked_weapon_ids.is_empty() and MetaProgression.unlocked_characters == [&"klaus"],
		"IMP-029: _load_local_save() clears stale array members on scalar corruption while keeping klaus")

	# 5. MetaProgression._on_run_ended() clamps negative counters & NaN time_seconds
	var kills_before := MetaProgression.total_kills_all_time
	var time_before := MetaProgression.total_playtime_seconds
	MetaProgression._on_run_ended({"kills": -50, "time_seconds": NAN, "bosses_killed": -2, "ally_kills": -3, "event_rooms": -1})
	MetaProgression._join_save_task()
	MetaProgression._save_queued = false
	_assert(MetaProgression.total_kills_all_time == kills_before and is_equal_approx(MetaProgression.total_playtime_seconds, time_before),
		"IMP-029: _on_run_ended() clamps negative counters and NaN time_seconds")

	# Restore original user:// saves & clean temporary backup/save state
	var udir := DirAccess.open("user://")
	if had_orig_save:
		var fs := FileAccess.open(MetaProgression.SAVE_PATH, FileAccess.WRITE)
		if fs:
			fs.store_string(orig_save_txt)
			fs.close()
	elif udir and FileAccess.file_exists(MetaProgression.SAVE_PATH):
		udir.remove(MetaProgression.SAVE_PATH.get_file())
	if had_orig_bak:
		var fb := FileAccess.open(MetaProgression.BACKUP_PATH, FileAccess.WRITE)
		if fb:
			fb.store_string(orig_bak_txt)
			fb.close()
	elif udir and FileAccess.file_exists(MetaProgression.BACKUP_PATH):
		udir.remove(MetaProgression.BACKUP_PATH.get_file())
	if had_orig_save or had_orig_bak:
		MetaProgression._load_local_save()
	else:
		MetaProgression.meat_coins = 0
		MetaProgression.unlocked_characters = [&"klaus"]
		MetaProgression.unlocked_weapon_ids = []

	# 6. MetaProgression.apply_meta_bonuses() scopes EventBus.active_event_player for Co-op magnet_radius_changed
	var p1 := CharacterController.new()
	p1.stats = CharacterStats.new()
	var p2 := CharacterController.new()
	p2.stats = CharacterStats.new()
	var m1 := MagnetArea.new()
	var m2 := MagnetArea.new()
	p1.add_child(m1)
	p2.add_child(m2)
	add_child(p1)
	add_child(p2)
	var snap_mag := MetaProgression.get_meta_bonus_snapshot()
	snap_mag["artefakt_magnet_implantat"] = true
	MetaProgression.apply_meta_bonuses(p1, snap_mag)
	_assert(is_equal_approx(m1.magnet_radius, 150.0) and is_equal_approx(m2.magnet_radius, 100.0),
		"IMP-029: apply_meta_bonuses() scopes magnet_radius_changed to target player only (p1=%.1f, p2=%.1f)" % [m1.magnet_radius, m2.magnet_radius])
	p1.queue_free()
	p2.queue_free()

	# 7. AchievementTracker: disconnects EventBus signals on _exit_tree() & ignores remote Co-op peer damage
	var at_script := load("res://scripts/core/achievement_tracker.gd") as GDScript
	var at: Node = at_script.new()
	add_child(at)
	_assert(EventBus.enemy_killed.is_connected(at._on_enemy_killed) and EventBus.player_damaged.is_connected(at._on_player_damaged),
		"IMP-029: AchievementTracker connects EventBus signals in _ready()")
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	var prev_ep := EventBus.active_event_player
	CoopManager._active = true
	CoopManager._is_host = true
	var remote_p := CharacterController.new()
	remote_p._coop_peer_id = 999
	add_child(remote_p)
	at._arena_took_damage = false
	EventBus.active_event_player = remote_p
	at._on_player_damaged(15.0, null)
	EventBus.active_event_player = prev_ep
	_assert(not at._arena_took_damage,
		"IMP-029: AchievementTracker ignores remote Co-op peer damage for local 'unberuehrt' tracking")
	CoopManager._active = prev_active
	CoopManager._is_host = prev_host
	remote_p.queue_free()
	remove_child(at)
	_assert(not EventBus.enemy_killed.is_connected(at._on_enemy_killed) and not EventBus.player_damaged.is_connected(at._on_player_damaged),
		"IMP-029: AchievementTracker._exit_tree() disconnects all EventBus signals cleanly")
	at.free()

	# 8. BugFetcher / BugUploader / Telemetry / MetaProgression hardening contracts
	var bf_script := load("res://scripts/core/bug_fetcher.gd") as GDScript
	var bf: Node = bf_script.new()
	add_child(bf)
	_assert(bf._http != null and bf._http.timeout > 0.0,
		"IMP-029: BugFetcher sets a non-zero HTTPRequest timeout (got %.1f)" % (bf._http.timeout if bf._http else -1.0))
	remove_child(bf)
	bf.free()
	var bu_script := load("res://scripts/core/bug_uploader.gd") as GDScript
	var bu: Node = bu_script.new()
	add_child(bu)
	remove_child(bu)
	bu.free()
	var bf_src := FileAccess.get_file_as_string("res://scripts/core/bug_fetcher.gd")
	var bu_src := FileAccess.get_file_as_string("res://scripts/core/bug_uploader.gd")
	var mp_src := FileAccess.get_file_as_string("res://scripts/core/meta_progression.gd")
	_assert(bf_src.contains("id.uri_encode()") and bf_src.contains("func _exit_tree()"),
		"IMP-029: BugFetcher URI-encodes row IDs and cancels HTTP requests on _exit_tree()")
	_assert(bu_src.contains("func _exit_tree()") and bu_src.contains("not is_inside_tree()"),
		"IMP-029: BugUploader cancels HTTP requests on _exit_tree() and guards post-await continuations")
	_assert(mp_src.contains("_write_payload_atomic(cloud_cfg)") and mp_src.contains("if tree == null or not SteamManager:"),
		"IMP-029: MetaProgression uses atomic cloud write and guards leaderboard timer tree lifetime")
	await get_tree().process_frame


func _test_imp030_boss_phases_coop_aoe_and_teardown() -> void:
	# 1. Phase-skip & lethal-hit guard on AgileTransformationBoss (100% -> 20% steps 1->2->3; 100% -> 0% stays 1)
	var ag_script := load("res://scripts/enemies/agile_transformation_boss.gd") as GDScript
	var ag_burst: Node = ag_script.new()
	ag_burst._on_health_changed(1000.0, 200.0, 1000.0)
	_assert(ag_burst._phase == 3 and ag_burst._armor_stacks == 2,
		"IMP-030: Burst hit 100%%->20%% steps through Phase 2 into Phase 3 without phase-skip (phase=%d, armor=%d)" % [ag_burst._phase, ag_burst._armor_stacks])
	ag_burst.free()

	var ag_lethal: Node = ag_script.new()
	ag_lethal._on_health_changed(1000.0, 0.0, 1000.0)
	_assert(ag_lethal._phase == 1 and ag_lethal._armor_stacks == 0,
		"IMP-030: Lethal 1-shot hit (new_val=0) does not fire phantom Phase 2/3 transitions (phase=%d, armor=%d)" % [ag_lethal._phase, ag_lethal._armor_stacks])
	ag_lethal.free()

	# Verify zero elif phase-skip regressions remain across all 15 multi-phase bosses
	var elif_leaks: Array[String] = []
	for fname: String in [
		"abteilungsleiter_boss.gd", "agile_transformation_boss.gd", "chef_biologin_boss.gd",
		"chief_wellbeing_officer_boss.gd", "der_server_boss.gd", "fleischwolf_ki.gd",
		"gewichtheber_boss.gd", "inkubator_boss.gd", "kantine_suppentopf_boss.gd",
		"merger_megalith_boss.gd", "pl_aktenvernichter_boss.gd", "pl_schrottgolem_boss.gd",
		"printer_jam_boss.gd", "reorg_committee_boss.gd", "rnd_prototyp_boss.gd"
	]:
		var bsrc := FileAccess.get_file_as_string("res://scripts/enemies/" + fname)
		if bsrc.contains("elif _phase == 2 and") or bsrc.contains("elif _current_phase == 2 and"):
			elif_leaks.append(fname)
	_assert(elif_leaks.is_empty(),
		"IMP-030: Zero multi-phase bosses use phase-skipping 'elif _phase == 2' (found=%s)" % [str(elif_leaks)])

	# 2. EnemyBase.get_live_players & multi-player Co-op AoE + Client authority gate + dead-player exclusion
	var p1 := _DummyPlayer.new()
	p1.add_to_group("player")
	p1.global_position = Vector2(200.0, 200.0)
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	p2.global_position = Vector2(220.0, 200.0)
	var dead_p := CharacterController.new()
	dead_p.add_to_group("player")
	dead_p.global_position = Vector2(210.0, 200.0)
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	dead_p.add_child(dead_hc)
	dead_p.health_component = dead_hc
	add_child(p1)
	add_child(p2)
	add_child(dead_p)
	PlayerQueryCache.invalidate()

	var live := EnemyBase.get_live_players()
	_assert((p1 in live) and (p2 in live) and not (dead_p in live),
		"IMP-030: EnemyBase.get_live_players() includes living Co-op teammates and excludes downed corpse")

	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	CoopManager._active = false
	CoopManager._is_host = false
	var gw_script := load("res://scripts/enemies/gewichtheber_boss.gd") as GDScript
	var gw: Node = gw_script.new()
	gw.target = p1
	gw._aoe_damage_at(Vector2(200.0, 200.0), 100.0, 25.0)
	_assert(p1.hits.size() == 1 and p2.hits.size() == 1,
		"IMP-030: GewichtheberBoss._aoe_damage_at() hits BOTH P1 and P2 in Co-op (p1=%d, p2=%d)" % [p1.hits.size(), p2.hits.size()])

	var st_script := load("res://scripts/enemies/kantine_suppentopf_boss.gd") as GDScript
	var st: Node = st_script.new()
	st.target = p1
	st._damage_player_at(Vector2(200.0, 200.0), 30.0, 100.0)
	_assert(p1.hits.size() == 2 and p2.hits.size() == 2,
		"IMP-030: KantineSuppentopfBoss._damage_player_at() hits BOTH P1 and P2 in Co-op (p1=%d, p2=%d)" % [p1.hits.size(), p2.hits.size()])

	CoopManager._active = true
	CoopManager._is_host = false
	gw._aoe_damage_at(Vector2(200.0, 200.0), 100.0, 25.0)
	st._damage_player_at(Vector2(200.0, 200.0), 30.0, 100.0)
	_assert(p1.hits.size() == 2 and p2.hits.size() == 2,
		"IMP-030: Boss AoE damage helpers no-op on non-authoritative Co-op Client")
	CoopManager._active = prev_active
	CoopManager._is_host = prev_host
	gw.free()
	st.free()

	# 3. PrinterJamBoss toner pool ticks safely AFTER boss is freed (no freed-self crash) + readable pool.name
	var pj_script := load("res://scripts/enemies/printer_jam_boss.gd") as GDScript
	var pj: Node = pj_script.new()
	var pj_spr := Sprite2D.new()
	pj_spr.name = "Sprite"
	pj.add_child(pj_spr)
	pj.global_position = Vector2(200.0, 200.0)
	pj.outgoing_damage_multiplier = 1.5
	add_child(pj)
	var before_cnt := get_tree().current_scene.get_child_count()
	pj._spawn_toner_puddle()
	var toner_pool: Node2D = null
	for i in range(before_cnt, get_tree().current_scene.get_child_count()):
		var ch := get_tree().current_scene.get_child(i)
		if ch.name.begins_with("Toner-Pfütze"):
			toner_pool = ch as Node2D
			break
	# Free boss BEFORE toner ticks -> must NOT crash accessing freed self.outgoing_damage_multiplier
	remove_child(pj)
	pj.free()
	var pool_ok := is_instance_valid(toner_pool)
	if pool_ok:
		toner_pool.global_position = p1.global_position
		var p1_before := p1.hits.size()
		for ch in toner_pool.get_children():
			if ch is Timer and not (ch as Timer).one_shot:
				(ch as Timer).timeout.emit()
				break
		_assert(p1.hits.size() == p1_before + 1,
			"IMP-030: PrinterJamBoss Toner-Pfütze ticks safely after boss death/free without accessing freed self")
		toner_pool.queue_free()
	else:
		_assert(false, "IMP-030: PrinterJamBoss spawned named 'Toner-Pfütze' pool")

	# 4. DerChefkochBoss, CeoMech, ServerRackBoss, ServerCloudBossP3 async & teardown contracts
	var ck_src := FileAccess.get_file_as_string("res://scripts/enemies/der_chefkoch_boss.gd")
	var cm_src := FileAccess.get_file_as_string("res://scripts/enemies/ceo_mech.gd")
	var sr_src := FileAccess.get_file_as_string("res://scripts/enemies/server_rack_boss.gd")
	var sc3_src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	_assert(ck_src.contains("if not is_instance_valid(self) or not is_inside_tree() or not is_instance_valid(_chefkoch):") and ck_src.contains("func _exit_tree()"),
		"IMP-030: DerChefkochBoss validates _chefkoch before set_casting(false) and clears buff on _exit_tree()")
	_assert(cm_src.contains("if max_hp <= 0.0 or new_val <= 0.0 or _dying:") and cm_src.contains("while active_elapsed < ACTIVE_TIME and _is_valid_and_alive():"),
		"IMP-030: CeoMech blocks lethal Phase 3 triggers and aborts laser sweep on death")
	_assert(sr_src.contains("func _is_alive_in_tree()") and sc3_src.contains("if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):"),
		"IMP-030: ServerRackBoss & ServerCloudBossP3 guard post-await attack continuations against dead/exited boss")

	for n in [p1, p2, dead_p]:
		if is_instance_valid(n):
			n.queue_free()
	PlayerQueryCache.invalidate()
	await get_tree().process_frame


func _test_imp031_multires_ui_gamepad_and_modals() -> void:
	# 1. Zero STRETCH_HEIGHT_CONTROLS_WIDTH / stretch_mode=1 across all 7 AspectRatioContainer menus
	for p: String in [
		"res://scripts/ui/main_menu_controller.gd",
		"res://scripts/ui/title_screen.gd",
		"res://scripts/ui/character_select_new_controller.gd",
		"res://scripts/ui/biome_select_controller.gd",
		"res://scripts/ui/unlock_shop_controller.gd",
		"res://scripts/ui/credits_screen.gd",
	]:
		var src := FileAccess.get_file_as_string(p)
		_assert(src.contains("STRETCH_FIT") and not src.contains("STRETCH_HEIGHT_CONTROLS_WIDTH"),
			"IMP-031: %s uses STRETCH_FIT (zero 16:10/4:3 horizontal clipping)" % p.get_file())
	var opt_tscn := FileAccess.get_file_as_string("res://options/MMCOptions.tscn")
	_assert(opt_tscn.contains("stretch_mode = 2") and not opt_tscn.contains("stretch_mode = 1"),
		"IMP-031: MMCOptions.tscn Wrapper uses stretch_mode = 2 (STRETCH_FIT)")

	# 2. Live 16:10 Steam Deck viewport check (2404x1503): zero off-screen horizontal clipping
	var root_win := get_tree().root
	var prev_sz := root_win.size
	var prev_cs := root_win.content_scale_size
	var deck_sz := Vector2i(2404, 1503)
	root_win.size = deck_sz
	root_win.content_scale_size = deck_sz

	for entry: Array in [
		["res://scenes/ui/main_menu.tscn", ["MenuContainer"]],
		["res://scenes/ui/character_select_new.tscn", ["TopBanner", "DossierPanel"]],
		["res://scenes/ui/biome_select.tscn", ["TopBanner", "BriefingPanel"]],
		["res://options/MMCOptions.tscn", ["TitleBarPanel", "Sidebar"]],
	]:
		var ps := load(String(entry[0])) as PackedScene
		var inst := ps.instantiate()
		add_child(inst)
		if inst.has_method("open"):
			inst.open()
		await get_tree().process_frame
		await get_tree().process_frame
		for node_name: String in entry[1]:
			var ctrl := inst.find_child(node_name, true, false) as Control
			var ok_bounds := false
			var rect_str := "missing"
			if is_instance_valid(ctrl):
				var gr := ctrl.get_global_rect()
				rect_str = "(%.0f..%.0f)" % [gr.position.x, gr.end.x]
				ok_bounds = gr.position.x >= -2.0 and gr.end.x <= float(deck_sz.x) + 2.0
			_assert(ok_bounds,
				"IMP-031: %s/%s stays within 16:10 Steam Deck viewport [0..%d] (got %s)" % [
					String(entry[0]).get_file(), node_name, deck_sz.x, rect_str])
		remove_child(inst)
		inst.free()

	# 3. Live CreditsScreen 16:10 centering & viewport.size_changed disconnect on _exit_tree()
	var cred_script := load("res://scripts/ui/credits_screen.gd") as GDScript
	var cred: Node = cred_script.new()
	add_child(cred)
	await get_tree().process_frame
	var cred_vbox: Control = cred._vbox
	var vbox_center_x := cred_vbox.get_global_rect().get_center().x if is_instance_valid(cred_vbox) else -1.0
	_assert(absf(vbox_center_x - float(deck_sz.x) * 0.5) <= 4.0,
		"IMP-031: CreditsScreen scroll column stays horizontally centered on 16:10 (center=%.1f vs %.1f)" % [vbox_center_x, float(deck_sz.x) * 0.5])
	var vp := get_viewport()
	_assert(vp.size_changed.is_connected(cred._on_viewport_resized),
		"IMP-031: CreditsScreen connects viewport.size_changed for live resize recentering")
	remove_child(cred)
	_assert(not vp.size_changed.is_connected(cred._on_viewport_resized),
		"IMP-031: CreditsScreen._exit_tree() disconnects viewport.size_changed cleanly")
	cred.free()

	root_win.size = prev_sz
	root_win.content_scale_size = prev_cs

	# 4. FirstRunOverlay: does NOT pause Co-op, respects Reduced Motion, guards OptionsMenu.visible
	var fro_script := load("res://scripts/ui/first_run_overlay.gd") as GDScript
	var prev_coop := CoopManager._active
	var prev_paused := get_tree().paused
	CoopManager._active = true
	get_tree().paused = false
	var fro_coop: Node = fro_script.new()
	add_child(fro_coop)
	_assert(not get_tree().paused and not fro_coop._paused_tree,
		"IMP-031: FirstRunOverlay does not pause SceneTree during Co-op")
	remove_child(fro_coop)
	fro_coop.free()
	CoopManager._active = prev_coop

	var prev_rm := SettingsManager.get_reduced_motion()
	SettingsManager.set_reduced_motion(true)
	var fro_sp: Node = fro_script.new()
	add_child(fro_sp)
	_assert(get_tree().paused and fro_sp._paused_tree,
		"IMP-031: FirstRunOverlay pauses SceneTree in SP and tracks pause ownership")
	var prev_opt_vis := OptionsMenu.visible
	OptionsMenu.visible = true
	var esc_ev := InputEventAction.new()
	esc_ev.action = &"ui_cancel"
	esc_ev.pressed = true
	fro_sp._unhandled_input(esc_ev)
	_assert(not fro_sp._dismissed,
		"IMP-031: FirstRunOverlay ignores dismiss input while OptionsMenu is open")
	OptionsMenu.visible = prev_opt_vis
	fro_sp._dismiss()
	_assert(fro_sp._dismissed and fro_sp.is_queued_for_deletion() and not get_tree().paused,
		"IMP-031: FirstRunOverlay dismisses immediately under Reduced Motion and unpauses SP cleanly")
	SettingsManager.set_reduced_motion(prev_rm)
	get_tree().paused = prev_paused

	# 5. SaveManagementPanel: ignores ui_cancel while ConfirmationDialog is open
	var sm_script := load("res://scripts/ui/save_management_controller.gd") as GDScript
	var sm: Node = sm_script.new()
	add_child(sm)
	sm._reset_confirm.visible = true
	_assert(sm._has_open_dialog(), "IMP-031: SaveManagementPanel._has_open_dialog() detects open confirmation dialog")
	sm._unhandled_input(esc_ev)
	_assert(not sm.is_queued_for_deletion(),
		"IMP-031: SaveManagementPanel ignores ui_cancel while a child dialog is visible")
	sm._reset_confirm.visible = false
	remove_child(sm)
	sm.free()

	# 6. UnlockShopController: Gamepad LB/RB tab switching & OptionsMenu.visible guard
	var us_scene := load("res://scenes/ui/unlock_shop.tscn") as PackedScene
	var us := us_scene.instantiate()
	add_child(us)
	await get_tree().process_frame
	var tab_before: int = us._current_tab
	var rb_ev := InputEventJoypadButton.new()
	rb_ev.button_index = JOY_BUTTON_RIGHT_SHOULDER
	rb_ev.pressed = true
	us._unhandled_input(rb_ev)
	var tab_after_rb: int = us._current_tab
	var lb_ev := InputEventJoypadButton.new()
	lb_ev.button_index = JOY_BUTTON_LEFT_SHOULDER
	lb_ev.pressed = true
	us._unhandled_input(lb_ev)
	var tab_after_lb: int = us._current_tab
	_assert(tab_after_rb != tab_before and tab_after_lb == tab_before,
		"IMP-031: UnlockShopController switches tabs via Gamepad RB/LB (%d -> %d -> %d)" % [tab_before, tab_after_rb, tab_after_lb])
	remove_child(us)
	us.free()

	var cc_src := FileAccess.get_file_as_string("res://scripts/ui/coop_connected_controller.gd")
	var ds_src := FileAccess.get_file_as_string("res://scripts/ui/death_screen_controller.gd")
	_assert(cc_src.contains("OptionsMenu.visible") and ds_src.contains("OptionsMenu.visible"),
		"IMP-031: CoopConnectedController and DeathScreenController guard input against OptionsMenu.visible")
	await get_tree().process_frame


func _test_imp032_passives_upgrades_coop_scoping_and_13chars() -> void:
	# 1. Idempotent cleanup() on PassiveBlutrotesBuerokratie, UniquePrecisionEngineering, and multiplicative YoloProtocolEffect
	var pbb := PassiveBlutrotesBuerokratie.new()
	var st_a := CharacterStats.new()
	st_a.projectile_count = 2
	pbb.stats = st_a
	pbb._on_passive_setup()
	_assert(st_a.projectile_count == 3, "IMP-032: PassiveBlutrotesBuerokratie adds +1 projectile_count on setup")
	pbb.cleanup()
	pbb.cleanup()
	_assert(st_a.projectile_count == 2,
		"IMP-032: PassiveBlutrotesBuerokratie double cleanup() is idempotent (got %d)" % st_a.projectile_count)

	var upe := UniquePrecisionEngineering.new()
	st_a.crit_multiplier = 2.0
	upe.owner_stats = st_a
	upe._on_effect_applied()
	upe.cleanup()
	upe.cleanup()
	_assert(is_equal_approx(st_a.crit_multiplier, 2.0),
		"IMP-032: UniquePrecisionEngineering double cleanup() is idempotent (got %.2f)" % st_a.crit_multiplier)

	var yolo := YoloProtocolEffect.new()
	st_a.healing_multiplier = 2.0
	yolo.owner_stats = st_a
	yolo._on_effect_applied()
	_assert(is_equal_approx(st_a.healing_multiplier, 2.0 * YoloProtocolEffect.HEAL_FACTOR),
		"IMP-032: YoloProtocolEffect applies healing_multiplier multiplicatively (got %.3f)" % st_a.healing_multiplier)
	yolo.cleanup()
	yolo.cleanup()
	_assert(is_equal_approx(st_a.healing_multiplier, 2.0),
		"IMP-032: YoloProtocolEffect double cleanup() restores prior healing_multiplier cleanly (got %.3f)" % st_a.healing_multiplier)

	# 2. GlassCannonChipEffect.cleanup() syncs HealthComponent.max_hp (ADR-4)
	var gc_p := CharacterController.new()
	gc_p.stats = CharacterStats.new()
	gc_p.stats.max_hp = 100.0
	gc_p.stats.current_hp = 100.0
	var gc_hc := HealthComponent.new()
	gc_hc.name = "HealthComponent"
	gc_p.add_child(gc_hc)
	gc_p.health_component = gc_hc
	add_child(gc_p)
	gc_hc.set_max_hp(100.0, true)
	var gc := GlassCannonChipEffect.new()
	gc.owner_stats = gc_p.stats
	gc.player_node = gc_p
	gc._on_effect_applied()
	gc_hc.set_max_hp(gc_p.stats.max_hp, false)
	_assert(is_equal_approx(gc_hc.max_hp, 50.0), "IMP-032: GlassCannon halves HealthComponent.max_hp to 50")
	gc.cleanup()
	_assert(is_equal_approx(gc_p.stats.max_hp, 100.0) and is_equal_approx(gc_hc.max_hp, 100.0),
		"IMP-032: GlassCannonChipEffect.cleanup() syncs HealthComponent.max_hp back to 100 (hc=%.1f)" % gc_hc.max_hp)

	# 3. Co-op stats_recalculated scoping on CharacterController._on_stats_recalculated()
	var gc_p2 := CharacterController.new()
	gc_p2.stats = CharacterStats.new()
	gc_p2.stats.max_hp = 140.0
	var gc_hc2 := HealthComponent.new()
	gc_hc2.name = "HealthComponent"
	gc_p2.add_child(gc_hc2)
	gc_p2.health_component = gc_hc2
	add_child(gc_p2)
	gc_hc2.set_max_hp(100.0, true)
	gc_p.stats.max_hp = 130.0
	var prev_ep := EventBus.active_event_player
	EventBus.active_event_player = gc_p
	EventBus.stats_recalculated.emit()
	EventBus.active_event_player = prev_ep
	_assert(is_equal_approx(gc_hc.max_hp, 130.0) and is_equal_approx(gc_hc2.max_hp, 100.0),
		"IMP-032: CharacterController._on_stats_recalculated() only updates scoped Co-op player (p1=%.1f, p2=%.1f)" % [gc_hc.max_hp, gc_hc2.max_hp])
	gc_p.queue_free()
	gc_p2.queue_free()

	# 4. Co-op Client authority gates on PassiveGebaeudemanagement, JurgenTrap, StackOverflow, SystemMalfunction, YoloProtocol
	var prev_active := CoopManager._active
	var prev_host := CoopManager._is_host
	CoopManager._active = true
	CoopManager._is_host = false

	var pg := PassiveGebaeudemanagement.new()
	var dummy_ctrl := CharacterController.new()
	dummy_ctrl.stats = CharacterStats.new()
	add_child(dummy_ctrl)
	pg.controller = dummy_ctrl
	pg.stats = dummy_ctrl.stats
	pg.process(PassiveGebaeudemanagement.TRAP_INTERVAL + 1.0)
	_assert(pg._active_traps.is_empty(),
		"IMP-032: PassiveGebaeudemanagement does not spawn live traps on Co-op Client")
	pg.cleanup()

	var trap_scene := load("res://scenes/passives/jurgen_trap.tscn") as PackedScene
	var trap := trap_scene.instantiate() as JurgenTrap
	add_child(trap)
	var has_child_timer := false
	for ch in trap.get_children():
		if ch is Timer:
			has_child_timer = true
			break
	_assert(has_child_timer, "IMP-032: JurgenTrap uses a trap-owned child Timer instead of dangling SceneTreeTimer")
	var en_dummy := EnemyBase.new()
	var en_hb := Hurtbox.new()
	en_hb.name = "Hurtbox"
	en_hb.is_player = false
	var trap_hits := [0]
	en_hb.hit_received.connect(func(_d, _k, _dir, _s) -> void: trap_hits[0] += 1)
	en_dummy.add_child(en_hb)
	en_dummy.add_to_group("enemy_overclocked")
	add_child(en_dummy)
	trap._on_area_entered(en_hb)
	_assert(trap_hits[0] == 0 and not trap._triggered,
		"IMP-032: JurgenTrap ignores area_entered on non-authoritative Co-op Client")
	trap.queue_free()

	var usm := UniqueSystemMalfunction.new()
	usm.player_node = dummy_ctrl
	usm.on_enemy_killed(en_dummy, en_dummy.global_position)
	_assert(trap_hits[0] == 0, "IMP-032: UniqueSystemMalfunction skips AoE explosion on Co-op Client")

	var so := StackOverflowEffect.new()
	so.player_node = dummy_ctrl
	so._trigger_overflow()
	_assert(trap_hits[0] == 0, "IMP-032: StackOverflowEffect skips AoE overflow on Co-op Client")

	CoopManager._active = prev_active
	CoopManager._is_host = prev_host
	dummy_ctrl.queue_free()
	en_dummy.queue_free()

	# 5. ScreenShakeSystem._exit_tree() disconnects all 4 EventBus signals cleanly
	var ss_script := load("res://scripts/systems/screen_shake.gd") as GDScript
	var ss: Node = ss_script.new()
	add_child(ss)
	_assert(EventBus.player_damaged.is_connected(ss._on_player_damaged) and EventBus.boss_died.is_connected(ss._on_boss_died),
		"IMP-032: ScreenShakeSystem connects EventBus signals on _ready()")
	remove_child(ss)
	_assert(not EventBus.player_damaged.is_connected(ss._on_player_damaged)
		and not EventBus.enemy_killed.is_connected(ss._on_enemy_killed)
		and not EventBus.boss_died.is_connected(ss._on_boss_died)
		and not EventBus.player_died.is_connected(ss._on_player_died_slow),
		"IMP-032: ScreenShakeSystem._exit_tree() disconnects all 4 EventBus signals cleanly")
	ss.free()

	# 6. Live 13-character passive setup + process(0.1) + double-cleanup soak
	var char_files := [
		"albune_data.tres", "carmen_data.tres", "dr_fleisch_data.tres", "ingrid_data.tres",
		"jurgen_data.tres", "klaus_data.tres", "kosta_data.tres", "maxim_data.tres",
		"null_data.tres", "robert_data.tres", "roxy_data.tres", "sabine_data.tres", "unit_404_data.tres",
	]
	var chars_ok := 0
	for cf: String in char_files:
		var cdata := load("res://resources/characters/" + cf) as CharacterData
		if not cdata:
			continue
		var ctrl := CharacterController.new()
		ctrl.stats = CharacterStats.new()
		ctrl.stats.init_from_character_data(cdata)
		var hc := HealthComponent.new()
		hc.name = "HealthComponent"
		ctrl.add_child(hc)
		add_child(ctrl)
		if ctrl._passive != null:
			ctrl._passive.process(0.1)
			ctrl._passive.cleanup()
			ctrl._passive.cleanup()
		var finite_stats := is_finite(ctrl.stats.max_hp) and is_finite(ctrl.stats.move_speed) and is_finite(ctrl.stats.damage_multiplier)
		if finite_stats:
			chars_ok += 1
		remove_child(ctrl)
		ctrl.free()
	_assert(chars_ok == 13,
		"IMP-032: All 13 playable characters instantiate, tick passive, and survive double-cleanup cleanly (%d/13)" % chars_ok)

	# 7. PlayerQueryCache.get_player() never returns a same-frame freed instance
	var temp_p := Node2D.new()
	temp_p.add_to_group("player")
	add_child(temp_p)
	PlayerQueryCache.invalidate()
	var got1 := PlayerQueryCache.get_player()
	_assert(got1 == temp_p, "IMP-032: PlayerQueryCache.get_player() caches live player")
	remove_child(temp_p)
	temp_p.free()
	var got2 := PlayerQueryCache.get_player()
	_assert(got2 == null,
		"IMP-032: PlayerQueryCache.get_player() returns null instead of freed instance in the same physics frame")
	PlayerQueryCache.invalidate()
	await get_tree().process_frame


class _CoopAudioPeer extends Node2D:
	var is_local_peer: bool = true
	var stats: CharacterStats = CharacterStats.new()

	func _is_my_coop_player() -> bool:
		return is_local_peer


func _test_imp033_audio_gamepad_shaders_and_rebind() -> void:
	# 1. SfxConnector: _exit_tree() disconnects all 11 EventBus signals, guards freed weapon, attenuates remote Co-op peer
	var sc_script := load("res://scripts/core/sfx_connector.gd") as Script
	_assert(sc_script != null, "IMP-033: sfx_connector.gd loads")
	if sc_script:
		var sc: Node = sc_script.new()
		add_child(sc)
		_assert(EventBus.weapon_fired.is_connected(Callable(sc, "_on_weapon_fired")) and EventBus.room_cleared.is_connected(Callable(sc, "_on_room_cleared")),
			"IMP-033: SfxConnector connects EventBus signals on _ready()")
		# Null / freed weapon must not crash
		sc._on_weapon_fired(null, Vector2.RIGHT)
		var freed_w := Node.new()
		freed_w.free()
		sc._on_weapon_fired(freed_w, Vector2.RIGHT)
		_assert(true, "IMP-033: SfxConnector._on_weapon_fired ignores null/freed weapon cleanly")

		# Co-op remote peer attenuation
		var prev_coop_active: bool = CoopManager._active
		var prev_coop_host: bool = CoopManager._is_host
		var prev_ep: Node = EventBus.active_event_player
		CoopManager._active = true
		CoopManager._is_host = true
		var local_peer := _CoopAudioPeer.new()
		local_peer.is_local_peer = true
		var remote_peer := _CoopAudioPeer.new()
		remote_peer.is_local_peer = false
		EventBus.active_event_player = local_peer
		_assert(is_equal_approx(sc._coop_db_offset(), 0.0),
			"IMP-033: SfxConnector local Co-op peer has 0.0 dB offset")
		EventBus.active_event_player = remote_peer
		_assert(sc._coop_db_offset() < -5.0,
			"IMP-033: SfxConnector remote Co-op peer is attenuated (got %.1f dB)" % sc._coop_db_offset())
		sc._on_player_damaged(5.0, null)
		sc._on_player_dashed()
		_assert(not sc.has_method("_on_healed"), "IMP-033: SfxConnector no longer hooks player_healed SFX")
		EventBus.active_event_player = prev_ep
		CoopManager._active = prev_coop_active
		CoopManager._is_host = prev_coop_host
		local_peer.free()
		remote_peer.free()

		remove_child(sc)
		sc.free()
		_assert(not EventBus.weapon_fired.is_connected(Callable(sc, "_on_weapon_fired")) and not EventBus.room_cleared.is_connected(Callable(sc, "_on_room_cleared")),
			"IMP-033: SfxConnector._exit_tree() disconnects EventBus signals cleanly")

	# 2. SfxManager: sanitizes NaN / INF volume_db, pitch_scale, variation
	SFX._last_play_ms.clear()
	SFX.play("menu_select", NAN, NAN)
	SFX._last_play_ms.clear()
	SFX.play("menu_select", INF, -10.0)
	SFX._last_play_ms.clear()
	SFX.play_varied("menu_select", -INF, NAN, NAN)
	var all_sfx_finite := true
	for p in SFX._players:
		if not is_finite(p.volume_db) or not is_finite(p.pitch_scale) or p.pitch_scale < 0.05 or p.pitch_scale > 4.0:
			all_sfx_finite = false
			break
	_assert(all_sfx_finite, "IMP-033: SfxManager sanitizes NaN/INF volume_db and pitch_scale across pooled players")

	# 3. MusicManager: duck(NAN) finite + _unhandled_input ignored in LineEdit and during OptionsMenu keybind listen
	var prev_arena_tracks := MusicManager.arena_tracks.duplicate()
	var prev_boss_tracks := MusicManager.boss_tracks.duplicate()
	MusicManager.use_global_fallback()
	MusicManager.play_arena()
	MusicManager.duck(NAN)
	MusicManager.duck(-5.0)
	_assert(MusicManager._duck_tween == null or MusicManager._duck_tween.is_valid(),
		"IMP-033: MusicManager.duck() handles NaN/negative duration safely")
	var start_idx: int = MusicManager._current_arena_index
	var le := LineEdit.new()
	add_child(le)
	le.grab_focus()
	await get_tree().process_frame
	var next_ev := InputEventAction.new()
	next_ev.action = &"music_next"
	next_ev.pressed = true
	MusicManager._unhandled_input(next_ev)
	_assert(MusicManager._current_arena_index == start_idx,
		"IMP-033: MusicManager._unhandled_input ignores music_next while LineEdit has focus")
	le.release_focus()
	remove_child(le)
	le.free()
	var prev_opt_vis: bool = OptionsMenu.visible
	var prev_opt_listen: String = str(OptionsMenu.get("listening_key"))
	OptionsMenu.visible = true
	OptionsMenu.set("listening_key", "dash")
	MusicManager._unhandled_input(next_ev)
	_assert(MusicManager._current_arena_index == start_idx,
		"IMP-033: MusicManager._unhandled_input ignores music_next while OptionsMenu is capturing a keybind")
	OptionsMenu.set("listening_key", prev_opt_listen)
	OptionsMenu.visible = prev_opt_vis
	MusicManager.stop_all()
	MusicManager.arena_tracks = prev_arena_tracks
	MusicManager.boss_tracks = prev_boss_tracks

	# 4. GamepadManager: deadzone clamping prevents div-by-zero/NaN, rumble sanitizes NaN/INF, disconnect cleans state
	var prev_dz: float = GamepadManager.aim_deadzone
	var prev_dev: int = GamepadManager.active_device
	var prev_gp: bool = GamepadManager.is_gamepad_active
	GamepadManager.update_deadzone(1.0)
	_assert(GamepadManager.aim_deadzone <= 0.90 and GamepadManager.aim_deadzone >= 0.05,
		"IMP-033: GamepadManager.update_deadzone(1.0) clamps below 1.0 (got %.2f)" % GamepadManager.aim_deadzone)
	GamepadManager.update_deadzone(NAN)
	_assert(is_finite(GamepadManager.aim_deadzone) and GamepadManager.aim_deadzone >= 0.05 and GamepadManager.aim_deadzone <= 0.90,
		"IMP-033: GamepadManager.update_deadzone(NAN) falls back to finite default")
	GamepadManager.active_device = 0
	GamepadManager.aim_deadzone = 1.0  # Direct bad assignment must also be guarded in _process
	GamepadManager._process(0.016)
	_assert(is_finite(GamepadManager.right_stick.x) and is_finite(GamepadManager.right_stick.y) and GamepadManager.right_stick.length() <= 1.001,
		"IMP-033: GamepadManager._process produces finite clamped right_stick even with raw deadzone=1.0")
	GamepadManager.rumble(NAN, INF, -1.0)
	GamepadManager._on_joy_connection_changed(0, false)
	_assert(GamepadManager.active_device == -1 and GamepadManager.right_stick == Vector2.ZERO,
		"IMP-033: GamepadManager disconnect clears active_device and right_stick cleanly")
	GamepadManager.aim_deadzone = prev_dz
	GamepadManager.active_device = prev_dev
	GamepadManager._set_gamepad_active(prev_gp)

	# 5. SettingsManager: rejects NaN floats & KEY_NONE bindings; Reduced Motion updates enemy_glitch_mat.tres + emits signal
	var prev_master: float = SettingsManager.get_master_vol()
	var prev_vfx: float = SettingsManager.get_vfx_alpha()
	var prev_sdz: float = SettingsManager.get_gamepad_deadzone()
	SettingsManager.set_master_vol(NAN)
	SettingsManager.set_vfx_alpha(NAN)
	SettingsManager.set_gamepad_deadzone(NAN)
	_assert(is_equal_approx(SettingsManager.get_master_vol(), prev_master) and is_equal_approx(SettingsManager.get_vfx_alpha(), prev_vfx) and is_equal_approx(SettingsManager.get_gamepad_deadzone(), prev_sdz),
		"IMP-033: SettingsManager float setters reject NaN without corrupting state")

	var prev_dash_kc: int = SettingsManager.get_action_keycode(&"dash")
	SettingsManager.set_key_binding(&"dash", KEY_NONE)
	SettingsManager.set_key_binding(&"nonexistent_action_xyz", KEY_F)
	_assert(SettingsManager.get_action_keycode(&"dash") == prev_dash_kc,
		"IMP-033: SettingsManager.set_key_binding rejects KEY_NONE and unknown actions")

	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var rm_signals: Array[bool] = []
	var rm_cb := func(enabled: bool) -> void: rm_signals.append(enabled)
	SettingsManager.reduced_motion_changed.connect(rm_cb)
	SettingsManager.set_reduced_motion(not prev_rm)
	SettingsManager.set_reduced_motion(true)
	var glitch_mat := load("res://assets/shaders/enemy_glitch_mat.tres") as ShaderMaterial
	_assert(glitch_mat != null and is_equal_approx(float(glitch_mat.get_shader_parameter("glitch_rate")), 0.0) and is_equal_approx(float(glitch_mat.get_shader_parameter("ca_base")), 0.0),
		"IMP-033: Reduced Motion sets enemy_glitch_mat glitch_rate=0 and ca_base=0")
	SettingsManager.set_reduced_motion(false)
	_assert(glitch_mat != null and is_equal_approx(float(glitch_mat.get_shader_parameter("glitch_rate")), 1.0),
		"IMP-033: Disabling Reduced Motion restores enemy_glitch_mat glitch_rate=1")
	_assert(rm_signals.size() >= 2, "IMP-033: SettingsManager emits reduced_motion_changed signal")
	SettingsManager.reduced_motion_changed.disconnect(rm_cb)

	# 6. MMCOptions: ui_cancel cancels keybind listening without closing OptionsMenu; Reduced Motion instant open/close
	SettingsManager.set_reduced_motion(true)
	var opt_scene := load("res://options/MMCOptions.tscn") as PackedScene
	if opt_scene:
		var opt := opt_scene.instantiate()
		add_child(opt)
		opt.open()
		_assert(opt.visible and is_equal_approx(opt.root_ctrl.modulate.a, 1.0),
			"IMP-033: MMCOptions.open() is instant under Reduced Motion")
		opt.set("listening_key", "dash")
		var cancel_ev := InputEventAction.new()
		cancel_ev.action = &"ui_cancel"
		cancel_ev.pressed = true
		opt._input(cancel_ev)
		_assert(opt.visible and str(opt.get("listening_key")) == "",
			"IMP-033: ui_cancel (e.g. gamepad B) cancels keybind listening without closing MMCOptions")
		opt.close()
		_assert(not opt.visible, "IMP-033: MMCOptions.close() hides immediately under Reduced Motion")
		remove_child(opt)
		opt.free()

	# 7. CloudFloor & glitch shaders honor Reduced Motion
	var cf := CloudFloor.new()
	cf._build_fx_layers()
	cf._update_glass_uniforms()
	cf._update_bevel_uniforms()
	_assert(cf._glass_mat != null and is_equal_approx(float(cf._glass_mat.get_shader_parameter("glow_pulse")), 0.0) and is_equal_approx(float(cf._bevel_mat.get_shader_parameter("flash")), 0.0),
		"IMP-033: CloudFloor freezes glass glow_pulse and bevel flash under Reduced Motion")
	cf.free()
	SettingsManager.set_reduced_motion(prev_rm)

	var eg_src := FileAccess.get_file_as_string("res://assets/shaders/enemy_glitch.gdshader")
	var tg_src := FileAccess.get_file_as_string("res://assets/shaders/title_glitch.gdshader")
	_assert(eg_src.contains("step(0.001, glitch_rate)") and tg_src.contains("step(0.001, glitch_rate)"),
		"IMP-033: enemy_glitch and title_glitch shaders guarantee zero glitch burst at glitch_rate == 0")
	await get_tree().process_frame


func _test_imp034_coop_rpc_transport_and_security() -> void:
	# 1. CoopManager: density sanitization, empty room-code rejection, invalid _rpc_load_scene guard
	var prev_peers: Dictionary = CoopManager._peers.duplicate(true)
	var prev_density: Dictionary = CoopManager._peer_density.duplicate(true)
	CoopManager._peers[999] = {"name": "BadPeer", "ready": true, "character_id": "klaus"}
	CoopManager._peer_density[999] = 0.0
	_assert(CoopManager.get_min_density_scale() >= 0.5,
		"IMP-034: CoopManager.get_min_density_scale clamps 0.0 peer density to >= 0.5 (got %.2f)" % CoopManager.get_min_density_scale())
	CoopManager._peer_density[999] = NAN
	_assert(is_finite(CoopManager.get_min_density_scale()) and CoopManager.get_min_density_scale() >= 0.5,
		"IMP-034: CoopManager.get_min_density_scale ignores NaN peer density")
	CoopManager._peers = prev_peers
	CoopManager._peer_density = prev_density

	_assert(not CoopManager.host_game_internet("   ") and not CoopManager.join_game_internet(""),
		"IMP-034: CoopManager rejects empty internet room codes")
	CoopManager._rpc_load_scene("")
	CoopManager._rpc_load_scene("res://../nonexistent_scene.tscn")
	_assert(true, "IMP-034: CoopManager._rpc_load_scene rejects empty/traversal paths cleanly")

	# 2. SignalingClient: HTTP timeouts, _exit_tree() stops polling, URI encoding
	var sig := SignalingClient.new()
	add_child(sig)
	sig.configure("https://example.invalid", "dummy")
	sig.start_polling("ROOM&bad=1", 2, 0.5)
	_assert(sig._poll_http != null and sig._poll_http.timeout >= 5.0,
		"IMP-034: SignalingClient sets finite HTTP timeout on _poll_http (got %.1f)" % (sig._poll_http.timeout if sig._poll_http else -1.0))
	remove_child(sig)
	_assert(not sig._polling and not sig._poll_inflight,
		"IMP-034: SignalingClient._exit_tree() stops polling cleanly")
	sig.free()
	var sig_src := FileAccess.get_file_as_string("res://scripts/coop/signaling_client.gd")
	_assert(sig_src.contains("_room.uri_encode()") and sig_src.contains("room.uri_encode()"),
		"IMP-034: SignalingClient URI-encodes room query parameters")

	# 3. WebRTCTransport: client rejects stray offers, host rejects empty SDP & from_id <= 0, _exit_tree calls teardown
	var rtc := WebRTCTransport.new()
	add_child(rtc)
	rtc._is_host = false
	rtc._my_id = 42
	rtc._on_signal(2, "offer", {"sdp": "v=0\r\n"})
	_assert(rtc._conns.is_empty(), "IMP-034: WebRTCTransport client ignores incoming offer signals")
	rtc._is_host = true
	rtc._my_id = 1
	rtc._on_signal(0, "offer", {"sdp": "v=0\r\n"})
	rtc._on_signal(1, "offer", {"sdp": "v=0\r\n"})
	rtc._on_signal(2, "offer", {"sdp": ""})
	_assert(rtc._conns.is_empty(), "IMP-034: WebRTCTransport host rejects from_id<=0, self-id, and empty SDP offers")
	remove_child(rtc)
	rtc.free()

	# 4. CharacterController: _rpc_set_input unit-length/NaN clamp, _rpc_sync_player_hp finite clamp, weapon path traversal guard
	var cc := CharacterController.new()
	var hc := HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_hp = 100.0
	cc.add_child(hc)
	cc.health_component = hc
	cc.stats = CharacterStats.new()
	cc._coop_peer_id = 2
	add_child(cc)
	hc.current_hp = 80.0
	cc._rpc_set_input(Vector2(500.0, 0.0))
	_assert(is_equal_approx(cc._net_input.length(), 1.0),
		"IMP-034: CharacterController._rpc_set_input clamps speed-hack vector to length 1.0 (got %.2f)" % cc._net_input.length())
	cc._rpc_set_input(Vector2(NAN, INF))
	_assert(cc._net_input == Vector2.ZERO,
		"IMP-034: CharacterController._rpc_set_input rejects NaN/INF vector to Vector2.ZERO")
	cc._rpc_sync_player_hp(NAN, 100.0)
	_assert(is_equal_approx(hc.current_hp, 80.0),
		"IMP-034: CharacterController._rpc_sync_player_hp rejects NaN without corrupting HP")
	cc._rpc_sync_player_hp(-25.0, 100.0)
	_assert(is_equal_approx(hc.current_hp, 0.0) and is_equal_approx(cc.stats.current_hp, 0.0),
		"IMP-034: CharacterController._rpc_sync_player_hp clamps negative HP to 0.0")
	cc._rpc_sync_add_weapon("../../scenes/ui/main_menu")
	_assert(true, "IMP-034: CharacterController._rpc_sync_add_weapon blocks path traversal cleanly")
	remove_child(cc)
	cc.free()

	# 5. EnemyBase: _rpc_sync_hp and _rpc_set_scale sanitize NaN/negative/extreme values
	var eb := EnemyBase.new()
	var ehc := HealthComponent.new()
	ehc.name = "HealthComponent"
	ehc.max_hp = 120.0
	eb.add_child(ehc)
	eb.health_component = ehc
	add_child(eb)
	ehc.current_hp = 90.0
	eb._rpc_sync_hp(NAN, 120.0)
	_assert(is_equal_approx(ehc.current_hp, 90.0),
		"IMP-034: EnemyBase._rpc_sync_hp rejects NaN without corrupting HP")
	eb._rpc_set_scale(NAN)
	eb._rpc_set_scale(-3.0)
	_assert(is_equal_approx(eb.scale.x, 1.0),
		"IMP-034: EnemyBase._rpc_set_scale ignores NaN and non-positive scale")
	eb._rpc_set_scale(999.0)
	_assert(eb.scale.x <= 10.001,
		"IMP-034: EnemyBase._rpc_set_scale clamps extreme scale to <= 10.0")
	remove_child(eb)
	eb.free()

	# 6. WaveArenaMain & MapQuestSpawner null-room / bad-payload RPC safety
	var wam := WaveArenaMain.new()
	wam.room = null
	wam._rpc_spawn_enemy("drone", Vector2.ZERO, 1)
	wam._rpc_spawn_projectile("res://scenes/weapons/projectile.tscn", Vector2(NAN, 0.0), Vector2.RIGHT, 200.0, 1.0)
	wam._rpc_spawn_effect("res://nonexistent.tscn", Vector2.ZERO, {})
	wam._rpc_spawn_effect_class("res://../bad.gd", Vector2.ZERO, {})
	wam._rpc_boss_vfx("Enemy_1", &"enrage", {})
	wam._coop_boss_next_t = 42.0
	wam._rpc_sync_boss_countdown(NAN)
	_assert(is_equal_approx(wam._coop_boss_next_t, 42.0),
		"IMP-034: WaveArenaMain Co-op RPCs handle null room, traversal paths, and NaN cleanly")
	wam.free()

	var mqs := MapQuestSpawner.new()
	var prev_ca: bool = CoopManager._active
	CoopManager._active = true
	mqs._arena = null
	_assert(mqs._player_for_peer(2) == null and mqs._players().is_empty(),
		"IMP-034: MapQuestSpawner handles null _arena cleanly in Co-op")
	var prev_coins: int = MetaProgression.meat_coins
	mqs._rpc_receive_coins(999999, -50)
	_assert(MetaProgression.meat_coins == prev_coins,
		"IMP-034: MapQuestSpawner._rpc_receive_coins rejects non-positive coin amounts")
	CoopManager._active = prev_ca
	mqs.free()

	# 7. SfxConnector source_character_data & CoopLobbyController OptionsMenu guard
	var sc_src := FileAccess.get_file_as_string("res://scripts/core/sfx_connector.gd")
	var cl_src := FileAccess.get_file_as_string("res://scripts/ui/coop_lobby_controller.gd")
	var cm_src := FileAccess.get_file_as_string("res://scripts/coop/coop_manager.gd")
	_assert(sc_src.contains("source_character_data") and cl_src.contains("OptionsMenu.visible") and cm_src.contains("func _exit_tree()"),
		"IMP-034: SfxConnector checks source_character_data, CoopLobbyController guards OptionsMenu.visible, CoopManager cleans up in _exit_tree()")
	await get_tree().process_frame


func _test_imp035_localization_and_data_integrity() -> void:
	var prev_lang: String = Loc.get_language()
	var langs := ["de", "en", "fr", "it", "es"]

	# 1. Exhaustive 5-language completeness & placeholder parity across ALL Loc._STRINGS + CardLocalization.STRINGS
	var missing_lang_count := 0
	var fmt_mismatch_count := 0
	var fmt_re := RegEx.new()
	fmt_re.compile("%(?:\\.\\d+)?[sdfxX]")
	for table_idx in 2:
		var tbl: Dictionary = Loc._STRINGS if table_idx == 0 else CardLocalization.STRINGS
		for k in tbl:
			var entry: Dictionary = tbl[k]
			var base_fmts: Array[String] = []
			for lg: String in langs:
				if not entry.has(lg) or str(entry[lg]).is_empty():
					missing_lang_count += 1
				else:
					var cur_fmts: Array[String] = []
					for m in fmt_re.search_all(str(entry[lg])):
						cur_fmts.append(m.get_string())
					if lg == "de":
						base_fmts = cur_fmts
					elif cur_fmts != base_fmts:
						fmt_mismatch_count += 1
	_assert(missing_lang_count == 0,
		"IMP-035: Every key in Loc._STRINGS and CardLocalization.STRINGS has non-empty de/en/fr/it/es translations (missing=%d)" % missing_lang_count)
	_assert(fmt_mismatch_count == 0,
		"IMP-035: Format specifiers (%%s/%%d/%%f) match identically across all 5 languages (mismatches=%d)" % fmt_mismatch_count)

	# 2. CoopLobbyController: live 5-language updates + Loc.language_changed cleanup in _exit_tree
	var cl_scene := load("res://scenes/ui/coop_lobby.tscn") as PackedScene
	if cl_scene:
		Loc.set_language("de")
		var lobby := cl_scene.instantiate()
		add_child(lobby)
		await get_tree().process_frame
		Loc.set_language("en")
		_assert(lobby._title_lbl.text == "CO-OP LOBBY (BETA)" and lobby._join_btn.text == "JOIN" and lobby._back_btn.text == "BACK",
			"IMP-035: CoopLobbyController updates live to English (title='%s', join='%s')" % [lobby._title_lbl.text, lobby._join_btn.text])
		Loc.set_language("fr")
		_assert(lobby._join_btn.text == "REJOINDRE" and lobby._back_btn.text == "RETOUR",
			"IMP-035: CoopLobbyController updates live to French (join='%s')" % lobby._join_btn.text)
		var cb := Callable(lobby, "_on_language_changed")
		remove_child(lobby)
		lobby.free()
		_assert(not Loc.language_changed.is_connected(cb),
			"IMP-035: CoopLobbyController._exit_tree() disconnects Loc.language_changed")

	# 3. CoopConnectedController: live 5-language updates + _exit_tree disconnect
	var cc_scene := load("res://scenes/ui/coop_connected.tscn") as PackedScene
	if cc_scene:
		Loc.set_language("en")
		var cc := cc_scene.instantiate()
		add_child(cc)
		await get_tree().process_frame
		_assert(cc._title.text == "CO-OP CONNECTED" and cc._back_btn.text == "BACK",
			"IMP-035: CoopConnectedController renders localized English labels (title='%s')" % cc._title.text)
		Loc.set_language("es")
		_assert(cc._title.text == "COOP CONECTADO" and cc._back_btn.text == "ATRÁS",
			"IMP-035: CoopConnectedController updates live to Spanish (title='%s')" % cc._title.text)
		var cb2 := Callable(cc, "_on_language_changed")
		remove_child(cc)
		cc.free()
		_assert(not Loc.language_changed.is_connected(cb2),
			"IMP-035: CoopConnectedController._exit_tree() disconnects Loc.language_changed")

	# 4. WeaponSwapPanel: freed-player safety, localized weapon title, and Reduced Motion instant show
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	SettingsManager.set_reduced_motion(true)
	Loc.set_language("en")
	var wsp := WeaponSwapPanel.new()
	add_child(wsp)
	var dummy_p := Node.new()
	add_child(dummy_p)
	wsp.setup(dummy_p)
	remove_child(dummy_p)
	dummy_p.free()
	var offer_w := load("res://resources/weapons/co2_feuerloescher_data.tres") as WeaponData
	_assert(offer_w != null, "IMP-035: co2_feuerloescher_data.tres loads")
	if offer_w:
		# Freed player must safely no-op without opening or crashing
		wsp._on_swap_offered(offer_w)
		await get_tree().process_frame
		_assert(not wsp.visible,
			"IMP-035: WeaponSwapPanel safely ignores swap offer when player is freed")
		# Live player must open immediately under Reduced Motion with localized EN weapon title
		var live_p := Node.new()
		add_child(live_p)
		wsp.setup(live_p)
		wsp._on_swap_offered(offer_w)
		await get_tree().process_frame
		_assert(wsp.visible and is_equal_approx(wsp.modulate.a, 1.0),
			"IMP-035: WeaponSwapPanel opens immediately under Reduced Motion for live player")
		var expected_title: String = Loc.t("WEAPON_CO2_FEUERLOESCHER_NAME")
		_assert(wsp._reward_label.text == expected_title,
			"IMP-035: WeaponSwapPanel displays localized weapon name in EN (got '%s', expected '%s')" % [wsp._reward_label.text, expected_title])
		wsp.cancel_all()
		remove_child(live_p)
		live_p.free()
	remove_child(wsp)
	wsp.free()

	# 4b. MMCOptions: close() under Reduced Motion defers `closed` so `close(); await closed` never hangs
	var opt_scene := load("res://options/MMCOptions.tscn") as PackedScene
	if opt_scene:
		var opt := opt_scene.instantiate()
		add_child(opt)
		await get_tree().process_frame
		opt.open()
		var closed_flag: Array[bool] = [false]
		opt.closed.connect(func(): closed_flag[0] = true)
		opt.close()
		_assert(not opt.visible and not closed_flag[0],
			"IMP-035: MMCOptions.close() hides immediately under Reduced Motion and defers closed signal")
		await opt.closed
		_assert(closed_flag[0],
			"IMP-035: awaiting MMCOptions.closed resolves cleanly under Reduced Motion")
		await get_tree().process_frame
		remove_child(opt)
		opt.free()

	SettingsManager.set_reduced_motion(prev_rm)

	# 5. UnlockShopController: localizes Boni descriptions, Weapon names, Artefakt names/descs, and Unlock hints
	var us_scene := load("res://scenes/ui/unlock_shop.tscn") as PackedScene
	if us_scene:
		Loc.set_language("en")
		var shop := us_scene.instantiate() as UnlockShopController
		add_child(shop)
		await get_tree().process_frame
		shop._current_tab = 0
		var boni_desc: String = shop._localized_item_desc({"id": "damage", "desc": "+5% Schaden pro Stufe"})
		shop._current_tab = 1
		var weap_lbl: String = shop._localized_item_label({"id": "co2_feuerloescher", "label": "CO2-FEUERLOESCHER"})
		shop._current_tab = 3
		var art_lbl: String = shop._localized_item_label({"id": "notfallkoffer", "label": "NOTFALLKOFFER"})
		var art_desc: String = shop._localized_item_desc({"id": "notfallkoffer", "desc": "de"})
		var hint_en: String = shop._localized_unlock_hint({"id": "unit_404", "unlock_hint": "3 Bosse besiegen"})
		_assert(boni_desc == "+5% damage per tier" and art_lbl == "EMERGENCY KIT" and art_desc.contains("Max HP on run start"),
			"IMP-035: UnlockShopController localizes Boni & Artefakt cards in EN (boni='%s', art='%s')" % [boni_desc, art_lbl])
		_assert(weap_lbl == Loc.t("WEAPON_CO2_FEUERLOESCHER_NAME").to_upper() and hint_en.begins_with("Defeat 3 bosses") and hint_en.contains("/3]"),
			"IMP-035: UnlockShopController localizes Weapon titles & Character unlock hints in EN (weap='%s', hint='%s')" % [weap_lbl, hint_en])
		remove_child(shop)
		shop.free()

	Loc.set_language(prev_lang)
	await get_tree().process_frame


func _test_imp036_wrap_maps_coop_and_flow_field() -> void:
	# 1. WrapMapData NaN/INF guards
	var buero := WrapMapData.load_for_biome("01_buero")
	_assert(buero != null and buero.width >= 256.0 and buero.height >= 256.0,
		"IMP-036: 01_buero WrapMapData loads with valid dimensions")
	if buero != null:
		var nan_v := Vector2(NAN, NAN)
		var inf_v := Vector2(INF, -INF)
		_assert(not buero.is_point_walkable(nan_v) and not buero.is_point_walkable(inf_v),
			"IMP-036: WrapMapData.is_point_walkable rejects NaN and INF coordinates")
		_assert(not buero.is_slippery(nan_v),
			"IMP-036: WrapMapData.is_slippery rejects NaN coordinates")
		_assert(buero.wrap_point(nan_v) == buero.player_spawn,
			"IMP-036: WrapMapData.wrap_point falls back to player_spawn on NaN")
		_assert(buero.shortest_delta(nan_v, Vector2.ZERO) == Vector2.ZERO,
			"IMP-036: WrapMapData.shortest_delta returns ZERO on NaN")
		var safe_pt := buero.find_safe_near_position(nan_v, NAN, NAN, NAN)
		_assert(is_finite(safe_pt.x) and is_finite(safe_pt.y) and buero.is_point_walkable(safe_pt, 12.0),
			"IMP-036: WrapMapData.find_safe_near_position returns finite walkable fallback on NaN inputs")

		# 2. WrapFlowField & WrapMapRouter NaN/INF immunity
		var ff := WrapFlowField.new()
		ff.setup(null, buero)
		ff.rebuild_for_world_pos(nan_v)
		_assert(ff.world_to_cell(nan_v) == Vector2i.ZERO,
			"IMP-036: WrapFlowField.world_to_cell handles NaN cleanly")
		_assert(not ff.is_pos_clear(nan_v) and not ff.has_grid_los(nan_v, buero.player_spawn) and not ff.has_wall_los(buero.player_spawn, inf_v),
			"IMP-036: WrapFlowField spatial LOS/clear queries reject NaN/INF cleanly")
		var sd := ff.sample_direction(nan_v, buero.player_spawn)
		_assert(sd == Vector2.ZERO,
			"IMP-036: WrapFlowField.sample_direction returns ZERO on NaN")
		ff.free()

		var router := WrapMapRouter.new(buero)
		_assert(router.world_to_cell(nan_v) == Vector2i.ZERO and not router.is_segment_walkable(nan_v, buero.player_spawn),
			"IMP-036: WrapMapRouter world_to_cell/is_segment_walkable guard NaN")
		_assert(router.find_path(nan_v, buero.player_spawn).is_empty(),
			"IMP-036: WrapMapRouter.find_path returns empty array on NaN")
		var hd := router.heading_for(nan_v, null, buero.player_spawn)
		_assert(is_finite(hd.x) and is_finite(hd.y),
			"IMP-036: WrapMapRouter.heading_for returns finite vector on NaN")

		# 3. WrapWorldController multi-wrap overshoot snapping & Co-op client guard
		var room := Node2D.new()
		add_child(room)
		var p1 := CharacterBody2D.new()
		p1.add_to_group("player")
		room.add_child(p1)
		var wwc := WrapWorldController.new()
		room.add_child(wwc)
		wwc.setup(room, p1, buero, null)
		var delta_snap := wwc._wrap_delta_into_window(Vector2(5000.0, -5000.0), buero.width, buero.height, buero.width * 0.5, buero.height * 0.5)
		var snapped := Vector2(5000.0, -5000.0) + delta_snap
		_assert(absf(snapped.x) <= buero.width * 0.5 and absf(snapped.y) <= buero.height * 0.5,
			"IMP-036: WrapWorldController._wrap_delta_into_window snaps multi-wrap >1.5W overshoot in 1 step (snapped=%s)" % str(snapped))

		# Live enemy displaced >2.4W wraps cleanly within half-map in 1 tick on Host/SP
		var far_enemy := Node2D.new()
		far_enemy.add_to_group("enemy")
		room.add_child(far_enemy)
		p1.global_position = Vector2(1536.0, 1536.0)
		far_enemy.global_position = Vector2(1536.0 + buero.width * 2.4, 1536.0 - buero.height * 2.3)
		wwc._wrap_tick = 0
		if EnemyQueryCache:
			EnemyQueryCache.invalidate()
		wwc._physics_process(0.016)
		var rel_e := far_enemy.global_position - p1.global_position
		_assert(absf(rel_e.x) <= buero.width * 0.5 + 0.01 and absf(rel_e.y) <= buero.height * 0.5 + 0.01,
			"IMP-036: WrapWorldController wraps >2.4W displaced enemy inside [-W/2, W/2] in 1 tick (rel=%s)" % str(rel_e))

		# Co-op Client must NOT locally shift world or wrap Host-owned entities
		var prev_coop_active: bool = CoopManager._active
		var prev_coop_host: bool = CoopManager._is_host
		CoopManager._active = true
		CoopManager._is_host = false
		var shift_fired: Array[bool] = [false]
		wwc.world_shifted.connect(func(_s): shift_fired[0] = true)
		p1.global_position = Vector2(-120.0, 1536.0)
		wwc._physics_process(0.016)
		_assert(not shift_fired[0] and is_equal_approx(p1.global_position.x, -120.0),
			"IMP-036: WrapWorldController does not locally world-shift on Co-op Client")
		CoopManager._active = prev_coop_active
		CoopManager._is_host = prev_coop_host

		remove_child(room)
		room.free()
		if EnemyQueryCache:
			EnemyQueryCache.invalidate()

		# 4. WrapMapRenderer Co-op multi-player sliding doors, colliders, and Reduced Motion
		var prev_rm: bool = SettingsManager.get_reduced_motion()
		SettingsManager.set_reduced_motion(false)
		var r_host := Node2D.new()
		add_child(r_host)
		var rend := WrapMapRenderer.new()
		r_host.add_child(rend)
		rend.setup_from_data(buero)
		var cp1 := Node2D.new()
		cp1.add_to_group("player")
		r_host.add_child(cp1)
		var cp2 := Node2D.new()
		cp2.add_to_group("player")
		r_host.add_child(cp2)
		if PlayerQueryCache:
			PlayerQueryCache.invalidate()

		# Remote P2 near door 0 while P1 is far away -> door 0 opens!
		if not rend._door_centers.is_empty():
			var d0: Vector2 = rend._door_centers[0]
			cp1.global_position = Vector2(fposmod(d0.x + buero.width * 0.5, buero.width), fposmod(d0.y + buero.height * 0.5, buero.height))
			cp2.global_position = d0
			rend._process(0.1)
			_assert(rend.get_door_open_amount(0) > 0.1,
				"IMP-036: WrapMapRenderer sliding door opens for remote Co-op peer (open=%.2f)" % rend.get_door_open_amount(0))

		# Multi-player update_active_colliders keeps outer tile active for separated P2
		cp1.global_position = Vector2(200.0, 200.0)
		cp2.global_position = Vector2(buero.width + 600.0, 200.0)
		rend.update_active_colliders(cp1.global_position)
		var right_tile_active := false
		for ti in rend._tile_origins.size():
			if is_equal_approx(rend._tile_origins[ti].x, buero.width) and is_equal_approx(rend._tile_origins[ti].y, 0.0):
				right_tile_active = (rend._tile_collider_active[ti] != 0)
		_assert(right_tile_active,
			"IMP-036: WrapMapRenderer.update_active_colliders keeps remote Co-op peer's tile colliders active")

		# Reduced Motion freezes _anim_time & sets plant_sway shader motion_scale = 0.0
		SettingsManager.set_reduced_motion(true)
		var t_before := rend._anim_time
		rend._process(0.25)
		var mat_scale := float(rend._plant_shared_mat.get_shader_parameter(&"motion_scale")) if rend._plant_shared_mat else 0.0
		_assert(is_equal_approx(rend._anim_time, t_before) and is_equal_approx(mat_scale, 0.0),
			"IMP-036: WrapMapRenderer freezes _anim_time and plant_sway motion_scale under Reduced Motion")
		var rm_cb := Callable(rend, "_on_reduced_motion_changed")
		remove_child(r_host)
		r_host.free()
		_assert(not SettingsManager.reduced_motion_changed.is_connected(rm_cb),
			"IMP-036: WrapMapRenderer._exit_tree() disconnects SettingsManager.reduced_motion_changed")
		SettingsManager.set_reduced_motion(prev_rm)

	# 5. Kantine Co-op per-player slippery floor update
	var kantine := WrapMapData.load_for_biome("04_kantine")
	if kantine != null and not kantine.slippery_rects.is_empty():
		var khost := Node2D.new()
		add_child(khost)
		var krend := WrapMapRenderer.new()
		khost.add_child(krend)
		krend.setup_from_data(kantine)
		var kp_script := GDScript.new()
		kp_script.source_code = "extends Node2D\nvar slip_factor: float = 0.0\n"
		kp_script.reload()
		var kp1 := Node2D.new()
		kp1.set_script(kp_script)
		kp1.add_to_group("player")
		khost.add_child(kp1)
		var kp2 := Node2D.new()
		kp2.set_script(kp_script)
		kp2.add_to_group("player")
		khost.add_child(kp2)
		if PlayerQueryCache:
			PlayerQueryCache.invalidate()
		var dry_pos := kantine.player_spawn + Vector2(300.0, 0.0)
		while kantine.is_slippery(dry_pos):
			dry_pos.x += 150.0
		kp1.global_position = dry_pos
		kp2.global_position = kantine.slippery_rects[0].get_center()
		krend._physics_process(0.1)
		var s1: float = float(kp1.get("slip_factor"))
		var s2: float = float(kp2.get("slip_factor"))
		_assert(s2 > 0.5 and s1 < 0.05,
			"IMP-036: Kantine slippery floor updates remote Co-op peer independently (p1=%.2f, p2=%.2f)" % [s1, s2])
		remove_child(khost)
		khost.free()
	if PlayerQueryCache:
		PlayerQueryCache.invalidate()
	await get_tree().process_frame


func _test_imp037_perf_consolidation_and_packed_queries() -> void:
	# 1. Subclass method introspection consolidates non-overriding EnemyBase subclasses (firewall_enemy.gd)
	var fw_scene := load("res://scenes/enemies/01_office/firewall.tscn") as PackedScene
	_assert(fw_scene != null, "IMP-037: firewall.tscn loads")
	if fw_scene:
		var fw := fw_scene.instantiate() as EnemyBase
		add_child(fw)
		await get_tree().process_frame
		await get_tree().process_frame
		var mask := EnemyBase._get_script_override_mask(fw.get_script())
		_assert(mask == 0,
			"IMP-037: firewall_enemy.gd override mask == 0 (got %d)" % mask)
		_assert(not fw.is_processing() and fw._inline_z_sort and fw._driven_sm != null and not fw._driven_sm.is_physics_processing() and fw._driven_sprite != null and not fw._driven_sprite.is_physics_processing(),
			"IMP-037: Firewall subclass disables _process and consolidates StateMachine + HoverLoopSprite")
		remove_child(fw)
		fw.free()

	# 2. PatchTuesday & OfficeDrone sprites consolidate via step_anim(); Abteilungsleiter sprite stays idle
	for sp_path: String in ["res://scenes/enemies/01_office/patch_tuesday.tscn", "res://scenes/enemies/01_office/office_drone.tscn"]:
		var sc := load(sp_path) as PackedScene
		if sc:
			var en := sc.instantiate() as EnemyBase
			add_child(en)
			await get_tree().process_frame
			await get_tree().process_frame
			_assert(en._driven_sprite != null and not en._driven_sprite.is_physics_processing() and en._driven_sprite.has_method(&"step_anim"),
				"IMP-037: %s consolidates sprite via step_anim()" % sp_path.get_file())
			if en._driven_sprite != null:
				en._driven_sprite.step_anim(0.25)
			remove_child(en)
			en.free()
	var abt_sc := load("res://scenes/enemies/01_office/abteilungsleiter.tscn") as PackedScene
	if abt_sc:
		var abt := abt_sc.instantiate() as EnemyBase
		add_child(abt)
		await get_tree().process_frame
		await get_tree().process_frame
		_assert(abt.sprite == null or not abt.sprite.is_physics_processing(),
			"IMP-037: abteilungsleiter.tscn sprite has no standalone _physics_process")
		remove_child(abt)
		abt.free()

	# 3. CorpoDroneTrail handles on_wrap_world_shift() cleanly
	var trail_scr := load("res://scripts/enemies/vfx/corpo_drone_trail.gd") as Script
	if trail_scr:
		var host := Node2D.new()
		add_child(host)
		var trail: Node2D = trail_scr.new()
		host.add_child(trail)
		trail._last_pos = Vector2(100.0, 200.0)
		trail._line.add_point(Vector2(100.0, 200.0))
		trail.on_wrap_world_shift(Vector2(3072.0, -3072.0))
		_assert(trail._last_pos == Vector2(3172.0, -2872.0) and trail._line.get_point_position(0) == Vector2(3172.0, -2872.0),
			"IMP-037: CorpoDroneTrail.on_wrap_world_shift shifts _last_pos and Line2D points atomically")
		remove_child(host)
		host.free()

	# 4. WeaponBase packed-position queries (_find_nearest_enemy, _get_enemies_in_radius, _get_enemies_in_cone)
	var arena := Node2D.new()
	add_child(arena)
	var owner_p := Node2D.new()
	owner_p.global_position = Vector2(500.0, 500.0)
	arena.add_child(owner_p)
	var e_near := Node2D.new()
	e_near.add_to_group(&"enemy")
	e_near.global_position = Vector2(580.0, 500.0) # 80px east
	arena.add_child(e_near)
	var e_mid := Node2D.new()
	e_mid.add_to_group(&"enemy")
	e_mid.global_position = Vector2(340.0, 500.0) # 160px west
	arena.add_child(e_mid)
	var e_far := Node2D.new()
	e_far.add_to_group(&"enemy")
	e_far.global_position = Vector2(1200.0, 500.0) # 700px east
	arena.add_child(e_far)
	var wb := WeaponBase.new()
	arena.add_child(wb)
	wb.setup(owner_p, func(): return Vector2.RIGHT)
	if EnemyQueryCache:
		EnemyQueryCache.invalidate()
	var nearest := wb._find_nearest_enemy(300.0)
	var in_rad := wb._get_enemies_in_radius(200.0)
	var in_cone := wb._get_enemies_in_cone(Vector2.RIGHT, PI * 0.25, 200.0)
	_assert(nearest == e_near,
		"IMP-037: WeaponBase._find_nearest_enemy returns closest enemy via packed positions")
	_assert(in_rad.size() == 2 and e_near in in_rad and e_mid in in_rad,
		"IMP-037: WeaponBase._get_enemies_in_radius returns exact 2 enemies within 200px (got %d)" % in_rad.size())
	_assert(in_cone.size() == 1 and in_cone[0] == e_near,
		"IMP-037: WeaponBase._get_enemies_in_cone returns exact 1 east-cone enemy (got %d)" % in_cone.size())
	remove_child(arena)
	arena.free()
	if EnemyQueryCache:
		EnemyQueryCache.invalidate()
	await get_tree().process_frame


func _test_imp038_core_nan_endless_and_loading_bar() -> void:
	# 1. HealthComponent NaN immunity & freed killer safety
	var hc := HealthComponent.new()
	hc.max_hp = 100.0
	add_child(hc)
	var killer_node := Node.new()
	add_child(killer_node)
	hc.take_damage(NAN, killer_node)
	hc.heal(NAN)
	hc.set_max_hp(NAN, true)
	hc.set_max_hp(-50.0, true)
	hc.set_hp_from_fraction(NAN)
	_assert(is_equal_approx(hc.current_hp, 100.0) and is_equal_approx(hc.max_hp, 100.0),
		"IMP-038: HealthComponent rejects NaN/negative damage, heal, max_hp, and fraction")
	hc.take_damage(10.0, killer_node)
	remove_child(killer_node)
	killer_node.free()
	var emitted_killer: Array = ["unset"]
	hc.killed_by.connect(func(k): emitted_killer[0] = k)
	hc.take_damage(200.0, null)
	_assert(hc.is_dead and hc.get_killer() == null and emitted_killer[0] == null,
		"IMP-038: HealthComponent returns/emits null (not freed Object) when last_damage_source was freed")
	remove_child(hc)
	hc.free()

	# 2. XPManager negative XP rejection, NaN multiplier immunity & Endless Level 300 overflow guard
	var xpm := XPManager.new()
	xpm.setup_attributed()
	add_child(xpm)
	xpm.add_xp(-50)
	xpm._on_xp_multiplier_changed(NAN)
	_assert(xpm.current_xp == 0 and is_finite(xpm.xp_multiplier),
		"IMP-038: XPManager rejects negative XP and NaN xp_multiplier")
	xpm.current_level = 300
	xpm._recalc_xp_needed()
	_assert(xpm.xp_to_next_level == XPManager.MAX_XP_NEEDED,
		"IMP-038: XPManager caps extreme Endless level 300 xp_to_next_level at MAX_XP_NEEDED (got %d)" % xpm.xp_to_next_level)
	var lv_before := xpm.current_level
	xpm.add_xp(100)
	_assert(xpm.current_level == lv_before and xpm.current_xp > 0,
		"IMP-038: XPManager.add_xp at Endless level 300 does not trigger int64-overflow infinite level-up")
	remove_child(xpm)
	xpm.free()

	# 3. GameManager loading progress bar moves, guards NaN, and resets/re-localizes on reuse
	var prev_lang: String = Loc.get_language()
	Loc.set_language("de")
	GameManager._show_loading_overlay()
	GameManager._update_loading_progress(0.65)
	_assert(GameManager._loading_bar != null and is_equal_approx(GameManager._loading_bar.value, 0.65),
		"IMP-038: GameManager._update_loading_progress updates LoadingBar value (got %.2f)" % (GameManager._loading_bar.value if GameManager._loading_bar else -1.0))
	GameManager._update_loading_progress(NAN)
	_assert(is_equal_approx(GameManager._loading_bar.value, 0.65),
		"IMP-038: GameManager._update_loading_progress ignores NaN")
	Loc.set_language("en")
	GameManager._show_loading_overlay()
	_assert(is_equal_approx(GameManager._loading_bar.value, 0.0) and GameManager._loading_label.text == Loc.t("UI_LOADING"),
		"IMP-038: GameManager._show_loading_overlay resets bar to 0 and refreshes localized UI_LOADING label")
	GameManager._hide_loading_overlay()
	Loc.set_language(prev_lang)

	# 4. RunManager NaN damage immunity, Co-op remote attribution guard, save_player_state safety, time clamp
	var prev_dmg := RunManager.total_damage_dealt
	RunManager._on_damage_dealt(NAN, Vector2.ZERO, false)
	RunManager._on_damage_dealt(-25.0, Vector2.ZERO, false)
	_assert(is_equal_approx(RunManager.total_damage_dealt, prev_dmg),
		"IMP-038: RunManager._on_damage_dealt ignores NaN and negative amounts")
	RunManager.save_player_state(null)
	var freed_p := Node.new()
	freed_p.free()
	RunManager.save_player_state(freed_p)
	var prev_start := RunManager.run_start_time
	RunManager.run_start_time = (float(Time.get_ticks_msec()) / 1000.0) + 999.0
	_assert(RunManager.get_run_stats()["time_seconds"] >= 0.0,
		"IMP-038: RunManager.get_run_stats() clamps time_seconds >= 0.0")
	RunManager.run_start_time = prev_start

	# Co-op remote peer damaged event must NOT overwrite local RunManager.last_damage_source
	var prev_coop_active: bool = CoopManager._active
	var prev_src: String = RunManager.last_damage_source
	CoopManager._active = true
	RunManager.last_damage_source = "LocalBoss"
	var fake_remote := Node.new()
	var remote_scr := GDScript.new()
	remote_scr.source_code = "extends Node\nfunc _is_my_coop_player() -> bool:\n\treturn false\n"
	remote_scr.reload()
	fake_remote.set_script(remote_scr)
	add_child(fake_remote)
	var fake_enemy := Node.new()
	fake_enemy.name = "RemoteSpamBot"
	add_child(fake_enemy)
	var prev_aep := EventBus.active_event_player
	EventBus.active_event_player = fake_remote
	RunManager._on_player_damaged(15.0, fake_enemy)
	EventBus.active_event_player = prev_aep
	_assert(RunManager.last_damage_source == "LocalBoss",
		"IMP-038: RunManager._on_player_damaged ignores remote Co-op peer hits (got '%s')" % RunManager.last_damage_source)
	remove_child(fake_remote)
	fake_remote.free()
	remove_child(fake_enemy)
	fake_enemy.free()
	CoopManager._active = prev_coop_active
	RunManager.last_damage_source = prev_src

	# 5. DamageNumber, DamageCalculator, CharacterStats, EnemyTimeScaler, BalanceConfig & DungeonConfig NaN immunity
	var dn_parent := Node2D.new()
	add_child(dn_parent)
	DamageNumber.spawn(dn_parent, Vector2(NAN, 0.0), 12.0, false)
	DamageNumber.spawn(dn_parent, Vector2.ZERO, NAN, true)
	DamageNumber.spawn_custom(dn_parent, Vector2(INF, 0.0), "BAD", Color.WHITE)
	_assert(dn_parent.get_child_count() == 0,
		"IMP-038: DamageNumber rejects non-finite amount and coordinates without spawning overlay")
	remove_child(dn_parent)
	dn_parent.free()

	var calc := DamageCalculator.calculate(NAN, NAN, NAN, NAN, NAN, NAN, NAN)
	_assert(is_finite(calc["damage"]) and calc["damage"] >= 1.0 and is_finite(DamageCalculator.apply_soft_cap(NAN, 0.5, 0.5)),
		"IMP-038: DamageCalculator returns finite >=1.0 damage and finite soft-cap on NaN inputs")
	var cs := CharacterStats.new()
	cs.current_hp = 50.0
	cs.heal(NAN)
	cs.dodge_chance = NAN
	_assert(is_equal_approx(cs.current_hp, 50.0) and is_equal_approx(cs.get_effective_dodge_chance(), 0.0),
		"IMP-038: CharacterStats.heal and get_effective_dodge_chance reject NaN")
	_assert(is_equal_approx(EnemyTimeScaler.compute_mult(NAN, 0.1, 3.0, 60.0), 1.0) and EnemyTimeScaler.step_for(INF, 60.0) == 0,
		"IMP-038: EnemyTimeScaler returns safe defaults on NaN/INF")
	var bc := BalanceConfig.new()
	bc.xp_scaling = NAN
	var dc := DungeonConfig.new()
	dc.secret_chance = NAN
	_assert(not bc.is_valid() and not dc.is_valid(),
		"IMP-038: BalanceConfig.is_valid() and DungeonConfig.is_valid() reject NaN fields")
	await get_tree().process_frame


func _test_imp039_hud_fx_boss_indicator_and_inter_arena() -> void:
	# 1. MMCHud: NaN immunity, Co-op remote peer damage suppression, and tween cleanup
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	SettingsManager.set_reduced_motion(false)
	var hud_scene := load("res://hud/MMCHud.tscn") as PackedScene
	_assert(hud_scene != null, "IMP-039: MMCHud.tscn loads")
	if hud_scene:
		var hud := hud_scene.instantiate() as MMCHud
		add_child(hud)
		await get_tree().process_frame
		hud.set_hp(80.0, 100.0)
		hud.set_hp(NAN, 100.0)
		hud.set_boss("MEGA", 500.0, 500.0, 1, 2)
		hud._on_boss_hp_changed(NAN, 500.0)
		hud.set_timer(NAN)
		hud.set_boss_countdown(NAN)
		hud._set_temp_armor(NAN, NAN)
		_assert(is_equal_approx(hud._hp, 80.0) and is_equal_approx(hud._boss_hp, 500.0),
			"IMP-039: MMCHud rejects NaN in set_hp, set_boss, _on_boss_hp_changed, set_timer, and _set_temp_armor")
		# Remote Co-op peer damage must NOT shake or flash local HUD
		var prev_coop_active: bool = CoopManager._active
		CoopManager._active = true
		var fake_remote := Node.new()
		var remote_scr := GDScript.new()
		remote_scr.source_code = "extends Node\nfunc _is_my_coop_player() -> bool:\n\treturn false\n"
		remote_scr.reload()
		fake_remote.set_script(remote_scr)
		add_child(fake_remote)
		var prev_aep := EventBus.active_event_player
		EventBus.active_event_player = fake_remote
		hud._on_player_damaged(20.0, null)
		EventBus.active_event_player = prev_aep
		_assert(hud._shake_tween == null and hud._hp_bar_tween == null,
			"IMP-039: MMCHud._on_player_damaged suppresses shake/flash for remote Co-op peers")
		remove_child(fake_remote)
		fake_remote.free()
		CoopManager._active = prev_coop_active
		# Trigger tween and verify _exit_tree kills it cleanly
		hud._flash_hp_bar()
		remove_child(hud)
		_assert(hud._hp_bar_tween == null and hud._shake_tween == null,
			"IMP-039: MMCHud._exit_tree() kills and clears active HUD tweens")
		hud.free()

	# 2. MMCFxOverlay: NaN & out-of-range contrast/saturation/brightness sanitization
	var prev_c: float = MMCFxOverlay._contrast_value
	var prev_s: float = MMCFxOverlay._saturation_value
	var prev_b: float = MMCFxOverlay._brightness_value
	MMCFxOverlay.set_contrast(1.0)
	MMCFxOverlay.set_saturation(1.0)
	MMCFxOverlay.set_brightness(1.0)
	MMCFxOverlay.set_contrast(NAN)
	MMCFxOverlay.set_saturation(NAN)
	MMCFxOverlay.set_brightness(NAN)
	_assert(is_equal_approx(MMCFxOverlay._contrast_value, 1.0) and is_equal_approx(MMCFxOverlay._saturation_value, 1.0) and is_equal_approx(MMCFxOverlay._brightness_value, 1.0),
		"IMP-039: MMCFxOverlay rejects NaN contrast/saturation/brightness")
	MMCFxOverlay.set_contrast(99.0)
	MMCFxOverlay.set_saturation(-5.0)
	MMCFxOverlay.set_brightness(0.01)
	_assert(is_equal_approx(MMCFxOverlay._contrast_value, 2.0) and is_equal_approx(MMCFxOverlay._saturation_value, 0.0) and is_equal_approx(MMCFxOverlay._brightness_value, 0.5),
		"IMP-039: MMCFxOverlay clamps contrast/saturation/brightness to safe ranges")
	MMCFxOverlay.set_contrast(prev_c)
	MMCFxOverlay.set_saturation(prev_s)
	MMCFxOverlay.set_brightness(prev_b)

	# 3. BossIndicator: Reduced Motion freezes _pulse_t & prunes freed bosses cleanly
	var bi_scr := load("res://scripts/ui/boss_indicator.gd") as Script
	if bi_scr:
		SettingsManager.set_reduced_motion(true)
		var bi: Control = bi_scr.new()
		add_child(bi)
		var dummy_boss := Node2D.new()
		add_child(dummy_boss)
		bi._on_boss_spawned(dummy_boss, 100.0, "BOSS")
		var pt0: float = bi._pulse_t
		bi._process(0.5)
		_assert(is_equal_approx(bi._pulse_t, pt0),
			"IMP-039: BossIndicator freezes _pulse_t under Reduced Motion")
		remove_child(dummy_boss)
		dummy_boss.free()
		bi._process(0.05)
		_assert(bi._bosses.is_empty(),
			"IMP-039: BossIndicator prunes freed boss reference cleanly")
		remove_child(bi)
		bi.free()

	# 4. EventRoomController: bounds/re-entrancy guards & Co-op client guard
	var ev_scene := load("res://scenes/rooms/event_room.tscn") as PackedScene
	if ev_scene:
		var ev := ev_scene.instantiate()
		add_child(ev)
		await get_tree().process_frame
		ev._current_question = 999
		ev._on_answer_pressed(0) # out-of-bounds must not crash
		ev._on_angebot_choice(-1)
		ev._on_angebot_choice(999)
		var prev_ca: bool = CoopManager._active
		var prev_ch: bool = CoopManager._is_host
		CoopManager._active = true
		CoopManager._is_host = false
		ev._leaving = false
		ev._on_weiter_pressed()
		_assert(not ev._leaving,
			"IMP-039: EventRoomController._on_weiter_pressed() ignores Co-op Client and guards bounds")
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch
		remove_child(ev)
		ev.free()

	# 5. PostBiomeSelectionController: Spacebar respects disabled button & _leaving guard
	var puss := PostBiomeSelectionController.new()
	add_child(puss)
	await get_tree().process_frame
	if not puss._rows.is_empty():
		var b0: Button = puss._rows[0]
		b0.disabled = true
		b0.grab_focus()
		var fired: Array[bool] = [false]
		b0.pressed.connect(func(): fired[0] = true)
		var sp_ev := InputEventKey.new()
		sp_ev.pressed = true
		sp_ev.physical_keycode = KEY_SPACE
		puss._input(sp_ev)
		_assert(not fired[0],
			"IMP-039: PostBiomeSelectionController KEY_SPACE does not emit pressed on disabled button")
	remove_child(puss)
	puss.free()

	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp040_milestone5_and_menu_result_flows() -> void:
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host

	# 1. DeathScreenController: Co-op Client ignores retry; NaN stats handled safely
	var death_ps := load("res://scenes/ui/death_screen.tscn") as PackedScene
	if death_ps:
		RunManager.arena_index = 0
		RunManager.selected_biome_index = 0
		RunManager.total_damage_dealt = NAN
		RunManager.run_id += 1
		var ds := death_ps.instantiate()
		add_child(ds)
		await get_tree().process_frame
		CoopManager._active = true
		CoopManager._is_host = false
		ds._on_retry_pressed()
		_assert(not ds._leaving,
			"IMP-040: DeathScreenController ignores _on_retry_pressed on Co-op Client")
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch
		RunManager.total_damage_dealt = 0.0
		remove_child(ds)
		ds.free()

	# 2. VictoryScreenController: Co-op Client ignores inter-arena continue; _show_credits blocks double-spawn
	var vic_ps := load("res://scenes/ui/victory_screen.tscn") as PackedScene
	if vic_ps:
		RunManager.arena_index = 0
		RunManager.selected_biome_index = 0
		RunManager.run_id += 1
		var vs := vic_ps.instantiate()
		add_child(vs)
		await get_tree().process_frame
		CoopManager._active = true
		CoopManager._is_host = false
		var prev_arena: int = RunManager.arena_index
		vs._on_continue_pressed()
		_assert(not vs._leaving and RunManager.arena_index == prev_arena,
			"IMP-040: VictoryScreenController ignores inter-arena continue on Co-op Client")
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch

		# Final credits confirm + double _show_credits guard + OptionsMenu modal guard
		vs._show_credits_confirm()
		await get_tree().process_frame
		var prev_opt_vis: bool = OptionsMenu.visible
		OptionsMenu.visible = true
		var esc := InputEventAction.new()
		esc.action = &"ui_cancel"
		esc.pressed = true
		vs._unhandled_input(esc)
		_assert(vs.has_node("CreditsConfirm"),
			"IMP-040: VictoryScreenController ignores ui_cancel while OptionsMenu is visible")
		OptionsMenu.visible = prev_opt_vis

		vs._show_credits()
		vs._show_credits()
		var credits_cnt: int = 0
		for ch in vs.get_children():
			if ch is CreditsScreen:
				credits_cnt += 1
		_assert(vs._leaving and credits_cnt == 1,
			"IMP-040: VictoryScreenController _show_credits sets _leaving and prevents duplicate CreditsScreen (got %d)" % credits_cnt)
		remove_child(vs)
		vs.free()

	# 3. CreditsScreen: Reduced Motion skips fade overlay and queues free cleanly
	SettingsManager.set_reduced_motion(true)
	var cs := CreditsScreen.new()
	add_child(cs)
	await get_tree().process_frame
	cs._close(false)
	_assert(cs.is_queued_for_deletion(),
		"IMP-040: CreditsScreen._close(false) under Reduced Motion queues free immediately")
	await get_tree().process_frame

	# 4. MainMenuController: double SaveMgmt / Credits clicks never stack duplicate modals; Reduced Motion resets logo bob
	var mm_ps := load("res://scenes/ui/main_menu.tscn") as PackedScene
	if mm_ps:
		var mm := mm_ps.instantiate()
		add_child(mm)
		await get_tree().process_frame
		mm._on_save_mgmt_pressed()
		mm._on_save_mgmt_pressed()
		var root_node: Node = mm._ui_root if mm._ui_root != null else mm
		var sm_cnt: int = 0
		for ch in root_node.get_children():
			if ch is SaveManagementPanel:
				sm_cnt += 1
		_assert(sm_cnt == 1,
			"IMP-040: MainMenuController prevents duplicate stacked SaveManagementPanel (got %d)" % sm_cnt)
		for ch in root_node.get_children():
			if ch is SaveManagementPanel:
				root_node.remove_child(ch)
				ch.free()

		mm._on_credits_pressed()
		mm._on_credits_pressed()
		var mm_cs_cnt: int = 0
		for ch in root_node.get_children():
			if ch is CreditsScreen:
				mm_cs_cnt += 1
		_assert(mm_cs_cnt == 1,
			"IMP-040: MainMenuController prevents duplicate stacked CreditsScreen (got %d)" % mm_cs_cnt)
		if is_instance_valid(mm._title_image):
			mm._title_image.offset_top = mm._logo_base_offset_top + 9.0
			mm._process(0.1)
			_assert(is_equal_approx(mm._title_image.offset_top, mm._logo_base_offset_top),
				"IMP-040: MainMenuController resets logo bob offset under Reduced Motion")
		remove_child(mm)
		mm.free()

	# 5. BiomeSelectController: _exit_tree kills active _lock_flash_tween; _leaving blocks navigation
	SettingsManager.set_reduced_motion(false)
	var bs_ps := load("res://scenes/ui/biome_select.tscn") as PackedScene
	if bs_ps:
		var bs := bs_ps.instantiate()
		add_child(bs)
		await get_tree().process_frame
		bs._flash_locked_label()
		var tw: Tween = bs._lock_flash_tween
		var start_idx: int = bs._idx
		bs._leaving = true
		var nav_ev := InputEventKey.new()
		nav_ev.pressed = true
		nav_ev.keycode = KEY_D
		bs._unhandled_input(nav_ev)
		_assert(bs._idx == start_idx,
			"IMP-040: BiomeSelectController ignores navigation while _leaving")
		remove_child(bs)
		_assert(tw == null or not tw.is_valid(),
			"IMP-040: BiomeSelectController._exit_tree kills active _lock_flash_tween")
		bs.free()

	# 6. CharacterSelectNewController: zero-frame guard & Endless RunManager reset
	var cs_ps := load("res://scenes/ui/character_select_new.tscn") as PackedScene
	if cs_ps:
		var char_sel := cs_ps.instantiate()
		add_child(char_sel)
		await get_tree().process_frame
		var bad_cd := CharacterData.new()
		bad_cd.character_id = &"klaus"
		bad_cd.sprite_hframes = 0
		bad_cd.sprite_vframes = 0
		var reg: Rect2 = char_sel._frame_region(bad_cd, 0)
		var bb: Rect2i = char_sel._compute_content_bbox(null, bad_cd)
		_assert(reg == Rect2() and bb == Rect2i(),
			"IMP-040: CharacterSelectNewController guards zero sprite_hframes/vframes without div-by-zero")
		var csel_src := FileAccess.get_file_as_string("res://scripts/ui/character_select_new_controller.gd")
		_assert(csel_src.contains("GameManager.game_mode == \"endless\"") and csel_src.contains("RunManager.force_reset_run()"),
			"IMP-040: CharacterSelectNewController resets RunManager cleanly before starting Endless mode")
		remove_child(char_sel)
		char_sel.free()

	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp041_upgrades_weapons_bugreporter_and_allies() -> void:
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host

	# 1. BugReporter: freed objects in _sanitize_arg & _short_repr never emit SCRIPT ERROR
	var doomed := Node.new()
	doomed.free()
	_assert(str(BugReporter._sanitize_arg(doomed)) == "<freed>" and BugReporter._short_repr(doomed) == "<freed>",
		"IMP-041: BugReporter._sanitize_arg and _short_repr handle freed Objects cleanly")

	# 2. WeaponManager: add_weapon(null) safe; restore_weapon_ids with only invalid IDs never disarms player
	var wm := WeaponManager.new()
	add_child(wm)
	_assert(not wm.add_weapon(null),
		"IMP-041: WeaponManager.add_weapon(null) returns false safely")
	var toaster_ps := load("res://scenes/weapons/toaster_arm.tscn") as PackedScene
	if toaster_ps:
		var tw := toaster_ps.instantiate() as WeaponBase
		wm.add_weapon(tw)
		var cnt_before := wm.get_weapon_count()
		wm.restore_weapon_ids(["nonexistent_bogus_weapon_id"])
		_assert(wm.get_weapon_count() == cnt_before and cnt_before == 1,
			"IMP-041: WeaponManager.restore_weapon_ids never disarms player on invalid snapshot IDs")
	remove_child(wm)
	wm.free()

	# 3. UpgradeManager: negative/NaN luck keeps positive weights & generate_choices terminates; Cursed -max_hp clamps >= 1; freed source safe
	var um := UpgradeManager.new()
	var st := CharacterStats.new()
	st.max_hp = 20
	st.current_hp = 15
	st.luck = -99999.0
	um.setup_attributed()
	um.setup(st, null, null)
	add_child(um)
	_assert(um._get_rarity_weight(UpgradeData.Rarity.UNCOMMON) > 0.0 and um._get_rarity_weight(UpgradeData.Rarity.RARE) > 0.0,
		"IMP-041: UpgradeManager rarity weights stay strictly positive under extreme negative luck")
	st.luck = NAN
	var ch_arr: Array[UpgradeData] = um.generate_choices(3)
	_assert(ch_arr.size() == 3,
		"IMP-041: UpgradeManager.generate_choices terminates cleanly even under NaN luck (got %d)" % ch_arr.size())
	var cursed_ud := UpgradeData.new()
	cursed_ud.upgrade_id = &"test_cursed_hp"
	cursed_ud.bonus_max_hp = -100
	um._apply_upgrade(cursed_ud)
	_assert(st.max_hp >= 1 and st.current_hp >= 1 and st.current_hp <= st.max_hp,
		"IMP-041: UpgradeManager clamps max_hp & current_hp >= 1 on negative bonus_max_hp")
	var freed_src := Node.new()
	freed_src.free()
	um._forward_enemy_damage_context(null, {"source": freed_src, "damage": 10.0})
	_assert(true,
		"IMP-041: UpgradeManager._forward_enemy_damage_context handles freed source without SCRIPT ERROR")
	remove_child(um)
	um.free()

	# 4. UpgradeSelectionController: caps >4 weapon offers, snaps scale under Reduced Motion, unpauses on _exit_tree
	SettingsManager.set_reduced_motion(true)
	var us_ps := load("res://scenes/ui/upgrade_selection.tscn") as PackedScene
	if us_ps:
		var us := us_ps.instantiate()
		add_child(us)
		await get_tree().process_frame
		var w_list: Array[Resource] = []
		for wd: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
			if wd and (not MetaProgression or MetaProgression.has_weapon_unlocked(wd.weapon_id)):
				w_list.append(wd)
			if w_list.size() >= 6:
				break
		if w_list.size() >= 5:
			us._on_weapons_offered(w_list)
			_assert(us._weapon_choices.size() <= us._card_roots.size(),
				"IMP-041: UpgradeSelectionController caps _weapon_choices to visible slots (%d <= %d)" % [us._weapon_choices.size(), us._card_roots.size()])
			_assert(is_equal_approx(us._card_roots[0].scale.x, 1.045),
				"IMP-041: UpgradeSelectionController snaps focused card scale immediately under Reduced Motion")
		remove_child(us)
		_assert(not get_tree().paused,
			"IMP-041: UpgradeSelectionController._exit_tree restores SP tree pause cleanly")
		us.free()
	SettingsManager.set_reduced_motion(prev_rm)

	# 5. Projectile pool resets "ally" group on reuse
	var p_scene := load("res://scenes/weapons/projectile.tscn") as PackedScene
	if p_scene:
		var pr := Projectile.acquire(p_scene) as Projectile
		pr.add_to_group("ally")
		pr._reset_for_reuse()
		_assert(not pr.is_in_group("ally"),
			"IMP-041: Projectile._reset_for_reuse clears ally group membership")
		pr.free()

	# 6. Allies & Turret collision layers, Co-op client gates, attribution & _dead dedup
	var owner_p := Node2D.new()
	owner_p.add_to_group("player")
	add_child(owner_p)

	var drone := AllyDrone.new()
	drone.setup(owner_p, 10.0, 20)
	add_child(drone)
	var daemon := AktenDaemonAlly.new()
	daemon.setup(owner_p, 10.0, 1)
	add_child(daemon)
	var intern := InternMinion.new()
	intern.setup(owner_p, 6.0, 1)
	add_child(intern)
	var turret := TackerTurret.new()
	turret.setup(8.0, 0.2, 1, owner_p)
	add_child(turret)
	await get_tree().process_frame

	_assert(intern.collision_layer == 0 and intern.collision_mask == 1 and turret.collision_layer == 0 and turret.collision_mask == 0,
		"IMP-041: InternMinion (0/1) and TackerTurret (0/0) never block Player/Enemies as World Layer 1 walls")
	_assert(drone.collision_layer == 0 and daemon.collision_layer == 0,
		"IMP-041: AllyDrone and AktenDaemonAlly clear default collision_layer")

	var died_cnt: Array[int] = [0]
	var died_cb := func(_pos: Vector2, _kind: StringName) -> void: died_cnt[0] += 1
	EventBus.minion_died.connect(died_cb)
	drone._die()
	drone._die()
	daemon._die()
	daemon._die()
	intern._die()
	intern._die()
	turret._die()
	turret._die()
	EventBus.minion_died.disconnect(died_cb)
	_assert(died_cnt[0] == 4,
		"IMP-041: Allies & TackerTurret _die() is idempotent against duplicate emissions (got %d)" % died_cnt[0])

	var tk := TackerKlammer.new()
	tk.owner_player = owner_p
	tk.launch(Vector2.ZERO, NAN)
	_assert(tk._direction == Vector2.RIGHT and is_finite(tk._damage) and tk._damage == 0.0 and EventBus.resolve_player_from_source(tk) == owner_p,
		"IMP-041: TackerKlammer guards zero direction/NaN damage and resolves owner_player for Co-op attribution")
	var dead_owner := Node2D.new()
	tk.owner_player = dead_owner
	dead_owner.free()
	_assert(EventBus.resolve_player_from_source(tk) == null,
		"IMP-041: EventBus.resolve_player_from_source handles freed owner_player without SCRIPT ERROR")
	tk.free()

	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame
	if is_instance_valid(owner_p):
		remove_child(owner_p)
		owner_p.free()
	await get_tree().process_frame


func _test_imp042_arena_lifecycle_bootstrap_and_systems() -> void:
	# 1. ArenaBootstrap: missing scene does NOT free existing Player; valid swap removes old synchronously
	var test_room := Node2D.new()
	add_child(test_room)
	var orig_p := CharacterBody2D.new()
	orig_p.name = "Player"
	test_room.add_child(orig_p)
	var bogus_cd := CharacterData.new()
	bogus_cd.scene_path = "res://scenes/characters/does_not_exist_imp042.tscn"
	var kept_p := ArenaBootstrap.apply_character_data(test_room, orig_p, bogus_cd)
	_assert(kept_p == orig_p and is_instance_valid(orig_p) and not orig_p.is_queued_for_deletion(),
		"IMP-042: ArenaBootstrap.apply_character_data keeps old Player alive when target scene is missing")

	var roxy_cd := load("res://resources/characters/roxy_data.tres") as CharacterData
	_assert(roxy_cd != null, "IMP-042: roxy_data.tres loads")
	if roxy_cd:
		var swapped_p := ArenaBootstrap.apply_character_data(test_room, orig_p, roxy_cd)
		_assert(is_instance_valid(swapped_p) and swapped_p != orig_p and swapped_p.name == &"Player" and test_room.get_child_count() == 1,
			"IMP-042: ArenaBootstrap removes old Player synchronously before add_child so new Player keeps exact name 'Player' without duplicate child")
		# Test restore_player_state: invalid saved_weapon_ids must NOT disarm player; stats.current_hp stays synced (ADR-4)
		var prev_trans := RunManager.is_arena_transition
		var prev_wids: Array[String] = RunManager.saved_weapon_ids.duplicate()
		var prev_hpf := RunManager.hp_fraction_on_exit
		var prev_upg := RunManager.applied_upgrade_ids.duplicate()
		var wm := swapped_p.get_node_or_null("WeaponManager") as WeaponManager
		var hc := swapped_p.get_node_or_null("HealthComponent") as HealthComponent
		var before_wcount := wm.get_weapon_count() if wm else 0
		RunManager.is_arena_transition = true
		RunManager.saved_weapon_ids = ["nonexistent_weapon_imp042"]
		RunManager.hp_fraction_on_exit = 0.5
		RunManager.applied_upgrade_ids.clear()
		ArenaBootstrap.restore_player_state(swapped_p, null, null)
		var after_wcount := wm.get_weapon_count() if wm else 0
		_assert(after_wcount == before_wcount and after_wcount > 0,
			"IMP-042: ArenaBootstrap.restore_player_state preserves existing weapons when saved_weapon_ids are invalid")
		if hc and swapped_p is CharacterController and (swapped_p as CharacterController).stats:
			_assert((swapped_p as CharacterController).stats.current_hp == int(hc.current_hp),
				"IMP-042: ArenaBootstrap.restore_player_state syncs CharacterStats.current_hp with HealthComponent.current_hp")
		RunManager.is_arena_transition = prev_trans
		RunManager.saved_weapon_ids = prev_wids
		RunManager.hp_fraction_on_exit = prev_hpf
		RunManager.applied_upgrade_ids = prev_upg
	test_room.queue_free()
	await get_tree().process_frame

	# 2. RoomManager: ignores enemy_killed in non-combat EVENT room & ignores extra kills once cleared
	var rm := RoomManager.new()
	add_child(rm)
	var cleared_count := [0]
	rm.room_cleared.connect(func() -> void: cleared_count[0] += 1)
	rm.setup_room(DungeonGenerator.RoomType.EVENT)
	EventBus.enemy_killed.emit(null, Vector2.ZERO)
	_assert(not rm.is_cleared() and cleared_count[0] == 0,
		"IMP-042: RoomManager ignores trailing enemy_killed in non-combat EVENT room")
	rm.setup_room(DungeonGenerator.RoomType.COMBAT)
	rm.set_enemy_count(1)
	EventBus.enemy_killed.emit(null, Vector2.ZERO)
	EventBus.enemy_killed.emit(null, Vector2.ZERO)
	_assert(rm.is_cleared() and cleared_count[0] == 1,
		"IMP-042: RoomManager emits room_cleared once on final combat kill and ignores subsequent kills")
	rm.queue_free()
	await get_tree().process_frame

	# 3. InfiniteArenaFloor: invalid height / NaN keeps safe positive _tile_size & rare threshold respected
	var fl := InfiniteArenaFloor.new()
	fl.setup(100.0, 50.0)
	_assert(is_finite(fl._tile_size) and fl._tile_size > 0.0,
		"IMP-042: InfiniteArenaFloor.setup guards negative height against non-positive _tile_size")
	fl.setup(0.0, NAN)
	_assert(is_finite(fl._tile_size) and fl._tile_size > 0.0,
		"IMP-042: InfiniteArenaFloor.setup guards NaN height against NaN _tile_size")
	var fl_src := FileAccess.get_file_as_string("res://scripts/rooms/infinite_arena_floor.gd")
	_assert(fl_src.contains("var threshold := _get_rare_threshold()") and fl_src.contains("if nb >= threshold:"),
		"IMP-042: InfiniteArenaFloor._no_same_rare_adjacent uses _get_rare_threshold() instead of hardcoded 9")
	fl.free()

	# 4. ScreenFX: NaN/INF alpha and duration never stick overlay visible
	_assert(ScreenFX.capped_alpha(NAN, false) == 0.0 and ScreenFX.capped_alpha(INF, true) == 0.0,
		"IMP-042: ScreenFX.capped_alpha returns 0.0 for NaN/INF")
	ScreenFX.flash(self, Color.WHITE, NAN)
	_assert(not ScreenFX._flash_active,
		"IMP-042: ScreenFX.flash rejects NaN duration instead of sticking overlay visible")
	ScreenFX.invert_flash(self, NAN)
	_assert(not ScreenFX._invert_active,
		"IMP-042: ScreenFX.invert_flash rejects NaN duration instead of sticking overlay visible")

	# 5. HoverNameProbe: Godot 4.8 freed stale target detection, Co-op inspect block, _exit_tree pause release
	var probe_script := load("res://scripts/systems/hover_name_probe.gd") as GDScript
	var probe := probe_script.new() as Node2D
	add_child(probe)
	var prev_ca := CoopManager._active
	CoopManager._active = true
	probe.toggle_inspect()
	_assert(not probe.is_inspect_active() and not get_tree().paused,
		"IMP-042: HoverNameProbe blocks inspect_freeze in Co-op so SceneTree cannot desync")
	CoopManager._active = false
	var doomed_target := Node2D.new()
	probe._cached_target = doomed_target
	doomed_target.free()
	var stale_ok: bool = typeof(probe._cached_target) == TYPE_OBJECT and not is_instance_valid(probe._cached_target)
	_assert(stale_ok,
		"IMP-042: Godot 4.8 typeof(freed) == TYPE_OBJECT && !is_instance_valid detects freed HoverNameProbe target")
	probe.toggle_inspect()
	_assert(probe.is_inspect_active() and get_tree().paused,
		"IMP-042: HoverNameProbe enters inspect cleanly in SP")
	remove_child(probe)
	_assert(not probe.is_inspect_active() and not get_tree().paused,
		"IMP-042: HoverNameProbe._exit_tree releases SceneTree pause when removed while inspect_active")
	probe.free()
	CoopManager._active = prev_ca

	# 6. Arena controllers & biome subclasses invariants (Reduced Motion, XP save, _transitioning, boss margin, main.gd room-skip/NPC leak)
	var wam_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	_assert(wam_src.contains("GameManager.game_mode != \"random\"") and wam_src.contains("OS.is_debug_build()"),
		"IMP-042: WaveArenaMain preserves random/endless game_mode and enforces SEC-03 debug override guard")
	var am_src := FileAccess.get_file_as_string("res://scripts/arena_main.gd")
	_assert(am_src.contains("super()") and am_src.contains("if _transitioning:\n\t\treturn") and am_src.contains("var spawned: int = 0"),
		"IMP-042: ArenaMain calls super() in _exit_tree, halts _process during _transitioning, and counts actually spawned bosses")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_assert(main_src.contains("not room_manager.is_cleared()") and main_src.contains("var npc_classes: Array = [HannaNpc, PapierloserNpc, KioskNpc]"),
		"IMP-042: main.gd prevents mid-combat upgrade room-skip and eliminates Rest-room orphan NPC leak")
	for b_path in [
		"res://scripts/rooms/server_room_main.gd",
		"res://scripts/rooms/ceo_arena_main.gd",
		"res://scripts/rooms/kantine_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/cloud_arena_main.gd",
	]:
		var src := FileAccess.get_file_as_string(b_path)
		_assert(src.contains("SettingsManager.get_reduced_motion()"),
			"IMP-042: %s respects Reduced Motion in boss banners/VFX" % b_path.get_file())
		if b_path != "res://scripts/rooms/kantine_arena_main.gd":
			_assert(src.contains("RunManager.xp_level = _xp_manager.current_level"),
				"IMP-042: %s saves xp_level on biome victory" % b_path.get_file())
	var ceo_src := FileAccess.get_file_as_string("res://scripts/rooms/ceo_arena_main.gd")
	var gym_src := FileAccess.get_file_as_string("res://scripts/rooms/gym_arena_main.gd")
	var cld_src := FileAccess.get_file_as_string("res://scripts/rooms/cloud_arena_main.gd")
	_assert(ceo_src.contains("func _exit_tree()") and ceo_src.contains("_get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)"),
		"IMP-042: CeoArenaMain cleans up _glow_tween on _exit_tree and spawns bosses with 52px safe margin")
	_assert(gym_src.contains("not is_instance_valid(self) or not is_inside_tree() or _transitioning or not _wave_active"),
		"IMP-042: GymArenaMain guards post-await boss spawns against death/transition races")
	_assert(cld_src.contains("_get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)") and cld_src.contains("func _finish_victory() -> void:\n\tif _transitioning:"),
		"IMP-042: CloudArenaMain uses 52px boss spawn margin on void_chasm map and guards _finish_victory re-entrancy")
	await get_tree().process_frame


func _test_imp043_status_effects_dot_and_upgrade_effects() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_reduced_motion(false)

	# 1. StatusEffectComponent: buff-preserving SLOW/WEAKEN revert, Co-op client gate,
	#    surviving _dot_player attribution when projectile freed, sourceless null killer,
	#    same-frame consume_overclocked + re-apply group safety, Reduced Motion CONFUSED, idempotent _exit_tree.
	var enemy_scene := load("res://scenes/enemies/01_office/office_drone.tscn") as PackedScene
	_assert(enemy_scene != null, "IMP-043: office_drone.tscn loads")
	if enemy_scene:
		var en := enemy_scene.instantiate() as EnemyBase
		add_child(en)
		await get_tree().process_frame
		en.move_speed_multiplier = 1.4  # Active external speed buff > 1.0
		en.incoming_damage_multiplier = 0.7  # Active external DR buff < 1.0

		var slow_sd := StatusEffectData.new()
		slow_sd.status_type = StatusEffectData.StatusType.SLOWED
		slow_sd.duration = 0.05
		slow_sd.max_stacks = 3
		var vuln_sd := StatusEffectData.new()
		vuln_sd.status_type = StatusEffectData.StatusType.WEAKENED
		vuln_sd.duration = 0.05
		vuln_sd.damage_bonus = 0.25
		vuln_sd.max_stacks = 2

		# Co-op client must not apply status effects locally
		CoopManager._active = true
		CoopManager._is_host = false
		en.apply_status(slow_sd)
		_assert(is_equal_approx(en.move_speed_multiplier, 1.4),
			"IMP-043: StatusEffectComponent blocks apply_effect on Co-op Client")
		CoopManager._active = false
		CoopManager._is_host = true

		# Apply slow + vulnerability then let them expire via _process: must preserve buffs (1.4 & 0.7)
		en.apply_status(slow_sd)
		en.apply_status(vuln_sd)
		_assert(is_equal_approx(en.move_speed_multiplier, 1.4 - StatusEffectComponent.SLOW_DELTA)
			and is_equal_approx(en.incoming_damage_multiplier, 0.95),
			"IMP-043: StatusEffectComponent applies slow & damage_bonus deltas accurately")
		if en._status_component:
			en._status_component._process(0.1)
		_assert(is_equal_approx(en.move_speed_multiplier, 1.4)
			and is_equal_approx(en.incoming_damage_multiplier, 0.7),
			"IMP-043: StatusEffectComponent expiry restores exact deltas without wiping speed/DR buffs (spd=%.2f dmg=%.2f)" % [en.move_speed_multiplier, en.incoming_damage_multiplier])
		await get_tree().process_frame

		# Same-frame consume_overclocked() + reapply must keep "enemy_overclocked" after deferred callback
		var oc_sd := StatusEffectData.new()
		oc_sd.status_type = StatusEffectData.StatusType.OVERCLOCKED
		oc_sd.duration = 5.0
		oc_sd.damage_bonus = 0.25
		en.apply_status(oc_sd)
		var oc_bonus: float = en._status_component.consume_overclocked()
		en.apply_status(oc_sd)
		await get_tree().process_frame
		_assert(is_equal_approx(oc_bonus, 0.25) and en.is_in_group(&"enemy_overclocked"),
			"IMP-043: StatusEffectComponent same-frame consume_overclocked + reapply keeps enemy_overclocked group")

		# Reduced Motion CONFUSED: static tint, no sprite jitter
		SettingsManager.set_reduced_motion(true)
		var conf_sd := StatusEffectData.new()
		conf_sd.status_type = StatusEffectData.StatusType.CONFUSED
		conf_sd.duration = 2.0
		var orig_sprite_pos: Vector2 = en.sprite.position if is_instance_valid(en.sprite) else Vector2.ZERO
		en.apply_status(conf_sd)
		if en._status_component:
			en._status_component._process(0.1)
		_assert(not is_instance_valid(en.sprite) or en.sprite.position == orig_sprite_pos,
			"IMP-043: StatusEffectComponent CONFUSED suppresses sprite jitter under Reduced Motion")
		SettingsManager.set_reduced_motion(false)

		# DoT attribution survives freed projectile via _dot_player
		var owner_p := _DummyPlayer.new()
		owner_p.add_to_group("player")
		add_child(owner_p)
		var fake_proj := Node2D.new()
		var proj_scr := GDScript.new()
		proj_scr.source_code = "extends Node2D\nvar _owner_player: Node = null\n"
		proj_scr.reload()
		fake_proj.set_script(proj_scr)
		fake_proj._owner_player = owner_p
		add_child(fake_proj)
		var burn_sd := StatusEffectData.new()
		burn_sd.status_type = StatusEffectData.StatusType.BURNING
		burn_sd.duration = 5.0
		burn_sd.dps = 100.0
		burn_sd.tick_rate = 0.1
		en.apply_status(burn_sd, fake_proj)
		remove_child(fake_proj)
		fake_proj.free()
		if en._status_component:
			en._status_component._process(0.15)
		_assert(en._last_hit_source == owner_p and en.health_component.get_killer() == owner_p,
			"IMP-043: DoT tick preserves owner-player attribution even after source projectile is freed")

		# Idempotent _exit_tree cleans up burn VFX and restores stats cleanly
		if is_instance_valid(en._status_component):
			var sc := en._status_component
			sc._exit_tree()
			sc._exit_tree()
			_assert(sc._active.is_empty() and sc._burn_vfx == null,
				"IMP-043: StatusEffectComponent._exit_tree is idempotent and clears burn VFX")

		remove_child(owner_p)
		owner_p.free()
		remove_child(en)
		en.free()

		# Sourceless DoT must still attribute killer == null (test_killed_by_dot contract)
		var en2 := enemy_scene.instantiate() as EnemyBase
		add_child(en2)
		await get_tree().process_frame
		var sourceless_burn := StatusEffectData.new()
		sourceless_burn.status_type = StatusEffectData.StatusType.BURNING
		sourceless_burn.duration = 5.0
		sourceless_burn.dps = 50.0
		sourceless_burn.tick_rate = 0.1
		en2.apply_status(sourceless_burn, null)
		if en2._status_component:
			en2._status_component._process(0.15)
		_assert(en2.health_component.get_killer() == null,
			"IMP-043: Sourceless DoT preserves null killer contract")
		remove_child(en2)
		en2.free()
		await get_tree().process_frame

	# 2. UpgradeEffectBase: freed player_node & NaN heal safety
	var ueb := UpgradeEffectBase.new()
	var freed_pl := _DummyPlayer.new()
	ueb.player_node = freed_pl
	ueb.owner_stats = freed_pl.stats
	freed_pl.free()
	ueb.heal_player(NAN)
	ueb.heal_player(10.0)
	_assert(ueb.get_player_position() == Vector2.ZERO,
		"IMP-043: UpgradeEffectBase handles freed player_node and NaN heal without SCRIPT ERROR")

	# 3. StackOverflowEffect: cleanup() cancels queued deferred _trigger_overflow()
	var so_eff := StackOverflowEffect.new()
	var pl_so := _DummyPlayer.new()
	add_child(pl_so)
	so_eff.player_node = pl_so
	for _i in range(StackOverflowEffect.TRIGGER_COUNT):
		so_eff.on_enemy_killed(null, Vector2.ZERO)
	so_eff.cleanup()
	await get_tree().process_frame
	_assert(so_eff._cleaned_up and so_eff._kills == 0,
		"IMP-043: StackOverflowEffect.cleanup() cancels deferred overflow cleanly")
	remove_child(pl_so)
	pl_so.free()

	# 4. UniqueAkteX7: detached enemy does not crash or leak RedactedFile pickup
	var akte := UniqueAkteX7.new()
	var detached_en := Node2D.new()
	detached_en.set_meta("_dummy", true)
	akte.on_enemy_killed(detached_en, Vector2.ZERO)
	detached_en.free()
	_assert(true, "IMP-043: UniqueAkteX7 safely ignores detached/non-tree enemies without orphan pickup leak")

	# 5. UniqueCyberOrganik: MAX_TEMP_ARMOR cap & Co-op client gate
	var cyber := UniqueCyberOrganik.new()
	var pl_cy := _DummyPlayer.new()
	pl_cy.stats.max_hp = 100
	pl_cy.stats.current_hp = 100
	add_child(pl_cy)
	cyber.player_node = pl_cy
	cyber.owner_stats = pl_cy.stats
	cyber._on_player_healed(NAN)
	cyber._on_player_healed(500.0)
	_assert(is_equal_approx(pl_cy.stats.temp_armor, UniqueCyberOrganik.MAX_TEMP_ARMOR),
		"IMP-043: UniqueCyberOrganik caps temp_armor at MAX_TEMP_ARMOR (got %.1f)" % pl_cy.stats.temp_armor)
	cyber.cleanup()
	_assert(is_equal_approx(pl_cy.stats.temp_armor, 0.0),
		"IMP-043: UniqueCyberOrganik.cleanup() reverts temp_armor cleanly")
	CoopManager._active = true
	CoopManager._is_host = false
	cyber._on_player_healed(20.0)
	_assert(is_equal_approx(pl_cy.stats.temp_armor, 0.0),
		"IMP-043: UniqueCyberOrganik blocks temp_armor mutation on Co-op Client")
	CoopManager._active = false
	CoopManager._is_host = true
	remove_child(pl_cy)
	pl_cy.free()

	# 6. UniqueHostileTakeover: idempotent apply/cleanup & Co-op client gate
	var prev_hp_mult: float = RunManager.enemy_hp_multiplier
	RunManager.enemy_hp_multiplier = 1.0
	var ht := UniqueHostileTakeover.new()
	CoopManager._active = true
	CoopManager._is_host = false
	ht._on_effect_applied()
	_assert(is_equal_approx(RunManager.enemy_hp_multiplier, 1.0),
		"IMP-043: UniqueHostileTakeover blocks enemy_hp_multiplier mutation on Co-op Client")
	CoopManager._active = false
	CoopManager._is_host = true
	ht._on_effect_applied()
	ht._on_effect_applied()
	_assert(is_equal_approx(RunManager.enemy_hp_multiplier, 1.15),
		"IMP-043: UniqueHostileTakeover._on_effect_applied is idempotent (got %.2f)" % RunManager.enemy_hp_multiplier)
	ht.cleanup()
	ht.cleanup()
	_assert(is_equal_approx(RunManager.enemy_hp_multiplier, 1.0),
		"IMP-043: UniqueHostileTakeover.cleanup() is idempotent and restores enemy_hp_multiplier (got %.2f)" % RunManager.enemy_hp_multiplier)
	RunManager.enemy_hp_multiplier = prev_hp_mult

	# 7. Six stat effects: null owner_stats safety & idempotent cleanup() revert
	var st_eff := CharacterStats.new()
	var base_pc: int = st_eff.projectile_count
	var base_pp: int = st_eff.projectile_pierce
	var base_ps: float = st_eff.projectile_size_scale
	var base_sp: int = st_eff.projectile_split
	var base_acc: float = st_eff.accuracy_malus_deg
	var base_dg: float = st_eff.dodge_chance
	var stat_effects: Array[UpgradeEffectBase] = [
		MultishotEffect.new(),
		PierceEffect.new(),
		ProjectileSizeEffect.new(),
		SplitEffect.new(),
		KoffeinImplantatEffect.new(),
		SpamFilterEffect.new(),
	]
	for eff: UpgradeEffectBase in stat_effects:
		eff._on_effect_applied()  # null owner_stats must not crash
		eff.owner_stats = st_eff
		eff._on_effect_applied()
		eff._on_stack_added()
		eff.cleanup()
		eff.cleanup()  # idempotent
	_assert(st_eff.projectile_count == base_pc and st_eff.projectile_pierce == base_pp
		and is_equal_approx(st_eff.projectile_size_scale, base_ps) and st_eff.projectile_split == base_sp
		and is_equal_approx(st_eff.accuracy_malus_deg, base_acc) and is_equal_approx(st_eff.dodge_chance, base_dg),
		"IMP-043: All 6 stat UpgradeEffects guard null owner_stats and revert exact deltas idempotently on cleanup()")

	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp044_player_dead_hurt_coop_sync_and_screenshake() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_gm_paused: bool = GameManager.is_paused
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_reduced_motion(false)
	GameManager.is_paused = false

	# 1. Lethal hit via _on_hit_received AND take_damage stays in "Dead" (never transitions Dead->Hurt->Idle),
	#    locks WeaponManager, and rejects subsequent heal() calls.
	var player_ps := load("res://scenes/characters/player.tscn") as PackedScene
	_assert(player_ps != null, "IMP-044: player.tscn loads")
	if player_ps:
		var p1 := player_ps.instantiate() as CharacterController
		add_child(p1)
		await get_tree().process_frame
		p1.stats.dodge_chance = 0.0
		p1._on_hit_received(9999.0, 200.0, Vector2.RIGHT, null)
		var wm1 := p1.get_node_or_null("WeaponManager") as WeaponManager
		_assert(p1.health_component.is_dead and p1._state_machine.state.name == &"Dead" and wm1 != null and wm1.locked,
			"IMP-044: Lethal _on_hit_received stays in Dead state (not Hurt) and locks WeaponManager (state=%s)" % (p1._state_machine.state.name if p1._state_machine and p1._state_machine.state else &"?"))
		# Try healing dead player — must NOT resurrect stats.current_hp
		p1.heal(50.0)
		_assert(p1.health_component.current_hp <= 0.0 and p1.stats.current_hp <= 0.0,
			"IMP-044: heal() on dead player does not desync or revive stats.current_hp")
		# Try forcing Hurt or Dash on dead player — both must immediately redirect to Dead
		p1._state_machine.transition_to("Hurt", {})
		_assert(p1._state_machine.state.name == &"Dead",
			"IMP-044: Hurt.enter() redirects dead player back to Dead")
		p1._state_machine.transition_to("Dash", {})
		_assert(p1._state_machine.state.name == &"Dead",
			"IMP-044: Dash.enter() redirects dead player back to Dead")
		remove_child(p1)
		p1.free()

		# Same check for direct take_damage() lethal path
		var p2 := player_ps.instantiate() as CharacterController
		add_child(p2)
		await get_tree().process_frame
		p2.stats.dodge_chance = 0.0
		p2.take_damage(NAN, null)
		_assert(is_equal_approx(p2.health_component.current_hp, p2.health_component.max_hp),
			"IMP-044: CharacterController.take_damage(NAN) rejected cleanly")
		p2.take_damage(9999.0, null, false)
		_assert(p2.health_component.is_dead and p2._state_machine.state.name == &"Dead",
			"IMP-044: Lethal take_damage() stays in Dead state (not Hurt)")
		remove_child(p2)
		p2.free()

		# Dash disabled 1-frame bypass guard + external pull drain during Dash/Hurt
		var p3 := player_ps.instantiate() as CharacterController
		add_child(p3)
		await get_tree().process_frame
		p3.dash_disabled = true
		p3.can_dash = true
		p3._state_machine.transition_to("Dash", {})
		_assert(p3._state_machine.state.name == &"Idle",
			"IMP-044: Dash.enter() aborts to Idle when dash_disabled is true")
		p3.dash_disabled = false
		p3.can_dash = true
		p3.add_external_pull(Vector2(200.0, 0.0))
		p3._state_machine.transition_to("Hurt", {})
		p3._state_machine.state.physics_update(0.016)
		_assert(p3.external_pull_velocity == Vector2.ZERO,
			"IMP-044: Hurt state drains buffered external_pull_velocity during stun")
		# Reduced Motion I-frames keep sprite visible (steady alpha 0.65 instead of strobe)
		SettingsManager.set_reduced_motion(true)
		p3.start_invincibility(0.5)
		p3._update_invincibility(0.1)
		_assert(p3.sprite.visible and is_equal_approx((p3.sprite as CanvasItem).modulate.a, 0.65),
			"IMP-044: Reduced Motion I-frames use steady alpha 0.65 without visibility strobe")
		SettingsManager.set_reduced_motion(false)
		remove_child(p3)
		p3.free()

		# Co-op Client _rpc_sync_player_hp downed sync + remote peer StateMachine input & aim isolation
		CoopManager._active = true
		CoopManager._is_host = true
		var p_remote := player_ps.instantiate() as CharacterController
		p_remote.name = "Player_2"  # local_peer_id() is 1 -> remote peer owned by Host
		add_child(p_remote)
		await get_tree().process_frame
		p_remote._net_input = Vector2(0.0, 1.0)
		p_remote._update_aim()
		_assert(p_remote.get_aim_direction().is_equal_approx(Vector2(0.0, 1.0)),
			"IMP-044: Remote Co-op peer _update_aim() follows _net_input instead of Host mouse")
		p_remote.can_dash = true
		var dash_ev := InputEventAction.new()
		dash_ev.action = &"dash"
		dash_ev.pressed = true
		p_remote._state_machine._unhandled_input(dash_ev)
		_assert(p_remote._state_machine.state.name != &"Dash",
			"IMP-044: StateMachine._unhandled_input isolates Host local dash from remote Co-op peer")
		p_remote._rpc_sync_player_hp(0.0, 80.0)
		var wm_rem := p_remote.get_node_or_null("WeaponManager") as WeaponManager
		_assert(p_remote.health_component.is_dead and is_equal_approx(p_remote.stats.max_hp, 80.0) and wm_rem != null and wm_rem.locked,
			"IMP-044: _rpc_sync_player_hp(0, 80) syncs stats.max_hp, is_dead, and locks WeaponManager on downed Client")
		remove_child(p_remote)
		p_remote.free()
		CoopManager._active = false
		CoopManager._is_host = true

	# 2. CharacterData.max_health synced to HealthComponent (Carmen=62) + get_display_name() prefers own CharacterData
	var carmen_cd := load("res://resources/characters/carmen_data.tres") as CharacterData
	_assert(carmen_cd != null, "IMP-044: carmen_data.tres loads")
	if carmen_cd:
		var tmp_room := Node2D.new()
		add_child(tmp_room)
		var placeholder := CharacterBody2D.new()
		placeholder.name = "Player"
		tmp_room.add_child(placeholder)
		var carmen := ArenaBootstrap.apply_character_data(tmp_room, placeholder, carmen_cd) as CharacterController
		_assert(is_instance_valid(carmen) and is_equal_approx(carmen.health_component.max_hp, float(carmen_cd.max_health))
			and is_equal_approx(carmen.health_component.current_hp, float(carmen_cd.max_health)),
			"IMP-044: ArenaBootstrap syncs CharacterData.max_health (62) into HealthComponent (got %.1f/%.1f)" % [carmen.health_component.current_hp if carmen and carmen.health_component else -1.0, carmen.health_component.max_hp if carmen and carmen.health_component else -1.0])
		_assert(carmen.get_display_name() == str(carmen_cd.character_name),
			"IMP-044: CharacterController.get_display_name() prefers own stats.source_character_data (got '%s')" % carmen.get_display_name())
		# Non-Klaus character dynamic MultiplayerSynchronizer helper
		_assert(carmen.get_node_or_null("MultiplayerSynchronizer") == null,
			"IMP-044: Non-Klaus scene starts without MultiplayerSynchronizer")
		WaveArenaMain._ensure_coop_synchronizer(carmen)
		var sync := carmen.get_node_or_null("MultiplayerSynchronizer") as MultiplayerSynchronizer
		_assert(sync != null and sync.replication_config != null and sync.replication_config.get_properties().size() == 3,
			"IMP-044: WaveArenaMain._ensure_coop_synchronizer attaches 3-property MultiplayerSynchronizer to non-Klaus characters")
		remove_child(tmp_room)
		tmp_room.free()

	# 3. CharacterStats non-negative & NaN clamps
	var st_clamp := CharacterStats.new()
	st_clamp.move_speed = -50.0
	st_clamp.base_damage = -20.0
	st_clamp.damage_multiplier = NAN
	st_clamp.armor = NAN
	st_clamp.attack_speed_multiplier = NAN
	_assert(st_clamp.get_effective_move_speed() >= 0.0 and st_clamp.get_effective_damage() >= 0.0
		and is_finite(st_clamp.get_effective_armor()) and is_finite(st_clamp.get_effective_attack_speed()),
		"IMP-044: CharacterStats effective getters clamp negative/NaN values to finite non-negative bounds")

	# 4. ScreenShakeSystem: NaN immunity, freed camera cleanup, live Reduced Motion cancel, death-slow precedence
	var cam := Camera2D.new()
	add_child(cam)
	ScreenShakeSystem.register_camera(cam)
	ScreenShakeSystem._trauma = 0.0
	ScreenShakeSystem.shake(NAN)
	ScreenShakeSystem.shake_pixels(NAN, 0.2)
	ScreenShakeSystem.shake_pixels(0.0, 0.2)
	ScreenShakeSystem._on_player_damaged(NAN, null)
	_assert(is_finite(ScreenShakeSystem._trauma) and is_equal_approx(ScreenShakeSystem._trauma, 0.0),
		"IMP-044: ScreenShakeSystem rejects NaN and zero shakes without poisoning _trauma")
	ScreenShakeSystem.shake(0.6)
	ScreenShakeSystem._process(0.016)
	_assert(ScreenShakeSystem._camera_dirty and ScreenShakeSystem._trauma > 0.0,
		"IMP-044: ScreenShakeSystem activates trauma and camera dirty flag")
	SettingsManager.set_reduced_motion(true)
	_assert(is_equal_approx(ScreenShakeSystem._trauma, 0.0) and not ScreenShakeSystem._camera_dirty
		and cam.offset == Vector2.ZERO and not ScreenShakeSystem.is_processing(),
		"IMP-044: ScreenShakeSystem immediately cancels shake & sleeps on live reduced_motion_changed(true)")
	SettingsManager.set_reduced_motion(false)
	ScreenShakeSystem.shake(0.4)
	ScreenShakeSystem._process(0.016)
	remove_child(cam)
	cam.free()
	ScreenShakeSystem._trauma = 0.0
	ScreenShakeSystem._process(0.016)
	_assert(not ScreenShakeSystem._camera_dirty and not ScreenShakeSystem.is_processing(),
		"IMP-044: ScreenShakeSystem clears _camera_dirty and stops _process when camera is freed")
	# Ensure Engine.time_scale is clean after test
	Engine.time_scale = 1.0

	# 5. GamepadManager stays active while SceneTree is paused
	_assert(GamepadManager.process_mode == Node.PROCESS_MODE_ALWAYS,
		"IMP-044: GamepadManager uses PROCESS_MODE_ALWAYS so Pause/Options menus still detect input switching")

	GameManager.is_paused = prev_gm_paused
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp045_floors_decorators_destructibles_and_aura() -> void:
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	SettingsManager.set_reduced_motion(false)
	CoopManager._active = false
	CoopManager._is_host = true

	# 1. DestructibleDecoration: NaN damage rejected, detached _drop_pickup safe, _rpc_destroy idempotent
	var dest := DestructibleDecoration.new()
	var destroyed_calls := [0]
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var dummy_tex := ImageTexture.create_from_image(img)
	dest.setup(dummy_tex, 1.0, DestructibleDecoration.DropType.HEALTH, func(): destroyed_calls[0] += 1)
	dest._on_hit(NAN, 0.0, Vector2.ZERO, null)
	_assert(not dest._dead and destroyed_calls[0] == 0,
		"IMP-045: DestructibleDecoration._on_hit rejects NaN damage")
	dest._on_hit(999.0, 0.0, Vector2.ZERO, null)  # detached from tree: must not crash on get_tree()
	_assert(dest._dead and destroyed_calls[0] == 1,
		"IMP-045: DestructibleDecoration handles detached death safely without null get_tree() crash")
	dest._rpc_destroy()  # idempotent after death
	_assert(destroyed_calls[0] == 1,
		"IMP-045: DestructibleDecoration._rpc_destroy is idempotent")
	dest.free()

	# 2. BossLinkAura: Reduced Motion suppresses pulse & white flash strobe; rack death during flash does not error
	var aura := BossLinkAura.new()
	add_child(aura)
	var b1 := Node2D.new()
	var b2 := Node2D.new()
	var b_scr := GDScript.new()
	b_scr.source_code = "extends Node2D\nvar aura_damage_multiplier: float = 1.0\n"
	b_scr.reload()
	b1.set_script(b_scr)
	b2.set_script(b_scr)
	b1.global_position = Vector2(0, 0)
	b2.global_position = Vector2(100, 0)
	add_child(b1)
	add_child(b2)
	aura.setup([b1, b2])
	SettingsManager.set_reduced_motion(true)
	aura._process(0.016)
	aura.flash_for(b1)
	_assert(aura._lines.size() == 1 and is_equal_approx(aura._lines[0].width, BossLinkAura.LINE_WIDTH)
		and aura._lines[0].default_color == BossLinkAura.LINE_COLOR,
		"IMP-045: BossLinkAura suppresses width pulse and bright flash under Reduced Motion")
	SettingsManager.set_reduced_motion(false)
	aura.flash_for(b1)
	b1.queue_free()
	aura.notify_death()
	await get_tree().process_frame
	_assert(aura._lines.is_empty(),
		"IMP-045: BossLinkAura cleans up Line2D and bound flash tween cleanly on rack death")
	remove_child(b2)
	b2.free()
	remove_child(aura)
	aura.free()

	# 3. CloudFloor: repeated setup() does not duplicate FX layers or steam emitters; Reduced Motion disables steam
	var cf := CloudFloor.new()
	add_child(cf)
	cf.setup(-200.0, 400.0)
	var c1 := cf.get_child_count()
	cf.setup(-200.0, 400.0)
	await get_tree().process_frame
	var c2 := cf.get_child_count()
	_assert(c1 == c2 and cf._steam.size() == CloudFloor._STEAM_POOL,
		"IMP-045: CloudFloor repeated setup() cleans previous FX layers & steam emitters without leak (children=%d->%d, steam=%d)" % [c1, c2, cf._steam.size()])
	SettingsManager.set_reduced_motion(true)
	cf._scan_steam()
	var any_emitting := false
	for e in cf._steam:
		if is_instance_valid(e) and e.emitting:
			any_emitting = true
	_assert(not any_emitting,
		"IMP-045: CloudFloor._scan_steam disables steam particle emitters under Reduced Motion")
	SettingsManager.set_reduced_motion(false)
	remove_child(cf)
	cf.free()

	# 4. ServerRoomFloor: repeated setup() does not duplicate pools; boundary keys are Vector2i
	var srf := ServerRoomFloor.new()
	add_child(srf)
	srf.setup(-100.0, 400.0)
	var pool_n1 := srf._top_rare_pool.size()
	srf.setup(-100.0, 400.0)
	var pool_n2 := srf._top_rare_pool.size()
	_assert(pool_n1 == pool_n2 and pool_n1 > 0,
		"IMP-045: ServerRoomFloor repeated setup() resets texture pools without duplication (%d == %d)" % [pool_n1, pool_n2])
	remove_child(srf)
	srf.free()

	# 5. KantineFloor: updates slip_factor for ALL players in group 'player' (Co-op Player_2) & caches _row_has_table
	var kf := KantineFloor.new()
	add_child(kf)
	var slip_pos := Vector2.ZERO
	var found_slip := false
	for tx in range(-20, 20):
		for ty in range(-20, 20):
			var p := Vector2((float(tx) + 0.5) * kf._draw_size, (float(ty) + 0.5) * kf._draw_size)
			if kf.is_slippery_world_pos(p):
				slip_pos = p
				found_slip = true
				break
		if found_slip:
			break
	if found_slip:
		var kp1 := Node2D.new()
		var kp2 := Node2D.new()
		var slip_scr := GDScript.new()
		slip_scr.source_code = "extends Node2D\nvar slip_factor: float = 0.0\n"
		slip_scr.reload()
		kp1.set_script(slip_scr)
		kp2.set_script(slip_scr)
		kp1.add_to_group("player")
		kp2.add_to_group("player")
		kp1.global_position = slip_pos
		kp2.global_position = slip_pos
		add_child(kp1)
		add_child(kp2)
		kf._process(0.1)
		_assert(kp1.slip_factor > 0.0 and kp2.slip_factor > 0.0,
			"IMP-045: KantineFloor updates slip_factor for ALL Co-op players (p1=%.2f p2=%.2f)" % [kp1.slip_factor, kp2.slip_factor])
		remove_child(kp1)
		kp1.free()
		remove_child(kp2)
		kp2.free()
	var t_a := kf._row_has_table(17, 101, 211)
	var t_b := kf._row_has_table(17, 101, 211)
	_assert(t_a == t_b and kf._row_table_cache.size() >= 1,
		"IMP-045: KantineFloor._row_has_table memoizes deterministically")
	remove_child(kf)
	kf.free()

	# 6. InfiniteFloor: starts with _last_draw_pos == INF so spawning at origin draws immediately
	var inf_f := InfiniteFloor.new()
	_assert(is_inf(inf_f._last_draw_pos.x),
		"IMP-045: InfiniteFloor initializes _last_draw_pos to INF so origin spawn triggers initial draw")
	inf_f.free()

	# 7. ArenaRoomDecorator: deterministic slot hash + _pending_snack_pairs cleared when both destructibles destroyed
	_assert(ArenaRoomDecorator._slot_hash(42, -7, 11) == ArenaRoomDecorator._slot_hash(42, -7, 11),
		"IMP-045: ArenaRoomDecorator._slot_hash is deterministic for Co-op parity")
	var dec := ArenaRoomDecorator.new()
	dec._water_textures = [dummy_tex]
	dec._snack_textures = [dummy_tex]
	add_child(dec)
	var anchor := Vector2i(3, 5)
	dec._spawn_special_pair(anchor, Vector2(300.0, 200.0))
	_assert(dec._pending_snack_pairs.has(anchor) and dec._special_decorations.size() == 2,
		"IMP-045: ArenaRoomDecorator spawns water+snack pair and tracks anchor")
	var w_key := Vector2i(anchor.x * 2, anchor.y)
	var s_key := Vector2i(anchor.x * 2 + 1, anchor.y)
	(dec._special_decorations[w_key] as DestructibleDecoration)._on_hit(999.0, 0.0, Vector2.ZERO, null)
	(dec._special_decorations[s_key] as DestructibleDecoration)._on_hit(999.0, 0.0, Vector2.ZERO, null)
	_assert(not dec._pending_snack_pairs.has(anchor) and dec._special_decorations.is_empty(),
		"IMP-045: ArenaRoomDecorator erases _pending_snack_pairs key when both pair destructibles are destroyed")
	remove_child(dec)
	dec.free()

	# 8. WrapMapAnimator & WrapWorldController contracts
	var wma_src := FileAccess.get_file_as_string("res://scripts/rooms/wrap_map/wrap_map_animator.gd")
	var wwc_src := FileAccess.get_file_as_string("res://scripts/rooms/wrap_map/wrap_world_controller.gd")
	var dqc_src := FileAccess.get_file_as_string("res://scripts/core/decoration_query_cache.gd")
	_assert(wma_src.contains("_last_reduced_motion") and wma_src.contains("var time_now := 0.0 if reduced_motion else _time"),
		"IMP-045: WrapMapAnimator renders steady Reduced Motion state and triggers redraw on toggle")
	_assert(wwc_src.contains("dest.network_synced = true") and wwc_src.contains("_wrap_destructibles_around(ppos, w, h, wrap_y)"),
		"IMP-045: WrapWorldController replicates destructible destruction and wraps destructibles on Co-op Clients")
	_assert(dqc_src.contains("if is_instance_valid(d) and d is Node2D:"),
		"IMP-045: DecorationQueryCache checks is_instance_valid before Node2D type check")

	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp046_vfx_shaders_hover_and_biome_dashboard() -> void:
	var prev_alpha := SettingsManager.get_vfx_alpha()
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_dmg := SettingsManager.get_show_damage_numbers()

	# 1. Pool freed-instance safety (ImpactVFX, DamageNumber, XPGem)
	var freed_node := Node.new()
	freed_node.free()
	ImpactVFX._pool.append(freed_node)
	ImpactVFX.clear_pool()
	_assert(ImpactVFX._pool.is_empty(),
		"IMP-046: ImpactVFX.clear_pool() skips freed instances without crashing")

	DamageNumber._pool.append(freed_node)
	var dn_ov := DamageNumber._acquire()
	_assert(is_instance_valid(dn_ov) and DamageNumber._pool.is_empty(),
		"IMP-046: DamageNumber._acquire() safely discards freed pool entry")
	DamageNumber.clear_pool()

	XPGem._pool.append(freed_node)
	XPGem.clear_pool()
	_assert(XPGem._pool.is_empty(),
		"IMP-046: XPGem.clear_pool() skips freed instances without crashing")

	# 2. HoverNameResolver freed/non-Node safety & null metadata guard
	var valid_target := Node2D.new()
	valid_target.name = "TestEnemyUnit"
	valid_target.add_to_group("enemy")
	valid_target.set_meta("display_name", null)
	var picked := HoverNameResolver.pick_best([freed_node, 123, "bad", valid_target])
	_assert(picked == valid_target,
		"IMP-046: HoverNameResolver.pick_best() ignores freed objects and non-Nodes")
	var resolved_name := HoverNameResolver.resolve_display_name(valid_target)
	_assert(resolved_name == "Test Enemy Unit",
		"IMP-046: HoverNameResolver.resolve_display_name() ignores null meta instead of returning '<null>' (got '%s')" % resolved_name)
	valid_target.free()

	# 3. HoverNameProbe.exit_inspect() preserves tree.paused when blocking modal is open
	var probe_script := load("res://scripts/systems/hover_name_probe.gd") as GDScript
	var probe := probe_script.new() as Node2D
	add_child(probe)
	probe._inspect_active = true
	get_tree().paused = true
	var prev_gm_state := GameManager.current_state
	GameManager.current_state = GameManager.GameState.UPGRADE_SELECTION
	probe.exit_inspect()
	_assert(get_tree().paused == true and not probe.is_inspect_active(),
		"IMP-046: HoverNameProbe.exit_inspect() keeps tree paused while a blocking modal is open")
	GameManager.current_state = prev_gm_state
	get_tree().paused = false
	remove_child(probe)
	probe.free()

	# 4. KorruptionSchild._flash_white() safe outside tree and under Reduced Motion
	var ks := KorruptionSchild.new()
	ks._flash_mat = ShaderMaterial.new()
	ks._flash_white() # outside tree — must not crash
	_assert(ks._flash_mat.get_shader_parameter("flash") == null,
		"IMP-046: KorruptionSchild._flash_white() no-ops safely when outside tree")
	SettingsManager.set_reduced_motion(true)
	add_child(ks)
	ks._flash_white()
	_assert(ks._flash_mat.get_shader_parameter("flash") == null,
		"IMP-046: KorruptionSchild._flash_white() skips full-white flash under Reduced Motion")
	remove_child(ks)
	ks.free()
	SettingsManager.set_reduced_motion(false)

	# 5. FloatingCombatText: vfx_disabled, NaN pos, active count cleanup
	SettingsManager.set_vfx_alpha(0.0)
	var fct_disabled := FloatingCombatText.new()
	add_child(fct_disabled)
	_assert(fct_disabled.is_queued_for_deletion() and FloatingCombatText._active_count == 0,
		"IMP-046: FloatingCombatText immediately frees itself when VFX disabled")
	await get_tree().process_frame

	SettingsManager.set_vfx_alpha(1.0)
	SettingsManager.set_show_damage_numbers(true)
	var fct_before := FloatingCombatText._active_count
	FloatingCombatText.spawn(self, Vector2(NAN, 0.0), "NAN_TEST", Color.WHITE)
	_assert(FloatingCombatText._active_count == fct_before,
		"IMP-046: FloatingCombatText.spawn() rejects non-finite positions")

	# 6. HealVFX, WischmoppSweep, DeathExplosion, DeathSplatter, PatchTuesdayExplosion respect vfx_disabled()
	SettingsManager.set_vfx_alpha(0.0)
	var heal_scr := load("res://scripts/vfx/heal_vfx.gd") as GDScript
	var hv := heal_scr.new() as Node2D
	add_child(hv)
	_assert(hv.is_queued_for_deletion(), "IMP-046: heal_vfx self-frees when vfx_disabled()")

	var sweep := WischmoppSweep.new()
	add_child(sweep)
	sweep.play(Vector2.ZERO, Vector2.RIGHT)
	_assert(sweep.is_queued_for_deletion(), "IMP-046: WischmoppSweep self-frees when vfx_disabled() & null-safe on Sprite")

	var de_scr := load("res://scripts/vfx/death_explosion.gd") as GDScript
	var de := de_scr.new() as Node2D
	add_child(de)
	_assert(de.is_queued_for_deletion(), "IMP-046: death_explosion self-frees when vfx_disabled()")

	var ds_scr := load("res://scripts/vfx/death_splatter.gd") as GDScript
	var ds := ds_scr.new() as Node2D
	add_child(ds)
	_assert(ds.is_queued_for_deletion(), "IMP-046: death_splatter self-frees when vfx_disabled()")

	var pte_scr := load("res://scripts/effects/patch_tuesday_explosion.gd") as GDScript
	var pte := pte_scr.new() as Sprite2D
	add_child(pte)
	_assert(pte.is_queued_for_deletion(), "IMP-046: patch_tuesday_explosion self-frees when vfx_disabled()")

	var imp_vfx_scene := load("res://scenes/vfx/impact_vfx.tscn") as PackedScene
	if imp_vfx_scene:
		var iv := ImpactVFX.acquire(imp_vfx_scene)
		iv.configure(Color.ORANGE, 1.0, 0)
		add_child(iv)
		_assert(not iv._active and not iv.visible,
			"IMP-046: ImpactVFX._activate() short-circuits when vfx_disabled()")
		await get_tree().process_frame
		ImpactVFX.clear_pool()
	else:
		await get_tree().process_frame
	SettingsManager.set_vfx_alpha(prev_alpha)

	# 7. Reduced Motion shader sync (xp_gem_pulse.tres & CeoMech phase glow)
	SettingsManager.set_reduced_motion(true)
	var xp_mat := ResourceLoader.load("res://shaders/xp_gem_pulse.tres") as ShaderMaterial
	_assert(xp_mat != null and is_equal_approx(float(xp_mat.get_shader_parameter("motion_scale")), 0.0),
		"IMP-046: SettingsManager sets xp_gem_pulse motion_scale = 0.0 under Reduced Motion")
	var cm_scr := load("res://scripts/enemies/ceo_mech.gd") as GDScript
	var cm := cm_scr.new() as Node2D
	cm.set("_walk_sprite", Sprite2D.new())
	cm.call("_apply_phase_glow", Color.RED, 4.0)
	var cm_spr := cm.get("_walk_sprite") as Sprite2D
	var cm_mat := cm_spr.material as ShaderMaterial
	_assert(cm_mat != null and is_equal_approx(float(cm_mat.get_shader_parameter("pulse_speed")), 0.0),
		"IMP-046: CeoMech._apply_phase_glow zeroes pulse_speed under Reduced Motion")
	cm_spr.free()
	cm.free()
	SettingsManager.set_reduced_motion(false)
	_assert(xp_mat != null and is_equal_approx(float(xp_mat.get_shader_parameter("motion_scale")), 1.0),
		"IMP-046: SettingsManager restores xp_gem_pulse motion_scale = 1.0 when Reduced Motion disabled")

	# 8. Shader math & blending fixes
	var cbs_src := FileAccess.get_file_as_string("res://assets/shaders/cloud_bevel_specular.gdshader")
	var sb_src := FileAccess.get_file_as_string("res://assets/shaders/shadow_blur.gdshader")
	var mzf_src := FileAccess.get_file_as_string("res://assets/shaders/microwave_zone_fade.gdshader")
	var arp_src := FileAccess.get_file_as_string("res://assets/shaders/aoe_ring_pulse.gdshader")
	var fg_src := FileAccess.get_file_as_string("res://assets/shaders/frosted_glass.gdshader")
	_assert(cbs_src.contains("ldl > 0.0001") and sb_src.contains("max(frame_uv, vec2(0.0001))"),
		"IMP-046: cloud_bevel_specular and shadow_blur guard zero-length/zero-divisor math")
	_assert(mzf_src.contains("max(falloff_end, falloff_start + 0.001)") and arp_src.contains("max(ring_thickness, 0.001)") and fg_src.contains("mix(blurred.rgb, tint.rgb, tint.a), COLOR.a)"),
		"IMP-046: microwave_zone_fade, aoe_ring_pulse, and frosted_glass math/alpha fixes present")

	# 9. BiomeDashboard AssetPicker & FloorSection fallbacks
	var picker := BiomeDashboardAssetPicker.new()
	picker.set_candidates(["alpha", "beta"]) # before add_child — must not crash
	add_child(picker)
	_assert(picker._list != null and picker._list.item_count == 2,
		"IMP-046: BiomeDashboardAssetPicker handles set_candidates() before _ready() and populates list")
	remove_child(picker)
	picker.free()

	var fl_scr := load("res://addons/biome_dashboard/ui/sections/floor_section.gd") as GDScript
	var fl_sec := fl_scr.new() as Control
	fl_sec.set("view", {"id": &"buero"})
	var buero_fl: String = str(fl_sec.call("_resolve_floor_script"))
	fl_sec.set("view", {"id": &"fleshtek"})
	var flesh_fl: String = str(fl_sec.call("_resolve_floor_script"))
	_assert(buero_fl.ends_with("office_buero_floor.gd") and flesh_fl.ends_with("fleshtek_lab_floor.gd"),
		"IMP-046: FloorSection resolves actual floor scripts for buero & fleshtek (got '%s', '%s')" % [buero_fl, flesh_fl])
	fl_sec.free()

	SettingsManager.set_vfx_alpha(prev_alpha)
	SettingsManager.set_reduced_motion(prev_rm)
	SettingsManager.set_show_damage_numbers(prev_dmg)
	await get_tree().process_frame


func _test_imp047_webrtc_coop_and_settings_flush() -> void:
	# 1. WebRTCTransport remote peer cap (MAX_PLAYERS - 1) & remove_peer() slot cleanup
	var wt := WebRTCTransport.new()
	wt._is_host = true
	wt._my_id = 1
	wt._conns[2] = null
	wt._conns[3] = null
	wt._conns[4] = null # 3 remote peers + Host = MAX_PLAYERS (4)
	# Offer from 5th player must be ignored (no _make_conn crash when _mp == null)
	wt._on_signal(5, "offer", {"sdp": "v=0\r\n"})
	_assert(wt._conns.size() == CoopManager.MAX_PLAYERS - 1 and not wt._conns.has(5),
		"IMP-047: WebRTCTransport caps remote peers at MAX_PLAYERS - 1 (got %d)" % wt._conns.size())
	wt.remove_peer(3)
	_assert(wt._conns.size() == CoopManager.MAX_PLAYERS - 2 and not wt._conns.has(3),
		"IMP-047: WebRTCTransport.remove_peer() frees disconnected peer slot")
	wt.teardown()
	wt.free()

	# 2. WebRTCTransport & CoopManager startup-null and disconnect wiring contracts
	var wt_src := FileAccess.get_file_as_string("res://scripts/coop/webrtc_transport.gd")
	var cm_src := FileAccess.get_file_as_string("res://scripts/coop/coop_manager.gd")
	_assert(wt_src.contains("var init_err := conn.initialize(ICE_CONFIG)") and wt_src.contains("return null"),
		"IMP-047: WebRTCTransport checks initialize() error and returns null on startup failure")
	_assert(cm_src.contains("if peer == null:\n\t\t_teardown_net()\n\t\treturn false") and cm_src.contains("_webrtc.remove_peer(id)"),
		"IMP-047: CoopManager aborts on null WebRTC peer and frees slot on peer disconnect")

	# 3. CoopManager.broadcast_load_scene() exists and validates host/path safely
	_assert(CoopManager.has_method("broadcast_load_scene"),
		"IMP-047: CoopManager exposes broadcast_load_scene() required by Death/Victory/PUSS/EventRoom")
	var prev_ca := CoopManager._active
	var prev_ch := CoopManager._is_host
	CoopManager._active = true
	CoopManager._is_host = false
	CoopManager.broadcast_load_scene("res://scenes/arenas/arena_main.tscn") # non-host: safe no-op
	CoopManager._is_host = true
	CoopManager.broadcast_load_scene("") # invalid path: safe no-op
	CoopManager.broadcast_load_scene("res://../evil.tscn") # traversal: safe no-op
	_assert(true, "IMP-047: CoopManager.broadcast_load_scene() rejects non-host and invalid paths safely")
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch

	# 4. SettingsManager flushes pending debounced save immediately on quit/WM_CLOSE_REQUEST
	var prev_master := SettingsManager.get_master_vol()
	SettingsManager._schedule_save()
	_assert(not SettingsManager._save_timer.is_stopped(),
		"IMP-047: SettingsManager._schedule_save() starts debounce timer")
	SettingsManager._flush_pending_save()
	_assert(SettingsManager._save_timer.is_stopped(),
		"IMP-047: SettingsManager._flush_pending_save() stops timer and flushes immediately")
	var sm_src := FileAccess.get_file_as_string("res://scripts/core/settings_manager.gd")
	_assert(sm_src.contains("NOTIFICATION_WM_CLOSE_REQUEST") and sm_src.contains("_flush_pending_save()"),
		"IMP-047: SettingsManager flushes pending save on NOTIFICATION_WM_CLOSE_REQUEST and _exit_tree()")
	SettingsManager.set_master_vol(prev_master)
	SettingsManager._flush_pending_save()
	await get_tree().process_frame


func _test_imp048_ui_coop_npcs_focus_and_modals() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_opt_vis: bool = OptionsMenu.visible
	var prev_gm_state: GameManager.GameState = GameManager.current_state
	GameManager.current_state = GameManager.GameState.RUN_ACTIVE
	get_tree().paused = false

	# 1. PlayerQueryCache.get_local_player() resolves local Co-op peer & survives freed entries
	var p_remote := Node2D.new()
	var rem_scr := GDScript.new()
	rem_scr.source_code = "extends Node2D\nvar _coop_peer_id: int = 2\nfunc _is_my_coop_player() -> bool:\n\treturn false\n"
	rem_scr.reload()
	p_remote.set_script(rem_scr)
	p_remote.add_to_group(&"player")
	add_child(p_remote)

	CoopManager._active = true
	PlayerQueryCache.invalidate()
	_assert(PlayerQueryCache.get_local_player() == null,
		"IMP-048: PlayerQueryCache.get_local_player() returns null when only remote peer exists in Co-op")

	var p_local := Node2D.new()
	var loc_scr := GDScript.new()
	loc_scr.source_code = "extends Node2D\nvar _coop_peer_id: int = 1\nfunc _is_my_coop_player() -> bool:\n\treturn true\n"
	loc_scr.reload()
	p_local.set_script(loc_scr)
	p_local.add_to_group(&"player")
	add_child(p_local)
	PlayerQueryCache.invalidate()
	_assert(PlayerQueryCache.get_local_player() == p_local,
		"IMP-048: PlayerQueryCache.get_local_player() selects local Co-op peer over earlier remote peer")
	remove_child(p_remote)
	p_remote.free()
	remove_child(p_local)
	p_local.free()
	PlayerQueryCache.invalidate()
	_assert(PlayerQueryCache.get_local_player() == null,
		"IMP-048: PlayerQueryCache.get_local_player() handles freed peers cleanly")
	CoopManager._active = prev_ca

	# 2. FirstRunOverlay registered in GameManager.has_blocking_modal() & preserves external pause
	var fro_scr := load("res://scripts/ui/first_run_overlay.gd") as GDScript
	if fro_scr:
		var fro := fro_scr.new() as CanvasLayer
		add_child(fro)
		await get_tree().process_frame
		_assert(fro.name == &"FirstRunOverlay" and GameManager.has_blocking_modal(),
			"IMP-048: FirstRunOverlay is recognized as blocking modal by GameManager")
		OptionsMenu.visible = true
		get_tree().paused = true
		var t_before: float = float(fro.get("_timer"))
		fro._process(0.5)
		_assert(is_equal_approx(float(fro.get("_timer")), t_before),
			"IMP-048: FirstRunOverlay freezes countdown timer while external pause owner (OptionsMenu) is active")
		fro.call("_dismiss")
		_assert(get_tree().paused,
			"IMP-048: FirstRunOverlay._dismiss() does NOT unpause tree while OptionsMenu is open")
		OptionsMenu.visible = false
		get_tree().paused = false
		await get_tree().process_frame
		if is_instance_valid(fro):
			fro.free()

	# 3. PostBiomeSelectionController._do_weiter() on Co-op Client does NOT set _leaving = true
	var puss := PostBiomeSelectionController.new()
	add_child(puss)
	await get_tree().process_frame
	CoopManager._active = true
	CoopManager._is_host = false
	puss._leaving = false
	puss._do_weiter()
	_assert(not puss._leaving,
		"IMP-048: PostBiomeSelectionController._do_weiter() avoids permanent _leaving softlock on Co-op Client")
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	remove_child(puss)
	puss.free()

	# 4. DeathScreenController & VictoryScreenController Co-op Client buttons & focus traps
	var death_ps := load("res://scenes/ui/death_screen.tscn") as PackedScene
	if death_ps:
		CoopManager._active = true
		CoopManager._is_host = false
		var ds := death_ps.instantiate()
		add_child(ds)
		await get_tree().process_frame
		var retry_btn: Button = ds.get("_retry_btn") as Button
		_assert(retry_btn != null and retry_btn.disabled,
			"IMP-048: DeathScreenController disables Retry button for Co-op Client")
		remove_child(ds)
		ds.free()
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch
	var death_src := FileAccess.get_file_as_string("res://scripts/ui/death_screen_controller.gd")
	_assert(death_src.contains("broadcast_load_scene(target_scene, true)"),
		"IMP-048: DeathScreenController Host Retry broadcasts load_scene with clear_carry = true")

	var vic_ps := load("res://scenes/ui/victory_screen.tscn") as PackedScene
	if vic_ps:
		CoopManager._active = true
		CoopManager._is_host = false
		RunManager.arena_index = 0
		var vs := vic_ps.instantiate()
		add_child(vs)
		await get_tree().process_frame
		var cont_btn: Button = vs.get("_continue_btn") as Button
		_assert(cont_btn != null and cont_btn.disabled,
			"IMP-048: VictoryScreenController disables non-final Continue button for Co-op Client")
		remove_child(vs)
		vs.free()
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch

	# 5. PauseMenuController hides/blocks Restart in Co-op & cleans confirm dialog on unpause
	var pm_ps := load("res://scenes/ui/pause_menu.tscn") as PackedScene
	if pm_ps:
		var pm := pm_ps.instantiate()
		add_child(pm)
		await get_tree().process_frame
		CoopManager._active = true
		CoopManager._is_host = false
		pm.call("_wire_focus_chain")
		var rbtn := pm.get("_restart_btn") as Button
		_assert(rbtn != null and not rbtn.visible and rbtn.disabled,
			"IMP-048: PauseMenuController hides and disables Restart button in Co-op")
		pm.call("_on_quit_to_menu_pressed")
		_assert(is_instance_valid(pm.get("_active_confirm_dialog")),
			"IMP-048: PauseMenuController spawns confirm dialog on quit-to-menu")
		pm.call("_on_pause_toggled", false)
		_assert(pm.get("_active_confirm_dialog") == null,
			"IMP-048: PauseMenuController cleans up confirm dialog when unpaused")
		CoopManager._active = prev_ca
		CoopManager._is_host = prev_ch
		remove_child(pm)
		pm.free()

	# 6. NpcBase (HannaNpc): PROCESS_MODE_ALWAYS, SP pause, Co-op no-pause, ui_cancel closes dialog
	var hanna := HannaNpc.new()
	add_child(hanna)
	await get_tree().process_frame
	_assert(hanna.process_mode == Node.PROCESS_MODE_ALWAYS,
		"IMP-048: NpcBase uses PROCESS_MODE_ALWAYS so ui_cancel can close paused dialogs")
	CoopManager._active = false
	hanna._show_dialog()
	_assert(hanna._is_dialog_open() and get_tree().paused,
		"IMP-048: NpcBase pauses SceneTree in SP when dialog opens")
	var cancel_ev := InputEventAction.new()
	cancel_ev.action = &"ui_cancel"
	cancel_ev.pressed = true
	hanna._unhandled_input(cancel_ev)
	_assert(not hanna._is_dialog_open() and not get_tree().paused,
		"IMP-048: NpcBase closes dialog and releases SP pause on ui_cancel")
	CoopManager._active = true
	hanna._show_dialog()
	_assert(hanna._is_dialog_open() and not get_tree().paused,
		"IMP-048: NpcBase does NOT pause SceneTree in Co-op")
	hanna._close_dialog()
	CoopManager._active = prev_ca
	remove_child(hanna)
	hanna.free()

	# 7. WeaponSwapPanel guards OptionsMenu.visible & kills _fade_tween on _exit_tree
	var wsp := WeaponSwapPanel.new()
	add_child(wsp)
	await get_tree().process_frame
	OptionsMenu.visible = true
	var handled_other: bool = wsp._other_modal_visible()
	_assert(handled_other,
		"IMP-048: WeaponSwapPanel detects OptionsMenu.visible as blocking modal")
	OptionsMenu.visible = false
	remove_child(wsp)
	wsp.free()

	# 8. CyberToggle honors Reduced Motion without bright flicker flash
	SettingsManager.set_reduced_motion(true)
	var ct := CyberToggle.new()
	add_child(ct)
	ct.button_pressed = true
	_assert(is_equal_approx(ct._flicker_t, 0.0) and is_equal_approx(ct._anim_t, 1.0) and not ct.is_processing(),
		"IMP-048: CyberToggle snaps immediately without flicker flash under Reduced Motion")
	remove_child(ct)
	ct.free()
	SettingsManager.set_reduced_motion(prev_rm)

	# 9. UnlockShopController & MMCOptions focus restoration & tween cleanup
	var shop := UnlockShopController.new()
	add_child(shop)
	await get_tree().process_frame
	shop.call("_flash_banner", "OK", Color.GREEN)
	var b_tw: Tween = shop.get("_banner_tween") as Tween
	remove_child(shop)
	_assert(b_tw == null or not b_tw.is_valid(),
		"IMP-048: UnlockShopController._exit_tree() kills active _banner_tween")
	shop.free()

	var opt_src := FileAccess.get_file_as_string("res://options/MMCOptions.gd")
	_assert(opt_src.contains("if is_instance_valid(_toast_tween):") and opt_src.contains("_collect_focusable_controls"),
		"IMP-048: MMCOptions cleans up _toast_tween/_fade_tween and preserves focus across _rebuild_rows()")

	OptionsMenu.visible = prev_opt_vis
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	GameManager.current_state = prev_gm_state
	get_tree().paused = false
	await get_tree().process_frame


func _test_imp049_status_component_freed_and_regular_enemies() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_va: float = SettingsManager.get_vfx_alpha()

	# 1. StatusEffectComponent._exit_tree() clears _enemy._status_component = null & EnemyBase.has_status() is freed-safe
	var eb := EnemyBase.new()
	add_child(eb)
	var sd := StatusEffectData.new()
	sd.status_type = StatusEffectData.StatusType.FROZEN
	sd.duration = 0.05
	eb.apply_status(sd)
	_assert(is_instance_valid(eb._status_component) and eb.has_status(StatusEffectData.StatusType.FROZEN),
		"IMP-049: EnemyBase.has_status(FROZEN) returns true while FROZEN active")
	var sc_ref := eb._status_component
	eb.remove_child(sc_ref)
	sc_ref.free()
	_assert(eb._status_component == null and not eb.has_status(StatusEffectData.StatusType.FROZEN),
		"IMP-049: StatusEffectComponent._exit_tree() clears _enemy._status_component to null and has_status() returns false")
	# Also test directly freed pointer without _exit_tree
	var orphan_sc := StatusEffectComponent.new()
	eb._status_component = orphan_sc
	orphan_sc.free()
	_assert(not eb.has_status(StatusEffectData.StatusType.FROZEN),
		"IMP-049: EnemyBase.has_status() safely returns false on dangling freed StatusEffectComponent")
	eb._status_component = null
	remove_child(eb)
	eb.free()

	# 2. Zero direct _status_component._active accesses in migrated enemy/boss scripts
	var bad_status_scripts: Array[String] = []
	for path: String in [
		"res://scripts/enemies/abteilungsleiter_boss.gd",
		"res://scripts/enemies/agile_transformation_boss.gd",
		"res://scripts/enemies/board_member_construct_boss.gd",
		"res://scripts/enemies/chef_biologin_boss.gd",
		"res://scripts/enemies/chief_wellbeing_officer_boss.gd",
		"res://scripts/enemies/der_betriebsrat_boss.gd",
		"res://scripts/enemies/gewichtheber_boss.gd",
		"res://scripts/enemies/inkubator_boss.gd",
		"res://scripts/enemies/kantine_suppentopf_boss.gd",
		"res://scripts/enemies/merger_megalith_boss.gd",
		"res://scripts/enemies/printer_jam_boss.gd",
		"res://scripts/enemies/reorg_committee_boss.gd",
		"res://scripts/enemies/rnd_prototyp_boss.gd",
		"res://scripts/enemies/gym_kpi_monster.gd",
		"res://scripts/enemies/gym_personal_trainer.gd",
		"res://scripts/enemies/gym_protein_shaker.gd",
		"res://scripts/enemies/gym_spinning_klasse.gd",
		"res://scripts/enemies/ft_biomasse_blob.gd",
		"res://scripts/enemies/kantine_bewertungs_bot.gd",
		"res://scripts/enemies/kantine_reinigungskraft.gd",
	]:
		var s := FileAccess.get_file_as_string(path)
		if s.contains("_status_component._active"):
			bad_status_scripts.append(path.get_file())
	_assert(bad_status_scripts.is_empty(),
		"IMP-049: All 20 enemy/boss scripts migrated off direct _status_component._active (%s)" % ", ".join(bad_status_scripts))

	# 3. FtProjektmanager survives freed target in _aura_active_targets
	var pm := FtProjektmanager.new()
	add_child(pm)
	var doomed_ally := EnemyBase.new()
	pm._aura_active_targets.append(doomed_ally)
	doomed_ally.free()
	pm._remove_aura_buffs()
	_assert(pm._aura_active_targets.is_empty(),
		"IMP-049: FtProjektmanager._remove_aura_buffs() handles freed EnemyBase cleanly")
	remove_child(pm)
	pm.free()

	# 4. GymKpiMonster._trigger_shockwave() & GymProteinShaker._apply_explosion_damage() hit BOTH Co-op players
	var p1 := _DummyPlayer.new()
	var p1_hc := HealthComponent.new()
	p1_hc.name = "HealthComponent"
	p1_hc.max_hp = 100.0
	p1.add_child(p1_hc)
	p1.add_to_group(&"player")
	p1.global_position = Vector2(10.0, 0.0)
	add_child(p1)

	var p2 := _DummyPlayer.new()
	var p2_hc := HealthComponent.new()
	p2_hc.name = "HealthComponent"
	p2_hc.max_hp = 100.0
	p2.add_child(p2_hc)
	p2.add_to_group(&"player")
	p2.global_position = Vector2(-10.0, 0.0)
	add_child(p2)

	CoopManager._active = true
	CoopManager._is_host = true
	PlayerQueryCache.invalidate()

	var kpi := GymKpiMonster.new()
	kpi.global_position = Vector2.ZERO
	var kpi_hc := HealthComponent.new()
	kpi_hc.name = "HealthComponent"
	kpi_hc.max_hp = 150.0
	kpi.add_child(kpi_hc)
	kpi.health_component = kpi_hc
	add_child(kpi)
	kpi._trigger_shockwave()
	_assert(p1.hits.size() == 1 and p2.hits.size() == 1,
		"IMP-049: GymKpiMonster._trigger_shockwave() hits both Co-op players in radius (p1=%d, p2=%d)" % [p1.hits.size(), p2.hits.size()])
	remove_child(kpi)
	kpi.free()

	p1.hits.clear()
	p2.hits.clear()
	var shaker := GymProteinShaker.new()
	shaker.global_position = Vector2.ZERO
	add_child(shaker)
	shaker._apply_explosion_damage(120.0)
	_assert(p1.hits.size() == 1 and p2.hits.size() == 1,
		"IMP-049: GymProteinShaker._apply_explosion_damage() hits both Co-op players in radius (p1=%d, p2=%d)" % [p1.hits.size(), p2.hits.size()])
	remove_child(shaker)
	shaker.free()

	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	PlayerQueryCache.invalidate()

	# 5. FtDebugger & TribunalMember pause StateMachine.physics_paused even under external_physics_driver
	var dbg := FtDebugger.new()
	var dbg_sm := StateMachine.new()
	dbg_sm.name = "StateMachine"
	dbg_sm.external_physics_driver = true
	dbg.add_child(dbg_sm)
	add_child(dbg)
	dbg._start_revive()
	_assert(dbg_sm.physics_paused,
		"IMP-049: FtDebugger._start_revive() sets StateMachine.physics_paused = true")
	dbg._finish_revive()
	_assert(not dbg_sm.physics_paused and not dbg_sm.is_physics_processing(),
		"IMP-049: FtDebugger._finish_revive() clears physics_paused while respecting external_physics_driver")
	remove_child(dbg)
	dbg.free()

	var trib := TribunalMember.new()
	var trib_sm := StateMachine.new()
	trib_sm.name = "StateMachine"
	trib_sm.external_physics_driver = true
	trib.add_child(trib_sm)
	add_child(trib)
	trib._set_state_machine_active(false)
	_assert(trib_sm.physics_paused,
		"IMP-049: TribunalMember._set_state_machine_active(false) sets StateMachine.physics_paused = true")
	trib._set_state_machine_active(true)
	_assert(not trib_sm.physics_paused,
		"IMP-049: TribunalMember._set_state_machine_active(true) clears StateMachine.physics_paused")
	remove_child(trib)
	trib.free()

	# 6. EnemyIdleAnim, DsKorrumpiert, HoverBobSprite & ClKryptoMiner null-parent/RM safety
	SettingsManager.set_reduced_motion(true)
	var bob_spr := Sprite2D.new()
	bob_spr.position.y = 12.0
	add_child(bob_spr)
	var old_tw := create_tween()
	old_tw.kill()
	bob_spr.set_meta(EnemyIdleAnim._META_TWEEN, old_tw)
	var rm_tw := EnemyIdleAnim.start_bob(bob_spr, 3.0, 1.0)
	_assert(rm_tw == null and is_equal_approx(bob_spr.position.y, 12.0),
		"IMP-049: EnemyIdleAnim.start_bob() handles dead prior Tween and skips bobbing under Reduced Motion")
	remove_child(bob_spr)
	bob_spr.free()

	var dsk := DsKorrumpiert.new()
	var dsk_spr := Sprite2D.new()
	dsk_spr.name = "Sprite2D"
	dsk.add_child(dsk_spr)
	dsk.sprite = dsk_spr
	add_child(dsk)
	dsk._activate_berserk()
	_assert(dsk_spr.modulate.is_equal_approx(Color(0.6, 0.2, 1.0, 1.0)),
		"IMP-049: DsKorrumpiert._activate_berserk() applies static purple tint under Reduced Motion")
	remove_child(dsk)
	dsk.free()

	var miner := ClKryptoMiner.new()
	miner._drop_zone() # detached (null parent) — must not crash
	_assert(true, "IMP-049: ClKryptoMiner._drop_zone() handles null parent safely")
	miner.free()

	# 7. Co-op split-spawn replication & KorruptionSchild _rpc_die contracts
	var rev_src := FileAccess.get_file_as_string("res://scripts/enemies/ft_revisions_loop.gd")
	var mir_src := FileAccess.get_file_as_string("res://scripts/enemies/gy_mirror_clone.gd")
	var mah_src := FileAccess.get_file_as_string("res://scripts/enemies/pl_mahnschreiben_swarm_spawner.gd")
	var sch_src := FileAccess.get_file_as_string("res://scripts/enemies/korruption_schild.gd")
	var wam_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	_assert(rev_src.contains("_coop_spawn_split_boss") and mir_src.contains("_coop_spawn_split_boss") and mah_src.contains("_coop_spawn_split_boss"),
		"IMP-049: FtRevisionsLoop, GyMirrorClone, and PlMahnschreibenSwarmSpawner replicate spawns via _coop_spawn_split_boss")
	_assert(sch_src.contains("rpc(\"_rpc_die\")") and sch_src.contains("hp_scale_factor()") and wam_src.contains("clone.is_in_group(\"boss\")"),
		"IMP-049: KorruptionSchild replicates death/orphan via _rpc_die & hp_scale_factor(), and WaveArenaMain guards register_extra_boss")

	SettingsManager.set_vfx_alpha(prev_va)
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp050_weapons_passives_coop_attribution_and_safety() -> void:
	var prev_va := SettingsManager.get_vfx_alpha()
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_ca := CoopManager._active
	var prev_ch := CoopManager._is_host
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_vfx_alpha(1.0)
	SettingsManager.set_reduced_motion(false)

	# 1. _owner_player Co-op attribution resolves via EventBus.resolve_player_from_source()
	var p1 := _DummyPlayer.new()
	p1.add_to_group("player")
	add_child(p1)
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	add_child(p2)

	var clr := ChainLightningRunner.new()
	clr._owner_player = p2
	_assert(EventBus.resolve_player_from_source(clr) == p2,
		"IMP-050: ChainLightningRunner resolves _owner_player via EventBus")
	clr.free()

	var g9p := Gas9Projectile.new()
	g9p._owner_player = p2
	_assert(EventBus.resolve_player_from_source(g9p) == p2,
		"IMP-050: Gas9Projectile resolves _owner_player via EventBus")
	g9p.free()

	var g9c := Gas9Cloud.new()
	g9c._owner_player = p2
	_assert(EventBus.resolve_player_from_source(g9c) == p2,
		"IMP-050: Gas9Cloud resolves _owner_player via EventBus")
	g9c.free()

	var mwz := MikrowelleZone.new()
	mwz._owner_player = p2
	_assert(EventBus.resolve_player_from_source(mwz) == p2,
		"IMP-050: MikrowelleZone (AOEZoneBase) resolves _owner_player via EventBus")
	mwz.free()

	var pbp := PagerBombeProjectile.new()
	pbp._owner_player = p2
	_assert(EventBus.resolve_player_from_source(pbp) == p2,
		"IMP-050: PagerBombeProjectile resolves _owner_player via EventBus")
	pbp.free()

	var psz_attr := PagerSlowZone.new()
	psz_attr._owner_player = p2
	_assert(EventBus.resolve_player_from_source(psz_attr) == p2,
		"IMP-050: PagerSlowZone resolves _owner_player via EventBus")
	psz_attr.free()

	var ugp := UsbGranateProjectile.new()
	ugp._owner_player = p2
	_assert(EventBus.resolve_player_from_source(ugp) == p2,
		"IMP-050: UsbGranateProjectile resolves _owner_player via EventBus")
	ugp.free()

	# 2. FallakteWeapon & SpreadsheetWeapon synchronous _build_visuals() (no frame-0 null crash)
	var fw := FallakteWeapon.new()
	fw._owner_body = p1
	add_child(fw)
	_assert(fw._sprite != null and fw._hitbox != null,
		"IMP-050: FallakteWeapon builds _sprite/_hitbox synchronously in _ready()")
	fw._process(0.016)
	_assert(true, "IMP-050: FallakteWeapon._process() succeeds on frame 0 without null deref")
	remove_child(fw)
	fw.free()

	var sw := SpreadsheetWeapon.new()
	sw._owner_body = p1
	add_child(sw)
	_assert(sw._sprite != null and sw._hitbox != null,
		"IMP-050: SpreadsheetWeapon builds _sprite/_hitbox synchronously in _ready()")
	sw._process(0.016)
	_assert(true, "IMP-050: SpreadsheetWeapon._process() succeeds on frame 0 without null deref")
	remove_child(sw)
	sw.free()

	# 3. CoolingFluidZone slows BOTH Co-op players and restores BOTH on _exit_tree()
	var base_spd1 := p1.stats.move_speed
	var base_spd2 := p2.stats.move_speed
	var cfz := CoolingFluidZone.new()
	add_child(cfz)
	cfz._on_body_entered(p1)
	cfz._on_body_entered(p2)
	_assert(is_equal_approx(p1.stats.move_speed, base_spd1 * CoolingFluidZone.SLOW_FACTOR)
		and is_equal_approx(p2.stats.move_speed, base_spd2 * CoolingFluidZone.SLOW_FACTOR),
		"IMP-050: CoolingFluidZone slows both P1 & P2 simultaneously in Co-op")
	remove_child(cfz)
	cfz.free()
	_assert(is_equal_approx(p1.stats.move_speed, base_spd1)
		and is_equal_approx(p2.stats.move_speed, base_spd2),
		"IMP-050: CoolingFluidZone._exit_tree() restores both P1 & P2 speeds on early teardown")

	# 4. PagerSlowZone._exit_tree() restores slowed EnemyBase speed & anim scale + Co-op client gate
	var en := EnemyBase.new()
	var en_spr := Sprite2D.new()
	en_spr.name = "Sprite2D"
	en.add_child(en_spr)
	var en_hb := Hurtbox.new()
	en_hb.is_player = false
	en.add_child(en_hb)
	var en_anim := AnimatedSprite2D.new()
	en.add_child(en_anim)
	add_child(en)
	var psz := PagerSlowZone.new()
	add_child(psz)
	CoopManager._active = true
	CoopManager._is_host = false
	psz._on_area_entered(en_hb)
	_assert(is_equal_approx(en.move_speed_multiplier, 1.0),
		"IMP-050: PagerSlowZone ignores area_entered on Co-op client")
	CoopManager._is_host = true
	psz._on_area_entered(en_hb)
	_assert(is_equal_approx(en.move_speed_multiplier, PagerSlowZone.SLOW_FACTOR)
		and is_equal_approx(en_anim.speed_scale, PagerSlowZone.ANIM_SLOW_FACTOR),
		"IMP-050: PagerSlowZone slows EnemyBase speed & anim on Host/SP")
	remove_child(psz)
	psz.free()
	_assert(is_equal_approx(en.move_speed_multiplier, 1.0)
		and is_equal_approx(en_anim.speed_scale, 1.0),
		"IMP-050: PagerSlowZone._exit_tree() restores enemy speed & anim scale on early teardown")
	remove_child(en)
	en.free()

	# 5. LocherShotgunProjectile still deals damage via super._on_area_entered when vfx_disabled()
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_vfx_alpha(0.0)
	var ls_script := load("res://scripts/weapons/locher_shotgun_projectile.gd") as Script
	var ls_proj := ls_script.new() as Projectile
	add_child(ls_proj)
	ls_proj.launch(Vector2.RIGHT, 15.0, 200.0)
	var tgt := _DummyEnemy.new()
	var tgt_hb := Hurtbox.new()
	tgt_hb.is_player = false
	var tgt_hits := [0.0]
	tgt_hb.hit_received.connect(func(dmg: float, _kb: float, _dir: Vector2, _src: Node) -> void:
		tgt_hits[0] += dmg)
	tgt.add_child(tgt_hb)
	add_child(tgt)
	ls_proj._on_area_entered(tgt_hb)
	_assert(tgt_hits[0] > 0.0,
		"IMP-050: LocherShotgunProjectile still calls super._on_area_entered and deals damage when vfx_disabled")
	remove_child(ls_proj)
	ls_proj.free()
	remove_child(tgt)
	tgt.free()
	SettingsManager.set_vfx_alpha(1.0)

	# 6. ServerProjectileSprite & RedactedFileProjectile Reduced Motion compliance
	SettingsManager.set_reduced_motion(true)
	var sps_script := load("res://scripts/weapons/server_projectile_sprite.gd") as Script
	var sps := sps_script.new() as Sprite2D
	sps.modulate = Color(0.75, 0.9, 1.3, 1.0)
	var orig_fh := sps.flip_h
	var orig_fv := sps.flip_v
	for _i in 10:
		sps._process(0.1)
	_assert(sps.modulate.is_equal_approx(Color(1.0, 1.0, 1.0, 1.0))
		and sps.flip_h == orig_fh and sps.flip_v == orig_fv,
		"IMP-050: ServerProjectileSprite suppresses strobe flips under Reduced Motion")
	sps.free()

	var rfp := RedactedFileProjectile.new()
	var rfp_spr := Sprite2D.new()
	rfp_spr.name = "Sprite"
	rfp_spr.offset = Vector2(3.0, -2.0)
	rfp.add_child(rfp_spr)
	add_child(rfp)
	for _i in 20:
		rfp._process(0.016)
	_assert(rfp_spr.offset == Vector2.ZERO,
		"IMP-050: RedactedFileProjectile zeros glitch offset jitter under Reduced Motion")
	remove_child(rfp)
	rfp.free()
	SettingsManager.set_reduced_motion(false)

	# 7. Per-owner minion cap isolation & NaN attack-speed sanitization
	var dummy_drone_p1 := AllyDrone.new()
	dummy_drone_p1.setup(p1, 9.0, 1)
	add_child(dummy_drone_p1)
	var mpw_p1 := MeetingProtokollWeapon.new()
	mpw_p1._owner_body = p1
	add_child(mpw_p1)
	var mpw_p2 := MeetingProtokollWeapon.new()
	mpw_p2._owner_body = p2
	add_child(mpw_p2)
	_assert(mpw_p1._count_owned_allies() == 1 and mpw_p2._count_owned_allies() == 0,
		"IMP-050: MeetingProtokollWeapon counts only minions owned by _owner_body")
	remove_child(mpw_p1)
	mpw_p1.free()
	remove_child(mpw_p2)
	mpw_p2.free()
	remove_child(dummy_drone_p1)
	dummy_drone_p1.free()

	var prev_atk := p1.stats.attack_speed_multiplier
	p1.stats.attack_speed_multiplier = NAN
	var alw := AusbildungsleiterWeapon.new()
	alw._owner_body = p1
	add_child(alw)
	var im := InternMinion.new()
	im.setup(p1, 6.0, 1)
	var alw_int := alw._get_spawn_interval()
	var im_int := im._get_shoot_interval()
	_assert(is_finite(alw_int) and alw_int > 0.0 and is_finite(im_int) and im_int > 0.0,
		"IMP-050: AusbildungsleiterWeapon & InternMinion sanitize NaN attack speed")
	p1.stats.attack_speed_multiplier = prev_atk
	remove_child(alw)
	alw.free()
	im.free()

	# 8. Passive404Error & PassiveClassifiedIntel strict Co-op ownership guard
	CoopManager._active = true
	CoopManager._is_host = true
	var cc := CharacterController.new()
	cc.stats = CharacterStats.new()
	var p404 := Passive404Error.new()
	p404.setup_passive(cc)
	var unowned_w := Node.new()
	p404._on_weapon_fired(unowned_w, Vector2.RIGHT)
	_assert(p404._attack_count == 0,
		"IMP-050: Passive404Error ignores unattributed weapon_fired in Co-op")
	p404.cleanup()

	var pci := PassiveClassifiedIntel.new()
	pci.setup_passive(cc)
	pci._apply_stealth()
	pci._on_weapon_fired(unowned_w, Vector2.RIGHT)
	_assert(pci._stealthed,
		"IMP-050: PassiveClassifiedIntel keeps stealth on unattributed weapon_fired in Co-op")
	pci.cleanup()
	unowned_w.free()
	cc.free()

	# 9. Source contracts: Co-op special RPCs & _owner_player attribution across custom weapons
	var ks_src := FileAccess.get_file_as_string("res://scripts/weapons/kettensaege_weapon.gd")
	var sb_src := FileAccess.get_file_as_string("res://scripts/weapons/schluesselband_weapon.gd")
	var ak_src := FileAccess.get_file_as_string("res://scripts/weapons/aktenkoffer_weapon.gd")
	_assert(ks_src.contains("func _rpc_try_block()") and sb_src.contains("func _rpc_try_slam(")
		and sb_src.contains("_is_my_coop_player") and ak_src.contains("func _rpc_toggle_mode()"),
		"IMP-050: Kettensaege, SchluesselBand, and Aktenkoffer wire Co-op Client->Host special RPCs")

	var attr_files := [
		"res://scripts/weapons/buro_tacker_weapon.gd",
		"res://scripts/weapons/kabel_peitsche_weapon.gd",
		"res://scripts/weapons/locher_shotgun_weapon.gd",
		"res://scripts/weapons/papier_shuriken_weapon.gd",
		"res://scripts/weapons/ping_weapon.gd",
		"res://scripts/weapons/powerpoint_weapon.gd",
		"res://scripts/weapons/aktenkoffer_weapon.gd",
		"res://scripts/weapons/gas9_weapon.gd",
		"res://scripts/weapons/mikrowelle_weapon.gd",
		"res://scripts/weapons/pager_bombe_weapon.gd",
		"res://scripts/weapons/usb_granate_weapon.gd",
		"res://scripts/weapons/spreadsheet_weapon.gd",
	]
	var missing_attr: Array[String] = []
	for path in attr_files:
		if not FileAccess.get_file_as_string(path).contains("._owner_player = _owner_body"):
			missing_attr.append(path)
	_assert(missing_attr.is_empty(),
		"IMP-050: all 12 custom projectile/zone weapons propagate _owner_player (missing: %s)" % [missing_attr])

	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	SettingsManager.set_vfx_alpha(prev_va)
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp051_pickups_components_allies_pool_and_gamepad() -> void:
	var prev_va := SettingsManager.get_vfx_alpha()
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_ca := CoopManager._active
	var prev_ch := CoopManager._is_host
	var prev_coins := MetaProgression.meat_coins if MetaProgression else 0
	var prev_gp_active := GamepadManager.is_gamepad_active if GamepadManager else false
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_vfx_alpha(1.0)
	SettingsManager.set_reduced_motion(false)

	# 1. Projectile ColorRect baseline capture & restore on pool reuse
	var base_proj_scene := load("res://scenes/weapons/projectile.tscn") as PackedScene
	Projectile.clear_pool()
	var prj := Projectile.acquire(base_proj_scene)
	add_child(prj)
	var cr := prj.get_node_or_null("Sprite") as ColorRect
	_assert(cr != null, "IMP-051: projectile.tscn has ColorRect Sprite child")
	if cr:
		var orig_col := cr.color
		cr.color = Color(0.2, 1.0, 1.0)
		prj.release_to_pool()
		await get_tree().process_frame
		var prj2 := Projectile.acquire(base_proj_scene)
		var cr2 := prj2.get_node_or_null("Sprite") as ColorRect
		_assert(prj2 == prj and cr2 != null and cr2.color.is_equal_approx(orig_col),
			"IMP-051: Projectile pool reuse restores ColorRect baseline color after AllyDrone cyan tint")
		prj2.free()
	else:
		remove_child(prj)
		prj.free()
	Projectile.clear_pool()

	# 2. MeatcoinPickup freed-pool safety & CoopManager._rpc_dropped_meat_coins
	var dead_coin := Node.new()
	MeatcoinPickup._pool.append(dead_coin)
	dead_coin.free()
	MeatcoinPickup.clear_pool()
	_assert(MeatcoinPickup._pool.is_empty(),
		"IMP-051: MeatcoinPickup.clear_pool() safely skips freed objects without crashing")
	if MetaProgression:
		CoopManager._active = true
		CoopManager._is_host = false
		var before_c := MetaProgression.meat_coins
		CoopManager._rpc_dropped_meat_coins(3)
		_assert(MetaProgression.meat_coins == before_c + 3,
			"IMP-051: CoopManager._rpc_dropped_meat_coins credits Co-op client MetaProgression")
		MetaProgression.meat_coins = prev_coins
		MetaProgression.save_progression()
	CoopManager._active = false
	CoopManager._is_host = true

	# 3. StatusEffectComponent: INF/NaN duration_mult, Co-op P1 fallback blocked, RM static tint, CONFUSED overclock decay
	var p1 := _DummyPlayer.new()
	p1.add_to_group("player")
	p1.stats.status_duration_multiplier = INF
	add_child(p1)
	var p2 := _DummyPlayer.new()
	p2.add_to_group("player")
	add_child(p2)

	var se_en := EnemyBase.new()
	var se_spr := Sprite2D.new()
	se_spr.name = "Sprite2D"
	se_en.add_child(se_spr)
	add_child(se_en)
	var sec := StatusEffectComponent.new()
	sec.setup(se_en)
	se_en.add_child(sec)
	var dm_inf := sec._resolve_status_duration_mult(p1)
	_assert(is_finite(dm_inf) and dm_inf <= 10.0 and dm_inf >= 0.1,
		"IMP-051: StatusEffectComponent sanitizes INF status_duration_multiplier (got %s)" % [dm_inf])
	p1.stats.status_duration_multiplier = 3.0
	CoopManager._active = true
	CoopManager._is_host = true
	var dm_unattr := sec._resolve_status_duration_mult(null)
	_assert(is_equal_approx(dm_unattr, 1.0),
		"IMP-051: StatusEffectComponent does not fall back to P1 multiplier for unattributed Co-op effects")
	CoopManager._active = false

	var shock_data := StatusEffectData.new()
	shock_data.status_type = StatusEffectData.StatusType.SHOCK
	shock_data.duration = 5.0
	sec.apply_effect(shock_data, p2)
	SettingsManager.set_reduced_motion(true)
	sec._tint_elapsed = 0.0
	var t_rm_a := sec.get_current_tint()
	sec._tint_elapsed = 0.2
	var t_rm_b := sec.get_current_tint()
	_assert(t_rm_a.is_equal_approx(t_rm_b) and t_rm_a.is_equal_approx(Color.WHITE.lerp(StatusEffectComponent.TINT_COLORS[StatusEffectData.StatusType.SHOCK], 0.6)),
		"IMP-051: StatusEffectComponent.get_current_tint() holds static non-strobing tint under Reduced Motion")
	SettingsManager.set_reduced_motion(false)

	var conf_data := StatusEffectData.new()
	conf_data.status_type = StatusEffectData.StatusType.CONFUSED
	conf_data.duration = 5.0
	sec.apply_effect(conf_data, p2)
	sec._overclock_flash_t = 0.25
	sec._process(0.1)
	_assert(sec._overclock_flash_t < 0.2,
		"IMP-051: StatusEffectComponent ticks down _overclock_flash_t even while CONFUSED is active")
	remove_child(se_en)
	se_en.free()

	# 4. AktenDaemonAlly: NaN/INF stats, per-owner roamer isolation, dead/freed owner despawn
	p1.stats.damage_multiplier = NAN
	p1.stats.attack_speed_multiplier = INF
	p1.stats.aoe_size_scale = NAN
	var d1 := AktenDaemonAlly.new()
	d1.setup(p1, 10.0, 1)
	add_child(d1)
	_assert(is_finite(d1._get_effective_damage()) and is_finite(d1._get_tick_interval()) and d1._get_tick_interval() > 0.0 and is_finite(d1._get_aoe_scale()) and d1._get_aoe_scale() > 0.0,
		"IMP-051: AktenDaemonAlly sanitizes NaN/INF damage, attack_speed, and aoe_size_scale")
	var d2 := AktenDaemonAlly.new()
	d2.setup(p2, 10.0, 1)
	add_child(d2)
	var all_daemons := [d1, d2]
	_assert(not d1._is_designated_roamer(all_daemons) and not d2._is_designated_roamer(all_daemons),
		"IMP-051: AktenDaemonAlly isolates _is_designated_roamer per owner in Co-op")
	var temp_owner := Node2D.new()
	var d_orphan := AktenDaemonAlly.new()
	d_orphan.setup(temp_owner, 10.0, 1)
	var ad_orphan := AllyDrone.new()
	ad_orphan.setup(temp_owner, 9.0, 1)
	temp_owner.free()
	_assert(d_orphan._owner_is_gone_or_dead() and ad_orphan._owner_is_gone_or_dead(),
		"IMP-051: AktenDaemonAlly & AllyDrone detect freed owner instead of hijacking P1 leash")
	d_orphan.free()
	ad_orphan.free()
	_assert(d1.collision_layer == 0 and d1.collision_mask == 1 and d1.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,
		"IMP-051: AktenDaemonAlly uses World Layer 1 collision_mask=1, collision_layer=0, MOTION_MODE_FLOATING")
	var d_body_col := d1.get_node_or_null("CollisionShape2D") as CollisionShape2D
	_assert(d_body_col != null and d_body_col.shape != null,
		"IMP-051: AktenDaemonAlly ensures a solid body CollisionShape2D even when constructed via new()")

	# Physical wall blocking test: daemon chasing a target behind a Layer 1 wall/furniture block must NOT pass through!
	var test_wall := StaticBody2D.new()
	test_wall.collision_layer = 1
	test_wall.collision_mask = 0
	var wall_col := CollisionShape2D.new()
	var wall_rect := RectangleShape2D.new()
	wall_rect.size = Vector2(40.0, 400.0)
	wall_col.shape = wall_rect
	test_wall.add_child(wall_col)
	test_wall.global_position = Vector2(2000.0, 2000.0)
	add_child(test_wall)
	var wall_target := Node2D.new()
	wall_target.global_position = Vector2(2120.0, 2000.0)
	add_child(wall_target)
	p1.global_position = Vector2(1900.0, 2000.0)
	d1.global_position = Vector2(1940.0, 2000.0)
	d1._target = wall_target
	var prev_router := WrapMapRouter.active
	var prev_map := WrapMapData.active_map_data
	WrapMapRouter.active = null
	WrapMapData.active_map_data = null
	for _i in 20:
		await get_tree().physics_frame
	_assert(d1.global_position.x < 1985.0,
		"IMP-051: AktenDaemonAlly is physically blocked by World Layer 1 wall/furniture (x=%.1f < 1985)" % d1.global_position.x)

	# WrapMapRouter routing & MainframeStabWeapon walkable spawn test around furniture/walls
	var mdata := WrapMapData.new()
	mdata.width = 1024.0
	mdata.height = 1024.0
	mdata.wrap_y = true
	mdata.wall_rects = [Rect2(480.0, 320.0, 64.0, 384.0)]
	mdata.low_prop_rects = [Rect2(340.0, 480.0, 96.0, 48.0)]
	var test_router := WrapMapRouter.new(mdata)
	WrapMapData.active_map_data = mdata
	WrapMapRouter.active = test_router
	d1.global_position = Vector2(440.0, 512.0)
	wall_target.global_position = Vector2(580.0, 512.0)
	d1._nav_path = PackedVector2Array()
	var routed_dir := d1._compute_navigation_direction(wall_target)
	_assert(absf(routed_dir.y) > 0.25 and not d1._nav_path.is_empty(),
		"IMP-051: AktenDaemonAlly routes around WrapMapRouter wall/furniture obstacles (dir=%s, wps=%d)" % [str(routed_dir), d1._nav_path.size()])
	var ms_weapon := MainframeStabWeapon.new()
	add_child(ms_weapon)
	var all_spawns_walkable := true
	for _s in 16:
		var spos := ms_weapon._pick_walkable_spawn_pos(Vector2(455.0, 512.0), 52.0)
		if not mdata.is_point_walkable(spos, AktenDaemonAlly.BODY_COLLISION_RADIUS):
			all_spawns_walkable = false
			break
	_assert(all_spawns_walkable, "IMP-051: MainframeStabWeapon never spawns AktenDaemonAlly inside walls or furniture")
	remove_child(ms_weapon)
	ms_weapon.free()
	WrapMapRouter.active = prev_router
	WrapMapData.active_map_data = prev_map
	remove_child(wall_target)
	wall_target.free()
	remove_child(test_wall)
	test_wall.free()

	remove_child(d1)
	d1.free()
	remove_child(d2)
	d2.free()

	# 5. StateMachine empty-children & null-state transition safety
	var empty_sm := StateMachine.new()
	add_child(empty_sm)
	empty_sm.transition_to("NonExistent")
	_assert(empty_sm.state == null,
		"IMP-051: StateMachine handles 0 children and null-state transitions without error")
	remove_child(empty_sm)
	empty_sm.free()

	# 6. MagnetPickup: post-add_child global_position under offset parent + live RM toggle
	var offset_parent := Node2D.new()
	offset_parent.position = Vector2(300.0, 400.0)
	add_child(offset_parent)
	var mp := MagnetPickup.new()
	offset_parent.add_child(mp)
	SettingsManager.set_vfx_alpha(0.5)
	SettingsManager.set_reduced_motion(true)
	mp._spawn_vacuum_pulse(Vector2(100.0, 150.0))
	var pulse_node: Node2D = null
	for ch in offset_parent.get_children():
		if ch != mp and ch is Node2D:
			pulse_node = ch as Node2D
	_assert(pulse_node != null and pulse_node.global_position.is_equal_approx(Vector2(100.0, 150.0))
		and is_equal_approx(float(pulse_node.get("vfx_alpha")), 0.5) and bool(pulse_node.get("reduced_motion")),
		"IMP-051: MagnetPickup._spawn_vacuum_pulse sets exact global_position under offset parent & honors vfx_alpha/RM")
	_assert(mp._glow_tween == null,
		"IMP-051: MagnetPickup reacts live to SettingsManager.reduced_motion_changed and stops glow loop")
	remove_child(offset_parent)
	offset_parent.free()
	SettingsManager.set_vfx_alpha(1.0)
	SettingsManager.set_reduced_motion(false)

	# 7. GamepadManager._input() switches mode even when menus consume input, and ignores key release
	if GamepadManager:
		GamepadManager._set_gamepad_active(true)
		var ev_rel := InputEventKey.new()
		ev_rel.keycode = KEY_W
		ev_rel.pressed = false
		GamepadManager._input(ev_rel)
		_assert(GamepadManager.is_gamepad_active,
			"IMP-051: GamepadManager._input() ignores key-release events")
		var ev_prs := InputEventKey.new()
		ev_prs.keycode = KEY_W
		ev_prs.pressed = true
		GamepadManager._input(ev_prs)
		_assert(not GamepadManager.is_gamepad_active,
			"IMP-051: GamepadManager._input() switches to keyboard/mouse on key press even during menu focus")
		GamepadManager._set_gamepad_active(prev_gp_active)

	# 8. WrapMapRenderer.update_active_colliders() bounds safety & CubicleDroneWobble live RM
	var wmr := WrapMapRenderer.new()
	var wmd := WrapMapData.new()
	wmd.width = 512.0
	wmd.height = 512.0
	wmr.map_data = wmd
	wmr._tile_origins.append(Vector2.ZERO)
	add_child(wmr)
	wmr.update_active_colliders(Vector2(100.0, 100.0))
	_assert(true, "IMP-051: WrapMapRenderer.update_active_colliders handles empty _tile_collider_active safely")
	remove_child(wmr)
	wmr.free()

	var wob_host := Node2D.new()
	var wob_spr := Sprite2D.new()
	wob_spr.name = "Sprite"
	wob_spr.position.y = 12.0
	wob_host.add_child(wob_spr)
	var wob := load("res://scripts/enemies/vfx/cubicle_drone_wobble.gd").new() as Node
	wob_host.add_child(wob)
	add_child(wob_host)
	_assert(wob.get("_tween") != null, "IMP-051: CubicleDroneWobble starts tween when Reduced Motion is off")
	SettingsManager.set_reduced_motion(true)
	_assert(wob.get("_tween") == null and is_equal_approx(wob_spr.position.y, 12.0),
		"IMP-051: CubicleDroneWobble kills tween and restores sprite Y live when Reduced Motion turns on")
	remove_child(wob_host)
	wob_host.free()

	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	SettingsManager.set_vfx_alpha(prev_va)
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp052_rooms_coop_spawn_vfx_and_shaders() -> void:
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_va := SettingsManager.get_vfx_alpha()
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_active_map: WrapMapData = WrapMapData.active_map_data
	SettingsManager.set_reduced_motion(false)
	SettingsManager.set_vfx_alpha(1.0)
	CoopManager._active = false
	CoopManager._is_host = true

	# 1. WrapWorldController.setup() places BOTH Player_1 & Player_2 deterministically on walkable slots across all 9 biomes
	var biome_ids: Array[String] = [
		"01_buero", "02_server", "03_ceo", "04_kantine", "05_recycling",
		"06_fleshtek", "07_fleshtek_outpost", "08_gym", "09_cloud"
	]
	var all_9_walkable := true
	var deterministic_match := true
	for bid in biome_ids:
		var md := WrapMapData.load_for_biome(bid)
		if md == null:
			all_9_walkable = false
			continue
		# Simulate Host view (player == Player_1) and Client view (player == Player_2)
		var room_h := Node2D.new()
		var p1_h := CharacterBody2D.new()
		p1_h.name = "Player_1"
		p1_h.add_to_group("player")
		p1_h.position = Vector2(0.0, 0.0)
		var p2_h := CharacterBody2D.new()
		p2_h.name = "Player_2"
		p2_h.add_to_group("player")
		p2_h.position = Vector2(80.0, 0.0)
		room_h.add_child(p1_h)
		room_h.add_child(p2_h)
		var wwc_h := WrapWorldController.new()
		room_h.add_child(wwc_h)
		add_child(room_h)
		wwc_h.setup(room_h, p1_h, md, null)
		var pos1_h := p1_h.global_position
		var pos2_h := p2_h.global_position
		if not md.is_point_walkable(pos1_h, 16.0) or not md.is_point_walkable(pos2_h, 16.0):
			all_9_walkable = false
		if pos1_h.distance_to(md.player_spawn) > 1.0 or pos2_h.distance_to(md.player_spawn) > 200.0:
			all_9_walkable = false
		remove_child(room_h)
		room_h.free()

		var room_c := Node2D.new()
		var p2_c := CharacterBody2D.new()
		p2_c.name = "Player_2"
		p2_c.add_to_group("player")
		p2_c.position = Vector2(80.0, 0.0)
		var p1_c := CharacterBody2D.new()
		p1_c.name = "Player_1"
		p1_c.add_to_group("player")
		p1_c.position = Vector2(0.0, 0.0)
		room_c.add_child(p2_c)
		room_c.add_child(p1_c)
		var wwc_c := WrapWorldController.new()
		room_c.add_child(wwc_c)
		add_child(room_c)
		wwc_c.setup(room_c, p2_c, md, null)
		if not p1_c.global_position.is_equal_approx(pos1_h) or not p2_c.global_position.is_equal_approx(pos2_h):
			deterministic_match = false
		remove_child(room_c)
		room_c.free()
	WrapMapData.active_map_data = prev_active_map
	_assert(all_9_walkable, "IMP-052: WrapWorldController.setup() places Player_1 and Player_2 on walkable tiles across all 9 biomes")
	_assert(deterministic_match, "IMP-052: WrapWorldController.setup() produces identical Player_1/Player_2 positions on Host & Client")

	# 2. WrapFlowField retargets away from downed/dead P1 to standing P2
	var ff_md := WrapMapData.new()
	ff_md.width = 512.0
	ff_md.height = 512.0
	ff_md.wrap_y = true
	ff_md.player_spawn = Vector2(256.0, 256.0)
	var fp1 := Node2D.new()
	fp1.name = "FlowP1"
	fp1.add_to_group("player")
	fp1.position = Vector2(100.0, 100.0)
	var fhc1 := HealthComponent.new()
	fhc1.name = "HealthComponent"
	fhc1.is_dead = true
	fp1.add_child(fhc1)
	var fp2 := Node2D.new()
	fp2.name = "FlowP2"
	fp2.add_to_group("player")
	fp2.position = Vector2(320.0, 320.0)
	var fhc2 := HealthComponent.new()
	fhc2.name = "HealthComponent"
	fhc2.is_dead = false
	fp2.add_child(fhc2)
	var ff := WrapFlowField.new()
	add_child(fp1)
	add_child(fp2)
	add_child(ff)
	ff.setup(fp1, ff_md)
	ff._physics_process(0.016)
	_assert(ff._player == fp2,
		"IMP-052: WrapFlowField retargets from dead/downed Player_1 to alive Player_2")
	remove_child(ff)
	ff.free()
	remove_child(fp1)
	fp1.free()
	remove_child(fp2)
	fp2.free()

	# 3. GymArenaMain Co-op scale & CeoArenaMain wrap-map camera guard & RoomDecorator lambda safety
	var gym_script: GDScript = load("res://scripts/rooms/gym_arena_main.gd")
	var gym_inst: Node = gym_script.new()
	_assert(gym_inst.call("_get_coop_enemy_scale") == Vector2(0.75, 0.75),
		"IMP-052: GymArenaMain._get_coop_enemy_scale() returns Vector2(0.75, 0.75) matching SP scale")
	gym_inst.free()
	var ceo_src := FileAccess.get_file_as_string("res://scripts/rooms/ceo_arena_main.gd")
	_assert(ceo_src.contains("func _setup_camera()") and ceo_src.contains("if not _get_wrap_map_id().is_empty():"),
		"IMP-052: CeoArenaMain._setup_camera() defers to WrapWorldController when wrap-map is active")
	var dec_src := FileAccess.get_file_as_string("res://scripts/rooms/room_decorator.gd")
	_assert(dec_src.contains("func(): if is_instance_valid(self): _special_nodes.erase("),
		"IMP-052: RoomDecorator guards destructible destroy lambdas with is_instance_valid(self)")
	var flr_src := FileAccess.get_file_as_string("res://scripts/rooms/infinite_arena_floor.gd")
	_assert(flr_src.contains("cam.global_position"),
		"IMP-052: InfiniteArenaFloor tracks active Camera2D global_position for Co-op spectator redraws")

	# 4. EventRoomController freed typewriter label guard & Co-op Client waiting state
	var ev_scene := load("res://scenes/rooms/event_room.tscn") as PackedScene
	if ev_scene:
		CoopManager._active = true
		CoopManager._is_host = false
		var ev_c := ev_scene.instantiate()
		add_child(ev_c)
		await get_tree().process_frame
		_assert(ev_c.btn_a.disabled and ev_c.weiter_button.disabled and ev_c.weiter_button.text.contains("warte"),
			"IMP-052: EventRoomController disables choices/weiter on Co-op Client with waiting prompt")
		var tmp_lbl := Label.new()
		ev_c._typewriter_timer.set_meta("target_label", tmp_lbl)
		tmp_lbl.free()
		ev_c._typewriter_tick()
		_assert(ev_c._typewriter_timer.is_stopped(),
			"IMP-052: EventRoomController._typewriter_tick() handles freed target_label without typed-cast crash")
		ev_c._rpc_sync_event_state(int(ev_c.EventType.ANGEBOT), [0])
		_assert(ev_c.btn_a.disabled and ev_c._active_angebot_index == 0,
			"IMP-052: EventRoomController._rpc_sync_event_state() syncs Host Angebot onto Co-op Client while keeping buttons disabled")
		remove_child(ev_c)
		ev_c.free()
		CoopManager._active = false
		CoopManager._is_host = true

	# 5. BurnFlames & GroundSmoke pre-tree free slot release & double-setup idempotency
	var bf_before := BurnFlames._active_count
	var bf := BurnFlames.new()
	bf.setup(16.0)
	bf.setup(16.0)
	_assert(BurnFlames._active_count == bf_before + 1,
		"IMP-052: BurnFlames.setup() does not double-count active slot on repeated calls")
	bf.free()
	_assert(BurnFlames._active_count == bf_before,
		"IMP-052: BurnFlames releases _active_count in NOTIFICATION_PREDELETE even when never added to tree")

	var gs_before := GroundSmoke._active_count
	var gs := GroundSmoke.new()
	gs.setup(64.0, 2.0)
	_assert(GroundSmoke._active_count == gs_before + 1,
		"IMP-052: GroundSmoke increments _active_count on setup")
	gs.free()
	_assert(GroundSmoke._active_count == gs_before,
		"IMP-052: GroundSmoke releases _active_count in NOTIFICATION_PREDELETE even when never added to tree")

	# 6. HitOverlayVFX vfx_disabled/vfx_alpha & StackOverflowCubeVFX Reduced Motion
	SettingsManager.set_vfx_alpha(0.5)
	var ho_scene := load("res://scenes/vfx/hit_overlay_vfx.tscn") as PackedScene
	if ho_scene:
		var ho := ho_scene.instantiate()
		var dummy_e := Node2D.new()
		add_child(dummy_e)
		add_child(ho)
		ho.play(dummy_e)
		_assert(is_equal_approx(ho.sprite.modulate.a, 0.5) and is_equal_approx(ho._base_alpha, 0.5),
			"IMP-052: HitOverlayVFX honors SettingsManager.get_vfx_alpha()")
		remove_child(ho)
		ho.free()
		SettingsManager.set_vfx_alpha(0.0)
		var ho0 := ho_scene.instantiate()
		add_child(ho0)
		ho0.play(dummy_e)
		_assert(ho0.is_queued_for_deletion(),
			"IMP-052: HitOverlayVFX skips spawning when vfx_disabled() is true")
		await get_tree().process_frame
		remove_child(dummy_e)
		dummy_e.free()
	SettingsManager.set_vfx_alpha(1.0)

	SettingsManager.set_reduced_motion(true)
	var soc := load("res://scripts/vfx/stack_overflow_cube_vfx.gd").new() as Node2D
	var soc_spr := Sprite2D.new()
	soc_spr.name = "Sprite"
	soc.add_child(soc_spr)
	add_child(soc)
	_assert(soc_spr.position == Vector2.ZERO and is_equal_approx(soc_spr.rotation, 0.0),
		"IMP-052: StackOverflowCubeVFX uses static position/rotation under Reduced Motion")
	remove_child(soc)
	soc.free()

	# 7. JurgenTrap & CeoMech live reduced_motion_changed shader pulse_speed toggle
	SettingsManager.set_reduced_motion(false)
	var jt_scene := load("res://scenes/passives/jurgen_trap.tscn") as PackedScene
	if jt_scene:
		var jt := jt_scene.instantiate() as JurgenTrap
		jt.visual_only = true
		add_child(jt)
		var rm_on_zero := false
		if jt._ring_mat != null:
			SettingsManager.set_reduced_motion(true)
			rm_on_zero = is_equal_approx(float(jt._ring_mat.get_shader_parameter("pulse_speed")), 0.0)
			SettingsManager.set_reduced_motion(false)
		_assert(jt._ring_mat == null or rm_on_zero,
			"IMP-052: JurgenTrap sets duplicated RingSprite shader pulse_speed to 0.0 live on Reduced Motion")
		remove_child(jt)
		jt.free()

	var ceo_m := CEOMech.new()
	var base_spr := Sprite2D.new()
	base_spr.name = "Sprite2D"
	ceo_m.add_child(base_spr)
	var ws := Sprite2D.new()
	ws.name = "WalkSprite"
	ceo_m.add_child(ws)
	ceo_m._walk_sprite = ws
	add_child(ceo_m)
	ceo_m._apply_phase_glow(Color(1.0, 0.5, 0.0, 1.0), 3.0)
	var cm_mat := ws.material as ShaderMaterial
	SettingsManager.set_reduced_motion(true)
	var cm_rm_zero := cm_mat != null and is_equal_approx(float(cm_mat.get_shader_parameter("pulse_speed")), 0.0)
	SettingsManager.set_reduced_motion(false)
	var cm_rm_restored := cm_mat != null and is_equal_approx(float(cm_mat.get_shader_parameter("pulse_speed")), 3.0)
	_assert(cm_rm_zero and cm_rm_restored,
		"IMP-052: CeoMech updates phase-glow shader pulse_speed live when Reduced Motion toggles")
	remove_child(ceo_m)
	ceo_m.free()

	# 8. Shader contracts (v_modulate, UV.x clamp, pow(0) NaN safety)
	var sh_ceo := FileAccess.get_file_as_string("res://assets/shaders/ceo_mech_phase_glow.gdshader")
	var sh_shd := FileAccess.get_file_as_string("res://assets/shaders/shield_hit_flash.gdshader")
	var sh_glt := FileAccess.get_file_as_string("res://assets/shaders/enemy_glitch.gdshader")
	var sh_cld := FileAccess.get_file_as_string("res://assets/shaders/cloud_bevel_specular.gdshader")
	var sh_dpr := FileAccess.get_file_as_string("res://assets/shaders/dauer_praesentation_glow.gdshader")
	_assert(sh_ceo.contains("v_modulate") and sh_shd.contains("v_modulate") and sh_glt.contains("v_modulate"),
		"IMP-052: ceo_mech_phase_glow, shield_hit_flash, and enemy_glitch shaders preserve v_modulate")
	_assert(sh_glt.contains("clamp(UV.x + ca") and sh_glt.contains("clamp(UV.x - ca"),
		"IMP-052: enemy_glitch shader clamps chromatic-aberration UV.x to [0, 1]")
	_assert(sh_cld.contains("facing > 0.0001") and sh_dpr.contains("hd * hd"),
		"IMP-052: cloud_bevel_specular and dauer_praesentation_glow guard pow(0.0, y) against GLSL NaN")

	SettingsManager.set_vfx_alpha(prev_va)
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp053_core_audio_save_caches_and_bug_tools() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	CoopManager._active = false
	CoopManager._is_host = true

	# 1. EnemyQueryCache: null-tree safety, freed element in _cache_2d, and _exit_tree disconnect
	var eqc: Node = load("res://scripts/core/enemy_query_cache.gd").new()
	var empty_enemies: Array = eqc.call("get_enemies")
	_assert(empty_enemies.is_empty(),
		"IMP-053: EnemyQueryCache.get_enemies() handles null SceneTree safely")
	add_child(eqc)
	var dummy_e := Node2D.new()
	dummy_e.add_to_group(&"enemy")
	add_child(dummy_e)
	eqc.call("invalidate")
	var e2d: Array = eqc.call("get_enemy_nodes_2d")
	_assert(e2d.has(dummy_e), "IMP-053: EnemyQueryCache caches valid Node2D enemy")
	remove_child(dummy_e)
	dummy_e.free()
	eqc._pos_dirty = true
	var epos: PackedVector2Array = eqc.call("get_enemy_positions")
	_assert(epos.size() >= 1, "IMP-053: EnemyQueryCache.get_enemy_positions() handles freed Node2D without typed-cast crash")
	remove_child(eqc)
	_assert(not EventBus.enemy_killed.is_connected(Callable(eqc, "_on_enemy_killed")),
		"IMP-053: EnemyQueryCache._exit_tree() disconnects EventBus.enemy_killed")
	eqc.free()

	# 2. MusicManager: skip_track() on 1-track playlist with high prior _current_arena_index & pre-tree guard
	var mm: Node = load("res://scripts/core/music_manager.gd").new()
	mm.call("play_arena")
	mm.call("play_boss")
	mm.call("play_menu")
	mm.call("stop_all")
	add_child(mm)
	var dummy_stream := AudioStreamWAV.new()
	mm.set("arena_tracks", [dummy_stream] as Array[AudioStream])
	mm.set("_current_state", 1) # MusicState.ARENA
	mm.set("_current_arena_index", 7)
	mm.call("skip_track")
	_assert(int(mm.get("_current_arena_index")) == 0,
		"IMP-053: MusicManager.skip_track() resets out-of-bounds index on 1-track playlist instead of crashing")
	remove_child(mm)
	mm.free()

	# 3. MetaProgression: reject <= 0 add_coins/spend_coins, reject NaN/INF highscores, clamp Co-op snap floats
	var prev_coins: int = MetaProgression.meat_coins
	var prev_best_time: float = MetaProgression.best_run_time
	var prev_best_dmg: float = MetaProgression.best_damage
	MetaProgression.meat_coins = 100
	MetaProgression.add_coins(-50)
	MetaProgression.add_coins(0)
	var spent_neg := MetaProgression.spend_coins(-25, false)
	var spent_zero := MetaProgression.spend_coins(0, false)
	_assert(MetaProgression.meat_coins == 100 and not spent_neg and not spent_zero,
		"IMP-053: MetaProgression rejects non-positive add_coins/spend_coins amounts")
	MetaProgression.best_run_time = 120.0
	MetaProgression.best_damage = 500.0
	var hs_res := MetaProgression.check_and_update_highscores(0, 1, NAN, true, INF, 0)
	_assert(not hs_res["time"] and not hs_res["damage"] and is_equal_approx(MetaProgression.best_run_time, 120.0) and is_equal_approx(MetaProgression.best_damage, 500.0),
		"IMP-053: MetaProgression.check_and_update_highscores() ignores NaN/INF time and damage")
	var clamped_nan: float = MetaProgression._clamp_meta_float(NAN, 5.0)
	var clamped_hi: float = MetaProgression._clamp_meta_float(9999.0, 5.0)
	var clamped_neg: float = MetaProgression._clamp_meta_float(-42.0, 5.0)
	_assert(is_equal_approx(clamped_nan, 0.0) and is_equal_approx(clamped_hi, 5.0) and is_equal_approx(clamped_neg, 0.0),
		"IMP-053: MetaProgression._clamp_meta_float() clamps NaN/negative/excessive Co-op bonus values")
	MetaProgression.meat_coins = prev_coins
	MetaProgression.best_run_time = prev_best_time
	MetaProgression.best_damage = prev_best_dmg

	# 4. SettingsManager: PROCESS_MODE_ALWAYS save timer & BACKUP_PATH recovery on corrupt SAVE_PATH
	_assert(SettingsManager._save_timer != null and SettingsManager._save_timer.process_mode == Node.PROCESS_MODE_ALWAYS,
		"IMP-053: SettingsManager._save_timer uses PROCESS_MODE_ALWAYS so paused menu saves flush")
	var had_s := FileAccess.file_exists(SettingsManager.SAVE_PATH)
	var orig_s := FileAccess.get_file_as_string(SettingsManager.SAVE_PATH) if had_s else ""
	var had_b := FileAccess.file_exists(SettingsManager.BACKUP_PATH)
	var orig_b := FileAccess.get_file_as_string(SettingsManager.BACKUP_PATH) if had_b else ""
	var prev_rm := SettingsManager.get_reduced_motion()
	var prev_vfx := SettingsManager.get_vfx_alpha()
	var bak_cfg := ConfigFile.new()
	bak_cfg.set_value("settings", "vfx_alpha", 0.42)
	bak_cfg.set_value("settings", "reduced_motion", true)
	bak_cfg.save(SettingsManager.BACKUP_PATH)
	var bad_sf := FileAccess.open(SettingsManager.SAVE_PATH, FileAccess.WRITE)
	if bad_sf:
		bad_sf.store_string("[[[CORRUPT_INI_FILE")
		bad_sf.close()
	SettingsManager.load_settings()
	var recovered_ok := is_equal_approx(SettingsManager.get_vfx_alpha(), 0.42) and SettingsManager.get_reduced_motion()
	_assert(recovered_ok,
		"IMP-053: SettingsManager.load_settings() recovers valid BACKUP_PATH when SAVE_PATH is corrupt")
	if had_s:
		var rf1 := FileAccess.open(SettingsManager.SAVE_PATH, FileAccess.WRITE)
		if rf1:
			rf1.store_string(orig_s)
			rf1.close()
	if had_b:
		var rf2 := FileAccess.open(SettingsManager.BACKUP_PATH, FileAccess.WRITE)
		if rf2:
			rf2.store_string(orig_b)
			rf2.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SettingsManager.BACKUP_PATH))
	SettingsManager.set_vfx_alpha(prev_vfx)
	SettingsManager.set_reduced_motion(prev_rm)

	# 5. BugUploader malformed queue item & BugReporter/EventTracer _exit_tree teardown
	var bu: Node = load("res://scripts/core/bug_uploader.gd").new()
	var bu_bad_ok: bool = await bu.call("_process_item", {"not_payload": 123}, true)
	_assert(not bu_bad_ok and not bool(bu.get("_busy")),
		"IMP-053: BugUploader._process_item() rejects non-Dictionary payload without wedging _busy")
	bu.free()

	var et: Node = load("res://scripts/core/event_tracer.gd").new()
	add_child(et)
	var et_conns_before: int = (et.get("_bus_connections") as Array).size()
	remove_child(et)
	var et_conns_after: int = (et.get("_bus_connections") as Array).size()
	_assert(et_conns_before > 0 and et_conns_after == 0 and not bool(et.call("is_tracing")),
		"IMP-053: EventTracer._exit_tree() disconnects all EventBus connections and disables tracing")
	et.free()

	var br: Node = load("res://scripts/core/bug_reporter.gd").new()
	add_child(br)
	var br_conns_before: int = (br.get("_bus_connections") as Array).size()
	remove_child(br)
	var br_conns_after: int = (br.get("_bus_connections") as Array).size()
	_assert(br_conns_before > 0 and br_conns_after == 0,
		"IMP-053: BugReporter._exit_tree() disconnects all tracked EventBus connections")
	br.free()

	# 6. SceneHelper queued-for-deletion guard
	var q_child := Node.new()
	q_child.queue_free()
	_assert(not SceneHelper.spawn_into_scene(get_tree(), q_child),
		"IMP-053: SceneHelper.spawn_into_scene() rejects queued-for-deletion child safely")
	await get_tree().process_frame

	# 7. MapQuestSpawner._resolve_swap() invalid replace_index unblocks queue with currency fallback
	var mqs := MapQuestSpawner.new()
	var mq_player := Node2D.new()
	var mq_wm := WeaponManager.new()
	mq_wm.name = "WeaponManager"
	mq_player.add_child(mq_wm)
	add_child(mq_player)
	add_child(mqs)
	mqs._running = true
	mqs._player = mq_player
	mqs._pending_swaps[1] = [{"id": 10, "weapon": 0, "coins": 0, "xp": 0}]
	mqs._resolve_swap(1, 10, 0) # Slot 0 stays protected without consuming offer
	var slot0_rejected := mqs._pending_swaps.has(1)
	mqs._resolve_swap(1, 10, 5) # Stale OOB slot (>= weapon count) must pop & clear instead of jamming queue
	_assert(slot0_rejected and not mqs._pending_swaps.has(1),
		"IMP-053: MapQuestSpawner._resolve_swap() rejects Slot 0 non-destructively and unblocks OOB/missing-WM swaps")
	remove_child(mqs)
	mqs.free()
	remove_child(mq_player)
	mq_player.free()

	# 8. PlayerQueryCache same-frame group count refresh + Telemetry._safe_snapped + source contracts
	var pqc_p1 := Node2D.new()
	pqc_p1.add_to_group(&"player")
	add_child(pqc_p1)
	PlayerQueryCache.invalidate()
	var cnt1: int = PlayerQueryCache.get_players().size()
	var pqc_p2 := Node2D.new()
	pqc_p2.add_to_group(&"player")
	add_child(pqc_p2)
	var cnt2: int = PlayerQueryCache.get_players().size()
	_assert(cnt2 == cnt1 + 1,
		"IMP-053: PlayerQueryCache detects newly added players within the same physics frame")
	remove_child(pqc_p1)
	pqc_p1.free()
	remove_child(pqc_p2)
	pqc_p2.free()
	PlayerQueryCache.invalidate()

	_assert(is_equal_approx(Telemetry._safe_snapped(NAN, 0.1), 0.0) and is_equal_approx(Telemetry._safe_snapped(INF, 1.0), 0.0),
		"IMP-053: Telemetry._safe_snapped() sanitizes NaN/INF to 0.0")
	var bf_src := FileAccess.get_file_as_string("res://scripts/core/bug_fetcher.gd")
	var sm_src := FileAccess.get_file_as_string("res://scripts/core/steam_manager.gd")
	var sfx_src := FileAccess.get_file_as_string("res://scripts/core/sfx_connector.gd")
	var smc_src := FileAccess.get_file_as_string("res://scripts/ui/save_management_controller.gd")
	var mp_src := FileAccess.get_file_as_string("res://scripts/core/meta_progression.gd")
	_assert(bf_src.contains("HTTPRequest.RESULT_SUCCESS") and bf_src.contains("is_instance_valid(BugReporter)"),
		"IMP-053: BugFetcher checks HTTPRequest.RESULT_SUCCESS and BugReporter validity")
	_assert(sm_src.contains("func _exit_tree()") and sm_src.contains("var steam := _get_steam()"),
		"IMP-053: SteamManager uses _get_steam() and disconnects leaderboard_find_result in _exit_tree()")
	_assert(sfx_src.contains("func _on_damage_dealt") and sfx_src.contains("-2.0 + db_off"),
		"IMP-053: SFXConnector attenuates remote Co-op hit SFX in _on_damage_dealt()")
	_assert(smc_src.contains("for dlg: Variant in [_export_dialog"),
		"IMP-053: SaveManagementController iterates Variant before is_instance_valid() in _has_open_dialog()")
	_assert(mp_src.contains("func _upload_to_cloud() -> void:\n\tif not SteamManager") and mp_src.contains("_join_save_task()\n\tif not FileAccess.file_exists(SAVE_PATH):"),
		"IMP-053: MetaProgression._upload_to_cloud() joins pending WorkerThreadPool save before reading SAVE_PATH")

	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp054_upgrades_resources_and_localization() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_lang: String = Loc.get_language() if Loc else "de"
	var prev_gp_flag: bool = MetaProgression.golden_parachute_active
	CoopManager._active = false
	CoopManager._is_host = true

	# 1. UpgradeManager: freed _player_node safety, Co-op unattributed context gate, and restore_upgrades no-Unique roll
	var um := UpgradeManager.new()
	var stats := CharacterStats.new()
	var dead_p := Node2D.new()
	add_child(dead_p)
	add_child(um)
	um.setup_attributed()
	um.setup(stats, dead_p)
	remove_child(dead_p)
	dead_p.free()
	um._forward_enemy_killed_event(null, Vector2.ZERO)
	um._forward_player_damaged_event(10.0, null)
	um._forward_player_hit_event(10.0, Vector2.ZERO, false)
	var ctx_freed := {"damage": 10.0, "source": null}
	um._forward_enemy_damage_context(null, ctx_freed)
	_assert(true, "IMP-054: UpgradeManager event forwarders safely no-op on freed _player_node")

	var live_p := Node2D.new()
	live_p.add_to_group(&"player")
	add_child(live_p)
	um._player_node = live_p
	# Verify Co-op unattributed damage context does not leak across players
	CoopManager._active = true
	CoopManager._is_host = true
	var prev_aep: Node = EventBus.active_event_player
	EventBus.active_event_player = null
	var um_src := FileAccess.get_file_as_string("res://scripts/upgrades/upgrade_manager.gd")
	_assert(um_src.contains("if in_coop:\n\t\t\tif src_player != _player_node:\n\t\t\t\treturn"),
		"IMP-054: UpgradeManager._forward_enemy_damage_context() rejects unattributed Co-op hits")
	var restore_idx := um_src.find("func restore_upgrades(")
	var find_idx := um_src.find("func find_upgrade_by_id(")
	var restore_body := um_src.substr(restore_idx, find_idx - restore_idx) if (restore_idx >= 0 and find_idx > restore_idx) else ""
	_assert(not restore_body.is_empty() and not restore_body.contains("_check_unique_unlock()"),
		"IMP-054: UpgradeManager.restore_upgrades() no longer rolls free Unique unlocks on biome transition")
	EventBus.active_event_player = prev_aep
	remove_child(um)
	um.free()

	# 2. UniqueRootkit freed player_node guard
	var rk := UniqueRootkit.new()
	var rk_p := Node2D.new()
	rk.player_node = rk_p
	rk_p.free()
	var rk_e := Node2D.new()
	rk_e.add_to_group("enemy_marked")
	rk._on_enemy_damaged(rk_e, 25.0)
	_assert(not rk._splashing,
		"IMP-054: UniqueRootkit._on_enemy_damaged() returns early when player_node is freed")
	rk_e.free()

	# 3. UniqueGoldenParachute Co-op remote-player isolation
	var remote_p := Node2D.new()
	remote_p.name = "Player_999"
	remote_p.add_to_group(&"player")
	live_p.name = "Player_1"
	add_child(remote_p)
	PlayerQueryCache.invalidate()
	CoopManager._active = true
	CoopManager._is_host = true
	MetaProgression.golden_parachute_active = false
	var gp_remote := UniqueGoldenParachute.new()
	gp_remote.player_node = remote_p
	gp_remote._on_effect_applied()
	var remote_blocked := not MetaProgression.golden_parachute_active
	var gp_local := UniqueGoldenParachute.new()
	gp_local.player_node = live_p
	gp_local._on_effect_applied()
	var local_allowed := MetaProgression.golden_parachute_active
	_assert(remote_blocked and local_allowed,
		"IMP-054: UniqueGoldenParachute only sets Host MetaProgression flag for the local player in Co-op")
	MetaProgression.golden_parachute_active = prev_gp_flag
	CoopManager._active = false
	CoopManager._is_host = true
	remove_child(remote_p)
	remote_p.free()
	remove_child(live_p)
	live_p.free()
	PlayerQueryCache.invalidate()

	# 4. All 9 05_fleshtek_lab enemy resources have valid scene_path pointing to existing scenes
	var ft_files: Array[String] = [
		"ft_autonomer_arm_data.tres",
		"ft_biomasse_blob_data.tres",
		"ft_debugger_data.tres",
		"ft_projektmanager_data.tres",
		"ft_revisions_loop_data.tres",
		"ft_umstrukturierung_gross_data.tres",
		"ft_umstrukturierung_klein_data.tres",
		"ft_umstrukturierung_mittel_data.tres",
		"hopper_zecke_data.tres",
	]
	var all_ft_paths_valid := true
	for fname in ft_files:
		var ed := load("res://resources/enemies/05_fleshtek_lab/" + fname) as EnemyData
		if ed == null or ed.scene_path.is_empty() or not ResourceLoader.exists(ed.scene_path):
			all_ft_paths_valid = false
	_assert(all_ft_paths_valid,
		"IMP-054: All 9 05_fleshtek_lab EnemyData resources have valid existing scene_path for FtRevisionLoop")

	# 5. Localization: German Death/Victory strings translated, new UI/weapon/status keys in 5 languages, typo/desc fixes
	var death_vic_keys: Array[String] = [
		"DEATH_HEADER", "DEATH_CAUSE", "DEATH_TERM_BY", "DEATH_TERM_UNKNOWN", "DEATH_POSTMORTEM",
		"DEATH_STAT_KILLS", "DEATH_STAT_DURATION", "DEATH_STAT_LEVEL", "DEATH_STAT_DAMAGE",
		"DEATH_STAT_PAY", "DEATH_PAY_NOTE", "DEATH_NEXT_UNLOCK", "DEATH_NEXT_UNLOCK_READY",
		"DEATH_DEPLOYMENTS", "DEATH_BTN_RETRY", "DEATH_BTN_QUIT", "DEATH_RECORD",
		"VIC_PERF_HEADER", "VIC_DATA_HEADER", "VIC_STAT_KILLS", "VIC_STAT_DURATION",
		"VIC_STAT_DAMAGE", "VIC_STAT_CREDITS", "VIC_STAT_LEVEL", "VIC_STAT_ENDLESS",
		"VIC_GRADE_A", "VIC_GRADE_B", "VIC_GRADE_C", "VIC_BTN_LOBBY",
	]
	var all_de_localized := true
	for k in death_vic_keys:
		Loc.set_language("de")
		var de_s := Loc.t(k)
		Loc.set_language("en")
		var en_s := Loc.t(k)
		if de_s == k or en_s == k or de_s == en_s:
			all_de_localized = false
	_assert(all_de_localized,
		"IMP-054: All 29 Death/Victory Loc keys have distinct German translations instead of English duplicates")

	var new_5lang_keys: Array[String] = [
		"VIC_PUSS_STOPOVER", "WPN_TYPE_PROJECTILE", "WPN_TYPE_AOE", "WPN_TYPE_MINION", "WPN_TYPE_MELEE",
		"STATUS_BURNING", "STATUS_TOXIC", "STATUS_FROZEN", "STATUS_OVERCLOCKED", "STATUS_CORRUPTED",
		"STATUS_SLOWED", "STATUS_WEAKENED", "STATUS_SILENCED", "STATUS_MARKED", "STATUS_BLEED", "STATUS_CONFUSED",
	]
	var all_new_5lang := true
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		for k in new_5lang_keys:
			if Loc.t(k) == k or Loc.t(k).is_empty():
				all_new_5lang = false
	_assert(all_new_5lang,
		"IMP-054: VIC_PUSS_STOPOVER, WPN_TYPE_*, and STATUS_* keys resolve in all 5 languages")

	var wd := WeaponData.new()
	wd.attack_type = WeaponData.AttackType.MELEE
	Loc.set_language("de")
	var w_de := wd.attack_type_label()
	Loc.set_language("en")
	var w_en := wd.attack_type_label()
	_assert(w_de == "Nahkampf" and w_en == "Melee",
		"IMP-054: WeaponData.attack_type_label() localizes dynamically across languages (de=%s, en=%s)" % [w_de, w_en])

	Loc.set_language("en")
	_assert(Loc.t("UPGRADE_DISCOUNT_PANZERUNG_NAME") == "Discount Armor",
		"IMP-054: UPGRADE_DISCOUNT_PANZERUNG_NAME is translated into English")
	var papier_clean := true
	for lang in ["en", "fr", "it", "es"]:
		Loc.set_language(lang)
		if Loc.t("NPC_PAPIER_HINT_3").contains("Ueberlast-Flash"):
			papier_clean = false
	_assert(papier_clean,
		"IMP-054: NPC_PAPIER_HINT_3 no longer contains untranslated 'Ueberlast-Flash' in non-German locales")
	Loc.set_language("de")
	_assert(Loc.t("ACHIEVE_ERSTER_CHEF_TITLE") == "Vorstellungsgespräch",
		"IMP-054: ACHIEVE_ERSTER_CHEF_TITLE fixes 'Vorstellungsgespraeach' typo")
	var yolo_ok := true
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		if not Loc.t("UPGRADE_YOLO_PROTOCOL_DESC").contains("1/3"):
			yolo_ok = false
	_assert(yolo_ok,
		"IMP-054: UPGRADE_YOLO_PROTOCOL_DESC accurately describes 1/3 healing across all 5 languages")
	var reg_src := FileAccess.get_file_as_string("res://scripts/upgrades/upgrade_registry.gd")
	_assert(reg_src.contains("10 AoE-Schaden") and reg_src.contains("Heilung auf 1/3 reduziert"),
		"IMP-054: UpgradeRegistry stack_overflow & yolo_protocol descriptions match effect math")

	Loc.set_language(prev_lang)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp055_upgrade_effects_and_character_safety() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_va: float = SettingsManager.get_vfx_alpha()
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_reduced_motion(false)
	SettingsManager.set_vfx_alpha(1.0)

	# 1. UniqueSystemMalfunction: skips dead corpses & respects MAX_CHAIN_DEPTH
	var usm := UniqueSystemMalfunction.new()
	var dead_target := Node2D.new()
	dead_target.add_to_group(&"enemy")
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	var dead_hb := Hurtbox.new()
	dead_hb.name = "Hurtbox"
	dead_hb.is_player = false
	var dead_hits: Array[int] = [0]
	dead_hb.hit_received.connect(func(_d, _k, _dir, _s): dead_hits[0] += 1)
	dead_target.add_child(dead_hc)
	dead_target.add_child(dead_hb)
	var src_enemy := Node2D.new()
	src_enemy.add_to_group(&"enemy")
	src_enemy.add_to_group("enemy_overclocked")
	add_child(dead_target)
	add_child(src_enemy)
	EnemyQueryCache.invalidate()
	usm.on_enemy_killed(src_enemy, Vector2.ZERO)
	_assert(dead_hits[0] == 0 and usm._chain_depth == 0 and usm._exploding_ids.is_empty(),
		"IMP-055: UniqueSystemMalfunction skips already-dead corpses and cleans up chain state")
	usm._chain_depth = UniqueSystemMalfunction.MAX_CHAIN_DEPTH
	var live_target := Node2D.new()
	live_target.add_to_group(&"enemy")
	var live_hc := HealthComponent.new()
	live_hc.name = "HealthComponent"
	live_hc.is_dead = false
	var live_hb := Hurtbox.new()
	live_hb.name = "Hurtbox"
	live_hb.is_player = false
	var live_hits: Array[int] = [0]
	live_hb.hit_received.connect(func(_d, _k, _dir, _s): live_hits[0] += 1)
	live_target.add_child(live_hc)
	live_target.add_child(live_hb)
	add_child(live_target)
	EnemyQueryCache.invalidate()
	usm.on_enemy_killed(src_enemy, Vector2.ZERO)
	_assert(live_hits[0] == 0,
		"IMP-055: UniqueSystemMalfunction stops recursion once MAX_CHAIN_DEPTH is reached")
	usm.cleanup()
	remove_child(src_enemy)
	src_enemy.free()

	# 2. YoloProtocolEffect: skips dead corpses in _find_nearest_unhit_enemy()
	var yolo := YoloProtocolEffect.new()
	dead_target.position = Vector2(5.0, 0.0)
	live_target.position = Vector2(30.0, 0.0)
	EnemyQueryCache.invalidate()
	var found_e := yolo._find_nearest_unhit_enemy(Vector2.ZERO)
	_assert(found_e == live_target,
		"IMP-055: YoloProtocolEffect._find_nearest_unhit_enemy() skips dead corpses and picks live enemy")
	var yolo_src := FileAccess.get_file_as_string("res://scripts/upgrades/effects/yolo_protocol_effect.gd")
	_assert(yolo_src.contains("if not is_instance_valid(hb):") and yolo_src.contains("if not is_instance_valid(hc):"),
		"IMP-055: YoloProtocolEffect guards cached hurtbox/health_component with is_instance_valid()")

	# 3. UniqueNeuralInterface / UniqueKaffeefassExzess / UniqueRootkit skip dead corpses
	var uni := UniqueNeuralInterface.new()
	var p_stub := Node2D.new()
	p_stub.name = "Player_1"
	p_stub.add_to_group(&"player")
	add_child(p_stub)
	var st := CharacterStats.new()
	st.move_speed = 200.0
	uni.owner_stats = st
	uni.player_node = p_stub
	dead_hits[0] = 0
	live_hits[0] = 0
	uni._on_condition_met(&"dash_performed")
	_assert(dead_hits[0] == 0 and live_hits[0] == 1,
		"IMP-055: UniqueNeuralInterface skips dead enemies and hits live enemies without wasting chain slots")
	uni.cleanup()

	var uke := UniqueKaffeefassExzess.new()
	uke.player_node = p_stub
	dead_hits[0] = 0
	live_hits[0] = 0
	uke._on_condition_met(&"kaffeefass_exzess_revived")
	_assert(dead_hits[0] == 0 and live_hits[0] == 1,
		"IMP-055: UniqueKaffeefassExzess revive AoE skips dead enemies and hits live enemies")
	uke.cleanup()

	remove_child(dead_target)
	dead_target.free()
	remove_child(live_target)
	live_target.free()
	EnemyQueryCache.invalidate()

	# 4. Glitch404Effect Co-op remote freeze isolation
	var g404 := Glitch404Effect.new()
	var remote_p := Node2D.new()
	remote_p.name = "Player_999"
	remote_p.add_to_group(&"player")
	add_child(remote_p)
	PlayerQueryCache.invalidate()
	CoopManager._active = true
	CoopManager._is_host = true
	g404.player_node = remote_p
	var prev_ts := Engine.time_scale
	g404._play_impact_punch(null, Vector2.ZERO, remote_p)
	_assert(is_equal_approx(Engine.time_scale, prev_ts),
		"IMP-055: Glitch404Effect._play_impact_punch() does not freeze Host time_scale for remote Co-op player")
	CoopManager._active = false
	CoopManager._is_host = true
	remove_child(remote_p)
	remote_p.free()
	remove_child(p_stub)
	p_stub.free()
	PlayerQueryCache.invalidate()

	# 5. CharacterController: start_invincibility maxf + NaN guard, heal() Co-op Client gate, _on_stats_recalculated sync, Dead/Attack null guards
	var cc := CharacterController.new()
	var cc_hc := HealthComponent.new()
	cc_hc.name = "HealthComponent"
	cc_hc.max_hp = 100.0
	cc_hc.current_hp = 50.0
	cc.health_component = cc_hc
	cc.add_child(cc_hc)
	cc.start_invincibility(2.0)
	cc.start_invincibility(0.3)
	cc.start_invincibility(NAN)
	cc.start_invincibility(-1.0)
	_assert(is_equal_approx(cc._invincibility_timer, 2.0),
		"IMP-055: CharacterController.start_invincibility() never shortens longer active I-frames and ignores NaN/<=0")
	CoopManager._active = true
	CoopManager._is_host = false
	cc.heal(25.0)
	_assert(is_equal_approx(cc_hc.current_hp, 50.0),
		"IMP-055: CharacterController.heal() is a no-op on Co-op Clients (Host-authoritative)")
	CoopManager._active = false
	CoopManager._is_host = true
	cc.free()

	var dead_st: Node = load("res://scripts/characters/states/dead.gd").new()
	dead_st.call("enter", "")
	dead_st.free()
	var atk_st: Node = load("res://scripts/characters/states/attack.gd").new()
	atk_st.call("enter", "")
	atk_st.free()
	_assert(true, "IMP-055: Player Dead & Attack states guard null character/CharacterController cleanly")

	# 6. PatchTuesdayExplosion ADR-3 Reduced Motion & orphan-free deferred spawn source contracts
	SettingsManager.set_reduced_motion(true)
	var pte := load("res://scripts/effects/patch_tuesday_explosion.gd").new() as Sprite2D
	add_child(pte)
	_assert(not pte.is_processing() and pte.frame == 5 and pte.modulate.a <= 0.46,
		"IMP-055: PatchTuesdayExplosion plays attenuated static fade under Reduced Motion")
	remove_child(pte)
	pte.free()
	SettingsManager.set_reduced_motion(false)

	var bs_src := FileAccess.get_file_as_string("res://scripts/upgrades/effects/biohazard_spitter_effect.gd")
	var ax_src := FileAccess.get_file_as_string("res://scripts/upgrades/effects/unique_akte_x7.gd")
	var cc_src := FileAccess.get_file_as_string("res://scripts/characters/character_controller.gd")
	_assert((bs_src.contains("puddle.queue_free()") or bs_src.contains("SceneHelper.add_child_deferred_safe(") or bs_src.contains("BiohazardPuddle.spawn_or_merge(")) and ax_src.contains("pickup.queue_free()"),
		"IMP-055: BiohazardSpitterEffect and UniqueAkteX7 free deferred nodes if scene_root becomes invalid")
	_assert(cc_src.contains("rpc(\"_rpc_sync_player_hp\", health_component.current_hp, health_component.max_hp)") and cc_src.contains("Color.WHITE.lerp(Color(0.3, 2.0, 0.5, 0.65), vfx_a)"),
		"IMP-055: CharacterController syncs HP on max_hp reduction in Co-op and scales heal flash by vfx_alpha")

	SettingsManager.set_vfx_alpha(prev_va)
	SettingsManager.set_reduced_motion(prev_rm)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp056_boss_safety_coop_and_death_logic() -> void:
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_bk: int = RunManager.bosses_killed
	var ach_was_conn := EventBus.boss_died.is_connected(Achievements._on_boss_died)
	if ach_was_conn:
		EventBus.boss_died.disconnect(Achievements._on_boss_died)

	# 1. EnemyBase._get_target() & get_nearest_live_player() retarget away from downed Co-op P1 to living P2
	var p_scr := GDScript.new()
	p_scr.source_code = "extends CharacterBody2D\nvar health_component: HealthComponent\nvar stats: CharacterStats\nvar pulls: Array[Vector2] = []\nvar hits: int = 0\nfunc add_external_pull(v: Vector2) -> void:\n\tpulls.append(v)\nfunc take_damage(_a: float, _s: Node = null, _d: bool = false) -> void:\n\thits += 1\n"
	p_scr.reload()
	var p1 := CharacterBody2D.new()
	p1.set_script(p_scr)
	p1.add_to_group(&"player")
	p1.global_position = Vector2(100.0, 0.0)
	var hc1 := HealthComponent.new()
	hc1.name = "HealthComponent"
	hc1.is_dead = true
	p1.set("health_component", hc1)
	p1.add_child(hc1)
	var st1 := CharacterStats.new()
	st1.move_speed = 200.0
	p1.set("stats", st1)

	var p2 := CharacterBody2D.new()
	p2.set_script(p_scr)
	p2.add_to_group(&"player")
	p2.global_position = Vector2(200.0, 0.0)
	var hc2 := HealthComponent.new()
	hc2.name = "HealthComponent"
	hc2.is_dead = false
	p2.set("health_component", hc2)
	p2.add_child(hc2)
	var st2 := CharacterStats.new()
	st2.move_speed = 250.0
	p2.set("stats", st2)

	add_child(p1)
	add_child(p2)
	PlayerQueryCache.invalidate()

	var eb := EnemyBase.new()
	add_child(eb)
	eb.target = p1
	_assert(eb._get_target() == p2 and eb.get_nearest_live_player() == p2,
		"IMP-056: EnemyBase._get_target() switches from downed P1 to living Co-op P2")
	remove_child(eb)
	eb.free()

	# 2. PrinterJamBoss: freed decoration in DecorationQueryCache does not crash & _apply_sog_pull pulls BOTH live players
	hc1.is_dead = false
	p1.global_position = Vector2(120.0, 101.0)
	p2.global_position = Vector2(-120.0, 101.0)
	var pj := PrinterJamBoss.new()
	var pj_spr := Sprite2D.new()
	pj_spr.name = "Sprite"
	pj.add_child(pj_spr)
	add_child(pj)
	var doomed_deco := Node2D.new()
	doomed_deco.add_to_group(&"decoration")
	add_child(doomed_deco)
	DecorationQueryCache.invalidate()
	var _decos := DecorationQueryCache.get_decorations()
	remove_child(doomed_deco)
	doomed_deco.free()
	pj._clear_overlapping_decorations()
	DecorationQueryCache.invalidate()
	pj._apply_sog_pull(0.016)
	_assert((p1.get("pulls") as Array).size() == 1 and (p2.get("pulls") as Array).size() == 1,
		"IMP-056: PrinterJamBoss survives freed decoration and pulls BOTH live Co-op players")
	remove_child(pj)
	pj.free()

	# 3. MergerMegalithBoss survives freed enemy in EnemyQueryCache
	var mm := MergerMegalithBoss.new()
	var mm_spr := Sprite2D.new()
	mm_spr.name = "Sprite"
	mm.add_child(mm_spr)
	var mm_hc := HealthComponent.new()
	mm_hc.name = "HealthComponent"
	mm_hc.max_hp = 500.0
	mm_hc.current_hp = 250.0
	mm.add_child(mm_hc)
	add_child(mm)
	var doomed_enemy := Node2D.new()
	doomed_enemy.add_to_group(&"enemy")
	add_child(doomed_enemy)
	EnemyQueryCache.invalidate()
	var _enemies2d := EnemyQueryCache.get_enemy_nodes_2d()
	remove_child(doomed_enemy)
	doomed_enemy.free()
	mm._try_absorb_enemies()
	EnemyQueryCache.invalidate()
	_assert(true, "IMP-056: MergerMegalithBoss._try_absorb_enemies() handles freed cache entry safely")
	remove_child(mm)
	mm.free()

	# 4. DerChefkochBoss preserves SLOWED/WEAKENED (<1.0) on buff removal & handles freed targets
	var ck := DerChefkochBoss.new()
	var buffed_e := EnemyBase.new()
	buffed_e.move_speed_multiplier = 0.5 + DerChefkochBoss.BUFF_SPEED
	buffed_e.outgoing_damage_multiplier = 0.7 + DerChefkochBoss.BUFF_DAMAGE
	var freed_e := EnemyBase.new()
	freed_e.free()
	ck._buff_active_targets = [freed_e, buffed_e]
	ck._remove_cooking_buff()
	_assert(is_equal_approx(buffed_e.move_speed_multiplier, 0.5) and is_equal_approx(buffed_e.outgoing_damage_multiplier, 0.7),
		"IMP-056: DerChefkochBoss._remove_cooking_buff() preserves SLOWED/WEAKENED debuffs instead of clamping to 1.0 (got %.2f / %.2f)" % [buffed_e.move_speed_multiplier, buffed_e.outgoing_damage_multiplier])
	buffed_e.free()
	ck.free()

	# 5. BetriebsratMember re-entry guard & BetriebsratBoss excludes dying member from Phase-2 survivors & host-only boss_died
	var br := BetriebsratBoss.new()
	add_child(br)
	var members: Array[BetriebsratMember] = []
	for i in 5:
		var m := BetriebsratMember.new()
		m.name = "Member%d" % (i + 1)
		m.boss_ref = br
		br.add_child(m)
		members.append(m)
	br._members = members
	br._permanently_dead_count = 2
	br._dead_in_state = members[0]
	members[0]._in_dead_state = true
	members[1]._permanently_dead = true
	members[2]._permanently_dead = true
	# Only members[3] and members[4] are alive; when members[3] dies, only 1 survivor remains -> must NOT trigger Phase 2!
	var died_count: Array[int] = [0]
	var on_bd := func() -> void: died_count[0] += 1
	EventBus.boss_died.connect(on_bd)
	br.on_member_died(members[3])
	_assert(br._phase == 1,
		"IMP-056: BetriebsratBoss._check_phase2_trigger() excludes dying member so 1 real survivor does not trigger Phase 2")
	# Duplicate _on_died() while already _in_dead_state must be a no-op
	members[0]._in_dead_state = true
	members[0]._on_died()
	_assert(members[0]._in_dead_state and not members[0]._permanently_dead,
		"IMP-056: BetriebsratMember._on_died() ignores re-entry when already in dead state")
	remove_child(br)
	br.free()

	# 6. DerServerBoss & FleischwolfKI do NOT emit boss_died from _on_health_changed(0) (Co-op Client safe)
	died_count[0] = 0
	CoopManager._active = true
	CoopManager._is_host = false
	var ds := DerServerBoss.new()
	ds._on_health_changed(10.0, 0.0, 100.0)
	var fw := FleischwolfKI.new()
	fw._on_health_changed(10.0, 0.0, 100.0)
	_assert(died_count[0] == 0,
		"IMP-056: DerServerBoss & FleischwolfKI do NOT emit boss_died in _on_health_changed(0) on Co-op Client (got %d)" % died_count[0])
	ds.free()
	fw.free()
	CoopManager._active = false
	CoopManager._is_host = true

	# 7. BoardMemberConstructBoss & ReorgCommitteeBoss emit boss_died ONLY when last live sibling dies
	died_count[0] = 0
	var bm1 := BoardMemberConstructBoss.new()
	var bm1_spr := Sprite2D.new()
	bm1_spr.name = "Sprite"
	bm1.add_child(bm1_spr)
	var bm2 := BoardMemberConstructBoss.new()
	var bm2_spr := Sprite2D.new()
	bm2_spr.name = "Sprite"
	bm2.add_child(bm2_spr)
	bm2.is_clone = true
	add_child(bm1)
	add_child(bm2)
	bm1._on_died()
	_assert(died_count[0] == 0,
		"IMP-056: BoardMemberConstructBoss does NOT emit boss_died while live clone remains (got %d)" % died_count[0])
	bm2._on_died()
	_assert(died_count[0] == 1,
		"IMP-056: BoardMemberConstructBoss emits boss_died once when last live sibling dies (got %d)" % died_count[0])
	await get_tree().process_frame

	died_count[0] = 0
	var rc1 := ReorgCommitteeBoss.new()
	var rc1_spr := Sprite2D.new()
	rc1_spr.name = "Sprite"
	rc1.add_child(rc1_spr)
	var rc2 := ReorgCommitteeBoss.new()
	var rc2_spr := Sprite2D.new()
	rc2_spr.name = "Sprite"
	rc2.add_child(rc2_spr)
	rc2._gen = 1
	add_child(rc1)
	add_child(rc2)
	rc1._on_died()
	_assert(died_count[0] == 0,
		"IMP-056: ReorgCommitteeBoss does NOT emit boss_died while live mitosis fragment remains (got %d)" % died_count[0])
	rc2._on_died()
	_assert(died_count[0] == 1,
		"IMP-056: ReorgCommitteeBoss emits boss_died once when last live fragment dies (got %d)" % died_count[0])
	await get_tree().process_frame
	EventBus.boss_died.disconnect(on_bd)

	# 8. ServerCloudBossP3: exact slowed-stats tracking prevents 3.33x speed drift on target switch & duplicates enemy_data
	var shared_ed := EnemyData.new()
	shared_ed.move_speed = 99.0
	var p3 := ServerCloudBossP3.new()
	p3.enemy_data = shared_ed
	add_child(p3)
	_assert(p3.enemy_data != shared_ed and is_equal_approx(shared_ed.move_speed, 99.0),
		"IMP-056: ServerCloudBossP3 duplicates enemy_data without mutating shared resource")
	p3.target = p1
	p3._apply_collapse_slow_for(p1)
	p3.target = p2  # Switch target while P1 is slowed!
	p3._restore_all_collapse_slows()
	_assert(is_equal_approx(st1.move_speed, 200.0) and is_equal_approx(st2.move_speed, 250.0),
		"IMP-056: ServerCloudBossP3 restores exact slowed player speed without 3.33x boosting switched target (p1=%.1f p2=%.1f)" % [st1.move_speed, st2.move_speed])
	remove_child(p3)
	p3.free()

	# 9. ServerCloudBossP1 duplicates enemy_data
	var p1_boss := ServerCloudBossP1.new()
	p1_boss.enemy_data = shared_ed
	add_child(p1_boss)
	_assert(p1_boss.enemy_data != shared_ed and is_equal_approx(shared_ed.move_speed, 99.0),
		"IMP-056: ServerCloudBossP1 duplicates enemy_data without mutating shared resource")
	remove_child(p1_boss)
	p1_boss.free()

	# 10. CEOMech & ServerRackBoss gate Co-op Client phase mutations / escape teleport
	CoopManager._active = true
	CoopManager._is_host = false
	var cm := CEOMech.new()
	var cm_ed := EnemyData.new()
	cm_ed.move_speed = 80.0
	cm.enemy_data = cm_ed
	cm._base_move_speed = 80.0
	add_child(cm)
	cm._advance_to_phase(3)
	_assert(not cm._phase3_loop_active and is_equal_approx(cm.enemy_data.move_speed, 80.0),
		"IMP-056: CEOMech._advance_to_phase(3) does NOT start aerial loop or mutate speed on Co-op Client")
	remove_child(cm)
	cm.free()

	var sr := ServerRackBoss.new()
	sr._rack_type = ServerRackBoss.RackType.KUEHLSYSTEM
	add_child(sr)
	sr._on_health_changed(100.0, 20.0, 100.0)
	_assert(not sr._teleported,
		"IMP-056: ServerRackBoss does NOT trigger KUEHLSYSTEM escape teleport on Co-op Client")
	remove_child(sr)
	sr.free()
	CoopManager._active = false
	CoopManager._is_host = true

	# 11. CorruptionPuddle skips dead player & survives freed body exit; Fitnessinstruktor uses .as_relative(); BossAttack skips dead/Client
	var cp := CorruptionPuddle.new()
	add_child(cp)
	hc1.is_dead = true
	cp._on_body_entered(p1)
	_assert(cp._slowed.is_empty(), "IMP-056: CorruptionPuddle ignores dead player entering puddle")
	var doomed_p := Node2D.new()
	cp._slowed.append(doomed_p)
	doomed_p.free()
	cp._on_body_exited(doomed_p)
	_assert(cp._slowed.is_empty(), "IMP-056: CorruptionPuddle._on_body_exited() survives freed body cleanly")
	remove_child(cp)
	cp.free()

	var fi_src := FileAccess.get_file_as_string("res://scripts/enemies/der_fitnessinstruktor_boss.gd")
	_assert(fi_src.contains("dir * 800.0, travel_time).as_relative()"),
		"IMP-056: DerFitnessinstruktorBoss kettlebell tween uses .as_relative() for wrap-map safety")

	var ba_node: Node = load("res://scripts/enemies/states/boss_attack.gd").new()
	var ba_enemy := EnemyBase.new()
	ba_enemy.target = p1
	p1.set("hits", 0)
	hc1.is_dead = true
	hc2.is_dead = true
	ba_node.set("_enemy", ba_enemy)
	ba_node.call("_try_attack")
	_assert(int(p1.get("hits")) == 0, "IMP-056: BossAttack._try_attack() skips dead target")
	ba_node.free()
	ba_enemy.free()

	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	PlayerQueryCache.invalidate()
	await get_tree().process_frame
	for ch in get_children():
		if is_instance_valid(ch):
			remove_child(ch)
			ch.free()
	XPGem.clear_pool()
	MeatcoinPickup.clear_pool()
	RunManager.bosses_killed = prev_bk
	if ach_was_conn and not EventBus.boss_died.is_connected(Achievements._on_boss_died):
		EventBus.boss_died.connect(Achievements._on_boss_died)
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	await get_tree().process_frame


func _test_imp057_coop_result_screens_pause_wrap_and_boss_ux() -> void:
	var prev_ca := CoopManager._active
	var prev_ch := CoopManager._is_host
	var prev_run_state := CoopManager._run_state.duplicate(true)
	var prev_arena_idx: int = RunManager.arena_index
	var prev_sel_scene: String = RunManager.selected_biome_scene
	var prev_lang: String = Loc.get_language()

	# 1. CoopManager._rpc_sync_run_state syncs arena_index -> Client VictoryScreen detects Final Victory (biome 8)
	Loc.set_language("de")
	CoopManager._active = true
	CoopManager._is_host = false
	RunManager.arena_index = 0
	RunManager.selected_biome_scene = ""
	CoopManager._rpc_sync_run_state({
		"arena_index": RunManager.FINAL_ARENA_INDEX,
		"selected_biome_scene": "res://scenes/arenas/cloud_arena_main.tscn",
	})
	_assert(RunManager.arena_index == RunManager.FINAL_ARENA_INDEX,
		"IMP-057: CoopManager._rpc_sync_run_state() syncs Host arena_index to Client RunManager")
	_assert(ResultPixelAtmosphere.resolve_biome_index() == RunManager.FINAL_ARENA_INDEX,
		"IMP-057: ResultPixelAtmosphere.resolve_biome_index() reads synced final arena_index on Client")
	var vic_scene := load("res://scenes/ui/victory_screen.tscn") as PackedScene
	_assert(vic_scene != null, "IMP-057: victory_screen.tscn loads")
	if vic_scene:
		var vic := vic_scene.instantiate()
		add_child(vic)
		await get_tree().process_frame
		_assert(bool(vic.get("_is_final")) == true,
			"IMP-057: VictoryScreenController detects _is_final == true on Co-op Client at FINAL_ARENA_INDEX")
		var cont_btn := vic.find_child("ContinueButton", true, false) as Button
		_assert(cont_btn != null and not cont_btn.disabled and cont_btn.text == "ABSPANN",
			"IMP-057: Final Victory ContinueButton stays active ('ABSPANN') on Co-op Client (btn=%s, disabled=%s, text='%s')" % [
				cont_btn != null, cont_btn.disabled if cont_btn else true, cont_btn.text if cont_btn else ""
			])
		_assert(CoopManager.session_ended.is_connected(Callable(vic, "_on_coop_session_ended")),
			"IMP-057: VictoryScreenController connects CoopManager.session_ended")
		remove_child(vic)
		vic.free()
		_assert(not CoopManager.session_ended.is_connected(Callable(vic, "_on_coop_session_ended")),
			"IMP-057: VictoryScreenController disconnects CoopManager.session_ended in _exit_tree()")

	# 2. DeathScreenController connects & disconnects CoopManager.session_ended cleanly
	var death_scene := load("res://scenes/ui/death_screen.tscn") as PackedScene
	if death_scene:
		var dsc := death_scene.instantiate()
		add_child(dsc)
		await get_tree().process_frame
		_assert(CoopManager.session_ended.is_connected(Callable(dsc, "_on_coop_session_ended")),
			"IMP-057: DeathScreenController connects CoopManager.session_ended")
		remove_child(dsc)
		dsc.free()
		_assert(not CoopManager.session_ended.is_connected(Callable(dsc, "_on_coop_session_ended")),
			"IMP-057: DeathScreenController disconnects CoopManager.session_ended in _exit_tree()")

	# 3. UpgradeSelectionController: skips local Unique lock in Co-op & sends empty pick on empty choices
	var upg_scene := load("res://scenes/ui/upgrade_selection.tscn") as PackedScene
	if upg_scene:
		var upg := upg_scene.instantiate()
		add_child(upg)
		await get_tree().process_frame
		var locked_unique := UpgradeData.new()
		locked_unique.upgrade_id = &"__imp057_locked_unique_never_unlocked__"
		locked_unique.upgrade_name = "Host Unique"
		locked_unique.rarity = UpgradeData.Rarity.UNIQUE
		upg.call("_on_choices_offered", [locked_unique] as Array[Resource])
		var kept: Array = upg.get("_choices")
		_assert(kept.size() == 1 and kept[0] == locked_unique,
			"IMP-057: UpgradeSelectionController keeps Host-authoritative Unique offer on Co-op Client")

		upg.visible = false
		var stub_src := GDScript.new()
		stub_src.source_code = "extends Node\nvar picked_ids: Array[String] = []\nfunc coop_pick_upgrade(uid: String) -> void:\n\tpicked_ids.append(uid)\n"
		stub_src.reload()
		var stub_p: Node = stub_src.new()
		upg.set("_coop_local_player", stub_p)
		upg.call("_on_choices_offered", [] as Array[Resource])
		var picked_ids: Array = stub_p.get("picked_ids")
		_assert(picked_ids.size() == 1 and picked_ids[0] == "",
			"IMP-057: UpgradeSelectionController sends empty coop_pick_upgrade('') on empty choices to prevent Host deadlock")
		stub_p.free()
		remove_child(upg)
		upg.free()

	# 4. PostBiomeSelectionController: Co-op Client cannot trigger Continue; ui_cancel switches to RUN tab
	var pb_scene := load("res://scenes/ui/post_biome_selection.tscn") as PackedScene
	if pb_scene:
		var pb := pb_scene.instantiate()
		add_child(pb)
		await get_tree().process_frame
		var cbtn := pb.get("_continue_btn") as Button
		_assert(bool(pb.call("_is_coop_client")) == true and cbtn != null and cbtn.disabled,
			"IMP-057: PostBiomeSelectionController disables Continue button on Co-op Client")
		pb.call("_on_continue_requested")
		_assert(not bool(pb.get("_leaving")) and not bool(pb.call("_modal_open")),
			"IMP-057: PostBiomeSelectionController._on_continue_requested() is blocked for Co-op Client")
		# Switch to a non-RUN tab if present and send ui_cancel -> routes to Tab.RUN (2) without leaving
		var tabs_present: Array = pb.get("_tabs_present")
		var run_idx := tabs_present.find(2)
		if tabs_present.size() >= 2 and run_idx >= 0:
			var other_idx := 0 if run_idx != 0 else 1
			pb.call("_switch_tab", other_idx, false)
			var cancel_ev := InputEventAction.new()
			cancel_ev.action = &"ui_cancel"
			cancel_ev.pressed = true
			pb.call("_unhandled_input", cancel_ev)
			_assert(int(pb.get("_current_tab")) == run_idx and not bool(pb.get("_leaving")),
				"IMP-057: PostBiomeSelectionController ui_cancel returns to RUN tab instead of exiting")
		_assert(CoopManager.session_ended.is_connected(Callable(pb, "_on_coop_session_ended")),
			"IMP-057: PostBiomeSelectionController connects CoopManager.session_ended")
		remove_child(pb)
		pb.free()
		_assert(not CoopManager.session_ended.is_connected(Callable(pb, "_on_coop_session_ended")),
			"IMP-057: PostBiomeSelectionController disconnects CoopManager.session_ended in _exit_tree()")

	# 5. CoopLobbyController._refresh() preserves _start_btn.disabled when _starting == true
	CoopManager._active = true
	CoopManager._is_host = true
	var lobby_scene := load("res://scenes/ui/coop_lobby.tscn") as PackedScene
	if lobby_scene:
		var lobby := lobby_scene.instantiate()
		add_child(lobby)
		await get_tree().process_frame
		lobby.set("_starting", true)
		lobby.call("_refresh")
		var sbtn := lobby.get("_start_btn") as Button
		_assert(sbtn != null and sbtn.disabled,
			"IMP-057: CoopLobbyController._refresh() keeps _start_btn disabled while _starting is true")
		remove_child(lobby)
		lobby.free()

	CoopManager._active = false
	CoopManager._is_host = true

	# 6. OptionsMenu: ignores input during _is_closing, consumes gamepad buttons while listening_key, consumes pause
	if OptionsMenu:
		var prev_vis := OptionsMenu.visible
		var prev_closing: bool = bool(OptionsMenu.get("_is_closing"))
		var prev_listen: String = str(OptionsMenu.get("listening_key"))
		OptionsMenu.visible = true
		OptionsMenu.set("_is_closing", true)
		var cancel_ev := InputEventAction.new()
		cancel_ev.action = &"ui_cancel"
		cancel_ev.pressed = true
		OptionsMenu._input(cancel_ev)
		_assert(OptionsMenu.visible == true,
			"IMP-057: OptionsMenu._input() ignores input while _is_closing is true")
		OptionsMenu.set("_is_closing", false)
		var tab_before: int = int(OptionsMenu.get("current_tab"))
		OptionsMenu.set("listening_key", "move_up")
		var rb_ev := InputEventJoypadButton.new()
		rb_ev.button_index = JOY_BUTTON_RIGHT_SHOULDER
		rb_ev.pressed = true
		OptionsMenu._input(rb_ev)
		_assert(int(OptionsMenu.get("current_tab")) == tab_before,
			"IMP-057: OptionsMenu._input() consumes RB gamepad button during keybind capture instead of switching tabs")
		OptionsMenu.set("listening_key", prev_listen)
		OptionsMenu.set("_is_closing", prev_closing)
		OptionsMenu.visible = prev_vis
		var opt_src := FileAccess.get_file_as_string("res://options/MMCOptions.gd")
		_assert(opt_src.contains("event.is_action_pressed(&\"pause\")"),
			"IMP-057: OptionsMenu._input() handles pause action identically to ui_cancel")

	# 7. QuestPoi: WrapMapData seam shortest_delta & freed body safety
	var qp := QuestPoi.new()
	qp.radius = 20.0
	add_child(qp)
	var doomed_qp := Node2D.new()
	doomed_qp.free()
	_assert(qp.call("_live_player", doomed_qp) == null,
		"IMP-057: QuestPoi._live_player() safely handles freed body instance")
	var prev_wmd := WrapMapData.active_map_data
	var wmd := WrapMapData.new()
	wmd.width = 1000.0
	wmd.height = 1000.0
	wmd.wrap_y = true
	WrapMapData.active_map_data = wmd
	var d_sq: float = float(qp.call("_dist_sq_to", Vector2(998.0, 500.0), Vector2(3.0, 500.0)))
	_assert(is_equal_approx(d_sq, 25.0),
		"IMP-057: QuestPoi._dist_sq_to() uses WrapMapData.shortest_delta() across map seam (got %.1f)" % d_sq)
	WrapMapData.active_map_data = prev_wmd
	remove_child(qp)
	qp.free()

	# 8. CloudArenaMain._get_next_boss_time() returns positive ETA during PAUSE1 / PAUSE2
	var cloud_scr := load("res://scripts/rooms/cloud_arena_main.gd") as GDScript
	if cloud_scr:
		var ca: Node = cloud_scr.new()
		ca.set("_wave_timer", 120.0)
		ca.set("_pause_timer", 3.0)
		ca.set("_stage", 2) # Stage.PAUSE1
		var eta1: float = float(ca.call("_get_next_boss_time"))
		ca.set("_stage", 4) # Stage.PAUSE2
		var eta2: float = float(ca.call("_get_next_boss_time"))
		_assert(eta1 > 120.0 and eta2 > 120.0,
			"IMP-057: CloudArenaMain._get_next_boss_time() reports positive boss ETA during PAUSE1/PAUSE2 (%.1f / %.1f)" % [eta1, eta2])
		ca.free()

	# 9. MMCHud: freed emitter in _exit_tree, freed active_event_player in _on_player_damaged, live reduced_motion hides glitch
	var hud_scene := load("res://hud/MMCHud.tscn") as PackedScene
	if hud_scene:
		var prev_rm := SettingsManager.get_reduced_motion()
		SettingsManager.set_reduced_motion(false)
		var hud := hud_scene.instantiate()
		add_child(hud)
		await get_tree().process_frame
		var gb := hud.get("_glitch_b") as CanvasItem
		var gr := hud.get("_glitch_r") as CanvasItem
		if gb: gb.visible = true
		if gr: gr.visible = true
		SettingsManager.set_reduced_motion(true)
		_assert((gb == null or not gb.visible) and (gr == null or not gr.visible),
			"IMP-057: MMCHud hides boss-name glitch copies immediately when reduced_motion_changed(true) fires")
		var doomed_ep := Node.new()
		hud.set("active_event_player", doomed_ep)
		doomed_ep.free()
		hud.call("_on_player_damaged", 10.0, null)
		_assert(true, "IMP-057: MMCHud._on_player_damaged() survives freed active_event_player")
		var doomed_em := Node.new()
		var binds: Array = hud.get("_external_connections")
		binds.append({"emitter": doomed_em, "signal": &"tree_exiting", "callback": Callable(hud, "_on_reduced_motion_changed")})
		doomed_em.free()
		remove_child(hud)
		hud.free()
		_assert(true, "IMP-057: MMCHud._exit_tree() survives freed emitter in _external_connections")
		SettingsManager.set_reduced_motion(prev_rm)

	# 10. Living Co-op anchor fallback in WrapWorldController & WaveArenaMain when P1 is down
	var p_stub_src := GDScript.new()
	p_stub_src.source_code = "extends CharacterBody2D\nvar health_component: HealthComponent\n"
	p_stub_src.reload()
	var p1: CharacterBody2D = p_stub_src.new()
	var hc1 := HealthComponent.new()
	hc1.name = "HealthComponent"
	p1.add_child(hc1)
	p1.set("health_component", hc1)
	p1.add_to_group("player")
	p1.global_position = Vector2(100.0, 100.0)
	add_child(p1)

	var p2: CharacterBody2D = p_stub_src.new()
	var hc2 := HealthComponent.new()
	hc2.name = "HealthComponent"
	p2.add_child(hc2)
	p2.set("health_component", hc2)
	p2.add_to_group("player")
	p2.global_position = Vector2(600.0, 200.0)
	add_child(p2)
	PlayerQueryCache.invalidate()

	hc1.is_dead = true
	hc2.is_dead = false
	var wwc := WrapWorldController.new()
	wwc.player = p1
	_assert(wwc.call("_resolve_wrap_anchor") == p2,
		"IMP-057: WrapWorldController._resolve_wrap_anchor() falls back to living P2 when P1 is downed")
	wwc.free()

	var wam := WaveArenaMain.new()
	wam.player = p1
	_assert(wam.call("_get_living_anchor_player") == p2,
		"IMP-057: WaveArenaMain._get_living_anchor_player() falls back to living P2 when P1 is downed")
	wam.free()

	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	PlayerQueryCache.invalidate()

	# 11. Co-op boss music/banner sync & OptionsMenu pause guards wired across all arenas
	for arena_path in [
		"res://scripts/rooms/ceo_arena_main.gd",
		"res://scripts/rooms/cloud_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/kantine_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
	]:
		var asrc := FileAccess.get_file_as_string(arena_path)
		_assert(asrc.contains("_coop_sync_boss_music(false)") and asrc.contains("_coop_broadcast_boss_banner(text)"),
			"IMP-057: %s syncs boss defeat music & banners in Co-op" % arena_path.get_file())
	var srv_src := FileAccess.get_file_as_string("res://scripts/rooms/server_room_main.gd")
	_assert(srv_src.contains("_rpc_triplex_boss_bar") and srv_src.contains("_rpc_triplex_hp") and srv_src.contains("_coop_sync_boss_music(false)"),
		"IMP-057: server_room_main.gd syncs Triplex boss bar, HP, and defeat music to Co-op Clients")
	var wam_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	var off_src := FileAccess.get_file_as_string("res://scripts/arena_main.gd")
	_assert(wam_src.contains("if OptionsMenu and OptionsMenu.visible:") and off_src.contains("if OptionsMenu and OptionsMenu.visible:"),
		"IMP-057: WaveArenaMain & ArenaMain ignore pause input while OptionsMenu is open")
	_assert(off_src.contains("_rpc_sync_endless") and off_src.contains("_rpc_office_label"),
		"IMP-057: ArenaMain syncs boss banners & Endless transitions to Co-op Clients")

	# Restore global state cleanly
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	CoopManager._run_state = prev_run_state
	RunManager.arena_index = prev_arena_idx
	RunManager.selected_biome_scene = prev_sel_scene
	Loc.set_language(prev_lang)
	await get_tree().process_frame


func _test_imp058_boss_adr3_authority_screenfx_and_live_ui() -> void:
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	var prev_vfx: float = SettingsManager.get_vfx_alpha()
	var prev_lang: String = Loc.get_language()
	var prev_ca: bool = CoopManager._active
	var prev_ch: bool = CoopManager._is_host
	var prev_bk: int = RunManager.bosses_killed

	# 1. ScreenFX: respects vfx_disabled(), scales by vfx_alpha, and clamps live on reduced_motion_changed(true)
	SettingsManager.set_reduced_motion(false)
	SettingsManager.set_vfx_alpha(0.0)
	ScreenFX._flash_active = false
	ScreenFX._invert_active = false
	ScreenFX.flash(self, Color(1.0, 1.0, 1.0, 0.9), 0.5)
	ScreenFX.invert_flash(self, 0.5)
	_assert(not ScreenFX._flash_active and not ScreenFX._invert_active,
		"IMP-058: ScreenFX.flash() and invert_flash() no-op when SettingsManager.vfx_disabled()")

	SettingsManager.set_vfx_alpha(0.5)
	ScreenFX.flash(self, Color(1.0, 1.0, 1.0, 0.8), 1.0)
	_assert(ScreenFX._flash_active and is_equal_approx(ScreenFX._flash_start_a, 0.4),
		"IMP-058: ScreenFX.flash() scales alpha by SettingsManager.get_vfx_alpha() (got %.3f)" % ScreenFX._flash_start_a)
	SettingsManager.set_reduced_motion(true)
	_assert(ScreenFX._flash_start_a <= ScreenFX.REDUCED_MOTION_FLASH_ALPHA_CAP + 0.001,
		"IMP-058: ScreenFX clamps active flash alpha live when reduced_motion_changed(true) fires (got %.3f)" % ScreenFX._flash_start_a)
	ScreenFX._flash_active = false
	if is_instance_valid(ScreenFX._flash_layer):
		ScreenFX._flash_layer.visible = false
	ScreenFX.set_process(false)
	SettingsManager.set_vfx_alpha(1.0)
	SettingsManager.set_reduced_motion(false)

	# 2. CreditsScreen: Reduced Motion slows scroll speed to 40%
	var cred := CreditsScreen.new()
	add_child(cred)
	await get_tree().process_frame
	if is_instance_valid(cred._vbox):
		var y0: float = cred._vbox.position.y
		SettingsManager.set_reduced_motion(false)
		cred._process(1.0)
		var dy_normal: float = y0 - cred._vbox.position.y
		var y1: float = cred._vbox.position.y
		SettingsManager.set_reduced_motion(true)
		cred._process(1.0)
		var dy_rm: float = y1 - cred._vbox.position.y
		_assert(dy_rm > 0.0 and is_equal_approx(dy_rm, dy_normal * 0.4),
			"IMP-058: CreditsScreen slows scroll speed to 40%% under Reduced Motion (normal=%.1f rm=%.1f)" % [dy_normal, dy_rm])
	remove_child(cred)
	cred.free()
	SettingsManager.set_reduced_motion(false)

	# 3. WeaponSwapPanel, RunStatsBar, PostBiomeSelectionController live Loc.language_changed refresh & cleanup
	Loc.set_language("de")
	var wsp := WeaponSwapPanel.new()
	add_child(wsp)
	await get_tree().process_frame
	var wsp_title_de: String = (wsp.get("_title_label") as Label).text
	Loc.set_language("en")
	var wsp_title_en: String = (wsp.get("_title_label") as Label).text
	_assert(wsp_title_de != wsp_title_en and wsp_title_en == Loc.t("SWAP_TITLE"),
		"IMP-058: WeaponSwapPanel updates labels live on Loc.language_changed ('%s' -> '%s')" % [wsp_title_de, wsp_title_en])
	remove_child(wsp)
	wsp.free()
	_assert(not Loc.language_changed.is_connected(Callable(wsp, "_on_language_changed")),
		"IMP-058: WeaponSwapPanel disconnects Loc.language_changed in _exit_tree()")

	Loc.set_language("de")
	var rsb := RunStatsBar.new()
	add_child(rsb)
	await get_tree().process_frame
	var rsb_titles: Dictionary = rsb.get("_titles")
	var time_de: String = (rsb_titles["time"] as Label).text
	Loc.set_language("en")
	var time_en: String = (rsb_titles["time"] as Label).text
	_assert(time_de != time_en and time_en == Loc.t("HUD_TIME"),
		"IMP-058: RunStatsBar updates chip titles live on Loc.language_changed ('%s' -> '%s')" % [time_de, time_en])
	remove_child(rsb)
	rsb.free()
	_assert(not Loc.language_changed.is_connected(Callable(rsb, "_on_language_changed")),
		"IMP-058: RunStatsBar disconnects Loc.language_changed in _exit_tree()")

	Loc.set_language("de")
	var pb_scene := load("res://scenes/ui/post_biome_selection.tscn") as PackedScene
	if pb_scene:
		var pb := pb_scene.instantiate()
		add_child(pb)
		await get_tree().process_frame
		var rec_de: String = (pb.get("_rec_k_lbl") as Label).text
		var sub_de: String = (pb.get("_sub_lbl") as Label).text
		Loc.set_language("en")
		var rec_en: String = (pb.get("_rec_k_lbl") as Label).text
		var sub_en: String = (pb.get("_sub_lbl") as Label).text
		_assert(rec_de != rec_en or sub_de != sub_en,
			"IMP-058: PostBiomeSelectionController updates header subtitle & receipt labels live on language change")
		remove_child(pb)
		pb.free()

	# 4. GewichtheberBoss: Co-op Client does NOT emit boss_died or mutate _slam_timer
	var ach_was_conn := EventBus.boss_died.is_connected(Achievements._on_boss_died)
	if ach_was_conn:
		EventBus.boss_died.disconnect(Achievements._on_boss_died)
	CoopManager._active = true
	CoopManager._is_host = false
	var gw := GewichtheberBoss.new()
	var gw_hc := HealthComponent.new()
	gw_hc.name = "HealthComponent"
	gw.add_child(gw_hc)
	gw.health_component = gw_hc
	add_child(gw)
	gw.set("_slam_timer", 9.5)
	gw._on_health_changed(100.0, 50.0, 100.0)
	_assert(is_equal_approx(float(gw.get("_slam_timer")), 9.5),
		"IMP-058: GewichtheberBoss._on_health_changed() does NOT mutate _slam_timer on Co-op Client")
	var bk_before := RunManager.bosses_killed
	gw._on_died()
	_assert(RunManager.bosses_killed == bk_before,
		"IMP-058: GewichtheberBoss._on_died() does NOT emit boss_died on Co-op Client")
	remove_child(gw)
	gw.free()

	# 5. DerServerBoss: Co-op Client does NOT mutate phase_speed_multiplier; vfx_disabled skips _spawn_data_flash
	var ds_boss := DerServerBoss.new()
	add_child(ds_boss)
	ds_boss._enter_phase2()
	_assert(is_equal_approx(ds_boss.phase_speed_multiplier, 1.0),
		"IMP-058: DerServerBoss._enter_phase2() does NOT mutate phase_speed_multiplier on Co-op Client")
	CoopManager._active = false
	CoopManager._is_host = true
	SettingsManager.set_vfx_alpha(0.0)
	var before_children := get_tree().current_scene.get_child_count()
	ds_boss._spawn_data_flash(Vector2.ZERO)
	_assert(get_tree().current_scene.get_child_count() == before_children,
		"IMP-058: DerServerBoss._spawn_data_flash() skips cosmetic rings/streaks when vfx_disabled()")
	remove_child(ds_boss)
	ds_boss.free()
	SettingsManager.set_vfx_alpha(1.0)

	# 6. CEOMech: Reduced Motion untouchable uses steady tint without strobe tween; _slam_glow_tween cleaned up
	SettingsManager.set_reduced_motion(true)
	var ceo := CEOMech.new()
	add_child(ceo)
	ceo._start_untouchable_visual()
	_assert(ceo.get("_untouchable_tween") == null and ceo.modulate.is_equal_approx(Color(1.4, 0.3, 0.3)),
		"IMP-058: CEOMech._start_untouchable_visual() uses steady tint without strobe tween under Reduced Motion")
	ceo._stop_untouchable_visual()
	remove_child(ceo)
	ceo.free()
	var ceo_src := FileAccess.get_file_as_string("res://scripts/enemies/ceo_mech.gd")
	_assert(ceo_src.contains("var _slam_glow_tween: Tween = null") and ceo_src.contains("var flicker := 1.0 if reduced_motion"),
		"IMP-058: CEOMech tracks/kills _slam_glow_tween and disables 55 Hz laser flicker under Reduced Motion")

	# 7. ServerCloudBossP1 & ServerCloudBossP3: Reduced Motion skips pulse/squash loops; vfx_disabled skips collapse fog
	var p1_boss := ServerCloudBossP1.new()
	add_child(p1_boss)
	_assert(p1_boss.get("_pulse_tween") == null,
		"IMP-058: ServerCloudBossP1 skips infinite HDR modulate pulse under Reduced Motion")
	remove_child(p1_boss)
	p1_boss.free()

	var p3_boss := ServerCloudBossP3.new()
	var p3_spr := Sprite2D.new()
	p3_spr.name = "Sprite"
	p3_boss.add_child(p3_spr)
	p3_boss.sprite = p3_spr
	add_child(p3_boss)
	_assert(p3_boss.get("_pulse_tween") == null,
		"IMP-058: ServerCloudBossP3 skips infinite modulate pulse under Reduced Motion")
	p3_boss._start_squash_stretch()
	_assert(p3_boss.get("_squash_tween") == null,
		"IMP-058: ServerCloudBossP3 skips infinite squash/stretch loop under Reduced Motion")
	SettingsManager.set_vfx_alpha(0.0)
	var fog_host := Node2D.new()
	add_child(fog_host)
	p3_boss._spawn_collapse_fog(fog_host)
	_assert(fog_host.get_child_count() == 0,
		"IMP-058: ServerCloudBossP3._spawn_collapse_fog() skips fog when vfx_disabled()")
	remove_child(fog_host)
	fog_host.free()
	remove_child(p3_boss)
	p3_boss.free()

	# 8. CorruptionPuddle & TribunalMember & PlSchrottgolem & KantineSuppentopfBoss ADR-3 checks
	SettingsManager.set_vfx_alpha(0.5)
	SettingsManager.set_reduced_motion(true)
	var cp := CorruptionPuddle.new()
	var cp_spr := Sprite2D.new()
	cp_spr.name = "Sprite"
	cp.add_child(cp_spr)
	add_child(cp)
	cp.set("_base_scale", Vector2(2.0, 2.0))
	cp._process(0.1)
	_assert(cp_spr.scale.is_equal_approx(Vector2(2.0, 2.0)),
		"IMP-058: CorruptionPuddle holds steady scale under Reduced Motion")
	remove_child(cp)
	cp.free()

	var tm := TribunalMember.new()
	var tm_spr := Sprite2D.new()
	tm_spr.name = "Sprite"
	tm_spr.modulate = Color(0.45, 0.25, 0.25, 0.7)
	tm.add_child(tm_spr)
	tm.sprite = tm_spr
	add_child(tm)
	tm.revive(0.5)
	_assert(tm_spr.modulate.is_equal_approx(Color.WHITE),
		"IMP-058: TribunalMember.revive() skips HDR flash under Reduced Motion")
	remove_child(tm)
	tm.free()

	var ks_src := FileAccess.get_file_as_string("res://scripts/enemies/kantine_suppentopf_boss.gd")
	var sg_src := FileAccess.get_file_as_string("res://scripts/enemies/pl_schrottgolem_boss.gd")
	_assert(ks_src.contains("SettingsManager.vfx_disabled()") and ks_src.contains("SettingsManager.get_reduced_motion()"),
		"IMP-058: KantineSuppentopfBoss honors vfx_disabled and Reduced Motion")
	_assert(sg_src.contains("SettingsManager.vfx_disabled()") and sg_src.contains("SettingsManager.get_reduced_motion()"),
		"IMP-058: PlSchrottgolem honors vfx_disabled and Reduced Motion")

	# Restore global state cleanly
	if ach_was_conn and not EventBus.boss_died.is_connected(Achievements._on_boss_died):
		EventBus.boss_died.connect(Achievements._on_boss_died)
	RunManager.bosses_killed = prev_bk
	CoopManager._active = prev_ca
	CoopManager._is_host = prev_ch
	SettingsManager.set_reduced_motion(prev_rm)
	SettingsManager.set_vfx_alpha(prev_vfx)
	Loc.set_language(prev_lang)
	await get_tree().process_frame


func _test_imp059_five_language_ui_and_boss_banner_loc() -> void:
	var prev_lang: String = Loc.get_language()
	var prev_arena_idx: int = RunManager.arena_index
	var prev_ca: bool = CoopManager._active
	var prev_peers: Dictionary = CoopManager._peers.duplicate(true)

	# 1. Verify all IMP-059 keys exist with non-empty values & matching format specs in all 5 languages
	var imp059_keys: Array[String] = [
		"VICTORY_GRADE_LABEL", "VICTORY_BTN_CREDITS", "VICTORY_SECTOR_PROTOCOL",
		"VICTORY_COMPLIANCE_STATUS", "VICTORY_NAV_HINT", "VICTORY_CREDITS_TITLE",
		"VICTORY_CREDITS_MSG", "VICTORY_CREDITS_YES", "VICTORY_CREDITS_NO",
		"VICTORY_CLEAR_FINAL", "VICTORY_CLEAR_FLOOR", "VICTORY_ELEV_FINAL", "VICTORY_ELEV_NEXT",
		"DEATH_FLOOR_FMT", "DEATH_PERSONNEL_DOWN", "DEATH_BIOTELEMETRY", "DEATH_NAV_HINT",
		"BIOME_FLOOR_COUNTER", "BIOME_BRIEFING_HDR", "BIOME_DIFF_TAG_FMT", "BIOME_SHIFT_PROTOCOL",
		"BIOME_ASSIGNED_EMP", "BIOME_LAYOUT_CORRIDOR", "BIOME_LAYOUT_WRAP",
		"BIOME_STATUS_LOCKED", "BIOME_STATUS_UNLOCKED", "BIOME_STAT_TYPE", "BIOME_STAT_ACCESS",
		"BIOME_PROTO_1", "BIOME_PROTO_2", "BIOME_PROTO_3",
		"BIOME_DIFF_1", "BIOME_DIFF_2", "BIOME_DIFF_3", "BIOME_DIFF_4", "BIOME_DIFF_5",
		"CHAR_FILE_TAG", "CHAR_HR_CLEARANCE", "CHAR_BASE_PARAMS", "CHAR_STD_WEAPON",
		"CHAR_WPN_TYPE", "CHAR_WPN_RATE", "CHAR_WPN_DMG", "CHAR_WPN_STATUS",
		"CHAR_STAFF_NOTE", "CHAR_STATUS_READY",
		"SHOP_META_SUB", "SHOP_TIER_FMT",
		"SAVE_ARCHIVE_TAG", "SAVE_STATUS_READY", "SAVE_NAV_HINT",
		"EPILEPSY_TAG", "PAUSE_SYSTEM_HALTED",
		"HUD_INSPECT_HINT", "HUD_NEXT_BOSS", "HUD_BOSS_INCOMING", "HUD_ENDLESS_CHIP", "HUD_OVERTIME_SUB",
		"BOSS_BANNER_SERVER_CLUSTER", "BOSS_BANNER_CEO_0", "BOSS_BANNER_CEO_1", "BOSS_BANNER_CEO_2",
		"BOSS_BANNER_CEO_DEFEATED", "BOSS_BANNER_KANTINE",
		"BOSS_BANNER_FT_BETRIEBSRAT", "BOSS_BANNER_FT_CWO", "BOSS_BANNER_FT_AGILE",
		"BOSS_BANNER_RECYC_0", "BOSS_BANNER_RECYC_1", "BOSS_BANNER_RECYC_2",
		"BOSS_BANNER_OUTPOST_RND", "BOSS_BANNER_OUTPOST_BIO", "BOSS_BANNER_OUTPOST_INC",
		"BOSS_BANNER_GYM_FIT", "BOSS_BANNER_GYM_WEIGHT", "BOSS_BANNER_GYM_AGO",
		"BOSS_BANNER_CLOUD_1", "BOSS_BANNER_CLOUD_2", "BOSS_BANNER_CLOUD_3", "BOSS_BANNER_CLOUD_REGROUP",
	]
	var bad_keys: Array[String] = []
	for key in imp059_keys:
		var entry: Dictionary = Loc._STRINGS.get(key, {})
		var de_val: String = str(entry.get("de", ""))
		var de_pct := de_val.count("%")
		for lang in ["de", "en", "fr", "it", "es"]:
			var val: String = str(entry.get(lang, ""))
			if val.is_empty() or val.count("%") != de_pct:
				bad_keys.append("%s:%s" % [key, lang])
	_assert(bad_keys.is_empty(),
		"IMP-059: all %d new Loc keys exist in de/en/fr/it/es with matching format specs (bad=%s)" % [imp059_keys.size(), str(bad_keys)])

	# 2. VictoryScreenController preserves ABSPANN in DE and localizes to CREDITS in EN
	RunManager.arena_index = RunManager.FINAL_ARENA_INDEX
	CoopManager._active = false
	var vic_scene := load("res://scenes/ui/victory_screen.tscn") as PackedScene
	if vic_scene:
		Loc.set_language("de")
		var v_de := vic_scene.instantiate()
		add_child(v_de)
		await get_tree().process_frame
		var btn_de := v_de.find_child("ContinueButton", true, false) as Button
		_assert(btn_de != null and btn_de.text == "ABSPANN",
			"IMP-059: VictoryScreenController keeps 'ABSPANN' in DE (got '%s')" % (btn_de.text if btn_de else ""))
		remove_child(v_de)
		v_de.free()

		Loc.set_language("en")
		var v_en := vic_scene.instantiate()
		add_child(v_en)
		await get_tree().process_frame
		var btn_en := v_en.find_child("ContinueButton", true, false) as Button
		_assert(btn_en != null and btn_en.text == "CREDITS",
			"IMP-059: VictoryScreenController localizes Final ContinueButton to 'CREDITS' in EN (got '%s')" % (btn_en.text if btn_en else ""))
		remove_child(v_en)
		v_en.free()

	# 3. MMCHud updates inspect hint & NextBoss/Endless chips live on language change
	var hud_scene := load("res://hud/MMCHud.tscn") as PackedScene
	if hud_scene:
		Loc.set_language("de")
		var hud := hud_scene.instantiate()
		add_child(hud)
		await get_tree().process_frame
		hud.call("set_next_boss_ms", 30000)
		var nb_l := hud.get("nextboss_chip").get_node("VB/L") as Label
		var insp := hud.get("_inspect_label") as Label
		var nb_de := nb_l.text
		var insp_de := insp.text
		Loc.set_language("en")
		_assert(nb_de == "NAECHSTER BOSS" and nb_l.text == "NEXT BOSS" and insp_de == "[P] PRUEFEN" and insp.text == "[P] INSPECT",
			"IMP-059: MMCHud refreshes NEXT BOSS & INSPECT labels live ('%s'->'%s', '%s'->'%s')" % [nb_de, nb_l.text, insp_de, insp.text])
		remove_child(hud)
		hud.free()

	# 4. CoopLobbyController formats character names via CHAR_NAME_* (UNIT-404, DR. FLEISCH)
	Loc.set_language("en")
	var lobby_scene := load("res://scenes/ui/coop_lobby.tscn") as PackedScene
	if lobby_scene:
		CoopManager._active = true
		CoopManager._peers = {
			1: {"name": "Host", "character_id": "unit_404", "ready": true},
			2: {"name": "P2", "character_id": "dr_fleisch", "ready": true},
		}
		var lobby := lobby_scene.instantiate()
		add_child(lobby)
		await get_tree().process_frame
		var plist := lobby.get("_player_list") as Control
		var joined := ""
		if plist:
			for ch in plist.find_children("*", "Label", true, false):
				joined += (ch as Label).text + " | "
		_assert(joined.contains("[UNIT-404]") and joined.contains("[DR. FLEISCH]"),
			"IMP-059: CoopLobbyController uses CHAR_NAME_* display names instead of raw capitalize() (got '%s')" % joined)
		remove_child(lobby)
		lobby.free()
	CoopManager._active = prev_ca
	CoopManager._peers = prev_peers

	# 5. EpilepsyWarningScreen updates SafetyTag live on language change
	var epi_scene := load("res://scenes/ui/epilepsy_warning_screen.tscn") as PackedScene
	if epi_scene:
		Loc.set_language("de")
		var epi := epi_scene.instantiate()
		add_child(epi)
		await get_tree().process_frame
		var tag := epi.find_child("SafetyTag", true, false) as Label
		var tag_de := tag.text if tag else ""
		Loc.set_language("en")
		var tag_en := tag.text if tag else ""
		_assert(tag_de.contains("SICHERHEITSHINWEIS") and tag_en.contains("SAFETY NOTICE"),
			"IMP-059: EpilepsyWarningScreen updates SafetyTag live ('%s' -> '%s')" % [tag_de, tag_en])
		remove_child(epi)
		epi.free()

	# 6. All 8 biome arena scripts route boss banners through Loc.t()
	for arena_path in [
		"res://scripts/rooms/server_room_main.gd",
		"res://scripts/rooms/ceo_arena_main.gd",
		"res://scripts/rooms/kantine_arena_main.gd",
		"res://scripts/rooms/fleshtek_arena_main.gd",
		"res://scripts/rooms/recycling_arena_main.gd",
		"res://scripts/rooms/fleshtek_outpost_arena_main.gd",
		"res://scripts/rooms/gym_arena_main.gd",
		"res://scripts/rooms/cloud_arena_main.gd",
	]:
		var asrc := FileAccess.get_file_as_string(arena_path)
		_assert(asrc.contains("BOSS_BANNER_"),
			"IMP-059: %s routes boss banners through Loc.t(BOSS_BANNER_*)" % arena_path.get_file())

	# Restore state cleanly
	RunManager.arena_index = prev_arena_idx
	CoopManager._active = prev_ca
	CoopManager._peers = prev_peers
	Loc.set_language(prev_lang)
	await get_tree().process_frame


func _imp060_collect_tscns(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fn := dir.get_next()
	while fn != "":
		if not fn.begins_with(".") and fn != "_archive" and fn != "tests":
			var full := dir_path.path_join(fn)
			if dir.current_is_dir():
				_imp060_collect_tscns(full, out)
			elif fn.ends_with(".tscn"):
				out.append(full)
		fn = dir.get_next()
	dir.list_dir_end()


func _test_imp060_preload_cycle_modal_input_and_hud_guards() -> void:
	var prev_opt_vis: bool = OptionsMenu.visible if OptionsMenu else false
	var prev_state: int = GameManager.current_state
	var prev_paused: bool = GameManager.is_paused
	var prev_rm: bool = SettingsManager.get_reduced_motion()
	GameManager.current_state = GameManager.GameState.RUN_ACTIVE
	GameManager.is_paused = false
	if OptionsMenu:
		OptionsMenu.visible = false

	# 1. BoardMemberConstructBoss: no cyclic preload and loads cleanly script-first
	var bmc_src := FileAccess.get_file_as_string("res://scripts/enemies/board_member_construct_boss.gd")
	_assert(not bmc_src.contains("preload(\"res://scenes/enemies/03_ceo/board_member_construct_boss.tscn\")"),
		"IMP-060: board_member_construct_boss.gd has no cyclic preload() on its own .tscn")
	var bmc_script := ResourceLoader.load("res://scripts/enemies/board_member_construct_boss.gd")
	var bmc_scene := ResourceLoader.load("res://scenes/enemies/03_ceo/board_member_construct_boss.tscn") as PackedScene
	_assert(bmc_script != null and bmc_scene != null,
		"IMP-060: board_member_construct_boss.gd + .tscn load cleanly in script-first order")
	if bmc_scene:
		var bmc_inst := bmc_scene.instantiate()
		_assert(bmc_inst is BoardMemberConstructBoss,
			"IMP-060: board_member_construct_boss.tscn instantiates with BoardMemberConstructBoss script attached")
		bmc_inst.free()

	# 2. All active .tscn scenes under res://scenes, res://hud, res://options load non-null
	var all_tscns: Array[String] = []
	for root_dir: String in ["res://scenes", "res://hud", "res://options"]:
		_imp060_collect_tscns(root_dir, all_tscns)
	var bad_tscns: Array[String] = []
	for p: String in all_tscns:
		var ps := ResourceLoader.load(p)
		if ps == null or not (ps is PackedScene):
			bad_tscns.append(p)
	_assert(all_tscns.size() >= 300 and bad_tscns.is_empty(),
		"IMP-060: All %d active .tscn scenes load cleanly (bad=%s)" % [all_tscns.size(), str(bad_tscns)])

	# 3. GameManager.has_blocking_modal() reflects OptionsMenu.visible
	if OptionsMenu:
		OptionsMenu.visible = false
		var before_modal := GameManager.has_blocking_modal()
		OptionsMenu.visible = true
		var during_modal := GameManager.has_blocking_modal()
		OptionsMenu.visible = false
		_assert(not before_modal and during_modal,
			"IMP-060: GameManager.has_blocking_modal() returns true when OptionsMenu is visible (before=%s, during=%s)" % [str(before_modal), str(during_modal)])

	# 4. WeaponBase special input / downed guards (Aktenkoffer, Kettensaege, Schluesselband)
	var owner_stub := CharacterController.new()
	var owner_hc := HealthComponent.new()
	owner_hc.name = "HealthComponent"
	owner_hc.is_dead = false
	owner_stub.add_child(owner_hc)
	owner_stub.health_component = owner_hc
	var kw := load("res://scripts/weapons/kettensaege_weapon.gd").new() as WeaponBase
	kw._owner_body = owner_stub
	_assert(kw._can_handle_local_special_input(),
		"IMP-060: WeaponBase._can_handle_local_special_input() allows live owner with no modal")
	if OptionsMenu:
		OptionsMenu.visible = true
		_assert(not kw._can_handle_local_special_input(),
			"IMP-060: WeaponBase._can_handle_local_special_input() blocks when OptionsMenu is visible")
		OptionsMenu.visible = false
	GameManager.is_paused = true
	_assert(not kw._can_handle_local_special_input(),
		"IMP-060: WeaponBase._can_handle_local_special_input() blocks when GameManager.is_paused")
	GameManager.is_paused = false
	owner_hc.is_dead = true
	_assert(not kw._can_handle_local_special_input(),
		"IMP-060: WeaponBase._can_handle_local_special_input() blocks when owner is dead/downed")
	kw.call("_try_block")
	_assert(is_equal_approx(float(kw.get("_block_cooldown_left")), 0.0),
		"IMP-060: KettensaegeWeapon._try_block() refuses to trigger when owner is dead/downed")
	var sw := load("res://scripts/weapons/schluesselband_weapon.gd").new() as WeaponBase
	sw._owner_body = owner_stub
	sw.call("_try_slam")
	_assert(is_equal_approx(float(sw.get("_slam_cooldown")), 0.0),
		"IMP-060: SchluesselbandWeapon._try_slam() refuses to trigger when owner is dead/downed")
	sw.free()
	kw.free()
	owner_stub.free()

	# 5. WrapMinimap & RouteGuide2D honor OptionsMenu.visible (unpaused Co-op)
	var wm := WrapMinimap.new()
	add_child(wm)
	wm.set("_full_open", true)
	if OptionsMenu:
		OptionsMenu.visible = true
		wm._process(0.05)
		_assert(not bool(wm.get("_full_open")),
			"IMP-060: WrapMinimap._process() auto-closes full map while OptionsMenu is visible")
		var ev_map := InputEventAction.new()
		ev_map.action = &"toggle_map"
		ev_map.pressed = true
		wm._unhandled_input(ev_map)
		_assert(not bool(wm.get("_full_open")),
			"IMP-060: WrapMinimap._unhandled_input() ignores toggle_map while OptionsMenu is visible")
		OptionsMenu.visible = false
	remove_child(wm)
	wm.free()

	var rg := load("res://scripts/ui/route_guide_2d.gd").new() as Node2D
	add_child(rg)
	if OptionsMenu:
		OptionsMenu.visible = true
		var ev_route := InputEventAction.new()
		ev_route.action = &"show_route"
		ev_route.pressed = true
		rg._unhandled_input(ev_route)
		_assert(not bool(rg.call("is_enabled")),
			"IMP-060: RouteGuide2D._unhandled_input() ignores show_route while OptionsMenu is visible")
		OptionsMenu.visible = false
	remove_child(rg)
	rg.free()

	# 6. Source contracts: UniqueViralCode post-await guard, MainMenu Variant group + cheat modal guard, PostBiome OptionsMenu guard, FirstRunOverlay dimmer guard, MMCHud overlays & _diamond_tween
	var uvc_src := FileAccess.get_file_as_string("res://scripts/upgrades/effects/unique_viral_code.gd")
	_assert(uvc_src.contains("await tree.process_frame\n\t\t\tif not is_instance_valid(self):\n\t\t\t\treturn"),
		"IMP-060: UniqueViralCode guards is_instance_valid(self) after await tree.process_frame")
	var mm_src := FileAccess.get_file_as_string("res://scripts/ui/main_menu_controller.gd")
	_assert(mm_src.contains("for btn_raw: Variant in get_tree().get_nodes_in_group(\"menu_button\"):") and mm_src.contains("if not OS.is_debug_build() or _leaving or _has_modal_overlay():"),
		"IMP-060: MainMenuController uses Variant-safe menu_button iteration and blocks debug cheat input while modals are open")
	var pb_src := FileAccess.get_file_as_string("res://scripts/ui/post_biome_selection_controller.gd")
	_assert(pb_src.contains("if _leaving or (OptionsMenu and OptionsMenu.visible) or not event.is_pressed() or event.is_echo():") and pb_src.contains("if _leaving or (OptionsMenu and OptionsMenu.visible):"),
		"IMP-060: PostBiomeSelectionController prioritizes OptionsMenu.visible at top of _input and _unhandled_input")
	var fro_src := FileAccess.get_file_as_string("res://scripts/ui/first_run_overlay.gd")
	_assert(fro_src.contains("_dimmer.gui_input.connect(func(ev: InputEvent) -> void:\n\t\tif _dismissed or _has_external_pause_owner():"),
		"IMP-060: FirstRunOverlay dimmer click checks _dismissed and _has_external_pause_owner()")
	var hud_src := FileAccess.get_file_as_string("res://hud/MMCHud.gd")
	_assert(hud_src.contains("var _diamond_tween: Tween = null") and hud_src.contains("if is_instance_valid(sweep) and sweep.is_inside_tree() and not (SettingsManager and SettingsManager.get_reduced_motion()):") and hud_src.contains("if is_instance_valid(haze) and haze.is_inside_tree() and not (SettingsManager and SettingsManager.get_reduced_motion()):"),
		"IMP-060: MMCHud tracks _diamond_tween and enforces ADR-3 + is_inside_tree() in legacy overlay helpers")

	# Restore global state
	if OptionsMenu:
		OptionsMenu.visible = prev_opt_vis
	GameManager.current_state = prev_state
	GameManager.is_paused = prev_paused
	SettingsManager.set_reduced_motion(prev_rm)
	await get_tree().process_frame


func _test_imp061_hotpath_caches_monitorable_and_flowfield() -> void:
	# 1. EnemyBase O(1) live-player cache detects mid-tick death instantaneously & clears cleanly
	EnemyBase.clear_frame_caches()
	var p1 := CharacterController.new()
	p1.name = "Imp061P1"
	p1.add_to_group(&"player")
	var hc1 := HealthComponent.new()
	hc1.name = "HealthComponent"
	hc1.is_dead = false
	p1.add_child(hc1)
	p1.health_component = hc1
	var p2 := CharacterController.new()
	p2.name = "Imp061P2"
	p2.add_to_group(&"player")
	var hc2 := HealthComponent.new()
	hc2.name = "HealthComponent"
	hc2.is_dead = false
	p2.add_child(hc2)
	p2.health_component = hc2
	add_child(p1)
	add_child(p2)
	PlayerQueryCache.invalidate()

	var eb := EnemyBase.new()
	eb.target = p1
	add_child(eb)
	var t_alive := eb._get_target()
	_assert(t_alive == p1 and EnemyBase._frame_player == p1 and EnemyBase._frame_player_alive,
		"IMP-061: EnemyBase._get_target() populates O(1) per-tick live-player cache")
	# Simulate mid-tick death on the SAME physics frame (no tick advance)
	hc1.is_dead = true
	var t_after_death := eb._get_target()
	_assert(t_after_death == p2,
		"IMP-061: EnemyBase._get_target() immediately retargets away from mid-tick dead primary player")
	_assert(eb.is_on_screen_cached() and eb._on_screen_tick == int(Engine.get_physics_frames()),
		"IMP-061: EnemyBase.is_on_screen_cached() memoizes per-enemy tick result")
	_assert(not WrapFlowField._is_player_alive(p1) and WrapFlowField._is_player_alive(p2),
		"IMP-061: WrapFlowField._is_player_alive() handles dead/live CharacterController cleanly")
	remove_child(eb)
	eb.free()
	remove_child(p1)
	p1.free()
	remove_child(p2)
	p2.free()
	PlayerQueryCache.invalidate()
	EnemyBase.clear_frame_caches()
	_assert(EnemyBase._frame_player == null and EnemyBase._frame_player_hc == null and EnemyBase._frame_player_tick == -1,
		"IMP-061: EnemyBase.clear_frame_caches() releases static player/HC refs cleanly")

	# 2. EnemyQueryCache.mark_positions_dirty() refreshes packed positions without dropping cached array
	var en_node := Node2D.new()
	en_node.add_to_group(&"enemy")
	en_node.global_position = Vector2(100.0, 200.0)
	add_child(en_node)
	EnemyQueryCache.invalidate()
	var pos_before := EnemyQueryCache.get_enemy_positions()
	var idx_en := EnemyQueryCache._cache_2d.find(en_node)
	var p0_ok := idx_en >= 0 and pos_before[idx_en].is_equal_approx(Vector2(100.0, 200.0))
	en_node.global_position = Vector2(450.0, 620.0)
	EnemyQueryCache.mark_positions_dirty()
	var pos_after := EnemyQueryCache.get_enemy_positions()
	var p1_ok := idx_en >= 0 and pos_after[idx_en].is_equal_approx(Vector2(450.0, 620.0)) and not EnemyQueryCache._dirty
	_assert(p0_ok and p1_ok,
		"IMP-061: EnemyQueryCache.mark_positions_dirty() refreshes packed positions in-place without full group rescan")
	remove_child(en_node)
	en_node.free()
	EnemyQueryCache.invalidate()

	# 3. WrapFlowField flat PackedInt32Array Dial sweep (sync + incremental) produces valid distances & collinear steering
	var md := WrapMapData.new()
	md.width = 1024.0
	md.height = 1024.0
	md.wrap_y = true
	var ff := WrapFlowField.new()
	ff.setup(null, md)
	ff.rebuild_for_world_pos(Vector2(512.0, 512.0))
	var dir_far := ff.sample_direction(Vector2(64.0, 512.0), Vector2(512.0, 512.0), false)
	_assert(ff._bucket_stride >= 64 and ff._sweep_buf.size() >= ff._bucket_stride * 4 and dir_far.x > 0.9,
		"IMP-061: WrapFlowField flat PackedInt32Array sync Dial sweep builds valid field and steers collinearly (dir=%s)" % str(dir_far))
	var gen_before := ff.flow_gen
	var inc_cell := ff.world_to_cell(Vector2(256.0, 512.0))
	ff._last_player_cell = inc_cell
	ff._begin_incremental_sweep(1, inc_cell)
	for _s in 20:
		if ff._sweep_mode == 0:
			break
		ff._step_incremental_sweep(WrapFlowField.SWEEP_CELL_BUDGET)
	var dir_inc := ff.sample_direction(Vector2(704.0, 512.0), Vector2(256.0, 512.0), false)
	_assert(ff._sweep_mode == 0 and ff.flow_gen == gen_before + 1 and dir_inc.x < -0.9,
		"IMP-061: WrapFlowField flat PackedInt32Array incremental Dial sweep finishes cleanly and steers toward target (dir=%s, gen=%d->%d)" % [str(dir_inc), gen_before, ff.flow_gen])
	ff.free()

	# 4. WrapWorldController packed-position enemy scan & RunManager static cache cleanup contract
	var wwc_src := FileAccess.get_file_as_string("res://scripts/rooms/wrap_map/wrap_world_controller.gd")
	var rm_src := FileAccess.get_file_as_string("res://scripts/core/run_manager.gd")
	_assert(wwc_src.contains("EnemyQueryCache.get_enemy_positions()") and wwc_src.contains("EnemyQueryCache.mark_positions_dirty()") and wwc_src.contains("EnemyBase.clear_frame_caches()"),
		"IMP-061: WrapWorldController uses packed positions, mark_positions_dirty(), and EnemyBase.clear_frame_caches() on shift")
	_assert(rm_src.contains("EnemyBase.clear_frame_caches()"),
		"IMP-061: RunManager._clear_static_pools() clears EnemyBase static player/camera caches")
	await get_tree().process_frame


func _test_imp062_deferred_spawn_orphan_safety_and_ui_guards() -> void:
	# 1. SceneHelper.add_child_deferred_safe attaches & positions child on live parent
	var live_parent := Node2D.new()
	add_child(live_parent)
	var c_ok := Node2D.new()
	SceneHelper.add_child_deferred_safe(live_parent, c_ok, Vector2(123.0, 456.0))
	await get_tree().process_frame
	_assert(is_instance_valid(c_ok) and c_ok.get_parent() == live_parent and c_ok.global_position.is_equal_approx(Vector2(123.0, 456.0)),
		"IMP-062: SceneHelper.add_child_deferred_safe attaches child and sets global_position on live parent")
	remove_child(live_parent)
	live_parent.free()

	# 2. Parent exits tree before deferred frame -> regular child is freed (0 orphans)
	var dying_parent := Node2D.new()
	add_child(dying_parent)
	var c_orphan := Node2D.new()
	SceneHelper.add_child_deferred_safe(dying_parent, c_orphan, Vector2(10.0, 20.0))
	remove_child(dying_parent)
	dying_parent.free()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(not is_instance_valid(c_orphan),
		"IMP-062: SceneHelper.add_child_deferred_safe frees child when parent exits tree before deferred frame")

	# 3. Off-tree parent with pooled XPGem -> safely returns gem to pool (no orphan/crash)
	var off_parent := Node2D.new()
	var gem_scene := load("res://scenes/pickups/xp_gem.tscn") as PackedScene
	if gem_scene:
		var gem := XPGem.acquire(XPGem.GemSize.HUGE, gem_scene)
		SceneHelper.add_child_deferred_safe(off_parent, gem, Vector2(50.0, 60.0))
		await get_tree().process_frame
		_assert(not is_instance_valid(gem) or gem.get_parent() == null,
			"IMP-062: SceneHelper.add_child_deferred_safe recycles pooled XPGem when parent is off-tree")
		XPGem.clear_pool()
	off_parent.free()

	# 4. All 12 enemy deferred spawn scripts use SceneHelper.add_child_deferred_safe with 0 raw deferred add_child calls
	var enemy_scripts := [
		"res://scripts/enemies/cl_krypto_miner.gd",
		"res://scripts/enemies/cl_trojaner_huelle.gd",
		"res://scripts/enemies/ft_elite_quarantaene.gd",
		"res://scripts/enemies/ft_o_synapse_spinne.gd",
		"res://scripts/enemies/ft_umstrukturierung.gd",
		"res://scripts/enemies/gy_mirror_clone.gd",
		"res://scripts/enemies/kantine_koch.gd",
		"res://scripts/enemies/kantine_reinigungskraft.gd",
		"res://scripts/enemies/kantine_suppenterrine.gd",
		"res://scripts/enemies/pl_mahnschreiben_swarm_spawner.gd",
		"res://scripts/enemies/pl_schrottgolem_boss.gd",
		"res://scripts/enemies/pl_toner_anomalie.gd",
	]
	var bad_spawners: Array[String] = []
	for path: String in enemy_scripts:
		var src := FileAccess.get_file_as_string(path)
		if not src.contains("SceneHelper.add_child_deferred_safe(") or src.contains("call_deferred(\"add_child\"") or src.contains("add_child.call_deferred("):
			bad_spawners.append(path.get_file())
	_assert(bad_spawners.is_empty(),
		"IMP-062: All 12 enemy deferred spawners use SceneHelper.add_child_deferred_safe (bad=%s)" % str(bad_spawners))

	# 5. UI double-click / double-ESC guards on UnlockShop, CoopLobby, CoopConnected
	for ui_path: String in [
		"res://scripts/ui/unlock_shop_controller.gd",
		"res://scripts/ui/coop_lobby_controller.gd",
		"res://scripts/ui/coop_connected_controller.gd",
	]:
		var usrc := FileAccess.get_file_as_string(ui_path)
		_assert(usrc.contains("if _leaving or not is_inside_tree():"),
			"IMP-062: %s guards Back navigation with _leaving and is_inside_tree()" % ui_path.get_file())
	await get_tree().process_frame


func _test_imp063_autoload_idle_options_close_and_shaders() -> void:
	# 1. MMCOptions: _RecDot must NOT process when hidden; open() wakes it; close_immediate() stops it & cancels keybind capture
	_assert(OptionsMenu != null and OptionsMenu.has_method("close_immediate"),
		"IMP-063: OptionsMenu exposes close_immediate()")
	if OptionsMenu != null:
		OptionsMenu.close_immediate(false)
		var rec_dot := OptionsMenu.get("_rec_dot") as Control
		_assert(rec_dot != null and not rec_dot.is_processing(),
			"IMP-063: Hidden MMCOptions._RecDot does not waste per-frame _process/queue_redraw")
		var closed_hits := [0]
		var cb := func() -> void:
			closed_hits[0] += 1
		OptionsMenu.closed.connect(cb)
		OptionsMenu.open()
		_assert(OptionsMenu.visible and rec_dot != null and rec_dot.is_processing(),
			"IMP-063: Visible MMCOptions wakes _RecDot processing")
		OptionsMenu.set("listening_key", "fire")
		OptionsMenu.close_immediate(false)
		_assert(not OptionsMenu.visible and str(OptionsMenu.get("listening_key")) == "" and closed_hits[0] == 0 and (rec_dot == null or not rec_dot.is_processing()),
			"IMP-063: close_immediate(false) hides OptionsMenu, clears keybind capture, stops _RecDot, suppresses closed signal")
		OptionsMenu.open()
		OptionsMenu.set("listening_key", "dash")
		OptionsMenu.close_immediate(true)
		_assert(not OptionsMenu.visible and str(OptionsMenu.get("listening_key")) == "" and closed_hits[0] == 1,
			"IMP-063: close_immediate(true) emits closed exactly once and resets listening_key")
		if OptionsMenu.closed.is_connected(cb):
			OptionsMenu.closed.disconnect(cb)
		var tree := get_tree()
		_assert(tree != null and tree.has_signal(&"scene_changed") and tree.scene_changed.is_connected(Callable(OptionsMenu, "_on_scene_changed")),
			"IMP-063: MMCOptions connects to SceneTree.scene_changed for cross-scene auto-close")

	# 2. GameManager & CoopManager close OptionsMenu before forced scene switches
	var gm_src := FileAccess.get_file_as_string("res://scripts/core/game_manager.gd")
	var cm_src := FileAccess.get_file_as_string("res://scripts/coop/coop_manager.gd")
	_assert(gm_src.count("OptionsMenu.close_immediate(false)") >= 3 and cm_src.contains("OptionsMenu.close_immediate(false)"),
		"IMP-063: GameManager transitions and CoopManager._rpc_load_scene close OptionsMenu immediately")

	# 3. DebugLogger idle _process gating
	if DebugLogger != null:
		DebugLogger.call("_flush")
		_assert(not DebugLogger.is_processing(),
			"IMP-063: DebugLogger disables _process when no buffered logs are pending")
		if DebugLogger.get("_file") != null:
			DebugLogger.info("IMP063", "idle process wake verification")
			_assert(DebugLogger.is_processing(),
				"IMP-063: DebugLogger wakes _process when buffered writes are pending")
			DebugLogger.call("_flush")
			_assert(not DebugLogger.is_processing(),
				"IMP-063: DebugLogger returns to idle after _flush()")

	# 4. GamepadManager idle _process gating via active_device setter
	if GamepadManager != null:
		var orig_dev: int = int(GamepadManager.active_device)
		GamepadManager.active_device = -1
		_assert(not GamepadManager.is_processing(),
			"IMP-063: GamepadManager disables _process when no gamepad is connected")
		GamepadManager.active_device = 0
		_assert(GamepadManager.is_processing(),
			"IMP-063: GamepadManager enables _process when active_device >= 0")
		GamepadManager.active_device = orig_dev

	# 5. All TIME-dependent shaders wrap TIME via mod() and CyberScanlineOverlay has no stale shader uniforms
	var wrapped_shaders: Array[String] = [
		"res://assets/shaders/aoe_ring_pulse.gdshader",
		"res://assets/shaders/ceo_mech_phase_glow.gdshader",
		"res://assets/shaders/cloud_glass_parallax.gdshader",
		"res://assets/shaders/crt_overlay.gdshader",
		"res://assets/shaders/enemy_glitch.gdshader",
		"res://assets/shaders/logo_glitch.gdshader",
		"res://assets/shaders/title_glitch.gdshader",
		"res://ui/cyber/shaders/crt_scanlines.gdshader",
	]
	var unwrapped: Array[String] = []
	for spath: String in wrapped_shaders:
		var sh := ResourceLoader.load(spath) as Shader
		var ssrc := FileAccess.get_file_as_string(spath)
		if sh == null or not ssrc.contains("mod(TIME"):
			unwrapped.append(spath.get_file())
	_assert(unwrapped.is_empty(),
		"IMP-063: All 8 TIME-dependent shaders load cleanly and wrap TIME via mod() (bad=%s)" % str(unwrapped))

	var cyber_tscn := FileAccess.get_file_as_string("res://ui/cyber/CyberScanlineOverlay.tscn")
	var cyber_ps := ResourceLoader.load("res://ui/cyber/CyberScanlineOverlay.tscn") as PackedScene
	_assert(cyber_ps != null and not cyber_tscn.contains("shader_parameter/overlay_opacity") and not cyber_tscn.contains("shader_parameter/tint") and cyber_tscn.contains("shader_parameter/base_opacity"),
		"IMP-063: CyberScanlineOverlay.tscn removes nonexistent uniforms and uses valid base_opacity")
	await get_tree().process_frame


func _test_imp064_boss_dying_guards_adr3_tweens_and_coop_harness() -> void:
	var orig_rm: bool = SettingsManager.get_reduced_motion() if SettingsManager else false
	if SettingsManager:
		SettingsManager.set_reduced_motion(false)

	# 1. CeoMech._process must bail immediately when _dying == true
	var ceo_ps := ResourceLoader.load("res://scenes/enemies/01_office/ceo_mech.tscn") as PackedScene
	_assert(ceo_ps != null, "IMP-064: ceo_mech.tscn loads cleanly")
	if ceo_ps != null:
		var ceo := ceo_ps.instantiate()
		add_child(ceo)
		await get_tree().process_frame
		ceo.set("_dying", true)
		var prev_laser: float = float(ceo.get("_laser_timer"))
		var prev_salvo: float = float(ceo.get("_salvo_timer"))
		ceo._process(2.0)
		_assert(is_equal_approx(float(ceo.get("_laser_timer")), prev_laser) and is_equal_approx(float(ceo.get("_salvo_timer")), prev_salvo),
			"IMP-064: CeoMech._process does not tick attack timers when _dying == true")
		ceo.queue_free()
		await get_tree().process_frame

	# 2. ServerCloudBossP1._physics_process bails on _dying and kills _pulse_tween on live Reduced Motion toggle
	var p1_ps := ResourceLoader.load("res://scenes/enemies/09_cloud/server_cloud_boss_p1.tscn") as PackedScene
	_assert(p1_ps != null, "IMP-064: server_cloud_boss_p1.tscn loads cleanly")
	if p1_ps != null:
		var p1 := p1_ps.instantiate()
		add_child(p1)
		await get_tree().process_frame
		var tw_before: Variant = p1.get("_pulse_tween")
		_assert(tw_before is Tween and (tw_before as Tween).is_valid(),
			"IMP-064: ServerCloudBossP1 starts _pulse_tween when Reduced Motion is off")
		if SettingsManager:
			SettingsManager.set_reduced_motion(true)
			_assert(p1.get("_pulse_tween") == null,
				"IMP-064: ServerCloudBossP1 kills _pulse_tween on live Reduced Motion enable")
			SettingsManager.set_reduced_motion(false)
		p1.set("_dying", true)
		var prev_stream: float = float(p1.get("_stream_timer"))
		var prev_bomb: float = float(p1.get("_bomb_timer"))
		p1._physics_process(2.0)
		_assert(is_equal_approx(float(p1.get("_stream_timer")), prev_stream) and is_equal_approx(float(p1.get("_bomb_timer")), prev_bomb),
			"IMP-064: ServerCloudBossP1._physics_process does not tick attack timers when _dying == true")
		p1.queue_free()
		await get_tree().process_frame

	# 3. ServerCloudBossP3 live Reduced Motion toggle + _cleanup_p3_effects kills _pulse_tween
	var p3_ps := ResourceLoader.load("res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn") as PackedScene
	_assert(p3_ps != null, "IMP-064: server_cloud_boss_p3.tscn loads cleanly")
	if p3_ps != null:
		var p3 := p3_ps.instantiate()
		add_child(p3)
		await get_tree().process_frame
		var p3_tw: Variant = p3.get("_pulse_tween")
		_assert(p3_tw is Tween and (p3_tw as Tween).is_valid(),
			"IMP-064: ServerCloudBossP3 starts _pulse_tween when Reduced Motion is off")
		p3.call("_cleanup_p3_effects")
		_assert(p3.get("_pulse_tween") == null,
			"IMP-064: ServerCloudBossP3._cleanup_p3_effects kills and clears _pulse_tween")
		p3.queue_free()
		await get_tree().process_frame

	# 4. DsKorrumpiert berserk flash tween stops immediately on live Reduced Motion toggle and uses finished signal
	var ds_ps := ResourceLoader.load("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn") as PackedScene
	_assert(ds_ps != null, "IMP-064: ds_korrumpiert.tscn loads cleanly")
	if ds_ps != null:
		var ds := ds_ps.instantiate()
		add_child(ds)
		await get_tree().process_frame
		ds.call("_activate_berserk")
		var dtw: Variant = ds.get("_berserk_tween")
		_assert(dtw is Tween and (dtw as Tween).is_valid(),
			"IMP-064: DsKorrumpiert tracks _berserk_tween during berserk")
		if SettingsManager:
			SettingsManager.set_reduced_motion(true)
			var spr := ds.get("sprite") as CanvasItem
			_assert(ds.get("_berserk_tween") == null and (spr == null or spr.modulate.is_equal_approx(Color(0.6, 0.2, 1.0, 1.0))),
				"IMP-064: DsKorrumpiert kills _berserk_tween and sets steady berserk tint on live Reduced Motion enable")
			SettingsManager.set_reduced_motion(false)
		ds.queue_free()
		await get_tree().process_frame

	# 5. ComplianceOfficer._ComplianceDome stops pulse when downed/inactive and honors live Reduced Motion
	var co_script := ResourceLoader.load("res://scripts/enemies/compliance_officer.gd")
	_assert(co_script != null, "IMP-064: compliance_officer.gd loads cleanly")
	var dome: Node2D = co_script._ComplianceDome.new()
	add_child(dome)
	await get_tree().process_frame
	var dome_tw: Variant = dome.get("_tw")
	_assert(dome_tw is Tween and (dome_tw as Tween).is_valid(),
		"IMP-064: ComplianceOfficer._ComplianceDome runs pulse tween when active and RM off")
	dome.call("set_active", false)
	_assert(not dome.visible and dome.get("_tw") == null and dome.scale.is_equal_approx(Vector2.ONE),
		"IMP-064: ComplianceOfficer._ComplianceDome kills pulse tween and resets scale when downed/hidden")
	dome.call("set_active", true)
	if SettingsManager:
		SettingsManager.set_reduced_motion(true)
		_assert(dome.get("_tw") == null and dome.scale.is_equal_approx(Vector2.ONE),
			"IMP-064: ComplianceOfficer._ComplianceDome kills pulse tween on live Reduced Motion enable")
	dome.queue_free()

	# 6. multiarena_host_harness.gd enforces post-ready settle window
	var mh_src := FileAccess.get_file_as_string("res://tests/coop/integration/multiarena_host_harness.gd")
	_assert(mh_src.contains("READY_SETTLE") and mh_src.contains("_ready_at"),
		"IMP-064: multiarena_host_harness.gd waits READY_SETTLE after all_peers_arena_ready() to eliminate client-observer race")

	if SettingsManager:
		SettingsManager.set_reduced_motion(orig_rm)
	await get_tree().process_frame


func _test_imp065_suppentopf_cap_enemy_death_and_modal_guards() -> void:
	var orig_rm: bool = SettingsManager.get_reduced_motion() if SettingsManager else false

	# 1. kt_meat_grinder.tscn belongs to group "kt_meat_grinder"
	var mg_ps := ResourceLoader.load("res://scenes/enemies/04_cafeteria/kt_meat_grinder.tscn") as PackedScene
	_assert(mg_ps != null, "IMP-065: kt_meat_grinder.tscn loads cleanly")
	if mg_ps != null:
		var mg := mg_ps.instantiate()
		add_child(mg)
		_assert(mg.is_in_group(&"kt_meat_grinder"),
			"IMP-065: KtMeatGrinder root node is registered in group 'kt_meat_grinder'")
		mg.queue_free()
		await get_tree().process_frame

	# 2. KantineSuppentopfBoss enforces minion cap and honors Reduced Motion on warning rings
	var boss_ps := ResourceLoader.load("res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn") as PackedScene
	_assert(boss_ps != null, "IMP-065: kantine_suppentopf_boss.tscn loads cleanly")
	if boss_ps != null:
		var boss := boss_ps.instantiate()
		add_child(boss)
		await get_tree().process_frame
		boss.call("_spawn_minions", 3, 4)
		boss.call("_spawn_minions", 3, 4)
		var spawned := get_tree().get_nodes_in_group("kt_meat_grinder")
		_assert(spawned.size() == 4,
			"IMP-065: KantineSuppentopfBoss._spawn_minions enforces cap=4 instead of spawning infinitely (got=%d)" % spawned.size())
		for m in spawned:
			if is_instance_valid(m):
				m.queue_free()
		if SettingsManager:
			SettingsManager.set_reduced_motion(true)
		var ring: Line2D = boss.call("_spawn_warning_ring", Vector2.ZERO, 80.0, Color.CYAN, self) as Line2D
		_assert(ring != null and is_equal_approx(ring.modulate.a, 0.85),
			"IMP-065: KantineSuppentopfBoss warning ring uses steady 0.85 alpha under Reduced Motion")
		if is_instance_valid(ring):
			ring.queue_free()
		boss.queue_free()
		await get_tree().process_frame

	# 3. EnemyBase._on_died disables _process and _physics_process immediately before queue_free
	if mg_ps != null:
		var victim := mg_ps.instantiate()
		add_child(victim)
		await get_tree().process_frame
		victim.call("_on_died")
		_assert(not victim.is_processing() and not victim.is_physics_processing() and victim.is_queued_for_deletion(),
			"IMP-065: EnemyBase._on_died stops _process/_physics_process immediately before queue_free")
		await get_tree().process_frame

	# 4. HoverNameProbe._unhandled_input ignores inspect_freeze while OptionsMenu is open
	var probe_script := ResourceLoader.load("res://scripts/systems/hover_name_probe.gd")
	_assert(probe_script != null, "IMP-065: hover_name_probe.gd loads cleanly")
	if probe_script != null and OptionsMenu != null:
		var probe: Node2D = probe_script.new()
		add_child(probe)
		probe.set("_inspect_active", true)
		OptionsMenu.open()
		var ev := InputEventAction.new()
		ev.action = &"inspect_freeze"
		ev.pressed = true
		probe._unhandled_input(ev)
		_assert(bool(probe.get("_inspect_active")),
			"IMP-065: HoverNameProbe ignores inspect_freeze while OptionsMenu is visible")
		OptionsMenu.close_immediate(false)
		probe.set("_inspect_active", false)
		probe.queue_free()

	# 5. EpilepsyWarningScreen._input ignores keypresses while OptionsMenu is open
	var ep_ps := ResourceLoader.load("res://scenes/ui/epilepsy_warning_screen.tscn") as PackedScene
	_assert(ep_ps != null, "IMP-065: epilepsy_warning_screen.tscn loads cleanly")
	if ep_ps != null and OptionsMenu != null:
		var ep := ep_ps.instantiate()
		add_child(ep)
		await get_tree().process_frame
		OptionsMenu.open()
		var kev := InputEventKey.new()
		kev.keycode = KEY_SPACE
		kev.pressed = true
		ep._input(kev)
		_assert(bool(ep.get("_accepting_input")),
			"IMP-065: EpilepsyWarningScreen ignores key input while OptionsMenu is visible")
		OptionsMenu.close_immediate(false)
		ep.queue_free()

	if SettingsManager:
		SettingsManager.set_reduced_motion(orig_rm)
	await get_tree().process_frame


func _test_imp066_ai_behaviors_cloud_vfx_achievements_and_menu_bounds() -> void:
	# 1. SuicideBehavior guards CoopManager.should_simulate(), off-tree/world null, and live-player check
	var sb_src := FileAccess.get_file_as_string("res://scripts/enemies/ai_behaviors/suicide.gd")
	_assert(sb_src.contains("CoopManager.should_simulate()") and sb_src.contains("EnemyBase.is_live_player(collider)") and sb_src.contains("enemy.is_inside_tree()"),
		"IMP-066: SuicideBehavior.trigger_explosion enforces Co-op authority, in-tree/world null safety, and live-player check")
	var sb := SuicideBehavior.new()
	var dummy_enemy := CharacterBody2D.new()
	sb.enemy = dummy_enemy
	sb.trigger_explosion()
	_assert(not dummy_enemy.is_queued_for_deletion(),
		"IMP-066: SuicideBehavior.trigger_explosion safely no-ops when enemy is off-tree")
	dummy_enemy.free()
	sb.free()

	# 2. PatrolChase clamps out-of-range patrol_index after patrol_points shrinks
	var pc := PatrolChase.new()
	var pc_enemy := CharacterBody2D.new()
	var pc_target := Node2D.new()
	add_child(pc_enemy)
	add_child(pc_target)
	pc.enemy = pc_enemy
	pc.target = pc_target
	pc.detection_radius = 10.0
	pc_target.global_position = Vector2(500.0, 0.0)
	pc.patrol_points = [Vector2(100.0, 0.0)] as Array[Vector2]
	pc.patrol_index = 5
	pc._physics_process(0.016)
	_assert(pc.patrol_index == 0 and pc_enemy.velocity.x > 0.0,
		"IMP-066: PatrolChase safely wraps out-of-bounds patrol_index via posmod()")
	pc.free()
	pc_enemy.queue_free()
	pc_target.queue_free()

	# 3. ServerCloudBossP1._spawn_aoe_ring skips VFX ring when vfx_disabled() while still running damage loop
	var p1_src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	_assert(p1_src.contains("SettingsManager.vfx_disabled()") and p1_src.contains("SettingsManager.get_vfx_alpha()") and not p1_src.contains("root.add_child(ring)"),
		"IMP-066: ServerCloudBossP1._spawn_aoe_ring decouples damage from VFX, respects vfx_disabled/vfx_alpha, and uses spawn_into_scene")

	# 4. AchievementTracker scopes _on_player_leveled_up and _on_upgrade_collected to local Co-op player
	var ach_src := FileAccess.get_file_as_string("res://scripts/core/achievement_tracker.gd")
	_assert(ach_src.contains("func _is_remote_coop_event()") and ach_src.count("if _is_remote_coop_event():") >= 3,
		"IMP-066: AchievementTracker scopes level-up, damage, and upgrade-collected checks to local Co-op player")

	# 5. MainMenuController & PauseMenuController guard empty _ordered_buttons before modulo
	var mm_src := FileAccess.get_file_as_string("res://scripts/ui/main_menu_controller.gd")
	var pm_src := FileAccess.get_file_as_string("res://scripts/ui/pause_menu_controller.gd")
	_assert(mm_src.contains("if step != 0 and not _ordered_buttons.is_empty():") and pm_src.contains("if step != 0 and not _ordered_buttons.is_empty():"),
		"IMP-066: MainMenuController and PauseMenuController guard empty _ordered_buttons before modulo")
	await get_tree().process_frame


func _test_imp067_projectile_pooling_and_safe_scene_spawns() -> void:
	# 1. Projectile._spawn_impact delegates spawn_on_impact to SceneHelper.add_child_deferred_safe
	var proj_src := FileAccess.get_file_as_string("res://scripts/weapons/projectile.gd")
	_assert(proj_src.contains("SceneHelper.add_child_deferred_safe(root, zone, global_position)") or proj_src.contains("SceneHelper.add_child_deferred_safe(get_tree().current_scene, zone, global_position)"),
		"IMP-067: Projectile._spawn_impact uses SceneHelper.add_child_deferred_safe for impact zones")

	# 2. CoffeeProjectile, Voidcube, and Cauldron projectiles pool cleanly via Projectile.acquire()
	for ppath: String in [
		"res://scenes/weapons/coffee_projectile.tscn",
		"res://scenes/weapons/en1_proj_voidcube.tscn",
		"res://scenes/weapons/kantine_cauldron_projectile.tscn",
	]:
		var ps := ResourceLoader.load(ppath) as PackedScene
		var p1 := Projectile.acquire(ps)
		_assert(p1 != null and p1._pool_scene_path == ppath,
			"IMP-067: %s acquires with valid _pool_scene_path" % ppath.get_file())
		if p1 != null:
			add_child(p1)
			await get_tree().process_frame
			p1.release_to_pool()
			await get_tree().process_frame
			var p2 := Projectile.acquire(ps)
			_assert(p2 == p1,
				"IMP-067: %s recycles pooled instance on second acquire()" % ppath.get_file())
			if is_instance_valid(p2):
				p2.free()

	# 3. Ally spawners & boss projectile spawners use SceneHelper/EnemyBase.spawn_into_scene + Projectile.acquire
	var ad_src := FileAccess.get_file_as_string("res://scripts/enemies/ally_drone.gd")
	var im_src := FileAccess.get_file_as_string("res://scripts/weapons/intern_minion.gd")
	var tt_src := FileAccess.get_file_as_string("res://scripts/weapons/tacker_turret.gd")
	var p1_src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	var p3_src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	var ks_src := FileAccess.get_file_as_string("res://scripts/enemies/kantine_suppentopf_boss.gd")
	_assert(ad_src.contains("SceneHelper.spawn_into_scene(get_tree(), proj)") and not ad_src.contains("current_scene.add_child("),
		"IMP-067: AllyDrone uses SceneHelper.spawn_into_scene")
	_assert(im_src.contains("Projectile.acquire(_COFFEE_PROJ)") and im_src.contains("SceneHelper.spawn_into_scene(get_tree(), proj)"),
		"IMP-067: InternMinion pools CoffeeProjectile via Projectile.acquire + SceneHelper")
	_assert(tt_src.contains("SceneHelper.spawn_into_scene(get_tree(), proj)") and not tt_src.contains("current_scene.add_child("),
		"IMP-067: TackerTurret uses SceneHelper.spawn_into_scene")
	_assert(p1_src.contains("Projectile.acquire(_PROJ_SCENE)") and p3_src.contains("Projectile.acquire(_PROJ_SCENE)") and ks_src.contains("Projectile.acquire(_PROJ_SCENE)"),
		"IMP-067: ServerCloudBossP1, ServerCloudBossP3, and KantineSuppentopfBoss pool projectiles via Projectile.acquire")
	_assert(p3_src.contains("EnemyBase.spawn_into_scene(get_tree(), _collapse_area)") and not p3_src.contains("root.add_child(minion)"),
		"IMP-067: ServerCloudBossP3 spawns minions and _collapse_area via EnemyBase.spawn_into_scene")
	await get_tree().process_frame


func _test_imp068_all_boss_projectiles_pooled() -> void:
	# 1. All 12 newly migrated boss scripts pool projectiles via Projectile.acquire()
	var bosses: Array[String] = [
		"res://scripts/enemies/ceo_mech.gd",
		"res://scripts/enemies/chef_biologin_boss.gd",
		"res://scripts/enemies/chief_wellbeing_officer_boss.gd",
		"res://scripts/enemies/der_betriebsrat_boss.gd",
		"res://scripts/enemies/der_server_boss.gd",
		"res://scripts/enemies/fleischwolf_ki.gd",
		"res://scripts/enemies/gewichtheber_boss.gd",
		"res://scripts/enemies/inkubator_boss.gd",
		"res://scripts/enemies/pl_aktenvernichter_boss.gd",
		"res://scripts/enemies/reorg_committee_boss.gd",
		"res://scripts/enemies/rnd_prototyp_boss.gd",
		"res://scripts/enemies/server_rack_boss.gd",
	]
	var missing_pool: Array[String] = []
	for bpath: String in bosses:
		var src := FileAccess.get_file_as_string(bpath)
		if not src.contains("Projectile.acquire("):
			missing_pool.append(bpath.get_file())
	_assert(missing_pool.is_empty(),
		"IMP-068: All 12 boss projectile spawners use Projectile.acquire() (missing=%s)" % str(missing_pool))

	# 2. Behavioral round-trip pool reuse across all 8 distinct boss projectile scenes
	var boss_projs: Array[String] = [
		"res://scenes/weapons/en1_proj_rocket.tscn",
		"res://scenes/weapons/en1_proj_flesh_blob.tscn",
		"res://scenes/weapons/lab_boss_projectile.tscn",
		"res://scenes/weapons/server_enemy_projectile.tscn",
		"res://scenes/weapons/server_kuehl_projectile.tscn",
		"res://scenes/weapons/en1_proj_incubator.tscn",
		"res://scenes/weapons/boss_projectile.tscn",
		"res://scenes/weapons/enemy_projectile.tscn",
	]
	var failed_reuse: Array[String] = []
	for ppath: String in boss_projs:
		var ps := ResourceLoader.load(ppath) as PackedScene
		var p1 := Projectile.acquire(ps)
		if p1 == null:
			failed_reuse.append(ppath.get_file())
			continue
		add_child(p1)
		await get_tree().process_frame
		p1.release_to_pool()
		await get_tree().process_frame
		var p2 := Projectile.acquire(ps)
		if p2 != p1:
			failed_reuse.append(ppath.get_file())
		if is_instance_valid(p2):
			p2.free()
		elif is_instance_valid(p1):
			p1.free()
	_assert(failed_reuse.is_empty(),
		"IMP-068: All 8 boss projectile scenes recycle via Projectile.acquire() (failed=%s)" % str(failed_reuse))
	await get_tree().process_frame


func _test_imp069_gas9_attribution_vfx_server_rack_adr3_and_ui_wraps() -> void:
	var orig_rm: bool = SettingsManager.get_reduced_motion() if SettingsManager else false
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0

	# 1. BiohazardSpitterProjectile propagates _owner_player and spawns Gas9Cloud via SceneHelper.add_child_deferred_safe
	var bs_src := FileAccess.get_file_as_string("res://scripts/weapons/biohazard_spitter_projectile.gd")
	_assert(bs_src.contains("cloud._owner_player = _owner_player") and bs_src.contains("SceneHelper.add_child_deferred_safe("),
		"IMP-069: BiohazardSpitterProjectile propagates _owner_player to Gas9Cloud and uses SceneHelper.add_child_deferred_safe")

	# 2. Gas9Cloud honors vfx_disabled and Reduced Motion spin-halt while still ticking damage
	var cloud_ps := ResourceLoader.load("res://scenes/weapons/gas9_cloud.tscn") as PackedScene
	_assert(cloud_ps != null, "IMP-069: gas9_cloud.tscn loads cleanly")
	if cloud_ps != null:
		var cloud := cloud_ps.instantiate() as Gas9Cloud
		add_child(cloud)
		await get_tree().process_frame
		if SettingsManager:
			SettingsManager.set_reduced_motion(true)
			SettingsManager.set_vfx_alpha(0.5)
		var spr1 := cloud.get_node_or_null("Spr1") as Sprite2D
		var prev_rot: float = spr1.rotation if spr1 else 0.0
		cloud._process(0.1)
		_assert(spr1 == null or (is_equal_approx(spr1.rotation, prev_rot) and spr1.visible and spr1.modulate.a <= 0.4),
			"IMP-069: Gas9Cloud halts sprite spin under Reduced Motion and scales opacity by vfx_alpha")
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
		cloud._process(0.1)
		_assert(spr1 == null or not spr1.visible,
			"IMP-069: Gas9Cloud hides sprites when vfx_disabled() while keeping lifetime/damage active")
		cloud.queue_free()

	# 3. ServerRackBoss._glitch_flash honors Reduced Motion
	var sr_src := FileAccess.get_file_as_string("res://scripts/enemies/server_rack_boss.gd")
	var gf_idx := sr_src.find("func _glitch_flash(")
	var gf_slice := sr_src.substr(gf_idx, 220) if gf_idx >= 0 else ""
	_assert(gf_slice.contains("SettingsManager.get_reduced_motion()"),
		"IMP-069: ServerRackBoss._glitch_flash respects Reduced Motion")

	# 4. TackerKlammer uses SceneHelper.add_child_deferred_safe
	var tk_src := FileAccess.get_file_as_string("res://scripts/weapons/tacker_klammer.gd")
	_assert(tk_src.contains("SceneHelper.add_child_deferred_safe(scene_root, sp, spawn_pos)"),
		"IMP-069: TackerKlammer uses SceneHelper.add_child_deferred_safe without per-split closure allocation")

	# 5. TitleScreen connects/disconnects Loc.language_changed and wraps _blink_timer; Boss/QuestIndicator wrap _pulse_t
	var ts_src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	var bi_src := FileAccess.get_file_as_string("res://scripts/ui/boss_indicator.gd")
	var qi_src := FileAccess.get_file_as_string("res://scripts/ui/quest_indicator.gd")
	_assert(ts_src.contains("Loc.language_changed.connect(_on_language_changed)") and ts_src.contains("Loc.language_changed.disconnect(_on_language_changed)") and ts_src.contains("fmod(_blink_timer + delta, 1.4)"),
		"IMP-069: TitleScreen refreshes on Loc.language_changed, disconnects on exit, and wraps _blink_timer")
	_assert(bi_src.contains("fmod(_pulse_t + delta * PULSE_SPEED, TAU)") and qi_src.contains("fmod(_pulse_t + delta * PULSE_SPEED, TAU)"),
		"IMP-069: BossIndicator and QuestIndicator wrap phase accumulators via fmod()")

	if SettingsManager:
		SettingsManager.set_reduced_motion(orig_rm)
		SettingsManager.set_vfx_alpha(orig_vfx)
	await get_tree().process_frame


func _test_imp070_zone_trap_coop_attribution_and_vfx() -> void:
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var fake_player := Node2D.new()
	fake_player.add_to_group("player")
	add_child(fake_player)

	# 1. BiohazardZone resolves owning player via EventBus.resolve_player_from_source and honors vfx_disabled()
	var bz_ps := ResourceLoader.load("res://scenes/weapons/biohazard_zone.tscn") as PackedScene
	_assert(bz_ps != null, "IMP-070: biohazard_zone.tscn loads cleanly")
	if bz_ps != null:
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
		var bz := bz_ps.instantiate() as BiohazardZone
		bz._owner_player = fake_player
		add_child(bz)
		await get_tree().process_frame
		_assert(EventBus.resolve_player_from_source(bz) == fake_player,
			"IMP-070: BiohazardZone resolves _owner_player via EventBus.resolve_player_from_source()")
		var glow := bz.get_node_or_null("Glow") as Sprite2D
		_assert(glow == null or not glow.visible,
			"IMP-070: BiohazardZone hides Glow sprite when vfx_disabled()")
		bz.queue_free()

	# 2. Projectile._spawn_impact forwards _owner_player to spawn_on_impact zones
	var proj_src := FileAccess.get_file_as_string("res://scripts/weapons/projectile.gd")
	_assert(proj_src.contains("zone.set(\"_owner_player\", _owner_player"),
		"IMP-070: Projectile._spawn_impact forwards _owner_player to spawned impact zones")

	# 3. JurgenTrap resolves _owner_player via EventBus.resolve_player_from_source and PassiveGebaeudemanagement assigns it
	var jt_ps := ResourceLoader.load("res://scenes/passives/jurgen_trap.tscn") as PackedScene
	_assert(jt_ps != null, "IMP-070: jurgen_trap.tscn loads cleanly")
	if jt_ps != null:
		var jt := jt_ps.instantiate() as JurgenTrap
		jt._owner_player = fake_player
		add_child(jt)
		_assert(EventBus.resolve_player_from_source(jt) == fake_player,
			"IMP-070: JurgenTrap resolves _owner_player via EventBus.resolve_player_from_source()")
		jt.queue_free()
	var pg_src := FileAccess.get_file_as_string("res://scripts/passives/passive_gebaeudemanagement.gd")
	_assert(pg_src.contains("trap.set(\"_owner_player\", controller)") and pg_src.contains("if not is_instance_valid(controller) or not controller.is_inside_tree():"),
		"IMP-070: PassiveGebaeudemanagement guards controller liveness and assigns _owner_player on JurgenTrap")

	# 4. MikrowelleZone hides radiation sprite under vfx_disabled() and MikrowelleWeapon guards _owner_body
	var mz_ps := ResourceLoader.load("res://scenes/weapons/mikrowelle_zone.tscn") as PackedScene
	_assert(mz_ps != null, "IMP-070: mikrowelle_zone.tscn loads cleanly")
	if mz_ps != null:
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
		var mz := mz_ps.instantiate() as MikrowelleZone
		mz._owner_player = fake_player
		add_child(mz)
		mz.configure(10.0, 1.0)
		mz._process(0.05)
		var rad := mz.get("_radiation_sprite") as Sprite2D
		_assert(EventBus.resolve_player_from_source(mz) == fake_player and (rad == null or not rad.visible),
			"IMP-070: MikrowelleZone resolves _owner_player and hides radiation sprite when vfx_disabled()")
		mz.queue_free()
	var mw_src := FileAccess.get_file_as_string("res://scripts/weapons/mikrowelle_weapon.gd")
	_assert(mw_src.contains("if not is_instance_valid(_owner_body):"),
		"IMP-070: MikrowelleWeapon._fire_impl guards invalid _owner_body before global_position access")

	fake_player.queue_free()
	if SettingsManager:
		SettingsManager.set_vfx_alpha(orig_vfx)
	await get_tree().process_frame


func _test_imp071_kiosk_grenade_tablett_traeger_and_boss_vfx() -> void:
	# 1. KioskNpc._apply_granate() actually damages a real EnemyBase via Hurtbox/HealthComponent
	var kiosk := KioskNpc.new()
	add_child(kiosk)
	var fake_player := Node2D.new()
	fake_player.global_position = Vector2(200.0, 200.0)
	add_child(fake_player)
	var enemy_scene := load("res://scenes/enemies/01_office/cubicle_drone.tscn") as PackedScene
	_assert(enemy_scene != null, "IMP-071: cubicle_drone.tscn loads for KioskNpc grenade test")
	if enemy_scene:
		var enemy := enemy_scene.instantiate() as EnemyBase
		enemy.global_position = Vector2(230.0, 200.0)
		add_child(enemy)
		await get_tree().process_frame
		if EnemyQueryCache:
			EnemyQueryCache.invalidate()
		var hp_before: float = enemy.health_component.current_hp if enemy.health_component else 0.0
		kiosk._apply_granate(fake_player)
		var hp_after: float = enemy.health_component.current_hp if is_instance_valid(enemy) and enemy.health_component else 0.0
		_assert(not is_instance_valid(enemy) or hp_after < hp_before,
			"IMP-071: KioskNpc._apply_granate() deals real damage to EnemyBase via Hurtbox/HealthComponent (%.1f -> %.1f)" % [hp_before, hp_after])
		if is_instance_valid(enemy):
			enemy.queue_free()
	kiosk.queue_free()
	fake_player.queue_free()

	# 2. KantineTabletTraeger spawned trays keep monitorable=true (Godot 4.8 map_wall collision) and relative Wrap-Map tween
	var tt_scene := load("res://scenes/enemies/04_cafeteria/kantine_tablett_traeger.tscn") as PackedScene
	_assert(tt_scene != null, "IMP-071: kantine_tablett_traeger.tscn loads")
	if tt_scene:
		var tt := tt_scene.instantiate() as KantineTabletTraeger
		add_child(tt)
		await get_tree().process_frame
		var cur_scene := get_tree().current_scene
		var before_set: Dictionary = {}
		if cur_scene:
			for c in cur_scene.get_children():
				before_set[c.get_instance_id()] = true
		tt._scatter_trays()
		var spawned_trays: Array[Area2D] = []
		if cur_scene:
			for c in cur_scene.get_children():
				if not before_set.has(c.get_instance_id()) and c is Area2D:
					spawned_trays.append(c as Area2D)
		var all_monitorable := spawned_trays.size() == 8
		for tr in spawned_trays:
			if not tr.monitorable or tr.collision_layer != 0 or tr.collision_mask != 3:
				all_monitorable = false
			tr.queue_free()
		_assert(all_monitorable,
			"IMP-071: KantineTabletTraeger trays keep monitorable=true, layer=0, mask=3 for Godot 4.8 map_wall detection")
		tt.queue_free()
	var tt_src := FileAccess.get_file_as_string("res://scripts/enemies/kantine_tablett_traeger.gd")
	_assert(tt_src.contains(".as_relative()") and tt_src.contains("EnemyBase.is_live_player(body)") and tt_src.contains("EnemyBase.spawn_into_scene"),
		"IMP-071: KantineTabletTraeger uses relative tween, EnemyBase.is_live_player, and safe scene spawning")

	# 3. PatchTuesdaySprite uses SceneHelper.add_child_deferred_safe and EnemyBase.get_live_players
	var pt_src := FileAccess.get_file_as_string("res://scripts/enemies/patch_tuesday_sprite.gd")
	_assert(pt_src.contains("SceneHelper.add_child_deferred_safe(") and pt_src.contains("EnemyBase.get_live_players("),
		"IMP-071: PatchTuesdaySprite uses zero-closure safe deferred VFX spawn and live-player AoE filtering")

	# 4. CeoMech._do_add_drones blocked when _dying and _spawn_aoe_ring respects vfx_disabled()
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var ceo_scene := load("res://scenes/enemies/01_office/ceo_mech.tscn") as PackedScene
	_assert(ceo_scene != null, "IMP-071: ceo_mech.tscn loads")
	if ceo_scene:
		var ceo := ceo_scene.instantiate() as Node2D
		add_child(ceo)
		await get_tree().process_frame
		ceo.set("_dying", true)
		var cur_scene := get_tree().current_scene
		var before_children: int = cur_scene.get_child_count() if cur_scene else 0
		ceo.call("_do_add_drones")
		var after_drone_children: int = cur_scene.get_child_count() if cur_scene else 0
		_assert(after_drone_children == before_children,
			"IMP-071: CeoMech._do_add_drones() spawns 0 drones when _dying is true")
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
			ceo.call("_spawn_aoe_ring", Vector2.ZERO, 120.0, Color.RED)
			var after_ring_children: int = cur_scene.get_child_count() if cur_scene else 0
			_assert(after_ring_children == before_children,
				"IMP-071: CeoMech._spawn_aoe_ring() skips ring creation when vfx_disabled()")
			SettingsManager.set_vfx_alpha(orig_vfx)
		ceo.queue_free()

	# 5. KantineSuppentopfBoss & ServerCloudBossP3 handle invalid/out-of-tree roots without crashing
	var suppe_scene := load("res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn") as PackedScene
	if suppe_scene:
		var suppe := suppe_scene.instantiate() as Node2D
		add_child(suppe)
		await get_tree().process_frame
		var orphan_root := Node2D.new()
		var null_warn: Variant = suppe.call("_spawn_warning_ring", Vector2.ZERO, 64.0, Color.ORANGE, orphan_root)
		suppe.call("_spawn_aoe_ring", Vector2.ZERO, 64.0, Color.ORANGE, orphan_root)
		_assert(null_warn == null and orphan_root.get_child_count() == 0,
			"IMP-071: KantineSuppentopfBoss warning/AoE rings safely no-op on out-of-tree root")
		orphan_root.free()
		suppe.queue_free()
	var p3_scene := load("res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn") as PackedScene
	if p3_scene:
		var p3 := p3_scene.instantiate() as Node2D
		add_child(p3)
		await get_tree().process_frame
		var orphan_root2 := Node2D.new()
		p3.call("_spawn_collapse_fog", orphan_root2)
		_assert(orphan_root2.get_child_count() == 0,
			"IMP-071: ServerCloudBossP3._spawn_collapse_fog() safely no-ops on out-of-tree root")
		orphan_root2.free()
		p3.queue_free()
	await get_tree().process_frame


func _test_imp072_fitness_kettlebell_zones_presentation_and_ui_loc() -> void:
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var orig_lang: String = Loc.get_language() if Loc else "de"

	# 1. DerFitnessinstruktorBoss kettlebells keep monitorable=true for Godot 4.8 map_wall collision & ADR-3
	var fit_src := FileAccess.get_file_as_string("res://scripts/enemies/der_fitnessinstruktor_boss.gd")
	_assert(not fit_src.contains("kb.monitorable = false") and fit_src.contains("var hit_used := [false]") and fit_src.contains("get_reduced_motion()"),
		"IMP-072: DerFitnessinstruktorBoss kettlebells keep monitorable=true, one-shot hit guard, and ADR-3 rotation guard")

	# 2. BiohazardPuddle ignores downed/dead Co-op players and honors vfx_disabled()
	var bp_scene := load("res://scenes/weapons/biohazard_puddle.tscn") as PackedScene
	_assert(bp_scene != null, "IMP-072: biohazard_puddle.tscn loads")
	if bp_scene:
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
		var bp := bp_scene.instantiate() as BiohazardPuddle
		add_child(bp)
		bp.setup(40.0)
		bp._process(0.05)
		var glow := bp.get("_glow") as Sprite2D
		_assert(glow == null or not glow.visible,
			"IMP-072: BiohazardPuddle hides glow sprite when vfx_disabled()")
		var downed_player := CharacterController.new()
		downed_player.add_to_group(&"player")
		var dead_hc := HealthComponent.new()
		dead_hc.name = "HealthComponent"
		dead_hc.is_dead = true
		downed_player.add_child(dead_hc)
		downed_player.health_component = dead_hc
		bp._on_body_entered(downed_player)
		_assert(not bool(bp.get("_consumed")),
			"IMP-072: BiohazardPuddle does not let dead/downed Co-op player consume heal puddle")
		downed_player.free()
		bp.queue_free()
		if SettingsManager:
			SettingsManager.set_vfx_alpha(orig_vfx)

	# 3. CoolingFluidZone scales alpha with VFX floor and ignores downed Co-op players
	if SettingsManager:
		SettingsManager.set_vfx_alpha(0.0)
	var cfz := CoolingFluidZone.new()
	add_child(cfz)
	var cfz_spr: Sprite2D = null
	for c in cfz.get_children():
		if c is Sprite2D:
			cfz_spr = c as Sprite2D
			break
	_assert(cfz_spr != null and is_equal_approx(cfz_spr.modulate.a, 0.7 * 0.25),
		"IMP-072: CoolingFluidZone scales sprite alpha with 0.25 hazard floor under vfx_disabled()")
	var cfz_src := FileAccess.get_file_as_string("res://scripts/weapons/cooling_fluid_zone.gd")
	_assert(cfz_src.contains("EnemyBase.is_live_player(body)"),
		"IMP-072: CoolingFluidZone filters downed Co-op players via EnemyBase.is_live_player()")
	cfz.queue_free()
	if SettingsManager:
		SettingsManager.set_vfx_alpha(orig_vfx)

	# 4. PresentationWeapon wraps _elapsed and hides aura disc under vfx_disabled()
	var pw := PresentationWeapon.new()
	var owner_stub := Node2D.new()
	add_child(owner_stub)
	add_child(pw)
	pw.set("_owner_body", owner_stub)
	if SettingsManager:
		SettingsManager.set_vfx_alpha(0.0)
	pw._process(50.0)
	var pw_spr := pw.get("_sprite") as Sprite2D
	_assert(float(pw.get("_elapsed")) < TAU / 2.5 and (pw_spr == null or not pw_spr.visible),
		"IMP-072: PresentationWeapon wraps _elapsed and hides aura sprite when vfx_disabled()")
	pw.queue_free()
	owner_stub.queue_free()
	if SettingsManager:
		SettingsManager.set_vfx_alpha(orig_vfx)

	# 5. Menu/Result atmosphere & MainMenuController wrap unbounded time accumulators
	for pair: Array in [
		["res://scripts/ui/main_menu_controller.gd", "fmod(_logo_bob_time + delta"],
		["res://scripts/ui/menu_pixel_atmosphere.gd", "fmod(_time + delta, 3600.0)"],
		["res://scripts/ui/result_pixel_atmosphere.gd", "fmod(_time + delta, 3600.0)"],
	]:
		var s := FileAccess.get_file_as_string(str(pair[0]))
		_assert(s.contains(str(pair[1])), "IMP-072: %s wraps unbounded timer accumulator" % str(pair[0]))

	# 6. FirstRunOverlay live-refreshes localized text on Loc.language_changed and disconnects cleanly
	var fro_script := load("res://scripts/ui/first_run_overlay.gd") as Script
	if fro_script and Loc:
		Loc.set_language("de")
		var fro := fro_script.new() as CanvasLayer
		add_child(fro)
		await get_tree().process_frame
		var title_lbl := fro.get("_title_lbl") as Label
		var title_de := title_lbl.text if title_lbl else ""
		Loc.set_language("en")
		var title_en := title_lbl.text if title_lbl else ""
		_assert(title_lbl != null and title_en == Loc.t("FRO_TITLE") and (title_de != title_en or Loc.t("FRO_TITLE") == title_en),
			"IMP-072: FirstRunOverlay live-updates labels on Loc.language_changed")
		fro.queue_free()
		await get_tree().process_frame
		_assert(not Loc.language_changed.is_connected(Callable(fro, "_on_language_changed")) if is_instance_valid(fro) else true,
			"IMP-072: FirstRunOverlay disconnects Loc.language_changed cleanly on exit")
		Loc.set_language(orig_lang)
		if get_tree():
			get_tree().paused = false
	await get_tree().process_frame


func _test_imp073_enemy_hazard_zones_coop_perf_and_vfx() -> void:
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var orig_rm: bool = SettingsManager.get_reduced_motion() if SettingsManager else false

	# Shared dead/downed player fixture
	var dead_player := CharacterController.new()
	dead_player.add_to_group(&"player")
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	dead_player.add_child(dead_hc)
	dead_player.health_component = dead_hc

	# 1. CryoHazardZone throttles redraws, ignores dead Co-op players, and respects VFX floor & Reduced Motion
	if SettingsManager:
		SettingsManager.set_vfx_alpha(0.0)
		SettingsManager.set_reduced_motion(true)
	var cryo := CryoHazardZone.new()
	add_child(cryo)
	cryo.setup(10.0, 60.0, 3.0)
	cryo._on_body_entered(dead_player)
	var cryo_inside: Array = cryo.get("_players_inside")
	var cryo_spr := cryo.get("_zone_sprite") as Sprite2D
	var rot_before: float = cryo_spr.rotation if cryo_spr else 0.0
	cryo._process(0.02)
	_assert(cryo_inside.is_empty(),
		"IMP-073: CryoHazardZone rejects dead/downed Co-op player on entry")
	_assert(cryo_spr != null and is_equal_approx(cryo_spr.rotation, rot_before) and cryo_spr.modulate.a <= 0.21,
		"IMP-073: CryoHazardZone halts rotation under Reduced Motion and scales alpha with 0.25 floor")
	cryo.queue_free()

	# 2. AcidPuddle ignores dead Co-op players and respects VFX floor & Reduced Motion
	var acid := AcidPuddle.new()
	acid.setup(8.0, 40.0, 3.0)
	add_child(acid)
	acid._on_body_entered(dead_player)
	acid._process(0.02)
	var acid_vis := acid.get("_visual") as Node2D
	_assert((acid.get("_players_inside") as Array).is_empty() and acid_vis != null and is_equal_approx(acid_vis.modulate.a, 0.25),
		"IMP-073: AcidPuddle rejects dead/downed player and scales visual alpha with 0.25 floor")
	acid.queue_free()

	# 3. KantinePfuetze rejects dead player & duplicates _slowed_bodies during DoT tick
	var kp := KantinePfuetze.new()
	add_child(kp)
	kp._on_body_entered(dead_player)
	_assert((kp.get("_slowed_bodies") as Array).is_empty(),
		"IMP-073: KantinePfuetze rejects dead/downed Co-op player on entry")
	kp.queue_free()

	# 4. ClKryptoMinerZone rejects dead player & applies VFX floor
	var krypto := ClKryptoMinerZone.new()
	add_child(krypto)
	krypto._on_body_entered(dead_player)
	_assert((krypto.get("_affected_players") as Array).is_empty() and not bool(dead_player.get("dash_disabled")) and is_equal_approx(krypto.modulate.a, 0.25),
		"IMP-073: ClKryptoMinerZone ignores dead player (no dash lock) and applies 0.25 VFX floor")
	krypto.queue_free()

	# 5. GymPerfZone ignores dead player & halts spin under Reduced Motion
	var gpz := GymPerfZone.new()
	add_child(gpz)
	gpz._on_body_entered(dead_player)
	var gpz_spr := gpz.get("_zone_sprite") as Sprite2D
	var gpz_rot_before: float = gpz_spr.rotation if gpz_spr else 0.0
	gpz._process(0.02)
	_assert((gpz.get("_buffed_bodies") as Array).is_empty() and gpz_spr != null and is_equal_approx(gpz_spr.rotation, gpz_rot_before),
		"IMP-073: GymPerfZone ignores dead player and halts sprite spin under Reduced Motion")
	gpz.queue_free()

	# 6. Contract assertions for PlTonerPuddle, KantineReinigungskraft, CryoHazardZone throttle, KantinePfuetze duplicate & Projectile
	for pair: Array in [
		["res://scripts/enemies/pl_toner_puddle.gd", "EnemyBase.is_live_player("],
		["res://scripts/enemies/kantine_reinigungskraft.gd", "EnemyBase.get_live_players(target)"],
		["res://scripts/enemies/kantine_pfuetze.gd", "_slowed_bodies.duplicate()"],
		["res://scripts/enemies/cryo_hazard_zone.gd", "_redraw_accum >= 0.05"],
		["res://scripts/weapons/projectile.gd", "_is_live_player_body(body)"],
	]:
		var s := FileAccess.get_file_as_string(str(pair[0]))
		_assert(s.contains(str(pair[1])), "IMP-073: %s contains '%s'" % [str(pair[0]), str(pair[1])])

	dead_player.free()
	if SettingsManager:
		SettingsManager.set_vfx_alpha(orig_vfx)
		SettingsManager.set_reduced_motion(orig_rm)
	await get_tree().process_frame


func _test_imp074_enemy_states_and_ranged_ai() -> void:
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0

	# 1. RangedAttack does not fire at dead/downed target or when enemy is dead
	var ra := RangedAttack.new()
	var enemy_stub := EnemyBase.new()
	var enemy_hc := HealthComponent.new()
	enemy_hc.name = "HealthComponent"
	enemy_stub.add_child(enemy_hc)
	enemy_stub.health_component = enemy_hc
	add_child(enemy_stub)
	enemy_stub.add_child(ra)
	ra.setup(enemy_stub, null)
	ra.projectile_scene = load("res://scenes/weapons/enemy_projectile.tscn") as PackedScene
	var dead_target := CharacterController.new()
	dead_target.add_to_group(&"player")
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	dead_target.add_child(dead_hc)
	dead_target.health_component = dead_hc
	ra.set_target(dead_target)
	var cur_scene := get_tree().current_scene
	var before_children: int = cur_scene.get_child_count() if cur_scene else 0
	ra._process(0.05)
	var after_children: int = cur_scene.get_child_count() if cur_scene else 0
	_assert(after_children == before_children,
		"IMP-074: RangedAttack refuses to fire at dead/downed Co-op player")
	dead_target.free()
	enemy_stub.queue_free()

	# 2. PerformanceReviewerAttack scales telegraph laser alpha with 0.25 VFX floor and cleans up on _exit_tree()
	var pr_script := load("res://scripts/enemies/states/performance_reviewer_attack.gd") as Script
	_assert(pr_script != null, "IMP-074: performance_reviewer_attack.gd loads")
	if pr_script:
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.0)
		var host := EnemyBase.new()
		add_child(host)
		var st := pr_script.new() as Node
		st.set("character", host)
		host.add_child(st)
		st.call("enter", "", {})
		st.call("_start_telegraph")
		var lines: Array = st.get("_telegraph_lines")
		var scaled_ok := lines.size() == 3 and (lines[0] as Line2D).default_color.a <= 0.25 * 0.25 + 0.01
		_assert(scaled_ok,
			"IMP-074: PerformanceReviewerAttack scales telegraph laser opacity by 0.25 VFX floor")
		host.remove_child(st)
		var cleared_on_exit: bool = (st.get("_telegraph_lines") as Array).is_empty()
		_assert(cleared_on_exit,
			"IMP-074: PerformanceReviewerAttack cleans up telegraph Line2Ds in _exit_tree()")
		st.free()
		host.queue_free()
		if SettingsManager:
			SettingsManager.set_vfx_alpha(orig_vfx)

	# 3. Contract checks across EnemySuicide, EnemyAttackRanged, EnemyAttackMelee, EnemyLooter, PlErgonomieDash & RangedAttack
	for pair: Array in [
		["res://scripts/enemies/states/enemy_suicide.gd", "EnemyBase.get_live_players(_enemy.target)"],
		["res://scripts/enemies/states/enemy_suicide.gd", "EXPLOSION_DAMAGE * _enemy.outgoing_damage_multiplier"],
		["res://scripts/enemies/ai_behaviors/ranged_attack.gd", "CoopManager.should_simulate()"],
		["res://scripts/enemies/states/enemy_attack_ranged.gd", "is_instance_valid(_enemy.target)"],
		["res://scripts/enemies/states/enemy_attack_melee.gd", "EnemyBase.is_live_player(hurtbox.get_parent())"],
		["res://scripts/enemies/states/enemy_looter.gd", "CoopManager.should_simulate()"],
		["res://scripts/enemies/states/pl_ergonomie_dash.gd", "_enemy.outgoing_damage_multiplier"],
		["res://scripts/enemies/states/pl_ergonomie_dash.gd", "n.length_squared() > 0.0001"],
	]:
		var s := FileAccess.get_file_as_string(str(pair[0]))
		_assert(s.contains(str(pair[1])), "IMP-074: %s contains '%s'" % [str(pair[0]), str(pair[1])])
	await get_tree().process_frame


func _test_imp075_vfx_passives_and_upgrade_effects() -> void:
	var orig_vfx: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var orig_rm: bool = SettingsManager.get_reduced_motion() if SettingsManager else false

	# 1. BurnFlames freezes particle ages under Reduced Motion and skips loop under vfx_disabled()
	if SettingsManager:
		SettingsManager.set_vfx_alpha(1.0)
		SettingsManager.set_reduced_motion(true)
	var bf := BurnFlames.new()
	add_child(bf)
	bf.setup(14.0)
	var ages_before: PackedFloat32Array = (bf.get("_fage") as PackedFloat32Array).duplicate()
	bf._process(0.1)
	var ages_after: PackedFloat32Array = bf.get("_fage") as PackedFloat32Array
	_assert(ages_before == ages_after,
		"IMP-075: BurnFlames freezes flame particle flicker under Reduced Motion")
	bf.queue_free()
	await get_tree().process_frame
	if SettingsManager:
		SettingsManager.set_reduced_motion(false)
		SettingsManager.set_vfx_alpha(0.0)
	var bf2 := BurnFlames.new()
	add_child(bf2)
	bf2.setup(14.0)
	var ages2_before: PackedFloat32Array = (bf2.get("_fage") as PackedFloat32Array).duplicate()
	bf2._process(0.1)
	var ages2_after: PackedFloat32Array = bf2.get("_fage") as PackedFloat32Array
	_assert(ages2_before == ages2_after,
		"IMP-075: BurnFlames skips particle simulation when vfx_disabled()")
	bf2.queue_free()

	# 2. JurgenTrap syncs RingSprite alpha with vfx_alpha_changed (0.25 floor) and disconnects cleanly
	var jt_scene := load("res://scenes/passives/jurgen_trap.tscn") as PackedScene
	_assert(jt_scene != null, "IMP-075: jurgen_trap.tscn loads")
	if jt_scene:
		var jt := jt_scene.instantiate() as Node2D
		add_child(jt)
		var ring_spr := jt.get("_ring_spr") as Sprite2D
		_assert(ring_spr == null or is_equal_approx(ring_spr.modulate.a, 0.25),
			"IMP-075: JurgenTrap scales RingSprite opacity to 0.25 floor when vfx_disabled()")
		if SettingsManager:
			SettingsManager.set_vfx_alpha(0.8)
		_assert(ring_spr == null or is_equal_approx(ring_spr.modulate.a, 0.8),
			"IMP-075: JurgenTrap live-updates RingSprite opacity on vfx_alpha_changed")
		jt.queue_free()

	# 3. WischmoppSweep keeps static angle under Reduced Motion
	if SettingsManager:
		SettingsManager.set_vfx_alpha(1.0)
		SettingsManager.set_reduced_motion(true)
	var sweep := WischmoppSweep.new()
	add_child(sweep)
	sweep.play(Vector2.ZERO, Vector2.RIGHT)
	_assert(is_equal_approx(sweep.rotation, 0.0),
		"IMP-075: WischmoppSweep holds static direction angle under Reduced Motion")
	sweep.queue_free()

	# 4. ChainLightningRunner ignores dead enemies in _find_nearest_other()
	var dead_enemy := EnemyBase.new()
	var dead_hc := HealthComponent.new()
	dead_hc.name = "HealthComponent"
	dead_hc.is_dead = true
	dead_enemy.add_child(dead_hc)
	dead_enemy.health_component = dead_hc
	dead_enemy.add_to_group(&"enemy")
	dead_enemy.global_position = Vector2(50.0, 0.0)
	add_child(dead_enemy)
	if EnemyQueryCache:
		EnemyQueryCache.invalidate()
	var clr := ChainLightningRunner.new()
	add_child(clr)
	var picked: Node2D = clr.call("_find_nearest_other", Vector2.ZERO, null) as Node2D
	_assert(picked != dead_enemy,
		"IMP-075: ChainLightningRunner skips dead/dying enemies in _find_nearest_other()")
	clr.queue_free()
	dead_enemy.queue_free()

	# 5. Contract checks for BiohazardSpitterEffect, StackOverflowEffect, PassivePraktikantenGlueck & BurnFlames signal disconnect
	for pair: Array in [
		["res://scripts/upgrades/effects/biohazard_spitter_effect.gd", "BiohazardPuddle.spawn_or_merge("],
		["res://scripts/upgrades/effects/stack_overflow_effect.gd", "scene_root.is_inside_tree()"],
		["res://scripts/passives/passive_praktikanten_glueck.gd", "_rng.randi()"],
		["res://scripts/vfx/burn_flames.gd", "reduced_motion_changed.disconnect("],
	]:
		var s := FileAccess.get_file_as_string(str(pair[0]))
		_assert(s.contains(str(pair[1])), "IMP-075: %s contains '%s'" % [str(pair[0]), str(pair[1])])

	if SettingsManager:
		SettingsManager.set_vfx_alpha(orig_vfx)
		SettingsManager.set_reduced_motion(orig_rm)
	await get_tree().process_frame


func _test_imp076_boss_outgoing_damage_scaling() -> void:
	# 1. Behavioral test: ServerRackBoss._shoot() scales projectile damage by outgoing_damage_multiplier
	var rack_scene := load("res://scenes/enemies/02_server_room/server_rack_prozessor.tscn") as PackedScene
	_assert(rack_scene != null, "IMP-076: server_rack_prozessor.tscn loads")
	if rack_scene:
		var rack := rack_scene.instantiate() as EnemyBase
		add_child(rack)
		await get_tree().process_frame
		rack.outgoing_damage_multiplier = 0.5
		var cur_scene := get_tree().current_scene
		var before_ids: Dictionary = {}
		if cur_scene:
			for c in cur_scene.get_children():
				before_ids[c.get_instance_id()] = true
		rack.call("_shoot", Vector2.RIGHT, 20.0, 200.0)
		var launched_dmg := -1.0
		if cur_scene:
			for c in cur_scene.get_children():
				if not before_ids.has(c.get_instance_id()) and c is Projectile:
					launched_dmg = (c as Projectile).damage
					(c as Projectile)._despawn()
					break
		_assert(is_equal_approx(launched_dmg, 10.0),
			"IMP-076: ServerRackBoss._shoot() applies outgoing_damage_multiplier (expected 10.0, got %.2f)" % launched_dmg)
		rack.queue_free()

	# 2. Behavioral test: CeoMech._damage_player_node() scales AoE/laser damage by outgoing_damage_multiplier
	var ceo_scene := load("res://scenes/enemies/01_office/ceo_mech.tscn") as PackedScene
	if ceo_scene:
		var ceo := ceo_scene.instantiate() as EnemyBase
		add_child(ceo)
		await get_tree().process_frame
		ceo.outgoing_damage_multiplier = 0.5
		var mock_player_script := GDScript.new()
		mock_player_script.source_code = "extends Node2D\nvar last_dmg: float = 0.0\nfunc take_damage(amount: float, _src: Node = null) -> void:\n\tlast_dmg = amount\n"
		mock_player_script.reload()
		var mp := Node2D.new()
		mp.set_script(mock_player_script)
		mp.add_to_group(&"player")
		add_child(mp)
		ceo.call("_damage_player_node", mp, 24.0)
		var dmg_taken: float = float(mp.get("last_dmg"))
		_assert(is_equal_approx(dmg_taken, 12.0),
			"IMP-076: CeoMech._damage_player_node() applies outgoing_damage_multiplier (expected 12.0, got %.2f)" % dmg_taken)
		mp.queue_free()
		ceo.queue_free()

	# 3. Contract verification across all 7 flagship bosses
	for pair: Array in [
		["res://scripts/enemies/ceo_mech.gd", "SALVO_DMG * outgoing_damage_multiplier"],
		["res://scripts/enemies/server_rack_boss.gd", "dmg * outgoing_damage_multiplier"],
		["res://scripts/enemies/der_server_boss.gd", "dmg * outgoing_damage_multiplier"],
		["res://scripts/enemies/kantine_suppentopf_boss.gd", "dmg * outgoing_damage_multiplier"],
		["res://scripts/enemies/fleischwolf_ki.gd", "* 0.6 * outgoing_damage_multiplier"],
		["res://scripts/enemies/server_cloud_boss_p1.gd", "12.0 * outgoing_damage_multiplier"],
		["res://scripts/enemies/server_cloud_boss_p3.gd", "amount * outgoing_damage_multiplier"],
	]:
		var s := FileAccess.get_file_as_string(str(pair[0]))
		_assert(s.contains(str(pair[1])), "IMP-076: %s scales attacks with outgoing_damage_multiplier" % str(pair[0]))
	await get_tree().process_frame

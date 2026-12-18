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

	func take_damage(amount: float, source: Node = null, is_dot: bool = false) -> void:
		hits.append({"amount": amount, "source": source, "is_dot": is_dot})


class _DummyEnemy extends Node2D:
	var move_speed_multiplier: float = 1.0


func _ready() -> void:
	await get_tree().process_frame
	await _test_imp002_hazard_masks_stacking_and_damage_paths()
	await _test_imp003_death_attribution_and_bug_reporter()
	await _test_imp004_wrap_shift_overlays_slip_and_void_chasm()
	await _test_imp005_safe_boss_spawns_and_teleports()
	await _test_imp006_combat_upgrades_stealth_silence_and_bosses()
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





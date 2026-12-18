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

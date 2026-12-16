extends Node2D

## Regression & Feature Suite:
## 1) 404 Not Found / ScreenShakeSystem.freeze_frame() must NEVER set Engine.time_scale = 0.0
##    or trigger CharacterBody2D NaN position / Godot 4.8 DynamicBVH pickup breakage.
## 2) MagnetArea inherits pre-existing stats.magnet_multiplier + 10Hz proximity sweep fallback.
## 3) MagnetPickup (ported from 3D MMC): 1% drop chance (halved from 2%), clean sprite, pulls ALL pickups across
##    the arena (including WrapWorldController maps) into the collector.

const _PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const _ENEMY_SCENE := preload("res://scenes/enemies/01_office/cubicle_drone.tscn")
const _XP_GEM_SCENE := preload("res://scenes/pickups/xp_gem.tscn")
const _COIN_SCENE := preload("res://scenes/pickups/meatcoin_pickup.tscn")
const _REDACTED_SCENE := preload("res://scenes/pickups/redacted_file.tscn")
const _ARENA_SCENE := preload("res://scenes/arenas/arena_main.tscn")

var _passed: int = 0
var _failed: int = 0


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: ", msg)
	else:
		_failed += 1
		printerr("  FAIL: ", msg)


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== test_pickup_stability_and_magnet ===")
	var orig_reduced := SettingsManager.get_reduced_motion() if SettingsManager else false
	var orig_coins: int = MetaProgression.meat_coins if MetaProgression else 0
	if SettingsManager:
		SettingsManager.set_reduced_motion(false)

	await _test_freeze_frame_no_nan_and_motion_mode()
	await _test_level23_pickups_after_404_freezes()
	await _test_magnet_area_meta_sync_and_sweep()
	await _test_magnet_pickup_spec_and_arena_vacuum()
	await _test_magnet_pickup_wrap_arena_integration()
	await _test_drop_wiring_and_texture()

	Engine.time_scale = 1.0
	if SettingsManager:
		SettingsManager.set_reduced_motion(orig_reduced)
	if MetaProgression:
		MetaProgression.meat_coins = orig_coins
		MetaProgression.save_progression()
	XPGem.clear_pool()
	MeatcoinPickup.clear_pool()

	print("=== RESULTS: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _wait_physics(frames: int) -> void:
	for _i in frames:
		await get_tree().physics_frame


func _test_freeze_frame_no_nan_and_motion_mode() -> void:
	print("-- 1) freeze_frame never hits time_scale=0.0 or NaN --")
	var host := Node2D.new()
	add_child(host)

	# Wall to slide against
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var wcol := CollisionShape2D.new()
	var wrect := RectangleShape2D.new()
	wrect.size = Vector2(32, 240)
	wcol.shape = wrect
	wall.add_child(wcol)
	wall.global_position = Vector2(540, 500)
	host.add_child(wall)

	var player := _PLAYER_SCENE.instantiate() as CharacterController
	player.global_position = Vector2(500, 474)
	host.add_child(player)

	var enemy := _ENEMY_SCENE.instantiate() as EnemyBase
	enemy.global_position = Vector2(500, 500)
	host.add_child(enemy)

	await _wait_physics(3)

	_ok(player.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,
		"CharacterController uses MOTION_MODE_FLOATING (top-down)")
	_ok(enemy.motion_mode == CharacterBody2D.MOTION_MODE_FLOATING,
		"EnemyBase uses MOTION_MODE_FLOATING (top-down)")

	# Trigger ScreenShakeSystem.freeze_frame(50) exactly like 404 Not Found Jackpot!
	ScreenShakeSystem.freeze_frame(50)
	_ok(Engine.time_scale >= ScreenShakeSystem.MIN_FREEZE_TIME_SCALE and Engine.time_scale > 0.0,
		"freeze_frame keeps Engine.time_scale strictly positive (got %.4f)" % Engine.time_scale)

	# Push player straight into enemy & wall during freeze window
	for _i in 6:
		player.velocity = Vector2(140, 120)
		player.move_and_slide()
		enemy.velocity = Vector2(0, 0)
		enemy.move_and_slide()
		await get_tree().physics_frame

	_ok(is_finite(player.global_position.x) and is_finite(player.global_position.y),
		"Player position remains finite after freeze_frame + collision: %s" % player.global_position)
	_ok(is_finite(enemy.global_position.x) and is_finite(enemy.global_position.y),
		"Enemy position remains finite after freeze_frame + collision: %s" % enemy.global_position)
	var rv := player.get_real_velocity()
	_ok(is_finite(rv.x) and is_finite(rv.y),
		"Player real_velocity remains finite during freeze_frame: %s" % rv)

	# Wait > 80ms real time for ScreenShakeSystem to restore time_scale to 1.0
	var start_ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_ms < 100:
		await get_tree().process_frame
	_ok(is_equal_approx(Engine.time_scale, 1.0),
		"Engine.time_scale cleanly restored to 1.0 after freeze_frame (got %.3f)" % Engine.time_scale)

	host.queue_free()
	await _wait_physics(2)


func _test_level23_pickups_after_404_freezes() -> void:
	print("-- 2) Level 23+ drops stay collectible after repeated 404 Not Found freeze_frames --")
	var host := Node2D.new()
	add_child(host)

	var player := _PLAYER_SCENE.instantiate() as CharacterController
	player.global_position = Vector2(600, 600)
	host.add_child(player)
	ArenaBootstrap.setup_magnet(player)

	var xp_mgr := ArenaBootstrap.setup_xp_manager(host)
	xp_mgr.current_level = 23
	xp_mgr._recalc_xp_needed()
	xp_mgr.current_xp = xp_mgr.xp_to_next_level - 10

	var enemy := _ENEMY_SCENE.instantiate() as EnemyBase
	enemy.global_position = Vector2(600, 626)
	host.add_child(enemy)

	await _wait_physics(3)

	# Damage player to 80/100 HP (exact screenshot state!)
	player.health_component.current_hp = 80.0
	player.stats.current_hp = 80.0

	# Trigger 3 back-to-back 404 Not Found freeze_frames while colliding
	for _burst in 3:
		ScreenShakeSystem.freeze_frame(50)
		for _f in 3:
			player.velocity = Vector2(40, 90)
			player.move_and_slide()
			await get_tree().physics_frame
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 70:
			await get_tree().process_frame

	_ok(is_finite(player.global_position.x) and is_finite(player.global_position.y),
		"Player stays finite across 3x 404 freeze_frames")

	# Remove enemy before exact 80->100 HP heal assertion (avoid contact damage during collect)
	enemy.queue_free()
	await _wait_physics(2)
	player.health_component.current_hp = 80.0
	player.stats.current_hp = 80.0

	# Track Scrap + Meatcoins + XP + HP
	var scrap_gained: Array[int] = [0]
	var scrap_cb := func(amount: int) -> void: scrap_gained[0] += amount
	EventBus.scrap_gained.connect(scrap_cb)
	var coins_before := MetaProgression.meat_coins

	# Spawn XPGem (HUGE = 19 XP), HealthPickup (+20 HP), MeatcoinPickup (+1), RedactedFile (+5 scrap)
	var ppos := player.global_position
	var gem := XPGem.acquire(XPGem.GemSize.HUGE, _XP_GEM_SCENE)
	gem.global_position = ppos + Vector2(35, 0)
	host.add_child(gem)

	var hp := HealthPickup.new()
	hp.global_position = ppos + Vector2(-35, 0)
	host.add_child(hp)

	var coin := MeatcoinPickup.acquire(_COIN_SCENE)
	coin.global_position = ppos + Vector2(0, -35)
	host.add_child(coin)

	var rf := _REDACTED_SCENE.instantiate() as RedactedFile
	rf.global_position = ppos + Vector2(0, 35)
	host.add_child(rf)

	await _wait_physics(30)

	EventBus.scrap_gained.disconnect(scrap_cb)

	_ok(xp_mgr.current_level >= 24,
		"XPGem collected at Level 23 after 404 freezes (level=%d)" % xp_mgr.current_level)
	_ok(player.health_component.current_hp >= 99.0,
		"HealthPickup collected and healed player 80->%.1f" % player.health_component.current_hp)
	_ok(MetaProgression.meat_coins == coins_before + 1,
		"MeatcoinPickup collected (+1 coin)")
	_ok(scrap_gained[0] == RedactedFile.SCRAP_VALUE,
		"RedactedFile collected (+%d scrap)" % scrap_gained[0])

	MetaProgression.meat_coins = coins_before
	host.queue_free()
	await _wait_physics(2)


func _test_magnet_area_meta_sync_and_sweep() -> void:
	print("-- 3) MagnetArea inherits stats.magnet_multiplier & proximity sweep --")
	var host := Node2D.new()
	add_child(host)

	var player := _PLAYER_SCENE.instantiate() as CharacterController
	player.global_position = Vector2(900, 900)
	host.add_child(player)
	# Replicate Biom 1 order: apply meta bonus BEFORE setup_magnet()
	player.stats.magnet_multiplier = 1.5
	ArenaBootstrap.setup_magnet(player)

	await _wait_physics(2)

	var magnet: MagnetArea = null
	for child in player.get_children():
		if child is MagnetArea:
			magnet = child as MagnetArea
			break
	_ok(magnet != null, "MagnetArea attached to player")
	_ok(magnet != null and is_equal_approx(magnet.magnet_radius, 150.0),
		"MagnetArea inherited 1.5x stats.magnet_multiplier on _ready (got %.1f)" % (magnet.magnet_radius if magnet else 0.0))

	# Place XPGem at 135px (outside 100px base, inside 150px boosted radius)
	var xp_before := 0
	var xp_got: Array[int] = [0]
	var xp_cb := func(val: int) -> void: xp_got[0] += val
	EventBus.xp_gem_collected.connect(xp_cb)

	var gem := XPGem.acquire(XPGem.GemSize.MEDIUM, _XP_GEM_SCENE)
	gem.global_position = player.global_position + Vector2(120, 0)  # +max 30px spread -> <=150px
	host.add_child(gem)

	await _wait_physics(45)
	EventBus.xp_gem_collected.disconnect(xp_cb)

	_ok(xp_got[0] > xp_before, "Boosted MagnetArea (150px) pulled and collected gem (xp=%d)" % xp_got[0])

	host.queue_free()
	await _wait_physics(2)


func _test_magnet_pickup_spec_and_arena_vacuum() -> void:
	print("-- 4) MagnetPickup pulls ALL arena pickups across entire map --")
	var host := Node2D.new()
	add_child(host)

	var player := _PLAYER_SCENE.instantiate() as CharacterController
	player.global_position = Vector2(1200, 1200)
	host.add_child(player)
	ArenaBootstrap.setup_magnet(player)
	await _wait_physics(2)

	player.health_component.current_hp = 60.0
	player.stats.current_hp = 60.0

	var xp_total: Array[int] = [0]
	var xp_cb := func(v: int) -> void: xp_total[0] += v
	EventBus.xp_gem_collected.connect(xp_cb)
	var scrap_total: Array[int] = [0]
	var scrap_cb := func(v: int) -> void: scrap_total[0] += v
	EventBus.scrap_gained.connect(scrap_cb)
	var coins_before := MetaProgression.meat_coins

	# Spawn pickups FAR outside passive MagnetArea (450..700px away in all 4 directions)
	var g1 := XPGem.acquire(XPGem.GemSize.SMALL, _XP_GEM_SCENE)
	g1.global_position = player.global_position + Vector2(520, 0)
	host.add_child(g1)

	var g2 := XPGem.acquire(XPGem.GemSize.HUGE, _XP_GEM_SCENE)
	g2.global_position = player.global_position + Vector2(-600, 120)
	host.add_child(g2)

	var hp := HealthPickup.new()
	hp.global_position = player.global_position + Vector2(0, -480)
	host.add_child(hp)

	var coin := MeatcoinPickup.acquire(_COIN_SCENE)
	coin.global_position = player.global_position + Vector2(0, 500)
	host.add_child(coin)

	var rf := _REDACTED_SCENE.instantiate() as RedactedFile
	rf.global_position = player.global_position + Vector2(420, -420)
	host.add_child(rf)

	await _wait_physics(10)
	_ok(not g1._being_magnetized and not g2._being_magnetized and not hp._being_magnetized and not coin._being_magnetized and not rf._being_magnetized,
		"Distant pickups (480..600px) stay unmagnetized before MagnetPickup")

	# Spawn MagnetPickup on player
	var mag_drop := MagnetPickup.new()
	mag_drop.global_position = player.global_position + Vector2(10, 0)
	host.add_child(mag_drop)

	_ok(mag_drop.is_in_group("pickup") and mag_drop.is_in_group("magnet_pickup"),
		"MagnetPickup belongs to pickup and magnet_pickup groups")
	_ok(mag_drop.get_display_name() == "Magnet",
		"MagnetPickup exposes HoverName display name 'Magnet'")
	_ok(mag_drop.collision_layer == (1 << 7) and mag_drop.collision_mask == 2,
		"MagnetPickup uses Layer 8 (pickup) and Mask 2 (player)")

	# Wait for MagnetPickup collect + distant pickups to fly ~600px at >=400px/s (~1.5s -> 120 physics ticks)
	await _wait_physics(15)
	_ok(g1._being_magnetized or g1._being_collected or g1._pooled,
		"MagnetPickup magnetized distant SMALL XPGem (520px)")
	_ok(g2._being_magnetized or g2._being_collected or g2._pooled,
		"MagnetPickup magnetized distant HUGE XPGem (600px)")
	_ok(not is_instance_valid(hp) or hp._being_magnetized or hp._being_collected,
		"MagnetPickup magnetized distant HealthPickup (480px)")
	_ok(coin._being_magnetized or coin._being_collected or coin._pooled,
		"MagnetPickup magnetized distant MeatcoinPickup (500px)")
	_ok(not is_instance_valid(rf) or rf._being_magnetized or rf._being_collected,
		"MagnetPickup magnetized distant RedactedFile (594px)")

	await _wait_physics(110)

	EventBus.xp_gem_collected.disconnect(xp_cb)
	EventBus.scrap_gained.disconnect(scrap_cb)

	_ok(not is_instance_valid(mag_drop), "MagnetPickup freed cleanly after collect")
	_ok(xp_total[0] == 21, "All vacuumed XPGems collected (2 + 19 = %d XP)" % xp_total[0])
	_ok(player.health_component.current_hp >= 79.0,
		"Vacuumed HealthPickup healed player 60->%.1f" % player.health_component.current_hp)
	_ok(MetaProgression.meat_coins == coins_before + 1,
		"Vacuumed MeatcoinPickup credited (+1 coin)")
	_ok(scrap_total[0] == RedactedFile.SCRAP_VALUE,
		"Vacuumed RedactedFile credited (+%d scrap)" % scrap_total[0])

	MetaProgression.meat_coins = coins_before
	host.queue_free()
	await _wait_physics(2)


func _test_magnet_pickup_wrap_arena_integration() -> void:
	print("-- 5) MagnetPickup across Biom 1 wrap-around seam --")
	var saved_runs := MetaProgression.runs_completed if MetaProgression else 1
	if MetaProgression and MetaProgression.runs_completed == 0:
		MetaProgression.runs_completed = 1
	var arena := _ARENA_SCENE.instantiate()
	add_child(arena)
	await _wait_physics(6)

	var p := arena.get("player") as CharacterBody2D
	var room := arena.get("room") as Node2D
	_ok(is_instance_valid(p) and is_instance_valid(room), "ArenaMain Biom 1 loaded cleanly")
	if not is_instance_valid(p) or not is_instance_valid(room):
		arena.queue_free()
		return

	var xp_got: Array[int] = [0]
	var xp_cb := func(v: int) -> void: xp_got[0] += v
	EventBus.xp_gem_collected.connect(xp_cb)

	# Place player near x=200 and place gem across the x=0/3072 seam at x=2900 (~372px wrapped distance!)
	p.global_position = Vector2(200.0, 1536.0)
	var far_gem := XPGem.acquire(XPGem.GemSize.LARGE, _XP_GEM_SCENE)
	far_gem.global_position = Vector2(2900.0, 1536.0)
	room.add_child(far_gem)

	await _wait_physics(4)
	# WrapWorldController wraps far_gem from x=2900 -> x=-172 (within 372px of player at x=200!)
	var wrapped_dist := far_gem.global_position.distance_to(p.global_position)
	_ok(wrapped_dist < 450.0,
		"WrapWorldController wrapped seam-opposite gem into shortest window (dist=%.1f)" % wrapped_dist)

	var mag := MagnetPickup.new()
	mag.global_position = p.global_position + Vector2(5.0, 0.0)
	room.add_child(mag)

	await _wait_physics(80)
	EventBus.xp_gem_collected.disconnect(xp_cb)

	_ok(xp_got[0] >= 13,
		"MagnetPickup pulled and collected wrap-seam XPGem (xp=%d)" % xp_got[0])

	arena.queue_free()
	if MetaProgression:
		MetaProgression.runs_completed = saved_runs
	await _wait_physics(3)


func _test_drop_wiring_and_texture() -> void:
	print("-- 6) Drop chance, wiring & clean transparent magnet_pickup.png --")
	_ok(is_equal_approx(MagnetPickup.DROP_CHANCE, 0.01),
		"MagnetPickup.DROP_CHANCE == 0.01 (1% flat, reduced 50% from 2%)")

	# Verify magnet_pickup.png interior has transparent alpha (no green chroma-key plug)
	var tex := load("res://assets/pickups/magnet_pickup.png") as Texture2D
	_ok(tex != null, "magnet_pickup.png loads as Texture2D")
	if tex != null:
		var img := tex.get_image()
		var center_col := img.get_pixel(img.get_width() / 2, img.get_height() / 2)
		_ok(center_col.a < 0.05,
			"magnet_pickup.png horseshoe interior is cleanly transparent (alpha=%.2f)" % center_col.a)

	# Verify try_drop spawns approximately ~1% over 4000 trials (expected ~40)
	var sink := Node2D.new()
	add_child(sink)
	for _i in 4000:
		MagnetPickup.try_drop(sink, Vector2.ZERO)
	await get_tree().process_frame
	var count := sink.get_child_count()
	_ok(count >= 15 and count <= 75,
		"MagnetPickup.try_drop 1%% rate sane over 4000 trials (dropped=%d)" % count)
	sink.queue_free()

	# Contract check: all 3 MMC enemy death drop sites call MagnetPickup.try_drop
	for rel_path: String in [
		"res://scripts/enemies/enemy_base.gd",
		"res://scripts/enemies/pl_schrott_raeuber.gd",
		"res://scripts/enemies/states/enemy_suicide.gd",
	]:
		var src := FileAccess.get_file_as_string(rel_path)
		_ok(src.contains("MagnetPickup.try_drop"),
			"%s calls MagnetPickup.try_drop()" % rel_path.get_file())

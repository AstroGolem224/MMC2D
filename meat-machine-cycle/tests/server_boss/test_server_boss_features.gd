extends RefCounted
## Server-Room Boss-Features (2026-06-06): Verbund-Aura DR, Revive-Schild, Kühlfluid-Zone.
## Reine Logik wird behavioral getestet (load().new()); autoload/scene-abhängiger Code
## (EnemyBase._on_hit_received, Zone-Overlap) statisch über Source-Contains — Headless-Boot
## hängt sonst bei DamageNumber/EventBus/Physik (siehe reference_mmc_headless_tests).

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


class _DummyBoss extends Node2D:
	var aura_damage_multiplier: float = 1.0


class _DummyPlayer extends Node2D:
	var stats = load("res://scripts/characters/character_stats.gd").new()


func run() -> Dictionary:
	_test_aura_damage_multiplier_formula()
	_test_aura_dr_coordination()
	_test_aura_wired_into_arena()
	_test_revive_handler_hook()
	_test_revive_wired()
	_test_cooling_zone_slow()
	_test_cooling_zone_wired()
	_test_krypto_zone_slow()
	_test_cryo_zone_slow()
	_test_kantine_pfuetze_slow()
	_test_kantine_pfuetze_detects_player_layer()
	_test_gym_perf_buff()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_cryo_zone_slow() -> void:
	var script: GDScript = load("res://scripts/enemies/cryo_hazard_zone.gd")
	if script == null: _ok(false, "cryo_hazard_zone.gd lädt nicht"); return
	var zone = script.new()
	var p := _DummyPlayer.new(); p.add_to_group("player")
	var base: float = p.stats.move_speed
	zone._on_body_entered(p)
	_ok(is_equal_approx(p.stats.move_speed, base * 0.65), "Cryo-Slow ×0.65 (war %f)" % p.stats.move_speed)
	zone._on_body_exited(p)
	_ok(is_equal_approx(p.stats.move_speed, base), "Cryo-Restore (war %f)" % p.stats.move_speed)
	p.free(); zone.free()


func _test_kantine_pfuetze_slow() -> void:
	var script: GDScript = load("res://scripts/enemies/kantine_pfuetze.gd")
	if script == null: _ok(false, "kantine_pfuetze.gd lädt nicht"); return
	var zone = script.new()
	var p := _DummyPlayer.new(); p.add_to_group("player")
	var base: float = p.stats.move_speed
	zone._on_body_entered(p)
	_ok(is_equal_approx(p.stats.move_speed, base * 0.6), "Pfütze-Slow ×0.6 (war %f)" % p.stats.move_speed)
	zone._on_body_exited(p)
	_ok(is_equal_approx(p.stats.move_speed, base), "Pfütze-Restore (war %f)" % p.stats.move_speed)
	p.free(); zone.free()


# ── Regression: kantine_pfuetze muss den Player (CharacterBody2D auf collision_layer=2)
#    erkennen. mask=1 trifft ihn nie (1 & 2 == 0) → body_entered feuert nie, Zone "tut nichts".
#    Der _on_body_entered-Test oben umgeht die Physik-Maske und faengt das NICHT. ──
func _test_kantine_pfuetze_detects_player_layer() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/kantine_pfuetze.gd")
	_ok(src.contains("collision_mask = 2"),
		"kantine_pfuetze.gd setzt collision_mask nicht auf 2 (Player-Body-Layer)")
	_ok(not src.contains("collision_mask = 1"),
		"kantine_pfuetze.gd nutzt noch collision_mask = 1 (Player wird nie erkannt)")
	var tscn := FileAccess.get_file_as_string("res://scenes/enemies/04_cafeteria/kantine_pfuetze.tscn")
	_ok(tscn.contains("collision_mask = 2"),
		"kantine_pfuetze.tscn hat collision_mask != 2 (Player wird nicht erkannt)")


func _test_gym_perf_buff() -> void:
	var script: GDScript = load("res://scripts/enemies/gym_perf_zone.gd")
	if script == null: _ok(false, "gym_perf_zone.gd lädt nicht"); return
	var zone = script.new()
	var p := _DummyPlayer.new(); p.add_to_group("player")
	var base: float = p.stats.move_speed
	zone._apply_buff(p, true)
	_ok(is_equal_approx(p.stats.move_speed, base * 1.4), "Gym-Buff ×1.4 (war %f)" % p.stats.move_speed)
	zone._apply_buff(p, false)
	_ok(is_equal_approx(p.stats.move_speed, base), "Gym-Buff-Ende (war %f)" % p.stats.move_speed)
	p.free(); zone.free()


# ── Bugfix: cl_krypto_miner-Zone verlangsamt Spieler via stats.move_speed (nicht das
#    nicht-existente move_speed_multiplier) ──
func _test_krypto_zone_slow() -> void:
	var script: GDScript = load("res://scripts/enemies/cl_krypto_miner_zone.gd")
	if script == null:
		_ok(false, "cl_krypto_miner_zone.gd fehlt / lädt nicht")
		return
	var zone = script.new()
	var player := _DummyPlayer.new()
	player.add_to_group("player")
	var base_speed: float = player.stats.move_speed
	zone._on_body_entered(player)
	_ok(is_equal_approx(player.stats.move_speed, base_speed * 0.4),
		"Krypto-Zone-Eintritt → Speed ×0.4 erwartet (war %f / base %f)" % [player.stats.move_speed, base_speed])
	zone._release_player()
	_ok(is_equal_approx(player.stats.move_speed, base_speed),
		"Krypto-Zone-Release → Speed zurück auf base (war %f)" % player.stats.move_speed)
	player.free()
	zone.free()


# ── Stufe 6: Kühlfluid-Zone verlangsamt den Spieler um 35% ──
func _test_cooling_zone_slow() -> void:
	var script: GDScript = load("res://scripts/weapons/cooling_fluid_zone.gd")
	if script == null:
		_ok(false, "cooling_fluid_zone.gd fehlt / lädt nicht")
		return
	var zone = script.new()
	var player := _DummyPlayer.new()
	player.add_to_group("player")
	var base_speed: float = player.stats.move_speed
	zone._on_body_entered(player)
	_ok(is_equal_approx(player.stats.move_speed, base_speed * 0.65),
		"Zone-Eintritt → Speed ×0.65 erwartet (war %f / base %f)" % [player.stats.move_speed, base_speed])
	zone._on_body_exited(player)
	_ok(is_equal_approx(player.stats.move_speed, base_speed),
		"Zone-Austritt → Speed zurück auf base (war %f)" % player.stats.move_speed)
	player.free()
	zone.free()


func _test_cooling_zone_wired() -> void:
	var boss := FileAccess.get_file_as_string("res://scripts/enemies/server_rack_boss.gd")
	_ok(boss.contains("CoolingFluidZone") and boss.contains("KUEHLSYSTEM"),
		"ServerRackBoss spawnt keine CoolingFluidZone im KUEHLSYSTEM-Zweig")


# ── Stufe 5: HealthComponent.revive_handler fängt Tod ab ──
func _test_revive_handler_hook() -> void:
	var hc = load("res://scripts/components/health_component.gd").new()
	hc.max_hp = 100.0
	hc.current_hp = 100.0
	var died := [false]
	hc.died.connect(func() -> void: died[0] = true)
	var charges := [1]
	hc.revive_handler = func() -> bool:
		if charges[0] > 0:
			charges[0] -= 1
			hc.heal(hc.max_hp * 0.2)
			return true
		return false
	hc.take_damage(200.0)
	_ok(not died[0], "Revive-Handler true → died darf nicht feuern")
	_ok(is_equal_approx(hc.current_hp, 20.0), "Revive → current_hp 20 erwartet (war %f)" % hc.current_hp)
	_ok(not hc.is_dead, "is_dead darf nach Revive nicht true sein")
	hc.take_damage(200.0)
	_ok(died[0], "zweiter tödlicher Schaden ohne Charge → died muss feuern")
	_ok(hc.is_dead, "is_dead muss nach zweitem Tod true sein")
	if hc is Node: (hc as Node).free()


# ── Stufe 5: Revive-Logik verdrahtet ──
func _test_revive_wired() -> void:
	var boss := FileAccess.get_file_as_string("res://scripts/enemies/server_rack_boss.gd")
	_ok(boss.contains("has_revive_shield") and boss.contains("func _try_revive"),
		"ServerRackBoss hat has_revive_shield/_try_revive nicht")
	_ok(boss.contains("health_component.revive_handler = _try_revive"),
		"ServerRackBoss setzt revive_handler nicht")
	_ok(boss.contains("boss_server_reboot"),
		"Reboot-Sequenz spielt boss_server_reboot nicht")
	var arena := FileAccess.get_file_as_string("res://scripts/rooms/server_room_main.gd")
	_ok(arena.contains("var revive_idx: int = randi()") and arena.contains("has_revive_shield = has_revive"),
		"server_room_main würfelt keinen Revive-Schild beim Spawn")


# ── Stufe 4: BossLinkAura in server_room_main verdrahtet ──
func _test_aura_wired_into_arena() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/rooms/server_room_main.gd")
	_ok(src.contains("BossLinkAura.new()") and src.contains(".setup(_rack_refs)"),
		"server_room_main erzeugt/setupt BossLinkAura nicht beim Triplex-Spawn")
	_ok(src.contains("_aura.notify_death()"),
		"server_room_main meldet Boss-Tod nicht an die Aura (notify_death)")


# ── Stufe 4: BossLinkAura koordiniert DR (≥2 lebend → 0.85, sonst 1.0) ──
func _test_aura_dr_coordination() -> void:
	var script: GDScript = load("res://scripts/rooms/boss_link_aura.gd")
	if script == null:
		_ok(false, "boss_link_aura.gd fehlt / lädt nicht")
		return
	var aura = script.new()
	var bosses: Array = []
	for i in 3:
		bosses.append(_DummyBoss.new())
	aura.setup(bosses)
	_ok(is_equal_approx(bosses[0].aura_damage_multiplier, 0.85), "3 lebend → DR 0.85 (war %f)" % bosses[0].aura_damage_multiplier)
	bosses[2].free()
	aura.notify_death()
	_ok(is_equal_approx(bosses[0].aura_damage_multiplier, 0.85), "2 lebend → DR noch 0.85 (war %f)" % bosses[0].aura_damage_multiplier)
	bosses[1].free()
	aura.notify_death()
	_ok(is_equal_approx(bosses[0].aura_damage_multiplier, 1.0), "1 lebend → DR 1.0 (war %f)" % bosses[0].aura_damage_multiplier)
	bosses[0].free()
	aura.free()


# ── Stufe 3: aura_damage_multiplier stackt mit incoming_damage_multiplier ──
func _test_aura_damage_multiplier_formula() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/enemy_base.gd")
	_ok(src.contains("var aura_damage_multiplier"),
		"aura_damage_multiplier Property in enemy_base.gd fehlt")
	## SWARM-BUG-05: special_damage_multiplier (Boss-Invuln/DR-Slot) steht jetzt
	## zwischen Status-Slot und Aura-Faktor in der Formel.
	_ok(src.contains("incoming_damage_multiplier * special_damage_multiplier * aura_damage_multiplier"),
		"Schadensformel stackt aura_damage_multiplier nicht hinter incoming/special_damage_multiplier")

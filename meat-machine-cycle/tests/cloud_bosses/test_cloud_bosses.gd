extends RefCounted
## Biom-09 Cloud-Bosse: VFX/Mechanik-Luecken (2026-06-14).
## Korruption P1 (Schadenspfuetze + Schutz-Sphaeren + I-Frame-Shader), Void P3
## (Schwarzes Loch + Squash&Stretch + Reality-Collapse-Nebel/Weiss-Kern + Slow-Fix),
## Der Server (Teleport-Fade + Daten-Flash).
##
## Reine Logik (corruption_puddle Slow/DoT) behavioral via load().new(); scene-/
## coroutine-/autoload-gebundener Boss-Code statisch ueber Source-Contains
## (Headless-Boot haengt sonst bei DamageNumber/EventBus/Physik, siehe
## reference_mmc_headless_tests).

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


class _DummyPlayer extends Node2D:
	var stats = load("res://scripts/characters/character_stats.gd").new()
	var dot_damage: float = 0.0
	var hits: int = 0
	var last_is_dot: bool = false
	func take_damage(amount: float, _source = null, is_dot: bool = false) -> void:
		dot_damage += amount
		hits += 1
		last_is_dot = is_dot


func run() -> Dictionary:
	_test_corruption_puddle_slow_and_dot()
	_test_corruption_puddle_uses_stats_move_speed()
	_test_corruption_puddle_detects_player_layer()
	_test_p1_corruption_bomb_spawns_puddle()
	_test_p1_puddle_cap()
	_test_p1_shield_gating()
	_test_shield_script()
	_test_shield_flash_shader()
	_test_p3_black_hole_pull()
	_test_p3_squash_stretch()
	_test_p3_reality_collapse_visuals()
	_test_p3_reality_collapse_slow_fix()
	_test_server_teleport_fade_and_flash()
	_test_no_typed_array_filter_footgun()
	_test_biome9_xp_normalization()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── Biom-9 XP-Normalisierung: combat-neutraler Per-Biom-XP-Faktor (Cloud-Trash ist
#    Low-HP → niedrigstes Gem-Bracket → ~1.5× weniger XP als frühere Biome). ──
func _test_biome9_xp_normalization() -> void:
	var rm := FileAccess.get_file_as_string("res://scripts/core/run_manager.gd")
	_ok(rm.contains("var biome_xp_multiplier") and rm.contains("\"biome_xp_multiplier\""),
		"RunManager hat biome_xp_multiplier nicht als Var + Reset-Default")
	var xpm := FileAccess.get_file_as_string("res://scripts/pickups/xp_manager.gd")
	_ok(xpm.contains("biome_xp_multiplier"),
		"xp_manager wendet biome_xp_multiplier nicht in der XP-Formel an")
	var arena := FileAccess.get_file_as_string("res://scripts/rooms/cloud_arena_main.gd")
	# PT-04: multiplikativ statt zuweisend — der Biom-Tiefen-Faktor aus super._ready()
	# darf nicht überschrieben werden.
	_ok(arena.contains("biome_xp_multiplier *= 1.5"),
		"cloud_arena_main multipliziert biome_xp_multiplier nicht mit 1.5")


# ── Regression: kein .filter(func(...)) auf typisierten Array[Node] (Godot-4-Laufzeitfehler:
#    "Cannot convert argument 1 from Object to Object" + Array→Array[Node]-Zuweisung). ──
func _test_no_typed_array_filter_footgun() -> void:
	for path in [
		"res://scripts/enemies/server_cloud_boss_p1.gd",
		"res://scripts/enemies/server_cloud_boss_p3.gd",
		"res://scripts/enemies/korruption_schild.gd",
		"res://scripts/weapons/corruption_puddle.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		_ok(not src.contains(".filter(func"),
			"%s nutzt .filter(func(...)) — Footgun auf typisierten Arrays, expliziten Loop nehmen" % String(path).get_file())


# ── Korruptions-Pfuetze: Slow rein/raus + DoT-Tick mit is_dot ──
func _test_corruption_puddle_slow_and_dot() -> void:
	var script: GDScript = load("res://scripts/weapons/corruption_puddle.gd")
	if script == null: _ok(false, "corruption_puddle.gd laedt nicht"); return
	var puddle = script.new()
	var p := _DummyPlayer.new(); p.add_to_group("player")
	var base: float = p.stats.move_speed
	puddle._on_body_entered(p)
	_ok(p.stats.move_speed < base, "Pfuetze slowt beim Eintritt (war %f / base %f)" % [p.stats.move_speed, base])
	puddle._apply_dot()
	_ok(p.hits >= 1 and p.last_is_dot, "Pfuetze tickt DoT mit is_dot=true (hits %d, is_dot %s)" % [p.hits, str(p.last_is_dot)])
	_ok(p.dot_damage > 0.0, "Pfuetze macht DoT-Schaden (%f)" % p.dot_damage)
	puddle._on_body_exited(p)
	_ok(is_equal_approx(p.stats.move_speed, base), "Pfuetze-Restore beim Austritt (war %f)" % p.stats.move_speed)
	p.free(); puddle.free()


func _test_corruption_puddle_uses_stats_move_speed() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/weapons/corruption_puddle.gd")
	_ok(src.contains("stats.move_speed"), "corruption_puddle slowt nicht ueber stats.move_speed")
	_ok(not src.contains("move_speed_multiplier"), "corruption_puddle nutzt das nicht-existente move_speed_multiplier")


# ── Regression: Puddle muss den Player (CharacterBody2D auf collision_layer=2) erkennen.
#    mask=1 (wie kantine_pfuetze) trifft den Player nie (1 & 2 == 0) → Zone "tut nichts". ──
func _test_corruption_puddle_detects_player_layer() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/weapons/corruption_puddle.gd")
	var tscn := FileAccess.get_file_as_string("res://scenes/weapons/corruption_puddle.tscn")
	_ok(src.contains("collision_mask = 2"),
		"corruption_puddle.gd setzt collision_mask nicht auf 2 (Player-Body-Layer)")
	_ok(tscn.contains("collision_mask = 2"),
		"corruption_puddle.tscn hat collision_mask != 2 (Player wird nicht erkannt)")


# ── P1: Corruption-Bombe hinterlaesst eine Pfuetze (statt nur One-Shot-Ring) ──
func _test_p1_corruption_bomb_spawns_puddle() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	_ok(src.contains("corruption_puddle") or src.contains("CorruptionPuddle"),
		"P1 spawnt keine CorruptionPuddle aus der Corruption-Bombe")
	_ok(src.contains("_spawn_corruption_puddle"), "P1 hat keinen _spawn_corruption_puddle-Helfer")


# ── P1: Pfuetzen-Cap (perf — Arena nicht zukleistern) ──
func _test_p1_puddle_cap() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	_ok(src.contains("_puddles"), "P1 fuehrt keine _puddles-Liste fuer das Cap")
	_ok(src.contains("MAX_PUDDLES") or src.contains("> 8") or src.contains(">= 8"),
		"P1 hat kein Cap auf die Pfuetzen-Anzahl")


# ── P1: Schutz-Sphaeren gaten den Boss-Schaden ueber special_damage_multiplier ──
func _test_p1_shield_gating() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p1.gd")
	_ok(src.contains("_summon_shields"), "P1 hat keinen _summon_shields")
	_ok(src.contains("special_damage_multiplier = SHIELDED_DR") or src.contains("special_damage_multiplier = 0.1"),
		"P1 setzt special_damage_multiplier nicht auf den geschuetzten DR-Wert")
	_ok(src.contains("SHIELDED_DR") and src.contains("0.1"),
		"P1 definiert keinen geschuetzten DR-Wert (0.1)")
	_ok(src.contains("special_damage_multiplier = 1.0"),
		"P1 stellt special_damage_multiplier nicht auf 1.0 zurueck (exposed)")
	_ok(src.contains("_on_shield_destroyed"), "P1 reagiert nicht auf zerstoerte Schilde")


# ── Schutz-Sphaere: orbitiert, blitzt 0.03s ueber Shader, droppt KEIN Loot ──
func _test_shield_script() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/korruption_schild.gd")
	if src.is_empty(): _ok(false, "korruption_schild.gd fehlt"); return
	_ok(src.contains("extends EnemyBase"), "korruption_schild erbt nicht von EnemyBase")
	_ok(src.contains("orbit"), "korruption_schild orbitiert nicht")
	_ok(src.contains("shield_destroyed"), "korruption_schild meldet Zerstoerung nicht (Signal)")
	_ok(src.contains("0.03"), "korruption_schild blitzt nicht fuer 0.03s")
	_ok(src.contains("func _flash_white"), "korruption_schild ueberschreibt _flash_white nicht (Shader-Blink)")
	_ok(not src.contains("super._on_died"),
		"korruption_schild ruft super._on_died → wuerde Loot/XP droppen (Schild ist kein Kill)")


func _test_shield_flash_shader() -> void:
	var src := FileAccess.get_file_as_string("res://assets/shaders/shield_hit_flash.gdshader")
	if src.is_empty(): _ok(false, "shield_hit_flash.gdshader fehlt"); return
	_ok(src.contains("uniform float flash"), "Shader hat keinen flash-Uniform")
	_ok(src.contains("bayer") or src.contains("dither") or src.contains("Bayer"),
		"Shader dithert das Weiss nicht")


# ── P3: Schwarzes Loch zieht den Spieler ins Zentrum ──
func _test_p3_black_hole_pull() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	_ok(src.contains("black_hole") or src.contains("_do_black_hole"), "P3 hat kein Schwarzes Loch")
	_ok(src.contains("global_position +="), "P3 zieht den Spieler nicht (kein global_position +=)")
	_ok(src.contains("PULL") or src.contains("pull"), "P3 hat keine Pull-Kraft")


# ── P3: Squash & Stretch waehrend Black Hole (+15% X / -15% Y) ──
func _test_p3_squash_stretch() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	_ok(src.contains("1.15"), "P3 dehnt das Sprite nicht um +15% (X)")
	_ok(src.contains("0.85"), "P3 staucht das Sprite nicht um -15% (Y)")
	_ok(src.contains("squash") or src.contains("Squash") or src.contains("_stretch"),
		"P3 hat keinen Squash&Stretch-Tween")


# ── P3: Reality Collapse — Nebel (ground_smoke) + weiss aufladender Kern ──
func _test_p3_reality_collapse_visuals() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	_ok(src.contains("ground_smoke") or src.contains("GroundSmoke"),
		"Reality Collapse spawnt keinen ground_smoke-Nebel")
	_ok(src.contains("core_charge") or src.contains("_charge"),
		"Reality Collapse laedt den Bosskern nicht weiss auf")


# ── P3: Reality-Collapse-Slow ueber stats.move_speed (NICHT set_move_speed_multiplier) ──
func _test_p3_reality_collapse_slow_fix() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/server_cloud_boss_p3.gd")
	_ok(src.contains("stats.move_speed"), "P3 slowt nicht ueber stats.move_speed")
	_ok(not src.contains("set_move_speed_multiplier"),
		"P3 nutzt noch set_move_speed_multiplier (No-op am Player — der alte Bug)")
	_ok(not src.contains("move_speed_multiplier = 0.3"),
		"P3 nutzt noch move_speed_multiplier = 0.3 (No-op am Player)")


# ── Server: Teleport faded Sprite in 0.1s + radialer Daten-Flash am Ziel ──
func _test_server_teleport_fade_and_flash() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/der_server_boss.gd")
	_ok(src.contains("modulate:a"), "Server-Teleport faded das Sprite nicht (kein modulate:a-Tween)")
	_ok(src.contains("_spawn_data_flash"), "Server-Teleport spawnt keinen radialen Daten-Flash")

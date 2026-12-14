extends RefCounted
## GD-REV-2026-06-01 Phase 2 — P2.3: HP-Authority / Derived-Mirror.
## HealthComponent = Laufzeit-Autorität (current_hp + aktives max_hp).
## CharacterStats.current_hp = Derived Mirror, synchronisiert vom Controller.
## Behavioral auf den Primitiven + Source-Guards für die 5 Sync-Punkte.
## Lauf: bash tests/run_all.sh

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_health_component_damage()
	_test_health_component_heal_clamp()
	_test_health_component_set_max_hp()
	_test_health_component_fraction()
	_test_character_stats_heal_clamp()
	_test_controller_sync_points()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _new_hc() -> Object:
	var hc = load("res://scripts/components/health_component.gd").new()
	hc.max_hp = 100.0
	hc.current_hp = 100.0
	return hc


# ── HealthComponent = Laufzeit-Autorität ─────────────────────────────────────
func _test_health_component_damage() -> void:
	var hc = _new_hc()
	hc.take_damage(30.0)
	_ok(is_equal_approx(hc.current_hp, 70.0), "take_damage(30) → current_hp %f, erwartet 70" % hc.current_hp)

	var died := [false]
	hc.died.connect(func() -> void: died[0] = true)
	hc.take_damage(1000.0)
	_ok(is_equal_approx(hc.current_hp, 0.0), "Überschaden clamped nicht auf 0 (%f)" % hc.current_hp)
	_ok(died[0], "died-Signal bei HP<=0 nicht ausgelöst")
	if hc is Node: (hc as Node).free()


func _test_health_component_heal_clamp() -> void:
	var hc = _new_hc()
	hc.current_hp = 50.0
	hc.heal(30.0)
	_ok(is_equal_approx(hc.current_hp, 80.0), "heal(30) ab 50 → %f, erwartet 80" % hc.current_hp)
	hc.heal(1000.0)
	_ok(is_equal_approx(hc.current_hp, 100.0), "heal über max nicht auf max_hp geclamped (%f)" % hc.current_hp)
	if hc is Node: (hc as Node).free()


func _test_health_component_set_max_hp() -> void:
	var hc = _new_hc()
	hc.set_max_hp(150.0, true)
	_ok(is_equal_approx(hc.max_hp, 150.0) and is_equal_approx(hc.current_hp, 150.0),
		"set_max_hp(150, heal_to_full) → max/current %f/%f" % [hc.max_hp, hc.current_hp])
	hc.set_max_hp(80.0, false)
	_ok(is_equal_approx(hc.max_hp, 80.0) and is_equal_approx(hc.current_hp, 80.0),
		"set_max_hp(80, false) sollte current auf max clampen (%f)" % hc.current_hp)
	if hc is Node: (hc as Node).free()


func _test_health_component_fraction() -> void:
	var hc = _new_hc()
	hc.max_hp = 80.0
	hc.set_hp_from_fraction(0.5)
	_ok(is_equal_approx(hc.current_hp, 40.0), "set_hp_from_fraction(0.5) bei max 80 → %f, erwartet 40" % hc.current_hp)
	_ok(is_equal_approx(hc.get_hp_percent(), 0.5), "get_hp_percent falsch (%f)" % hc.get_hp_percent())
	if hc is Node: (hc as Node).free()


# ── CharacterStats = Derived Mirror (eigene heal-Clamp-Semantik) ─────────────
func _test_character_stats_heal_clamp() -> void:
	var s = load("res://scripts/characters/character_stats.gd").new()
	s.max_hp = 100.0
	s.current_hp = 90.0
	s.heal(30.0)
	_ok(is_equal_approx(s.current_hp, 100.0), "CharacterStats.heal über max nicht geclamped (%f)" % s.current_hp)
	_ok(is_equal_approx(s.get_hp_percent(), 1.0), "CharacterStats.get_hp_percent falsch")


# ── Sync-Punkte: Controller hält HealthComponent ↔ CharacterStats konsistent ─
func _test_controller_sync_points() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/characters/character_controller.gd")
	# Setup: stats.max_hp seedt HealthComponent.
	_ok(src.contains("health_component.set_max_hp(stats.max_hp"),
		"Setup seedt HealthComponent nicht aus stats.max_hp")
	# Damage: HC → stats.current_hp gespiegelt.
	_ok(src.contains("stats.current_hp = health_component.current_hp"),
		"Damage/Revive spiegelt current_hp nicht zurück nach stats")
	# Heal: beide Seiten aktualisiert.
	_ok(src.contains("health_component.heal(") and src.contains("stats.heal("),
		"Heal aktualisiert nicht beide (HealthComponent + stats)")
	# Recalc (Upgrade): max-HP-Änderung läuft über set_max_hp(stats.max_hp).
	_ok(src.contains("set_max_hp(stats.max_hp"),
		"Stat-Recalc synchronisiert max_hp nicht über set_max_hp")
	# Revive: HC setzt current, danach Spiegel.
	_ok(src.contains("health_component.current_hp = health_component.max_hp * 0.5"),
		"Revive setzt current_hp nicht über HealthComponent als Autorität")

extends RefCounted
## R5-ENEMY-02: Support-Enemy-Auren nutzen distance_squared_to() statt distance_to()
## fuer Enemy-zu-Enemy-Radius-Checks (Politur, spart sqrt pro Kandidat im O(n)-Scan).
## Statisch / Source-Contains. Kein Laufzeit-Autoload, kein gebauter SceneTree noetig.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_ft_projektmanager_uses_distance_squared()
	_test_gym_personal_trainer_uses_distance_squared()
	_test_kantine_bewertungs_bot_uses_distance_squared()
	_test_ds_integritaet_uses_distance_squared()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var src := f.get_as_text()
	f.close()
	return src


## ft_projektmanager.gd: Aura-Pulse-Scan ueber EnemyQueryCache.get_enemies() muss
## distance_squared_to() gegen einen vorquadrierten Radius nutzen, nicht distance_to().
func _test_ft_projektmanager_uses_distance_squared() -> void:
	var path := "res://scripts/enemies/ft_projektmanager.gd"
	var src := _read(path)
	_ok(src != "", "ft_projektmanager.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("AURA_RADIUS_SQ"),
		"ft_projektmanager.gd muss eine vorquadrierte AURA_RADIUS_SQ-Konstante definieren")
	_ok(src.contains("distance_squared_to(e.global_position) <= AURA_RADIUS_SQ"),
		"ft_projektmanager.gd: Aura-Pulse-Scan muss distance_squared_to() statt distance_to() nutzen")
	_ok(not src.contains("distance_to(e.global_position) <= AURA_RADIUS"),
		"ft_projektmanager.gd darf den alten distance_to()-Radius-Check nicht mehr enthalten")


## gym_personal_trainer.gd: Aura-Pulse-Scan darf nur den Enemy-zu-Enemy-Radius-Check
## umstellen, der Snare-Check gegen den Spieler (Einzelabstand, kein O(n)-Scan) bleibt.
func _test_gym_personal_trainer_uses_distance_squared() -> void:
	var path := "res://scripts/enemies/gym_personal_trainer.gd"
	var src := _read(path)
	_ok(src != "", "gym_personal_trainer.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("AURA_RADIUS_SQ"),
		"gym_personal_trainer.gd muss eine vorquadrierte AURA_RADIUS_SQ-Konstante definieren")
	_ok(src.contains("distance_squared_to(enemy.global_position) <= AURA_RADIUS_SQ"),
		"gym_personal_trainer.gd: Aura-Pulse-Scan muss distance_squared_to() statt distance_to() nutzen")
	_ok(not src.contains("distance_to(enemy.global_position) <= AURA_RADIUS"),
		"gym_personal_trainer.gd darf den alten distance_to()-Radius-Check nicht mehr enthalten")


## kantine_bewertungs_bot.gd: sowohl der Nachbar-Centroid-Scan als auch der
## Armor-Aura-Scan iterieren ueber EnemyQueryCache.get_enemies() und muessen
## auf distance_squared_to() umgestellt sein.
func _test_kantine_bewertungs_bot_uses_distance_squared() -> void:
	var path := "res://scripts/enemies/kantine_bewertungs_bot.gd"
	var src := _read(path)
	_ok(src != "", "kantine_bewertungs_bot.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("AURA_RADIUS_SQ"),
		"kantine_bewertungs_bot.gd muss eine vorquadrierte AURA_RADIUS_SQ-Konstante definieren")
	_ok(src.contains("distance_squared_to(e.global_position) <= AURA_RADIUS_SQ"),
		"kantine_bewertungs_bot.gd: Armor-Aura-Scan muss distance_squared_to() nutzen")
	_ok(src.contains("distance_squared_to(node.global_position)"),
		"kantine_bewertungs_bot.gd: Nachbar-Centroid-Scan muss distance_squared_to() nutzen")
	_ok(not src.contains("distance_to(e.global_position) <= AURA_RADIUS"),
		"kantine_bewertungs_bot.gd darf den alten distance_to()-Armor-Radius-Check nicht mehr enthalten")


## ds_integritaet.gd: Shield-Pulse-Scan muss distance_squared_to() gegen eine
## vorquadrierte SHIELD_RADIUS_SQ-Konstante nutzen.
func _test_ds_integritaet_uses_distance_squared() -> void:
	var path := "res://scripts/enemies/ds_integritaet.gd"
	var src := _read(path)
	_ok(src != "", "ds_integritaet.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("SHIELD_RADIUS_SQ"),
		"ds_integritaet.gd muss eine vorquadrierte SHIELD_RADIUS_SQ-Konstante definieren")
	_ok(src.contains("distance_squared_to(e.global_position) <= SHIELD_RADIUS_SQ"),
		"ds_integritaet.gd: Shield-Pulse-Scan muss distance_squared_to() statt distance_to() nutzen")
	_ok(not src.contains("distance_to(e.global_position) <= SHIELD_RADIUS"),
		"ds_integritaet.gd darf den alten distance_to()-Radius-Check nicht mehr enthalten")

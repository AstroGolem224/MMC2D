extends RefCounted
## R5-PHYS-02: _apply_knockback() nutzt length_squared() statt length() fuer den
## Schwellwertvergleich (Codestil-/Konsistenz-Fix, verhaltensidentisch: length() > 5.0
## <=> length_squared() > 25.0, da length() stets >= 0 ist). Spart eine sqrt pro Gegner
## pro Physik-Tick fuer den ueberwiegenden Fall (kein aktiver Knockback).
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
	_test_apply_knockback_uses_length_squared()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var src := f.get_as_text()
	f.close()
	return src


## enemy_base.gd: _apply_knockback() Schwellwertvergleich muss auf length_squared()
## gegen den vorquadrierten Schwellwert (25.0 = 5.0*5.0) umgestellt sein, nicht mehr
## das teure length() (sqrt) nutzen.
func _test_apply_knockback_uses_length_squared() -> void:
	var path := "res://scripts/enemies/enemy_base.gd"
	var src := _read(path)
	_ok(src != "", "enemy_base.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("func _apply_knockback("),
		"enemy_base.gd: _apply_knockback() nicht gefunden")
	_ok(src.contains("knockback_velocity.length_squared() > 25.0"),
		"enemy_base.gd: _apply_knockback() muss knockback_velocity.length_squared() > 25.0 nutzen")
	_ok(not src.contains("knockback_velocity.length() > 5.0"),
		"enemy_base.gd: _apply_knockback() darf den alten length()-Schwellwertvergleich nicht mehr enthalten")

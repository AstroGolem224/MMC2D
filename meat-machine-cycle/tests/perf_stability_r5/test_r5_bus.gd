extends RefCounted
## R5-Delta-Audit Regressionstests (Logik-Helfer, statisch).
## Bewusst STATISCH / Source-Contains — kein Laufzeit-Autoload, kein gebauter SceneTree noetig.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_rootkit_no_child_scan_for_hurtbox()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── R5-BUS-01: UniqueRootkit._on_enemy_damaged darf keinen get_children()- ───
# Hurtbox-Scan mehr machen; muss stattdessen die gecachte EnemyBase.hurtbox-
# Referenz nutzen. Verhaltensmuster statt fragilem Literal-Match: der teure
# "for child in other.get_children()"-Scan muss weg, "other as EnemyBase).hurtbox"
# (bzw. aequivalent) muss vorhanden sein, und receive_hit() wird weiterhin
# aufgerufen (Splash-Schaden-Verhalten unveraendert).
func _test_rootkit_no_child_scan_for_hurtbox() -> void:
	var path := "res://scripts/upgrades/effects/unique_rootkit.gd"
	var f := FileAccess.open(path, FileAccess.READ)
	_ok(f != null, "unique_rootkit.gd nicht lesbar: " + path)
	if f == null:
		return
	var src := f.get_as_text()
	f.close()

	_ok(not src.contains("other.get_children()"),
		"unique_rootkit.gd darf keinen get_children()-Scan mehr auf 'other' fahren (teurer Hurtbox-Kinder-Scan)")
	_ok(src.contains("EnemyBase") and src.contains(".hurtbox"),
		"unique_rootkit.gd muss die gecachte EnemyBase.hurtbox-Referenz nutzen statt Child-Iteration")
	_ok(src.contains("receive_hit("),
		"unique_rootkit.gd muss weiterhin receive_hit() fuer den Splash-Schaden aufrufen (Verhalten unveraendert)")

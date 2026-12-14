extends RefCounted
## R5-PROJ-01 Regressionstest (STATISCH, Source-Contains — kein Laufzeit-Autoload).
## 5 Spieler-Waffen muessen den Projectile-Pool nutzen (Projectile.acquire statt
## _PROJ.instantiate()), und Projectile._reset_for_reuse() muss per-Schuss
## hit_enemy-Connections trennen (Signal-Leak-on-Reuse bei powerpoint/kabel_peitsche).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

const POOLED_WEAPONS: Array[String] = [
	"res://scripts/weapons/buro_tacker_weapon.gd",
	"res://scripts/weapons/powerpoint_weapon.gd",
	"res://scripts/weapons/locher_shotgun_weapon.gd",
	"res://scripts/weapons/papier_shuriken_weapon.gd",
	"res://scripts/weapons/kabel_peitsche_weapon.gd",
]

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_weapons_use_pool()
	_test_reset_disconnects_hit_enemy()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── R5-PROJ-01: Waffen holen Projektile aus dem Pool ─────────────────────────
## Verhaltensmuster, keine Literale: acquire(_PROJ) vorhanden UND direkter
## _PROJ.instantiate()-Aufruf weg.
func _test_weapons_use_pool() -> void:
	for path in POOLED_WEAPONS:
		var src := FileAccess.get_file_as_string(path)
		var fname := String(path).get_file()
		_ok(not src.is_empty(), "%s nicht lesbar" % fname)
		if src.is_empty():
			continue
		_ok(src.contains("Projectile.acquire(_PROJ)"),
			"%s: Projektil-Spawn muss Projectile.acquire(_PROJ) nutzen (Pool-Pfad)" % fname)
		_ok(not src.contains("_PROJ.instantiate()"),
			"%s: direkter _PROJ.instantiate()-Aufruf umgeht den Projectile-Pool" % fname)


# ── R5-PROJ-01 Landmine: hit_enemy-Connections beim Reuse trennen ─────────────
## powerpoint/kabel_peitsche connecten pro Schuss frische Lambda-/bind-Callables an
## hit_enemy. Ohne Disconnect in _reset_for_reuse() stauen sich Connections auf
## recycelten Projektilen auf (Godot dedupliziert verschiedene Callables nicht).
func _test_reset_disconnects_hit_enemy() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/weapons/projectile.gd")
	_ok(not src.is_empty(), "projectile.gd nicht lesbar")
	if src.is_empty():
		return
	var start := src.find("func _reset_for_reuse(")
	_ok(start >= 0, "projectile.gd: _reset_for_reuse() fehlt")
	if start < 0:
		return
	var end := src.find("\nfunc ", start)
	var body := src.substr(start, (end - start) if end > start else -1)
	_ok(body.contains("hit_enemy.get_connections()") and body.contains("hit_enemy.disconnect("),
		"projectile.gd: _reset_for_reuse() muss alle hit_enemy-Connections trennen (Signal-Leak-on-Reuse)")

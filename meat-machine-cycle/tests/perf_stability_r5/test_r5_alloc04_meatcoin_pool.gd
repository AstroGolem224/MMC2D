extends RefCounted
## [R5-ALLOC-04] Meatcoin-Pooling (statischer Source-Check).
## Verhalten: MeatcoinPickup folgt dem XPGem-Pool-Muster (acquire()/release_to_pool()/
## clear_pool()) — enemy_base._drop_meatcoins() instanziert nicht mehr direkt per
## coin_scene.instantiate(), sondern holt Coins ueber MeatcoinPickup.acquire(). RunManager
## registriert MeatcoinPickup.clear_pool() im gemeinsamen Pool-Lebenszyklus-Vertrag.
## Bewusst STATISCH — kein Laufzeit-Autoload, kein SceneTree noetig (headless-safe).

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_meatcoin_pickup_pool_infra()
	_test_enemy_base_uses_acquire()
	_test_run_manager_clears_pool()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_meatcoin_pickup_pool_infra() -> void:
	var f := FileAccess.open("res://scripts/pickups/meatcoin_pickup.gd", FileAccess.READ)
	_ok(f != null, "meatcoin_pickup.gd lesbar")
	if f == null:
		return
	var src := f.get_as_text()

	_ok(src.contains("static var _pool"), "static var _pool fehlt in MeatcoinPickup")
	_ok(src.contains("static func acquire("), "acquire() fehlt in MeatcoinPickup")
	_ok(src.contains("func release_to_pool("), "release_to_pool() fehlt in MeatcoinPickup")
	_ok(src.contains("static func clear_pool("), "clear_pool() fehlt in MeatcoinPickup (SWARM-ARCH-03-Vertrag)")

	# _collect() darf nicht mehr queue_free callen, sondern muss release_to_pool nutzen.
	var collect_start := src.find("func _collect(")
	_ok(collect_start >= 0, "_collect() fehlt")
	if collect_start >= 0:
		var collect_end := src.find("\nfunc ", collect_start + 1)
		var collect_body := src.substr(collect_start, (collect_end - collect_start) if collect_end > collect_start else -1)
		_ok(collect_body.contains("release_to_pool"), "_collect() ruft release_to_pool() nicht auf")
		_ok(not collect_body.contains("queue_free"), "_collect() ruft noch queue_free() direkt auf statt zu poolen")


func _test_enemy_base_uses_acquire() -> void:
	var f := FileAccess.open("res://scripts/enemies/enemy_base.gd", FileAccess.READ)
	_ok(f != null, "enemy_base.gd lesbar")
	if f == null:
		return
	var src := f.get_as_text()

	var start := src.find("func _drop_meatcoins(")
	_ok(start >= 0, "_drop_meatcoins() fehlt")
	if start < 0:
		return
	var end := src.find("\nfunc ", start + 1)
	var body := src.substr(start, (end - start) if end > start else -1)

	_ok(body.contains("MeatcoinPickup.acquire("), "_drop_meatcoins() nutzt MeatcoinPickup.acquire() nicht (Pool-Pattern)")
	_ok(not body.contains("coin_scene.instantiate()"),
		"_drop_meatcoins() instanziert Coins weiterhin direkt statt zu poolen")


func _test_run_manager_clears_pool() -> void:
	var f := FileAccess.open("res://scripts/core/run_manager.gd", FileAccess.READ)
	_ok(f != null, "run_manager.gd lesbar")
	if f == null:
		return
	var src := f.get_as_text()

	var start := src.find("func _clear_static_pools(")
	_ok(start >= 0, "_clear_static_pools() fehlt in RunManager")
	if start < 0:
		return
	var end := src.find("\nfunc ", start + 1)
	var body := src.substr(start, (end - start) if end > start else -1)
	_ok(body.contains("MeatcoinPickup.clear_pool()"),
		"MeatcoinPickup.clear_pool() fehlt in RunManager._clear_static_pools() (SWARM-ARCH-03-Vertrag)")

## Meta-Unlocks Headless-Test (SWARM-BUG-58): Waffen-ID-Drift-Guard.
## Invoke: godot --headless --path . --script res://tests/meta_unlocks/run_tests.gd
## Statisch (kein Laufzeit-Autoload-Aufruf): liest nur Script-Konstanten und prüft
## 1) jede unlock_all()-Waffen-ID hat eine Scene scenes/weapons/<id>.tscn,
## 2) jede Shop-Waffen-ID (UnlockShopController.WAFFEN_ITEMS) ist nach unlock_all()
##    freigeschaltet (Starter-Waffe ODER in _UNLOCK_ALL_EXTRA_WEAPONS).
## Ausführung in _process() statt _init(): erst dann sind die Autoloads registriert,
## sonst schlägt das Kompilieren autoload-referenzierender Scripts fehl (s. design_review).
extends SceneTree

const META_SCRIPT := "res://scripts/core/meta_progression.gd"
const SHOP_SCRIPT := "res://scripts/ui/unlock_shop_controller.gd"

var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var passed := 0
	var failures: Array[String] = []

	var meta := load(META_SCRIPT) as GDScript
	var shop := load(SHOP_SCRIPT) as GDScript
	if meta == null or shop == null:
		print("FAIL: Scripts nicht ladbar (meta=%s, shop=%s)" % [meta != null, shop != null])
		quit(1)
		return true

	var meta_consts: Dictionary = meta.get_script_constant_map()
	var shop_consts: Dictionary = shop.get_script_constant_map()
	var extras: Array = meta_consts.get("_UNLOCK_ALL_EXTRA_WEAPONS", [])
	var starters: Dictionary = meta_consts.get("_STARTER_WEAPONS", {})
	var waffen_items: Array = shop_consts.get("WAFFEN_ITEMS", [])

	if extras.is_empty():
		failures.append("_UNLOCK_ALL_EXTRA_WEAPONS fehlt/leer in meta_progression.gd")
	if waffen_items.is_empty():
		failures.append("WAFFEN_ITEMS fehlt/leer in unlock_shop_controller.gd")

	# 1) Jede unlock_all()-ID (Starter + Extras) muss eine Waffen-Scene haben.
	var all_unlock_ids: Array[StringName] = []
	for id in starters.values():
		all_unlock_ids.append(StringName(id))
	for id in extras:
		all_unlock_ids.append(StringName(id))
	for id: StringName in all_unlock_ids:
		var scene_path := "res://scenes/weapons/%s.tscn" % id
		if ResourceLoader.exists(scene_path):
			passed += 1
		else:
			failures.append("unlock_all-ID ohne Scene: '%s' (%s)" % [id, scene_path])

	# 2) Jede Shop-Waffe muss nach unlock_all() freigeschaltet sein.
	for item in waffen_items:
		var shop_id := StringName(str(item.get("id", "")))
		if shop_id in all_unlock_ids:
			passed += 1
		else:
			failures.append("Shop-Waffe fehlt in unlock_all(): '%s'" % shop_id)

	print("---")
	print("PASS %d / FAIL %d" % [passed, failures.size()])
	for f in failures:
		print("  FAIL: %s" % f)
	quit(1 if failures.size() > 0 else 0)
	return true

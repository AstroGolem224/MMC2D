## CardView Test-Runner. Ausführen via:
##   godot --headless --script res://resources/card_view_test.gd
## Druckt PASS/FAIL pro Test-Case in die Konsole.
extends SceneTree

const _UpgradeData := preload("res://resources/upgrade_data.gd")
const _WeaponData  := preload("res://resources/weapon_data.gd")
const _CardView    := preload("res://resources/card_view.gd")

func _init() -> void:
	var failures := 0
	failures += _test_from_upgrade_keys()
	failures += _test_from_upgrade_fallbacks()
	failures += _test_from_weapon_stats()
	failures += _test_from_weapon_no_tag()
	failures += _test_null_returns_null()
	if failures == 0:
		print("ALL TESTS PASSED")
		quit(0)
	else:
		print("FAILED: %d" % failures)
		quit(1)

func _assert_eq(actual, expected, label: String) -> int:
	if actual == expected:
		print("  PASS — %s" % label)
		return 0
	push_error("  FAIL — %s\n    expected: %s\n    actual:   %s" % [label, expected, actual])
	return 1

func _make_upgrade(id: String, tag: int = 0, rarity: int = 0) -> Resource:
	var u := _UpgradeData.new()
	u.upgrade_id = StringName(id)
	u.upgrade_name = "Display Name"
	u.description = "Effect text"
	u.flavor_text = "Flavor quote"
	u.primary_tag = tag
	u.rarity = rarity
	return u

func _make_weapon(id: String) -> Resource:
	var w := _WeaponData.new()
	w.weapon_id = StringName(id)
	w.weapon_name = "Test Gun"
	w.flavor_text = "Bang"
	w.damage = 12.0
	w.fire_rate = 2.5
	w.range_distance = 400.0
	return w

func _test_from_upgrade_keys() -> int:
	print("\n[test_from_upgrade_keys]")
	var v: Resource = _CardView.from_upgrade(_make_upgrade("bio_extraktor", 0, 2))
	var f := 0
	f += _assert_eq(v.get("title_key"),  "UPGRADE_BIO_EXTRAKTOR_NAME",   "title_key")
	f += _assert_eq(v.get("effect_key"), "UPGRADE_BIO_EXTRAKTOR_DESC",   "effect_key")
	f += _assert_eq(v.get("flavor_key"), "UPGRADE_BIO_EXTRAKTOR_FLAVOR", "flavor_key")
	f += _assert_eq(v.get("tag_key"),    "TAG_FLESH",                    "tag_key")
	f += _assert_eq(v.get("rarity"),     2,                              "rarity passed through")
	return f

func _test_from_upgrade_fallbacks() -> int:
	print("\n[test_from_upgrade_fallbacks]")
	var v: Resource = _CardView.from_upgrade(_make_upgrade("bio_extraktor"))
	var f := 0
	f += _assert_eq(v.get("title_fallback"),  "Display Name",   "title_fallback")
	f += _assert_eq(v.get("effect_fallback"), "Effect text",    "effect_fallback")
	f += _assert_eq(v.get("flavor_fallback"), "Flavor quote",   "flavor_fallback")
	return f

func _test_from_weapon_stats() -> int:
	print("\n[test_from_weapon_stats]")
	var v: Resource = _CardView.from_weapon(_make_weapon("plasma_rifle"))
	var f := 0
	f += _assert_eq(v.get("title_key"),       "WEAPON_PLASMA_RIFLE_NAME",        "title_key")
	f += _assert_eq(v.get("effect_fallback"), "DMG 12 | RATE 2.5/s | RANGE 400", "stat synthesis")
	return f

func _test_from_weapon_no_tag() -> int:
	print("\n[test_from_weapon_no_tag]")
	var v: Resource = _CardView.from_weapon(_make_weapon("plasma_rifle"))
	var f := 0
	f += _assert_eq(v.get("tag_key"),  "", "tag_key empty for weapons")
	f += _assert_eq(v.get("rarity"),    6, "weapon defaults to UNIQUE rarity (white/neon frame)")
	return f

func _test_null_returns_null() -> int:
	print("\n[test_null_returns_null]")
	var f := 0
	f += _assert_eq(_CardView.from_upgrade(null), null, "from_upgrade(null)")
	f += _assert_eq(_CardView.from_weapon(null),  null, "from_weapon(null)")
	return f

extends RefCounted
## Tests: ScrapShopCatalog — Rarity→Scrap-Preis-Mapping.
## Erwartet: COMMON=50, UNCOMMON=100, RARE=150, EPIC=300, LEGENDARY=500, CURSED=330, UNIQUE=500.

const ScrapShopCatalogScript = preload("res://scripts/core/scrap_shop_catalog.gd")

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var expected: Dictionary = {
		0: 50,   # COMMON
		1: 100,  # UNCOMMON
		2: 150,  # RARE
		3: 300,  # EPIC
		4: 500,  # LEGENDARY
		5: 330,  # CURSED
		6: 500,  # UNIQUE
	}

	for rarity_int in expected:
		var want: int = expected[rarity_int]
		var got: int = ScrapShopCatalogScript.price_for_rarity(rarity_int)
		if got == want:
			passed += 1
		else:
			failures.append("price_for_rarity(%d): want %d, got %d" % [rarity_int, want, got])

	# Fallback für unbekannte Rarity
	var fallback: int = ScrapShopCatalogScript.price_for_rarity(99)
	if fallback == 50:
		passed += 1
	else:
		failures.append("fallback price_for_rarity(99): want 50, got %d" % fallback)

	return {"passed": passed, "failed": failures.size(), "failures": failures}

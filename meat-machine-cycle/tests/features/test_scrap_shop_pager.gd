extends RefCounted
## PUSS-Pager: Seiten-Mathematik + Smoke-Load der Shop-Szene.
const Pager = preload("res://scripts/ui/scrap_shop_card_pager.gd")

func run() -> Dictionary:
	var f: Array[String] = []
	var p := 0

	# Seitenzahl: 5 Karten pro Seite
	var pages_want := {0: 0, 1: 1, 5: 1, 6: 2, 10: 2, 11: 3}
	for n: int in pages_want:
		var got: int = Pager.page_count(n)
		if got == pages_want[n]: p += 1
		else: f.append("page_count(%d)=%d, want %d" % [n, got, pages_want[n]])

	# Clamping: [eingabe, seiten, erwartet]
	var clamp_cases := [[0, 0, 0], [0, 1, 0], [-1, 3, 0], [2, 3, 2], [5, 3, 2]]
	for c: Array in clamp_cases:
		var got: int = Pager.clamp_page(int(c[0]), int(c[1]))
		if got == int(c[2]): p += 1
		else: f.append("clamp_page(%d,%d)=%d, want %d" % [c[0], c[1], got, c[2]])

	# Pager selbst ist instanzierbar (ohne Tree, ohne _ready)
	var pager_inst := Pager.new()
	if pager_inst == null:
		f.append("ScrapShopCardPager.new() fehlgeschlagen")
	else:
		pager_inst.free()
		p += 1

	# Smoke: Shop-Szene lädt und instanziert (kein add_to_tree, kein _ready)
	var ps: PackedScene = load("res://scenes/ui/post_biome_selection.tscn")
	if ps == null:
		f.append("post_biome_selection.tscn lädt nicht")
	else:
		var inst := ps.instantiate()
		if inst == null:
			f.append("post_biome_selection.tscn instanziert nicht")
		else:
			inst.free()
			p += 1

	return {"passed": p, "failed": f.size(), "failures": f}

extends RefCounted
## R5-HUD-01 Regressionstest (Logik/Source-Contains-Helfer).
## Bewusst STATISCH — kein Laufzeit-Autoload, kein gebauter SceneTree noetig
## (HUD-Klasse haengt an Camera2D/Viewport, waere headless fragil).
## Prueft das Verhaltensmuster: Partial-Selection statt Dictionary+Vollsort
## in _DirectionIndicators._draw_enemy_arrows (hud/MMCHud.gd).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_no_dictionary_alloc_per_candidate()
	_test_no_full_sort_custom()
	_test_partial_selection_present()
	_test_max_enemy_arrows_cap_unchanged()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── R5-HUD-01: kein Dictionary-Literal mehr pro Kandidat in _draw_enemy_arrows ──
func _test_no_dictionary_alloc_per_candidate() -> void:
	var src := _load_hud_source()
	if src.is_empty():
		return
	var fn := _extract_function(src, "_draw_enemy_arrows")
	_ok(not fn.is_empty(), "_draw_enemy_arrows in hud/MMCHud.gd nicht gefunden")
	if fn.is_empty():
		return
	_ok(not fn.contains("{\"node\"") and not fn.contains("scored.append({"),
		"_draw_enemy_arrows darf kein Dictionary-Literal mehr pro Kandidat anlegen (Alloc-Druck)")


# ── R5-HUD-01: kein sort_custom() mehr ueber alle Kandidaten ────────────────────
func _test_no_full_sort_custom() -> void:
	var src := _load_hud_source()
	if src.is_empty():
		return
	var fn := _extract_function(src, "_draw_enemy_arrows")
	_ok(not fn.is_empty(), "_draw_enemy_arrows in hud/MMCHud.gd nicht gefunden")
	if fn.is_empty():
		return
	_ok(not fn.contains("sort_custom"),
		"_draw_enemy_arrows darf keinen Vollsort (sort_custom) mehr ueber alle Kandidaten fahren")


# ── R5-HUD-01: Partial-Selection (Min-Suche + Swap) muss vorhanden sein ─────────
func _test_partial_selection_present() -> void:
	var src := _load_hud_source()
	if src.is_empty():
		return
	var fn := _extract_function(src, "_draw_enemy_arrows")
	_ok(not fn.is_empty(), "_draw_enemy_arrows in hud/MMCHud.gd nicht gefunden")
	if fn.is_empty():
		return
	_ok(fn.contains("min_idx"),
		"_draw_enemy_arrows muss eine Partial-Selection (min_idx-Suche) statt Vollsort nutzen")
	_ok(fn.contains("_draw_arrow_to("),
		"_draw_enemy_arrows muss weiterhin _draw_arrow_to() pro ausgewaehltem Kandidaten rufen")


# ── R5-HUD-01: MAX_ENEMY_ARROWS=6-Cap muss visuell unveraendert bleiben ─────────
func _test_max_enemy_arrows_cap_unchanged() -> void:
	var src := _load_hud_source()
	if src.is_empty():
		return
	_ok(src.contains("const MAX_ENEMY_ARROWS: int = 6"),
		"MAX_ENEMY_ARROWS-Cap (6 sichtbare Pfeile) darf sich nicht aendern (visuelle Parität)")


func _load_hud_source() -> String:
	var f := FileAccess.open("res://hud/MMCHud.gd", FileAccess.READ)
	if f == null:
		_failures.append("hud/MMCHud.gd konnte nicht geoeffnet werden")
		return ""
	return f.get_as_text()


## Extrahiert den Koerper einer Funktion anhand von "func <name>(" bis zur naechsten
## Top-Level-"\tfunc "-Zeile (Tab-Einrueckung 1 = Methode auf Klassenebene).
func _extract_function(src: String, fn_name: String) -> String:
	var start := src.find("func %s(" % fn_name)
	if start == -1:
		return ""
	var next := src.find("\n\tfunc ", start + 1)
	if next == -1:
		next = src.length()
	return src.substr(start, next - start)

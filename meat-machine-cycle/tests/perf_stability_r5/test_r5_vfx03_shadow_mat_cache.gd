extends RefCounted
## R5-VFX-03 Regressionstest (statisch / Source-Contains + Logik).
## Ziel: DestructibleDecoration.setup() darf KEIN eigenes ShaderMaterial mehr
## pro Instanz anlegen, sondern muss das poolweit gecachte _shared_shadow_mat
## ueber _get_shadow_material() wiederverwenden (analog arena_room_decorator
## ._create_sprite_pool()-Pattern).
## Bewusst STATISCH: kein Autoload/SceneTree noetig — reiner Source-Scan +
## direkter Aufruf der statischen Helper-Methode.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

const DECO_PATH := "res://scripts/rooms/destructible_decoration.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_setup_reuses_cached_material_source()
	_test_get_shadow_material_returns_same_instance()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


## Source-Contains: setup() darf kein "ShaderMaterial.new()" mehr direkt enthalten,
## muss aber weiterhin _get_shadow_material() aufrufen.
func _test_setup_reuses_cached_material_source() -> void:
	var f := FileAccess.open(DECO_PATH, FileAccess.READ)
	_ok(f != null, "destructible_decoration.gd lesbar")
	if f == null:
		return
	var src := f.get_as_text()
	f.close()
	# setup()-Bereich isolieren (zwischen "func setup(" und der naechsten "func ")
	var setup_start := src.find("func setup(")
	_ok(setup_start != -1, "setup() gefunden")
	if setup_start == -1:
		return
	var next_func_a := src.find("\nfunc ", setup_start + 1)
	var next_func_b := src.find("\nstatic func ", setup_start + 1)
	var next_func := next_func_a
	if next_func == -1 or (next_func_b != -1 and next_func_b < next_func):
		next_func = next_func_b
	var setup_body := src.substr(setup_start, next_func - setup_start if next_func != -1 else -1)
	_ok(not setup_body.contains("ShaderMaterial.new()"),
		"setup() darf kein ShaderMaterial mehr direkt instanziieren (Cache-Pflicht)")
	_ok(setup_body.contains("_get_shadow_material()"),
		"setup() muss das gecachte Material ueber _get_shadow_material() beziehen")
	_ok(src.contains("static var _shared_shadow_mat"),
		"static var _shared_shadow_mat (poolweiter Cache) muss existieren")


## Verhaltenstest: zwei Aufrufe von _get_shadow_material() muessen dieselbe
## ShaderMaterial-Instanz liefern (echtes Teilen, kein Duplikat pro Call).
func _test_get_shadow_material_returns_same_instance() -> void:
	var DD: GDScript = load(DECO_PATH)
	_ok(DD != null, "destructible_decoration.gd ladbar")
	if DD == null:
		return
	if not DD.has_method("_get_shadow_material"):
		_failures.append("_get_shadow_material() als statische Methode erwartet")
		return
	var mat_a: ShaderMaterial = DD._get_shadow_material()
	var mat_b: ShaderMaterial = DD._get_shadow_material()
	_ok(is_instance_valid(mat_a), "_get_shadow_material() liefert valides Material")
	_ok(mat_a == mat_b, "wiederholte Aufrufe liefern dieselbe (gecachte) Instanz")
	if is_instance_valid(mat_a):
		_ok(mat_a.get_shader_parameter("peak_alpha") == 0.85,
			"peak_alpha unveraendert bei 0.85 (Visuals duerfen sich nicht aendern)")
		_ok(mat_a.get_shader_parameter("radial_inner") == 0.32,
			"radial_inner unveraendert bei 0.32")
		_ok(mat_a.get_shader_parameter("radial_outer") == 0.56,
			"radial_outer unveraendert bei 0.56")

extends Node
## Headless .new()-Hazard-Replikations-Smoke — CLIENT (M5-Politur). Wartet auf die skript-basierten
## visuellen Hazard-Kopien: eine CoolingFluidZone (muss visual_only sein → collision_mask==0, kein
## Slow am Client) UND eine BossHazardVisual. Port 9102.
const TIMEOUT := 50.0
const PORT := 9102
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _loaded := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/effect_class_client_harness.gd")).new()
		o._obs = true; o.name = "FxClassClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
## Cooling-Zone-Replik finden + bestätigen dass sie visual-only ist (mask==0). Gibt -1=fehlt,
## 0=vorhanden+visual_only, 1=vorhanden aber kollidiert (AI-/Replik-Bruch).
func _cooling_state() -> int:
	var room := _find_node("Room")
	if room == null:
		return -1
	for c in room.get_children():
		if c is CoolingFluidZone:
			return 0 if (c as CoolingFluidZone).collision_mask == 0 else 1
	return -1
func _has_hazard_visual() -> bool:
	var room := _find_node("Room")
	if room:
		for c in room.get_children():
			if c is BossHazardVisual:
				return true
	return false
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _loaded and _find_node("Player_1") != null:
		_loaded = true; print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	var cs := _cooling_state()
	if _loaded and cs >= 0 and _has_hazard_visual():
		_done = true
		print("CLIENT_COOLING_STATE=%d hazard_visual=true" % cs)
		if cs == 0:
			print("CLIENT_PASS effect_class_replicated=true cooling_visual_only=true t=%.2f" % _e)
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL Cooling-Replik kollidiert (nicht visual_only)")
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL fehlende Replik loaded=%s cooling=%d" % [str(_loaded), cs]); _done = true; get_tree().quit(1)

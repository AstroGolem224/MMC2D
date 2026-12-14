extends Node
## Headless Mitose-Klon-Koop-Smoke — CLIENT (Phase 3.4).
## Verbindet, wartet bis nach dem host-seitigen Split >=2 Reorg-Bosse repliziert sind
## (Original via _rpc_spawn_boss + Klon via _rpc_spawn_split_boss). Port 9096.
const TIMEOUT := 70.0
const PORT := 9096
const REORG_SUFFIX := "reorg_committee_boss.tscn"
const JOIN_DELAY := 1.0

@export var _obs := false
var _e := 0.0
var _scene_loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/mitosis_client_harness.gd")).new()
		o._obs = true
		o.name = "MitosisClientObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING port=%d" % PORT)

func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)

func _reorg_count() -> int:
	var room := _find_node("Room")
	if room == null:
		return 0
	var n := 0
	for c in room.get_children():
		if c.scene_file_path.ends_with(REORG_SUFFIX):
			n += 1
	return n

## M5-Politur: größte Scale.x unter den Reorg-Bossen. Nach gen1-Split müssen BEIDE (Original via
## _rpc_set_scale + Klon via init_props) auf 0.75 stehen; vor dem Fix blieb das Original bei 1.0.
func _max_reorg_scale() -> float:
	var room := _find_node("Room")
	if room == null:
		return 1.0
	var m := 0.0
	for c in room.get_children():
		if c.scene_file_path.ends_with(REORG_SUFFIX) and c is Node2D:
			m = maxf(m, (c as Node2D).scale.x)
	return m

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _scene_loaded and _find_node("Player_1") != null:
		_scene_loaded = true
		print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	if _scene_loaded and _reorg_count() >= 2:
		_done = true
		var max_scale := _max_reorg_scale()
		print("CLIENT_REORG_COUNT=%d max_scale=%.3f" % [_reorg_count(), max_scale])
		# M5-Politur: nach dem Split müssen beide Reorg-Bosse geschrumpft sein (< 0.95). Bleibt das
		# Original bei 1.0 → _rpc_set_scale fehlt/greift nicht (Original-Scale-Schrumpf nicht repliziert).
		if max_scale < 0.95:
			print("CLIENT_PASS clone_replicated=true scale_synced=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL Original-Scale nicht repliziert (max_scale=%.3f)" % max_scale)
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL only %d reorg bosses, loaded=%s" % [_reorg_count(), str(_scene_loaded)])
		_done = true
		get_tree().quit(1)

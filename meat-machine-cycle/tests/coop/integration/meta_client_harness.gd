extends Node
## Headless per-Client-Meta-Smoke — CLIENT (M5 #3). Setzt artefakt_sicherheitsausweis (+7 Armor)
## VOR dem Join → der Snapshot geht beim Connect an den Host. Port 9100.
const TIMEOUT := 55.0
const PORT := 9100
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/meta_client_harness.gd")).new()
		o._obs = true; o.name = "MetaClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	if MetaProgression: MetaProgression.artefakt_sicherheitsausweis = true
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING port=%d meta=sicherheitsausweis" % PORT)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	# Client haelt nur die Verbindung; die Verifikation macht der Host. Beendet sich nach Fenster.
	if _e > 12.0:
		_done = true; print("CLIENT_PASS meta_sent=true"); get_tree().quit(0)
	if _e > TIMEOUT:
		_done = true; print("CLIENT_FAIL timeout"); get_tree().quit(1)

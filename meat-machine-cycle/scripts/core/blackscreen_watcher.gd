## BlackscreenWatcher — Recovery-System für Blackscreen-Bugs.
## Läuft immer (PROCESS_MODE_ALWAYS), auch während Pause-States.
## Prüft periodisch ob Floor-Nodes und der Spieler korrekt gerendert werden.
## Erzwingt queue_redraw() auf allen Arena-Floor-Nodes (Gruppe "arena_floor").
## Stellt Player-Sichtbarkeit wieder her wenn sie unerwartet false ist.
##
## LOAD-404: Intervall von 3s auf 8s erhöht. Der periodische Floor-Redraw-Sweep
## (Gruppen-Walk + queue_redraw über alle Floor-Nodes) ist reine Idle-Last; ein
## Blackscreen ist ein persistenter Zustand, kein transientes 1-Frame-Event —
## eine Recovery-Latenz von max. 8s statt 3s ist für ein Sicherheitsnetz akzeptabel
## und reduziert die Idle-Last deutlich. Erkennung/Recovery bleiben unverändert.
extends Node

const CHECK_INTERVAL: float = 8.0

var _timer: float = CHECK_INTERVAL  # sofort beim ersten Tick checken


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = CHECK_INTERVAL
	_recover()


func _recover() -> void:
	var tree := get_tree()
	if not tree:
		return

	## Alle Floor-Nodes zum Neuzeichnen zwingen (fängt Camera-Null-Recovery ab).
	for node in tree.get_nodes_in_group("arena_floor"):
		if is_instance_valid(node) and node is Node2D:
			(node as Node2D).queue_redraw()

	## Player-Sichtbarkeit prüfen und ggf. wiederherstellen.
	var players: Array = PlayerQueryCache.get_players() if PlayerQueryCache != null else tree.get_nodes_in_group("player")
	for node in players:
		if not is_instance_valid(node):
			continue
		var p := node as Node2D
		if not p:
			continue
		if not p.visible:
			push_warning("[BlackscreenWatcher] Player war invisible — wird wiederhergestellt")
			p.visible = true
		if p.modulate.a < 0.05:
			push_warning("[BlackscreenWatcher] Player modulate.a=%f — wird auf 1.0 gesetzt" % p.modulate.a)
			p.modulate.a = 1.0


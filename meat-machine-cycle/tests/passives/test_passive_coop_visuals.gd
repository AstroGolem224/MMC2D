extends RefCounted
## TDD: host-seitiges Verhalten der Koop-Passive-Visuals (in SP testbar — die reine
## Replikation an Clients deckt der 2-Peer-Smoke run_passive_repl_smoke.sh ab).
##  - JurgenTrap.visual_only schaltet die Schadenslogik ab (Client-Replikat rein visuell).
##  - FloatingCombatText baut im _ready einen Label mit dem gesetzten Text.
##  - FloatingCombatText.spawn() zeigt in SP lokal einen Text an.

const _TRAP := preload("res://scenes/passives/jurgen_trap.tscn")


func run(host: Node) -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- JurgenTrap: visual_only=true → KEINE Schadenslogik (area_entered nicht verbunden) ---
	var vt = _TRAP.instantiate()
	vt.visual_only = true
	host.add_child(vt)
	if not vt.area_entered.is_connected(vt._on_area_entered):
		passed += 1
	else:
		failures.append("JurgenTrap(visual_only): area_entered verbunden — Client-Replikat würde Schaden machen")
	vt.queue_free()

	# --- JurgenTrap: Host (default) → area_entered verbunden (Schaden aktiv) ---
	var ht = _TRAP.instantiate()
	host.add_child(ht)
	if ht.area_entered.is_connected(ht._on_area_entered):
		passed += 1
	else:
		failures.append("JurgenTrap(host): area_entered NICHT verbunden — Falle macht keinen Schaden")
	ht.queue_free()

	# --- FloatingCombatText: _ready baut einen Label mit dem Text ---
	var fct := FloatingCombatText.new()
	fct.text = "VERKLAGT!"
	host.add_child(fct)
	var lbl: Label = null
	for c in fct.get_children():
		if c is Label:
			lbl = c as Label
			break
	if lbl != null and lbl.text == "VERKLAGT!":
		passed += 1
	else:
		failures.append("FloatingCombatText._ready: kein Label mit Text 'VERKLAGT!'")
	fct.queue_free()

	# --- FloatingCombatText.spawn(): zeigt in SP lokal einen Text an ---
	var before := _count_floating(host.get_tree())
	FloatingCombatText.spawn(host, Vector2(10, 10), "AKTE GESCHLOSSEN", Color.RED, 20)
	var after := _count_floating(host.get_tree())
	if after > before:
		passed += 1
	else:
		failures.append("FloatingCombatText.spawn(): kein lokaler Text in der Szene (SP)")

	return {"passed": passed, "failed": failures.size(), "failures": failures}


func _count_floating(tree: SceneTree) -> int:
	var n := 0
	for node in tree.root.find_children("*", "Node2D", true, false):
		if node is FloatingCombatText:
			n += 1
	return n

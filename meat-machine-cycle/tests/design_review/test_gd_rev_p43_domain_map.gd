extends RefCounted
## GD-REV-2026-06-01 Phase 4 — P4.3: EventBus-Domänenkarte.
## Hält die Karte vollständig: JEDES in event_bus.gd definierte Signal muss in der
## Domänenkarte dokumentiert sein (sonst driftet die Doku). Lauf: bash tests/run_all.sh

const EVENT_BUS := "res://scripts/core/event_bus.gd"
const DOMAIN_MAP := "res://docs/eventbus_domain_map_2026-06-01.md"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	var bus_src := FileAccess.get_file_as_string(EVENT_BUS)
	var doc := FileAccess.get_file_as_string(DOMAIN_MAP)
	_ok(doc != "", "Domänenkarte nicht gefunden/leer: %s" % DOMAIN_MAP)

	var signals: Array[String] = []
	for line in bus_src.split("\n"):
		var t := line.strip_edges()
		if t.begins_with("signal "):
			var rest := t.substr(7)
			var name := rest.split("(")[0].strip_edges()
			if name != "":
				signals.append(name)

	_ok(signals.size() >= 40, "Unerwartet wenige Signale gefunden: %d" % signals.size())
	for s in signals:
		_ok(doc.contains("`%s`" % s), "Signal '%s' fehlt in der Domänenkarte" % s)

	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}

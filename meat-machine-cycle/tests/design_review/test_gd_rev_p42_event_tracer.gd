extends RefCounted
## GD-REV-2026-06-01 Phase 4 — P4.2: EventBus-Trace (Debug/QA).
## Ringbuffer (größenbegrenzt), Record-Format, Export-JSONL, Gating. Headless-sicher
## (Mechanik auf frischer Instanz, ohne EventBus-Verbindung). Lauf: bash tests/run_all.sh

const TRACER := "res://scripts/core/event_tracer.gd"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_ring_buffer_caps()
	_test_record_format()
	_test_clear()
	_test_export_jsonl()
	_test_gating()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _new_tracer() -> Object:
	var t = load(TRACER).new()
	t.set_tracing(true)
	t.clear_trace()
	return t


func _test_ring_buffer_caps() -> void:
	var t = _new_tracer()
	var cap: int = t.MAX_TRACE_EVENTS
	for i in range(cap + 50):
		t._record("sig_%d" % i, null)
	var trace: Array = t.get_trace()
	_ok(trace.size() == cap, "Ringbuffer cappt nicht: %d != %d" % [trace.size(), cap])
	# Älteste verworfen → erstes Element ist sig_50 (die ersten 50 fielen raus).
	_ok(String(trace[0].get("signal", "")) == "sig_50",
		"Ringbuffer verwirft nicht die ältesten Events (first=%s)" % trace[0].get("signal"))
	if t is Node: (t as Node).free()


func _test_record_format() -> void:
	var t = _new_tracer()
	t._record("room_entered", null)
	var e: Dictionary = t.get_trace()[0]
	_ok(e.has("signal") and e.has("ts") and e.has("run_id"),
		"Record-Format unvollständig: %s" % str(e.keys()))
	_ok(String(e["signal"]) == "room_entered", "signal falsch")
	if t is Node: (t as Node).free()


func _test_clear() -> void:
	var t = _new_tracer()
	t._record("a", null); t._record("b", null)
	t.clear_trace()
	_ok(t.get_trace().is_empty(), "clear_trace leert den Buffer nicht")
	if t is Node: (t as Node).free()


func _test_export_jsonl() -> void:
	var t = _new_tracer()
	t._record("run_started", null)
	t._record("room_entered", null)
	var path := "user://test_event_trace.jsonl"
	var ok: bool = t.export_trace(path)
	_ok(ok, "export_trace meldete Fehler")
	var raw := FileAccess.get_file_as_string(path)
	var lines := raw.strip_edges().split("\n")
	_ok(lines.size() == 2, "Export-JSONL hat %d Zeilen, erwartet 2" % lines.size())
	var first: Variant = JSON.parse_string(lines[0])
	_ok(typeof(first) == TYPE_DICTIONARY and String(first.get("signal", "")) == "run_started",
		"Export-Zeile nicht parsebar / falsch")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if t is Node: (t as Node).free()


func _test_gating() -> void:
	var t = load(TRACER).new()
	t.set_tracing(false)
	t.clear_trace()
	t._record("ignored", null)
	_ok(t.get_trace().is_empty(), "Bei deaktiviertem Tracing dürfen keine Events aufgezeichnet werden")
	_ok(not t.is_tracing(), "is_tracing() sollte false sein")
	t.set_tracing(true)
	_ok(t.is_tracing(), "is_tracing() sollte true sein")
	# In Debug-Builds ist Tracing standardmäßig aktiv.
	_ok(t._compute_enabled() == true, "_compute_enabled() sollte im Debug-Build true sein")
	if t is Node: (t as Node).free()

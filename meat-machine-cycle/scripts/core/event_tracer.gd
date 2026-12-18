## EventTracer — GD-REV P4.2 / GD-006.
## Debug/QA-only Ringbuffer-Trace aller EventBus-Emissionen (Signalname, Zeit, Run-ID).
## Macht Kausalitätsketten nachvollziehbar (z.B. Raumwahl → Arena-Wechsel) und exportiert
## sie für Bug-Reports. Im Release-Build (kein Debug, kein "qa"-Feature) wird NICHTS verbunden
## → kein Laufzeit-Overhead. Verbindet sich arity-basiert (Muster aus bug_reporter.gd).
## Autoload-Name: EventTracer.
extends Node

const MAX_TRACE_EVENTS: int = 256
const EXPORT_PATH: String = "user://bug_reports/event_trace.jsonl"

var _enabled: bool = false
var _connected: bool = false
var _bus_connections: Array[Array] = []
var _buf: Array = []
var _head: int = 0
var _count: int = 0


func _ready() -> void:
	_enabled = _compute_enabled()
	if _enabled and is_instance_valid(EventBus):
		_connect_all()


func _exit_tree() -> void:
	_enabled = false
	_disconnect_all()
	clear_trace()


## Tracing aktiv in Debug-Builds oder QA-Builds (Feature-Tag "qa").
func _compute_enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("qa")


func is_tracing() -> bool:
	return _enabled


func set_tracing(value: bool) -> void:
	_enabled = value
	if _enabled and not _connected and is_instance_valid(EventBus):
		_connect_all()


func _connect_all() -> void:
	if _connected or not is_instance_valid(EventBus):
		return
	_connected = true
	for sig_dict in EventBus.get_signal_list():
		var sig_name: String = sig_dict["name"]
		if sig_name.begins_with("_") or sig_name in ["script_changed", "property_list_changed"]:
			continue
		var arity: int = (sig_dict.get("args", []) as Array).size()
		var cb: Callable
		match arity:
			0: cb = _rec0.bind(sig_name)
			1: cb = _rec1.bind(sig_name)
			2: cb = _rec2.bind(sig_name)
			3: cb = _rec3.bind(sig_name)
			_: cb = _recn.bind(sig_name)
		EventBus.connect(sig_name, cb)
		_bus_connections.append([sig_name, cb])


func _disconnect_all() -> void:
	if is_instance_valid(EventBus):
		for pair in _bus_connections:
			var sig_name: String = pair[0]
			var cb: Callable = pair[1]
			if EventBus.has_signal(sig_name) and EventBus.is_connected(sig_name, cb):
				EventBus.disconnect(sig_name, cb)
	_bus_connections.clear()
	_connected = false


func _rec0(n: String) -> void: _record(n, null)
func _rec1(_a, n: String) -> void: _record(n, null)
func _rec2(_a, _b, n: String) -> void: _record(n, null)
func _rec3(_a, _b, _c, n: String) -> void: _record(n, null)
func _recn(n: String) -> void: _record(n, null)


func _record(signal_name: String, _args: Variant) -> void:
	if not _enabled:
		return
	var entry := {
		"signal": signal_name,
		"ts": Time.get_ticks_msec(),
		"run_id": RunManager.run_id if is_instance_valid(RunManager) else -1,
	}
	# O(1) Ringbuffer: harte Obergrenze ohne O(N) pop_front()-Shift.
	if _count < MAX_TRACE_EVENTS:
		if _buf.size() < MAX_TRACE_EVENTS:
			_buf.append(entry)
		else:
			_buf[_count] = entry
		_count += 1
	else:
		_buf[_head] = entry
		_head = (_head + 1) % MAX_TRACE_EVENTS


func get_trace() -> Array:
	if _count == 0:
		return []
	if _head == 0:
		return _buf.slice(0, _count)
	var out: Array = _buf.slice(_head, _count)
	out.append_array(_buf.slice(0, _head))
	return out


func clear_trace() -> void:
	_buf.clear()
	_head = 0
	_count = 0


## Schreibt den aktuellen Trace als begrenztes JSONL (für Bug-Reports). true bei Erfolg.
func export_trace(path: String = EXPORT_PATH) -> bool:
	var dir := path.get_base_dir()
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("[EventTracer] Konnte Trace nicht schreiben: %s" % path)
		return false
	for e in get_trace():
		f.store_line(JSON.stringify(e))
	f.close()
	return true

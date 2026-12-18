## BugReporter — Sammelt EventBus-Trace + Game-State-Snapshot,
## hängt Bug-Reports an bug_reports.md an.
## Ring-Buffer mit Coalescing: gleiche Signal-ID innerhalb 250ms → counter++.
extends Node

const RING_SIZE := 256
const COALESCE_WINDOW_MS := 250
const TRACE_WINDOW_MS := 10_000

const REPORTS_FILE_USER := "user://bug_reports.md"
const SCREENSHOT_DIR_USER := "user://bug_screenshots/"
const REPORTS_FILE_RES := "res://docs/bug_reports/bug_reports.md"
const SCREENSHOT_DIR_RES := "res://docs/bug_reports/screenshots/"

## Per-hit combat micro-signals that flood the 256-slot trace ring in <0.5s and add
## unnecessary per-hit GDScript callback churn without helping bug diagnosis.
const _IGNORED_HOT_SIGNALS: Dictionary = {
	"player_enemy_damage_context": true,
	"damage_dealt": true,
	"enemy_damaged": true,
}

var _ring_ts: PackedInt64Array
var _ring_sig: PackedInt32Array
var _ring_args: Array
var _ring_count: PackedInt32Array
var _last_slot_by_sig: PackedInt32Array
var _head: int = 0
var _filled: int = 0

var _signal_names: PackedStringArray
var _signal_arity: PackedInt32Array

var _session_id: String
var _bug_counter: int = 0
var _run_started_at_msec: int = -1
var _biome_started_at_msec: int = -1
var _last_biome_index: int = -1
var _pending_screenshot: Image = null
var _frozen_trace: Array[String] = []
var _frozen_snapshot: Dictionary = {}
var _death_trace_snapshot: Array[String] = []
var _last_death_source: String = ""
var _bus_connections: Array[Array] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_session_id = _generate_session_id()
	_init_ring()
	_connect_event_bus()
	_connect_run_hooks()
	_bug_counter = _count_existing_bugs()


func _exit_tree() -> void:
	if is_instance_valid(EventBus):
		for pair in _bus_connections:
			var sig_name: String = pair[0]
			var cb: Callable = pair[1]
			if EventBus.has_signal(sig_name) and EventBus.is_connected(sig_name, cb):
				EventBus.disconnect(sig_name, cb)
		if EventBus.run_started.is_connected(_on_run_started):
			EventBus.run_started.disconnect(_on_run_started)
		if EventBus.room_entered.is_connected(_on_room_entered):
			EventBus.room_entered.disconnect(_on_room_entered)
		if EventBus.player_died.is_connected(_on_player_died):
			EventBus.player_died.disconnect(_on_player_died)
	_bus_connections.clear()


func _init_ring() -> void:
	_ring_ts = PackedInt64Array()
	_ring_ts.resize(RING_SIZE)
	_ring_sig = PackedInt32Array()
	_ring_sig.resize(RING_SIZE)
	_ring_sig.fill(-1)
	_ring_count = PackedInt32Array()
	_ring_count.resize(RING_SIZE)
	_ring_args = []
	_ring_args.resize(RING_SIZE)
	_last_slot_by_sig = PackedInt32Array()


func _connect_event_bus() -> void:
	if not is_instance_valid(EventBus):
		return
	for sig_dict in EventBus.get_signal_list():
		var sig_name: String = sig_dict["name"]
		if sig_name.begins_with("_") or sig_name in ["script_changed", "property_list_changed"]:
			continue
		if _IGNORED_HOT_SIGNALS.has(sig_name):
			continue
		var arity: int = (sig_dict.get("args", []) as Array).size()
		var sig_id := _signal_names.size()
		_signal_names.append(sig_name)
		_signal_arity.append(arity)
		_last_slot_by_sig.append(-1)
		var cb: Callable
		match arity:
			0: cb = _rec0.bind(sig_id)
			1: cb = _rec1.bind(sig_id)
			2: cb = _rec2.bind(sig_id)
			3: cb = _rec3.bind(sig_id)
			_: cb = _rec_n.bind(sig_id)
		EventBus.connect(sig_name, cb)
		_bus_connections.append([sig_name, cb])


func _rec0(sig_id: int) -> void:
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, null)

func _rec1(a, sig_id: int) -> void:
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, _sanitize_arg(a))

func _rec2(a, b, sig_id: int) -> void:
	# Coalesce ZUERST prüfen — bei hochfrequenten Wiederholungen (z.B. enemy_killed, weapon_fired)
	# kein frisches [a, b]-Array pro Emission allozieren (GC-Churn, auch im Release).
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, [_sanitize_arg(a), _sanitize_arg(b)])

func _rec3(a, b, c, sig_id: int) -> void:
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, [_sanitize_arg(a), _sanitize_arg(b), _sanitize_arg(c)])

func _rec_n(sig_id: int) -> void:
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, null)


## Konvertiert flüchtige Node-Referenzen direkt beim Aufzeichnen in leichtgewichtige
## Namen — verhindert "<Freed Object>" im Trace und vermeidet gehaltene Node-Referenzen.
func _sanitize_arg(v: Variant) -> Variant:
	if typeof(v) == TYPE_NIL:
		return null
	if typeof(v) == TYPE_OBJECT:
		if not is_instance_valid(v):
			return "<freed>"
		if v is Node:
			return str((v as Node).name)
		if v is Resource:
			var r := v as Resource
			return r.resource_path.get_file() if r.resource_path != "" else "Resource"
	return v


## Per-Signal O(1)-Coalescing innerhalb des Coalesce-Fensters — funktioniert auch wenn
## mehrere hochfrequente Signale (z.B. weapon_fired, enemy_killed, xp_gem_collected)
## alternierend feuern, statt bei jedem Wechsel den Ring-Buffer zu fluten.
func _try_coalesce(sig_id: int) -> bool:
	if _filled == 0 or sig_id < 0 or sig_id >= _last_slot_by_sig.size():
		return false
	var slot: int = _last_slot_by_sig[sig_id]
	if slot < 0 or _ring_sig[slot] != sig_id:
		return false
	var now := Time.get_ticks_msec()
	if now - _ring_ts[slot] <= COALESCE_WINDOW_MS:
		_ring_count[slot] += 1
		_ring_ts[slot] = now
		return true
	return false


func _record(sig_id: int, args: Variant) -> void:
	if _try_coalesce(sig_id):
		return
	_record_new(sig_id, args)


func _record_new(sig_id: int, args: Variant) -> void:
	_ring_ts[_head] = Time.get_ticks_msec()
	_ring_sig[_head] = sig_id
	_ring_args[_head] = args
	_ring_count[_head] = 1
	if sig_id >= 0 and sig_id < _last_slot_by_sig.size():
		_last_slot_by_sig[sig_id] = _head
	_head = (_head + 1) % RING_SIZE
	_filled = min(_filled + 1, RING_SIZE)


func _connect_run_hooks() -> void:
	if not is_instance_valid(EventBus):
		return
	EventBus.run_started.connect(_on_run_started)
	EventBus.room_entered.connect(_on_room_entered)
	EventBus.player_died.connect(_on_player_died)


func _on_run_started() -> void:
	_run_started_at_msec = Time.get_ticks_msec()
	_biome_started_at_msec = _run_started_at_msec
	_last_biome_index = -1
	_death_trace_snapshot.clear()
	_last_death_source = ""


func _on_player_died() -> void:
	_last_death_source = RunManager.last_damage_source if is_instance_valid(RunManager) else ""
	_death_trace_snapshot = _dump_trace(false)


func _on_room_entered(room_index: int, _room_type: String) -> void:
	var idx: int = RunManager.selected_biome_index if (is_instance_valid(RunManager) and "selected_biome_index" in RunManager) else room_index
	if idx != _last_biome_index:
		_biome_started_at_msec = Time.get_ticks_msec()
		_last_biome_index = idx


func _generate_session_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%04x" % (rng.randi() & 0xFFFF)


func _count_existing_bugs() -> int:
	var path := _path_for_reports()
	if not FileAccess.file_exists(path):
		return 0
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var max_bug := 0
	var re := RegEx.new()
	re.compile("^## Bug #(\\d+)")
	while not f.eof_reached():
		var line := f.get_line()
		var m := re.search(line)
		if m:
			max_bug = max(max_bug, m.get_string(1).to_int())
	f.close()
	return max_bug


func _path_for_reports() -> String:
	return REPORTS_FILE_RES if OS.has_feature("editor") else REPORTS_FILE_USER


func _path_for_screenshots() -> String:
	return SCREENSHOT_DIR_RES if OS.has_feature("editor") else SCREENSHOT_DIR_USER


## ─────────────────────────────────────────────────────────────────
## SNAPSHOT — Game-State zum Submit-Zeitpunkt
## ─────────────────────────────────────────────────────────────────

## Sammelt alle relevanten Game-State-Felder als Dictionary.
## Kein Crash wenn Run nicht aktiv — Felder werden "n/a".
func _collect_snapshot() -> Dictionary:
	var snap := {}
	snap["build"] = ProjectSettings.get_setting("application/config/version", "?")
	snap["session"] = _session_id
	var os_ver: String = OS.get_version().replace("\n", " ").strip_edges()
	snap["os"] = "%s · %s" % [OS.get_distribution_name(), os_ver]
	snap["display_server"] = DisplayServer.get_name()
	snap["gpu"] = _gpu_string()
	snap["renderer"] = ProjectSettings.get_setting("rendering/renderer/rendering_method", "?")
	var win_size := DisplayServer.window_get_size()
	snap["resolution"] = "%dx%d" % [win_size.x, win_size.y]
	snap["vsync"] = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED

	if _run_started_at_msec >= 0:
		snap["run_time"] = _fmt_duration(Time.get_ticks_msec() - _run_started_at_msec)
		snap["biome_time"] = _fmt_duration(Time.get_ticks_msec() - _biome_started_at_msec)
	else:
		snap["run_time"] = "n/a"
		snap["biome_time"] = "n/a"

	var rm_ok := is_instance_valid(RunManager)
	snap["biome_scene"] = str(RunManager.get("selected_biome_scene")) if rm_ok else "n/a"
	snap["arena_index"] = RunManager.get("arena_index") if rm_ok else -1
	snap["character_id"] = str(RunManager.get("selected_character_id")) if rm_ok else "n/a"
	snap["xp_level"] = RunManager.get("xp_level") if rm_ok else 0
	snap["xp_current"] = RunManager.get("xp_current") if rm_ok else 0
	snap["scrap"] = RunManager.get("scrap") if rm_ok else 0
	var dsrc: String = str(RunManager.last_damage_source) if rm_ok else ""
	if dsrc.is_empty():
		dsrc = _last_death_source
	snap["death_source"] = dsrc

	var p: Node2D = PlayerQueryCache.get_local_player() if is_instance_valid(PlayerQueryCache) else null
	if is_instance_valid(p):
		var hc = p.get_node_or_null("HealthComponent")
		if hc and "current_hp" in hc and "max_hp" in hc:
			snap["hp"] = "%.0f/%.0f" % [hc.current_hp, hc.max_hp]
		else:
			snap["hp"] = "n/a"
		if "global_position" in p:
			var pos: Vector2 = p.global_position
			snap["position"] = "(%.1f, %.1f)" % [pos.x, pos.y]
		else:
			snap["position"] = "n/a"
		snap["weapons"] = _collect_weapons(p)
		snap["passives"] = _collect_passives(p)
	else:
		snap["hp"] = "n/a"
		snap["position"] = "n/a"
		snap["weapons"] = [] as Array[String]
		snap["passives"] = [] as Array[String]
	return snap


func _gpu_string() -> String:
	var info := OS.get_video_adapter_driver_info()
	if info.size() >= 2:
		return "%s %s" % [info[0], info[1]]
	return RenderingServer.get_video_adapter_name()


func _fmt_duration(ms: int) -> String:
	@warning_ignore("integer_division")
	var s := ms / 1000
	@warning_ignore("integer_division")
	return "%02d:%02d" % [s / 60, s % 60]


func _collect_weapons(player: Node) -> Array[String]:
	var out: Array[String] = []
	var wm = player.get_node_or_null("WeaponManager")
	if wm == null or not "_weapons" in wm:
		return out
	for w in wm._weapons:
		if not is_instance_valid(w):
			continue
		var id: String = ""
		if "weapon_id" in w:
			id = str(w.weapon_id)
		elif w is Node:
			id = (w as Node).name
		if id != "":
			out.append(id)
	return out


func _collect_passives(player: Node) -> Array[String]:
	var out: Array[String] = []
	if not "_passive" in player or not is_instance_valid(player._passive):
		return out
	var pas = player._passive
	if "passive_id" in pas:
		out.append(str(pas.passive_id))
	elif pas is Object and pas.get_script() != null:
		out.append(pas.get_script().resource_path.get_file().get_basename())
	return out


## ─────────────────────────────────────────────────────────────────
## TRACE — Letzte 10s Events aus dem Ring-Buffer
## ─────────────────────────────────────────────────────────────────

## Liefert die Events der letzten TRACE_WINDOW_MS als formatierte Strings.
func _dump_trace(allow_death_fallback: bool = true) -> Array[String]:
	var out: Array[String] = []
	if _filled > 0:
		var now := Time.get_ticks_msec()
		for i in _filled:
			var idx := (_head - 1 - i + RING_SIZE) % RING_SIZE
			var ts: int = _ring_ts[idx]
			var age_ms: int = now - ts
			if age_ms > TRACE_WINDOW_MS:
				continue
			var sig_id: int = _ring_sig[idx]
			var sig_name: String = _signal_names[sig_id] if sig_id >= 0 and sig_id < _signal_names.size() else "?"
			var cnt: int = _ring_count[idx]
			var args = _ring_args[idx]
			var args_str := _fmt_args(args)
			var cnt_str := " ×%d" % cnt if cnt > 1 else ""
			out.append("- T-%.1fs  %s%s%s" % [age_ms / 1000.0, sig_name, cnt_str, args_str])
	if out.is_empty() and allow_death_fallback and not _death_trace_snapshot.is_empty():
		var fallback: Array[String] = ["- [Todes-Snapshot — letzte 10 s vor player_died]"]
		fallback.append_array(_death_trace_snapshot)
		return fallback
	return out


func _fmt_args(args: Variant) -> String:
	if args == null:
		return ""
	if args is Array:
		var parts: Array[String] = []
		for a in args:
			parts.append(_short_repr(a))
		return "  (" + ", ".join(parts) + ")"
	return "  (" + _short_repr(args) + ")"


func _short_repr(v: Variant) -> String:
	if typeof(v) == TYPE_NIL:
		return "null"
	if typeof(v) == TYPE_OBJECT:
		if not is_instance_valid(v):
			return "<freed>"
		if v is Node:
			return (v as Node).name
		if v is Resource:
			var r := v as Resource
			return r.resource_path.get_file() if r.resource_path != "" else "Resource"
	if v is Vector2:
		var vec := v as Vector2
		return "(%.0f,%.0f)" % [vec.x, vec.y]
	if v is Dictionary:
		return "{…%d}" % (v as Dictionary).size()
	if v is Array:
		return "[…%d]" % (v as Array).size()
	var s := str(v)
	return s if s.length() <= 40 else s.substr(0, 37) + "..."


## ─────────────────────────────────────────────────────────────────
## SUBMIT — Öffentliche API, Markdown-Build und File-Append
## ─────────────────────────────────────────────────────────────────

## Öffentliche API. Schreibt einen Bug-Report (lokal) und stößt Cloud-Upload an.
## Returns: { "ok": bool, "bug_id": int, "path": String, "screenshot": String }
func submit_report(description: String, severity: String, attach_screenshot: bool, tester_name: String = "") -> Dictionary:
	_bug_counter += 1
	var bug_id := _bug_counter
	var snap: Dictionary = _frozen_snapshot if not _frozen_snapshot.is_empty() else _collect_snapshot()
	var trace: Array = _frozen_trace if _frozen_trace.size() > 0 or not _frozen_snapshot.is_empty() else _dump_trace()

	# Screenshot-Bytes für den Cloud-Upload, BEVOR _pending_screenshot verworfen wird.
	var screenshot_bytes := PackedByteArray()
	if attach_screenshot and _pending_screenshot != null:
		screenshot_bytes = _pending_screenshot.save_png_to_buffer()

	var screenshot_filename := ""
	if attach_screenshot:
		if _pending_screenshot != null:
			screenshot_filename = _save_pending_screenshot(bug_id)
		else:
			screenshot_filename = _take_screenshot_now(bug_id)
			if screenshot_filename != "":
				var vp := get_viewport()
				var tex := vp.get_texture() if vp != null else null
				var img := tex.get_image() if tex != null else null
				if img != null:
					screenshot_bytes = img.save_png_to_buffer()

	var md := _build_markdown(bug_id, description, severity, snap, trace, screenshot_filename)
	var ok := _append_to_file(md)
	if not ok:
		_bug_counter -= 1
		return {"ok": false, "bug_id": -1, "path": _path_for_reports(), "screenshot": ""}

	# Cloud-Upload anstoßen (best effort, async). Lokales Markdown bleibt Source-of-Truth.
	# Node-Referenz statt bare Global `BugUploader`: dieser Autoload wird NACH BugReporter
	# geladen, der globale Name ist beim Kompilieren von bug_reporter.gd evtl. noch nicht
	# registriert (Parse Error "not declared"). Untyped + duck-typed Call ist order-robust.
	var uploader = get_node_or_null("/root/BugUploader")
	if uploader != null:
		var payload := _build_payload(description, severity, tester_name, snap, trace)
		uploader.enqueue(payload, screenshot_bytes)

	_frozen_trace = []
	_frozen_snapshot = {}
	_pending_screenshot = null
	return {"ok": true, "bug_id": bug_id, "path": _path_for_reports(), "screenshot": screenshot_filename}


## Baut das JSON-Payload-Dict für Supabase aus Snapshot + Eingaben.
func _build_payload(description: String, severity: String, tester_name: String, snap: Dictionary, trace: Array) -> Dictionary:
	return {
		"severity": severity,
		"description": description,
		"tester_name": tester_name,
		"build": str(snap.get("build", "?")),
		"session": str(snap.get("session", "")),
		"os": str(snap.get("os", "")),
		"display_server": str(snap.get("display_server", "")),
		"gpu": str(snap.get("gpu", "")),
		"renderer": str(snap.get("renderer", "")),
		"resolution": str(snap.get("resolution", "")),
		"vsync": bool(snap.get("vsync", false)),
		"run_time": str(snap.get("run_time", "")),
		"biome_time": str(snap.get("biome_time", "")),
		"biome_scene": str(snap.get("biome_scene", "")),
		"arena_index": int(snap.get("arena_index", -1)),
		"character_id": str(snap.get("character_id", "")),
		"xp_level": int(snap.get("xp_level", 0)),
		"xp_current": int(snap.get("xp_current", 0)),
		"scrap": int(snap.get("scrap", 0)),
		"hp": str(snap.get("hp", "")),
		"position": str(snap.get("position", "")),
		"weapons": snap.get("weapons", []),
		"passives": snap.get("passives", []),
		"trace": trace,
	}


func _build_markdown(bug_id: int, desc: String, severity: String, snap: Dictionary, trace: Array, screenshot: String) -> String:
	var ts := Time.get_datetime_string_from_system()
	var lines: Array[String] = []
	lines.append("## Bug #%d — %s" % [bug_id, ts])
	lines.append("**Severity:** %s" % severity)
	lines.append("**Status:** open")
	lines.append("**Build:** %s · session %s" % [str(snap["build"]), snap["session"]])
	lines.append("**System:** %s · %s · %s" % [snap["os"], snap["display_server"], snap["gpu"]])
	lines.append("**Renderer:** %s · VSync %s · Resolution %s" % [snap["renderer"], "on" if snap["vsync"] else "off", snap["resolution"]])
	lines.append("")
	lines.append("### Run-Kontext")
	lines.append("- **Biome:** %s (Arena %s)" % [snap["biome_scene"], str(snap["arena_index"])])
	lines.append("- **Run-Zeit:** %s · **Biom-Zeit:** %s" % [snap["run_time"], snap["biome_time"]])
	lines.append("- **Char:** %s · **Level:** %d · **XP:** %d" % [snap["character_id"], snap["xp_level"], snap["xp_current"]])
	lines.append("- **HP:** %s · **Coins:** %d" % [snap["hp"], snap["scrap"]])
	var dsrc: String = str(snap.get("death_source", ""))
	if not dsrc.is_empty():
		lines.append("- **Letzte Schadensquelle / Killer:** %s" % dsrc)
	var weapons_arr: Array = snap["weapons"]
	var passives_arr: Array = snap["passives"]
	lines.append("- **Aktive Waffen:** %s" % (", ".join(weapons_arr) if weapons_arr.size() > 0 else "(keine)"))
	lines.append("- **Passives:** %s" % (", ".join(passives_arr) if passives_arr.size() > 0 else "(keine)"))
	lines.append("- **Position:** %s" % snap["position"])
	lines.append("")
	lines.append("### Beschreibung")
	for desc_line in desc.split("\n"):
		lines.append("> %s" % desc_line)
	lines.append("")
	lines.append("### Letzte 10 s Events (jüngste zuerst)")
	if trace.size() == 0:
		lines.append("(keine Events im Trace-Fenster)")
	else:
		for t in trace:
			lines.append(t)
	lines.append("")
	if screenshot != "":
		lines.append("### Screenshot")
		lines.append("![Bug %d](screenshots/%s)" % [bug_id, screenshot])
		lines.append("")
	lines.append("### Prompt für AI-Fix")
	lines.append(_build_ai_prompt(desc, severity, snap))
	lines.append("")
	lines.append("---")
	lines.append("")
	return "\n".join(lines)


func _build_ai_prompt(desc: String, severity: String, snap: Dictionary) -> String:
	var weapons_arr: Array = snap["weapons"]
	var weapons_list: String = ", ".join(weapons_arr) if weapons_arr.size() > 0 else "keine"
	var desc_inline := desc.replace("\n", " ").strip_edges()
	var blocks: Array[String] = []
	var line1 := "Du arbeitest am Godot-4-Roguelite \"Meat Machine Cycle\". "
	line1 += "Reproduzierter Bug Severity=%s: \"%s\". " % [severity, desc_inline]
	line1 += "Game-State zum Bug-Zeitpunkt: Biom=%s Arena %s, Char=%s Lv%d, " % [snap["biome_scene"], str(snap["arena_index"]), snap["character_id"], snap["xp_level"]]
	line1 += "aktive Waffen=[%s], Position=%s. " % [weapons_list, snap["position"]]
	line1 += "Event-Trace und System-Info siehe Markdown-Block oben."
	blocks.append(line1)
	blocks.append("Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.")
	blocks.append("Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.")
	var out_lines: Array[String] = []
	for b in blocks:
		out_lines.append("> " + b)
		out_lines.append(">")
	# letzte leere `>` Zeile entfernen
	if out_lines.size() > 0 and out_lines[out_lines.size() - 1] == ">":
		out_lines.remove_at(out_lines.size() - 1)
	return "\n".join(out_lines)


func _append_to_file(content: String) -> bool:
	var path := _path_for_reports()
	var dir := path.get_base_dir()
	var abs_dir := ProjectSettings.globalize_path(dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var existed := FileAccess.file_exists(path)
	var f: FileAccess
	if existed:
		f = FileAccess.open(path, FileAccess.READ_WRITE)
		if f == null:
			DebugLogger.error("BugReporter", "Kann %s nicht öffnen (READ_WRITE)" % path)
			return false
		f.seek_end()
	else:
		f = FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			DebugLogger.error("BugReporter", "Kann %s nicht erstellen" % path)
			return false
		f.store_string("# MMC Bug Reports\n\nSession started: %s\n\n---\n\n" % Time.get_datetime_string_from_system())
	f.store_string(content)
	f.close()
	return true


## ─────────────────────────────────────────────────────────────────
## LIST / DELETE — vorhandene Bug-Reports verwalten
## ─────────────────────────────────────────────────────────────────

## Liefert eine Liste aller Bug-Reports in der Datei (id absteigend = neuste zuerst).
## Jeder Eintrag: { id, timestamp, severity, desc, screenshot, raw }
func list_bugs() -> Array:
	var parsed := _parse_bug_file()
	var bugs: Array = parsed["bugs"]
	bugs.sort_custom(func(a, b): return int(a["id"]) > int(b["id"]))
	return bugs


## Setzt das Status-Feld eines Bugs ("open" oder "fixed") und schreibt die
## Datei neu. Legacy-Bugs ohne Status-Feld bekommen die Zeile nach der
## Severity-Zeile injiziert. Returns true wenn der Bug gefunden wurde.
func set_bug_status(bug_id: int, new_status: String) -> bool:
	if new_status != "open" and new_status != "fixed":
		return false
	var parsed := _parse_bug_file()
	var bugs: Array = parsed["bugs"]
	var found := false
	for b in bugs:
		if int(b["id"]) != bug_id:
			continue
		var raw: String = String(b["raw"])
		var re := RegEx.new()
		re.compile("\\*\\*Status:\\*\\* (\\w+)")
		if re.search(raw):
			raw = re.sub(raw, "**Status:** " + new_status)
		else:
			# Legacy: keine Status-Zeile, nach Severity injizieren
			var sev_re := RegEx.new()
			sev_re.compile("(\\*\\*Severity:\\*\\* \\S+)")
			raw = sev_re.sub(raw, "$1\n**Status:** " + new_status)
		b["raw"] = raw
		b["status"] = new_status
		found = true
		break
	if not found:
		return false
	var path := _path_for_reports()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		DebugLogger.error("BugReporter", "Kann %s nicht zum Status-Rewrite öffnen" % path)
		return false
	f.store_string(String(parsed["header"]))
	for b in bugs:
		f.store_string(String(b["raw"]))
	f.close()
	return true


## Löscht einen Bug aus der Datei und (falls vorhanden) sein Screenshot-PNG.
## Returns true wenn der Bug gefunden und gelöscht wurde.
func delete_bug(bug_id: int) -> bool:
	var parsed := _parse_bug_file()
	var header: String = parsed["header"]
	var bugs: Array = parsed["bugs"]
	var kept: Array = []
	var deleted_screenshot: String = ""
	for b in bugs:
		if int(b["id"]) == bug_id:
			deleted_screenshot = String(b["screenshot"])
			continue
		kept.append(b)
	if kept.size() == bugs.size():
		return false

	var path := _path_for_reports()
	if kept.size() == 0:
		# Datei komplett leer → löschen statt nur Header zu hinterlassen
		var abs_path := ProjectSettings.globalize_path(path)
		DirAccess.remove_absolute(abs_path)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			DebugLogger.error("BugReporter", "Kann %s nicht zum Rewrite öffnen" % path)
			return false
		f.store_string(header)
		for b in kept:
			f.store_string(String(b["raw"]))
		f.close()

	if deleted_screenshot != "":
		var shot_path := _path_for_screenshots() + deleted_screenshot
		var abs_shot := ProjectSettings.globalize_path(shot_path)
		if FileAccess.file_exists(shot_path):
			DirAccess.remove_absolute(abs_shot)
	return true


func _parse_bug_file() -> Dictionary:
	var result := {"header": "", "bugs": [] as Array}
	var path := _path_for_reports()
	if not FileAccess.file_exists(path):
		return result
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return result
	var content := f.get_as_text()
	f.close()

	# Position-basierter Parser: finde alle "## Bug #"-Header-Positionen,
	# jeder Block geht von [pos[i] .. pos[i+1]) bzw. bis EOF.
	# So bleiben Newlines zwischen Blöcken erhalten — wichtig fürs Rewrite.
	var marker := "## Bug #"
	var positions: PackedInt32Array = []
	var search_from := 0
	while true:
		var p := content.find(marker, search_from)
		if p == -1:
			break
		# Nur Header-Treffer akzeptieren: am String-Anfang oder direkt nach Newline.
		if p == 0 or content[p - 1] == "\n":
			positions.append(p)
		search_from = p + marker.length()

	if positions.size() == 0:
		result["header"] = content
		return result

	result["header"] = content.substr(0, positions[0])
	for i in positions.size():
		var start: int = positions[i]
		var end: int = positions[i + 1] if i + 1 < positions.size() else content.length()
		var block_text := content.substr(start, end - start)
		var bug := _parse_bug_block(block_text)
		if int(bug.get("id", -1)) > 0:
			result["bugs"].append(bug)
	return result


func _parse_bug_block(text: String) -> Dictionary:
	var out := {}
	var re_id := RegEx.new()
	re_id.compile("^## Bug #(\\d+) — (\\S+)")
	var m_id := re_id.search(text)
	if m_id == null:
		return out
	out["id"] = m_id.get_string(1).to_int()
	out["timestamp"] = m_id.get_string(2)

	var re_sev := RegEx.new()
	re_sev.compile("\\*\\*Severity:\\*\\* (\\S+)")
	var m_sev := re_sev.search(text)
	out["severity"] = m_sev.get_string(1) if m_sev else "?"

	var re_status := RegEx.new()
	re_status.compile("\\*\\*Status:\\*\\* (\\w+)")
	var m_status := re_status.search(text)
	# Bugs ohne Status-Feld (legacy) gelten als "open"
	out["status"] = m_status.get_string(1) if m_status else "open"

	var re_desc := RegEx.new()
	re_desc.compile("### Beschreibung\\n> (.+)")
	var m_desc := re_desc.search(text)
	out["desc"] = m_desc.get_string(1) if m_desc else ""

	var re_shot := RegEx.new()
	re_shot.compile("!\\[Bug \\d+\\]\\(screenshots/([^)]+)\\)")
	var m_shot := re_shot.search(text)
	out["screenshot"] = m_shot.get_string(1) if m_shot else ""

	out["raw"] = text
	return out


## ─────────────────────────────────────────────────────────────────
## SCREENSHOT — Pre-Open-Cache + Live-Fallback
## ─────────────────────────────────────────────────────────────────

## Wird von MMCOptions.open() aufgerufen, bevor das Menü sichtbar wird.
## Friert Screenshot UND Event-Trace UND Snapshot ein, damit der Bug-Report
## den Zustand zum ESC-Zeitpunkt zeigt — nicht zum Submit-Zeitpunkt
## (User braucht oft 30+s zum Tippen).
func capture_pre_open_screenshot() -> void:
	if DisplayServer.get_name() != "headless":
		var vp := get_viewport()
		if vp != null:
			var tex := vp.get_texture()
			if tex != null:
				_pending_screenshot = tex.get_image()
	_frozen_trace = _dump_trace()
	_frozen_snapshot = _collect_snapshot()


func _save_pending_screenshot(bug_id: int) -> String:
	if _pending_screenshot == null:
		return ""
	var fname := _screenshot_filename(bug_id)
	var dir := _path_for_screenshots()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var err := _pending_screenshot.save_png(dir + fname)
	if err != OK:
		DebugLogger.warn("BugReporter", "Screenshot save failed: %d" % err)
		return ""
	return fname


func _take_screenshot_now(bug_id: int) -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var vp := get_viewport()
	if vp == null:
		return ""
	var tex := vp.get_texture()
	if tex == null:
		return ""
	var img := tex.get_image()
	if img == null:
		return ""
	var fname := _screenshot_filename(bug_id)
	var dir := _path_for_screenshots()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var err := img.save_png(dir + fname)
	if err != OK:
		DebugLogger.warn("BugReporter", "Live screenshot save failed: %d" % err)
		return ""
	return fname


func _screenshot_filename(bug_id: int) -> String:
	var ts := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	return "bug_%03d_%s.png" % [bug_id, ts]

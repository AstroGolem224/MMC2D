## BugFetcher — Editor/Dev-only Lese-/Schreibzugriff auf die Supabase bugs-Tabelle.
## Liest den privilegierten service-role-key aus res://tools/.env (gitignored,
## NICHT im Export). Disabled in exportierten Builds via OS.has_feature("editor").
## Seriell (ein HTTPRequest gleichzeitig), Muster wie bug_uploader.gd.
extends Node

const ENV_PATH := "res://tools/.env"

var _url: String = ""
var _key: String = ""
var _enabled: bool = false
var _busy: bool = false
var _http: HTTPRequest


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_load_env()


func _exit_tree() -> void:
	if is_instance_valid(_http):
		_http.cancel_request()
	_busy = false


## Parst res://tools/.env (KEY=VALUE). Aktiviert nur im Editor mit gültigem Key+URL.
func _load_env() -> void:
	if not OS.has_feature("editor"):
		return
	if not FileAccess.file_exists(ENV_PATH):
		return
	var f := FileAccess.open(ENV_PATH, FileAccess.READ)
	if f == null:
		return
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#") or not ("=" in line):
			continue
		var idx := line.find("=")
		var k := line.substr(0, idx).strip_edges()
		var v := line.substr(idx + 1).strip_edges()
		if k == "SUPABASE_URL":
			_url = v.rstrip("/")
		elif k == "SUPABASE_SERVICE_KEY":
			_key = v
	f.close()
	_enabled = _url != "" and _key != "" and not _key.begins_with("<")


func is_enabled() -> bool:
	return _enabled


func _auth_headers(extra: Array) -> Array:
	var h := ["apikey: %s" % _key, "Authorization: Bearer %s" % _key]
	h.append_array(extra)
	return h


## GET der bugs-Tabelle (neuste zuerst). Array von Dictionaries, [] bei Fehler.
func fetch_bugs() -> Array:
	if not _enabled or _busy or not is_instance_valid(_http) or not is_inside_tree():
		return []
	_busy = true
	var endpoint := "%s/rest/v1/bugs?order=created_at.desc&select=*" % _url
	var err := _http.request(endpoint, _auth_headers(["Accept: application/json"]), HTTPClient.METHOD_GET)
	if err != OK:
		_busy = false
		return []
	var res = await _http.request_completed
	if not is_instance_valid(self):
		return []
	if not is_inside_tree() or not (res is Array) or (res as Array).size() < 4:
		_busy = false
		return []
	_busy = false
	var req_result: int = int(res[0])
	if req_result != HTTPRequest.RESULT_SUCCESS:
		DebugLogger.warn("BugFetcher", "fetch_bugs HTTPResult %d" % req_result)
		return []
	var code: int = int(res[1])
	if code < 200 or code >= 300:
		DebugLogger.warn("BugFetcher", "fetch_bugs Status %d" % code)
		return []
	var parsed = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if typeof(parsed) != TYPE_ARRAY:
		return []
	return parsed


## PATCH des Status einer DB-Zeile. status = "open"|"fixed". true bei 2xx.
func set_status(id: String, status: String) -> bool:
	if not _enabled or (status != "open" and status != "fixed") or id.is_empty():
		return false
	if _busy or not is_instance_valid(_http) or not is_inside_tree():
		return false
	_busy = true
	var endpoint := "%s/rest/v1/bugs?id=eq.%s" % [_url, id.uri_encode()]
	var headers := _auth_headers(["Content-Type: application/json", "Prefer: return=minimal"])
	var body := JSON.stringify({"status": status})
	var err := _http.request(endpoint, headers, HTTPClient.METHOD_PATCH, body)
	if err != OK:
		_busy = false
		return false
	var res = await _http.request_completed
	if not is_instance_valid(self):
		return false
	if not is_inside_tree() or not (res is Array) or (res as Array).size() < 4:
		_busy = false
		return false
	_busy = false
	var req_result: int = int(res[0])
	if req_result != HTTPRequest.RESULT_SUCCESS:
		DebugLogger.warn("BugFetcher", "set_status HTTPResult %d" % req_result)
		return false
	var code: int = int(res[1])
	if code < 200 or code >= 300:
		DebugLogger.warn("BugFetcher", "set_status Status %d" % code)
		return false
	return true


## ─────────────────────────────────────────────────────────────────
## MARKDOWN-SYNC — neue DB-Bugs ans lokale bug_reports.md anhängen.
## WICHTIG: Block-Format MUSS synchron zu tools/bug_pull.py:build_markdown_block bleiben.
## ─────────────────────────────────────────────────────────────────

## Hängt neue Bugs (Dedup über <!-- remote:<uuid> -->) ans bug_reports.md.
## Returns Anzahl neu hinzugefügter Bugs.
func sync_to_markdown(bugs: Array) -> int:
	if bugs.is_empty() or not is_instance_valid(BugReporter):
		return 0
	var path: String = BugReporter._path_for_reports()
	var existing := ""
	if FileAccess.file_exists(path):
		var rf := FileAccess.open(path, FileAccess.READ)
		if rf != null:
			existing = rf.get_as_text()
			rf.close()
	var seen := _imported_uuids(existing)
	var next_id: int = BugReporter._count_existing_bugs() + 1
	var added := 0
	# DB kommt neuste-zuerst rein → rückwärts iterieren, damit ältere zuerst angehängt werden.
	for i in range(bugs.size() - 1, -1, -1):
		var bug = bugs[i]
		if typeof(bug) != TYPE_DICTIONARY:
			continue
		var uuid := str(bug.get("id", ""))
		if uuid == "" or uuid in seen:
			continue
		if BugReporter._append_to_file(_build_remote_block(bug, next_id)):
			seen[uuid] = true
			next_id += 1
			added += 1
	return added


func _imported_uuids(md: String) -> Dictionary:
	var out := {}
	var re := RegEx.new()
	re.compile("<!-- remote:(\\S+) -->")
	for m in re.search_all(md):
		out[m.get_string(1)] = true
	return out


func _fmt_list(values) -> String:
	if values is Array and (values as Array).size() > 0:
		var parts: Array[String] = []
		for v in values:
			parts.append(str(v))
		return ", ".join(parts)
	return "(keine)"


func _build_remote_block(bug: Dictionary, local_id: int) -> String:
	var lines: Array[String] = []
	lines.append("## Bug #%d — %s" % [local_id, str(bug.get("created_at", "?"))])
	lines.append("<!-- remote:%s -->" % str(bug.get("id", "")))
	lines.append("**Severity:** %s" % str(bug.get("severity", "?")))
	lines.append("**Status:** %s" % str(bug.get("status", "open")))
	lines.append("**Tester:** %s" % (str(bug.get("tester_name")) if bug.get("tester_name") else "(anonym)"))
	lines.append("**Build:** %s · session %s" % [str(bug.get("build", "?")), str(bug.get("session", ""))])
	lines.append("**System:** %s · %s · %s" % [str(bug.get("os", "")), str(bug.get("display_server", "")), str(bug.get("gpu", ""))])
	lines.append("**Renderer:** %s · VSync %s · Resolution %s" % [str(bug.get("renderer", "")), "on" if bug.get("vsync") else "off", str(bug.get("resolution", ""))])
	lines.append("")
	lines.append("### Run-Kontext")
	lines.append("- **Biome:** %s (Arena %s)" % [str(bug.get("biome_scene", "")), str(bug.get("arena_index", "?"))])
	lines.append("- **Run-Zeit:** %s · **Biom-Zeit:** %s" % [str(bug.get("run_time", "")), str(bug.get("biome_time", ""))])
	lines.append("- **Char:** %s · **Level:** %s · **XP:** %s" % [str(bug.get("character_id", "")), str(bug.get("xp_level", 0)), str(bug.get("xp_current", 0))])
	lines.append("- **HP:** %s · **Coins:** %s" % [str(bug.get("hp", "")), str(bug.get("scrap", 0))])
	lines.append("- **Aktive Waffen:** %s" % _fmt_list(bug.get("weapons")))
	lines.append("- **Passives:** %s" % _fmt_list(bug.get("passives")))
	lines.append("- **Position:** %s" % str(bug.get("position", "")))
	lines.append("")
	lines.append("### Beschreibung")
	for dline in str(bug.get("description", "")).split("\n"):
		lines.append("> %s" % dline)
	lines.append("")
	lines.append("### Letzte 10 s Events (jüngste zuerst)")
	var trace = bug.get("trace")
	if trace is Array and (trace as Array).size() > 0:
		for t in trace:
			lines.append(str(t))
	else:
		lines.append("(keine Events im Trace-Fenster)")
	lines.append("")
	lines.append("### Prompt für AI-Fix")
	lines.append(_ai_prompt(bug))
	lines.append("")
	lines.append("---")
	lines.append("")
	return "\n".join(lines)


func _ai_prompt(bug: Dictionary) -> String:
	var desc := str(bug.get("description", "")).replace("\n", " ").strip_edges()
	var weapons := _fmt_list(bug.get("weapons"))
	var out: Array[String] = []
	out.append("> Du arbeitest am Godot-4-Roguelite \"Meat Machine Cycle\". Reproduzierter Bug Severity=%s: \"%s\". Game-State zum Bug-Zeitpunkt: Biom=%s Arena %s, Char=%s Lv%s, aktive Waffen=[%s], Position=%s. Event-Trace und System-Info siehe Markdown-Block oben." % [str(bug.get("severity", "?")), desc, str(bug.get("biome_scene", "?")), str(bug.get("arena_index", "?")), str(bug.get("character_id", "?")), str(bug.get("xp_level", 0)), weapons, str(bug.get("position", "?"))])
	out.append(">")
	out.append("> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, scripts/enemies/, scripts/passives/, scripts/rooms/).")
	out.append(">")
	out.append("> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.")
	return "\n".join(out)

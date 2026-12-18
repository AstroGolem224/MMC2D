## BugUploader — verschickt Bug-Reports an Supabase (REST + Storage).
## Seriell (ein HTTPRequest gleichzeitig). Bei Fehler/offline → Queue in
## user://bug_queue.jsonl, Retry beim nächsten Start. Lokales Markdown
## (BugReporter) bleibt unabhängig die Source-of-Truth fürs Erfasst-Feedback.
extends Node

signal upload_finished(ok: bool)

const CONFIG_PATH := "res://bug_backend.cfg"
const QUEUE_PATH := "user://bug_queue.jsonl"

## Header-Key für den Supabase-API-Key (anon).
const HEADER_APIKEY := "apikey"

## Felder, die in der DB als integer deklariert sind. JSON.parse_string (Queue-Drain)
## parst alle Zahlen als Float → "8.0", was Postgres-int-Spalten ablehnen. Vor dem
## Insert zurück-casten.
const INT_FIELDS := ["arena_index", "xp_level", "xp_current", "scrap"]

var _url: String = ""
var _key: String = ""
var _bucket: String = "bug-screenshots"
var _enabled: bool = false

var _http: HTTPRequest
var _busy: bool = false
## true während _drain_queue() läuft. Neue Reports dürfen dann NICHT per
## _append_queue_line in die Datei — _rewrite_queue() am Drain-Ende würde sie
## überschreiben. Stattdessen in-memory puffern und am Drain-Ende mitschreiben.
var _draining: bool = false
var _pending_during_drain: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	# Timeout, damit ein hängender Request (kein Netz/DNS-Stall) nicht ewig im
	# await blockiert und die UI auf "sende…" festhängt — er failt dann sauber.
	_http.timeout = 15.0
	add_child(_http)
	_load_config()
	if _enabled:
		_drain_queue()


func _exit_tree() -> void:
	if is_instance_valid(_http):
		_http.cancel_request()
	if not _pending_during_drain.is_empty():
		for item in _pending_during_drain:
			_append_queue_line(item)
		_pending_during_drain.clear()
	_busy = false
	_draining = false


## Ob der Cloud-Upload aktiv ist (Config geladen). UI prüft das, um nicht
## "sende…" zu zeigen wenn gar nicht gesendet wird (z.B. cfg fehlt im Build).
func is_enabled() -> bool:
	return _enabled


func _load_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		DebugLogger.warn("BugUploader", "Keine bug_backend.cfg — Cloud-Upload deaktiviert")
		return
	_url = str(cfg.get_value("supabase", "url", "")).rstrip("/")
	_key = str(cfg.get_value("supabase", "anon_key", ""))
	_bucket = str(cfg.get_value("supabase", "bucket", "bug-screenshots"))
	_enabled = _url != "" and _key != ""


## Öffentliche API. payload = Snapshot-Felder + description/severity/tester_name/trace.
## screenshot_png darf leer sein. Verschickt sofort wenn frei, sonst Queue.
func enqueue(payload: Dictionary, screenshot_png: PackedByteArray) -> void:
	if not _enabled:
		return
	var item := {"payload": payload, "screenshot_b64": Marshalls.raw_to_base64(screenshot_png) if screenshot_png.size() > 0 else ""}
	if _draining:
		_pending_during_drain.append(item)
		return
	if _busy:
		_append_queue_line(item)
		return
	await _process_item(item)
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_drain_queue()


## Verarbeitet ein Queue-Item. Bei Erfolg: emit upload_finished(true).
## Bei Fehler: in Queue schreiben (falls nicht schon von dort) + upload_finished(false).
## Returns true bei Erfolg.
## Screenshot ist best-effort: zuerst hochladen, bei Erfolg in den EINEN Insert
## packen (insert-only-RLS erlaubt kein nachträgliches PATCH). Schlägt der
## Screenshot-Upload fehl, wird der Report TROTZDEM ohne screenshot_url inserted —
## der Text-Report ist der wertvolle Teil. Nur ein fehlgeschlagener Insert queued.
func _process_item(item: Dictionary, from_queue: bool = false) -> bool:
	var payload_raw: Variant = item.get("payload", null)
	if not (payload_raw is Dictionary):
		DebugLogger.warn("BugUploader", "Ungueltiges Queue-Item ohne payload-Dictionary uebersprungen")
		upload_finished.emit(false)
		return false
	_busy = true
	var payload: Dictionary = payload_raw as Dictionary
	var b64: String = str(item.get("screenshot_b64", ""))

	if b64 != "":
		var png := Marshalls.base64_to_raw(b64)
		var shot_url := await _upload_screenshot(png)
		if not is_instance_valid(self) or not is_inside_tree():
			return false
		if shot_url != "" and shot_url != "__error__":
			payload["screenshot_url"] = shot_url
			# Erfolgreichen Upload im Item vermerken: ein Insert-Fehlschlag requeued
			# das Item — der Retry darf das PNG nicht erneut hochladen (Duplikat).
			item["screenshot_b64"] = ""
		else:
			DebugLogger.warn("BugUploader", "Screenshot-Upload fehlgeschlagen — Report wird ohne Screenshot gesendet")

	var ok := await _insert_row(payload)
	if not is_instance_valid(self) or not is_inside_tree():
		return false
	_busy = false
	if not ok and not from_queue:
		_append_queue_line(item)
	upload_finished.emit(ok)
	return ok


## Lädt PNG in den Storage-Bucket. Returns public-URL, "" wenn kein Screenshot,
## "__error__" bei Fehler.
func _upload_screenshot(png: PackedByteArray) -> String:
	if not is_instance_valid(_http) or not is_inside_tree():
		return "__error__"
	var fname := "bug_%d_%s.png" % [Time.get_ticks_msec(), str(randi())]
	var endpoint := "%s/storage/v1/object/%s/%s" % [_url, _bucket, fname]
	var headers := [
		"%s: %s" % [HEADER_APIKEY, _key],
		"Authorization: Bearer %s" % _key,
		"Content-Type: image/png",
	]
	var err := _http.request_raw(endpoint, headers, HTTPClient.METHOD_POST, png)
	if err != OK:
		return "__error__"
	var res = await _http.request_completed
	if not is_instance_valid(self) or not is_inside_tree() or not (res is Array) or (res as Array).size() < 4:
		return "__error__"
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS:
		DebugLogger.warn("BugUploader", "Storage-Upload HTTPResult %d" % int(res[0]))
		return "__error__"
	var code: int = int(res[1])
	if code < 200 or code >= 300:
		DebugLogger.warn("BugUploader", "Storage-Upload Status %d" % code)
		return "__error__"
	return "%s/storage/v1/object/public/%s/%s" % [_url, _bucket, fname]


## Insert in die bugs-Tabelle. Returns true bei 2xx.
## return=minimal (kein RETURNING) — insert-only-RLS erlaubt kein SELECT.
func _insert_row(payload: Dictionary) -> bool:
	if not is_instance_valid(_http) or not is_inside_tree():
		return false
	for f in INT_FIELDS:
		if payload.has(f):
			payload[f] = int(payload[f])
	var endpoint := "%s/rest/v1/bugs" % _url
	var headers := [
		"%s: %s" % [HEADER_APIKEY, _key],
		"Authorization: Bearer %s" % _key,
		"Content-Type: application/json",
		"Prefer: return=minimal",
	]
	var body := JSON.stringify(payload)
	var err := _http.request(endpoint, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		return false
	var res = await _http.request_completed
	if not is_instance_valid(self) or not is_inside_tree() or not (res is Array) or (res as Array).size() < 4:
		return false
	if int(res[0]) != HTTPRequest.RESULT_SUCCESS:
		DebugLogger.warn("BugUploader", "Row-Insert HTTPResult %d" % int(res[0]))
		return false
	var code: int = int(res[1])
	if code < 200 or code >= 300:
		DebugLogger.warn("BugUploader", "Row-Insert Status %d: %s" % [code, (res[3] as PackedByteArray).get_string_from_utf8()])
		return false
	return true


## ─── Queue-Persistenz ───────────────────────────────────────────────

func _append_queue_line(item: Dictionary) -> void:
	var f := FileAccess.open(QUEUE_PATH, FileAccess.READ_WRITE) if FileAccess.file_exists(QUEUE_PATH) else FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if f == null:
		DebugLogger.error("BugUploader", "Queue nicht beschreibbar: %s" % QUEUE_PATH)
		return
	f.seek_end()
	f.store_line(JSON.stringify(item))
	f.close()


## Arbeitet die Queue seriell ab. Erfolgreiche Items werden entfernt,
## fehlgeschlagene bleiben für den nächsten Versuch erhalten.
func _drain_queue() -> void:
	if _busy or _draining or not FileAccess.file_exists(QUEUE_PATH):
		return
	var lines := _read_queue_lines()
	if lines.is_empty():
		return
	_draining = true
	var remaining: Array[String] = []
	for line in lines:
		var parsed = JSON.parse_string(line)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var ok := await _process_item(parsed, true)
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if not ok:
			# Mutiertes Item requeuen (nicht die Original-Zeile): ein bereits
			# erfolgreicher Screenshot-Upload bleibt so vermerkt — der Retry
			# lädt das PNG nicht erneut als Duplikat in den Bucket.
			remaining.append(JSON.stringify(parsed))
	# Während des Drains neu eingereichte Reports anhängen statt sie beim
	# Rewrite zu verlieren.
	var had_pending := not _pending_during_drain.is_empty()
	for item in _pending_during_drain:
		remaining.append(JSON.stringify(item))
	_pending_during_drain.clear()
	_draining = false
	_rewrite_queue(remaining)
	# Nachgeschobene Items direkt versuchen (deferred — vermeidet Rekursion im await-Stack).
	if had_pending:
		call_deferred(&"_drain_queue")


func _read_queue_lines() -> Array[String]:
	var out: Array[String] = []
	var f := FileAccess.open(QUEUE_PATH, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var l := f.get_line()
		if l.strip_edges() != "":
			out.append(l)
	f.close()
	return out


func _rewrite_queue(lines: Array[String]) -> void:
	if lines.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QUEUE_PATH))
		return
	var f := FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if f == null:
		return
	for l in lines:
		f.store_line(l)
	f.close()

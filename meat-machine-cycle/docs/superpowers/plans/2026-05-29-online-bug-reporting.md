# Online Bug-Reporting Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tester reporten Bugs aus dem Spiel-Build übers Internet in eine Supabase-DB (inkl. Screenshot-Upload), mit Offline-Queue; ein lokales Pull-Script synct die Cloud-Bugs ins bestehende `bug_reports.md`-Format.

**Architecture:** `bug_reporter.gd` bleibt Daten-Sammler und schreibt weiter lokal (sofortiges OK). Neu: `bug_uploader.gd` (Autoload) verschickt jeden Report seriell per `HTTPRequest` an Supabase REST + Storage; bei Fehler/offline landet er in `user://bug_queue.jsonl` und wird beim nächsten Start nachgeschickt. `tools/bug_pull.py` zieht Bugs per service-key und appended sie ins Markdown.

**Tech Stack:** Godot 4 / GDScript (`HTTPRequest`, `ConfigFile`, `Marshalls` für base64), Supabase (PostgREST + Storage, RLS insert-only), Python 3 stdlib (`urllib`, `json`) fürs Pull-Script + Tests.

**Backend-Stand (bereits eingerichtet & verifiziert 2026-05-29):**
- Projekt-Ref: `<projekt-ref>` · URL `https://<projekt-ref>.supabase.co`
- Tabelle `public.bugs` + RLS-Policy `anon insert bugs` (INSERT, check=true) → verifiziert: anon-POST = 201, anon-GET = `[]`.
- Storage-Bucket `bug-screenshots` (public) + Storage-INSERT-Policy für anon.
- Client-Key: **publishable** `<publishable-key>` (Header `apikey`).

---

## File Structure

| Datei | Aktion | Verantwortung |
|---|---|---|
| `bug_backend.cfg` | Create | Supabase-URL + publishable-Key + Bucket (committet, client-public) |
| `.gitignore` | Modify | `tools/.env` ausschließen |
| `project.godot` | Modify | Autoload `BugUploader` nach `BugReporter` |
| `scripts/core/bug_uploader.gd` | Create | HTTP-Upload (Storage + Row) + Offline-Queue + Drain |
| `scripts/core/bug_reporter.gd` | Modify | Payload bauen, `BugUploader.enqueue()` aufrufen; Screenshot-Bytes liefern |
| `options/MMCOptions.gd` | Modify | Tester-Name-Feld + async Upload-Toast |
| `scripts/core/loc.gd` | Modify | Neue Translation-Keys (Tester-Name, Upload-Status) |
| `tools/bug_pull.py` | Create | Cloud→Markdown-Sync (service-key, urllib) |
| `tools/.env.example` | Create | Vorlage für lokale Secrets |
| `tests/bug_online_regressions.py` | Create | Statische Source-Asserts (Repo-Muster) |
| `tests/test_bug_pull.py` | Create | Unit-Tests fürs Pull-Script (pytest) |

---

## Task 1: Config-Datei, gitignore & Autoload registrieren

**Files:**
- Create: `bug_backend.cfg`
- Modify: `.gitignore`
- Modify: `project.godot:42` (autoload-Block, nach `BugReporter`)

- [ ] **Step 1: Config-Datei anlegen**

Create `bug_backend.cfg`:

```ini
[supabase]
url="https://<projekt-ref>.supabase.co"
anon_key="<publishable-key>"
bucket="bug-screenshots"
```

- [ ] **Step 2: `.gitignore` ergänzen**

An `.gitignore` anhängen (Datei existiert evtl. nicht — dann anlegen):

```
# Bug-Pull lokale Secrets (service-role-key)
tools/.env
```

- [ ] **Step 3: Autoload registrieren**

In `project.godot`, im `[autoload]`-Block direkt **nach** der `BugReporter`-Zeile (Zeile 42) einfügen:

```
BugUploader="*res://scripts/core/bug_uploader.gd"
```

Reihenfolge ist wichtig: `BugUploader` muss nach `BugReporter` stehen (BugReporter ruft ihn auf), beide nach `EventBus`/`RunManager`.

- [ ] **Step 4: Commit**

```bash
git add bug_backend.cfg .gitignore project.godot
git commit -m "feat(bug-online): Supabase-Config + BugUploader-Autoload registrieren"
```

---

## Task 2: `bug_uploader.gd` — Upload + Offline-Queue

**Files:**
- Create: `scripts/core/bug_uploader.gd`
- Test: `tests/bug_online_regressions.py`

- [ ] **Step 1: Failing test schreiben**

Create `tests/bug_online_regressions.py`:

```python
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_uploader_exists_and_has_public_api() -> None:
    text = read("scripts/core/bug_uploader.gd")
    assert "func enqueue(payload: Dictionary, screenshot_png: PackedByteArray) -> void:" in text
    assert "signal upload_finished(ok: bool)" in text
    assert 'const QUEUE_PATH := "user://bug_queue.jsonl"' in text


def test_uploader_reads_config_and_endpoints() -> None:
    text = read("scripts/core/bug_uploader.gd")
    assert 'ConfigFile' in text and 'bug_backend.cfg' in text
    assert "/rest/v1/bugs" in text
    assert "/storage/v1/object/" in text
    assert "/storage/v1/object/public/" in text
    assert '"apikey"' in text


def test_uploader_serial_and_drains_on_ready() -> None:
    text = read("scripts/core/bug_uploader.gd")
    # serielle Verarbeitung über await auf request_completed
    assert "await" in text and "request_completed" in text
    # Queue-Drain beim Start
    assert "func _ready() -> void:" in text
    assert "_drain_queue()" in text
    # base64 für Offline-Screenshot
    assert "Marshalls.raw_to_base64" in text
    assert "Marshalls.base64_to_raw" in text
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_online_regressions.py -v`
Expected: FAIL (FileNotFoundError — `bug_uploader.gd` existiert nicht).

- [ ] **Step 3: `bug_uploader.gd` implementieren**

Create `scripts/core/bug_uploader.gd`:

```gdscript
## BugUploader — verschickt Bug-Reports an Supabase (REST + Storage).
## Seriell (ein HTTPRequest gleichzeitig). Bei Fehler/offline → Queue in
## user://bug_queue.jsonl, Retry beim nächsten Start. Lokales Markdown
## (BugReporter) bleibt unabhängig die Source-of-Truth fürs Erfasst-Feedback.
extends Node

signal upload_finished(ok: bool)

const CONFIG_PATH := "res://bug_backend.cfg"
const QUEUE_PATH := "user://bug_queue.jsonl"

var _url: String = ""
var _key: String = ""
var _bucket: String = "bug-screenshots"
var _enabled: bool = false

var _http: HTTPRequest
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	add_child(_http)
	_load_config()
	if _enabled:
		_drain_queue()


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
	if _busy:
		_append_queue_line(item)
		return
	await _process_item(item)
	_drain_queue()


## Verarbeitet ein Queue-Item. Bei Erfolg: emit upload_finished(true).
## Bei Fehler: in Queue schreiben (falls nicht schon von dort) + upload_finished(false).
## Returns true bei Erfolg.
func _process_item(item: Dictionary, from_queue: bool = false) -> bool:
	_busy = true
	var payload: Dictionary = item["payload"]
	var b64: String = str(item.get("screenshot_b64", ""))

	if b64 != "":
		var png := Marshalls.base64_to_raw(b64)
		var shot_url := await _upload_screenshot(png)
		if shot_url == "__error__":
			_busy = false
			if not from_queue:
				_append_queue_line(item)
			upload_finished.emit(false)
			return false
		if shot_url != "":
			payload["screenshot_url"] = shot_url

	var ok := await _insert_row(payload)
	_busy = false
	if not ok and not from_queue:
		_append_queue_line(item)
	upload_finished.emit(ok)
	return ok


## Lädt PNG in den Storage-Bucket. Returns public-URL, "" wenn kein Screenshot,
## "__error__" bei Fehler.
func _upload_screenshot(png: PackedByteArray) -> String:
	var fname := "bug_%d_%s.png" % [Time.get_ticks_msec(), str(randi())]
	var endpoint := "%s/storage/v1/object/%s/%s" % [_url, _bucket, fname]
	var headers := [
		"apikey: %s" % _key,
		"Authorization: Bearer %s" % _key,
		"Content-Type: image/png",
	]
	var err := _http.request_raw(endpoint, headers, HTTPClient.METHOD_POST, png)
	if err != OK:
		return "__error__"
	var res = await _http.request_completed
	var code: int = res[1]
	if code < 200 or code >= 300:
		DebugLogger.warn("BugUploader", "Storage-Upload Status %d" % code)
		return "__error__"
	return "%s/storage/v1/object/public/%s/%s" % [_url, _bucket, fname]


## Insert in die bugs-Tabelle. Returns true bei 2xx.
func _insert_row(payload: Dictionary) -> bool:
	var endpoint := "%s/rest/v1/bugs" % _url
	var headers := [
		"apikey: %s" % _key,
		"Authorization: Bearer %s" % _key,
		"Content-Type: application/json",
		"Prefer: return=minimal",
	]
	var body := JSON.stringify(payload)
	var err := _http.request(endpoint, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		return false
	var res = await _http.request_completed
	var code: int = res[1]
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
	if _busy or not FileAccess.file_exists(QUEUE_PATH):
		return
	var lines := _read_queue_lines()
	if lines.is_empty():
		return
	var remaining: Array[String] = []
	for line in lines:
		var parsed = JSON.parse_string(line)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var ok := await _process_item(parsed, true)
		if not ok:
			remaining.append(line)
	_rewrite_queue(remaining)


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
```

- [ ] **Step 4: Test laufen lassen (muss passen)**

Run: `python -m pytest tests/bug_online_regressions.py -v`
Expected: PASS (alle 3 Tests grün).

- [ ] **Step 5: Commit**

```bash
git add scripts/core/bug_uploader.gd tests/bug_online_regressions.py
git commit -m "feat(bug-online): BugUploader mit Supabase-Upload + Offline-Queue"
```

---

## Task 3: `bug_reporter.gd` → Payload bauen & enqueue

**Files:**
- Modify: `scripts/core/bug_reporter.gd:306-331` (`submit_report`)
- Modify: `tests/bug_online_regressions.py`

- [ ] **Step 1: Failing test ergänzen**

An `tests/bug_online_regressions.py` anhängen:

```python
def test_reporter_builds_payload_and_enqueues() -> None:
    text = read("scripts/core/bug_reporter.gd")
    assert "func _build_payload(" in text
    assert "BugUploader.enqueue(" in text
    # tester_name wird durchgereicht
    assert "tester_name" in text
    # Screenshot-Bytes für Upload
    assert "save_png_to_buffer()" in text
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_online_regressions.py::test_reporter_builds_payload_and_enqueues -v`
Expected: FAIL (`_build_payload` fehlt).

- [ ] **Step 3: `submit_report` erweitern**

In `scripts/core/bug_reporter.gd` die Signatur von `submit_report` um `tester_name` erweitern und am Ende (vor dem `return {"ok": true...}`) den Upload anstoßen. Ersetze die bestehende Funktion `submit_report` (Zeilen 306–331) durch:

```gdscript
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
				var img := get_viewport().get_texture().get_image()
				if img != null:
					screenshot_bytes = img.save_png_to_buffer()

	var md := _build_markdown(bug_id, description, severity, snap, trace, screenshot_filename)
	var ok := _append_to_file(md)
	if not ok:
		_bug_counter -= 1
		return {"ok": false, "bug_id": -1, "path": _path_for_reports(), "screenshot": ""}

	# Cloud-Upload anstoßen (best effort, async). Lokales Markdown bleibt Source-of-Truth.
	if get_node_or_null("/root/BugUploader") != null:
		var payload := _build_payload(description, severity, tester_name, snap, trace)
		BugUploader.enqueue(payload, screenshot_bytes)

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
```

- [ ] **Step 4: Test laufen lassen (muss passen)**

Run: `python -m pytest tests/bug_online_regressions.py -v`
Expected: PASS (alle Tests grün).

- [ ] **Step 5: Commit**

```bash
git add scripts/core/bug_reporter.gd tests/bug_online_regressions.py
git commit -m "feat(bug-online): submit_report baut Payload + triggert Cloud-Upload"
```

---

## Task 4: UI — Tester-Name-Feld + async Upload-Toast

**Files:**
- Modify: `scripts/core/loc.gd` (Translation-Keys)
- Modify: `options/MMCOptions.gd:903-927` (Felder + Build) und `:1032-1057` (`_on_bug_submit_pressed`)
- Modify: `tests/bug_online_regressions.py`

- [ ] **Step 1: Failing test ergänzen**

An `tests/bug_online_regressions.py` anhängen:

```python
def test_options_has_tester_name_and_async_toast() -> None:
    text = read("options/MMCOptions.gd")
    assert "_bug_tester_name_edit" in text
    assert "OPT_BUG_TESTER_NAME" in text
    # submit reicht tester_name durch
    assert "_bug_tester_name_edit.text" in text
    # Upload-Status-Signal verbunden
    assert "upload_finished" in text


def test_loc_has_new_keys() -> None:
    text = read("scripts/core/loc.gd")
    for key in ["OPT_BUG_TESTER_NAME", "OPT_BUG_SENDING", "OPT_BUG_SENT", "OPT_BUG_QUEUED"]:
        assert key in text, key
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_online_regressions.py::test_loc_has_new_keys -v`
Expected: FAIL (Keys fehlen).

- [ ] **Step 3: Translation-Keys hinzufügen — ZUERST GREPPEN**

⚠️ Memory-Regel: vor jedem Dict-Insert in `loc.gd` nach dem Key grepen (Duplicate-Key-Parse-Errors vermeiden).

```bash
grep -nE "OPT_BUG_TESTER_NAME|OPT_BUG_SENDING|OPT_BUG_SENT|OPT_BUG_QUEUED" scripts/core/loc.gd
```
Erwartung: keine Treffer. Dann: in `loc.gd` im **deutschen** Sprach-Dict (und im englischen, falls vorhanden — gleiche Stelle wie `OPT_BUG_SAVED`) direkt neben den bestehenden `OPT_BUG_*`-Keys einfügen:

```gdscript
	"OPT_BUG_TESTER_NAME": "Dein Name (optional)",
	"OPT_BUG_SENDING": "Gespeichert ✓ · sende…",
	"OPT_BUG_SENT": "Gespeichert ✓ · gesendet",
	"OPT_BUG_QUEUED": "Gespeichert ✓ · wird nachgeschickt",
```

Englisches Dict (falls vorhanden):

```gdscript
	"OPT_BUG_TESTER_NAME": "Your name (optional)",
	"OPT_BUG_SENDING": "Saved ✓ · sending…",
	"OPT_BUG_SENT": "Saved ✓ · sent",
	"OPT_BUG_QUEUED": "Saved ✓ · will retry",
```

- [ ] **Step 4: Tester-Name-Feld + Var deklarieren**

In `options/MMCOptions.gd` bei den Bug-Vars (nach Zeile 903 `var _bug_desc_edit`) ergänzen:

```gdscript
var _bug_tester_name_edit: LineEdit = null
```

In `_build_bugreport()` (ab Zeile 914) eine Zeile für die neue Reset-Zuweisung und den Aufruf der Row ergänzen — nach `_bug_severity_dropdown_row()` und vor `_bug_description_row()`:

```gdscript
	_bug_tester_name_edit = null
	_bug_tester_name_row()
```

Neue Funktion hinzufügen (neben den anderen `_bug_*_row`-Funktionen, z.B. nach `_bug_severity_dropdown_row`):

```gdscript
func _bug_tester_name_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_TESTER_NAME"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	_bug_tester_name_edit = LineEdit.new()
	_bug_tester_name_edit.placeholder_text = Loc.t("OPT_BUG_TESTER_NAME")
	_bug_tester_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bug_tester_name_edit.add_theme_font_size_override("font_size", 18)
	val_col.add_child(_bug_tester_name_edit)
```

- [ ] **Step 5: Submit-Handler async machen**

In `options/MMCOptions.gd` `_on_bug_submit_pressed()` (Zeilen 1032–1057) ersetzen durch:

```gdscript
func _on_bug_submit_pressed() -> void:
	if _bug_desc_edit == null:
		return
	var desc := _bug_desc_edit.text.strip_edges()
	if desc == "":
		return
	var tester := _bug_tester_name_edit.text.strip_edges() if _bug_tester_name_edit != null else ""
	var r: Dictionary = BugReporter.submit_report(desc, _bug_severity_value, _bug_attach_screenshot, tester)
	if r.get("ok", false):
		# Upload-Status abwarten (async), Toast initial auf "sende…".
		var uploader := get_node_or_null("/root/BugUploader")
		if uploader != null:
			_bug_toast.text = Loc.t("OPT_BUG_SENDING")
			_bug_toast.add_theme_color_override("font_color", Color(0.85, 0.85, 0.3))
			if not uploader.upload_finished.is_connected(_on_bug_upload_finished):
				uploader.upload_finished.connect(_on_bug_upload_finished, CONNECT_ONE_SHOT)
		else:
			_bug_toast.text = Loc.t("OPT_BUG_SAVED") % r["bug_id"]
			_bug_toast.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4))
		_bug_desc_edit.text = ""
		_refresh_bug_buttons_state()
		_refresh_bug_list()
	else:
		_bug_toast.text = Loc.t("OPT_BUG_ERROR")
		_bug_toast.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	_bug_toast.modulate.a = 1.0


## Upload-Resultat von BugUploader → Toast aktualisieren + ausfaden.
func _on_bug_upload_finished(ok: bool) -> void:
	if not is_instance_valid(_bug_toast):
		return
	if ok:
		_bug_toast.text = Loc.t("OPT_BUG_SENT")
		_bug_toast.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4))
	else:
		_bug_toast.text = Loc.t("OPT_BUG_QUEUED")
		_bug_toast.add_theme_color_override("font_color", Color(0.95, 0.7, 0.2))
	_bug_toast.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(4.0)
	tween.tween_property(_bug_toast, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func():
		if is_instance_valid(_bug_toast):
			_bug_toast.text = ""
			_bug_toast.modulate.a = 1.0
	)
```

> Hinweis: Der alte Submit-Handler hatte den Ausfade-Tween direkt drin. Der lebt jetzt in `_on_bug_upload_finished`. Falls kein Uploader vorhanden ist (Config fehlt), bleibt der Toast stehen — das ist akzeptabel für den Editor-Fall; optional einen Fallback-Tween im else-Zweig ergänzen.

- [ ] **Step 6: Tests laufen lassen (müssen passen)**

Run: `python -m pytest tests/bug_online_regressions.py -v`
Expected: PASS.

- [ ] **Step 7: In Godot smoke-testen**

Godot-Editor öffnen, Spiel starten, ESC → Bug-Tab. Name eintippen, Beschreibung, Submit. Erwartung: Toast „sende…" → „gesendet". Im Supabase Table Editor (`bugs`) erscheint die Zeile mit `tester_name`. Bei Erfolg weiter; sonst `superpowers:systematic-debugging`.

- [ ] **Step 8: Commit**

```bash
git add scripts/core/loc.gd options/MMCOptions.gd tests/bug_online_regressions.py
git commit -m "feat(bug-online): Tester-Name-Feld + async Upload-Status-Toast"
```

---

## Task 5: `tools/bug_pull.py` — Cloud → Markdown-Sync

**Files:**
- Create: `tools/bug_pull.py`
- Create: `tools/.env.example`
- Test: `tests/test_bug_pull.py`

- [ ] **Step 1: `.env.example` anlegen**

Create `tools/.env.example`:

```
SUPABASE_URL=https://<projekt-ref>.supabase.co
SUPABASE_SERVICE_KEY=<service-role-secret-key-hier-NICHT-committen>
```

- [ ] **Step 2: Failing tests schreiben**

Create `tests/test_bug_pull.py`:

```python
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import bug_pull  # noqa: E402


SAMPLE_BUG = {
    "id": "11111111-2222-3333-4444-555555555555",
    "created_at": "2026-05-29T10:00:00+00:00",
    "severity": "Bug",
    "status": "open",
    "description": "Boss verschwindet\nzweite Zeile",
    "tester_name": "Tester1",
    "build": "0.1.0-alpha",
    "session": "abcd",
    "os": "CachyOS",
    "display_server": "X11",
    "gpu": "nvidia",
    "renderer": "forward_plus",
    "resolution": "1920x1080",
    "vsync": False,
    "run_time": "05:00",
    "biome_time": "01:00",
    "biome_scene": "res://scenes/arenas/arena_main.tscn",
    "arena_index": 0,
    "character_id": "jurgen",
    "xp_level": 3,
    "xp_current": 12,
    "scrap": 99,
    "hp": "100/175",
    "position": "(10.0, 20.0)",
    "weapons": ["DerWischmopp"],
    "passives": [],
    "trace": ["- T-1.0s  weapon_fired  (DerWischmopp)"],
    "screenshot_url": "",
}


def test_build_markdown_block_contains_core_fields() -> None:
    md = bug_pull.build_markdown_block(SAMPLE_BUG, local_id=42)
    assert "## Bug #42 — 2026-05-29T10:00:00+00:00" in md
    assert "**Severity:** Bug" in md
    assert "**Status:** open" in md
    assert "<!-- remote:11111111-2222-3333-4444-555555555555 -->" in md
    assert "> Boss verschwindet" in md
    assert "> zweite Zeile" in md
    assert "**Char:** jurgen" in md
    assert "### Prompt für AI-Fix" in md
    assert "- T-1.0s  weapon_fired  (DerWischmopp)" in md


def test_already_imported_uuids_parsed() -> None:
    existing = "## Bug #1 — x\n<!-- remote:AAA -->\n## Bug #2 — y\n<!-- remote:BBB -->\n"
    assert bug_pull.imported_uuids(existing) == {"AAA", "BBB"}


def test_max_local_id() -> None:
    existing = "## Bug #5 — x\n## Bug #12 — y\n"
    assert bug_pull.max_local_id(existing) == 12
    assert bug_pull.max_local_id("") == 0


def test_filter_new_bugs_skips_imported() -> None:
    existing = "<!-- remote:11111111-2222-3333-4444-555555555555 -->\n"
    assert bug_pull.filter_new([SAMPLE_BUG], existing) == []
    assert bug_pull.filter_new([SAMPLE_BUG], "") == [SAMPLE_BUG]
```

- [ ] **Step 3: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/test_bug_pull.py -v`
Expected: FAIL (ModuleNotFoundError: bug_pull).

- [ ] **Step 4: `bug_pull.py` implementieren**

Create `tools/bug_pull.py`:

```python
#!/usr/bin/env python3
"""Holt Bugs aus Supabase und appended neue ans lokale bug_reports.md.

Dedup über versteckte HTML-Marker <!-- remote:<uuid> --> pro Block.
Liest SUPABASE_URL + SUPABASE_SERVICE_KEY aus tools/.env (nicht committed).
"""
from __future__ import annotations

import json
import os
import re
import urllib.request
import urllib.error
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORTS_FILE = ROOT / "docs" / "bug_reports" / "bug_reports.md"
SCREENSHOT_DIR = ROOT / "docs" / "bug_reports" / "screenshots"
ENV_FILE = Path(__file__).resolve().parent / ".env"

UUID_MARKER_RE = re.compile(r"<!-- remote:([^\s]+) -->")
BUG_HEADER_RE = re.compile(r"^## Bug #(\d+)", re.MULTILINE)


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if ENV_FILE.exists():
        for line in ENV_FILE.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip()
    # echte Env-Vars haben Vorrang
    for k in ("SUPABASE_URL", "SUPABASE_SERVICE_KEY"):
        if os.environ.get(k):
            env[k] = os.environ[k]
    return env


def _http_get(url: str, headers: dict[str, str]) -> bytes:
    """Dünner urllib-Wrapper — in Tests gemockt."""
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.read()


def fetch_bugs(base_url: str, service_key: str) -> list[dict]:
    url = base_url.rstrip("/") + "/rest/v1/bugs?order=created_at.asc&select=*"
    headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Accept": "application/json",
    }
    raw = _http_get(url, headers)
    return json.loads(raw.decode("utf-8"))


def imported_uuids(existing_md: str) -> set[str]:
    return set(UUID_MARKER_RE.findall(existing_md))


def max_local_id(existing_md: str) -> int:
    ids = [int(m) for m in BUG_HEADER_RE.findall(existing_md)]
    return max(ids) if ids else 0


def filter_new(bugs: list[dict], existing_md: str) -> list[dict]:
    seen = imported_uuids(existing_md)
    return [b for b in bugs if str(b.get("id")) not in seen]


def _fmt_list(values) -> str:
    if isinstance(values, list) and values:
        return ", ".join(str(v) for v in values)
    return "(keine)"


def _ai_prompt(bug: dict) -> str:
    desc = str(bug.get("description", "")).replace("\n", " ").strip()
    weapons = _fmt_list(bug.get("weapons"))
    lines = [
        f'> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter '
        f'Bug Severity={bug.get("severity", "?")}: "{desc}". Game-State zum '
        f'Bug-Zeitpunkt: Biom={bug.get("biome_scene", "?")} Arena '
        f'{bug.get("arena_index", "?")}, Char={bug.get("character_id", "?")} '
        f'Lv{bug.get("xp_level", 0)}, aktive Waffen=[{weapons}], '
        f'Position={bug.get("position", "?")}. Event-Trace und System-Info siehe '
        f"Markdown-Block oben.",
        ">",
        "> Identifiziere zuerst die betroffene Code-Stelle anhand der "
        "Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, "
        "scripts/enemies/, scripts/passives/, scripts/rooms/).",
        ">",
        "> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar "
        "ist — rate nicht.",
    ]
    return "\n".join(lines)


def build_markdown_block(bug: dict, local_id: int, screenshot_file: str = "") -> str:
    lines = [
        f"## Bug #{local_id} — {bug.get('created_at', '?')}",
        f"<!-- remote:{bug.get('id')} -->",
        f"**Severity:** {bug.get('severity', '?')}",
        f"**Status:** {bug.get('status', 'open')}",
        f"**Tester:** {bug.get('tester_name') or '(anonym)'}",
        f"**Build:** {bug.get('build', '?')} · session {bug.get('session', '')}",
        f"**System:** {bug.get('os', '')} · {bug.get('display_server', '')} · {bug.get('gpu', '')}",
        f"**Renderer:** {bug.get('renderer', '')} · VSync {'on' if bug.get('vsync') else 'off'} · Resolution {bug.get('resolution', '')}",
        "",
        "### Run-Kontext",
        f"- **Biome:** {bug.get('biome_scene', '')} (Arena {bug.get('arena_index', '?')})",
        f"- **Run-Zeit:** {bug.get('run_time', '')} · **Biom-Zeit:** {bug.get('biome_time', '')}",
        f"- **Char:** {bug.get('character_id', '')} · **Level:** {bug.get('xp_level', 0)} · **XP:** {bug.get('xp_current', 0)}",
        f"- **HP:** {bug.get('hp', '')} · **Coins:** {bug.get('scrap', 0)}",
        f"- **Aktive Waffen:** {_fmt_list(bug.get('weapons'))}",
        f"- **Passives:** {_fmt_list(bug.get('passives'))}",
        f"- **Position:** {bug.get('position', '')}",
        "",
        "### Beschreibung",
    ]
    for dline in str(bug.get("description", "")).split("\n"):
        lines.append(f"> {dline}")
    lines.append("")
    lines.append("### Letzte 10 s Events (jüngste zuerst)")
    trace = bug.get("trace") or []
    if trace:
        lines.extend(str(t) for t in trace)
    else:
        lines.append("(keine Events im Trace-Fenster)")
    lines.append("")
    if screenshot_file:
        lines.append("### Screenshot")
        lines.append(f"![Bug {local_id}](screenshots/{screenshot_file})")
        lines.append("")
    lines.append("### Prompt für AI-Fix")
    lines.append(_ai_prompt(bug))
    lines.append("")
    lines.append("---")
    lines.append("")
    return "\n".join(lines)


def download_screenshot(url: str, local_id: int) -> str:
    if not url:
        return ""
    SCREENSHOT_DIR.mkdir(parents=True, exist_ok=True)
    fname = f"bug_{local_id:03d}_remote.png"
    try:
        data = _http_get(url, {})
        (SCREENSHOT_DIR / fname).write_bytes(data)
        return fname
    except (urllib.error.URLError, OSError) as exc:  # pragma: no cover
        print(f"  ! Screenshot-Download fehlgeschlagen ({url}): {exc}")
        return ""


def main() -> int:
    env = load_env()
    base_url = env.get("SUPABASE_URL", "")
    key = env.get("SUPABASE_SERVICE_KEY", "")
    if not base_url or not key:
        print("FEHLER: SUPABASE_URL / SUPABASE_SERVICE_KEY fehlen (tools/.env).")
        return 1

    existing = REPORTS_FILE.read_text(encoding="utf-8") if REPORTS_FILE.exists() else ""
    bugs = fetch_bugs(base_url, key)
    new_bugs = filter_new(bugs, existing)
    if not new_bugs:
        print("Keine neuen Bugs.")
        return 0

    next_id = max_local_id(existing) + 1
    blocks = []
    for bug in new_bugs:
        shot = download_screenshot(str(bug.get("screenshot_url") or ""), next_id)
        blocks.append(build_markdown_block(bug, next_id, shot))
        print(f"  + Bug #{next_id} ({bug.get('severity')}): {str(bug.get('description',''))[:60]}")
        next_id += 1

    REPORTS_FILE.parent.mkdir(parents=True, exist_ok=True)
    if not existing:
        from datetime import datetime, timezone
        header = f"# MMC Bug Reports\n\nSession started: {datetime.now(timezone.utc).isoformat()}\n\n---\n\n"
        REPORTS_FILE.write_text(header + "".join(blocks), encoding="utf-8")
    else:
        with REPORTS_FILE.open("a", encoding="utf-8") as f:
            f.write("".join(blocks))
    print(f"{len(new_bugs)} neue(r) Bug(s) → {REPORTS_FILE}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
```

- [ ] **Step 5: Test laufen lassen (muss passen)**

Run: `python -m pytest tests/test_bug_pull.py -v`
Expected: PASS (4 Tests grün).

- [ ] **Step 6: End-to-End manuell**

`tools/.env` aus `.env.example` anlegen, **service-role-key** eintragen (Project Settings → API → `service_role` `secret` ODER neuer `sb_secret_`-Key). Dann:

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle && python tools/bug_pull.py
```
Erwartung: die per Spiel/curl erzeugten Cloud-Bugs erscheinen in `docs/bug_reports/bug_reports.md` im gewohnten Format. Zweiter Lauf → „Keine neuen Bugs." (Dedup greift).

- [ ] **Step 7: Commit**

```bash
git add tools/bug_pull.py tools/.env.example tests/test_bug_pull.py
git commit -m "feat(bug-online): bug_pull.py synct Supabase-Bugs ins Markdown"
```

---

## Abschluss

- [ ] PMTool-Task `ea54d618-29bc-4b2c-968a-1c4cb8b1798d` nach Done verschieben.
- [ ] `bug_uploader.gd`-Verhalten im echten Build (nicht nur Editor) verifizieren: Build exportieren, Bug schicken, offline-Fall testen (Netz trennen → Submit → Netz an → Neustart → Queue wird geleert).
- [ ] Memory-Eintrag aktualisieren: [[reference-bug-reports]] um Cloud-Flow + `tools/bug_pull.py` + Supabase-Projekt-Ref ergänzen.

## Self-Review-Notiz (Spec-Abdeckung)

- Spec §3.1/3.2 (Uploader + Reporter-Hook) → Task 2, 3 ✅
- §3.3 (Config) → Task 1 ✅
- §4 (Supabase) → bereits eingerichtet ✅
- §5 (Pull-Script) → Task 5 ✅
- §6 (UI) → Task 4 ✅
- §7 (Fehlerbehandlung: Offline-Queue, Storage-Fail = ganzer Report in Queue, Config fehlt = still deaktiviert) → Task 2 ✅
- §8 (Testing) → statische Asserts (Task 2–4) + pytest (Task 5) ✅

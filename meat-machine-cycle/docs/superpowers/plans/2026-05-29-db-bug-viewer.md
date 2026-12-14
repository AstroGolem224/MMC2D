# DB-Bug-Viewer + Pull-Button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Editor/dev-only DB-Bug-Viewer im MMC-Optionsmenü: „DB pullen"-Button holt die Supabase-bugs-Tabelle, zeigt sie an, synct neue ins lokale `bug_reports.md` und erlaubt Status-Toggle (open/fixed) — alles mit dem privilegierten service-key aus `tools/.env`, der nie in den Build kommt.

**Architecture:** Neuer Autoload `BugFetcher` (eigener HTTPRequest, seriell, nur aktiv im Editor + wenn `tools/.env` Key/URL hat) kapselt GET/PATCH/Markdown-Sync. `MMCOptions.gd` baut eine DB-Sektion nur wenn `BugFetcher.is_enabled()`, via Node-Referenz (kein bare-Global — Autoload-Order-Lehre aus Bugfix `26bec44c`). RLS bleibt unverändert (service-key bypassed RLS); Tester-Build bleibt insert-only.

**Tech Stack:** Godot 4 / GDScript (`HTTPRequest`, `FileAccess`, `RegEx`, `JSON`), Supabase PostgREST, Python-Pendant `tools/bug_pull.py` (Format-Referenz). Tests = statische Source-Asserts (Repo-Muster) via `python -m pytest`.

---

## File Structure

| Datei | Aktion | Verantwortung |
|---|---|---|
| `scripts/core/bug_fetcher.gd` | Create | Autoload `BugFetcher`: env-load, is_enabled, fetch_bugs, set_status, sync_to_markdown |
| `project.godot` | Modify | Autoload `BugFetcher` nach `BugUploader` |
| `tools/bug_pull.py` | Modify | Drift-Hinweis-Kommentar (Format synchron mit bug_fetcher) |
| `scripts/core/loc.gd` | Modify | Neue Loc-Keys (DB-Pull-UI) |
| `options/MMCOptions.gd` | Modify | DB-Sektion: Pull-Button + Liste + Status-Toggle |
| `tests/bug_db_viewer_regressions.py` | Create | Statische Source-Asserts |

---

## Task 1: `BugFetcher` Autoload — env, is_enabled, fetch_bugs, set_status

**Files:**
- Create: `scripts/core/bug_fetcher.gd`
- Modify: `project.godot` (autoload-Block nach `BugUploader`, Zeile 43)
- Test: `tests/bug_db_viewer_regressions.py`

- [ ] **Step 1: Failing test schreiben** — Create `tests/bug_db_viewer_regressions.py`:

```python
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_fetcher_exists_and_editor_guarded() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "func is_enabled() -> bool:" in text
    assert "func fetch_bugs() -> Array:" in text
    assert "func set_status(id: String, status: String) -> bool:" in text
    assert 'OS.has_feature("editor")' in text
    assert "SUPABASE_SERVICE_KEY" in text
    assert "SUPABASE_URL" in text
    assert 'const ENV_PATH := "res://tools/.env"' in text


def test_fetcher_endpoints_and_serial() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "/rest/v1/bugs" in text
    assert "HTTPClient.METHOD_GET" in text
    assert "HTTPClient.METHOD_PATCH" in text
    assert "await" in text and "request_completed" in text
    assert "id=eq." in text
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py -v`
Expected: FAIL (FileNotFoundError — `bug_fetcher.gd` fehlt).

- [ ] **Step 3: `scripts/core/bug_fetcher.gd` erstellen:**

```gdscript
## BugFetcher — Editor/Dev-only Lese-/Schreibzugriff auf die Supabase bugs-Tabelle.
## Liest den privilegierten service-role-key aus res://tools/.env (gitignored,
## NICHT im Export). Disabled in exportierten Builds via OS.has_feature("editor").
## Seriell (ein HTTPRequest gleichzeitig), Muster wie bug_uploader.gd.
extends Node

const ENV_PATH := "res://tools/.env"

var _url: String = ""
var _key: String = ""
var _enabled: bool = false
var _http: HTTPRequest


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	add_child(_http)
	_load_env()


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
	if not _enabled:
		return []
	var endpoint := "%s/rest/v1/bugs?order=created_at.desc&select=*" % _url
	var err := _http.request(endpoint, _auth_headers(["Accept: application/json"]), HTTPClient.METHOD_GET)
	if err != OK:
		return []
	var res = await _http.request_completed
	var code: int = res[1]
	if code < 200 or code >= 300:
		DebugLogger.warn("BugFetcher", "fetch_bugs Status %d" % code)
		return []
	var parsed = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if typeof(parsed) != TYPE_ARRAY:
		return []
	return parsed


## PATCH des Status einer DB-Zeile. status = "open"|"fixed". true bei 2xx.
func set_status(id: String, status: String) -> bool:
	if not _enabled or (status != "open" and status != "fixed"):
		return false
	var endpoint := "%s/rest/v1/bugs?id=eq.%s" % [_url, id]
	var headers := _auth_headers(["Content-Type: application/json", "Prefer: return=minimal"])
	var body := JSON.stringify({"status": status})
	var err := _http.request(endpoint, headers, HTTPClient.METHOD_PATCH, body)
	if err != OK:
		return false
	var res = await _http.request_completed
	var code: int = res[1]
	if code < 200 or code >= 300:
		DebugLogger.warn("BugFetcher", "set_status Status %d" % code)
		return false
	return true
```

- [ ] **Step 4: Autoload registrieren** — in `project.godot`, im `[autoload]`-Block direkt nach `BugUploader="*res://scripts/core/bug_uploader.gd"` (Zeile 43) einfügen:

```
BugFetcher="*res://scripts/core/bug_fetcher.gd"
```

(Reihenfolge: nach `BugReporter`/`BugUploader`. BugFetcher referenziert in Task 2 `BugReporter` — ein FRÜHER geladener Autoload, daher als bare Global sicher.)

- [ ] **Step 5: Test laufen lassen (muss passen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py -v`
Expected: PASS (2 Tests grün).

- [ ] **Step 6: Headless-Parse-Check**

Run: `timeout 30 godot --headless 2>&1 | grep -iE "Parse Error|not declared|bug_fetcher" ; echo done`
Expected: keine Fehlerzeilen (nur `done`).

- [ ] **Step 7: Commit**

```bash
git add scripts/core/bug_fetcher.gd project.godot tests/bug_db_viewer_regressions.py
git commit -m "feat(bug-db): BugFetcher-Autoload (editor-only GET/PATCH, .env service-key)"
```

---

## Task 2: `sync_to_markdown` + Remote-Block-Builder

**Files:**
- Modify: `scripts/core/bug_fetcher.gd` (Funktionen anhängen)
- Modify: `tools/bug_pull.py` (Drift-Hinweis-Kommentar)
- Modify: `tests/bug_db_viewer_regressions.py`

- [ ] **Step 1: Failing test ergänzen** — an `tests/bug_db_viewer_regressions.py` anhängen:

```python
def test_fetcher_sync_to_markdown() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "func sync_to_markdown(bugs: Array) -> int:" in text
    assert "func _build_remote_block(" in text
    assert "<!-- remote:" in text
    # reuse von BugReporter statt Pfad-Duplikat
    assert "BugReporter._path_for_reports()" in text
    assert "BugReporter._append_to_file(" in text
    assert "BugReporter._count_existing_bugs()" in text
    assert "### Prompt für AI-Fix" in text


def test_bug_pull_has_drift_note() -> None:
    text = read("tools/bug_pull.py")
    assert "bug_fetcher" in text  # Hinweis auf Format-Synchronität
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py::test_fetcher_sync_to_markdown -v`
Expected: FAIL.

- [ ] **Step 3: Funktionen an `scripts/core/bug_fetcher.gd` anhängen:**

```gdscript

## ─────────────────────────────────────────────────────────────────
## MARKDOWN-SYNC — neue DB-Bugs ans lokale bug_reports.md anhängen.
## WICHTIG: Block-Format MUSS synchron zu tools/bug_pull.py:build_markdown_block bleiben.
## ─────────────────────────────────────────────────────────────────

## Hängt neue Bugs (Dedup über <!-- remote:<uuid> -->) ans bug_reports.md.
## Returns Anzahl neu hinzugefügter Bugs.
func sync_to_markdown(bugs: Array) -> int:
	if bugs.is_empty():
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
```

- [ ] **Step 4: Drift-Hinweis in `tools/bug_pull.py`** — direkt über der Funktion `def build_markdown_block(` diese Kommentarzeile einfügen:

```python
# WICHTIG: Format synchron halten mit scripts/core/bug_fetcher.gd:_build_remote_block (GDScript-Port).
```

- [ ] **Step 5: Tests laufen lassen (müssen passen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py -v`
Expected: PASS (4 Tests grün).

- [ ] **Step 6: Headless-Parse-Check**

Run: `timeout 30 godot --headless 2>&1 | grep -iE "Parse Error|not declared|bug_fetcher" ; echo done`
Expected: keine Fehlerzeilen (nur `done`).

- [ ] **Step 7: Commit**

```bash
git add scripts/core/bug_fetcher.gd tools/bug_pull.py tests/bug_db_viewer_regressions.py
git commit -m "feat(bug-db): sync_to_markdown + Remote-Block-Builder (Format-Port von bug_pull.py)"
```

---

## Task 3: Optionsmenü — DB-Sektion (Pull-Button + Liste + Status-Toggle)

**Files:**
- Modify: `scripts/core/loc.gd` (Loc-Keys)
- Modify: `options/MMCOptions.gd` (Sektion + Handler + Vars)
- Modify: `tests/bug_db_viewer_regressions.py`

- [ ] **Step 1: Failing test ergänzen** — an `tests/bug_db_viewer_regressions.py` anhängen:

```python
def test_options_db_section() -> None:
    text = read("options/MMCOptions.gd")
    assert "func _bug_db_section() -> void:" in text
    assert "func _on_bug_pull_pressed() -> void:" in text
    assert 'get_node_or_null("/root/BugFetcher")' in text
    assert "is_enabled()" in text
    assert "OPT_BUG_DB_PULL" in text
    # kein bare-Global BugFetcher (Autoload-Order-Lehre)
    assert "BugFetcher." not in text


def test_loc_db_keys() -> None:
    text = read("scripts/core/loc.gd")
    for key in ["OPT_BUG_DB_PULL", "OPT_BUG_DB_PULLING", "OPT_BUG_DB_PULLED", "OPT_BUG_DB_EMPTY"]:
        assert key in text, key
```

- [ ] **Step 2: Test laufen lassen (muss failen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py::test_loc_db_keys -v`
Expected: FAIL.

- [ ] **Step 3: Loc-Keys hinzufügen — ZUERST GREPPEN** (Memory-Regel, Duplicate-Key vermeiden):

```bash
grep -nE "OPT_BUG_DB_PULL|OPT_BUG_DB_PULLING|OPT_BUG_DB_PULLED|OPT_BUG_DB_EMPTY" scripts/core/loc.gd
```
Erwartung: keine Treffer. Dann im `_STRINGS`-Dict neben den bestehenden `OPT_BUG_*`-Keys einfügen (Multi-Language-Format wie die Nachbar-Einträge — de/en/fr/it/es):

```gdscript
	"OPT_BUG_DB_PULL":    {"de": "DB pullen","en": "Pull DB","fr": "Tirer la BdD","it": "Pull DB","es": "Extraer BD"},
	"OPT_BUG_DB_PULLING": {"de": "lade…","en": "loading…","fr": "chargement…","it": "carico…","es": "cargando…"},
	"OPT_BUG_DB_PULLED":  {"de": "%d neue","en": "%d new","fr": "%d nouveaux","it": "%d nuovi","es": "%d nuevos"},
	"OPT_BUG_DB_EMPTY":   {"de": "Keine DB-Einträge","en": "No DB entries","fr": "Aucune entrée BdD","it": "Nessuna voce DB","es": "Sin entradas BD"},
```

- [ ] **Step 4: Vars deklarieren** — in `options/MMCOptions.gd` bei den Bug-Vars (nach `var _bug_list_container: VBoxContainer = null`, ~Zeile 911) ergänzen:

```gdscript
var _bug_db_container: VBoxContainer = null
var _bug_db_toast: Label = null
```

In `_build_bugreport()` zum Reset-Block (wo `_bug_list_container = null`) hinzufügen:

```gdscript
	_bug_db_container = null
	_bug_db_toast = null
```

Und am Ende von `_build_bugreport()` — NACH `_bug_list_section()` — aufrufen:

```gdscript
	_bug_db_section()
```

- [ ] **Step 5: Sektion + Handler hinzufügen** — neue Funktionen in `options/MMCOptions.gd` (z.B. direkt nach `_refresh_bug_list`/`_make_bug_list_row`):

```gdscript
## Editor/Dev-only DB-Sektion. Nur gebaut wenn BugFetcher existiert + enabled.
## Node-Referenz statt bare Global (Autoload-Order-Robustheit, vgl. bug_reporter Fix).
func _bug_db_section() -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null or not fetcher.is_enabled():
		return

	var parts = _row_shell(Loc.t("OPT_BUG_LIST_HEADER") + " (DB)", "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""

	var pull_btn := Button.new()
	pull_btn.text = Loc.t("OPT_BUG_DB_PULL")
	pull_btn.add_theme_font_size_override("font_size", 16)
	pull_btn.pressed.connect(_on_bug_pull_pressed)
	val_col.add_child(pull_btn)

	_bug_db_toast = Label.new()
	_bug_db_toast.text = ""
	_bug_db_toast.add_theme_font_size_override("font_size", 16)
	val_col.add_child(_bug_db_toast)

	_bug_db_container = VBoxContainer.new()
	_bug_db_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bug_db_container.add_theme_constant_override("separation", 4)
	val_col.add_child(_bug_db_container)


func _on_bug_pull_pressed() -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null or not fetcher.is_enabled():
		return
	if _bug_db_toast != null:
		_bug_db_toast.text = Loc.t("OPT_BUG_DB_PULLING")
	var bugs: Array = await fetcher.fetch_bugs()
	_render_db_list(bugs)
	var added: int = fetcher.sync_to_markdown(bugs)
	_refresh_bug_list()
	if _bug_db_toast != null:
		_bug_db_toast.text = Loc.t("OPT_BUG_DB_PULLED") % added


func _render_db_list(bugs: Array) -> void:
	if _bug_db_container == null:
		return
	for c in _bug_db_container.get_children():
		c.queue_free()
	if bugs.is_empty():
		var lbl := Label.new()
		lbl.text = Loc.t("OPT_BUG_DB_EMPTY")
		lbl.add_theme_color_override("font_color", C_INK_FAINT)
		lbl.add_theme_font_size_override("font_size", 16)
		_bug_db_container.add_child(lbl)
		return
	for b in bugs:
		if b is Dictionary:
			_bug_db_container.add_child(_make_db_row(b))


func _make_db_row(bug: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var id_str := str(bug.get("id", ""))
	var status: String = String(bug.get("status", "open"))
	var status_btn := Button.new()
	status_btn.custom_minimum_size = Vector2(100, 0)
	status_btn.add_theme_font_size_override("font_size", 14)
	_apply_status_btn_style(status_btn, status)
	status_btn.pressed.connect(func(): _on_db_status_toggle(id_str, status))
	row.add_child(status_btn)

	var sev := String(bug.get("severity", "?"))
	var sev_lbl := Label.new()
	sev_lbl.text = sev.to_upper()
	sev_lbl.custom_minimum_size = Vector2(80, 0)
	sev_lbl.add_theme_color_override("font_color", _severity_color(sev))
	sev_lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(sev_lbl)

	var tester_lbl := Label.new()
	tester_lbl.text = String(bug.get("tester_name", "")) if bug.get("tester_name") else "(anonym)"
	tester_lbl.custom_minimum_size = Vector2(120, 0)
	tester_lbl.add_theme_color_override("font_color", C_SECONDARY)
	tester_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(tester_lbl)

	var desc_text := String(bug.get("description", ""))
	if desc_text.length() > 50:
		desc_text = desc_text.substr(0, 47) + "..."
	var desc_lbl := Label.new()
	desc_lbl.text = desc_text
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_color_override("font_color", C_INK)
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.clip_text = true
	row.add_child(desc_lbl)

	var ts_lbl := Label.new()
	ts_lbl.text = String(bug.get("created_at", "")).replace("T", " ").substr(0, 19)
	ts_lbl.custom_minimum_size = Vector2(160, 0)
	ts_lbl.add_theme_color_override("font_color", C_INK_FAINT)
	ts_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(ts_lbl)

	return row


func _on_db_status_toggle(id: String, current: String) -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null:
		return
	var new_status := "fixed" if current == "open" else "open"
	var ok: bool = await fetcher.set_status(id, new_status)
	if ok:
		_on_bug_pull_pressed()
```

- [ ] **Step 6: Tests laufen lassen (müssen passen)**

Run: `python -m pytest tests/bug_db_viewer_regressions.py -v`
Expected: PASS (6 Tests grün).

- [ ] **Step 7: Headless-Parse-Check**

Run: `timeout 30 godot --headless 2>&1 | grep -iE "Parse Error|not declared|MMCOptions|bug_fetcher" ; echo done`
Expected: keine Fehlerzeilen (nur `done`).

- [ ] **Step 8: Commit**

```bash
git add scripts/core/loc.gd options/MMCOptions.gd tests/bug_db_viewer_regressions.py
git commit -m "feat(bug-db): DB-Sektion im Optionsmenü (Pull-Button, Liste, Status-Toggle)"
```

---

## Abschluss

- [ ] Editor neu starten (Autoload `BugFetcher` registrieren). `tools/.env` muss SUPABASE_URL + service-key haben.
- [ ] Manuell: Optionsmenü → Bug-Tab → DB-Sektion sichtbar → „DB pullen" → Einträge erscheinen, neue landen in `bug_reports.md`, Status-Toggle ändert die DB-Zeile (Supabase-Dashboard prüfen).
- [ ] Verifizieren: im exportierten Build ist die DB-Sektion NICHT sichtbar (editor-Guard).
- [ ] PMTool-Task `ff8a980e-5954-4746-9aa7-cfc54d0ae21e` → Done (nach manueller Verifikation).
- [ ] Memory [[reference-bug-reports]] um BugFetcher/DB-Viewer ergänzen.

## Self-Review (Spec-Abdeckung)

- §2 Editor-only + .env-Key → Task 1 (`_load_env`, `OS.has_feature`) ✅
- §3.1 BugFetcher fetch/set_status/sync → Task 1 + 2 ✅
- §3.2 MMCOptions DB-Sektion, Node-Referenz, Status-Toggle → Task 3 ✅
- §3.3 Loc-Keys → Task 3 ✅
- §4 Datenfluss (pull→render→sync→refresh) → Task 3 `_on_bug_pull_pressed` ✅
- §5 Fehlerbehandlung (disabled→keine Sektion, [] bei Fehler) → Task 1/3 ✅
- §6 Testing → statische Asserts Task 1–3 ✅
- §7 Drift-Hinweis → Task 2 Step 4 ✅
- §8 YAGNI (kein Delete, kein anon-SELECT) → eingehalten ✅

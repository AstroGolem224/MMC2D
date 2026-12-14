# Bug Report Formular — Design

**Datum:** 2026-05-28
**Projekt:** MMC (Meat Machine Cycle)
**Scope:** Neuer Tab im Options-Menü zum lokalen Erfassen von Bugs mit Auto-Snapshot
des Spielzustands und Ring-Buffer der letzten 10 s EventBus-Events.

---

## 1. Ziel

Schnelles, niederschwelliges Bug-Reporting während des Spiels. Spieler (primär:
Matthias selbst beim Testen) drückt ESC → Options → Tab "Bug Report" → tippt
1–2 Sätze → Submit. Alles weitere (Game-State, System-Info, jüngste Events,
optional Screenshot) wird automatisch erfasst und an eine wachsende
`bug_reports.md` angehängt. Ein vorformulierter AI-Fix-Prompt liegt jedem
Eintrag bei, sodass Matthias den Block direkt in Forge pasten kann.

Nicht-Ziel: Upload, Crash-Recovery, Replay-Aufzeichnung.

---

## 2. Komponenten

### 2.1 `BugReporter` (neuer Autoload)

Pfad: `scripts/core/bug_reporter.gd`
Autoload-Name: `BugReporter`
Reihenfolge: **nach** `EventBus`, `RunManager`, `GameManager`, `SettingsManager`,
da Connect auf EventBus erfolgt und Snapshot diese Manager liest.

Verantwortlichkeiten:
- Beim Start: Auto-Connect auf **alle** EventBus-Signale via
  `EventBus.get_signal_list()`. Pro Signal eine `Callable` mit gebundenem
  `signal_id` (Int) — keine String-Lookups zur Laufzeit.
- Ring-Buffer pflegen (Fixed-Size 256, allokationsfrei im Hot-Path).
- `submit_report(description, severity, attach_screenshot) -> Result` exposen.
- Counter pro Session: `bug_count` (für `Bug #N`-Nummerierung — gelesen aus
  Datei beim `_ready` durch Zählen der `## Bug #`-Headlines, persistent).

### 2.2 Bug-Report Tab in `MMCOptions`

Neuer Tab-Eintrag in `TABS` (`MMCOptions.gd:37`):
```gdscript
{"id": "bugreport", "label_key": "OPT_TAB_BUGREPORT"},
```

Neue Build-Funktion `_build_bugreport()`, neue `_subheader_for()`-Arm,
neue Loc-Keys.

Layout (top-down):
- **Severity-Dropdown** (Crash / Bug / Glitch / Suggestion) — default: Bug
- **Beschreibungsfeld** (`TextEdit`, 6 Zeilen, scrollbar, placeholder "Was ist passiert?")
- **Checkbox** "Screenshot anhängen" — default: on
- **Submit-Button** "Bug abschicken" — disabled wenn description.strip() leer
- **Toast-Zone** (Label, fade-out nach 3 s): grün "✓ Bug #14 gespeichert", rot bei Fehler
- **Footer-Row** mit zwei Links:
  - "📄 Bug-Datei öffnen" → `OS.shell_open()` auf den File-Pfad
  - "📁 Ordner öffnen" → `OS.shell_open()` auf den Folder-Pfad
  - Beide disabled wenn Datei noch nicht existiert.
- **Hint-Label** klein, faint: `"→ user://bug_reports.md"` (oder Editor-Pfad)

### 2.3 Loc-Keys (DE/EN)

```
OPT_TAB_BUGREPORT       "Bug Report" / "Bug Report"
OPT_SUBHDR_BUGREPORT    "Bugs melden — lokal gespeichert" / "Report bugs — saved locally"
OPT_BUG_SEVERITY        "Schweregrad" / "Severity"
OPT_BUG_SEV_CRASH       "Absturz" / "Crash"
OPT_BUG_SEV_BUG         "Bug" / "Bug"
OPT_BUG_SEV_GLITCH      "Glitch" / "Glitch"
OPT_BUG_SEV_SUGGESTION  "Vorschlag" / "Suggestion"
OPT_BUG_DESC            "Beschreibung" / "Description"
OPT_BUG_DESC_PLACEHOLDER "Was ist passiert?" / "What happened?"
OPT_BUG_SCREENSHOT      "Screenshot anhängen" / "Attach screenshot"
OPT_BUG_SUBMIT          "Bug abschicken" / "Submit bug"
OPT_BUG_OPEN_FILE       "Bug-Datei öffnen" / "Open bug file"
OPT_BUG_OPEN_FOLDER     "Ordner öffnen" / "Open folder"
OPT_BUG_SAVED           "✓ Bug #%d gespeichert" / "✓ Bug #%d saved"
OPT_BUG_ERROR           "✗ Speichern fehlgeschlagen" / "✗ Save failed"
```

Pfad: `scripts/core/loc.gd` (Translation-Dict). **Vor Insert grepen** (siehe
Memory `feedback_grep_before_dict_insert`).

---

## 3. Ring-Buffer Performance-Modell

### 3.1 Datenstruktur

```gdscript
# Fixed-Size, pre-allocated. Kein Array.append() im Hot-Path.
const RING_SIZE := 256
var _ring_ts:     PackedInt64Array       # Time.get_ticks_msec()
var _ring_sig:   PackedInt32Array        # signal_id (Index in _signal_names)
var _ring_args:  Array                   # Variant per slot
var _ring_count: PackedInt32Array        # coalescing-counter

var _head: int = 0      # next write index
var _filled: int = 0    # 0..RING_SIZE
var _signal_names: PackedStringArray     # int → name lookup, built once
```

### 3.2 Connect-Phase (`_ready`)

```gdscript
for sig_dict in EventBus.get_signal_list():
    var name: String = sig_dict["name"]
    var sig_id: int = _signal_names.size()
    _signal_names.append(name)
    # Variadic adapter: alle EventBus-Signale haben 0..3 Args
    EventBus.connect(name, _make_recorder(sig_id))
```

`_make_recorder(sig_id)` gibt ein `Callable.bind(sig_id)` zurück, das die
Args als Variant ins Ring schiebt. Wir nutzen vier Adapter-Funktionen
(`_rec0`, `_rec1`, `_rec2`, `_rec3`) je nach Argument-Anzahl des Signals
(aus `sig_dict["args"]`), damit kein dynamisches `callv` nötig ist.

### 3.3 Hot-Path Record-Logik

```gdscript
func _record(sig_id: int, args: Variant) -> void:
    var now := Time.get_ticks_msec()
    # Coalescing: gleiche Signal-ID UND ≤250ms seit letztem Entry → counter++
    if _filled > 0:
        var last_idx := (_head - 1 + RING_SIZE) % RING_SIZE
        if _ring_sig[last_idx] == sig_id and now - _ring_ts[last_idx] <= 250:
            _ring_count[last_idx] += 1
            _ring_ts[last_idx] = now  # refresh, damit Window-Filter greift
            return
    _ring_ts[_head] = now
    _ring_sig[_head] = sig_id
    _ring_args[_head] = args        # Variant-Assign, kein Format
                                    # Coalescing-Pfad oben dropt args späterer
                                    # Emits — first-args-win, count zeigt Rate.
    _ring_count[_head] = 1
    _head = (_head + 1) % RING_SIZE
    _filled = min(_filled + 1, RING_SIZE)
```

Kosten pro Emit: 2 Reads, 4 Writes auf packed arrays, eine Modulo. Kein
String-Format, kein Alloc. **Auch bei 1000 enemy_killed/s entsteht 1 einziger
Entry mit `count = 1000`.**

### 3.4 Dump

Beim Submit: über `_filled` Einträge iterieren, jüngste zuerst, abbrechen
sobald `now - ts > 10_000`. Erst dann Strings formatieren (`"T-3.2s ×14"`).

### 3.5 Verworfene Alternativen

- **Per-Frame Garbage-Collect der Buffer** — unnötig, Window-Filter beim Dump reicht.
- **Pause-Mode-Switch (nur in Debug-Build aktiv)** — User will's auch im Release, Overhead ist negligible.
- **Eine globale Counter-Map ohne Reihenfolge** — verliert chronologische Information die für Bugs essentiell ist.

---

## 4. Snapshot-Format

Beim Submit baut `BugReporter` ein Markdown-Block und appendet ihn an die
Datei. Format:

```markdown
## Bug #14 — 2026-05-28 14:13:37
**Severity:** Bug
**Build:** v0.x.y · commit abc123 · session 7f2a
**System:** Linux 6.19.12 · KDE Wayland · NVIDIA RTX 5090 · Godot 4.x.y
**Renderer:** Vulkan Forward+ · MSAA 4× · VSync on · Resolution 2404×1315

### Run-Kontext
- **Biome:** 01_office (Arena 2/5)
- **Run-Zeit:** 04:21 · **Biom-Zeit:** 01:47
- **Char:** klaus · **Level:** 7 · **XP:** 142/300
- **HP:** 65/100 · **Coins:** 142
- **Aktive Waffen:** stapler_v1, paper_cannon
- **Passives:** 404_error, beamten_mentalitaet
- **Position:** (412.3, -88.7)

### Beschreibung
> stapler triggert keine projektile mehr nach pickup von paper_cannon

### Letzte 10 s Events (jüngste zuerst)
- T-0.3s  player_damaged (8.0, src=trash_drone)
- T-1.2s  weapon_fired ×3 (paper_cannon)
- T-3.9s  enemy_killed ×11
- T-4.1s  damage_dealt ×38
- T-6.0s  enemy_spawned ×14
- T-7.2s  weapon_choice_offered
- T-7.2s  weapon_acquired (paper_cannon)
- T-9.8s  room_entered (idx=2, type=arena)

### Screenshot
![Bug 14](bug_screenshots/bug_2026-05-28_141337.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter
> Bug Severity=Bug: "stapler triggert keine projektile mehr nach pickup
> von paper_cannon". Game-State zum Bug-Zeitpunkt: Biom=01_office Arena 2/5,
> Char=klaus Lv7, aktive Waffen=[stapler_v1, paper_cannon],
> Position=(412.3, -88.7). Event-Trace siehe Markdown-Block.
>
> Untersuche zuerst: scripts/weapons/stapler_v1.gd, scripts/core/weapon_manager.gd,
> sowie alle EventBus-Connections in beiden. Stelle Verständnisfragen wenn
> der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
```

Der AI-Prompt wird **schablonenhaft** generiert: Severity, Description, Biom,
Char, Waffen, Position kommen automatisch rein. Die "Untersuche zuerst"-Liste
ist heuristisch: enthält Pfad-Hinweise basierend auf den Waffen-IDs in
`active_weapons` (Lookup: `weapon_id → script_path`).

---

## 5. Datenquellen (Snapshot-Felder → Source)

| Feld              | Quelle                                                          |
|-------------------|-----------------------------------------------------------------|
| `Build`           | `ProjectSettings.get_setting("application/config/version")`     |
| `commit`          | `ProjectSettings` Custom-Key oder build-time-injected            |
| `session`         | Random-Hex bei BugReporter `_ready`                              |
| `System`          | `OS.get_distribution_name() + OS.get_version()`                  |
|                   | + `DisplayServer.get_name()` + `OS.get_video_adapter_driver_info()` |
| `Renderer`        | `ProjectSettings rendering/renderer/rendering_method`            |
|                   | + `Viewport.msaa_2d` + `DisplayServer.window_get_vsync_mode()`   |
| `Resolution`      | `DisplayServer.window_get_size()`                                |
| `Biome`           | `RunManager.selected_biome_scene` + `arena_index`                |
| `Run-Zeit`        | `RunManager.run_started_at_msec` (NEU) — Diff zu `Time.get_ticks_msec()` |
| `Biom-Zeit`       | `RunManager.biome_started_at_msec` (NEU) — Diff                  |
| `Char`            | `RunManager.selected_character_id`                               |
| `Level/XP`        | `RunManager.xp_level`, `RunManager.xp_current`                   |
| `HP`              | `Player.hp` / `Player.max_hp` via Group-Lookup `"player"`         |
| `Coins`           | `RunManager.scrap` oder Äquivalent                               |
| `Waffen`          | `Player.weapon_slots` (IDs)                                      |
| `Passives`        | `RunManager.active_passives`                                     |
| `Position`        | Player-Node `global_position`                                    |

**Wenn Run nicht aktiv** (Main-Menu): Felder als `n/a` rendern, kein Crash.

**Run/Biom-Zeit:** `BugReporter` abonniert `EventBus.run_started` und
`EventBus.room_entered` selbst und tracked die Start-Timestamps autark. Keine
Änderung an `RunManager` nötig. Bei `room_entered` mit gewechseltem
`selected_biome_index` wird `biome_started_at_msec` resettet.

---

## 6. Dateipfade

```gdscript
const REPORTS_FILE_USER := "user://bug_reports.md"
const SCREENSHOT_DIR_USER := "user://bug_screenshots/"
const REPORTS_FILE_RES := "res://docs/bug_reports/bug_reports.md"
const SCREENSHOT_DIR_RES := "res://docs/bug_reports/screenshots/"

func _path_for_reports() -> String:
    return REPORTS_FILE_RES if OS.has_feature("editor") else REPORTS_FILE_USER
```

`res://docs/bug_reports/` wird ins Repo committed (mit `.gitkeep`). Im
exportierten Build greift `user://`.

**Schreibstrategie (Append):**
1. Wenn Datei nicht existiert: `FileAccess.WRITE`, Header `# MMC Bug Reports\n\n` + Eintrag.
2. Sonst: `FileAccess.READ_WRITE`, `seek_end()`, append.
3. Nach Write: `flush()`.

**Bug-Nummer:** Beim `_ready` einmal die Datei lesen, `## Bug #` zählen.
`_bug_counter = max_gefunden + 1`.

---

## 7. Screenshot-Aufnahme

```gdscript
func _take_screenshot() -> String:
    var img := get_viewport().get_texture().get_image()
    var ts := Time.get_datetime_string_from_system().replace(":", "").replace("-", "")
    var fname := "bug_%s.png" % ts
    var path := _screenshot_dir() + fname
    DirAccess.make_dir_recursive_absolute(_screenshot_dir())
    var err := img.save_png(path)
    return fname if err == OK else ""
```

Aufgenommen **bevor** das Options-Menü angezeigt wird? Nein — die Menu-CanvasLayer
wäre mit drauf. Lösung: Beim Klick auf "Bug abschicken" das Menü kurz auf
`visible = false` setzen → `await get_tree().process_frame` → Screenshot →
`visible = true` → Submit. **Alternative**, sauberer: Screenshot **beim Öffnen
des Menüs** automatisch nehmen und cachen (`var _last_open_screenshot: Image`).
So bekommt der User den Frame *vor* dem Menü-Öffnen — was er sehen wollte als
er ESC drückte. **Bevorzugt: zweite Variante.**

---

## 8. Edge Cases

| Case                                | Verhalten                                                  |
|-------------------------------------|------------------------------------------------------------|
| Beschreibung leer                   | Submit disabled, kein Feedback nötig                       |
| Run nicht aktiv (Main-Menu)         | Felder = "n/a", Snapshot funktioniert                      |
| Bug-File noch nicht da              | Open-Buttons disabled, Submit erzeugt File                 |
| Datei-Schreibfehler                 | `DebugLogger.error("BugReporter", err)` + roter Toast      |
| Screenshot-Speicherfehler           | Eintrag wird trotzdem geschrieben, Markdown-Bild-Link wegfallen lassen |
| Ring-Buffer empty (frisch geladen)  | Section "Letzte 10 s Events" zeigt "(keine Events)"        |
| Sehr lange Description (>4 KB)      | Akzeptieren, kein Truncate                                 |
| Submit während Pause toggle race    | `BugReporter` läuft mit `PROCESS_MODE_ALWAYS`, kein Issue  |

---

## 9. Tests

`tests/bug_report_regressions.py` existiert bereits — Inhalt unklar, vor Plan
inspizieren und ggf. erweitern. Zusätzlich:

- Unit-Test (GDScript Test Agent): `BugReporter._record()` mit 1000
  Aufrufen → coalescing reduziert auf ≤4 Entries.
- Smoke-Test: Tab im Menü baut auf ohne Crash bei `RunManager` ohne aktivem Run.
- Smoke-Test: `submit_report("test", "Bug", false)` schreibt validen Markdown-Block,
  Datei parseable als Markdown (keine kaputten Tabellen).

---

## 10. Out of Scope

- Server-Upload, Sentry, GitHub-Issue-API
- Crash-Detection / Post-Crash-Report (Godot kann nach Crash nicht mehr schreiben)
- Video-Replay
- Multi-Language im AI-Prompt (immer Deutsch)
- Bug-Liste / Edit / Delete im UI (User editiert die `.md` manuell)
- Sync zwischen mehreren Geräten

---

## 11. Implementation-Reihenfolge (Vorschau für Plan)

1. `BugReporter` Autoload Skeleton, Connect, Ring-Buffer, Unit-Test
2. Snapshot-Builder ohne UI (callable via Console: `BugReporter.submit_report("test", "Bug", false)`)
3. Tab-Integration in `MMCOptions`
4. Loc-Keys DE/EN
5. Screenshot-Logik
6. Open-File / Open-Folder Buttons
7. AI-Prompt-Template + Weapon→Path-Heuristik
8. Tests + Smoke-Run im Editor

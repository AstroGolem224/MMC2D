# Prompt Rules & Agent Workflow

_Aggregated from Master_Compendium.md → ## AI Prompts & Agent Workflow._

## AI Prompts & Agent Workflow

### GDScript Test & Fix Agent – CLI-Nutzung

<details><summary>Sources</summary>

- `meat-machine-cycle/scripts/tools/README_TEST_AGENT.md`

</details>

Kurze Referenz für den Agent-Workflow (Godot 4.6).

#### Parse-Check (nur prüfen, nicht ausführen)

```bash
godot --path "<ABSOLUTER_ODER_RELATIVER_PFAD_ZUM_PROJEKT>" --script "res://pfad/zum/skript.gd" --check-only
```

- Exit-Code **0** = kein Parse-/Statik-Fehler.
- Fehler erscheinen auf **stderr** (Datei, Zeile, Meldung).

#### Headless ausführen

Skript muss `SceneTree` oder `MainLoop` erweitern.

```bash
godot --path "<PROJEKT>" --headless --script "res://scripts/tools/headless_test.gd"
```

Zum Testen, ob die CLI funktioniert:

```bash
godot --path . --headless -s res://scripts/tools/headless_test.gd
```

(Aus Projektroot von meat-machine-cycle.)

#### Godot-Binary

- Wenn `godot` nicht im PATH: voller Pfad angeben, z. B.  
  `"C:/Program Files/Godot/godot.exe"` (Windows) oder wo du 4.6.1 installiert hast.
- Unter macOS: z. B. `Godot.app/Contents/MacOS/Godot`.

#### Agent-Regel

Die Cursor-Regel `.cursor/rules/gdscript-test-and-fix-agent.mdc` beschreibt den vollständigen Ablauf: Check → Fehler parsen → fixen → wiederholen bis OK oder Limit.

### GDScript Test Agent (UI)

<details><summary>Sources</summary>

- `meat-machine-cycle/addons/gdscript_test_agent/README.md`

</details>

Editor-Plugin: UI für den GDScript Test & Fix Agent.

#### Aktivierung

1. **Projekt → Projekt → Einstellungen → Plugins**
2. Plugin **"GDScript Test Agent"** aktivieren (Häkchen setzen).
3. Unten im Editor erscheint der Tab **"GDScript Test Agent"**.

#### Nutzung

- **Godot:** Pfad zur Godot-Binary. Leer lassen = aktuelle Editor-Instanz (empfohlen).
- **Skript:** `res://pfad/zum/skript.gd` – oder **"Aktuelles"** klicken, um das gerade geöffnete Skript zu übernehmen.
- **Check (--check-only):** Führt den Parse-Check aus und zeigt die Ausgabe. Exit 0 = OK.
- **Befehl kopieren:** Kopiert den exakten Check-Befehl in die Zwischenablage – in Cursor/Terminal einfügen oder an den Cursor-Agenten übergeben.

**Cursor-Agent:** Die Hinweiszeile verweist auf die Regel „GDScript Test & Fix Agent“. In Cursor kannst du den kopierten Befehl nutzen oder den Agenten bitten, das Skript nach dieser Regel zu prüfen und zu verbessern.

Die Godot-Pfad-Einstellung wird unter `user://gdscript_test_agent.cfg` gespeichert.

### Implementation Manual: PM Tool + TM-lite Knowledge Base Architecture

<details><summary>Sources</summary>

- `.claude/Implementation_Manual.md`

</details>

> Version 1.0 — 2026-03-25
> Dieses Dokument beschreibt die vollstaendige Architektur fuer AI-Agent Task-Tracking und Wissensmanagement.
> Kann jedem Claude Code Agent gegeben werden, der das System nutzen soll.

---

#### 1. Architektur-Ueberblick

Zwei Systeme, zwei Rollen, keine Ueberschneidung:

```
┌─────────────────────────────────┐     ┌─────────────────────────────────┐
│         PM TOOL (FastAPI)       │     │      TM-LITE VAULT (Obsidian)   │
│                                 │     │                                 │
│  - Backlog / Sprint / Status    │     │  - Lessons Learned              │
│  - Task-Erstellung              │     │  - Patterns & Best Practices    │
│  - Prioritaeten                 │     │  - Projekt-Kontext              │
│  - Kommentare                   │     │  - Handover-Referenzen          │
│                                 │     │                                 │
│  EINZIGE Task-Quelle            │     │  EINZIGE Wissensquelle          │
│  "Was steht an?"                │     │  "Was weiss ich?"               │
└────────────┬────────────────────┘     └────────────┬────────────────────┘
             │                                       │
             │              ┌─────────┐              │
             └──────────────┤  AGENT  ├──────────────┘
                            └────┬────┘
                                 │
                          Lesson Bridge
                       (mandatory, nach jedem
                        abgeschlossenen Task)
```

##### Grundregeln

1. **Keine Tasks in TM-lite erstellen** — `create_task` und `update_task` werden nicht genutzt
2. **PM Tool ist Task Authority** — alle Tasks, Status-Updates, Priorisierungen
3. **TM-lite ist Knowledge Base** — Lessons, Patterns, Context-Suche
4. **Lesson Bridge ist mandatory** — nach JEDEM abgeschlossenen Task mindestens ein `log_lesson` oder `log_pattern`
5. **Kein bidirektionaler Sync** — die Systeme sind entkoppelt, verbunden nur durch die Lesson Bridge

---

#### 2. PM Tool API

##### Verbindung

```
Base URL:  http://100.115.61.30:8000/api
Frontend:  http://100.115.61.30:8000
Stack:     FastAPI + Vue 3 + SQLite
Netzwerk:  Lokales LAN / Tailscale
```

##### Endpoints

| Intent | Method | Endpoint | Body |
|--------|--------|----------|------|
| Projekte auflisten | GET | `/api/projects` | — |
| Tasks eines Projekts | GET | `/api/projects/{project_id}/tasks` | — |
| Task erstellen | POST | `/api/tasks` | `{"title", "description", "project_id", "column_id", "priority", "agent"}` |
| Task updaten | PUT | `/api/tasks/{task_id}` | `{"column_id"}` (zum Verschieben in Done-Spalte) |
| Kommentar hinzufuegen | POST | `/api/comments` | `{"task_id", "content"}` |

##### Beispiel: Task erstellen

```bash
### 1. Project ID holen
PROJECT_ID=$(curl -s http://100.115.61.30:8000/api/projects | \
  python3 -c "import json,sys; [print(p['id']) for p in json.load(sys.stdin) if p['name']=='MMC']")

### 2. Backlog-Spalte finden (erste Spalte des Projekts)
BACKLOG_COL=$(curl -s "http://100.115.61.30:8000/api/projects/$PROJECT_ID/tasks" | \
  python3 -c "import json,sys; print(json.load(sys.stdin)[0]['column_id'] if json.load(sys.stdin) else '')" 2>/dev/null)

### 3. Task anlegen
curl -s -X POST http://100.115.61.30:8000/api/tasks \
  -H "Content-Type: application/json" \
  -d "{
    \"title\": \"Feature XYZ implementieren\",
    \"description\": \"Beschreibung der Aufgabe\",
    \"project_id\": \"$PROJECT_ID\",
    \"column_id\": \"$BACKLOG_COL\",
    \"priority\": \"high\",
    \"agent\": \"Forge\"
  }"
```

##### Beispiel: Task als Done markieren

```bash
### Done-Spalte hat kind="done" — aus GET /api/projects Response ablesen
curl -s -X PUT "http://100.115.61.30:8000/api/tasks/$TASK_ID" \
  -H "Content-Type: application/json" \
  -d "{\"column_id\": \"$DONE_COLUMN_ID\"}"
```

---

#### 3. TM-lite Vault (MCP Server)

##### Verbindung

TM-lite laeuft als MCP Server und schreibt direkt in eine Obsidian Vault.

```json
// settings.json — mcpServers
"tm-lite": {
  "command": "<python-venv>/python.exe",
  "args": ["<tm-lite-repo>/server.py"],
  "env": {
    "VAULT_TASKS_PATH": "<obsidian-vault>/Tasks",
    "MOC_PATH": "<obsidian-vault>/Tasks.md",
    "AGENT_MEMORY_PATH": "<obsidian-vault>/Agent-Memory"
  }
}
```

##### Erlaubte Tools (Knowledge-only)

| Tool | Zweck | Wann nutzen |
|------|-------|-------------|
| `get_lessons(query=...)` | Vergangene Fehler + Loesungen abrufen | Session-Start, vor komplexen Tasks |
| `get_patterns(query=...)` | Bewaehrte Muster abrufen | Session-Start, bei Architektur-Entscheidungen |
| `search_context(query=...)` | Kontext-Suche ueber alle Tasks | Wenn spezifisches Wissen gebraucht wird |
| `log_lesson(mistake, solution, category)` | **MANDATORY** nach Task-Abschluss | Lesson Bridge |
| `log_pattern(name, description, example)` | **MANDATORY** wenn Pattern erkannt | Lesson Bridge |
| `add_context(task_id, content, context_type)` | Notizen an bestehende Eintraege | Waehrend der Arbeit |

##### NICHT erlaubte Tools

| Tool | Warum nicht |
|------|-------------|
| `create_task` | Tasks leben im PM Tool |
| `update_task` | Tasks leben im PM Tool |
| `list_tasks` | Tasks leben im PM Tool |
| `next_task` | Tasks leben im PM Tool |

##### Vault-Struktur

```
<obsidian-vault>/
├── Tasks.md                    # Knowledge Index (KEIN Task-Index mehr)
├── Agent-Memory/
│   ├── Lessons.md              # Gesammelte Fehler + Loesungen
│   ├── Patterns.md             # Bewaehrte Muster + Code-Beispiele
│   ├── Projects.md             # Projekt-Kontext + Status
│   └── User-Profile.md         # User-Infos + Workflow
├── Tasks/
│   └── Archiv/                 # 290 historische Task-Dateien (read-only)
└── Archiv/                     # Historische Dateien (Bugs-and-Improvements etc.)
```

##### Lesson-Kategorien

| Kategorie | Wann |
|-----------|------|
| `bug-fix` | Ein Bug wurde gefixt |
| `architecture` | Architektur-Entscheidung oder -Fehler |
| `workflow` | Prozess/Workflow-Erkenntnis |
| `tool-usage` | Tool/API-spezifisches Wissen |
| `encoding` | Encoding/Plattform-Probleme |
| `user-preference` | User-Praeferenz gelernt |

---

#### 4. Session-Lifecycle

##### 4.1 Session-Start (Boot Sequence)

```
Schritt 0:  Projekt auswaehlen
            → GET /api/projects → User fragen oder automatisch zuordnen

Schritt 1:  Parallel laden:
            A) PM Tool Tasks     → GET /api/projects/{id}/tasks
            B) TM-lite Knowledge → get_lessons() + get_patterns() + search_context()
            C) Letzter Handover  → Glob("**/.claude/HANDOVER-*.md")
            D) Scheduled Tasks   → list_scheduled_tasks()

Schritt 2:  Session-Plan schreiben
            → .claude/SESSION-PLAN-YYYY-MM-DD.md
            → Mermaid-Architekturdiagramm
            → "Was steht heute an?"

Schritt 3:  4h-Commit-Reminder pruefen
            → git log -1 --format="%ci"

Schritt 4:  Ready-Output:
            ✓ Project: NAME
            ✓ Open tasks: N (PM Tool)
            ✓ Knowledge: N lessons, N patterns loaded
            ✓ Last handover: DATE
```

##### 4.2 Waehrend der Arbeit

```
Task starten:
  1. PM Tool: POST /api/tasks (wenn noch nicht vorhanden)
  2. Arbeiten

Fortschritt dokumentieren:
  1. PM Tool: POST /api/comments (signifikante Entscheidungen/Blocker)

Task abschliessen:
  1. PM Tool: PUT /api/tasks/{id} → Done-Spalte
  2. LESSON BRIDGE (mandatory):
     → log_lesson() ODER log_pattern() ODER beides
     → NIEMALS skippen
```

##### 4.3 Session-Ende ("Gute Nacht")

Trigger-Woerter: "Gute Nacht", "bye", "done for today", "schluss", "tschuess"

```
Schritt 1:  Handover schreiben
            → .claude/HANDOVER-YYYY-MM-DD-HH-MM.md
            → Was gemacht, offene Tasks, Entscheidungen, naechste Schritte

Schritt 2:  Lesson Bridge fuer ALLE erledigten Tasks der Session
            → Mindestens ein log_lesson/log_pattern pro Task

Schritt 3:  Git commit + push
            → git add .claude/HANDOVER-*.md .claude/SESSION-PLAN-*.md
            → git commit -m "handover: session YYYY-MM-DD"
            → git push (nach User-Bestaetigung wenn Code-Aenderungen vorhanden)

Schritt 4:  PM Tool updaten
            → POST /api/comments auf alle bearbeiteten Tasks
```

---

#### 5. Lesson Bridge — Das Kernstueck

Die Lesson Bridge ist der Mechanismus der Wissen aus der Arbeit extrahiert und persistent macht.

##### Wann feuert sie?

| Trigger | Automatik |
|---------|-----------|
| Task im PM Tool als Done markiert | Agent-Verhalten (Skill-Regel) |
| `git commit` erfolgreich | **Automatischer Hook** (PostToolUse) |
| Session-Ende ("Gute Nacht") | Agent-Verhalten (Skill-Regel) |

##### Was wird geloggt?

```
Immer mindestens EINS davon:

1. Bug gefixt?
   → log_lesson(
       mistake="Was war das Problem",
       solution="Wie wurde es geloest",
       category="bug-fix"
     )

2. Pattern erkannt?
   → log_pattern(
       name="Pattern-Name",
       description="Wann und wie anwenden",
       example="Code-Beispiel"
     )

3. Keins von beiden?
   → log_lesson(
       mistake="Was wurde implementiert/entschieden",
       solution="Wie und warum so",
       category="workflow"
     )
```

##### Automatischer Hook (PostToolUse)

Nach jedem `git commit` wird automatisch ein Reminder in den Agent-Context injiziert:

```python
### hooks/lesson-bridge-hook.py
### Wird in settings.json als PostToolUse Hook registriert

import json, sys

data = json.load(sys.stdin)
tool_name = data.get("tool_name", "")
tool_input = data.get("tool_input", {})
tool_output = data.get("tool_output", "")

### Nur bei Bash + git commit
if tool_name != "Bash":
    sys.exit(0)
if "git commit" not in tool_input.get("command", ""):
    sys.exit(0)

### Nur bei erfolgreichem Commit
output = str(tool_output)
if "nothing to commit" in output or "error" in output.lower():
    sys.exit(0)

### Reminder injizieren
result = {
    "hookSpecificOutput": {
        "hookEventName": "PostToolUse",
        "additionalContext": (
            "LESSON BRIDGE (MANDATORY): A git commit just completed. "
            "You MUST now log at least one knowledge entry to TM-lite Vault:\n"
            "- Bug fixed? -> log_lesson(category='bug-fix')\n"
            "- Pattern found? -> log_pattern()\n"
            "- Neither? -> log_lesson(category='workflow') with key decisions\n"
            "This is NOT optional. Do it now before continuing."
        )
    }
}
print(json.dumps(result))
```

##### Hook-Registrierung in settings.json

```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "python \"<pfad>/hooks/lesson-bridge-hook.py\"",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

---

#### 6. Handover-Format

Handover-Dateien sichern Session-Kontinuitaet ueber Sessions hinweg.

##### Datei-Pfad

```
<project_root>/.claude/HANDOVER-YYYY-MM-DD-HH-MM.md
```

##### Template

```markdown
### Handover — YYYY-MM-DD HH:MM
**Project:** <PROJECT_NAME>
**Agent:** <AGENT_NAME>

#### Was wurde heute gemacht
- Task A: [Beschreibung + Ergebnis]
- Task B: [Beschreibung + Ergebnis]
- Entscheidung: [Was und warum]

#### Offene Tasks
- [PM Tool Task-ID] — [Titel] — [Status]
- [PM Tool Task-ID] — [Titel] — [Status]

#### Wichtige Entscheidungen
- [Entscheidung 1: Was + Warum + Alternativen die verworfen wurden]

#### Naechste Schritte
- [Was als erstes in der naechsten Session angehen]

#### Blockers / Offene Fragen
- [Ungeloeste Probleme oder fehlende Infos]
```

---

#### 7. Session-Plan-Format

##### Datei-Pfad

```
<project_root>/.claude/SESSION-PLAN-YYYY-MM-DD.md
```

##### Template

```markdown
### Session Plan — YYYY-MM-DD
**Project:** <PROJECT_NAME>
**Agent:** <AGENT_NAME>
**Session start:** HH:MM

#### Active Tasks (PM Tool)
| ID | Titel | Priority | Status |
|----|-------|----------|--------|
| ... | ... | ... | ... |

#### Relevant Knowledge (TM-lite)
- Lesson: [relevante Lesson fuer heutige Arbeit]
- Pattern: [relevantes Pattern]

#### Last Handover Summary
- [Punkt 1]
- [Punkt 2]
- [Punkt 3]

#### Architecture (current state)

```mermaid
flowchart TD
  A[Component] --> B[Component]
```

#### Today's Focus
[Was heute gemacht wird — nach Ruecksprache mit User]

#### Open Questions
[Unklarheiten aus dem Context-Load]
```

---

#### 8. Error Handling

| Situation | Aktion |
|-----------|--------|
| PM Tool nicht erreichbar | Stopp. User fragen: offline weiterarbeiten oder warten? |
| TM-lite nicht erreichbar | Weiterarbeiten — PM Tool hat Tasks. Knowledge-Abruf spaeter nachholen. |
| Kein Git-Repo | Git-Schritte ueberspringen. Im Session-Plan vermerken. |
| Kein Handover vorhanden | Ueberspringen. "Erste Session fuer dieses Projekt" vermerken. |
| Lesson Bridge fehlgeschlagen | Retry. Wenn TM-lite down: Lesson als Kommentar im PM Tool Task speichern. |

---

#### 9. Checkliste fuer neue Agenten

Bevor ein Agent dieses System nutzen kann:

- [ ] PM Tool API erreichbar? (`curl http://100.115.61.30:8000/api/projects`)
- [ ] TM-lite MCP Server konfiguriert? (`settings.json → mcpServers.tm-lite`)
- [ ] Obsidian Vault Pfade korrekt? (`VAULT_TASKS_PATH`, `MOC_PATH`, `AGENT_MEMORY_PATH`)
- [ ] PostToolUse Hook registriert? (`settings.json → hooks.PostToolUse`)
- [ ] Hook-Script vorhanden? (`hooks/lesson-bridge-hook.py`)
- [ ] Session-Bootstrap Skill vorhanden? (`skills/session-bootstrap/SKILL.md`)
- [ ] PM-Tracker Skill vorhanden? (`skills/pm-tracker/SKILL.md`)
- [ ] `agent`-Feld im PM Tool gesetzt? (z.B. `"agent": "Forge"`)

---

#### 10. Glossar

| Begriff | Bedeutung |
|---------|-----------|
| **PM Tool** | FastAPI Kanban-Board auf dem Mac Mini Server. Einzige Task-Quelle. |
| **TM-lite** | MCP Server der in eine Obsidian Vault schreibt. Knowledge Base. |
| **Lesson Bridge** | Mandatory Wissensextraktion nach jedem abgeschlossenen Task oder Commit. |
| **Handover** | Session-Zusammenfassung fuer Kontinuitaet ueber Sessions hinweg. |
| **Session-Plan** | Arbeitsplan der zu Beginn jeder Session erstellt wird. |
| **MOC** | Map of Content — jetzt ein Knowledge Index, kein Task-Index. |
| **Knowledge Entry** | Ein `log_lesson` oder `log_pattern` Eintrag in der Vault. |
| **PostToolUse Hook** | Automatischer Trigger nach `git commit` der die Lesson Bridge erzwingt. |

---

#### 11. Schnellreferenz

```
SESSION START:
  PM Tool  → GET /api/projects/{id}/tasks      → Was steht an?
  TM-lite  → get_lessons() + get_patterns()     → Was weiss ich?
  Handover → letztes HANDOVER-*.md lesen        → Was war zuletzt?

WAEHREND DER ARBEIT:
  PM Tool  → POST/PUT /api/tasks                → Task-Status updaten
  PM Tool  → POST /api/comments                 → Fortschritt dokumentieren

NACH TASK / NACH COMMIT:
  TM-lite  → log_lesson() oder log_pattern()    → MANDATORY Lesson Bridge

SESSION ENDE:
  Handover → HANDOVER-*.md schreiben            → Dokumentieren
  TM-lite  → Lesson Bridge fuer alle Tasks      → Wissen extrahieren
  Git      → commit + push                      → Persistieren
  PM Tool  → Kommentare auf bearbeitete Tasks   → Status-Update
```

### MMC — Steps to Completion

<details><summary>Sources</summary>

- `steps_to_completion.md`

</details>

*Generated: 2026-03-25 | Based on source review of 215 scripts + PM tool sync*

---

#### 1. Project Status Summary

##### Purpose & Target User
**Meat Machine Cycle (MMC)** is a satirical cyberpunk roguelite in the Vampire Survivors mold. The player runs through a corporate dystopia (7 biomes) fighting waves of office-themed enemies with absurdist weapons. 10 playable characters, each with a unique passive ability. Target audience: roguelite fans who enjoy satirical writing and fast gameplay loops. Target platform: Steam (Windows + Linux), launch June 2026.

##### Tech Stack
| Layer | Technology |
|---|---|
| Engine | Godot 4.x (GDScript) |
| Platform | Windows x86_64, Linux x86_64 |
| Steam | GodotSteam abstraction layer (SDK not yet installed) |
| Persistence | Godot ConfigFile (`user://meta_progression.save`, schema v8) |
| Build | Manual export presets + SteamPipe VDF templates |
| CI/CD | GitHub Actions skeleton (secrets not wired) |

##### Module / Area Status Table

| Module / Area | Status | Notes |
|---|---|---|
| **Core Architecture** (EventBus, GameManager, RunManager, MetaProgression) | Complete | All autoloads functional; save system v8 with backup |
| **Character System** (10 chars, passives, unlock conditions) | Complete | Klaus, Carmen, Roxy, Unit-404, Dr. Fleisch, Ingrid, Kosta, Sabine, Jürgen, Null — all passives implemented |
| **Weapon System** (27 weapons, 54 scenes) | Complete | All scripted and functional; weapon_base + weapon_manager solid |
| **Enemy System** (96 scenes, AI behaviors, states) | Partial | Scripts exist; biome-specific sprites are placeholders for FT/PL biomes |
| **Boss 1 (CEO Mech)** | Complete | `ceo_mech.gd` + multi-phase combat working |
| **Boss 2 (HR Tribunal)** | Complete | `hr_tribunal_boss.gd` + 3 tribunal members |
| **Boss 3 (Der Server Boss / Penthouse)** | Partial | Scene exists, full 3-phase KI not implemented |
| **Boss 4 (Fleischwolf-KI / Final)** | Partial | `fleischwolf_ki.gd` exists, 3-phase mechanic not complete |
| **Biome 1 (Bürohoelle)** | Complete | Rooms, enemies, floor, boss, content |
| **Biome 2 (Server-Katakomben)** | Complete | Arena implemented, boss complete |
| **Biome 3 (Penthouse / CEO-Etage)** | Partial | Floor + arena exist; room enemy content thin; boss 3 KI incomplete |
| **Biome 4 (Kantine)** | Partial | Conveyor belt floor system done; full room content partial |
| **Biome 5 (FleshTek Labors)** | Partial | Arena exists; enemy sprites placeholder; boss 4 partial |
| **Biome 6 (Die Papierlosen)** | Partial | Floor implemented; content and enemy variety partial |
| **Biome 7 (Der Server — Final)** | Partial | Arena exists; final boss KI not complete |
| **Upgrade System** (50+ upgrades, COMMON–UNIQUE, pity) | Complete | Effect-script pipeline, GLITCH pool, UNIQUE queue, chromatic aberration UI |
| **Meta-Progression** (MeatCoins, shop, artefacts, unlocks) | Complete | All 4 artefacts, permanent upgrades, biome locking, save/load |
| **Dungeon Generator** (procedural room sequencing) | Complete | Branching run map with SECRET room, DungeonGenerator fully working |
| **Event Rooms** (11 events + 21 quiz questions) | Complete | QUIZ + ANGEBOT system, vollzeit_rebell achievement wired |
| **Safe Zone NPCs** (Hanna, Papierloser, Kiosk) | Complete | 3 NPCs spawn 1-2 per safe zone |
| **In-Run Shop** (scrap-based) | Partial | Economy logic exists; shop content pool only partial |
| **Achievement System** (27 achievements) | Complete (code) | All hooks wired in AchievementTracker; Steam API layer ready |
| **Steam Integration** | Partial | Abstraction layer done; GodotSteam SDK not installed; no real App ID |
| **Steam Build Pipeline** | Partial | VDF templates done; CI/CD secrets not configured; no depot IDs |
| **Audio — Music** | Partial | Boss SFX tracks exist; full biome OST missing (4+ tracks needed) |
| **Audio — SFX** | Partial | ~40% coverage; 3 enemy death category sounds missing (TODO-002) |
| **Settings System** | Complete | Volume, display, difficulty, gamepad, colorblind, language |
| **Localization (DE/EN)** | Partial | Core UI strings done; passive descriptions, NPC dialogues, some UI gaps |
| **UI Screens** (all) | Complete | All 14 screens implemented (menu, HUD, death, victory, shop, map, credits, etc.) |
| **VFX System** | Complete (code) | Code-based VFX; no GPU particles; PNG assets partial |
| **Run Lifecycle Correctness** | Partial | 5 known bugs: biomes_completed drift, retry desync, final victory, wave caps, meta bonus skip |
| **Tutorial / First-Run Experience** | Missing | `first_run_overlay.gd` stub exists; content not implemented |
| **Key Binding Remapping** | Missing | Tracked in PM, not implemented |
| **Multiple Endings** | Missing | Designed (GDD); not implemented |
| **NG+ System** | Missing | Designed; not implemented |
| **Lore Terminal Hub** | Missing | Planned; not implemented (post-MVP candidate) |
| **Schwarzmarkt Shop** | Missing | Planned; not implemented (post-MVP candidate) |
| **QA / Internal Playtesting** | Missing | No structured testing done yet |
| **Marketing / Steam Store Page** | Partial | Store page in progress; trailer + press kit not done |

---

#### 2. Completion Assessment

##### Overall Estimate: **58% toward shippable Steam MVP**

| Domain | Weight | Completion | Score |
|---|---|---|---|
| Core gameplay loop | 20% | 90% | 18 |
| Character + weapon depth | 10% | 95% | 9.5 |
| Biome + boss content completeness (7 biomes) | 20% | 55% | 11 |
| Polish, audio, SFX | 15% | 35% | 5.25 |
| Steam platform integration | 10% | 25% | 2.5 |
| Bug fixes + run lifecycle | 10% | 50% | 5 |
| QA + playtesting | 5% | 5% | 0.25 |
| Marketing + launch assets | 10% | 20% | 2 |
| **Total** | **100%** | | **53.5 / 100 → ~58%** |

##### Completion Gaps

**Functional Gaps**
- Boss 3 + Boss 4 (Final) full multi-phase KI
- Biomes 3–7 room content, enemy variety, environmental hazards
- Multiple Endings system (choice at final boss)
- NG+ mode (post-ending)
- NULL character adaptive passive is architecturally complex — needs verification
- Wave arena enemy caps missing in all 5 biome arenas

**Quality Gaps**
- 5 tracked run-lifecycle bugs (biomes_completed drift, retry desync, final victory start_run call, wave caps, meta bonus skip on direct biome start)
- In-run shop content pool incomplete
- Localization strings missing in passives, NPC dialogues, some UI areas
- No tutorial or first-run guidance

**Infrastructure Gaps**
- GodotSteam SDK not installed (graceful layer exists but disconnected)
- Steam App ID + Depot IDs are placeholders (XXXXXXX / YYYYYYY / ZZZZZZZ)
- CI/CD GitHub Actions not configured with real Steam credentials
- No macOS export (not required for MVP)

**UX Gaps**
- No key binding remapping UI
- Tutorial / first-run overlay has no content
- Death sounds lack 3 category-specific audio files

---

#### 3. Milestone Roadmap

```
M1 → M2 → M3 → M4 → M5
```

| # | Milestone | Done-when | Effort |
|---|---|---|---|
| M1 | **Run Stability Hardening** — Fix all known run-lifecycle bugs and add wave enemy caps | Zero state desyncs in 20 test runs across all 5 flow paths | S |
| M2 | **Content Completion** — Bosses 3+4 fully scripted, Biomes 3–7 content complete | Full 7-biome campaign playable end-to-end with both endings | XL |
| M3 | **Polish & Audio** — Full SFX coverage, biome OST, localization gaps, tutorial | No placeholder SFX; all UI strings localized; onboarding complete | L |
| M4 | **Steam Platform Integration** — GodotSteam SDK wired, real App ID, build pipeline | Windows+Linux builds upload to Steam staging with achievements unlocking | M |
| M5 | **QA & Launch Prep** — Internal playtesting, bug fixes, store page, trailer | 0 P0 bugs; store page live; trailer published; all marketing assets ready | L |

```gantt
title MMC Completion Roadmap
dateFormat YYYY-MM-DD
section Milestone 1
Run Stability Hardening           :m1, 2026-03-26, 7d
section Milestone 2
Boss 3 + 4 KI                    :m2a, after m1, 14d
Biomes 3-7 Content               :m2b, after m1, 21d
Endings System                   :m2c, after m2a, 7d
section Milestone 3
SFX Coverage                     :m3a, after m1, 14d
Music / OST                      :m3b, after m1, 21d
Localization + Tutorial          :m3c, after m2b, 7d
section Milestone 4
GodotSteam SDK + Build Pipeline  :m4, after m2c, 7d
section Milestone 5
QA Playtesting                   :m5a, after m4, 14d
Marketing Assets                 :m5b, after m4, 14d
```

---

#### 4. Task Breakdown per Milestone

---

##### MILESTONE 1 — Run Stability Hardening

---

##### Task: Fix final VictoryScreen calling RunManager.start_run() on continue
**Milestone:** M1
**Description:** `scripts/ui/victory_screen_controller.gd` L215-219: `_on_continue_pressed()` for the final victory calls `RunManager.start_run()` before changing to main menu. This emits `run_started`, marks `_run_active = true`, and corrupts reset semantics for the next real run. Remove the `start_run()` call; just change scene to main menu.
**Acceptance criteria:**
- [ ] After final victory, pressing Continue goes to main menu without emitting `run_started`
- [ ] Next run started from biome select initializes cleanly with correct `arena_index = 0`
- [ ] `MetaProgression.runs_completed` not double-incremented
**Effort:** XS
**Depends on:** none
**Do NOT:** Touch the non-final VictoryScreen flow (inter-arena continue)
**PM Task:** `5d4af959`

---

##### Task: Fix death screen retry desync for campaign and direct-biome retries
**Milestone:** M1
**Description:** `scripts/ui/death_screen_controller.gd` L73-88: Two bugs stacked. (1) Non-endless campaign deaths fall back to `arena_main.tscn` instead of the correct biome scene. (2) `start_run()` resets `arena_index` to 0 even for later-biome retries. Fix: use `RunManager.force_reset_run()` + explicitly restore `arena_index` + `selected_biome_scene` before changing scenes.
**Acceptance criteria:**
- [ ] Dying in Biome 5 retries into Biome 5 (not Biome 1 or arena_main)
- [ ] `arena_index` matches `selected_biome_index` after retry
- [ ] Endless retry still goes to main.tscn
**Effort:** S
**Depends on:** none
**PM Task:** `5d4af959`

---

##### Task: Remove biomes_completed increment from RunManager.advance_arena()
**Milestone:** M1
**Description:** `scripts/core/run_manager.gd` — `advance_arena()` increments `biomes_completed` on every arena transition, but `main.gd:_on_biome_complete()` already increments it at real biome completion. This double-counts and inflates final reward math and lifetime stats. Remove the increment from `advance_arena()`; verify single-biome wave arenas still increment at their own completion site.
**Acceptance criteria:**
- [ ] One real biome clear = exactly +1 to `biomes_completed`
- [ ] Final MeatCoins reward calculation uses correct biome count
- [ ] Lifetime stat `total_bosses_killed` not affected
**Effort:** XS
**Depends on:** none
**PM Task:** `be527aae`

---

##### Task: Fix WaveArenaMain direct-biome start skipping ArenaBootstrap meta bonuses
**Milestone:** M1
**Description:** `scripts/rooms/wave_arena_main.gd` — When a biome is started directly (not via campaign advance_arena), `is_arena_transition` is false and the bootstrap flow diverges, skipping MetaProgression-derived stat bonuses (HP, speed, etc.). Fix: ensure ArenaBootstrap always applies meta bonuses regardless of transition flag.
**Acceptance criteria:**
- [ ] Direct biome start gives player the same stat bonuses as campaign flow
- [ ] `ArenaBootstrap._apply_meta_bonuses()` is called in both paths
**Effort:** S
**Depends on:** none
**PM Task:** `742f187f`

---

##### Task: Add live-enemy caps to all 5 wave arenas
**Milestone:** M1
**Description:** `server_room_main.gd`, `ceo_arena_main.gd`, `kantine_arena_main.gd`, `fleshtek_arena_main.gd`, `papierlosen_arena_main.gd`, `server_biome_arena_main.gd` — None have an enemy count ceiling. Low-DPS runs accumulate hundreds of live enemies. Add `MAX_ENEMIES: int = 60` constant to each (tune per biome), check `EnemyQueryCache.get_enemies().size()` before each spawn burst.
**Acceptance criteria:**
- [ ] No arena spawns above its cap at any point
- [ ] Caps are tunable per-arena via constant
- [ ] Timer + boss spawn logic unaffected
**Effort:** S
**Depends on:** none
**PM Task:** `cc8487f6`

---

##### MILESTONE 2 — Content Completion

---

##### Task: Implement Boss 3 (Der Server Boss) full 3-phase KI
**Milestone:** M2
**Description:** `scenes/enemies/der_server_boss.tscn` + `scripts/enemies/der_server_boss.gd` exist but 3-phase combat is incomplete. Implement: Phase 1 (projectile barrage + shield drones), Phase 2 (at 66% HP: EMP pulse that disables player weapons for 3s + faster spawns), Phase 3 (at 33% HP: laser grid + vulnerability window). Follow boss_v2 state machine pattern.
**Acceptance criteria:**
- [ ] Boss transitions through 3 phases at correct HP thresholds
- [ ] Each phase has at least 2 distinct attack patterns
- [ ] Death triggers biome clear + reward flow
- [ ] Boss telegraph stealth mechanic functional (Kosta passive hook)
**Effort:** L
**Depends on:** M1 stability fixes
**PM Task:** `dd798fd8` (partial match)

---

##### Task: Implement Fleischwolf-KI final boss 3-phase mechanic
**Milestone:** M2
**Description:** `scripts/enemies/fleischwolf_ki.gd` exists but multi-phase logic is incomplete. Per GDD: Phase 1 (tentacle sweeps + minion spawns), Phase 2 (at 50% HP: arena shrink + acid pools), Phase 3 (at 25% HP: rapid-fire + invulnerability cycling). Final boss must emit `EventBus.final_boss_defeated` on death to trigger the Endings choice UI.
**Acceptance criteria:**
- [ ] 3-phase transitions with visual telegraph (screen flash + boss animation)
- [ ] `EventBus.final_boss_defeated` emitted on death
- [ ] Achievement `erster_sieg` unlocks on first kill
- [ ] Boss scalable via `enemy_hp_multiplier` (NG+ support)
**Effort:** L
**Depends on:** none
**PM Task:** `dd798fd8`

---

##### Task: Complete Biomes 3–7 room content and enemy variety
**Milestone:** M2
**Description:** Biomes 3 (Penthouse), 4 (Kantine), 5 (FleshTek), 6 (Die Papierlosen), 7 (Der Server) have arena scripts and enemy scenes, but room enemy spawn pools, environmental hazards, and enemy sprite sheets are incomplete/placeholder. Per each biome: (a) define enemy spawn pool in arena main script, (b) replace placeholder sprites with final assets, (c) add 1-2 environmental hazards (e.g. conveyor belts in Kantine, acid drips in FleshTek).
**Acceptance criteria:**
- [ ] Each biome has at least 8 distinct enemy types with final sprites
- [ ] Each biome has at least 1 environmental hazard
- [ ] Enemy spawn pools use biome-appropriate enemy IDs
- [ ] No placeholder sprite warnings in editor
**Effort:** XL
**Depends on:** none
**PM Tasks:** `8daf70bc`, `c9ee0366`, `555a88b3`

---

##### Task: Implement Multiple Endings — choice at final boss defeat
**Milestone:** M2
**Description:** After `EventBus.final_boss_defeated`, show a modal UI overlay with 2 choices: (A) "Vertrag kündigen" — go to Credits → Main Menu; (B) "Den Cycle übernehmen" — set `MetaProgression.ng_plus_unlocked = true`, show NG+ unlock screen, then go to Main Menu. Each choice unlocks a distinct Achievement. Save `MetaProgression.ending_chosen` so it doesn't re-trigger.
**Acceptance criteria:**
- [ ] Ending choice modal appears after final boss death
- [ ] Ending A → Credits → Main Menu with `runs_completed` incremented
- [ ] Ending B → NG+ unlocked, persisted to save, shown in UI
- [ ] Both achievements unlock via SteamManager
**Effort:** M
**Depends on:** Fleischwolf-KI complete
**PM Task:** `41cd8a77` (new)

---

##### Task: Implement NG+ mode foundation
**Milestone:** M2
**Description:** After Ending B, `RunManager.ng_plus_active` is set. Effects: `enemy_hp_multiplier = 2.0` (stacks multiplicatively with Hostile Takeover), HUD shows "NG+" indicator, character select shows NG+ badge. Save `MetaProgression.ng_plus_active` and restore on run start. No additional content changes required for MVP — just the mechanical layer.
**Acceptance criteria:**
- [ ] NG+ flag persists across sessions
- [ ] All enemies in NG+ run have 2x HP
- [ ] HUD badge visible during NG+ run
- [ ] Can be toggled off (reset to normal) via NG+ run completion
**Effort:** S
**Depends on:** Multiple Endings task
**PM Task:** `e04f2d90` (new)

---

##### Task: Complete in-run shop content pool
**Milestone:** M2
**Description:** The Scrap-based shop appears in SHOP rooms but its item pool is only partially defined. Populate a full pool: 5 consumables (HP restore, speed burst, shield, bomb, XP gem), 3 weapon mods (damage, speed, pierce), and random upgrade offer. Items must respect player level and current run stats. Balance: 80-300 Scrap per item.
**Acceptance criteria:**
- [ ] Shop always shows 3-4 items, never empty
- [ ] All item types appear across 10 test runs
- [ ] Prices scale with biome index
**Effort:** M
**Depends on:** none
**Do NOT:** Change the shop UI — only populate the item pool

---

##### MILESTONE 3 — Polish & Audio

---

##### Task: Add 3 enemy death sounds (HUMAN / ROBOT / MIX categories)
**Milestone:** M3
**Description:** `scripts/enemies/enemy_base.gd` has `_play_death_sound()` with fallback sound and category-matched slots. 3 audio files needed: `assets/sfx/death_human.wav` (wet splat), `assets/sfx/death_robot.wav` (metallic clank), `assets/sfx/death_mix.wav` (gurgle). Assign to EnemyData resources or set in `enemy_base.gd` via preload. Generate via generate_sfx.js or source externally.
**Acceptance criteria:**
- [ ] HUMAN enemies play wet splat on death
- [ ] ROBOT enemies play metallic clank on death
- [ ] MIX enemies play gurgle on death
- [ ] No error when sounds are null (fallback still active)
**Effort:** S
**Depends on:** none
**PM Task:** `01405bf7`, `6ac2ab1f`

---

##### Task: Compose and integrate 4 biome-specific music tracks
**Milestone:** M3
**Description:** `scripts/core/music_manager.gd` supports per-biome track switching. Currently boss SFX tracks exist but biome ambient tracks are missing for Biomes 3-6. Need: 3 ambient loop tracks (Penthouse, Kantine, FleshTek/Papierlosen), 1 final boss track. Format: OGG Vorbis, ~2-4 min looping. Reference existing tracks in `assets/sfx/` for style.
**Acceptance criteria:**
- [ ] Each of Biomes 3-6 plays a distinct ambient track
- [ ] Tracks loop seamlessly
- [ ] Music transitions on biome change via MusicManager
- [ ] Volume respects SettingsManager music_volume
**Effort:** L
**Depends on:** none
**PM Task:** `001c4b29`

---

##### Task: SFX full coverage — all weapons, UI events, ambience
**Milestone:** M3
**Description:** Audit every weapon script for missing SFX calls. Currently ~40% of weapons have sounds. Minimum: every weapon needs fire sound, hit sound, special effect sound. UI needs: button click, upgrade collect, shop buy, level-up jingle. Use `SFXManager.play_sfx(id)` pattern. Generate missing SFX via `generate_sfx.js` scripts in project root.
**Acceptance criteria:**
- [ ] All 27 weapons have at minimum a fire SFX
- [ ] UI events (upgrade collect, level-up, boss death) have audio cues
- [ ] No silent weapons in a full test run
**Effort:** M
**Depends on:** none
**PM Task:** `ac828fb0`

---

##### Task: Fill localization gaps — passives, NPC dialogues, UI strings
**Milestone:** M3
**Description:** `scripts/core/loc.gd` has DE/EN dict but many passive ability texts, NPC dialogue strings, and some UI labels are hardcoded in German. Audit: (a) all passive scripts for hardcoded strings, (b) NPC scripts (hanna_npc, papierlose_npc, kiosk_npc), (c) upgrade card flavor texts. Add all missing keys to `loc.gd` with both DE and EN values.
**Acceptance criteria:**
- [ ] Switching language to EN shows all UI in English
- [ ] No hardcoded German strings visible in English mode
- [ ] NPC dialogues are localized
**Effort:** M
**Depends on:** none
**PM Tasks:** `969f39bc`, `958290f3`, `aeccb7f9`

---

##### Task: Implement Tutorial / First-Run Experience overlay
**Milestone:** M3
**Description:** `scripts/ui/first_run_overlay.gd` exists as a stub. Implement: 3-step onboarding shown only on first play (MetaProgression.first_run_done = false). Step 1: movement (WASD/gamepad), Step 2: auto-attack + aim, Step 3: upgrade pickup. Each step waits for the action, then advances. Mark `first_run_done = true` after completion. Skip button available.
**Acceptance criteria:**
- [ ] Overlay shows only on literal first run
- [ ] All 3 steps can be completed by new player
- [ ] Skip button immediately sets done flag
- [ ] Works with both keyboard+mouse and gamepad
**Effort:** M
**Depends on:** none
**PM Task:** `3dece75a`

---

##### Task: Add character flavor texts to Character Select screen
**Milestone:** M3
**Description:** Character Select shows name + passive summary but no personality/lore text. Add a short flavor quote (1-2 lines) per character to `CharacterData` resource or Loc strings. Display in character select UI under the passive description. Flavor texts must match character archetype (e.g. Klaus: bureaucratic, Carmen: espionage).
**Acceptance criteria:**
- [ ] All 10 characters have a flavor quote visible in character select
- [ ] Flavor texts are localized (DE/EN)
**Effort:** S
**Depends on:** none
**PM Task:** `295885a5`

---

##### MILESTONE 4 — Steam Platform Integration

---

##### Task: Install GodotSteam plugin and wire Steam SDK
**Milestone:** M4
**Description:** `scripts/core/steam_manager.gd` provides a full abstraction layer that checks `Engine.has_singleton("Steam")`. Install GodotSteam plugin (matching Godot 4.x version), add `steam_appid.txt` with real App ID, configure project.godot to load the plugin, test `SteamManager.is_available = true` in editor. All `SteamManager.unlock_achievement()` calls are already in place.
**Acceptance criteria:**
- [ ] `SteamManager.is_available` is true in Steam-launched build
- [ ] `steamInitEx` returns status 0
- [ ] `_process` tick calls `run_callbacks`
**Effort:** M
**Depends on:** none
**PM Task:** `15e9b228`

---

##### Task: Wire all 27 Steam achievements to real Steam API
**Milestone:** M4
**Description:** `scripts/core/achievement_tracker.gd` has all 27 achievements with `steam_id` strings. After GodotSteam is installed, verify each achievement ID matches the Steamworks dashboard definition. Test: trigger each achievement in a test run, confirm Steam notification appears. Ensure `SteamManager.store_stats()` is called after unlock.
**Acceptance criteria:**
- [ ] All 27 achievement IDs exist in Steamworks dashboard
- [ ] Unlocking each achievement in-game triggers Steam popup
- [ ] Previously unlocked achievements are not re-triggered
**Effort:** S
**Depends on:** GodotSteam installation
**PM Task:** `3a789fa1`, `ed9bd4cb`

---

##### Task: Configure Steam Build Pipeline — real App ID, Depot IDs, CI/CD
**Milestone:** M4
**Description:** `steam/app_build.vdf` has placeholder App ID (XXXXXXX) and Depot IDs (YYYYYYY, ZZZZZZZ). Replace with real Steamworks values. Configure GitHub Actions workflow to: (1) export Godot Windows + Linux builds, (2) upload to Steam staging branch via steamcmd. Set GitHub Secrets: STEAM_USERNAME, STEAM_CONFIG_VDF, STEAM_APP_ID.
**Acceptance criteria:**
- [ ] Manual steamcmd upload of Windows build to staging succeeds
- [ ] GitHub Actions workflow trigger produces a build artifact
- [ ] Staging branch visible in Steamworks dashboard
**Effort:** M
**Depends on:** Steam App ID registered in Steamworks
**PM Task:** `38a01e80`

---

##### Task: Sync lifetime stats to Steam (kills, runs, bosses, playtime)
**Milestone:** M4
**Description:** `scripts/core/meta_progression.gd` has `_sync_steam_stats()` for KILLS_TOTAL, RUNS_TOTAL, BOSSES_TOTAL, EVENT_ROOMS_TOTAL. Verify these stat IDs are defined in Steamworks. Call `_sync_steam_stats()` at run end + on session close. Also implement `SteamManager.set_stat_float("PLAYTIME_HOURS", ...)`.
**Acceptance criteria:**
- [ ] Stats visible in Steam profile after run completion
- [ ] Stats accumulate across sessions
**Effort:** S
**Depends on:** GodotSteam installation
**PM Task:** `005f2441`

---

##### MILESTONE 5 — QA & Launch Prep

---

##### Task: Internal playtesting — 5 testers, 3+ runs each, structured feedback
**Milestone:** M5
**Description:** Recruit 5 internal testers. Each completes at least 3 full runs (biome 1 through final boss if possible). Use `scripts/core/telemetry.gd` to capture event data. Structured feedback form: (a) difficulty curve, (b) weapon balance, (c) UI clarity, (d) bugs encountered. Aggregate results and prioritize top-10 fixes.
**Acceptance criteria:**
- [ ] 15+ test runs logged in telemetry
- [ ] Top-10 bug/feedback list compiled
- [ ] At least 2 non-developer testers included
**Effort:** M
**Depends on:** M2 content complete
**PM Task:** `ec4a01d0`

---

##### Task: Steam Store Page — screenshots, GIF, capsule art, description
**Milestone:** M5
**Description:** Steam store page needs: 5+ screenshots (distinct biomes/moments), 1 animated GIF, capsule art (460×215 + 231×87 + 616×353), short + long description (EN), genre tags, system requirements. Use Godot's built-in screenshot tool. Capsule art must be original (not screenshots). Short description: 1 satirical sentence.
**Acceptance criteria:**
- [ ] Store page passes Steam review
- [ ] All required image formats uploaded
- [ ] Short + long descriptions in English (German optional)
- [ ] System requirements accurate (Win10, 4GB RAM, Intel HD 620)
**Effort:** L
**Depends on:** Content milestone
**PM Task:** `32d97a61`, `a0619e63`

---

##### Task: Steam Trailer — 30–60s gameplay trailer
**Milestone:** M5
**Description:** Record and edit a 30-60s trailer showing: 5s hook (satirical tagline), 30s gameplay (multiple biomes, boss fight, upgrade selection), 10s character variety, 5s Steam release date card. Export 1080p60. Upload to YouTube + embed in Steam store page.
**Acceptance criteria:**
- [ ] Trailer is 30-60 seconds
- [ ] Shows at least 3 biomes
- [ ] Shows at least 2 characters
- [ ] Published on YouTube + Steam
**Effort:** L
**Depends on:** Content milestone
**PM Task:** `ee257a63`

---

##### Task: Legal + Rating — USK Einstufung + Steam mandatory documents
**Milestone:** M5
**Description:** Submit game for USK rating (or select self-rating if applicable). Prepare Steam mandatory documents: Privacy Policy, EULA, refund policy. Add legal links to Steam store page. Verify PEGI/USK age rating is set correctly in Steamworks.
**Acceptance criteria:**
- [ ] USK rating obtained or self-classification filed
- [ ] Privacy Policy URL live and linked
- [ ] Steam age rating set
**Effort:** S
**Depends on:** Steam store page
**PM Task:** `557f7c57`

---

#### 4b. Task Dependency Graph

```mermaid
graph LR
    subgraph M1["M1 — Run Stability"]
        M1A[Fix VictoryScreen start_run]
        M1B[Fix Death retry desync]
        M1C[Remove biomes_completed drift]
        M1D[Fix WaveArena meta bonus skip]
        M1E[Add enemy caps to wave arenas]
    end

    subgraph M2["M2 — Content Completion"]
        M2A[Boss 3 full KI]
        M2B[Fleischwolf final boss KI]
        M2C[Biomes 3-7 content]
        M2D[Multiple Endings UI]
        M2E[NG+ System]
        M2F[In-run shop pool]
    end

    subgraph M3["M3 — Polish & Audio"]
        M3A[Enemy death sounds]
        M3B[Biome OST tracks]
        M3C[SFX full coverage]
        M3D[Localization gaps]
        M3E[Tutorial first-run]
        M3F[Character flavor texts]
    end

    subgraph M4["M4 — Steam Integration"]
        M4A[GodotSteam plugin install]
        M4B[Wire 27 achievements]
        M4C[Build pipeline CI/CD]
        M4D[Lifetime stats sync]
    end

    subgraph M5["M5 — QA & Launch"]
        M5A[Internal playtesting]
        M5B[Store page assets]
        M5C[Steam trailer]
        M5D[Legal + rating]
    end

    M1A --> M2D
    M1B --> M2D
    M2B --> M2D
    M2D --> M2E
    M2A --> M5A
    M2B --> M5A
    M2C --> M5A
    M4A --> M4B
    M4A --> M4D
    M4C --> M5B
    M5A --> M5B
    M2C --> M5C
```

---

#### 5. PM Tool Sync Summary

*PM Project ID: `819da552-968b-43a6-86f4-6d21cd1181bd`*

| Task Title | PM Status | PM Task ID | Action |
|---|---|---|---|
| Fix VictoryScreen start_run on final continue | Exists | `5d4af959` | Linked |
| Fix Death retry desync | Exists | `5d4af959` | Linked |
| Remove biomes_completed drift from advance_arena | Exists | `be527aae` | Linked |
| Fix WaveArena direct biome start skips meta bonuses | Exists | `742f187f` | Linked |
| Add live-enemy caps to all wave arenas | Exists | `cc8487f6` | Linked |
| Boss 3 (Der Server Boss) full 3-phase KI | Exists | `dd798fd8` | Linked |
| Fleischwolf-KI final boss 3-phase mechanic | Exists | `dd798fd8` | Linked |
| Complete Biomes 3-7 content + enemy variety | Exists (partial) | `8daf70bc`, `c9ee0366`, `555a88b3` | Linked |
| Multiple Endings choice at final boss | Missing | — | **Created `41cd8a77`** |
| NG+ System — New Game Plus after Ending B | Missing | — | **Created `e04f2d90`** |
| Complete in-run shop content pool | Exists (partial) | `0a2fe011` | Linked |
| Enemy death sounds (3 categories) | Exists | `01405bf7` | Linked |
| Compose 4 biome OST tracks | Exists | `001c4b29` | Linked |
| SFX full coverage | Exists | `ac828fb0` | Linked |
| Localization gaps — passives, NPCs, UI | Exists | `969f39bc`, `958290f3`, `aeccb7f9` | Linked |
| Tutorial / First-Run Experience | Exists | `3dece75a` | Linked |
| Character flavor texts | Exists | `295885a5` | Linked |
| Install GodotSteam plugin + wire SDK | Exists | `15e9b228` | Linked |
| Wire 27 Steam achievements | Exists | `3a789fa1`, `ed9bd4cb` | Linked |
| Steam Build Pipeline CI/CD | Exists | `38a01e80` | Linked |
| Sync lifetime stats to Steam | Exists | `005f2441` | Linked |
| Internal playtesting — 5 testers | Exists | `ec4a01d0` | Linked |
| Steam Store Page screenshots + art | Exists | `32d97a61`, `a0619e63` | Linked |
| Steam Trailer 30-60s | Exists | `ee257a63` | Linked |
| Legal + USK rating | Exists | `557f7c57` | Linked |
| Lore Terminal Hub | Missing | — | **Created `880c7f2d`** (post-MVP) |
| Schwarzmarkt Shop | Missing | — | **Created `29a4f558`** (post-MVP) |

**Summary:** 23 tasks linked to existing PM entries, 4 new tasks created.

---

#### 6. Risk Register

| # | Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|---|
| **R1** | **Content scope creep — Biomes 3-7 take 3x longer than estimated.** 5 biomes with enemy sprites, room content, environmental hazards, and 2 full boss KIs is the single largest chunk of remaining work. Any one biome slipping delays the full campaign. | High | High | Set a hard content freeze date (April 30). Biomes can ship with 6 enemy types instead of 8 if needed. Boss KI can have 2 phases instead of 3 for non-final bosses. |
| **R2** | **GodotSteam SDK version mismatch with Godot 4.x.** GodotSteam releases lag behind Godot engine releases. Wrong plugin version = crashes or broken Steam overlay. | Medium | High | Pin Godot engine version immediately. Check GodotSteam compatibility matrix before installing. Test in a separate branch. Keep abstraction layer so game still runs without Steam. |
| **R3** | **June 2026 launch date is tight given current 58% completion.** M2 (Content) is XL effort. Audio (M3) requires external asset creation. QA (M5) requires real testers and iteration time. A 10-week runway is plausible but leaves no buffer for discovered bugs. | High | High | Consider a soft-launch (Early Access) with 3 complete biomes + final boss stub. Lock NG+, Endings, and Biomes 6-7 as post-launch updates. This reduces MVP scope by ~25% and is consistent with the Early Access roguelite meta. |

---

#### 7. Session Update — 2026-03-31

##### Biome Renaming (vollständig durchgeführt)

Biome-Namen wurden überall konsistent umbenannt. Betrifft: `loc.gd`, `run_manager.gd`, `biome_select_controller.gd` (BIOME_DATA), Debug-Dropdown (via `RunManager.ARENA_NAMES`).

| # | Alt | Neu | Scene |
|---|---|---|---|
| 1 | Bürohoelle / Office Hell | **Büro-Komplex** | main.tscn |
| 2 | Server-Katakomben | **Server-Katakomben** | main_server_room.tscn *(unverändert)* |
| 3 | Penthouse-Etage | **Penthouse-Etage** | main_ceo_arena.tscn *(unverändert)* |
| 4 | Kantine | **Recycling-Anlage** | main_kantine.tscn |
| 5 | FleshTek Labors | **Die Kantine** | main_fleshtek.tscn |
| 6 | Die Papierlosen | **FleshTek Außenstelle** | main_papierlosen.tscn |
| 7 | Der Server (Final) | **Der Server** | main_server_biome.tscn *(Final-Boss, nicht in BiomeSelect)* |
| 8 | Firmenfitnessstudio | **Firmenfitnessstudio** | main_gym.tscn |
| 9 | Die Cloud | **Die Cloud** | main_cloud.tscn |

Subtitles in `loc.gd` wurden entsprechend verschoben (Biom 4 bekommt Recycling-Text, Biom 5 bekommt Kantine-Text, Biom 6 bekommt FleshTek-Text).

---

##### Level-Karten-Images — Status

| Biom | Name | Image | Status |
|---|---|---|---|
| 1 | Büro-Komplex | `01_das_buero_endless_arena.png` | ✅ Vorhanden & eingebunden |
| 2 | Server-Katakomben | `02_serverraum_schlauch.png` | ✅ Vorhanden & eingebunden |
| 3 | Penthouse-Etage | `03_CEO_Penthouse_endless_arena.png` | ✅ Vorhanden & eingebunden |
| 4 | Recycling-Anlage | — | ❌ **Fehlt** — Bild noch nicht erstellt |
| 5 | Die Kantine | `05_kantine_schlauch.png` | ✅ Vorhanden & eingebunden |
| 6 | FleshTek Außenstelle | `04_fleshtek_lab_endless_arena.png` | ✅ Vorhanden & eingebunden (06er Datei verfügbar als Alternative) |
| 7 | Der Server (Final) | — | ❌ **Fehlt** — Hidden arena, kein Karten-Eintrag nötig |
| 8 | Firmenfitnessstudio | `07_gym_endless_arena.png` | ✅ Vorhanden & eingebunden |
| 9 | Die Cloud | — | ❌ **Fehlt** — Bild noch nicht erstellt |

**Priorität fehlende Bilder:**
1. `Recycling-Anlage` (Biom 4) — sichtbar in BiomeSelect, Platzhalter null
2. `Die Cloud` (Biom 9) — sichtbar in BiomeSelect, Platzhalter null
3. `06_fleshtek_lab2_endless_arena.png` — existiert, könnte als Alternativ-Karte für FleshTek Außenstelle dienen

---

##### UI-Änderungen dieser Session

| Bereich | Änderung | Status |
|---|---|---|
| `title_screen.tscn` | Title-Image ausgetauscht (1920x1072), Glitch+Funken entfernt, zentriert | ✅ Fertig |
| `title_screen.tscn` | "press any key" 100px nach unten verschoben | ✅ Fertig |
| `main_menu.tscn` | Title-Image ausgetauscht, Glitch-Nodes entfernt | ✅ Fertig |
| `title_screen.gd` | Glitch/Ember-Logik entfernt, sauber | ✅ Fertig |
| `main_menu_controller.gd` | Glitch-Logik entfernt | ✅ Fertig |
| `credits_screen.gd` | Scroll-Credits (unten→oben), "AI IS LOVE" pinned, Musik-Handling, Song-Ende→title_screen | ✅ Fertig |
| `biome_select_controller.gd` | Karten 2:1 (480×240 aktiv / 300×150 inaktiv), neue Bilder eingebunden | ✅ Fertig |
| `loc.gd` | Biom-Namen + Untertitel aktualisiert | ✅ Fertig |
| `run_manager.gd` | ARENA_NAMES aktualisiert (propagiert ins Debug-Dropdown) | ✅ Fertig |

---

##### Fehlende SFX

Kein kritischer SFX-Block durch diese Session neu entstanden. Bestehende Lücken unverändert (siehe Milestone 3: enemy death sounds, weapon SFX coverage).

Der `SFXManager` scannt das Assets-Verzeichnis dynamisch — neue Sound-Dateien werden automatisch erkannt sobald sie unter `assets/sfx/` abgelegt werden.

### MMC — UMBRA Workbench Bootstrap

<details><summary>Sources</summary>

- `CLAUDE.md`

</details>

#### Execution Contract
Arbeite nur innerhalb dieses Repo-Root. Behandle den Prompt als autoritativen Dispatch-Run.
Keine stillen Side-Effects. Keine Secrets/Tokens in Dateien oder Logs.

#### Tech Stack
- Engine: **Godot 4.x**, Sprache: **GDScript** (kein C#)
- Szenen: `meat-machine-cycle/scenes/` | Scripts: `scripts/` | Assets: `assets/`
- Signale sind das primäre Kommunikationsmuster — keine direkten Node-Referenzen ohne `@onready`

#### GDScript-Regeln
- Szene und zugehöriges Script immer gemeinsam lesen bevor Änderungen
- Vor Änderungen: `.tscn` File lesen um den Node-Baum zu verstehen
- `call_deferred` nur wenn nötig — bei Massenoperationen Pool-Pattern verwenden
- Physik-Code: ausschließlich in `_physics_process`, nicht `_process`
- Tween-Referenzen in Member-Variablen halten, `.kill()` vor neuem Tween aufrufen

#### Expected Output
1. Kurze Statusmeldungen während längerer Arbeit
2. Klares Ergebnis oder Blocker
3. Geänderte Dateien explizit auflisten
4. Build-Check wenn möglich: `godot --headless --check-only`

#### UAP
Wenn UAP-Vars vorhanden: `working` vor größeren Tasks, `idle` nach Abschluss.

### nanobana prompts

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/nanobana_prompts.md`

</details>

﻿# MMC — Nano Banana Pro Sprite Prompts
> Stand: 2026-03-29
> Format: 1026×1026 px, 3×3 grid, 9 Charaktere pro Batch.
> Hintergrund: #FF00FF (Chroma-Key für Godot-Import).
> Quelle: PIXEL ART PROMPTER Notebook (NotebookLM, ID: 26df99b7-6f47-4119-bd1d-be8e99ad8965)

---

#### Batch 1 — FleshTek (Biom 5 / ft_*)

**Welche Sprites werden abgedeckt:**
`ft_debugger`, `ft_projektmanager`, `ft_autonomer_arm`, `ft_biomasse_blob`, `ft_revisions_loop`,
`ft_betriebsrat_member_a`, `ft_betriebsrat_member_b`, `ft_betriebsrat_member_c`, `ft_betriebsrat_fusion`

---

##### Prompt (Nano Banana Pro)

> Create a 1026x1026px 2D pixel art character sprite sheet laid out in a perfect 3x3 grid (9 distinct characters total).
>
> Subject: A collection of 9 different bio-corporate horror enemies from an abandoned FleshTek Industries outpost — a dystopian setting where cheap cybernetic implants have been running without maintenance for years, fusing with organic tissue into grotesque hybrid forms.
>
> CRITICAL COMPOSITION: Every character must be a FULL BODY shot, completely visible within its own grid cell. Leave generous magenta padding around every character so absolutely no heads, weapons, or feet are cut off or cropped.
>
> Characters: Include:
> 1) Der Debugger — A hunched, insectoid creature with one oversized glowing neon-green cybernetic eye mounted on a swivel-stalk. Spindly mechanical legs, cracked FleshTek implant panels on its torso, dangling targeting cables. Idle tracking stance.
> 2) Der Projektmanager — A bloated mid-tier manager, business suit half-melted into its chest cavity. A gantt-chart clipboard fused to one arm. The other arm emits yellow management-aura tendrils. Face is featureless except for a glowing status badge.
> 3) Autonomer Arm — A severed human arm from elbow to fingertips, entirely cybernetic. FleshTek plating, pulsing neon-green veins, sparking wrist stump. Crawling on three fingers in an idle, twitching crouch.
> 4) Biomasse-Blob — A lumpy amorphous organic blob with neon-green bio-luminescent patches. A corporate ID badge is half-absorbed inside the mass. Multiple black glassy eyes. Surface texture is wet flesh over rusted metal.
> 5) Revisions-Loop — A translucent, ghostly figure in tattered office clothes. Hovering just off the ground. A large red "ABGELEHNT" stamp orbits slowly around it. Visible through its chest is a glitching loop-pattern. Eerie, still idle pose.
> 6) Betriebsrat Mitglied A — A hunched ex-accountant, body stitched back together with glowing green sutures. Right arm replaced with a thick industrial clamp. Wearing a crumpled white shirt with a union-badge nailed to the chest.
> 7) Betriebsrat Mitglied B — A decommissioned middle-manager, more machine than human. Exposed cabling where the face should be, a melted tie, and a voting-hand permanently raised. Thick rust-brown armor plating over the shoulders.
> 8) Betriebsrat Mitglied C — An ex-IT employee, wiry frame with a server rack bolted to the back. Eyes replaced by blinking LED error indicators. Wears the remnants of a company lanyard. Nervous, hunched idle stance.
> 9) Betriebsrat Fusion (Phase 2 Boss) — A massive fused organism composed of two or three partially merged bodies. Multiple arms protrude from the torso, office furniture is embedded in the flesh. A single massive central eye glows bright neon-green. Towering, ominous idle stance.
>
> Perspective: Orthographic 60-degree top-down camera angle, wide shot.
>
> Style & Colors: 16-bit retro dark bio-horror cyberpunk pixel art. High-contrast palette using neon green (#00FF66), organic flesh tones (#CC7744, #AA4422), rust brown (#8B4513), cable grey (#888888), blood red (#CC0000), and deep black (#111111) for outlines. Implant seams and eyes glow neon-green. Backgrounds between characters are pure flat magenta only.
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid magenta (#FF00FF) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the magenta background.

**Negative Prompt:**
> cropped, cut off, out of frame, missing feet, missing legs, zoomed in, intersecting grid lines, overlapping cells, touching borders, soft edges, anti-aliasing, 3d render, drop shadow, glowing background, text, typography.

---

#### Batch 2 — Recycling + Die Cloud + Bosses (pl_* / ds_* / Chefkoch / Server)

**Welche Sprites werden abgedeckt:**
`pl_schrottsammler`, `pl_flickmacher`, `pl_ausgestossener`, `ds_datenpaket`, `ds_integritaet`,
`ds_korrumpiert`, `der_chefkoch_boss`, `der_server_boss` (Phase 1), `der_server_boss` (Phase 3 storm)

---

##### Prompt (Nano Banana Pro)

> Create a 1026x1026px 2D pixel art character sprite sheet laid out in a perfect 3x3 grid (9 distinct characters total).
>
> Subject: A collection of 9 dystopian corporate cyberpunk enemies split across two factions: underground resistance scrappers and corrupted digital data-constructs, plus two boss entities.
>
> CRITICAL COMPOSITION: Every character must be a FULL BODY shot, completely visible within its own grid cell. Leave generous magenta padding around every character so absolutely no heads, weapons, or feet are cut off or cropped.
>
> Characters: Include:
> 1) Schrottsammler (Recycling) — A stocky, dust-covered resistance fighter in a heavily patched rust-brown jumpsuit. Carries an oversized canvas bag full of scrap metal. Wields a bent wrench. DIY goggles, mismatched boots. Half-panicked idle stance.
> 2) Flickmacher (Recycling) — A wiry underground medic, always slightly backing away. Wears a patched grey coat covered in improvised bandages and dangling cables acting as a first-aid kit. No weapons — hands raised in a protective gesture.
> 3) Ausgestossener (Recycling) — A fast melee brawler in torn rust-brown worker clothes. Raised wrench in attack-ready posture, aggressive forward lean. Scraggly hair, cracked visor over one eye. Looks desperate but dangerous.
> 4) Datenpaket (Die Cloud) — A blocky abstract entity made of compact data-cube geometry, glitching slightly. Electric cyan glow with black edges. Compact, fast-looking posture mid-teleport, trailing faint cyan afterimage fragments. Expressionless digital form.
> 5) Integritaet (Die Cloud) — A calm, pale-blue translucent figure surrounded by a visible data-integrity shield dome. Floating slightly off the ground. Structured, formal posture. Soft internal grid-pattern visible through its body.
> 6) Korrumpiert (Die Cloud) — A corrupted version of the Integritaet, torn apart by red and blue data-errors. Body phases between two broken forms mid-frame. Aggressive berserker stance, erratic pixels flaking off the edges. Eyes are blown-out error-red.
> 7) Der Chefkoch Boss — A massive cybernetic head-chef, industrial chef hat fitted with implant receivers. Dual-wields a meat cleaver and an oversized spatula. Apron stained with suspicious dark matter. Tactical calm boss posture.
> 8) Der Server Boss (Phase 1) — A towering floating server-rack entity. Black monolith body with blinking data-port eyes arranged in a 3x3 pattern. Data stream tendrils flow downward instead of legs. Stable, menacing idle pose.
> 9) Der Server Boss (Phase 3) — A chaotic data-storm form of the same boss. The server chassis is shattered and scattering. A vortex of cyan data shards and corrupted error textures orbits a bright core. Barely contained, screaming silhouette.
>
> Perspective: Orthographic 60-degree top-down camera angle, wide shot.
>
> Style & Colors: 16-bit retro dark cyberpunk pixel art. recycling faction: rust brown (#8B4513), patched grey (#888866), warm orange-red (#CC4422), worn metal accents. Die Cloud faction: electric cyan (#00CCFF), pale blue (#8899CC), corrupted red (#FF2222), deep black (#111111), white pixel fragments. Boss entities use deep black bases with neon detail accents. Background between characters is pure flat magenta only.
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid magenta (#FF00FF) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the magenta background.

**Negative Prompt:**
> cropped, cut off, out of frame, missing feet, missing legs, zoomed in, intersecting grid lines, overlapping cells, touching borders, soft edges, anti-aliasing, 3d render, drop shadow, glowing background, text, typography.

---

#### Batch 3 — Firmenfitnessstudio (Biom 7 / gym_*)

**Welche Sprites werden abgedeckt:**
`gym_personal_trainer`, `gym_spinning_klasse`, `gym_protein_shaker`, `gym_kpi_monster`,
`gym_betriebspruefer`, `gym_fitnessinstruktor`, `gym_aktionaer`, `der_fitnessinstruktor_boss`, `die_ago_boss`

---

##### Prompt (Nano Banana Pro)

> Create a 1026x1026px 2D pixel art character sprite sheet laid out in a perfect 3x3 grid (9 distinct characters total).
>
> Subject: A collection of 9 distinct enemies from a dystopian corporate fitness studio — a MeatCorp™ gym where performance culture has become lethal, exercise equipment is weaponized, and KPIs are a matter of life and death.
>
> CRITICAL COMPOSITION: Every character must be a FULL BODY shot, completely visible within its own grid cell. Leave generous magenta padding around every character so absolutely no heads, weapons, or feet are cut off or cropped.
>
> Characters: Include:
> 1) Personal Trainer — A hulking muscular figure in a skin-tight neon-yellow corporate sportswear uniform. Resistance bands wrapped around both fists like weapons. A glowing aura-emitter device on the chest. Aggressive coaching stance with one arm extended.
> 2) Spinning-Klasse — An orbital formation unit: a central glowing exercise hub with five spinning-bike silhouettes arranged in a ring around it, each bike visible as a distinct spoke. Seen from slightly above, the formation rotates in place.
> 3) Protein-Shaker — A humanoid enemy shaped exactly like a large protein shaker bottle with short running legs and small fists. Lid is cracked with pressure-release steam. Rushing forward-lean posture. Branded with a MeatCorp™ logo.
> 4) KPI-Monster — A bulging corporate manager in a Q1-badged business suit, visibly growing. Spreadsheet aura floats around it. Eyes replaced by rising bar-chart indicators. Slightly larger than the other characters to suggest its escalating scale.
> 5) Betriebspruefer (Mini-Boss) — A portly tax-auditor in a dark suit, carrying an oversized metal briefcase as a weapon and clutching a stack of demands. Monocle over one eye. Menacing but bureaucratic stance. Gold watch, scrap-magnet attachment at belt.
> 6) Gym Fitnessinstruktor — A lean corporate-athletic boss body in phase-shift mid-transformation. Half cardio outfit, half heavy training gear. Holds a kettlebell in one hand. Radiates a faint phase-glow aura around the edges.
> 7) Aktionaer (Board Member) — A stiff, formally dressed executive seated behind a holographic projection table. Pin-striped suit, folded hands, fixed expression. The table is part of the character silhouette. Mark-projection beam emits upward.
> 8) Der Fitnessinstruktor Boss (Coordinator) — An oversized boss version of the Fitnessinstruktor: thick-necked, broad-shouldered, wearing a custom corporate tracksuit with gold trim. Dual kettlebells on chains. Power stance, radiating authority.
> 9) Die AGO Boss — Four identical board-member executives seated in a row behind a shared long table, forming one combined entity. All in pin-stripe suits, all with folded hands. One glows golden (the "Goldene Aktie" — the last surviving member).
>
> Perspective: Orthographic 60-degree top-down camera angle, wide shot.
>
> Style & Colors: 16-bit retro corporate fitness horror pixel art. High-contrast palette using neon yellow (#FFEE00), gym-mat blue (#2244AA), corporate grey (#888888), MeatCorp red (#CC2222), warning orange (#FF8800), gold (#FFCC00), and deep black (#111111) for outlines. Neon accents on performance gear. Background between characters is pure flat magenta only.
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid magenta (#FF00FF) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the magenta background.

**Negative Prompt:**
> cropped, cut off, out of frame, missing feet, missing legs, zoomed in, intersecting grid lines, overlapping cells, touching borders, soft edges, anti-aliasing, 3d render, drop shadow, glowing background, text, typography.

---

#### Übersicht: Welcher Sprite kommt aus welchem Batch

| Sprite-Datei (geplant) | Batch | Grid-Position |
|---|---|---|
| ft_debugger.png | 1 — FleshTek | 1 |
| ft_projektmanager.png | 1 — FleshTek | 2 |
| ft_autonomer_arm.png | 1 — FleshTek | 3 |
| ft_biomasse_blob.png | 1 — FleshTek | 4 |
| ft_revisions_loop.png | 1 — FleshTek | 5 |
| ft_betriebsrat_member_a.png | 1 — FleshTek | 6 |
| ft_betriebsrat_member_b.png | 1 — FleshTek | 7 |
| ft_betriebsrat_member_c.png | 1 — FleshTek | 8 |
| ft_betriebsrat_fusion.png | 1 — FleshTek | 9 |
| pl_schrottsammler.png | 2 — Cloud/recycling | 1 |
| pl_flickmacher.png | 2 — Cloud/recycling | 2 |
| pl_ausgestossener.png | 2 — Cloud/recycling | 3 |
| ds_datenpaket.png | 2 — Cloud/recycling | 4 |
| ds_integritaet.png | 2 — Cloud/recycling | 5 |
| ds_korrumpiert.png | 2 — Cloud/recycling | 6 |
| der_chefkoch_boss.png | 2 — Cloud/recycling | 7 |
| der_server_boss_p1.png | 2 — Cloud/recycling | 8 |
| der_server_boss_p3.png | 2 — Cloud/recycling | 9 |
| gym_personal_trainer.png | 3 — Gym | 1 |
| gym_spinning_klasse.png | 3 — Gym | 2 |
| gym_protein_shaker.png | 3 — Gym | 3 |
| gym_kpi_monster.png | 3 — Gym | 4 |
| gym_betriebspruefer.png | 3 — Gym | 5 |
| gym_fitnessinstruktor.png | 3 — Gym | 6 |
| gym_aktionaer.png | 3 — Gym | 7 |
| der_fitnessinstruktor_boss.png | 3 — Gym | 8 |
| die_ago_boss.png | 3 — Gym | 9 |

---

#### Tile Sheets — Fehlende Biome

> Quelle: PIXEL ART PROMPTER Notebook, Conversation 2026-03-29
> Hinweis: Biom 6 "Die Cloud" verwendet **#00FF00 (Neon-Grün)** statt Magenta als Chroma-Key,
> da Cyan/Rot-Glitch-Farben sonst mit Magenta beim Keying in Godot kollidieren.

---

##### Tile Batch A — Biom 7: Firmenfitnessstudio

**Ausgabedatei:** `assets/tiles/Gym/Gym_Tiles_01.png`

**Prompt:**

> Create a 1026x1026px 2D pixel art environment tile sheet laid out in a perfect 3x3 grid (9 distinct tiles total).
>
> Subject: A collection of 9 different dystopian corporate gym environment tiles (floors, walls, and deco) for a top-down game.
>
> CRITICAL COMPOSITION: Every tile must be a perfect square, completely visible within its own grid cell. Leave generous magenta padding around every tile so absolutely no edges are cut off or cropped.
>
> Tiles: Include:
> 1) A clean, dark rubber gym floor tile with a faded neon corporate logo.
> 2) A sweat-stained and scuffed rubber floor tile.
> 3) A shattered mirrored wall tile reflecting a neon blue light.
> 4) A pristine mirrored wall tile.
> 5) A floor tile featuring a dropped, heavy futuristic kettlebell.
> 6) A wall tile with an integrated, glowing protein-shake dispenser.
> 7) A floor tile with a large, aggressive 'NO PAIN NO PRODUCTIVITY' warning decal.
> 8) A deco tile showing the top-down silhouette of a high-tech treadmill.
> 9) A deco tile showing a sleek, threatening stationary exercise bike.
>
> Perspective: Orthographic 60-degree top-down camera angle.
>
> Style & Colors: 16-bit retro dark office-horror cyberpunk pixel art. Antiseptic corporate-clean-meets-sweat aesthetic. High-contrast palette using sterile white, dark chrome, neon yellow, and electric blue.
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid magenta (#FF00FF) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the magenta background, ensuring a clean cutout for a game engine.

**Negative Prompt:**
> cropped, cut off, out of frame, soft edges, anti-aliasing, 3d render, gradients, blurred, drop shadow, glowing background, intersecting grid lines, messy, non-square tiles.

---

##### Tile Batch B — Biom 6: Die Cloud (NG+ Exklusiv)

**Ausgabedatei:** `assets/tiles/Cloud/Cloud_Tiles_01.png`
**Chroma-Key: #00FF00 (Neon-Grün)** — nicht Magenta, da Cyan/Rot-Tiles sonst bluten!

**Prompt:**

> Create a 1026x1026px 2D pixel art environment tile sheet laid out in a perfect 3x3 grid (9 distinct tiles total).
>
> Subject: A collection of 9 different abstract digital server farm data-construct tiles (floors and platforms) for a top-down game. No physical walls, only floating digital constructs.
>
> CRITICAL COMPOSITION: Every tile must be a perfect square, completely visible within its own grid cell. Leave generous green padding around every tile so absolutely no edges are cut off or cropped.
>
> Tiles: Include:
> 1) A deep pitch black void floor tile with a glowing electric cyan grid.
> 2) An abstract floating data-platform floor tile with circuit patterns.
> 3) A corrupted pixel floor tile dissolving into digital noise.
> 4) A glitch-pattern floor tile with harsh error-red artifacts.
> 5) A cyan data-stream pathway tile (horizontal).
> 6) A floor tile featuring a glowing red '404' error sector.
> 7) A purely abstract, floating hexadecimal code cascade tile.
> 8) A deco tile of a floating, glowing server-node monolith.
> 9) A dark void tile with scattered, floating cyan data-cubes.
>
> Perspective: Flat 2D orthographic top-down camera angle (for floating platforms).
>
> Style & Colors: 16-bit retro dark office-horror cyberpunk pixel art. High-contrast digital aesthetic using electric cyan (#00FFFF), deep pitch black (#0D0D0D), and jarring error red (#FF0000).
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid neon green (#00FF00) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the green background, NO green bleeding into the subjects, ensuring a clean cutout for a game engine.

**Negative Prompt:**
> cropped, cut off, out of frame, soft edges, anti-aliasing, 3d render, gradients, blurred, drop shadow, glowing background, green bleeding into subject, physical walls, realistic textures.

---

##### Tile Batch C — Recycling: Underground Scrapyard

**Ausgabedatei:** `assets/tiles/recycling/recycling_Tiles_01.png`

**Prompt:**

> Create a 1026x1026px 2D pixel art environment tile sheet laid out in a perfect 3x3 grid (9 distinct tiles total).
>
> Subject: A collection of 9 different dystopian underground scrapyard resistance environment tiles (floors, barricades, and deco) for a top-down game.
>
> CRITICAL COMPOSITION: Every tile must be a perfect square, completely visible within its own grid cell. Leave generous magenta padding around every tile so absolutely no edges are cut off or cropped.
>
> Tiles: Include:
> 1) A heavily cracked, rust-brown concrete floor tile.
> 2) A dirty concrete floor tile with exposed, sparking thick cables.
> 3) A rough DIY barricade wall tile made of welded corporate desks and scrap metal.
> 4) A wall tile featuring jury-rigged, dim orange emergency lighting.
> 5) A floor tile with an improvised, messy weapon-crafting workbench.
> 6) A grimy floor tile holding a glowing, stolen underground network router.
> 7) A wall tile with patched-together pipes leaking dirty water.
> 8) A floor tile with a makeshift sleeping mat and scattered anti-corporate propaganda documents.
> 9) A barricade wall tile covered in bright, chaotic anti-MeatCorp graffiti.
>
> Perspective: Orthographic 60-degree top-down camera angle.
>
> Style & Colors: 16-bit retro dark office-horror cyberpunk pixel art. Rough, improvised, grimy aesthetic. High-contrast palette using rust-brown, dark grime, dirty steel, and dim emergency orange.
>
> Technical constraints: Sharp, hard-edged pixels with absolutely zero soft anti-aliasing. The background of the grid MUST be pure solid magenta (#FF00FF) to act as a transparency chroma-key. NO drop shadows or soft glows cast onto the magenta background, ensuring a clean cutout for a game engine.

**Negative Prompt:**
> cropped, cut off, out of frame, soft edges, anti-aliasing, 3d render, gradients, blurred, drop shadow, glowing background, intersecting grid lines, clean, sterile.

---

#### Slicing-Anleitung (Godot)

Nach dem Download: 1026×1026 px Bild in Godot via `SpriteFrames` importieren.

```
Slice-Einstellungen:
  Horizontal: 3  →  342 px pro Zelle
  Vertical:   3  →  342 px pro Zelle
  Offset:     0, 0
```

Magenta (#FF00FF) als Transparenz-Farbe im Import-Dialog aktivieren
oder in Aseprite vor dem Import per "Replace Color" entfernen.

### Prompts

<details><summary>Sources</summary>

- `meat-machine-cycle/Prompts.md`

</details>

#### 2026-04-06 ~10:00 UTC — Scheduled: uxcode-review-for-mmc

**Prompt**: Automated scheduled task — full 4-stage audit of MMC codebase. Read all 170+ .gd files, 130+ .tscn scenes, 100+ .tres resources, project.godot. Code quality audit (bugs, perf, elegance, architecture). UX/UI audit (all screens, HUD, global patterns). Create PM tasks, write improvements file.

**Result**:
- 18 PM tasks created (5 Critical, 13 High) — all in MMC Backlog
- `improvements_2026-04-06_1.md` written with 28 code + 15 UX findings
- Key critical bugs found: kantine_bewertungs_bot buff logic reversed, ft_debugger revive dead code, usb_granate double-explode crash, ds_integritaet shield math inconsistent, projectile zone spawn failure
- Key UX issues: button SFX missing across all menus, unlock shop tab feedback, character select entirely code-built with no static layout
- 7 quick wins identified, 15 deferred low-severity items documented

---

#### 2026-03-31 01:14 UTC — Scheduled: uxcode-review-for-mmc (continued)

**Prompt**: Automated scheduled task — 4-stage full audit of MMC codebase (Stage 1: read all files, Stage 2: code quality audit, Stage 3: UX/UI audit, Stage 4: create PM tasks + improvements file + apply fixes). Continued from previous session that ran out of context mid-Stage 4.

**Result**: 
- 10 PM tasks created (6 code quality, 4 UX/UI) — all High priority in Backlog
- `improvements_2026-03-31_1.md` written with 10 code + 8 UX findings
- 3 non-breaking elegance fixes applied:
  1. `weapon_base.gd:236` — `absf()` for correct cone detection
  2. `upgrade_manager.gd` — `pick_random()` replacing modulo bias (2 occurrences)
  3. `arena_main.gd:503` — guard against negative `bosses_alive` counter

#### 2026-04-07 ~12:00 UTC — Scheduled: uxcode-review-for-mmc

**Prompt**: Automated scheduled task — full 4-stage audit of MMC codebase (repeat run). Stage 1: Read all .gd, .tscn, .tres, project.godot files. Stage 2: Code quality audit (correctness, performance, elegance, architecture). Stage 3: UX/UI audit per-screen + global patterns. Stage 4: Create 15 PM tasks (3 critical, 12 high), write improvements_2026-04-07_1.md. Key findings: StatusEffectComponent._exit_tree truncated, DsIntegritaet._on_died truncated, DamageNumber shows 100x damage, BiohazardSpitter/SystemMalfunction double-fire events, multiple perf issues (sprite flip per-frame, uncached decoration scan, ally drone retargeting). UX: 3 empty .tscn scenes (HUD, CharSelect, BiomeSelect), no gamepad prompts, no upgrade selection SFX, language inconsistency across menus.

---

#### 2026-04-08 ~08:15 UTC — Scheduled: uxcode-review-for-mmc

**Prompt**: Automated scheduled task — full 4-stage audit of MMC codebase.

**Result**:
- 13 PM tasks created (8 code quality, 5 UX/UI) — all High priority in MMC Backlog
- `improvements_2026-04-08_1.md` written with 13 code + 9 UX findings
- 4 non-breaking elegance fixes applied:
  1. `projectile.gd` — `SPLIT_TRIGGER_CHANCE` const extracted from magic `0.5`
  2. `weapon_base.gd` — `SPREAD_ANGLE_DEG` + `AUTO_AIM_RANGE_MULT` consts extracted
  3. `enemy_base.gd` — `SCRAP_DROP_MIN/MAX` + `GEM_THRESHOLD_BOSS/TANKY` consts extracted
  4. `upgrade_selection_controller.gd` — Epic rarity color `Color(0.85, 0.45, 0.95)` differentiated from Rare `Color(0.659, 0.333, 0.969)`
- Key code findings: _snapshot_enemies per-frame alloc, _spawn_splits O(n log n) sort, _rebuild_icons ColorRect churn, project.godot corrupted rendering section, Jolt 3D physics loaded in 2D game
- Key UX findings: no gamepad hints on upgrade selection, boss bar lacks phase markers, death screen missing cause of death, no player status effect HUD indicators

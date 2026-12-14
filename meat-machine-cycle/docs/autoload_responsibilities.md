# Autoload-Verantwortlichkeiten

Übersicht aller 29 Autoloads aus `project.godot` (`[autoload]`-Sektion, Reihenfolge = Ladereihenfolge). Reine Dokumentation, kein Code-Change.

## Core

- **DebugLogger** (`scripts/core/debug_logger.gd`) — Schreibt Warnings/Errors gepuffert in `user://logs/error_report.md`; sofortiger Flush bei `error()`, periodischer Flush bei `warn()`/`info()`.
- **EventBus** (`scripts/core/event_bus.gd`) — Zentraler Signal-Hub für entkoppelte Kommunikation zwischen Spielsystemen; definiert nur Signale, emittiert nichts selbst.
- **SettingsManager** (`scripts/core/settings_manager.gd`) — Persistiert und wendet Spieleinstellungen an (`user://settings.cfg` + Backup); muss vor `OptionsMenu` geladen sein.
- **Loc** (`scripts/core/loc.gd`) — Lokalisierungs-Autoload (de/en/fr/it/es) über `Loc.t("KEY")`; Sprachwechsel via `SettingsManager.set_language()`.
- **GameManager** (`scripts/core/game_manager.gd`) — Globaler Spielzustand (`GameState`-Enum) und Pause-Logik.
- **RunManager** (`scripts/core/run_manager.gd`) — Pro-Run-Logik: Räume, Statistik, Boss/Miniboss-Rhythmus, Arena-Sequenz über mehrere Arenen hinweg.
- **MetaProgression** (`scripts/core/meta_progression.gd`) — Persistente Meta-Währung (MeatCoins) und permanente Upgrades/Unlocks über Runs hinweg, `ConfigFile`-basiert mit Schema-Versionierung.

## Audio

- **SFX** (`scripts/core/sfx_manager.gd`, `class_name SfxManager`) — Globaler SFX-Manager, spielt Sound-Effekte über explizit gemappte Pfade ab (kein `DirAccess`-Listing, unzuverlässig in Release-Builds).
- **SfxConnector** (`scripts/core/sfx_connector.gd`) — Verbindet EventBus-Signale mit `SFX`-Manager (Übersetzungsschicht Event → Sound); muss nach `EventBus` und `SFX` laden.
- **MusicManager** (`scripts/core/music_manager.gd`) — Spielt Arena-/Boss-/Menu-Musik mit Crossfade zwischen States (`MusicState`-Enum).

## UI / Rendering

- **OptionsMenu** (`options/MMCOptions.tscn`) — UI-Szenen-Autoload (kein reines Script). Bewertung siehe unten.
- **UITheme** (`scripts/core/ui_theme.gd`) — Globales Design-System: Farbkonstanten und Font-Preloads als Single Source of Truth.
- **ScreenShakeSystem** (`scripts/systems/screen_shake.gd`) — Camera-Shake + Hit-Freeze; Kameras registrieren sich über `register_camera()`.
- **ScreenFX** (`scripts/systems/screen_fx.gd`) — Zentraler Vollbild-Flash-Helper, deckelt Flash-Alpha unter Reduced Motion.
- **GamepadManager** (`scripts/core/gamepad_manager.gd`) — Erkennt Gamepad-Verbindungen, stellt rechten Stick als Zielrichtung bereit; von `CharacterController` und `OptionsMenu` abgefragt.

## Meta / Plattform

- **Achievements** (`scripts/core/achievement_tracker.gd`, `class_name AchievementTracker`) — Verwaltet Steam-Achievements, hookt in EventBus-Signale und prüft `MetaProgression`-Daten.
- **SteamManager** (`scripts/core/steam_manager.gd`) — GodotSteam-Compatibility-Layer mit Graceful Degradation, falls Steam/GodotSteam nicht verfügbar; lädt nach `Achievements`.

## Diagnose / QA

- **Telemetry** (`scripts/core/telemetry.gd`) — Lightweight QA-Gameplay-Event-Logger, schreibt JSON-Lines pro Session (deaktivierbar).
- **EventTracer** (`scripts/core/event_tracer.gd`) — Debug/QA-only Ringbuffer-Trace aller EventBus-Emissionen für Kausalitätsketten/Bug-Reports; im Release-Build ohne Debug-/QA-Feature verbindet sich nichts (kein Overhead).
- **ProfilingProbe** (`scripts/core/profiling_probe.gd`) — Opt-in Performance-Sampler (FPS, Frame-/Physics-Zeit, Node-Count, EventBus-Raten) als CSV; default aus, Toggle via F9 (Debug-Build) oder `start()`/`stop()`.

## Query-Caches

- **EnemyQueryCache** (`scripts/core/enemy_query_cache.gd`) — Per-Frame gecachter Gegner-Snapshot der Gruppe `enemy`, ersetzt direkte `get_nodes_in_group()`-Aufrufe.
- **DecorationQueryCache** (`scripts/core/decoration_query_cache.gd`) — Per-Frame gecachter Dekorations-Snapshot der Gruppe `decoration`.
- **PlayerQueryCache** (`scripts/core/player_query_cache.gd`) — Per-Frame gecachter Spieler-Snapshot für Nicht-EnemyBase-Caller (Räume, Allies, HUD, Boss-AIs).

## Effekte

- **MMCFxOverlay** (`hud/mmc_fx_overlay.gd`) — UI-Szenen-Autoload (kein reines Script). Bewertung siehe unten.

## Recovery / Bug-System

- **BlackscreenWatcher** (`scripts/core/blackscreen_watcher.gd`) — Recovery-System für Blackscreen-Bugs, prüft periodisch Floor-Rendering und Player-Sichtbarkeit; läuft auch während Pause.
- **BugReporter** (`scripts/core/bug_reporter.gd`) — Sammelt EventBus-Trace + Game-State-Snapshot, hängt Bug-Reports (mit Coalescing) an `bug_reports.md` an.
- **BugUploader** (`scripts/core/bug_uploader.gd`) — Verschickt Bug-Reports an Supabase (REST + Storage); lokales Markdown bleibt bei Fehlern die Source of Truth, Retry-Queue.
- **BugFetcher** (`scripts/core/bug_fetcher.gd`) — Editor/Dev-only Lese-/Schreibzugriff auf Supabase-`bugs`-Tabelle; im exportierten Build deaktiviert.

## Multiplayer

- **CoopManager** (`scripts/coop/coop_manager.gd`) — Zentraler Koop-Einstiegspunkt, Host-Authority über Godot High-Level-Multiplayer (ENet/LAN); ohne aktive Session verhält sich jeder Aufrufer wie im Singleplayer.

---

## Bewertung: OptionsMenu / MMCFxOverlay als UI-Szenen-Autoloads

Beide sind `.tscn`-Szenen (nicht reine `.gd`-Scripts) als Autoload registriert und weichen damit von der sonstigen "reines Node-Script"-Schichtung ab:

- **OptionsMenu** (`options/MMCOptions.tscn`) — muss als Szenen-Autoload laufen, weil das Options-UI global (über Hauptmenü, Char-Select, Pause etc.) erreichbar sein muss, ohne pro Screen neu instanziiert zu werden; `GamepadManager` und `SettingsManager` greifen direkt darauf zu.
- **MMCFxOverlay** (`hud/mmc_fx_overlay.gd`, Root ist eine Szene) — spawnt beim Boot Single-Instances von `WorldEnvironment`, Haze-Layer und CRT-Overlay, damit Postprocessing-Effekte über ALLE Szenen (inkl. Menüs) laufen, nicht nur im Gameplay wie zuvor bei `MMCHud`.

**Einschätzung**: Architektonisch vertretbar, kein Refactor nötig. Beide lösen ein echtes Problem (globale, szenenübergreifende Singleton-UI/-VFX ohne Re-Instanziierung), das mit reinen Node-Autoloads nicht abbildbar wäre — ein Autoload kann keine `.tscn`-Subtree-Struktur (Layer, Shader-Overlays, Options-Formular) ohne Umweg über `preload().instantiate()` im `_ready()` eines Wrapper-Scripts bereitstellen. Ein Umbau auf reine Scripts würde nur Indirektion hinzufügen, ohne die Kopplung zu reduzieren. Bleibt wie ist.

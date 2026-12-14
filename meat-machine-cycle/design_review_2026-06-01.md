# MMC — Game-Design Review — 2026-06-01

## TL;DR
- **Größte Stärke:** MMC besitzt bereits einen erkennbaren, umfangreichen Roguelite-Unterbau: neun Kampagnen-Arenen, verzweigte Raumwahl, Event-Räume, Upgrade-Auswahl, Meta-Progression, Achievements, persistente Settings und QA-Telemetrie. Die Architektur ist pragmatisch hybrid und nutzt Godot-Ressourcen, Autoload-Systeme und Events an vielen sinnvollen Stellen.
- **Größte 3 Hebel zur Verbesserung:** 1. Eine einzige Balance- und Economy-Wahrheit etablieren; der Artefakt-Shop zeigt aktuell exakt halbierte Preise gegenüber der tatsächlich abgebuchten Summe. 2. Difficulty-Skalierung zentralisieren; Gegner-HP berücksichtigt den Difficulty-Multiplikator derzeit doppelt. 3. Beobachtbarkeit ausbauen; der globale `EventBus` ist groß, während Telemetrie noch nicht genug Kontext für Balancing und Kausalitätsanalyse liefert.
- **Quick Wins (≤1 Tag):** Artefaktpreise angleichen und Regressionstest ergänzen; HP-Difficulty nur einmal anwenden; den vorhandenen `reduced_motion`-Schalter in den Optionen sichtbar machen und Vollbild-Blitze daran koppeln; Telemetrie um `difficulty`, Arena und Reward-Auszahlung ergänzen.

## Methodik

### Scope-Check
- **Wissensquelle:** `/home/itiger013/Downloads/Kimi_Agent_Game-Design Grundregeln/` — vorhanden und rekursiv gelesen.
- **Spielprojekt:** `/home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/` — vorhanden und ausschließlich dieser Projektpfad wurde analysiert.
- **Pfad-Diskrepanz:** Keine. Beide vorgegebenen Pfade waren auflösbar.
- **Stichtag:** `2026-06-01`.

### Inventur Wissensquelle
- **39 unterstützte Dateien vollständig gelesen:** 36 Markdown-Dateien und 3 DOCX-Dateien. Die DOCX-Dateien wurden über `word/document.xml` extrahiert.
- **Keine weiteren unterstützten Formate gefunden:** keine `.txt`, `.pdf`, `.html` oder `.csv`.
- **Inhaltlicher Scope-Hinweis:** Das Material ist primär eine Referenz für modulare Game-Software-Architektur. Es enthält belastbare Regeln zu Komposition, Datenautorität, UI-Trennung, Events, Save/Load, Pooling, Fixed Timestep und Debuggability. Es ist keine vollständige Roguelite-Designlehre zu Pacing, Encounter-Komposition oder Onboarding. Solche Punkte werden unten als projektbezogene Beobachtung oder offene Playtest-Frage markiert, nicht als Quellenaussage ausgegeben.

### Ingestierte Wissensdateien
- `Modulares_Game-Design_Referenz.docx`
- `modulares-game-design.agent.final.base.docx`
- `modulares-game-design.agent.final.converted.md`
- `modulares-game-design.agent.final.footnote.docx`
- `modulares-game-design.agent.final.md`
- `modulares-game-design.agent.outline.md`
- `modulares-game-design_sec01.md`
- `modulares-game-design_sec02.md`
- `modulares-game-design_sec03.md`
- `modulares-game-design_sec04.md`
- `modulares-game-design_sec05.md`
- `modulares-game-design_sec06.md`
- `modulares-game-design_sec07.md`
- `modulares-game-design_sec08.md`
- `modulares-game-design_sec09.md`
- `modulares-game-design_sec10.md`
- `modulares-game-design_sec11.md`
- `modulares-game-design_sec12.md`
- `modulares-game-design_sec13.md`
- `modulares-game-design_sec14.md`
- `plan.md`
- `research/artifact_synthesis.md`
- `research/content_plan.md`
- `research/modular-gamedesign_cross_verification.md`
- `research/modular-gamedesign_dim01.md`
- `research/modular-gamedesign_dim02.md`
- `research/modular-gamedesign_dim03.md`
- `research/modular-gamedesign_dim04.md`
- `research/modular-gamedesign_dim05.md`
- `research/modular-gamedesign_dim06.md`
- `research/modular-gamedesign_dim07.md`
- `research/modular-gamedesign_dim08.md`
- `research/modular-gamedesign_dim09.md`
- `research/modular-gamedesign_dim10.md`
- `research/modular-gamedesign_dim11.md`
- `research/modular-gamedesign_dim12.md`
- `research/modular-gamedesign_insight.md`
- `research/requirements_analysis.md`
- `research/structure_design.md`

### Inventur MMC
- **Engine:** Godot `4.6`, Projektversion `0.13`; Startszene ist `res://scenes/ui/epilepsy_warning_screen.tscn` (`project.godot:13-16`).
- **Umfang:** 407 GDScript-Dateien mit ca. 54.793 LOC; 279 Scenes (`.tscn`) mit ca. 13.056 LOC; 422 Resources (`.tres`). Generierte `.godot`-Inhalte und Build-Ausgaben wurden nicht als Quellcode gewertet.
- **Struktur:** `scripts/core`, `scripts/components`, `scripts/characters`, `scripts/enemies`, `scripts/weapons`, `scripts/rooms`, `scripts/ui`, `scripts/systems`, `resources`, `data`, `hud`, `scenes`, `tests`.
- **Hauptsysteme:** `RunManager`, `MetaProgression`, `GameManager`, `EventBus`, `Telemetry`, `SettingsManager`, `UpgradeManager`, Dungeon-Generator, HUD, Reward-Screens und Shop.
- **Content-Gerüst:** neun Kampagnen-Arenen in `data/campaign_data.json:1-12`; vier konfigurierte Event-Räume in `data/event_pool.json:1-50`; Charakter- und Waffen-Ressourcen werden in `scripts/core/arena_bootstrap.gd:9-60` registriert.

## Destilliertes Prinzipien-Set

### Architektur und Zuständigkeiten

#### P-01 — Komposition über tiefe Vererbung
**Kern:** Verhalten bevorzugt aus klar begrenzten Components und Systems zusammensetzen.  
**Begründung:** Laufzeit-Komposition reduziert fragile Klassenhierarchien und erhöht Wiederverwendbarkeit.  
**Quelle:** `modulares-game-design.agent.final.md:2076`; `research/modular-gamedesign_cross_verification.md:11-15`.

#### P-02 — Pragmatiker-Hybrid statt dogmatisches ECS
**Kern:** Pure ECS ist kein Selbstzweck. In Godot ist eine hybride Component-/Node-Architektur legitim, wenn Zuständigkeiten nachvollziehbar bleiben.  
**Begründung:** Das Quellenmaterial warnt explizit vor premature Modularization und verweist auf Produktionsrealität hybrider Ansätze.  
**Quelle:** `modulares-game-design.agent.final.md:2056-2058`; `research/modular-gamedesign_cross_verification.md:110-114`.

#### P-03 — Module mit definierten Schnittstellen trennen
**Kern:** Rendering, Physics, Audio, AI, Input und persistente Systeme sollen unabhängig ansprechbare Grenzen besitzen.  
**Begründung:** Trennung senkt Kopplung und vereinfacht Austausch, Tests und Fehlersuche.  
**Quelle:** `research/modular-gamedesign_cross_verification.md:23-27`; `modulares-game-design.agent.final.md:2110-2112`.

### Daten, Balance und Progression

#### P-04 — Volatile Balance-Daten in Config oder Resources
**Kern:** Häufig balancierte Werte gehören in JSON, Godot-Resources oder vergleichbare Konfiguration; Mechanik bleibt im Code.  
**Begründung:** Die Quellen beschreiben eine Volatilitäts-Hierarchie `Code → Config → Database` und warnen gleichzeitig vor „alles data-driven“.  
**Quelle:** `modulares-game-design.agent.final.md:2036-2038`; `modulares-game-design.agent.final.md:2097`; `research/modular-gamedesign_cross_verification.md:29-33,116-120`.

#### P-05 — Prototype-Instance-Trennung
**Kern:** Gemeinsame Typwerte gehören in Prototypen; Laufzeitzustand gehört in Instanzen.  
**Begründung:** Das senkt Redundanz und verhindert divergierende Definitionen.  
**Quelle:** `modulares-game-design.agent.final.md:2080`; `research/modular-gamedesign_cross_verification.md:59-63`.

#### P-06 — Eine Autorität pro Zustand und Preis
**Kern:** Derselbe Gameplay-Wert darf nicht unabhängig in UI, System und Laufzeitscript gepflegt werden.  
**Begründung:** Das folgt aus Datenhierarchie, Prototype-Instance-Trennung und der UI-Regel: Duplikate driften und erzeugen für Spieler falsche Aussagen.  
**Quelle:** `modulares-game-design.agent.final.md:2036-2038,2052-2054,2080-2081`.

### UI, Feedback und Accessibility

#### P-07 — UI liest, Systems schreiben
**Kern:** UI zeigt Zustand an und sendet Commands oder Events; Gameplay- und Persistenzzustand wird in dedizierten Systems verändert.  
**Begründung:** Direkte UI-Mutationen verursachen Race Conditions, Desynchronisation und schwer testbare Reward-Pfade.  
**Quelle:** `modulares-game-design.agent.final.md:2052-2054,2081,2096,2120`.

#### P-08 — Feedback-Systeme zentral steuerbar machen
**Kern:** Juice wie Shake, Flash und Hit-Freeze soll über zentral konfigurierbare Systeme laufen.  
**Begründung:** Das ist eine MMC-spezifische Ableitung aus Modultrennung und UI-/Systemgrenzen; sie ermöglicht konsistentes Verhalten und zugängliche Optionen.  
**Quelle:** `research/modular-gamedesign_cross_verification.md:23-27`; Projektintention in `scripts/core/settings_manager.gd:34-38,105-109,182-188`.

### Laufzeit, Performance und Game Loop

#### P-09 — Fixed Timestep für Physics
**Kern:** Physics- und Bewegungslogik gehört in den festen Tick, Rendering und UI in variable Updates.  
**Begründung:** Das ist der quellenübergreifend bestätigte Standard für stabile Simulation.  
**Quelle:** `research/modular-gamedesign_cross_verification.md:53-57`; `modulares-game-design.agent.final.md:2114`.

#### P-10 — Object Pooling an gemessenen Hotspots
**Kern:** Häufig gespawnte und zerstörte Bullets, Pickups und Partikel werden wiederverwendet, wenn Profiling den Bedarf bestätigt.  
**Begründung:** Pooling reduziert Allokationskosten und GC-Pausen; die Over-Engineering-Warnung verlangt jedoch eine hotspot-basierte Einführung.  
**Quelle:** `modulares-game-design.agent.final.md:2056-2058,2082,2118`; `research/modular-gamedesign_cross_verification.md:47-51`.

#### P-11 — Datenlayout und Profiling vor abstrakter Optimierung
**Kern:** Erst messen; dann Hotpaths, Query-Caches und Speicherzugriffsmuster optimieren.  
**Begründung:** Das Quellenmaterial priorisiert Datenlayout und Profiling vor Algorithmus- oder Architekturaktionismus.  
**Quelle:** `modulares-game-design.agent.final.md:2040-2042,2123-2124`; `research/modular-gamedesign_cross_verification.md:41-45`.

### Events, Debugging und Persistenz

#### P-12 — Events für modulübergreifende Kommunikation, direkte Calls für lokale Hotpaths
**Kern:** Events entkoppeln Systeme; ein globaler Bus darf nicht zur unsichtbaren Standardroute für jede Interaktion werden.  
**Begründung:** Zu viel Entkopplung verschlechtert Kausalitätsanalyse. Die Quelle löst den scheinbaren Widerspruch kontextabhängig auf.  
**Quelle:** `modulares-game-design.agent.final.md:2028-2030,2079,2094`; `research/modular-gamedesign_cross_verification.md:35-39,104-108`.

#### P-13 — Debug-Tools kompensieren Modularität
**Kern:** Event-Tracing, Laufzeitmetriken und Inspectors sind Bestandteil der Architektur, nicht spätere Bequemlichkeit.  
**Begründung:** Entkopplung verschiebt Komplexität in die Beobachtungsebene.  
**Quelle:** `modulares-game-design.agent.final.md:2028-2030,2123-2125`.

#### P-14 — Save/Load als Architekturtest
**Kern:** Persistenter und transienter Zustand müssen klar getrennt, versioniert und serialisierbar sein.  
**Begründung:** Save/Load deckt versteckte Kopplung zuverlässig auf.  
**Quelle:** `modulares-game-design.agent.final.md:2060-2062,2084,2122`.

### Widersprüche und Auflösung

| Konflikt | Spannungsfeld | Auflösung für MMC | Quelle |
|---|---|---|---|
| C-01 | Event-Entkopplung vs. unübersichtlicher globaler Bus | Events nur cross-module; direkte Calls für lokale Hotpaths; zusätzlich Tracing. | `research/modular-gamedesign_cross_verification.md:104-108` |
| C-02 | Pure ECS vs. Godot-Node-Hybrid | Hybrid beibehalten; Zuständigkeiten und Autoritäten schärfen, keinen Komplettumbau starten. | `research/modular-gamedesign_cross_verification.md:110-114` |
| C-03 | Data-Driven vs. Over-Engineering | Nur volatile Balance-, Economy- und Contentwerte auslagern; Mechanik bleibt Code. | `research/modular-gamedesign_cross_verification.md:116-120` |
| C-04 | Einheitliche vs. getrennte Resource-Components | Lesbarkeit zuerst; erst bei gemessenem Hotspot stärker aufteilen. | `research/modular-gamedesign_cross_verification.md:122-126` |

## Bewertung des Spiels gegen die Prinzipien

| Prinzip | Status | Evidenz (Datei:Zeile/Scene) | Gap |
|---|---|---|---|
| P-01 Komposition über Vererbung | ✅ erfüllt | `scripts/components/health_component.gd:12-64`; `scripts/components/status_effect_component.gd:68-83,142-189`; `scripts/characters/character_controller.gd:87-102` | MMC nutzt Components praktisch. Kein Grund für einen ECS-Komplettumbau. |
| P-02 Pragmatiker-Hybrid | ✅ erfüllt | Autoload-Systeme in `project.godot:19-44`; Node-Components und Managers im gesamten Projekt | Die hybride Struktur passt zu Godot. Dokumentation der Autoritäten fehlt teilweise. |
| P-03 Modultrennung | ⚠️ teilweise | Getrennte Core-Systeme in `project.godot:21-44`; `scripts/core/sfx_manager.gd`; `scripts/systems/screen_shake.gd`; UI-Scripts separat | Reward-Berechnung und Persistenzmutationen liegen teilweise in UI-Controllern. |
| P-04 Volatile Balance-Daten in Config/Resources | ⚠️ teilweise | Gut: `data/campaign_data.json:1-12`, `data/event_pool.json:1-50`, `resources/upgrade_data.gd:1-35`. Hartkodiert: `scripts/upgrades/upgrade_manager.gd:76-309,414-439`; `scripts/rooms/dungeon_generator.gd:72-177`; `scripts/pickups/xp_manager.gd:8-10` | Viele häufig zu tunende Werte liegen in Scripts. Iteration und Konsistenzprüfung sind unnötig teuer. |
| P-05 Prototype-Instance-Trennung | ⚠️ teilweise | Weapon-/Character-Resources in `scripts/core/arena_bootstrap.gd:9-60`; `EnemyData` wird in `scripts/enemies/enemy_base.gd:72-77` gelesen | Upgrade-Prototypen werden überwiegend inline in `UpgradeManager` erzeugt. Shop-Daten sind dupliziert. |
| P-06 Eine Autorität pro Zustand und Preis | ❌ verletzt | UI zeigt Artefaktkosten `750/875/1125/1250` in `scripts/ui/unlock_shop_controller.gd:198-207`; System bucht `1500/1750/2250/2500` in `scripts/core/meta_progression.gd:400-463`; UI dispatcht die Systemmethode in `scripts/ui/unlock_shop_controller.gd:744-759` | Sichtbarer Shoppreis und tatsächliche Abbuchung widersprechen sich exakt um Faktor 2. |
| P-07 UI liest, Systems schreiben | ❌ verletzt | `scripts/ui/victory_screen_controller.gd:49-68` berechnet Rewards und schreibt `boss_kill_streak`, `ncpf_earned_total`, Coins; `scripts/ui/death_screen_controller.gd:33-42` schreibt Death-Rewards | Reward-Logik hängt an Screens. Headless-Test, Retry-Sicherheit und konsistente Auszahlungen werden erschwert. |
| P-08 Feedback zentral steuerbar | ⚠️ teilweise | `scripts/systems/screen_shake.gd:39-52` respektiert Shake und Reduced Motion; Backend vorhanden in `scripts/core/settings_manager.gd:34-38,105-109,182-188`; Options-UI baut nur Shake und Colorblind in `options/MMCOptions.gd:521-528` | `reduced_motion` ist nicht auswählbar. `hit_freeze`/`freeze_frame` und einzelne Vollbild-Blitze umgehen die Einstellung. |
| P-09 Fixed Timestep | ✅ erfüllt | Bewegungslogik in `scripts/characters/character_controller.gd:87-102`; Physics-Nutzung auch in `scripts/pickups/xp_gem.gd:198-205` | Für komplexe Bossmuster bleibt ein Laufzeit-Check sinnvoll, aber die Grundstruktur stimmt. |
| P-10 Object Pooling | ⚠️ teilweise | Positiv: XP-Gem-Pool in `scripts/pickups/xp_gem.gd:6-8,44-100,221-231`; Status-Icon-Pool in `scripts/components/status_effect_component.gd:68-83`. Offen: Projectile-Instanziierung in `scripts/weapons/weapon_base.gd:184`; Impact-VFX und `queue_free` in `scripts/weapons/projectile.gd:53,152,182,244-267` | Pooling ist vorhanden, aber Schuss- und Impact-Hotpaths sind nicht abgedeckt. Erst messen, dann gezielt erweitern. |
| P-11 Profiling vor Optimierung | ⚠️ teilweise | Query-Caches als Autoloads in `project.godot:38-39`; cache-bezogene Invalidierung z. B. `scripts/arena_main.gd:437` | Es ist kein belastbarer Profiling-Report für Spawn-/Projectile-Hotpaths im Projekt ersichtlich. |
| P-12 Event-Nutzung mit Augenmaß | ⚠️ teilweise | Zentraler `EventBus` mit 47 Signalen in `scripts/core/event_bus.gd:10-136`; Referenzen in 102 Dateien; HUD hört ereignisgetrieben in `hud/MMCHud.gd:134-148` | Gute Entkopplung, aber hohe globale Reichweite. Ohne Tracing steigt Debug-Aufwand. |
| P-13 Debug-Tools und Telemetrie | ⚠️ teilweise | `Telemetry` loggt Session, Run-Ende, Tod, Bosse, Upgrades, Waffen und Räume in `scripts/core/telemetry.gd:1-95`; Bug-/Debug-Autoloads in `project.godot:21,41-44` | Für Balancing fehlen u. a. Difficulty, Arena-Kontext, Upgrade-Angebote, Routenwahl, Shop-Transaktionen und Todesquelle. Event-Kausalität ist nicht tracebar. |
| P-14 Save/Load-Architektur | ✅ erfüllt | Versionierte Progression und Migrationen in `scripts/core/meta_progression.gd:567-752`; Settings persistieren einschließlich Reduced Motion in `scripts/core/settings_manager.gd:288-298,328-338` | Solide Basis. Reward-UI-Mutationen liegen jedoch außerhalb eines klaren Transaktionssystems. |
| Core Loop und Agency (Projektbeobachtung) | ⚠️ teilweise | Kampagne in `data/campaign_data.json:1-12`; verzweigte Raumkarten und Spezialräume in `scripts/rooms/dungeon_generator.gd:9-39,119-177`; Auswahlfluss in `scripts/main.gd:376-429` | Code zeigt einen vollständigen Loop. Ob Entscheidungen spielerisch gleichwertig, verständlich und spannend sind, ist nur per Playtest feststellbar. |
| Risk/Reward (Projektbeobachtung) | ⚠️ teilweise | Vier Event-Räume mit Choices in `data/event_pool.json:1-50`; Map-Branches in `scripts/rooms/dungeon_generator.gd:119-177` | Struktur vorhanden, aber Contentbreite und tatsächliche Wahlqualität sind nicht aus Code beweisbar. |
| Meta-Progression und Replayability (Projektbeobachtung) | ✅ erfüllt | Unlocks, Artefakte und Save-Schema in `scripts/core/meta_progression.gd`; Achievements in `scripts/core/achievement_tracker.gd:10-54`; viele Ressourcen in `scripts/core/arena_bootstrap.gd:9-60` | Große Breite vorhanden. Economy-Balancing bleibt wegen Preisdrift und fehlender Telemetrie riskant. |
| Onboarding (Projektbeobachtung) | ⚠️ teilweise | Epilepsie-Warnung als Startszene `project.godot:15`; Onboarding-Overlay in `scripts/main.gd:137-148`; Options-Kategorien und Keybinds in `options/MMCOptions.gd:490-528` | Implementierung vorhanden. Verständlichkeit, Lernkurve und First-Run-Abbruchpunkte sind nicht aus Code feststellbar. |

## Kritische Befunde

### K-01 — Artefakt-Shop kommuniziert falsche Preise
Die vier Artefakte zeigen im Shop nur die Hälfte der tatsächlich von `MetaProgression` abgebuchten Kosten. Beispiel: `NOTFALLKOFFER` wird mit `750` angezeigt (`scripts/ui/unlock_shop_controller.gd:198-200`), die Kaufmethode fordert `1500` (`scripts/core/meta_progression.gd:401-407`). Da der UI-Controller die Methode direkt über `MetaProgression.call(item.buy_fn)` aufruft (`scripts/ui/unlock_shop_controller.gd:748-749`), kann ein sichtbar bezahlbarer Kauf scheitern oder mehr Coins kosten als kommuniziert. Das ist ein unmittelbarer Vertrauensbruch in die Meta-Economy.

### K-02 — Difficulty-Skalierung für Gegner-HP wird doppelt angewendet
`scripts/arena_main.gd:80-83` und `scripts/rooms/wave_arena_main.gd:105-108` schreiben einen `enemy_hp_multiplier`, der `diff_mult` bereits enthält. Beim Spawn multipliziert `EnemyBase` nochmals separat mit `SettingsManager.get_difficulty_mult()` (`scripts/enemies/enemy_base.gd:66-77`). Damit geht Difficulty quadratisch in reguläre Gegner-HP ein. Beispiel: Aus `1.35` auf Hard wird allein durch doppelte Anwendung `1.8225`; aus `1.8` auf Insane wird `3.24`, jeweils zusätzlich zu Arena-, Threat- und weiteren Multiplikatoren. Zusätzlich existieren vor `add_child()` liegende manuelle HP-Multiplikationen in Arena-Scripts (`scripts/arena_main.gd:426-430`, `scripts/rooms/kantine_arena_main.gd:251-255`), die den Pfad weiter verunklaren.

### K-03 — Reward-Transaktionen liegen in UI-Controllern
Victory- und Death-Screens berechnen Auszahlungen und verändern persistente Werte direkt (`scripts/ui/victory_screen_controller.gd:49-68`, `scripts/ui/death_screen_controller.gd:33-42`). Das widerspricht der Quellenregel „UI reads, Systems write“. Reward-Entscheidungen sollten unabhängig vom Screen genau einmal ausführbar, testbar und telemetrierbar sein.

### K-04 — Accessibility-Backend ist vorhanden, aber nicht vollständig verdrahtet
`SettingsManager` kann `reduced_motion` laden, speichern und setzen (`scripts/core/settings_manager.gd:37,108-109,186-188,295,334`). `MMCOptions` führt den Schlüssel weder im Dictionary noch in Pull/Apply noch in der Accessibility-Seite (`options/MMCOptions.gd:61-74,213-265,521-528`). Screen Shake respektiert Reduced Motion, aber Hit-Freeze nicht (`scripts/systems/screen_shake.gd:39-70`); einzelne Boss-Phasen erzeugen ungefilterte Vollbild-Blitze (`scripts/enemies/server_cloud_boss_p1.gd:283-310`, `scripts/enemies/server_cloud_boss_p3.gd:328-380`).

## Verbesserungs-Empfehlungen (priorisiert)

### [GD-001] Artefakt-Shop auf eine Preisautorität umstellen  ·  Impact: hoch  ·  Aufwand: S  ·  Prinzip: P-06 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** UI und System pflegen Artefaktpreise getrennt. Aktuell zeigt die UI exakt halbe Preise.  
**Empfehlung:** Für Artefakte eine einzige autoritative Katalogdefinition einführen und sowohl Anzeige als auch Kauf-/Refund-Logik daraus lesen lassen.  
**Konkrete Umsetzung:**  
1. Kurzfristig die sichtbaren Kosten in `scripts/ui/unlock_shop_controller.gd:198-207` auf die tatsächlichen Kosten angleichen oder die Systemkosten bewusst anpassen.  
2. Danach `ARTEFAKTE_ITEMS` in einen `MetaShopCatalog` als Godot-Resource oder zentrale Config verschieben.  
3. `MetaProgression.unlock_artefakt_*()` auf einen generischen Kaufpfad mit `item_id`, `cost`, `tier_prop` umstellen.  
4. Einen Test ergänzen, der angezeigte, abgebuchte und erstattete Kosten für jedes Shop-Item vergleicht.  
**Erwarteter Effekt:** Sofort korrekte Kommunikation, weniger Economy-Drift, einfacher testbare Meta-Progression.  
**Risiko/Trade-off:** Vor der Zahlenänderung festlegen, ob UI oder System das beabsichtigte Balancing enthält; Code allein beweist die Designabsicht nicht.

### [GD-002] Difficulty über einen zentralen Enemy-Scaling-Resolver anwenden  ·  Impact: hoch  ·  Aufwand: S  ·  Prinzip: P-04, P-06 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Difficulty ist in `RunManager.enemy_hp_multiplier` enthalten und wird in `EnemyBase` erneut multipliziert. Arena-Scripts enthalten zusätzliche manuelle HP-Pfade.  
**Empfehlung:** Einen einzigen Resolver für Spawn-Stats definieren: Basis-Prototyp × Arena-Tiefe × Difficulty × Threat × Upgrade-Modifikatoren. Jeder Faktor wird exakt einmal angewendet.  
**Konkrete Umsetzung:**  
1. Entscheiden, ob `RunManager.enemy_hp_multiplier` Difficulty enthalten soll. Empfehlung: ja, dann `_difficulty_mult` aus `EnemyBase` für HP entfernen.  
2. Manuelle `hc.max_hp *= RunManager.enemy_hp_multiplier`-Blöcke in Arena-Scripts prüfen und entfernen, sobald der Spawnpfad zentral greift.  
3. Damage-Skalierung angleichen: `scripts/arena_main.gd:83` und `scripts/rooms/wave_arena_main.gd:108` verwenden unterschiedliche Formeln.  
4. Parametrisierte Tests für alle vier Difficulty-Stufen und mehrere Arena-Indizes ergänzen.  
**Erwarteter Effekt:** Vorhersagbare Schwierigkeit, leichteres Balancing, weniger unbeabsichtigte Difficulty-Spikes.  
**Risiko/Trade-off:** Der Fix verändert Live-Balance deutlich. Vorher aktuelle Effektivwerte snapshotten und danach Playtests durchführen.

### [GD-003] RewardResolver zwischen Run-Ende und Screens setzen  ·  Impact: hoch  ·  Aufwand: M  ·  Prinzip: P-07 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Victory- und Death-Screens führen persistente Reward-Transaktionen selbst aus.  
**Empfehlung:** Ein dediziertes `RunRewardResolver`-System berechnet und verbucht Rewards genau einmal; Screens erhalten ein unveränderliches Ergebnisobjekt zur Anzeige.  
**Konkrete Umsetzung:**  
1. Reward-Formeln aus `scripts/ui/victory_screen_controller.gd:49-68` und `scripts/ui/death_screen_controller.gd:33-42` herauslösen.  
2. Ein Ergebnis-Dictionary oder eine Resource mit Breakdown erstellen: Basis, Kills, Bosse, Biome, Zeit, Streak, Multiplikator, final ausgezahlte NCPFs.  
3. `MetaProgression` nur über eine idempotente Transaktion mit Run-ID verändern.  
4. Screens nur noch rendern lassen; Telemetrie loggt denselben Breakdown.  
**Erwarteter Effekt:** UI wird verlässlich, Reward-Bugs werden reproduzierbar, doppelte Auszahlung bei Screen-Reentry wird vermeidbar.  
**Risiko/Trade-off:** Bestehende Save- und Screen-Flows brauchen einen fokussierten Regressionstest.

### [GD-004] Volatile Balance-Werte inkrementell aus Scripts auslagern  ·  Impact: hoch  ·  Aufwand: L  ·  Prinzip: P-04, P-05 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** MMC nutzt bereits JSON und Resources, hält aber Upgrades, Rarity-Gewichte, Room-Spawnwerte und XP-Kurve großteils hartkodiert.  
**Empfehlung:** Keine Vollmigration. Zuerst die Werte auslagern, die im Balancing häufig verändert oder zwischen Systemen verglichen werden.  
**Konkrete Umsetzung:**  
1. `UpgradeManager`-Pool und Rarity-Gewichte aus `scripts/upgrades/upgrade_manager.gd:76-309,414-439` in `.tres`-Prototypen und eine Registry überführen.  
2. XP-Kurve aus `scripts/pickups/xp_manager.gd:8-10` in eine kleine `BalanceConfig` verschieben.  
3. Dungeon-Spawn- und Branch-Werte aus `scripts/rooms/dungeon_generator.gd:72-177` nach Biome-Config sortieren.  
4. Mechanik und Effect-Scripts im Code belassen.  
**Erwarteter Effekt:** Schnellere Tuning-Zyklen, weniger Copy/Paste-Drift, bessere Validierbarkeit.  
**Risiko/Trade-off:** Zu viel Config erschwert Debugging. Die Migration strikt nach Änderungsfrequenz priorisieren.

### [GD-005] Telemetrie zum Balancing-Instrument erweitern  ·  Impact: hoch  ·  Aufwand: M  ·  Prinzip: P-13 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Die bestehende Telemetrie ist ein guter Start, beantwortet aber zentrale Balance-Fragen nicht.  
**Empfehlung:** Ein kleines versioniertes Event-Schema definieren, das Entscheidungen und Auszahlungskontext erfasst.  
**Konkrete Umsetzung:**  
1. Bei `run_start` zusätzlich Build, Difficulty, Modus, Arena/Biome und aktive Meta-Boni loggen.  
2. `upgrade_choice_offered`, gewählte Option, Rerolls, Routenwahl und Event-Choice erfassen.  
3. Shop-Kauf, Refund, Preis, Kontostand vorher/nachher und Reward-Breakdown erfassen.  
4. Todesquelle sowie grobe Performance-Marker wie Peak-Gegnerzahl und Projectile-Anzahl erfassen.  
5. Ein kurzes Schema-Dokument und eine Session-Auswertung ergänzen.  
**Erwarteter Effekt:** Pacing-, Economy- und Upgrade-Fragen werden datenbasiert beantwortbar.  
**Risiko/Trade-off:** Logs dürfen nicht ungebremst wachsen; bestehendes 2-MB-Limit und Event-Sampling weiterverwenden.

### [GD-006] EventBus beobachtbar machen, dann nach Domänen schneiden  ·  Impact: mittel-hoch  ·  Aufwand: M  ·  Prinzip: P-12, P-13 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** 47 globale Signale und Nutzung in 102 Dateien schaffen Reichweite, aber die Ursache-Wirkungs-Kette bleibt schwer sichtbar.  
**Empfehlung:** Zuerst Tracebarkeit ergänzen. Erst danach häufige oder lokale Signalpfade gezielt in direkte Calls oder domänenspezifische Channels überführen.  
**Konkrete Umsetzung:**  
1. Für Debug-Builds Emit-Logging mit Signalname, Run-ID und optionalem Ursprung ergänzen.  
2. Signale in Domänen dokumentieren: Run/Room, Combat, XP, Meta, Boss, UI-Requests.  
3. Lokale Hotpaths wie häufige Combat-Notifications profilieren; nur dort direkte Calls einsetzen, wo die Event-Indirektion keinen Modulnutzen bringt.  
4. Einen einfachen Ingame- oder Datei-Trace für die letzten N Events bereitstellen.  
**Erwarteter Effekt:** Schnellere Fehlersuche ohne riskanten Big-Bang-Umbau.  
**Risiko/Trade-off:** Tracing selbst kostet Laufzeit; nur in Debug-/QA-Builds aktivieren.

### [GD-007] Reduced Motion als echte Accessibility-Garantie umsetzen  ·  Impact: hoch  ·  Aufwand: S  ·  Prinzip: P-08 (abgeleitet aus Modultrennung; Projektintention in `settings_manager.gd`)
**Problem/Gap:** Persistenz und Getter existieren, aber Nutzer können den Schalter nicht setzen. Einzelne Freeze- und Flash-Effekte umgehen ihn.  
**Empfehlung:** Reduced Motion in der Accessibility-Seite sichtbar machen und einen zentralen Effektvertrag definieren.  
**Konkrete Umsetzung:**  
1. `reduced_motion` in `options/MMCOptions.gd` zu Dictionary, Pull, Apply und `_build_accessibility()` ergänzen.  
2. In `ScreenShakeSystem.hit_freeze()` und `freeze_frame()` definieren, ob Reduced Motion blockiert oder stark verkürzt.  
3. Vollbild-Blitze über einen zentralen FX-Helper routen, der bei Reduced Motion Intensität und Dauer deckelt oder den Effekt auslässt.  
4. Boss-Phasen P1/P3 und weitere Treffer aus der `screen_flash`-Suche prüfen.  
**Erwarteter Effekt:** Vorhandene Accessibility-Absicht wird tatsächlich nutzbar und konsistent.  
**Risiko/Trade-off:** Zu starke Reduktion kann Telegraphing entfernen; reduzierte Ersatzsignale wie Sound, Outline oder kurzer Farbwechsel vorsehen.

### [GD-008] Projectile- und Impact-Pooling nach Profiling ergänzen  ·  Impact: mittel  ·  Aufwand: M  ·  Prinzip: P-10, P-11 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** XP-Gems und Status-Icons besitzen Pools, Projektile und Impact-VFX werden in Hotpaths instanziert und freigegeben.  
**Empfehlung:** Erst Peak-Last messen, dann die häufigsten Projectile- und Impact-Typen poolen.  
**Konkrete Umsetzung:**  
1. Peak-Projektilzahl, Spawns pro Sekunde und Frame-Zeit in typischen Endgame-Runs messen.  
2. Einen kleinen Pool für Standardprojektile hinter `weapon_base.gd` einführen.  
3. Häufige Impact-VFX in `projectile.gd` wiederverwenden.  
4. Sonderprojektile erst migrieren, wenn Messdaten sie rechtfertigen.  
**Erwarteter Effekt:** Stabilere Frame-Zeiten bei hoher Feuerrate ohne unnötigen Architekturumbau.  
**Risiko/Trade-off:** Pooling erhöht Lifecycle-Komplexität; Reset-Verträge pro Objekt testen.

### [GD-009] Gameplay-State-Autoritäten dokumentieren und Health-Spiegel prüfen  ·  Impact: mittel  ·  Aufwand: M  ·  Prinzip: P-05, P-06, P-14 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Health existiert als Component, während `CharacterStats` ebenfalls aktuelle und maximale HP führt. Synchronisierung kann funktionieren, erhöht aber Drift-Risiko.  
**Empfehlung:** Für zentrale Werte eine Autorität festlegen und Spiegel explizit als Derived State behandeln.  
**Konkrete Umsetzung:**  
1. Eine kurze Authority-Matrix für HP, Damage, Speed, Difficulty, Coins, Rewards und Unlocks erstellen.  
2. HP-Schreibpfade suchen und auf `HealthComponent` konzentrieren; `CharacterStats` nur als Basis-/Derived-Stats verwenden.  
3. Synchronisationspunkte mit Tests absichern, insbesondere nach Upgrades und Revive.  
**Erwarteter Effekt:** Weniger Race Conditions und leichter verständliche Stat-Pipelines.  
**Risiko/Trade-off:** Kein vorschneller Refactor: Erst tatsächliche doppelte Schreibpfade identifizieren.

### [GD-010] Design-Konsistenztests ergänzen  ·  Impact: mittel-hoch  ·  Aufwand: S  ·  Prinzip: P-06, P-14 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Die vorhandenen Tests verhindern den Shoppreis-Drift und doppelte Skalierungsfaktoren offenbar nicht.  
**Empfehlung:** Kleine datenorientierte Regressionstests ergänzen, bevor neue Content-Mengen hinzukommen.  
**Konkrete Umsetzung:**  
1. Shop-Katalog: Anzeige, Kauf, Refund und Max-Tier müssen übereinstimmen.  
2. Difficulty: effektive Enemy-HP für alle Stufen und zwei Arena-Indizes snapshotten.  
3. RewardResolver: Victory, Death, Golden Parachute und Meta-Multiplikator prüfen.  
4. Telemetrie: Pflichtfelder jedes Eventtyps validieren.  
**Erwarteter Effekt:** Geringer Aufwand mit hoher Schutzwirkung gegen Content-Drift.  
**Risiko/Trade-off:** Snapshots nicht blind aktualisieren; Änderungen als bewusste Balance-Entscheidung reviewen.

### [GD-011] Roguelite-Qualität mit fokussierten Playtests messen  ·  Impact: mittel-hoch  ·  Aufwand: M  ·  Prinzip: P-13 (`modulares-game-design.agent.final.md`)
**Problem/Gap:** Code beweist das Vorhandensein von Branches, Events, Upgrade-Choices und Meta-Progression, aber nicht deren spielerische Qualität.  
**Empfehlung:** Nach GD-005 drei Playtest-Fragen priorisieren: Welche Route wird warum gewählt? Welche Upgrade-Angebote sind faktisch Nicht-Entscheidungen? Wo brechen Runs je Difficulty ab?  
**Konkrete Umsetzung:**  
1. Pro Run Route, Angebot, Auswahl, Reroll, Todesraum, Todesquelle und Difficulty loggen.  
2. Nach 20–30 internen Runs erste Ausreißer prüfen.  
3. Events mit dominanter Choice und Upgrades mit extrem hoher Pick-/Skip-Rate gezielt überarbeiten.  
**Erwarteter Effekt:** Agency, Risk/Reward und Pacing werden anhand echter Entscheidungen verbessert.  
**Risiko/Trade-off:** Kleine Samples nicht überinterpretieren; Telemetrie mit qualitativen Notizen kombinieren.

## Priorisierte Roadmap

| Rang | ID | Titel | Impact | Aufwand | Prinzip-Quelle |
|---|---|---|---|---|---|
| 1 | GD-001 | Artefakt-Shop auf eine Preisautorität umstellen | hoch | S | P-06 · `modulares-game-design.agent.final.md` |
| 2 | GD-002 | Difficulty über zentralen Enemy-Scaling-Resolver anwenden | hoch | S | P-04, P-06 · `modulares-game-design.agent.final.md` |
| 3 | GD-007 | Reduced Motion als echte Accessibility-Garantie umsetzen | hoch | S | P-08 · `settings_manager.gd` + Modultrennung |
| 4 | GD-010 | Design-Konsistenztests ergänzen | mittel-hoch | S | P-06, P-14 · `modulares-game-design.agent.final.md` |
| 5 | GD-003 | RewardResolver zwischen Run-Ende und Screens setzen | hoch | M | P-07 · `modulares-game-design.agent.final.md` |
| 6 | GD-005 | Telemetrie zum Balancing-Instrument erweitern | hoch | M | P-13 · `modulares-game-design.agent.final.md` |
| 7 | GD-006 | EventBus beobachtbar machen, dann schneiden | mittel-hoch | M | P-12, P-13 · `modulares-game-design.agent.final.md` |
| 8 | GD-004 | Volatile Balance-Werte inkrementell auslagern | hoch | L | P-04, P-05 · `modulares-game-design.agent.final.md` |
| 9 | GD-008 | Projectile- und Impact-Pooling nach Profiling ergänzen | mittel | M | P-10, P-11 · `modulares-game-design.agent.final.md` |
| 10 | GD-009 | Gameplay-State-Autoritäten dokumentieren und Health-Spiegel prüfen | mittel | M | P-05, P-06, P-14 · `modulares-game-design.agent.final.md` |
| 11 | GD-011 | Roguelite-Qualität mit fokussierten Playtests messen | mittel-hoch | M | P-13 · `modulares-game-design.agent.final.md` |

## Quick Wins (≤1 Tag)

| ID | Maßnahme | Warum zuerst |
|---|---|---|
| GD-001 | Artefaktpreise angleichen und einen Preis-Konsistenztest hinzufügen | Sichtbarer Economy-Bug mit direktem Spieler-Vertrauensschaden. |
| GD-002 | Difficulty-Doppelung entfernen und Effektivwerte snapshotten | Hoher Balance-Effekt bei kleiner Codefläche. |
| GD-007 | `reduced_motion` in Options verdrahten; Boss-Flashes zentral deckeln | Backend existiert bereits, Nutzerzugriff fehlt. |
| GD-005 | `difficulty`, Arena/Biome und Reward-Breakdown in Telemetrie ergänzen | Sofort bessere Daten für nachfolgende Balance-Arbeit. |

## Offene Fragen / nicht feststellbar

- **Beabsichtigter Artefaktpreis:** Sind die UI-Werte oder die `MetaProgression`-Werte das gewünschte Balancing? Der Code enthält zwei widersprüchliche Wahrheiten.
- **Difficulty-Zielkurve:** Soll Difficulty HP, Damage oder beide skalieren? Die aktuellen Pfade sind inkonsistent und aus Code nicht als bewusste Designentscheidung beweisbar.
- **Pacing:** Wie lange dauern Runs je Difficulty, wo liegen Abbruch- und Todespunkte, und wie stark variiert die Dauer zwischen Biomen? Dafür fehlen Telemetrie und Playtestdaten.
- **Agency:** Welche Kartenrouten, Events und Upgrade-Choices werden tatsächlich gewählt? Die Implementierung beweist Auswahlmöglichkeiten, nicht deren Qualität.
- **Accessibility-Vertrag:** Welche Effekte sollen bei Reduced Motion vollständig entfallen, welche nur abgeschwächt werden, und welche Telegraphing-Ersatzsignale sind nötig?
- **Performance:** Sind Projectile-/Impact-Allokationen bereits messbare Hotspots? Ohne Profiling keine globale Pooling-Migration.
- **Onboarding:** Verstehen neue Spieler Map, Upgrade-Qualitäten, Meta-Shop und Schwierigkeitsbezeichnungen ohne Erklärung? Das erfordert beobachtete First-Run-Tests.
- **Multiplayer:** Nicht als Ziel erkennbar. Die Multiplayer-spezifischen ECS-Empfehlungen der Wissensquelle wurden daher bewusst nicht priorisiert.

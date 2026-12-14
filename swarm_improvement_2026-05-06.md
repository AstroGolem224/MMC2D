# Codebase Audit Swarm — 2026-05-06

## TL;DR
- Anzahl Findings gesamt: 136
- Critical: 19 · High: 37 · Medium: 65 · Low: 15
- Top-3-Empfehlungen:
  1. **EventBus-Signal-Leaks in main.gd, arena_main.gd, wave_arena_main.gd** — Kritische Stability-Bugs, die bei jedem Szenenwechsel zu doppelten Callbacks führen (STAB-01, STAB-02, STAB-03).
  2. **ElevenLabs API-Key im Klartext committed** — Sofortiger Widerruf und Git-History-Cleaning erforderlich (WILD-01).
  3. **MMCHud queue_redraw() jeden Frame + Neon-Glow-Shader mit 96 Lookups** — Kritische Performance-Bremsen (PERF-01, PERF-04).

## Executive Summary
Die MMC-Codebase (Godot 4.x, ~50k LOC GDScript) zeigt solide Spielmechanik, aber erhebliche technische Schuld in Architektur, Performance und Stability. 19 Critical-Findings konzentrieren sich auf Signal-Leaks, fehlende Null-Checks, Shader-Overhead und fehlende Dokumentation. Die schnellsten Wins: EventBus-Disconnects nachführen, Debug-Overrides im Production-Build absichern und README/CONTRIBUTING erstellen. Langfristig ist eine Aufteilung der God Files (MetaProgression, OptionsMenu, EventBus) sowie Einführung eines Service-Layers zwischen UI und Core notwendig.

## Recon-Snapshot
Siehe `./.audit/recon_2026-05-06.md` für die vollständige Reconnaissance.

## Findings nach Kategorie

### Bugs (10)

#### [BUG-01] main.gd _on_victory dereferenziert RunManager vor Null-Check  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/main.gd:810`
**Beschreibung**: In _on_victory() wird RunManager.is_final_arena() aufgerufen, bevor geprüft wird, ob RunManager überhaupt existiert. Wenn der Autoload null ist, crashed das Spiel beim Sieg sofort mit einem Null-Pointer-Fehler.
**Evidenz**:
```gdscript
func _on_victory() -> void:
    ...
    if RunManager.is_final_arena() and _upgrade_manager:   # Zeile 810
        _upgrade_manager.cleanup_effects()
    if RunManager:                                          # Zeile 812
        RunManager.save_player_state(player)
```
**Fix-Anweisung**:
1. Verschiebe den Null-Check vor die Verwendung: 'if RunManager and RunManager.is_final_arena() and _upgrade_manager:' in Zeile 810.
**Risiko des Fixes**: Minimal — reine Bedingungsumstellung, keine Logikänderung.
**PMTool-Task-ID**: 040c9364-a096-4fdb-aef7-257c26c2ea76

#### [BUG-02] ceo_mech.gd Tween-Kill hängt Coroutines für immer auf  ·  severity: critical  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/enemies/ceo_mech.gd:397`
**Beschreibung**: _do_aerial_wave() awaited _aerial_up_tween.finished (Z.397) und _aerial_down_tween.finished (Z.432). _on_died() killt diese Tweens (Z.579-584), aber ein gekillter Tween emitiert finished niemals. Die Coroutine hängt ewig, _is_aerial bleibt true, Hurtbox bleibt disabled.
**Evidenz**:
```gdscript
await _aerial_up_tween.finished
...
await _aerial_down_tween.finished
...
# in _on_died():
if _aerial_up_tween:
    _aerial_up_tween.kill()
    _aerial_up_tween = null
```
**Fix-Anweisung**:
1. 1. Speichere eine bool-Flag _aerial_aborted in _on_died(). 2. Prüfe nach jedem await auf _dying ODER auf eine Custom-Flag. 3. Alternative: Stelle sicher, dass _do_aerial_wave() nach Tween-Kill korrekt abbricht, indem du die Tweens nicht killst, sondern sie zu Ende laufen lässt, ODER du polled _dying in einem while-loop statt await.
**Risiko des Fixes**: Mittel — Koroutinen-Logik muss sorgfältig angepasst werden, um Race Conditions zu vermeiden.
**PMTool-Task-ID**: 9fe7c4fa-3df8-4a3f-8aa5-d2a21f20bfb3

#### [BUG-03] arena_main.gd Victory-Timer hängt bei pausiertem Spiel  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/arena_main.gd:662`
**Beschreibung**: _on_victory() awaited get_tree().create_timer(2.0).timeout ohne process_always=true. Wenn der Spieler vor dem Sieg pausiert (get_tree().paused = true), läuft der Timer nie ab und der Victory-Screen erscheint nie.
**Evidenz**:
```gdscript
await get_tree().create_timer(2.0).timeout
get_tree().paused = false
get_tree().change_scene_to_file(...)
```
**Fix-Anweisung**:
1. Ändere Zeile 662 zu: await get_tree().create_timer(2.0, true, false, true).timeout — analog zu _on_player_died() im selben File, das bereits korrekt process_always und ignore_time_scale nutzt.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 62809949-4379-4ea0-914a-b74926d429bc

#### [BUG-04] meta_progression.gd ruft verify_save_integrity niemals auf  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/meta_progression.gd:814`
**Beschreibung**: verify_save_integrity() existiert (Z.814-822) und berechnet einen Hash, wird aber in load_progression() (Z.637-726) niemals aufgerufen. Manipulierte Saves mit Checksum werden trotz Prüfsumme-Code stillschweigend akzeptiert.
**Evidenz**:
```gdscript
func verify_save_integrity(cfg: ConfigFile) -> bool:
    ...
# in load_progression() fehlt jeglicher Aufruf dieser Funktion.
```
**Fix-Anweisung**:
1. Füge nach dem erfolgreichen Laden des ConfigFile in load_progression() (nach Z.645) einen Aufruf hinzu: if not verify_save_integrity(cfg): _archive_corrupt_save(); return
**Risiko des Fixes**: Niedrig — könnte alte ungültige Saves als korrupt markieren, was aber korrekt wäre.
**PMTool-Task-ID**: 17ab0e4f-7138-4b01-a81c-a0fa95b497b7

#### [BUG-05] arena_main.gd Boss spawnt mit reduzierter HP statt voller  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/arena_main.gd:431`
**Beschreibung**: In _spawn_boss_wave() wird hc.max_hp direkt multipliziert (hc.max_hp = roundi(hc.max_hp * hp_mult)), ohne set_max_hp() zu nutzen. current_hp bleibt auf dem alten Wert, der Boss spawnt also beschädigt (z.B. 100/150 statt 150/150).
**Evidenz**:
```gdscript
if hp_mult != 1.0:
    hc.max_hp = roundi(hc.max_hp * hp_mult)
hc.died.connect(_on_boss_died)
```
**Fix-Anweisung**:
1. Ersetze die direkte Zuweisung durch: hc.set_max_hp(roundi(hc.max_hp * hp_mult), true) — das skaliert max_hp und heilt gleichzeitig auf 100%.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 0f2f02bb-4b38-41a2-92c5-2329c8c33559

#### [BUG-07] spreadsheet_weapon.gd Circular-Ref nutzt Knockback als Schaden  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/weapons/spreadsheet_weapon.gd:344`
**Beschreibung**: _f_circular_ref() übergibt _CIRC_REF_KNOCKBACK (15.0) als dmg-Parameter an proj.launch(). Die Projektile verursachen dadurch einen fixen Schaden von 15.0 statt eines skalierten Waffen-Schadens.
**Evidenz**:
```gdscript
if proj.has_method("launch"):
    proj.launch(dir, _CIRC_REF_KNOCKBACK, _CIRC_REF_SPEED, 0, 0, _PROJ_SCENE)
```
**Fix-Anweisung**:
1. Berechne den Schaden analog zu _f_delete_row(): dmg := _CIRC_REF_KNOCKBACK (oder besser _DEFAULT_DAMAGE) und skaliere mit Spieler-Stats via DamageCalculator.calculate(), dann übergebe das Ergebnis als zweites Argument.
**Risiko des Fixes**: Niedrig — Balance-Anpassung möglicherweise nötig, da bisher der zu niedrige Wert galt.
**PMTool-Task-ID**: 4d7c6549-0433-4b51-959e-a8b5408d7c96

#### [BUG-08] status_effect_component.gd Confusion resettet Sprite-Position auf ZERO  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/components/status_effect_component.gd:321`
**Beschreibung**: _clear_confusion() setzt _enemy.sprite.position = Vector2.ZERO. _start_glitch() hatte jedoch den ursprünglichen Wert in orig_pos gespeichert (sprite.position vor dem Glitch). Wenn der Sprite einen nicht-null Offset hatte, wird er permanent auf Null verschoben.
**Evidenz**:
```gdscript
# _start_glitch() Zeile 292:
var orig_pos := sprite.position
...
# _clear_confusion() Zeile 321:
if _enemy.sprite and is_instance_valid(_enemy.sprite):
    _enemy.sprite.position = Vector2.ZERO
```
**Fix-Anweisung**:
1. Speichere orig_pos als Member von state (z.B. state["orig_pos"]) und setze in _clear_confusion(): _enemy.sprite.position = state.get("orig_pos", Vector2.ZERO).
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: ea5eee33-22aa-471d-8fa1-2cb2c97ae3e7

#### [BUG-09] run_manager.gd Crash wenn enemy_data ein Primitiv ist  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/run_manager.gd:229`
**Beschreibung**: _on_player_damaged() ruft source.get("enemy_data") auf und prüft nur truthiness. Wenn enemy_data ein primitives truthy Value (z.B. int 1) ist, schlägt der Aufruf name_prop.get("display_name") fehl, weil Primitive keine get()-Methode besitzen.
**Evidenz**:
```gdscript
var name_prop = source.get("enemy_data")
if name_prop and name_prop.get("display_name") != "":
    last_death_source = str(name_prop.get("display_name"))
```
**Fix-Anweisung**:
1. Prüfe vor dem .get()-Aufruf, ob name_prop ein Object/Dictionary ist: 'if name_prop is Object and name_prop.get("display_name") != "":' oder nutze 'name_prop.get("display_name") if name_prop is Dictionary or name_prop is Object else ""'.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 8d77bd09-e434-41bc-9c8c-0f5fba1e8713

#### [BUG-06] MMCHud.gd ignoriert Boss-Phasen bei Spawn  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/hud/MMCHud.gd:390`
**Beschreibung**: _on_boss_spawned() ruft set_boss() mit hartcodierten Werten phase=1 und total_phases=1 auf. Multi-Phase-Bosse (z.B. CEO-Mech mit 3 Phasen) zeigen daher immer nur einen einzigen Phase-Pip anstatt der korrekten Anzahl.
**Evidenz**:
```gdscript
func _on_boss_spawned(_boss: Node, max_hp: float, boss_name_str: String) -> void:
    set_boss(boss_name_str.to_upper(), max_hp, max_hp, 1, 1)
```
**Fix-Anweisung**:
1. Ermittle die tatsächlichen Phasen aus dem Boss-Node (z.B. _boss.current_phase / _boss.total_phases falls vorhanden) und übergib diese an set_boss(). Falls der Boss kein Phase-Property hat, behalte 1/1 als Fallback.
**Risiko des Fixes**: Niedrig — erfordert ggf. Interface-Abfrage am Boss-Node.
**PMTool-Task-ID**: 97dfcdab-e20f-4ec9-9aac-9c917a4af3c4

#### [BUG-10] character_controller.gd Heal-VFX ohne current_scene-Check  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/characters/character_controller.gd:293`
**Beschreibung**: _show_heal_vfx() fügt den VFX-Node direkt zu get_tree().current_scene hinzu, ohne zu prüfen, ob current_scene existiert. Während eines Szenenwechsels kann current_scene null sein, was zu einem Crash führt.
**Evidenz**:
```gdscript
var vfx := _HEAL_VFX.new()
vfx.global_position = global_position
get_tree().current_scene.add_child(vfx)
```
**Fix-Anweisung**:
1. Füge einen Guard hinzu: var scene := get_tree().current_scene; if not scene: return; scene.add_child(vfx)
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: a5b11790-cd06-4735-a192-3255c6bda8d5

### Logik-Fehler (10)

#### [LOG-01] Achievement ALL_CHARS fehlen 3 spielbare Charaktere  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/core/achievement_tracker.gd:249`
**Beschreibung**: Das Array ALL_CHARS fuer das Achievement 'hr_albtraum' enthaelt nur 10 Charaktere, aber es gibt 13. Fehlen: maxim, robert, albune. Das Achievement ist fuer diese Charaktere unwiderruflich unerreichbar.
**Evidenz**:
```gdscript
const ALL_CHARS: Array[StringName] = [
    &"klaus", &"roxy", &"unit_404", &"dr_fleisch",
    &"ingrid", &"kosta", &"sabine", &"carmen", &"jurgen", &"null",
]
```
**Fix-Anweisung**:
1. 1. Array ALL_CHARS um &"maxim", &"robert", &"albune" erweitern. 2. Sicherstellen, dass zukuenftige Charaktere automatisch erfasst werden (z.B. via Reflection oder zentrale Charakter-Registry).
**Risiko des Fixes**: minimal — reines Array-Update, kein Seiteneffekt
**PMTool-Task-ID**: e32b7fa4-a01d-4c0d-acfb-b93d95902828

#### [LOG-02] XP-Gem-Drops steigen mit Schwierigkeit statt zu sinken  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/enemies/enemy_base.gd:344`
**Beschreibung**: _spawn_gems multipliziert die Gem-Anzahl mit _difficulty_mult. Hoehere Schwierigkeit = mehr XP-Gems. Semantisch falsch: schwerere Gegner sollten nicht mehr Belohnung droppen.
**Evidenz**:
```gdscript
func _spawn_gems(scene: PackedScene, size: XPGem.GemSize, count: int) -> void:
    count = maxi(1, roundi(count * _difficulty_mult))
```
**Fix-Anweisung**:
1. 1. Entweder _difficulty_mult aus der Gem-Berechnung entfernen, oder 2. mit einem Faktor < 1 multiplizieren (z.B. 1.0/_difficulty_mult), oder 3. count unabhaengig von Schwierigkeit halten.
**Risiko des Fixes**: gering — Balance-Anpassung, aber kein Crash-Risiko
**PMTool-Task-ID**: f6df3e55-8722-4004-8abf-45e1b80d4b24

#### [LOG-03] Event-Raum: inkonsistente HP-Clamping-Grenzen Quiz vs Angebot  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/rooms/event_room_controller.gd:628`
**Beschreibung**: Quiz-Heilung clamped hp_fraction_on_exit auf [0.0, 1.0], Angebot auf [0.05, 1.0]. Durch Quiz kann HP theoretisch auf 0% fallen; durch Angebot nicht. Gleiche Mechanik, unterschiedliche Invarianten.
**Evidenz**:
```gdscript
// Angebot:
RunManager.hp_fraction_on_exit = clampf(
    RunManager.hp_fraction_on_exit + float(fx["amount"]), 0.05, 1.0
)
// Quiz:
RunManager.hp_fraction_on_exit = clampf(
    RunManager.hp_fraction_on_exit + fraction, 0.0, 1.0
)
```
**Fix-Anweisung**:
1. 1. Einheitlichen Mindestwert festlegen (empfohlen: 0.05). 2. Beide Methoden auf denselben clampf-Bereich anpassen.
**Risiko des Fixes**: minimal — konsistentes Verhalten
**PMTool-Task-ID**: 2ea76e17-4ecb-42aa-9f23-6dd5924e5d45

#### [LOG-04] unlock_all() schaltet Biom 9 nicht frei (nur bis 8)  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/meta_progression.gd:999`
**Beschreibung**: Es gibt 10 Biome (0-9), aber unlock_all() setzt max_unlocked_biome = 8. Biom 9 ('Die Cloud') bleibt im Unlock-All-Modus gesperrt.
**Evidenz**:
```gdscript
func unlock_all() -> void:
    ...
    max_unlocked_biome = 8
    meat_coins = maxi(meat_coins, 9999)
```
**Fix-Anweisung**:
1. max_unlocked_biome = 8 auf max_unlocked_biome = 9 aendern (oder dynamisch aus Biom-Array-Size berechnen).
**Risiko des Fixes**: minimal
**PMTool-Task-ID**: f72593b7-a898-4bef-8274-efb7652be342

#### [LOG-05] Unit-404 bekommt falsche Starter-Waffe (toaster_arm statt mikrowelle)  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/character_data.gd:99`
**Beschreibung**: create_unit_404() setzt starting_weapon_id = 'toaster_arm', aber die zentrale _STARTER_WEAPONS-Map in MetaProgression ordnet Unit-404 die 'mikrowelle' zu. Semantischer Mismatch.
**Evidenz**:
```gdscript
// character_data.gd:99
data.starting_weapon_id = "toaster_arm"
// meta_progression.gd:340
&"unit_404": &"mikrowelle",
```
**Fix-Anweisung**:
1. In character_data.gd Zeile 99 starting_weapon_id auf 'mikrowelle' aendern.
**Risiko des Fixes**: minimal — nur Daten-Korrektur
**PMTool-Task-ID**: 9499be3b-6eee-40a5-97ce-c587d1c070a9

#### [LOG-06] Weapon-Choice akzeptiert Nicht-WeaponData-Eintraege  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/ui/upgrade_selection_controller.gd:619`
**Beschreibung**: In _on_weapons_offered wird ein Element w, das kein WeaponData ist, trotzdem zu _weapon_choices hinzugefuegt. Die nachfolgende Pruefung 'if w is WeaponData' schuetzt nur den owned-Check, nicht das Append.
**Evidenz**:
```gdscript
for w in weapons:
    if w is WeaponData:
        var wd := w as WeaponData
        if wd.weapon_id in owned:
            continue
    _weapon_choices.append(w)
```
**Fix-Anweisung**:
1. Das Append in den 'if w is WeaponData'-Block verschieben, sodass Nicht-WeaponData-Eintraege komplett uebersprungen werden.
**Risiko des Fixes**: gering — Filter-Verhalten aendert sich, aber korrekter
**PMTool-Task-ID**: acc396b4-28d0-4b40-a121-cc3495c61fc4

#### [LOG-07] Event-Room-Achievement prueft nicht den aktuellen Run  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/achievement_tracker.gd:301`
**Beschreibung**: _check_event_rooms prueft nur MetaProgression.event_rooms_completed, ignoriert aber RunManager.event_rooms_this_run. _on_event_room_complete prueft dagegen beides. Das fuehrt dazu, dass 'buero_diplomat' erst nach Run-End freigeschaltet wird, nicht sofort im Event-Raum.
**Evidenz**:
```gdscript
func _check_event_rooms() -> void:
    if MetaProgression.event_rooms_completed >= 10:
        unlock(&"buero_diplomat")

func _on_event_room_complete() -> void:
    var combined := MetaProgression.event_rooms_completed + (RunManager.event_rooms_this_run if RunManager else 0)
    if combined >= 10:
        unlock(&"buero_diplomat")
```
**Fix-Anweisung**:
1. _check_event_rooms sollte denselben kombinierten Wert pruefen wie _on_event_room_complete, oder _on_event_room_complete sollte das einzige Unlock-Gate sein und _check_event_rooms entfallen/vereinheitlicht werden.
**Risiko des Fixes**: minimal — nur Konsistenz
**PMTool-Task-ID**: 331d670b-bc3b-45e5-9295-54f982459281

#### [LOG-08] XP-Multiplikator steigt mit Schwierigkeit (mehr XP bei Hard)  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/rooms/wave_arena_main.gd:110`
**Beschreibung**: EventBus.xp_multiplier_changed.emit(arena_scale * diff_mult). Da diff_mult bei hoeherer Schwierigkeit > 1 ist, bekommt der Spieler prozentual mehr XP. Semantisch falsch: schwerere Modi sollten nicht mehr XP geben.
**Evidenz**:
```gdscript
RunManager.enemy_hp_multiplier = arena_scale * diff_mult * 1.2 * RunManager.BALANCE_ENEMY_THREAT_MULT
RunManager.enemy_damage_multiplier = diff_mult
EventBus.xp_multiplier_changed.emit(arena_scale * diff_mult)
```
**Fix-Anweisung**:
1. XP-Multiplikator von diff_mult entkoppeln. Entweder fixen arena_scale verwenden, oder einen separaten XP-Faktor definieren, der mit Schwierigkeit sinkt statt steigt.
**Risiko des Fixes**: Balance-relevant — muss gegen GDD abgeglichen werden
**PMTool-Task-ID**: ec661ea2-a814-43ff-be8d-a657dd3828b7

#### [LOG-09] Dual-Tag Unique geht bei Arena-Transition verloren  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/upgrades/upgrade_manager.gd:590`
**Beschreibung**: _check_dual_tag_synergies queued ein Unique in _unique_queue. Bei Arena-Transition wird nur applied_upgrade_ids persistiert, nicht _unique_queue. Der Spieler verliert das freigeschaltete Unique, wenn er die Arena wechselt, bevor die Auswahl erscheint.
**Evidenz**:
```gdscript
func _check_dual_tag_synergies() -> void:
    if flesh >= 3 and chrome >= 3:
        _queue_unique_by_id(&"cyber_organik")
    ...
```
**Fix-Anweisung**:
1. 1. _unique_queue in RunManager speichern und bei restore_upgrades wiederherstellen, oder 2. _unique_offered fuer fehlende Uniques zuruecksetzen, wenn sie nicht gesammelt wurden, oder 3. Dual-Tag-Synergien nach Restore neu evaluieren.
**Risiko des Fixes**: moderat — Persistenz-Schema aendert sich
**PMTool-Task-ID**: 0ae305ec-5653-47dd-9b82-aeed2b1bb41a

#### [LOG-10] last_death_source wird bei jedem Treffer ueberschrieben  ·  severity: low  ·  aufwand: S
**Datei**: `scripts/core/run_manager.gd:226`
**Beschreibung**: _on_player_damaged aktualisiert last_death_source bei JEDEM Treffer, nicht nur beim Tod. Der Name impliziert Todesursache, aber der Wert wird ueberschrieben, solange der Spieler lebt. Im Death-Screen wird die letzte Trefferquelle angezeigt, nicht notwendigerweise die toedliche.
**Evidenz**:
```gdscript
func _on_player_damaged(_amount: float, source: Node) -> void:
    ...
    var name_prop = source.get("enemy_data")
    if name_prop and name_prop.get("display_name") != "":
        last_death_source = str(name_prop.get("display_name"))
```
**Fix-Anweisung**:
1. 1. Umbenennen in last_damage_source, oder 2. Nur setzen, wenn der Schaden toedlich ist (erfordert Integration mit HealthComponent/Tod-Logik).
**Risiko des Fixes**: gering — nur Naming/Verhalten
**PMTool-Task-ID**: cf04a5dc-9a47-41a5-a44c-9dd4a7ea35f9

### Performance (15)

#### [PERF-04] MMC_neon_glow.gdshader: 96 Texture-Lookups pro Fragment  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/shaders/MMC_neon_glow.gdshader:36`
**Beschreibung**: Der Neon-Glow-Shader führt pro Fragment 4 Ringe × glow_samples (Default 24) = 96 Texture-Lookups durch. Er wird auf mehrere HUD-Labels (Boss-Name, Level-Num) angewendet. Bei hohen Auflösungen entsteht ein massiver Fill-Rate-Overhead.
**Evidenz**:
```gdscript
for (int i = 0; i < samples; i++) {
    float ang = float(i) / float(samples) * 6.2831853;
    vec2 offset = vec2(cos(ang), sin(ang)) * glow_size * px;
    a += texture(TEXTURE, UV + offset * 0.4).a * 0.40;
    a += texture(TEXTURE, UV + offset * 0.8).a * 0.30;
    a += texture(TEXTURE, UV + offset * 1.2).a * 0.20;
    a += texture(TEXTURE, UV + offset * 1.6).a * 0.10;
    total += 1.0;
}
```
**Fix-Anweisung**:
1. 1. Glow-Samples auf 8-12 reduzieren (visuell kaum merklich). 2. Stattdessen Godots eingebauten Glow/Bloom über WorldEnvironment nutzen (HDR 2D). 3. Shader auf ein einziges BackBuffer-Texture-Lookup umstellen statt pro-Label.
**Risiko des Fixes**: Gering; visueller Unterschied bei Samples-Reduktion minimal.
**PMTool-Task-ID**: 09b1ff0f-d649-47f1-b323-c47e09842035

#### [PERF-01] MMCHud DirectionIndicators: queue_redraw() jeden Frame  ·  severity: critical  ·  aufwand: M
**Datei**: `meat-machine-cycle/hud/MMCHud.gd:557`
**Beschreibung**: _DirectionIndicators._process ruft queue_redraw() in jedem Frame sobald Enemies existieren. _draw iteriert daraufhin über alle Enemies, berechnet Distanzen, sortiert sie und zeichnet bis zu 6 Pfeile neu. Das verbraucht massiv CPU-Zeit pro Frame, besonders bei hoher Enemy-Dichte.
**Evidenz**:
```gdscript
func _process(_delta: float) -> void:
    if not EnemyQueryCache.get_enemies().is_empty():
        queue_redraw()
func _draw() -> void:
    ...
    var enemies := EnemyQueryCache.get_enemies()
    var scored: Array = []
    for e in enemies:
        ...
        scored.append({"node": n, "dist": dist})
    scored.sort_custom(func(a, b): return a["dist"] < b["dist"])
```
**Fix-Anweisung**:
1. 1. Redraw nur auslösen, wenn sich die Kamera/Player-Position signifikant geändert hat (> 32 px). 2. Enemy-Query und Sortierung cachen (z.B. alle 0.1s in einem Timer), nicht in _draw. 3. Zeichnung in _draw auf den gecachten Array beschränken.
**Risiko des Fixes**: Gering; visuelles Verhalten bleibt identisch, nur Update-Rate reduziert.
**PMTool-Task-ID**: ad7ca8e6-9de3-4b09-b3cc-56d58ab255e5

#### [PERF-02] CharacterController: z_index-Update bei jeder Transform  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/characters/character_controller.gd:71`
**Beschreibung**: _notification reagiert auf NOTIFICATION_TRANSFORM_CHANGED und setzt z_index in jedem Frame neu, auch wenn sich global_position.y nur minimal geändert hat. Das erzeugt unnötigen Rendering-Overhead durch ständige z_index-Invalidierung.
**Evidenz**:
```gdscript
func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSFORM_CHANGED:
        z_index = clampi(int(global_position.y * 0.25), -4095, 4096)
```
**Fix-Anweisung**:
1. 1. Vorherigen y-Wert cachen. 2. z_index nur neu setzen, wenn sich der gerundete Wert geändert hat (z.B. delta > 4 px). 3. Alternativ z_index-Berechnung in _physics_process verschieben und nur bei signifikanter Bewegung aktualisieren.
**Risiko des Fixes**: Minimal; Y-Sort-Genauigkeit bleibt erhalten.
**PMTool-Task-ID**: 5b5e64cd-dfc2-4983-914c-eedff6bb6001

#### [PERF-05] MMC_CRT_overlay.gdshader: 3× SCREEN_TEXTURE pro Pixel  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/shaders/MMC_CRT_overlay.gdshader:40`
**Beschreibung**: Der Full-Screen-CRT-Shader sampelt SCREEN_TEXTURE dreimal pro Pixel (RGB-Split) und führt zusätzlich animierte Sinus-Berechnungen durch. Bei jedem Frame wird der gesamte Bildschirm dreifach gelesen, was die Bandbreite und Fill-Rate stark belastet.
**Evidenz**:
```gdscript
float r = texture(SCREEN_TEXTURE, uv - ndir * chromatic_offset * dist).r;
float g = texture(SCREEN_TEXTURE, uv).g;
float b = texture(SCREEN_TEXTURE, uv + ndir * chromatic_offset * dist).b;
```
**Fix-Anweisung**:
1. 1. Chromatic-Offset-Feature optional machen und bei reduced_motion deaktivieren. 2. Auf einen einzigen SCREEN_TEXTURE-Lookup reduzieren und RGB-Split in Post-Processing-Composite verschieben. 3. Auf niedrigeren Auflösungen (Halb-Resolution) rendern und hochskalieren.
**Risiko des Fixes**: Mittel; visuelles Erscheinungsbild könnte bei Reduktion leicht anders wirken.
**PMTool-Task-ID**: 92c804fc-2b45-4ee3-aad2-47d994ba757a

#### [PERF-03] InfiniteFloor: draw_set_transform_matrix pro Tile  ·  severity: high  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/rooms/infinite_floor.gd:207`
**Beschreibung**: In _draw_single_enhanced_tile wird für jedes einzelne Tile draw_set_transform_matrix aufgerufen und anschließend auf Identity zurückgesetzt. Bei isometrischem Modus mit Hunderten von sichtbaren Tiles sind das tausende Canvas-State-Changes pro Frame, die Godots Renderer blockieren.
**Evidenz**:
```gdscript
var tile_transform := Transform2D(
    _isometric_transform.x,
    _isometric_transform.y,
    _isometric_transform * Vector2(wx, wy)
)
draw_set_transform_matrix(tile_transform)
draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(s, s)), false)
draw_set_transform_matrix(Transform2D.IDENTITY)
```
**Fix-Anweisung**:
1. 1. Tiles in Batches grupppieren, die die gleiche Transform-Matrix nutzen. 2. MultiMesh2D oder TileMapLayer für isometrisches Rendering verwenden statt _draw. 3. Alternativ: draw_set_transform_matrix nur einmal vor einem Batch setzen und am Ende zurücksetzen.
**Risiko des Fixes**: Mittel; visuelles Erscheinungsbild muss bei Umstieg auf TileMapLayer geprüft werden.
**PMTool-Task-ID**: 322a042f-adef-400f-b4d3-c87cc8c818dd

#### [PERF-11] ArenaRoomDecorator: Nested Loops + Occupancy-Grid  ·  severity: high  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/rooms/arena_room_decorator.gd:384`
**Beschreibung**: _spawn_decorations_around_player nutzt drei geschachtelte Loops (x, y, sub) über alle Tiles im Spawn-Radius. Für jeden Slot wird ein Occupancy-Check mit zwei weiteren nested loops über Cell-Bereichen ausgeführt. Das ergibt O(tiles² × cells²) Komplexität pro Update-Intervall.
**Evidenz**:
```gdscript
for x in range(-tiles_per_radius, tiles_per_radius + 1):
    for y in range(-tiles_per_radius, tiles_per_radius + 1):
        for sub in range(SLOTS_PER_TILE):
            ...
            if not _try_claim_cells(slot_key, spawn_pos, half_w, half_h):
                continue
```
**Fix-Anweisung**:
1. 1. Spawn-Bereich in einem Spatial-Hash organisieren. 2. _try_claim_cells durch einfache Dictionary-Lookups ersetzen (z.B. gerundete Position als Key). 3. Tile-Iteration auf sichtbare Tiles reduzieren (nur Kamera-Viewport + Margin).
**Risiko des Fixes**: Mittel; Spawn-Logik ist komplex, Regressionstests notwendig.
**PMTool-Task-ID**: 480bcafd-fcc3-475d-8465-715c43fd2eaa

#### [PERF-09] StatusEffectComponent: modulate setzen jeden Frame  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/components/status_effect_component.gd:197`
**Beschreibung**: _update_tint wird in jedem Frame aufgerufen und setzt _enemy.sprite.modulate neu, auch wenn sich der berechnete Farbwert nicht geändert hat. Das invalidiert den Canvas-Renderer-Cache des Sprites unnötig.
**Evidenz**:
```gdscript
func _update_tint() -> void:
    if not _enemy or not _enemy.sprite:
        return
    for stype: int in TINT_PRIORITY:
        if stype in _active:
            var color: Color = TINT_COLORS[stype]
            var freq: float  = TINT_FREQ[stype]
            var t: float = absf(sin(_tint_elapsed * freq)) if freq > 0.0 else 1.0
            _enemy.sprite.modulate = Color.WHITE.lerp(color, lerpf(0.4, 0.85, t))
            return
```
**Fix-Anweisung**:
1. 1. Letzten gesetzten modulate-Wert cachen. 2. Nur setzen, wenn sich der Wert um > 0.01 ändert. 3. Alternativ: Tween-basierte Modulation statt per-frame _process.
**Risiko des Fixes**: Minimal; visuelles Erscheinungsbild bleibt identisch.
**PMTool-Task-ID**: a26ca55d-fb6e-423a-b52e-ad19fa86afa0

#### [PERF-10] Projectile: Array-Filter + Lineare Suche pro Treffer  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/weapons/projectile.gd:160`
**Beschreibung**: Bei jedem area_entered wird _hit_entities.filter() aufgerufen, was ein neues Array allokiert. Anschließend wird eine lineare Suche über _hit_entities durchgeführt. Bei Pierce-Waffen mit vielen Treffern entsteht quadratischer Aufwand und erhöhter GC-Druck.
**Evidenz**:
```gdscript
_hit_entities = _hit_entities.filter(func(e): return is_instance_valid(e))
for entity in _hit_entities:
    if entity == area:
        return
_hit_entities.append(area)
```
**Fix-Anweisung**:
1. 1. is_instance_valid-Filter durch einen WeakRef-Array ersetzen oder regelmäßig in _physics_process aufräumen. 2. Statt linearer Suche ein Dictionary (RID→bool) als Hit-Set verwenden für O(1)-Lookup. 3. filter()-Aufruf nur alle N Frames oder bei Größenänderung ausführen.
**Risiko des Fixes**: Gering; Data-Struktur-Änderung lokalisiert in projectile.gd.
**PMTool-Task-ID**: e3fa8051-eee4-4007-9237-c552646120e4

#### [PERF-06] Projectile._spawn_splits: O(n×k) + Deferred-Lambdas  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/weapons/projectile.gd:197`
**Beschreibung**: Bei Split-Treffern wird für jeden Kandidaten-Enemy die Distanz berechnet und in einer O(n×k)-Schleife die nächsten k ausgewählt. Anschließend werden pro Split-Projektil anonyme Callable-Lambdas erzeugt und per call_deferred aufgerufen, was GC-Druck erzeugt.
**Evidenz**:
```gdscript
for _i: int in range(n):
    var nearest: Node2D = null
    var nearest_dist_sq: float = INF
    for c: Node in candidates:
        ...
        var d := global_position.distance_squared_to((c as Node2D).global_position)
(func() -> void:
    if not is_instance_valid(sp):
        return
    ...
).call_deferred()
```
**Fix-Anweisung**:
1. 1. EnemyQueryCache nach Entfernung vorfiltern (z.B. nur innerhalb 400 px). 2. K-Nearest durch einen einzigen Array-Sort ersetzen (O(n log n) statt O(n×k)). 3. call_deferred-Lambda durch eine statische Methode oder Node-Pool ersetzen.
**Risiko des Fixes**: Gering; Logik bleibt identisch, nur effizienter.
**PMTool-Task-ID**: f46d27a9-e093-4c51-9f12-47802111582b

#### [PERF-08] ServerCloudBossP1: _process spam + 16 Projektile/Stream  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/enemies/server_cloud_boss_p1.gd:38`
**Beschreibung**: Der Boss nutzt _process (nicht _physics_process) für 5 Timer-Variablen. Alle 3.5s spawnt _fire_data_stream 16 neue Projektil-Instanzen und fügt sie der Scene hinzu. Das erzeugt massiven Instantiiierungs-Overhead und GC-Druck während des Bosskampfes.
**Evidenz**:
```gdscript
func _process(delta: float) -> void:
    _stream_timer += delta
    if _stream_timer >= 3.5:
        _stream_timer = 0.0
        _fire_data_stream()
func _fire_data_stream() -> void:
    var count := 16
    for i in count:
        var proj := _PROJ_SCENE.instantiate()
        get_tree().current_scene.add_child(proj)
```
**Fix-Anweisung**:
1. 1. Auf _physics_process umstellen für konsistente Timings. 2. Projektil-Pool einführen (Object-Pooling), um Instantiate/Queue-Free zu vermeiden. 3. Projektil-Spawning auf ein Batch-Limit pro Frame begrenzen (z.B. max 4 pro Frame).
**Risiko des Fixes**: Gering; Physics-Process ist für Boss-AI präziser als _process.
**PMTool-Task-ID**: 42eb964c-8964-47ef-a0b1-8ebb94b23b0f

#### [PERF-12] ServerCloudBossP3: await process_frame in Damage-Loop  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/enemies/server_cloud_boss_p3.gd:160`
**Beschreibung**: _do_void_beam_coroutine nutzt eine while-Schleife mit `await get_tree().process_frame` für 1.2 Sekunden. Das erzeugt ~72 Coroutine-Resumes bei 60 FPS. In jedem Frame wird Player-Distance, Dot-Produkt und Collision geprüft. Ähnliches Muster in P1 (_do_firewall_coroutine).
**Evidenz**:
```gdscript
while elapsed < ACTIVE_TIME:
    elapsed += get_process_delta_time()
    if is_instance_valid(target) and is_instance_valid(beam):
        var beam_dir := Vector2(cos(beam.global_rotation), sin(beam.global_rotation))
        var to_player := target.global_position - global_position
        var dot := beam_dir.dot(to_player.normalized())
        var dist := to_player.length()
        if dot > 0.97 and dist < LASER_LENGTH:
            _damage_player(35.0)
    await get_tree().process_frame
```
**Fix-Anweisung**:
1. 1. Statt await process_frame einen Timer mit DAMAGE_INTERVAL nutzen (z.B. 0.1s). 2. Damage-Prüfung in _physics_process verschieben und eine State-Variable setzen. 3. Beam-Rotation per Tween animieren; Damage-Berechnung entkoppeln.
**Risiko des Fixes**: Gering; Logik bleibt gleich, nur Architektur sauberer.
**PMTool-Task-ID**: 4d95fae7-1d35-4d4a-8201-fe26fd7416ef

#### [PERF-07] ArenaRoomDecorator: Doppel-Iteration bei Cleanup  ·  severity: medium  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/rooms/arena_room_decorator.gd:340`
**Beschreibung**: _cleanup_distant_decorations iteriert zweimal über komplette Dictionaries (active_decorations und _special_decorations) und berechnet für jeden Eintrag distance_to zum Player. Das skaliert linear mit der Dekorations-Anzahl und wird alle 0.5 Sekunden ausgeführt.
**Evidenz**:
```gdscript
var slots_to_remove: Array[Vector2i] = []
for slot_key in active_decorations.keys():
    var body: StaticBody2D = active_decorations[slot_key]
    if not is_instance_valid(body) or body.global_position.distance_to(player_pos) > cleanup_distance:
        slots_to_remove.append(slot_key)
for slot_key in slots_to_remove:
    _remove_decoration(slot_key)
```
**Fix-Anweisung**:
1. 1. Dekorationen in einem Spatial-Grid (Quadtree/Hash-Grid) organisieren, damit nur Nachbarn geprüft werden. 2. Cleanup nur für Zellen ausführen, die jenseits der cleanup_distance liegen. 3. is_instance_valid-Prüfung weglassen, wenn Dekorationen nur über diesen Code entfernt werden.
**Risiko des Fixes**: Mittel; Spatial-Grid muss korrekt mit Spawn/Despawn synchronisiert werden.
**PMTool-Task-ID**: c21d4930-d784-4914-8bde-a613029b5143

#### [PERF-13] MMCHud: randf_range in _process für Glitch  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/hud/MMCHud.gd:182`
**Beschreibung**: Der _process der HUD ruft in jedem Frame randf_range(-3, 3) auf, um den Boss-Namen zu verschieben, obwohl der Glitch-Effekt nur für 0.1s innerhalb eines 2.4s-Zyklus aktiv ist. Unnötiger RNG-Overhead.
**Evidenz**:
```gdscript
func _process(delta: float) -> void:
    if _glitch_enabled and _boss_hp > 0.0 and not (SettingsManager and SettingsManager.get_reduced_motion()):
        _glitch_t += delta
        var phase := fmod(_glitch_t, 2.4)
        boss_name.position.x = randf_range(-3, 3) if phase < 0.1 else 0.0
```
**Fix-Anweisung**:
1. 1. randf_range nur aufrufen, wenn phase < 0.1. 2. Wenn phase >= 0.1 und position.x != 0.0, erst dann auf 0.0 setzen. 3. Oder: Glitch-Phase in einem dedizierten Timer/Coroutine steuern statt in _process.
**Risiko des Fixes**: Minimal; reine Guard-Clause-Ergänzung.
**PMTool-Task-ID**: 2eba9be6-a1b9-4755-b337-62df587abcfc

#### [PERF-14] InfiniteFloor: Cache-Cleanup allokiert Key-Array  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/rooms/infinite_floor.gd:321`
**Beschreibung**: _cleanup_variant_cache ruft _variant_cache.keys().slice(0, max_cache_size / 4) auf, was bei großem Dictionary ein neues Array mit bis zu 250 Keys allokiert. Das passiert bei jedem Redraw wenn der Cache voll ist.
**Evidenz**:
```gdscript
func _cleanup_variant_cache() -> void:
    if _variant_cache.size() > max_cache_size:
        var keys_to_remove := _variant_cache.keys().slice(0, max_cache_size / 4)
        for key in keys_to_remove:
            _variant_cache.erase(key)
```
**Fix-Anweisung**:
1. 1. LRU-Cache durch eine Ring-Buffer-Struktur ersetzen. 2. Oder: Einen einfachen Zähler mitführen und beim Überschreiten gezielt ältere Einträge löschen, ohne keys()-Array zu erzeugen. 3. Cache-Größe dynamisch an Tile-Anzahl im Viewport koppeln.
**Risiko des Fixes**: Gering; Cache-Logik ist isoliert.
**PMTool-Task-ID**: 890c35f6-f136-43b2-9a99-0ba1dbbcae1d

#### [PERF-15] CharacterController: Label.new() pro Dodge-Effekt  ·  severity: low  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/characters/character_controller.gd:232`
**Beschreibung**: Bei jedem erfolgreichen Dodge wird ein neues Label mit mehreren Theme-Overrides erzeugt, zur Scene hinzugefügt und nach 0.6s wieder gelöscht. Das erzeugt Node-Allokation und GC-Druck bei hoher Dodge-Rate.
**Evidenz**:
```gdscript
func _spawn_dodge_text() -> void:
    var lbl := Label.new()
    lbl.text = "DODGE!"
    lbl.add_theme_font_size_override("font_size", 18)
    lbl.add_theme_color_override("font_color", Color(0.3, 0.8, 1.0))
    ...
    scene_root.add_child(lbl)
    var tw := lbl.create_tween()
```
**Fix-Anweisung**:
1. 1. Einen Object-Pool für Floating-Text-Labels einführen (z.B. 10 Labels vorbereiten). 2. Statt Label.new() einen gepoolten Node zurücksetzen und wiederverwenden. 3. Oder: Ein dediziertes Control nutzen, das Custom-Draw für Floating-Text übernimmt.
**Risiko des Fixes**: Gering; Text-Rendering-Verhalten bleibt identisch.
**PMTool-Task-ID**: 4fff2865-674e-49f4-9b48-04f899201529

### Stability (12)

#### [STAB-01] main.gd: EventBus-Signale bleiben bei Szenenwechsel verbunden  ·  severity: critical  ·  aufwand: S
**Datei**: `scripts/main.gd:157-162`
**Beschreibung**: In _ready() werden sechs EventBus-Signale verbunden (player_died, advance_room_requested, player_leveled_up, weapon_chosen, weapon_choice_recycled, npc_reroll_requested). Es gibt keinen _exit_tree()-Handler und keine Disconnect-Logik vor den drei change_scene_to_file()-Aufrufen. Bei erneutem Laden von main.tscn akkumulieren die Verbindungen und Callables werden mehrfach gefeuert.
**Evidenz**:
```gdscript
func _ready() -> void:
  ...
  EventBus.player_died.connect(_on_player_died)
  EventBus.advance_room_requested.connect(_advance_to_next_room)
  EventBus.player_leveled_up.connect(_on_player_leveled_up)
  EventBus.weapon_chosen.connect(_on_weapon_chosen)
  EventBus.weapon_choice_recycled.connect(_offer_upgrade_choice)
  EventBus.npc_reroll_requested.connect(_offer_upgrade_choice)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() hinzufügen und alle EventBus-Verbindungen mit is_connected()-Guard trennen. Alternativ vor jedem change_scene_to_file explizit disconnect aufrufen.
**Risiko des Fixes**: Minimal – reine Ergänzung bestehender Disconnect-Muster (vgl. run_manager.gd).
**PMTool-Task-ID**: 84d860d5-7751-4933-89cf-49e463bd3e03

#### [STAB-02] arena_main.gd: EventBus-Leak bei Tod und Victory  ·  severity: critical  ·  aufwand: S
**Datei**: `scripts/arena_main.gd:104-109`
**Beschreibung**: arena_main.gd verbindet in _ready() fünf EventBus-Signale (player_died, enemy_killed, advance_room_requested, player_leveled_up, weapon_chosen, weapon_choice_recycled). Die Datei hat keinen _exit_tree()-Callback. Die Szenenwechsel bei Tod (Zeile 614) und Victory (Zeile 664) hinterlassen dangling Connections, die bei Arena-Retry doppelt feuern.
**Evidenz**:
```gdscript
func _ready() -> void:
  ...
  EventBus.player_died.connect(_on_player_died)
  EventBus.enemy_killed.connect(_on_enemy_killed)
  EventBus.advance_room_requested.connect(_on_upgrade_chosen)
  EventBus.player_leveled_up.connect(_on_player_leveled_up)
  EventBus.weapon_chosen.connect(_on_weapon_chosen)
  EventBus.weapon_choice_recycled.connect(_offer_upgrade)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() implementieren, das alle in _ready() verbundenen EventBus-Signale sicher disconnected.
**Risiko des Fixes**: Minimal – etabliertes Pattern (siehe run_manager.gd _exit_tree).
**PMTool-Task-ID**: a86921f4-2b43-445e-b7de-d7934a3bc3b4

#### [STAB-03] wave_arena_main.gd: EventBus-Leak in Basis aller Wave-Arenen  ·  severity: critical  ·  aufwand: S
**Datei**: `scripts/rooms/wave_arena_main.gd:128-132`
**Beschreibung**: Die Basisklasse aller Wave-Arenen verbindet in _ready() vier EventBus-Signale ohne zugehörigen _exit_tree(). Alle abgeleiteten Arenen (CEO, Cloud, Server, Gym etc.) erben diesen Leak. Bei wiederholtem Biom-Wechsel oder Retry stapelt sich die Anzahl der aktiven Callbacks.
**Evidenz**:
```gdscript
func _ready() -> void:
  ...
  if EventBus:
    EventBus.player_died.connect(_on_player_died)
    EventBus.player_leveled_up.connect(_on_player_leveled_up)
    EventBus.weapon_chosen.connect(_on_weapon_chosen)
    EventBus.weapon_choice_recycled.connect(_offer_upgrade)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() in WaveArenaMain hinzufügen, das die vier EventBus-Signale disconnected. Subklassen übernehmen das automatisch.
**Risiko des Fixes**: Minimal – betrifft nur die Basisklasse.
**PMTool-Task-ID**: 17721044-086d-4a66-8790-14ca78e29af5

#### [STAB-04] UpgradeManager: 8 EventBus-Signale ohne Disconnect-Methode  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/upgrades/upgrade_manager.gd:43-59`
**Beschreibung**: setup() verbindet acht EventBus-Signale (upgrade_collected, enemy_killed, player_damaged, room_cleared, room_entered, damage_dealt, player_enemy_damage_context, run_ended). Es existiert keine cleanup()-Methode, die diese trennt. cleanup_effects() räumt nur _active_effects auf, nicht die Signal-Verbindungen. Bei Szenenwechsel bleiben UpgradeManager-Callables am Leben.
**Evidenz**:
```gdscript
func setup(...) -> void:
  ...
  EventBus.upgrade_collected.connect(_on_upgrade_collected)
  EventBus.enemy_killed.connect(_forward_enemy_killed_event)
  EventBus.player_damaged.connect(_forward_player_damaged_event)
  EventBus.room_cleared.connect(_forward_room_cleared_event)
  EventBus.room_entered.connect(_forward_room_entered_event)
  EventBus.damage_dealt.connect(_forward_player_hit_event)
  EventBus.player_enemy_damage_context.connect(_forward_enemy_damage_context)
  EventBus.run_ended.connect(_on_run_ended)
```
**Fix-Anweisung**:
1. cleanup()-Methode hinzufügen, die alle acht EventBus-Verbindungen mit is_connected()-Guard disconnected. Diese Methode muss vor change_scene_to_file in den Arena-Controllern aufgerufen werden.
**Risiko des Fixes**: Gering – erfordert Aufruf in Arena-Controllern, sonst bleibt das Leak bestehen.
**PMTool-Task-ID**: 2b74a781-7747-4faa-a295-31ad1960a872

#### [STAB-05] RoomManager: EventBus.enemy_killed leak pro Raum  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/rooms/room_manager.gd:13-15`
**Beschreibung**: RoomManager verbindet in _ready() EventBus.enemy_killed mit _on_enemy_killed. Jeder Raum-Wechsel erzeugt einen neuen RoomManager (als Child der neuen Szene). Da es keinen _exit_tree()-Handler gibt, bleiben die alten Verbindungen bestehen, bis der Node endgültig freigegeben wird. Bei langen Runs entsteht eine lineare Anhäufung toter Callbacks.
**Evidenz**:
```gdscript
func _ready() -> void:
  if EventBus:
    EventBus.enemy_killed.connect(_on_enemy_killed)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() hinzufügen, der EventBus.enemy_killed.disconnect(_on_enemy_killed) aufruft, sofern verbunden.
**Risiko des Fixes**: Minimal – isolierte Änderung in einer einzelnen Datei.
**PMTool-Task-ID**: a68b2e8a-637f-4b8b-8414-26a0669a33c7

#### [STAB-06] ServerCloudBoss: Line2D-Beams werden bei nicht-Tod-Removal zu Orphans  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/enemies/server_cloud_boss_p1.gd:258-269,scripts/enemies/server_cloud_boss_p3.gd:340-353`
**Beschreibung**: Beide Boss-Phasen speichern dynamisch erzeugte Line2D-Beam-Nodes in _active_beams. _cleanup_beams() wird nur in _on_died() aufgerufen. Wird der Boss durch Szenenwechsel, _clear_enemies() oder arena_reset entfernt (queue_free ohne vorherigen Tod), verbleiben die Beam-Nodes als orphan Nodes in der Szene. Bei mehrfachen Retries stapelt sich der Overhead.
**Evidenz**:
```gdscript
func _on_died() -> void:
  _cleanup_beams()
  ...
# Kein _exit_tree() oder NOTIFICATION_PREDELETE in beiden Dateien
```
**Fix-Anweisung**:
1. _exit_tree() in beiden Klassen hinzufügen, der _cleanup_beams() aufruft. Alternativ NOTIFICATION_PREDELETE abfangen.
**Risiko des Fixes**: Minimal – reine Aufräum-Logik, keine Verhaltensänderung.
**PMTool-Task-ID**: 1f9db266-bdd1-4544-841a-fa9250a2c31c

#### [STAB-07] event_room_controller: Timer und Button-Signale leak beim Exit  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/rooms/event_room_controller.gd:469-473`
**Beschreibung**: In _ready() wird ein interner Timer (_typewriter_timer) mit timeout.connect(_typewriter_tick) sowie weiter_button.pressed.connect(_on_weiter_pressed) verbunden. Es gibt keinen _exit_tree()-Handler, der diese Signale trennt oder den Timer stoppt. Bei change_scene_to_file (Zeile 685) bleiben die Verbindungen bestehen, bis das Objekt vom Garbage Collector freigegeben wird.
**Evidenz**:
```gdscript
_typewriter_timer = Timer.new()
_typewriter_timer.timeout.connect(_typewriter_tick)
add_child(_typewriter_timer)
weiter_button.pressed.connect(_on_weiter_pressed)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() hinzufügen: _typewriter_timer.stop(), dann disconnect des timeout-Signals und des pressed-Signals von weiter_button.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: f235921b-355a-4101-ab58-95a7a24b26b7

#### [STAB-09] CharacterController: health_component/hurtbox Signale nicht getrennt  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/characters/character_controller.gd:49-54,81-85`
**Beschreibung**: _ready() verbindet health_component.died, health_component.damage_taken und hurtbox.hit_received. _exit_tree() trennt nur EventBus.upgrade_collected. Wird der Player-Node durch ArenaBootstrap.apply_character_data() ausgetauscht (old.free()), bleiben die HealthComponent/Hurtbox-Signale bis zur endgültigen Freigabe verbunden. Bei schnellem Retry kann das zu Doppel-Feuer auf dem neuen Player führen.
**Evidenz**:
```gdscript
func _ready() -> void:
  ...
  health_component.died.connect(_on_died)
  health_component.damage_taken.connect(_on_damage_taken)
  hurtbox.hit_received.connect(_on_hit_received)

func _exit_tree() -> void:
  ...
  if EventBus and EventBus.upgrade_collected.is_connected(_on_upgrade_applied):
    EventBus.upgrade_collected.disconnect(_on_upgrade_applied)
```
**Fix-Anweisung**:
1. _exit_tree() erweitern: health_component.died.disconnect(_on_died) (mit is_connected-Guard), analog für damage_taken und hurtbox.hit_received.
**Risiko des Fixes**: Minimal – konsistent mit bestehendem Disconnect-Pattern in derselben Datei.
**PMTool-Task-ID**: 21af7ea8-68f6-4ed9-b42a-c628a9a8a48c

#### [STAB-10] EnemyBase: Signal-Verbindungen überleben mass queue_free  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/enemies/enemy_base.gd:74-81`
**Beschreibung**: EnemyBase verbindet in _ready() health_component.died, health_component.health_changed und hurtbox.hit_received. _clear_enemies() in main.gd und arena_main.gd ruft enemy.queue_free() für alle Gegner auf. Da EnemyBase keinen _exit_tree()-Handler hat, bleiben die Signale bestehen, bis Godot die Instanz freigibt. Bei Massen-Spawn/Despawn entsteht kurzzeitig eine große Menge lebender Signal-Verbindungen.
**Evidenz**:
```gdscript
func _ready() -> void:
  ...
  health_component.died.connect(_on_died)
  health_component.health_changed.connect(_on_health_changed)
  hurtbox.hit_received.connect(_on_hit_received)
# Kein _exit_tree() vorhanden
```
**Fix-Anweisung**:
1. _exit_tree() in EnemyBase hinzufügen, der health_component- und hurtbox-Signale mit is_connected()-Guard trennt.
**Risiko des Fixes**: Minimal – betrifft alle 50+ Enemy-Typen gleichzeitig (durch Vererbung).
**PMTool-Task-ID**: 997ffee8-3ac7-4d80-9604-bea4f9ef5d68

#### [STAB-11] ceo_arena_main.gd: _trigger_victory ohne _transitioning-Guard  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/rooms/ceo_arena_main.gd:271-287`
**Beschreibung**: ceo_arena_main.gd leitet von WaveArenaMain ab, überschreibt _trigger_victory() aber ohne das _transitioning-Flag, das arena_main.gd in _on_arena_complete() und _on_victory() verwendet. Falls mehrere Boss-Todes-Events kurz hintereinander eintreten (z.B. durch AoE-Schaden, der zwei Bosse gleichzeitig tötet), kann die Victory-Logik doppelt ausgeführt werden, was zu doppelten save_player_state()-Aufrufen und einem doppelten Szenenwechsel führt.
**Evidenz**:
```gdscript
func _trigger_victory() -> void:
  if MetaProgression and MetaProgression.max_unlocked_biome < 3:
    MetaProgression.max_unlocked_biome = 3
    MetaProgression.save_progression()
  ...
  await get_tree().create_timer(2.0).timeout
  get_tree().paused = false
  get_tree().change_scene_to_file('res://scenes/ui/victory_screen.tscn')
# Kein if _transitioning: return Guard
```
**Fix-Anweisung**:
1. _transitioning = true als erste Zeile in _trigger_victory() setzen und am Anfang auf if _transitioning: return prüfen. Alternativ das Flag in der Basisklasse WaveArenaMain einführen.
**Risiko des Fixes**: Gering – erfordert nur ein zusätzliches Guard-Flag.
**PMTool-Task-ID**: 56c080fa-a7e1-4b25-a0d3-bad115313b97

#### [STAB-12] discount_panzerung_effect: Timer-Callback outlives Effect-Node  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/upgrades/effects/discount_panzerung_effect.gd:29`
**Beschreibung**: Der Effekt erzeugt einen Timer mit player_node.get_tree().create_timer(RESTORE_DELAY).timeout.connect(_restore_armor). Wird das Upgrade bzw. die zugehörige Effekt-Instanz vor Ablauf des Timers freigegeben (z.B. durch Szenenwechsel oder Run-Ende), versucht Godot _restore_armor auf einem freed Node aufzurufen. Dies kann in Godot 4 zu einem Crash oder einer invalid instance-Fehlermeldung führen.
**Evidenz**:
```gdscript
player_node.get_tree().create_timer(RESTORE_DELAY).timeout.connect(_restore_armor)
```
**Fix-Anweisung**:
1. Timer-Referenz in einer Member-Variable speichern und in cleanup() bzw. _exit_tree() prüfen: if _restore_timer and _restore_timer.timeout.is_connected(_restore_armor): disconnect. Alternativ is_instance_valid(self) am Anfang von _restore_armor prüfen.
**Risiko des Fixes**: Gering – betrifft nur einen spezifischen Upgrade-Effekt.
**PMTool-Task-ID**: 5065e589-e354-41e1-a27b-3a50244ef7da

#### [STAB-08] MetaProgression: call_deferred nach Thread-Ende ohne Lebenszeit-Check  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/core/meta_progression.gd:729-757`
**Beschreibung**: _save_progression_threaded() ruft am Ende call_deferred('_upload_to_cloud') auf. Wird die Szene gewechselt oder MetaProgression vor dem deferred-Aufruf entladen, versucht Godot eine Methode auf einem nicht-mehr-existenten Node aufzurufen. Zwar flusht _exit_tree() den Thread, aber der deferred Call kann außerhalb des Thread-Kontexts überleben.
**Evidenz**:
```gdscript
func _save_progression_threaded(cfg: ConfigFile) -> void:
  ...
  call_deferred('_upload_to_cloud')

func _exit_tree() -> void:
  _flush_save_thread()
```
**Fix-Anweisung**:
1. call_deferred durch ein Meta-Flag ersetzen (z.B. _pending_cloud_upload = true) und in _process() oder einem Timer prüfen, ob der Node noch is_inside_tree() ist, bevor _upload_to_cloud aufgerufen wird.
**Risiko des Fixes**: Gering – betrifft nur den Cloud-Upload-Pfad.
**PMTool-Task-ID**: 8b728abd-fb7b-4ab0-addc-2cf91317dd83

### Speed (12)

#### [SPD-02] Komplexe Options-Szene als Autoload instanziiert  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/project.godot:30`
**Beschreibung**: MMCOptions.tscn ist eine vollständige CanvasLayer-Szene mit CRT-Shader, Theme, Fonts und 200+ UI-Nodes. Als Autoload wird sie beim Start geladen, auch wenn der Spieler sie nie öffnet.
**Evidenz**:
```gdscript
OptionsMenu="*res://options/MMCOptions.tscn"

[sub_resource type="ShaderMaterial" id="mat_scan"]
shader = ExtResource("3_crt")
[node name="MMCOptions" type="CanvasLayer"]
layer = 20
```
**Fix-Anweisung**:
1. 1. OptionsMenu aus [autoload] entfernen. 2. Bei Bedarf per load("res://options/MMCOptions.tscn").instantiate() erstellen. 3. SettingsManager bleibt Autoload und persistiert alle Werte.
**Risiko des Fixes**: Gering – SettingsManager ist bereits separater Autoload.
**PMTool-Task-ID**: b5584e37-de08-4c44-a29c-57fbc1797249

#### [SPD-07] 1374 von 1571 Texturen nutzen Lossless-Kompression  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/assets/characters/dr_fleisch/dr_fleisch_spritesheet5x5.png.import:18`
**Beschreibung**: 1374 .import-Dateien (87%) verwenden compress/mode=0 (Lossless/Vram-uncompressed). Das vergrößert die .ctex-Dateien massiv und damit den Export-PCK um mehrere hundert MB.
**Evidenz**:
```gdscript
[params]
compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
mipmaps/generate=false
process/size_limit=0
```
**Fix-Anweisung**:
1. 1. Godot-Import-Einstellung global auf Basis Universal (compress/mode=3) oder VRAM Compressed (compress/mode=2) setzen. 2. Bestehende .import-Dateien per Script massen-aktualisieren. 3. .godot/imported/ leeren und neu importieren lassen.
**Risiko des Fixes**: Gering – Visueller Qualitätsverlust bei Pixel-Art muss geprüft werden; Backup empfohlen.
**PMTool-Task-ID**: 979ca4f4-52ce-4694-aae4-9be47a296715

#### [SPD-01] 19 Autoloads blockieren sequentiellen Startup  ·  severity: critical  ·  aufwand: M
**Datei**: `meat-machine-cycle/project.godot:19`
**Beschreibung**: 19 Autoloads werden bei jedem Start instanziiert. Optional-Systeme (SteamManager, Telemetry, Achievements, GamepadManager, SfxConnector) blockieren _ready()-Ketten, obwohl sie nicht sofort benötigt werden.
**Evidenz**:
```gdscript
[autoload]
EventBus="*res://scripts/core/event_bus.gd"
SettingsManager="*res://scripts/core/settings_manager.gd"
Loc="*res://scripts/core/loc.gd"
GameManager="*res://scripts/core/game_manager.gd"
RunManager="*res://scripts/core/run_manager.gd"
MetaProgression="*res://scripts/core/meta_progression.gd"
SFX="*res://scripts/core/sfx_manager.gd"
SfxConnector="*res://scripts/core/sfx_connector.gd"
MusicManager="*res://scripts/core/music_manager.gd"
OptionsMenu="*res://options/MMCOptions.tscn"
UITheme="*res://scripts/core/ui_theme.gd"
ScreenShakeSystem="*res://scripts/systems/screen_shake.gd"
GamepadManager="*res://scripts/core/gamepad_manager.gd"
Achievements="*res://scripts/core/achievement_tracker.gd"
SteamManager="*res://scripts/core/steam_manager.gd"
Telemetry="*res://scripts/core/telemetry.gd"
EnemyQueryCache="*res://scripts/core/enemy_query_cache.gd"
DecorationQueryCache="*res://scripts/core/decoration_query_cache.gd"
MMCFxOverlay="*res://hud/mmc_fx_overlay.gd"
```
**Fix-Anweisung**:
1. 1. Nur essenzielle Autoloads behalten (EventBus, SettingsManager, GameManager). 2. Optionale Systeme (SteamManager, Telemetry, Achievements, GamepadManager, SfxConnector) in Lazy-Singletons mit call_deferred() umwandeln. 3. EnemyQueryCache/DecorationQueryCache als lokale Methoden in ArenaMain verschieben.
**Risiko des Fixes**: Mittel – Autoload-Abhängigkeiten müssen in allen GDScripts geprüft werden.
**PMTool-Task-ID**: 7be961da-8cbe-4245-a5bb-f76c58bc295d

#### [SPD-03] ArenaBootstrap preloaded 43 Waffen + 13 Charaktere  ·  severity: critical  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/core/arena_bootstrap.gd:10`
**Beschreibung**: ALL_WEAPON_DATA und ALL_CHARACTER_DATA nutzen 56 preload()-Aufrufe. Alle WeaponData- und CharacterData-Ressourcen werden beim ersten Parsen des Scripts in den Speicher geladen, nicht erst beim Zugriff.
**Evidenz**:
```gdscript
static var ALL_WEAPON_DATA: Array = [
    preload("res://resources/weapons/staubsauger_data.tres"),
    preload("res://resources/weapons/toaster_arm_data.tres"),
    ... 43 Einträge
]
static var ALL_CHARACTER_DATA: Array[CharacterData] = [
    preload("res://resources/characters/klaus_data.tres"),
    preload("res://resources/characters/roxy_data.tres"),
    ... 13 Einträge
]
```
**Fix-Anweisung**:
1. 1. static var auf null initialisieren. 2. Getter-Funktion get_all_weapon_data() mit Lazy-Loading erstellen. 3. Bei Bedarf über get_all_weapon_data() statt direktem Array-Zugriff laden.
**Risiko des Fixes**: Gering – Alle Zugriffe auf ALL_WEAPON_DATA müssen auf Getter umgestellt werden.
**PMTool-Task-ID**: 36804e65-badb-4117-8160-e31c60f5b837

#### [SPD-04] main.gd preloaded 24 Enemy-Szenen sofort  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/main.gd:14`
**Beschreibung**: ENEMY_SCENES Dictionary preloaded 24 PackedScene-Ressourcen aus 6 Biomen. Ein typischer Run nutzt nur 3-5 Enemy-Typen, aber alle werden beim Start in den Speicher geladen.
**Evidenz**:
```gdscript
const ENEMY_SCENES: Dictionary = {
    "cubicle_drone":   preload("res://scenes/enemies/01_office/cubicle_drone.tscn"),
    "spam_bot":        preload("res://scenes/enemies/01_office/spam_bot.tscn"),
    "patch_tuesday":   preload("res://scenes/enemies/01_office/patch_tuesday.tscn"),
    ... 21 weitere Einträge
}
```
**Fix-Anweisung**:
1. 1. Dictionary mit String-Pfaden statt PackedScene füllen. 2. Getter get_enemy_scene(key: String) mit load(path) implementieren. 3. Optional pro Biome partitionieren.
**Risiko des Fixes**: Gering – Alle ENEMY_SCENES-Zugriffe müssen auf Getter umgestellt werden.
**PMTool-Task-ID**: 9bf1c611-0f4c-4cb4-9be8-2d261cac442b

#### [SPD-05] arena_main.gd dupliziert Enemy-Preloads  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/arena_main.gd:7`
**Beschreibung**: arena_main.gd enthält ein eigenes ENEMY_SCENES Dictionary mit 18+ preload()-Aufrufen, die sich mit main.gd überschneiden. Doppelter Speicherverbrauch und Startup-Blockade.
**Evidenz**:
```gdscript
const ENEMY_SCENES: Dictionary = {
    "cubicle_drone": preload("res://scenes/enemies/01_office/cubicle_drone.tscn"),
    "spam_bot": preload("res://scenes/enemies/01_office/spam_bot.tscn"),
    ... 16 weitere Einträge
}
```
**Fix-Anweisung**:
1. 1. Gemeinsames Enemy-Registry in ArenaBootstrap oder dediziertem EnemyManager auslagern. 2. Lazy-Loading über String-Pfade. 3. main.gd und arena_main.gd auf das Registry umleiten.
**Risiko des Fixes**: Mittel – Beide Dateien müssen synchron auf das neue Registry umgestellt werden.
**PMTool-Task-ID**: 601ba380-d41d-419a-b229-354bfe9e561c

#### [SPD-06] MusicManager lädt 25 MP3-Tracks synchron in RAM  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/core/music_manager.gd:64`
**Beschreibung**: use_global_fallback() lädt 21 Arena- und 4 Boss-MP3s via load() beim ersten Aufruf. Die Dateien summieren sich auf ca. 80-100MB Audio-Daten, die sofort in den Speicher geladen werden.
**Evidenz**:
```gdscript
func use_global_fallback() -> void:
    if arena_tracks.is_empty():
        arena_tracks = _load_streams_from_paths(_GLOBAL_ARENA_PATHS)
    if boss_tracks.is_empty():
        boss_tracks = _load_streams_from_paths(_GLOBAL_BOSS_PATHS)
```
**Fix-Anweisung**:
1. 1. AudioStreamMP3.load_from_file(path) statt load(path) verwenden (Streaming). 2. Oder Lazy-Playlist: Nur aktuellen Track laden, Rest als String-Array verwalten. 3. _global_streams_cache entfernen.
**Risiko des Fixes**: Mittel – Crossfade-Logik muss auf Streaming angepasst werden.
**PMTool-Task-ID**: f211a479-fcb5-439c-b51e-6cb2503a2310

#### [SPD-08] old_archived verzögert CI-Import trotz Export-Exclude  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/assets/old_archived/ (global)`
**Beschreibung**: 453MB in 863 Dateien werden bei jedem CI-Import-Schritt verarbeitet, obwohl export_presets.cfg old_archived exkludiert. Der CI-Step `godot --headless --import` läuft mit 120s Timeout.
**Evidenz**:
```gdscript
exclude_filter="...assets/old_archived/*"

godot --headless --path meat-machine-cycle --import --quit 2>&1 | tail -10 || true
```
**Fix-Anweisung**:
1. 1. .gdignore Datei in assets/old_archived/ erstellen. 2. Oder Ordner außerhalb von meat-machine-cycle/ verschieben (z.B. nach .archive/). 3. CI-Cache-Key anpassen, wenn old_archived nicht mehr im Hash berücksichtigt werden soll.
**Risiko des Fixes**: Gering – Keine Runtime-Auswirkung, nur CI-Zeit.
**PMTool-Task-ID**: 29af8b61-586e-42b5-a07f-a9b4276904bd

#### [SPD-10] SettingsManager blockiert Startup mit 15+ Apply-Aufrufen  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/settings_manager.gd:65`
**Beschreibung**: _ready() ruft load_settings() auf, das 15+ synchrone Apply-Funktionen aufruft. _apply_resolution() macht DisplayServer-Aufrufe mit Timer. _setup_colorblind_filter() instanziiert sofort CanvasLayer + ShaderMaterial + ColorRect.
**Evidenz**:
```gdscript
func _ready() -> void:
    _save_timer = Timer.new()
    load_settings()
    _setup_colorblind_filter()

func load_settings() -> void:
    ...
    _apply_master()
    _apply_sfx()
    _apply_music()
    call_deferred("_apply_resolution")
    _apply_hdr_2d()
    _apply_vsync()
    _apply_colorblind()
```
**Fix-Anweisung**:
1. 1. Nicht-kritische Settings (Colorblind, Scanlines, HDR) per call_deferred() oder Timer anwenden. 2. _apply_resolution() nur ausführen wenn Wert geändert. 3. Colorblind-Setup verschieben bis zum ersten Öffnen des Options-Menüs.
**Risiko des Fixes**: Gering – Reihenfolge der Initialisierung muss kurz geprüft werden.
**PMTool-Task-ID**: 8095ced1-aec7-45b9-a28b-46baea429abc

#### [SPD-11] room_decorator.gd referenziert veraltete old_archived Assets  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/rooms/room_decorator.gd:25`
**Beschreibung**: Die Konstante _ARCHIVED_FOLDER zeigt auf res://assets/old_archived/. Auch wenn der Export den Ordner exkludiert, verursacht die Referenz Ladeversuche im Editor und während der Entwicklung.
**Evidenz**:
```gdscript
## Desk-Varianten: nach Asset-Restructure landen alle drei Zustände in old_archived/
const _ARCHIVED_FOLDER = "res://assets/old_archived/"
```
**Fix-Anweisung**:
1. 1. Konstante und alle Code-Pfade entfernen, die auf old_archived zugreifen. 2. old_archived komplett aus dem Repo entfernen oder nach .archive/ verschieben. 3. RoomDecorator auf aktuelle Asset-Pfade umstellen.
**Risiko des Fixes**: Gering – Nur Refactoring, keine Funktionsänderung.
**PMTool-Task-ID**: 35726435-4a95-438f-8894-b2943a670f8d

#### [SPD-09] CI nur Compile-Check, kein Export/Bundle-Check  ·  severity: medium  ·  aufwand: M
**Datei**: `.github/workflows/build.yml:1`
**Beschreibung**: Der CI-Workflow prüft nur GDScript-Kompilierung. Kein Export-Job bedeutet keine frühzeitige Erkennung von Bundle-Bloat, fehlenden Ressourcen oder Export-Fehlern.
**Evidenz**:
```gdscript
name: GDScript Compile Check

jobs:
  check:
    name: Godot headless compile check
    ...
    - name: GDScript compile check
      run: |
        godot --headless --path meat-machine-cycle --check-only --quit 2>&1
```
**Fix-Anweisung**:
1. 1. Export-Job für Linux (headless) hinzufügen. 2. Export-Templates cachen (actions/cache). 3. Artifact-Größe loggen und bei Überschreitung von 500MB warnen.
**Risiko des Fixes**: Gering – Erhöht CI-Laufzeit bei Erstausführung, beschleunigt danach durch Caching.
**PMTool-Task-ID**: c632d370-1563-4c29-9da3-cfc247d737ee

#### [SPD-12] Rendering-Method-Inkonsistenz im Project  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/project.godot:16`
**Beschreibung**: config/features verwendet 'GL Compatibility', aber rendering_device/driver.windows='d3d12' und renderer/rendering_method.mobile='forward_plus'. Das kann zu inkonsistentem Renderer-Verhalten führen.
**Evidenz**:
```gdscript
config/features=PackedStringArray("4.6", "GL Compatibility")
rendering_device/driver.windows="d3d12"
renderer/rendering_method.mobile="forward_plus"
```
**Fix-Anweisung**:
1. 1. Renderer für alle Plattformen konsistent setzen (Forward+ empfohlen für Desktop). 2. GL Compatibility nur wenn explizit für alte HW benötigt. 3. Oder rendering_method.mobile auf GL Compatibility angleichen.
**Risiko des Fixes**: Gering – Kann visuelle Unterschiede zwischen Plattformen verursachen.
**PMTool-Task-ID**: 40343bbf-a6db-4841-abe9-fa63b3aa1664

### Struktur / Architektur (14)

#### [ARCH-02] Zwei parallele HUD-Implementierungen aktiv (hud_controller + MMCHud)  ·  severity: critical  ·  aufwand: M
**Datei**: `scripts/ui/hud_controller.gd:1 / hud/MMCHud.gd:1`
**Beschreibung**: hud_controller.gd (1017 LOC, code-built UI) und MMCHud.gd (982 LOC, scene-basiert mit .tscn) existieren gleichzeitig. MMCHud wird in allen Arena-Szenen instanziiert; hud_controller.gd ist weiterhin als Script-Resource referenziert. Beide implementieren Boss-Bar, Kill-Feed, Combo und XP-Tracking redundant.
**Evidenz**:
```gdscript
scenes/arenas/main.tscn:5
  [ext_resource path="res://hud/MMCHud.tscn" id="3_hud"]
scenes/ui/hud.tscn:3
  [ext_resource path="res://scripts/ui/hud_controller.gd" id="1_script"]
```
**Fix-Anweisung**:
1. 1. Entscheidung fuer eine HUD-Architektur (empfohlen: MMCHud als scene-basiert behalten). 2. hud_controller.gd und scenes/ui/hud.tscn loeschen. 3. Alle verbleibenden Referenzen auf hud_controller in Arena-Skripten entfernen. 4. Pruefen ob EventBus-Signale beide HUDs gleichzeitig triggern.
**Risiko des Fixes**: Niedrig: Klare Redundanz, aber Regressions-Tests fuer Boss-Bar und Kill-Feed notwendig.
**PMTool-Task-ID**: ff3bedc6-871d-4add-9a45-e26344c5ef3c

#### [ARCH-05] unlock_shop_controller.gd enthaelt 250+ Zeilen statisches Game-Data  ·  severity: high  ·  aufwand: M
**Datei**: `scripts/ui/unlock_shop_controller.gd:122`
**Beschreibung**: Der UI-Controller enthaelt riesige Inline-Arrays fuer Waffen, Charaktere, Artefakte und Unique-Upgrades (BONI_ITEMS, WAFFEN_ITEMS, CHARAKTER_ITEMS, ARTEFAKTE_ITEMS, UNIQUE_ITEMS). Diese Daten gehoeren nicht in die UI-Schicht; sie sollten als Resource-Dateien oder JSON-Configs existieren.
**Evidenz**:
```gdscript
scripts/ui/unlock_shop_controller.gd:122-131
  const BONI_ITEMS: Array[Dictionary] = [
    { "id": "hp", "label": "VITAL CORE", ... },
    ... 8 Eintraege
  ]
scripts/ui/unlock_shop_controller.gd:133-172
  const WAFFEN_ITEMS: Array[Dictionary] = [
    ... 40+ Waffen-Eintraege mit Kosten, Beschreibungen, Tiers
```
**Fix-Anweisung**:
1. 1. Shop-Daten in JSON oder .tres-Resources auslagern (z.B. data/shop_boni.json, data/shop_weapons.json). 2. UnlockShopController laedt die Daten zur Laufzeit. 3. Lokalisierungs-Keys statt Hardcoded-Strings in den Daten nutzen. 4. Konsistenz mit ArenaBootstrap.ALL_WEAPON_DATA pruefen.
**Risiko des Fixes**: Niedrig: Daten bleiben identisch, nur Lade-Mechanismus aendert sich.
**PMTool-Task-ID**: d68b4e01-9582-450a-a22b-e6ee7eea897f

#### [ARCH-01] UI-Layer greift direkt auf 8+ Core-Singletons zu (463 Vorkommen)  ·  severity: critical  ·  aufwand: XL
**Datei**: `scripts/ui/*.gd`
**Beschreibung**: Alle UI-Controller nutzen MetaProgression, RunManager, GameManager, SettingsManager, Achievements, SFX, Loc und SteamManager als globale Autoloads ohne Vermittler. Es existiert kein Service-Layer oder Presentation-Model; UI kann Core-Zustand direkt mutieren.
**Evidenz**:
```gdscript
scripts/ui/options_menu_controller.gd:683
  var players := get_tree().get_nodes_in_group("player")
scripts/ui/main_menu_controller.gd:104
  coins_label.text = fmt % MetaProgression.meat_coins
scripts/ui/victory_screen_controller.gd:38
  var stats := RunManager.get_run_stats() if RunManager else {}
```
**Fix-Anweisung**:
1. 1. Einfuehren eines UIService-Autoloads als einzige Schnittstelle zwischen UI und Core. 2. UI-Controller duerfen nur noch UIService und EventBus kennen. 3. Core-Singletons private machen oder zumindest read-only exposen. 4. Schrittweise Migration pro Screen; zuerst main_menu_controller und death_screen_controller.
**Risiko des Fixes**: Mittel: Fehleranfaellig bei Szenenwechseln wenn Service noch nicht initialisiert; erfordert Refactoring aller 16 UI-Dateien.
**PMTool-Task-ID**: ee010c3e-1f32-421b-8c2a-01e1495874e3

#### [ARCH-03] options_menu_controller.gd ist God File (1326 LOC, 5 Responsibilities)  ·  severity: high  ·  aufwand: L
**Datei**: `scripts/ui/options_menu_controller.gd:1`
**Beschreibung**: Die Datei mischt UI-Building (Code-generierte Styles/Nodes), Settings-Steuerung, Key-Rebinding, Operative-Stats-Display und Lokalisierung. Zusaetzlich greift sie direkt auf den aktiven Scene-Tree zu (get_tree().get_nodes_in_group("player"), current_scene.get_node_or_null("UpgradeManager")) — UI sollte nie Gameplay-Nodes traversieren.
**Evidenz**:
```gdscript
scripts/ui/options_menu_controller.gd:683
  var players := get_tree().get_nodes_in_group("player")
scripts/ui/options_menu_controller.gd:750-751
  var scene_root := get_tree().current_scene
  var um := scene_root.get_node_or_null("UpgradeManager") if scene_root else null
```
**Fix-Anweisung**:
1. 1. UI-Building in dedizierte Builder-Klassen oder .tscn-Szenen auslagern. 2. Operative-Tab in separaten OperativeStatsController verschieben. 3. Key-Rebinding in InputSettingsService auslagern. 4. Nie mehr get_tree().current_scene aus UI-Code traversieren — stattdessen EventBus-Signale oder explizite State-DTOs nutzen.
**Risiko des Fixes**: Mittel: Operative-Tab ist komplex; falsche State-DTO-Definition kann zu Anzeigefehlern fuehren.
**PMTool-Task-ID**: 9b07a67c-61ff-4b2e-b1b6-a151abd46f22

#### [ARCH-04] meta_progression.gd God File mischt 6+ Domains (1072 LOC)  ·  severity: high  ·  aufwand: L
**Datei**: `scripts/core/meta_progression.gd:1`
**Beschreibung**: MetaProgression kombiniert Persistenz (ConfigFile, Threading, Atomic Save, Cloud-Sync), Economy (MeatCoins, Kostenberechnung), Meta-Upgrades (HP, Speed, Luck, AOE, Damage, XP), Unlock-Logik (Charaktere, Waffen, Biome), Artefakt-Verwaltung, Highscores und Steam-Leaderboards. Das verletzt das Single-Responsibility-Prinzip massiv.
**Evidenz**:
```gdscript
scripts/core/meta_progression.gd:729-800
  func _build_save_config() -> ConfigFile:
    ... 70+ Zeilen Serialize-Logik
scripts/core/meta_progression.gd:940-978
  func _queue_leaderboard_upload(...) -> void:
    ... Steam-Leaderboard-Logik
scripts/core/meta_progression.gd:981-999
  func unlock_all() -> void:
    ... 19 Zeilen Hardcoded Unlock-Liste
```
**Fix-Anweisung**:
1. 1. MetaProgression in 4 Klassen aufteilen: MetaStore (Persistenz/Cloud), MetaEconomy (Coins/Kaufen/Refund), MetaUnlocks (Charaktere/Waffen/Biome), MetaHighscores (Bestwerte/Leaderboards). 2. MetaProgression als Fassade behalten, die an die 4 Sub-Systeme delegiert. 3. Steam-Leaderboard-Logik in SteamService verschieben.
**Risiko des Fixes**: Hoch: Save-Format muss kompatibel bleiben; V8-Schema-Migrationen duerfen nicht brechen.
**PMTool-Task-ID**: d5cf035f-f62c-44ad-a807-16ffa66ee8a5

#### [ARCH-06] EventBus ist monolithischer God-Object-Hub mit 130+ Signalen  ·  severity: high  ·  aufwand: L
**Datei**: `scripts/core/event_bus.gd:1`
**Beschreibung**: Alle Spielsignale sind in einer einzigen Klasse ohne Namespacing oder Kategorisierung zusammengefasst. Das erschwert die Uebersicht, erhoeht das Risiko von Namenskollisionen und macht es unmoeglich, System-Abhaengigkeiten zu tracken. Keine Dokumentation, welche Systeme welche Signale emittieren oder konsumieren.
**Evidenz**:
```gdscript
scripts/core/event_bus.gd:8-130
  signal run_started()
  signal run_ended(stats: Dictionary)
  signal player_damaged(amount: float, source: Node)
  signal enemy_killed(enemy: Node, position: Vector2)
  signal achievement_unlocked(achievement_id: StringName, achievement_title: String)
  ...
```
**Fix-Anweisung**:
1. 1. EventBus in domain-spezifische Sub-Busse aufteilen: CombatEventBus, UIEventBus, MetaEventBus, AudioEventBus. 2. Oder: Kategorien als Prefixe einfuehren (combat_enemy_killed, ui_pause_toggled). 3. Automatisierte Dokumentation generieren (welche Klasse connected/emittiert). 4. Phase 1: Neue Busse parallel aufbauen, alte Signale deprecaten.
**Risiko des Fixes**: Mittel: Jede Signal-Umbenennung erfordert Aenderungen an allen Consumern; schrittweise Migration empfohlen.
**PMTool-Task-ID**: 158fd676-7a55-4cde-b85e-20611564bea7

#### [ARCH-08] SettingsManager hat direkte Node-Abhaengigkeit zu MMCFxOverlay  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/settings_manager.gd:218`
**Beschreibung**: set_scanlines_enabled greift direkt auf den globalen Autoload MMCFxOverlay zu statt ueber EventBus oder ein Interface zu kommunizieren. Das erzeugt eine versteckte zyklische Abhaengigkeit zwischen Core (Settings) und VFX-Layer (MMCFxOverlay).
**Evidenz**:
```gdscript
scripts/core/settings_manager.gd:216-220
  func set_scanlines_enabled(val: bool) -> void:
    _scanlines_enabled = val
    if MMCFxOverlay and MMCFxOverlay.has_method("set_scanlines_enabled"):
      MMCFxOverlay.set_scanlines_enabled(val)
    save_settings()
```
**Fix-Anweisung**:
1. 1. EventBus-Signal scanlines_toggled(is_enabled: bool) einfuehren. 2. MMCFxOverlay lauscht auf das Signal. 3. Direkten MMCFxOverlay-Zugriff aus SettingsManager entfernen. 4. Gleiches fuer hdr_2d und colorblind pruefen.
**Risiko des Fixes**: Minimal: Reiner Decoupling-Refactor ohne Logikaenderung.
**PMTool-Task-ID**: 8477fc65-3a46-40bb-a7b3-1169d8ed14d5

#### [ARCH-10] ArenaBootstrap hat versteckte globale Abhaengigkeit zu GameManager  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/arena_bootstrap.gd:68`
**Beschreibung**: setup_upgrade_manager greift als static-Funktion direkt auf GameManager.selected_character zu statt den CharacterData als Parameter zu erhalten. Das macht die Funktion nicht testbar und versteckt eine Abhaengigkeit, die im Methodensignature nicht sichtbar ist.
**Evidenz**:
```gdscript
scripts/core/arena_bootstrap.gd:64-70
  static func setup_upgrade_manager(arena: Node, player: CharacterBody2D) -> UpgradeManager:
    var um := UpgradeManager.new()
    var char_data: CharacterData = GameManager.selected_character if GameManager else null
    um.setup((player as CharacterController).stats, player, char_data)
```
**Fix-Anweisung**:
1. 1. char_data als expliziten Parameter hinzufuegen: setup_upgrade_manager(arena, player, char_data). 2. Caller (Arena-Mains) uebergeben GameManager.selected_character explizit. 3. Weitere static-Funktionen in ArenaBootstrap auf versteckte globale Abhaengigkeiten pruefen.
**Risiko des Fixes**: Minimal: Signaturaenderung, alle Caller aktualisieren.
**PMTool-Task-ID**: ba115e2f-7e93-4213-9553-829901aba2ac

#### [ARCH-07] AchievementTracker vermischt Definition, Runtime, Steam und Unlock-Logik  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/core/achievement_tracker.gd:1`
**Beschreibung**: AchievementTracker enthaelt Achievement-Definitionen (Dictionary mit 30+ Eintraegen), Runtime-Tracking (_run_kills, _arena_took_damage), Steam-Integration (_steam_unlock), Unlock-Logik und direkte Abhaengigkeiten zu MetaProgression und RunManager. Das ist keine reine Observer-Klasse.
**Evidenz**:
```gdscript
scripts/core/achievement_tracker.gd:11-54
  const ACHIEVEMENTS: Dictionary = {
    &"erster_kill": {"title": "Erster Arbeitstag", ...},
    ... 30+ Eintraege
  }
scripts/core/achievement_tracker.gd:100-104
  func _steam_unlock(id: StringName) -> void:
    SteamManager.unlock_achievement(steam_id)
```
**Fix-Anweisung**:
1. 1. Achievement-Definitionen in data/achievements.json oder .tres auslagern. 2. Steam-Integration in SteamService verschieben. 3. AchievementTracker auf reines Runtime-Tracking reduzieren (EventBus-Consumer). 4. Unlock-Logik in MetaUnlocksService delegieren.
**Risiko des Fixes**: Niedrig: Klare Trennung der Verantwortlichkeiten, kein Zustandsformat betroffen.
**PMTool-Task-ID**: 5a28b204-50da-4985-8906-526aed4581bd

#### [ARCH-09] RunManager nutzt Magic-String Node-Lookups statt Interfaces  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/core/run_manager.gd:315`
**Beschreibung**: save_player_state und apply_debug_overrides nutzen get_node_or_null("HealthComponent") und get_node_or_null("WeaponManager") mit String-Pfaden. Das ist fehleranfaellig bei Umbenennungen und bricht das Interface-Contract-Muster. Keine Typ-Sicherheit fuer HealthComponent-Node.
**Evidenz**:
```gdscript
scripts/core/run_manager.gd:314-324
  func save_player_state(player: Node) -> void:
    var hc: Node = player.get_node_or_null("HealthComponent")
    ...
    var wm := player.get_node_or_null("WeaponManager") as WeaponManager
```
**Fix-Anweisung**:
1. 1. Player-Interface oder PlayerState-Component einfuehren, die get_health_component() und get_weapon_manager() als typisierte Methoden exposen. 2. Alternativ: PlayerStats-DTO zwischen RunManager und Player als Zwischenschicht. 3. HealthComponent sollte nicht als generischer Node, sondern als typisierter Parameter behandelt werden.
**Risiko des Fixes**: Niedrig: Klares Refactoring, erfordert Anpassung aller Player-Szenen.
**PMTool-Task-ID**: dc74bb8d-2390-4066-a190-5842ee832cfe

#### [ARCH-11] ui/hud_controller.gd enthaert UI-Building-Logik statt nur Controller-Logik  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/ui/hud_controller.gd:80-100`
**Beschreibung**: hud_controller.gd instantiiert und konfiguriert alle UI-Nodes programmatisch (Level-Badge, Pills, XP-Bar, Boss-Bar, Buff-Panel, Key-Hints, Kill-Feed, Notification-System). Das mischt View-Building mit View-Logic und verhindert Wiederverwendung durch Szenen-Instanziierung. Zusaetzlich greift es direkt auf RunManager zu (_refresh_kills).
**Evidenz**:
```gdscript
scripts/ui/hud_controller.gd:80-92
  func _ready() -> void:
    _build_critical_vignette()
    _build_top_left_vitals()
    _build_top_right_rec()
    ...
scripts/ui/hud_controller.gd:773-776
  func _refresh_kills() -> void:
    _kills_label.text = "%s: %d" % [Loc.t("HUD_KILLS"), RunManager.kills_this_run]
```
**Fix-Anweisung**:
1. 1. Da MMCHud die Nachfolge-Architektur ist: hud_controller.gd und hud.tscn loeschen. 2. Falls Beibehaltung notwendig: UI-Building in .tscn-Szene verschieben; hud_controller nur noch Logik/Binding. 3. Direkten RunManager-Zugriff durch EventBus-Signal ersetzen.
**Risiko des Fixes**: Niedrig: Entscheidung fuer MMCHud bereits getroffen, nur noch Altlast entfernen.
**PMTool-Task-ID**: 05bdb473-1a04-4f87-be76-b0e2114fa4b6

#### [ARCH-13] Keine klare Trennung zwischen Resource-Data und Gameplay-Logik in UI  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/ui/character_select_new_controller.gd:1 / scripts/ui/biome_select_controller.gd:1`
**Beschreibung**: UI-Controller greifen direkt auf ArenaBootstrap.ALL_CHARACTER_DATA und GameManager.selected_character zu. Charakter-Daten sollten durch einen CharacterRepository-Service geladen werden, nicht direkt aus einer static-Variable im Bootstrap-Utility. Das vermischt Bootstrap-Logik mit UI-Daten-Abfrage.
**Evidenz**:
```gdscript
scripts/core/arena_bootstrap.gd:46-60
  static var ALL_CHARACTER_DATA: Array[CharacterData] = [
    preload("res://resources/characters/klaus_data.tres"),
    ...
  ]
scripts/ui/main_menu_controller.gd:11-13
  var CHARACTERS: Array[CharacterData]:
    get: return ArenaBootstrap.ALL_CHARACTER_DATA
```
**Fix-Anweisung**:
1. 1. CharacterRepository als dedizierte Klasse einfuehren, die CharacterData-Ressourcen laedt und cached. 2. UI-Controller verwenden CharacterRepository statt ArenaBootstrap. 3. ArenaBootstrap auf reine Setup-Logik reduzieren (keine Data-Listen). 4. Gleiches fuer WeaponRepository pruefen.
**Risiko des Fixes**: Niedrig: Reines Refactoring von Zugriffswegen, keine Logikaenderung.
**PMTool-Task-ID**: 480397d8-5f2e-48b5-8b0c-6cdbcfd2d46d

#### [ARCH-12] Add-ons sind sauber isoliert, aber ohne Interface-Vertrag zum Hauptprojekt  ·  severity: low  ·  aufwand: S
**Datei**: `addons/biome_dashboard/plugin.gd:1`
**Beschreibung**: biome_dashboard und gdscript_test_agent greifen nicht auf scripts/ oder core/ zu. Das ist positiv. Allerdings existiert kein formaler Interface-Vertrag (z.B. metadata-Schema), der dokumentiert, welche Datenstrukturen das Addon vom Hauptprojekt erwartet. Aenderungen an Arena-Sequenz oder Boss-Metadaten koennen das Addon stillbrechen.
**Evidenz**:
```gdscript
addons/biome_dashboard/plugin.gd:1-42
  extends EditorPlugin
  const DASHBOARD_SCENE := preload("res://addons/biome_dashboard/ui/biome_dashboard.tscn")
  ... keine Referenzen auf scripts/
```
**Fix-Anweisung**:
1. 1. Interface-Doku im Addon-Ordner erstellen (INTERFACE.md mit erwarteten Metadaten-Schemata). 2. Unit-Tests im Addon, die gegen ein Mock-Projekt laufen. 3. Versionierung des Schemas einfuehren, damit Aenderungen im Hauptprojekt erkannt werden.
**Risiko des Fixes**: Minimal: Reine Dokumentation und Test-Infrastruktur.
**PMTool-Task-ID**: fd3ab3ec-f1df-49a5-9bc3-10f33eafd2bc

#### [ARCH-14] UpgradeEffectBase nutzt RefCounted, aber einige Effekte greifen direkt auf EventBus zu  ·  severity: low  ·  aufwand: M
**Datei**: `scripts/upgrades/effects/glitch_404_effect.gd:1`
**Beschreibung**: Die Basisarchitektur fuer Upgrade-Effekte (RefCounted) ist konsistent und gut. Einige konkrete Effekte verbinden sich jedoch direkt mit EventBus-Signalen statt ueber den UpgradeManager zu kommunizieren. Das erzeugt versteckte Seiteneffekte, die schwer zu debuggen sind.
**Evidenz**:
```gdscript
scripts/upgrades/upgrade_effect_base.gd:4-5
  class_name UpgradeEffectBase
  extends RefCounted
scripts/upgrades/effects/glitch_404_effect.gd (dirty file)
  # Verwendet EventBus-Signale direkt im Effekt
```
**Fix-Anweisung**:
1. 1. Audit aller Upgrade-Effekte durchfuehren, welche EventBus direkt nutzen. 2. EventBus-Connections zentral im UpgradeManager verwalten, der dann die passenden Effekte aufruft (Observer-Pattern). 3. Effekte duerfen nur noch ihre eigenen Callbacks (on_enemy_killed, on_room_cleared) implementieren.
**Risiko des Fixes**: Mittel: Jeder Effekt muss geprueft werden; fehlende EventBus-Verbindungen koennen zu stillen Regressions fuehren.
**PMTool-Task-ID**: e0800c8a-e715-4136-b7e8-54d065a13094

### Elegance / Lesbarkeit (14)

#### [ELEG-01] MetaProgression: 7 identische buy_* Methoden + 7 refund_* Methoden  ·  severity: critical  ·  aufwand: M
**Datei**: `scripts/core/meta_progression.gd:215-565`
**Beschreibung**: Jede buy_* und refund_* Methode wiederholt exakt dasselbe Schema: const COST, const MAX, Prüfung, Inkrement/Dekrement, save_progression(). Die 14 Methoden unterscheiden sich nur im Feldnamen und den Zahlenwerten. Ein generischer Shop-Item-Descriptor würde 200+ Zeilen eliminieren.
**Evidenz**:
```gdscript
func buy_hp_upgrade() -> bool:
	const COST: int = 500
	const MAX: int = 5
	if hp_upgrades_bought >= MAX or not spend_coins(COST, false):
		return false
	hp_upgrades_bought += 1
	save_progression()
	return true

func buy_speed_upgrade() -> bool:
	const COST: int = 375
	const MAX: int = 3
	if speed_upgrades_bought >= MAX or not spend_coins(COST, false):
		return false
	speed_upgrades_bought += 1
	save_progression()
	return true
```
**Fix-Anweisung**:
1. 1. Dictionary/Resource `META_SHOP_ITEMS` mit `{id, field, cost, max, unlock_field}` anlegen. 2. Generische `buy_upgrade(item_id)` und `refund_upgrade(item_id)` implementieren, die per Reflection/Setter das Feld adressieren. 3. Alte explizite Methoden deprecated markieren und delegieren.
**Risiko des Fixes**: Niedrig — nur interne API; Tests prüfen auf Ergebnis, nicht auf Methodenname.
**PMTool-Task-ID**: 9670e271-3ff8-4a0d-949f-45e5fcccf915

#### [ELEG-02] OptionsMenu: Toggle-Lambda dupliziert `_sync_toggle_visual` fast 1:1  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/ui/options_menu_controller.gd:1114-1129`
**Beschreibung**: In `_add_toggle_row` wird ein inline-Lambda an `toggled` gebunden, das exakt dieselbe Logik wie `_sync_toggle_visual` enthält: Knob-Farbe, Anchor-Preset, Offset-Werte und Status-Label-Text. Änderungen müssen an zwei Stellen gepflegt werden.
**Evidenz**:
```gdscript
toggle_btn.toggled.connect(func(on: bool) -> void:
	if on:
		knob.color = TOXIC
		knob.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
		knob.offset_left = -30; knob.offset_right = -4
		status_lbl.text = "STATUS: ACTIVE"
		status_lbl.add_theme_color_override("font_color", TOXIC)
	else: [...]
)
```
**Fix-Anweisung**:
1. 1. Lambda entfernen. 2. `_add_toggle_row` speichert den erzeugten Button in `_toggle_knobs`/`_toggle_status_labels`. 3. `toggle_btn.toggled.connect(_sync_toggle_visual.bind(toggle_btn))` verwenden. 4. `_sync_toggle_visual` nimmt den Button als Parameter.
**Risiko des Fixes**: Minimal — reines Refactoring ohne Verhaltensänderung.
**PMTool-Task-ID**: a313ec4d-0447-4858-a38e-cad99ace9021

#### [ELEG-04] Cross-File: Cyber-Terminal-Palette in ≥3 Dateien dupliziert  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/ui/unlock_shop_controller.gd:12-22, scripts/ui/biome_select_controller.gd:144-154, scripts/ui/character_select_new_controller.gd:22-33`
**Beschreibung**: Die exakt gleichen 10+ Farbkonstanten (BG_VOID, BG_SURFACE, ACCENT_CYAN, ACCENT_MAGENTA, TEXT_INK etc.) sind buchstabengetreu in unlock_shop_controller, biome_select_controller und character_select_new_controller definiert. Ein zentrales Theme-Script oder Autoload fehlt.
**Evidenz**:
```gdscript
unlock_shop_controller.gd:
const BG_VOID := Color(0.012, 0.02, 0.031, 1.0)
const ACCENT_CYAN := Color(0.0, 0.851, 1.0, 1.0)

biome_select_controller.gd:
const BG_VOID := Color(0.012, 0.02, 0.031, 1.0)
const ACCENT_CYAN := Color(0.0, 0.851, 1.0, 1.0)

character_select_new_controller.gd:
const BG_VOID := Color(0.012, 0.02, 0.031, 1.0)
const ACCENT_CYAN := Color(0.0, 0.851, 1.0, 1.0)
```
**Fix-Anweisung**:
1. 1. Neue Datei `scripts/ui/cyber_theme.gd` als Autoload oder statische Klasse anlegen. 2. Alle Konstanten dorthin verschieben. 3. In den UI-Controllern `const C := CyberTheme` oder `extends CyberThemeBase` verwenden. 4. Ggf. Theme-Resource für StyleBox-Vorlagen ergänzen.
**Risiko des Fixes**: Minimal — reines Verschieben von Konstanten; kein Laufzeitverhalten betroffen.
**PMTool-Task-ID**: c01042b1-9406-413b-9f64-4fc4be989aba

#### [ELEG-05] OptionsMenu: Slider-Prozent-Callback 5x identisch kopiert  ·  severity: high  ·  aufwand: S
**Datei**: `scripts/ui/options_menu_controller.gd:343-511`
**Beschreibung**: Fünf Slider (Master, Music, SFX, VFX, Deadzone) verwenden jeweils dieselbe anonyme Lambda, um ein Prozent-Label zu aktualisieren: `func(v): label.text = "%d%%" % int(v * 100)`. Statt einer Hilfsmethode wird der Code jedes Mal inline wiederholt.
**Evidenz**:
```gdscript
_master_slider.value_changed.connect(func(v: float) -> void: master_pct.text = "%d%%" % int(v * 100))
...
_music_slider.value_changed.connect(func(v: float) -> void: music_pct.text = "%d%%" % int(v * 100))
...
_sfx_slider.value_changed.connect(func(v: float) -> void: sfx_pct.text = "%d%%" % int(v * 100))
...
_vfx_alpha_slider.value_changed.connect(func(v: float) -> void: vfx_pct.text = "%d%%" % int(v * 100))
...
_deadzone_slider.value_changed.connect(func(v: float) -> void: dz_pct.text = "%d%%" % int(v * 100))
```
**Fix-Anweisung**:
1. 1. Hilfsfunktion `_bind_slider_pct(slider: HSlider, label: Label) -> void` anlegen. 2. Funktion verbindet `value_changed` mit generischem Callback. 3. Alle fünf Stellen durch `_bind_slider_pct(...)` ersetzen.
**Risiko des Fixes**: Minimal — reines Refactoring.
**PMTool-Task-ID**: ce44c341-049e-4f7a-8433-d213dc783810

#### [ELEG-03] UnlockShop: riesige match-Blöcke für tier/buy/refund  ·  severity: high  ·  aufwand: M
**Datei**: `scripts/ui/unlock_shop_controller.gd:718-842`
**Beschreibung**: `_get_tier`, `_do_buy` und `_do_refund` enthalten je ~80 Zeilen match-Logik, die item.id auf hartverdrahtete MetaProgression-Methoden abbildet. Jede neue Kategorie erfordert Änderungen in allen drei Methoden. Die Item-Dictionaries könnten selbst den Handler speichern.
**Evidenz**:
```gdscript
match item.id:
	"hp":             return MetaProgression.hp_upgrades_bought
	"speed":          return MetaProgression.speed_upgrades_bought
	"atk_spd":        return MetaProgression.attack_speed_upgrades
	"luck":           return MetaProgression.luck_upgrades_bought
	...
	"roxy", "unit_404", ...:
		return 1 if MetaProgression.has_character_unlocked(item_id) else 0
```
**Fix-Anweisung**:
1. 1. Item-Dictionaries um `getter`, `buy_callable`, `refund_callable` erweitern (als StringName-Referenzen auf MetaProgression-Methoden). 2. Generische `_get_tier`, `_do_buy`, `_do_refund` implementieren, die per Callable.call() dispatchten. 3. Charaktere/Waffen in Unter-Dictionaries auslagern, die automatisch iteriert werden.
**Risiko des Fixes**: Niedrig — Logik bleibt identisch, nur Dispatch-Mechanismus ändert sich.
**PMTool-Task-ID**: e7f8bade-be87-4e64-8e26-8efaf7658769

#### [ELEG-11] BiomeSelect: `JETBRAINS` Konstante zeigt auf `ShareTechMono-Regular.ttf`  ·  severity: medium  ·  aufwand: XS
**Datei**: `scripts/ui/biome_select_controller.gd:9`
**Beschreibung**: Der Konstantenname suggeriert die JetBrains-Mono-Schriftart, lädt aber tatsächlich ShareTechMono. Das ist irreführendes Naming und erschwert die Wartung, da ein Suchen-Ersetzen der tatsächlichen JetBrains-Font fehlschlagen würde.
**Evidenz**:
```gdscript
const JETBRAINS := preload("res://hud/fonts/ShareTechMono-Regular.ttf")  ## alias
```
**Fix-Anweisung**:
1. 1. Konstante in `MONO` oder `TECH_MONO` umbenennen. 2. Alle Verwendungen im File anpassen. 3. Falls tatsächlich JetBrains Mono gewünscht ist, korrekten Pfad eintragen.
**Risiko des Fixes**: Minimal — reines Rename-Refactoring.
**PMTool-Task-ID**: 45fc2c14-17c1-46ea-a856-651d85614d08

#### [ELEG-06] MetaProgression: `save_progression()` 41x hart aufgerufen  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/core/meta_progression.gd:137-546`
**Beschreibung**: Jede State-Mutation ruft sofort `save_progression()` — 41 Vorkommen. Es gibt keine Queue, kein Dirty-Flag und keine Batch-Speicherung. Selbst kleine Transaktionen (z.B. Refund + Re-Buy) triggern jeweils einen Disk-Write mit Backup und Thread-Spawn.
**Evidenz**:
```gdscript
func buy_hp_upgrade() -> bool:
	...
	hp_upgrades_bought += 1
	save_progression()   # Zeile 221
	return true

func refund_speed_upgrade() -> bool:
	...
	meat_coins += 375
	save_progression()   # Zeile 519
	return true
```
**Fix-Anweisung**:
1. 1. `save_queued: bool` einführen. 2. `save_progression()` setzt nur das Flag und ruft `call_deferred("_do_save")`. 3. `_do_save()` prüft das Flag und führt erst dann den tatsächlichen Write aus. 4. Für wichtige Transaktionen (z.B. Unlock-All) bleibt ein erzwungener sofortiger Save als optionaler Parameter erhalten.
**Risiko des Fixes**: Mittel — bei Crash vor Deferred-Call geht der letzte Tick verloren; muss dokumentiert werden.
**PMTool-Task-ID**: 53009e0f-fd67-49d6-a834-76d9ed5876d7

#### [ELEG-07] UpgradeSelection: `_apply_card_art_mode` und `_populate_weapon_card` duplizieren Visibility-Toggle  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/ui/upgrade_selection_controller.gd:390-434, 660-724`
**Beschreibung**: Beide Methoden führen exakt denselben 10-Zeilen-Block durch: `if has_art: hide content_bg, icon_host, tag_lbl, rarity_bar, name_lbl, desc_lbl, flavor_lbl, vbox else: show them`. Dieses Muster ist identisch, nur die Datenquelle unterscheidet sich.
**Evidenz**:
```gdscript
if has_art:
	if bg_tex: bg_tex.texture = load(art_path)
	if content_bg: content_bg.visible = false
	if icon_host:  icon_host.visible = false
	if tag_lbl:    tag_lbl.visible = false
	...
else:
	if content_bg: content_bg.visible = true
	if icon_host:  icon_host.visible = true
	...
```
**Fix-Anweisung**:
1. 1. `_set_card_art_mode(card: Control, has_art: bool, art_path: String)` extrahieren. 2. Beide Aufrufstellen durch den neuen Helper ersetzen. 3. Weapon-spezifische Text-Updates (tag_lbl.text, rarity_bar.color) separat in `_populate_weapon_card` belassen.
**Risiko des Fixes**: Minimal — reines Extract-Method-Refactoring.
**PMTool-Task-ID**: 4c9068f4-4e9d-41f4-bcd7-33d279c2c968

#### [ELEG-08] ArenaRoomDecorator: Asset-Klassifizierung in `_load_assets_from_paths` und `_load_assets_from_folder` dupliziert  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/rooms/arena_room_decorator.gd:229-288`
**Beschreibung**: Die Logik zur Klassifizierung von Texturen (water_dispenser_files, snack_machine_files, large_object_files, weight, world_size_overrides, sort_line_overrides) ist in beiden Loader-Methoden nahezu identisch vorhanden. Änderungen an der Klassifizierung müssen an zwei Stellen gepflegt werden.
**Evidenz**:
```gdscript
func _load_assets_from_paths(...):
	if water_dispenser_files.has(base): ...
	elif snack_machine_files.has(base): ...
	elif not destructibles_only:
		var weight = spawn_weight_overrides.get(base, 1)
		if large_object_files.has(base): ...

func _load_assets_from_folder(...):
	if water_dispenser_files.has(base): ...
	elif snack_machine_files.has(base): ...
	elif not destructibles_only:
		if large_object_files.has(base): ...
```
**Fix-Anweisung**:
1. 1. `_register_texture(tex, base, destructibles_only)` extrahieren. 2. Beide Loader rufen diese Hilfsmethode auf. 3. Den zusätzlichen `desk_asset_paths`-Loop (der in beiden Methoden am Ende steht) in `_load_desk_assets()` auslagern.
**Risiko des Fixes**: Minimal — reines Refactoring; keine Semantikänderung.
**PMTool-Task-ID**: 1b4f562a-cae4-4638-975b-0bc49a245a63

#### [ELEG-09] CEO-Mech: Derselbe Guard-Clause 10x in Coroutinen kopiert  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/enemies/ceo_mech.gd:320-434`
**Beschreibung**: `_do_ground_slam_coroutine` und `_do_aerial_wave` wiederholen `if _dying or not is_instance_valid(self): return` nach jedem `await`. Bei 10 Wiederholungen entsteht visueller Lärm und das Vergessen einer einzelnen Prüfung führt zu Null-Pointer-Crashes.
**Evidenz**:
```gdscript
await tw_jump.finished
if _dying or not is_instance_valid(self):
	return
await get_tree().create_timer(0.25).timeout
if _dying or not is_instance_valid(self):
	return
...
await _aerial_up_tween.finished
if _dying or not is_instance_valid(self):
	return
```
**Fix-Anweisung**:
1. 1. Hilfsmethode `_is_valid_and_alive() -> bool` anlegen. 2. Optional: `_safe_await(tween)` oder `_safe_wait(seconds)` implementieren, die intern den Guard ausführen und bei Fehlschlag eine Exception/Signal werfen. 3. Alle Coroutinen durch den Wrapper ersetzen.
**Risiko des Fixes**: Niedrig — Verhalten bleibt identisch, nur Lesbarkeit steigt.
**PMTool-Task-ID**: ade60db4-e83a-462e-ad9b-4be4c7dd8b8b

#### [ELEG-10] HUD-Controller: Inline-Shader als String statt als Ressource  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/ui/hud_controller.gd:120-133`
**Beschreibung**: Ein kompletter Shader (vignette) wird als multiline-String inline im GDScript definiert, statt als `res://assets/shaders/...` geladen zu werden. Das verhindert Syntax-Highlighting, Shader-Validierung im Editor und Wiederverwendung.
**Evidenz**:
```gdscript
var shader_code := """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	float v = length((UV - 0.5) * 2.0);
	v = smoothstep(0.35, 1.15, v);
	COLOR = vec4(0.576, 0.0, 0.039, v * strength);
}
"""
var shader := Shader.new()
shader.code = shader_code
```
**Fix-Anweisung**:
1. 1. Datei `res://assets/shaders/hud_vignette.gdshader` anlegen und den Code hineinkopieren. 2. Im Script `preload("res://assets/shaders/hud_vignette.gdshader")` verwenden. 3. Das `Shader.new()` + `shader.code = ...` Pattern ersetzen.
**Risiko des Fixes**: Minimal — reines Verschieben von Code in eine Ressource.
**PMTool-Task-ID**: 9db536a5-e072-4c27-a7c8-09d848ba266a

#### [ELEG-14] CEO-Floor: `_draw_tile` enthält Magic-Number-Grenzen ohne Namen  ·  severity: medium  ·  aufwand: S
**Datei**: `scripts/rooms/ceo_floor.gd:143-188`
**Beschreibung**: Die Tile-Render-Logik verwendet hartkodierte Zahlen (3, 4, 2, 5) für Teppich- und Goldrahmen-Grenzen. Die Kommentare erklären zwar die Bedeutung, aber Konstanten wie `CARPET_COL_MIN`, `FRAME_COL_MIN` würden die Lesbarkeit und Wartbarkeit deutlich erhöhen.
**Evidenz**:
```gdscript
if btype < 2 and lc >= 3 and lc <= 4 and lr >= 3 and lr <= 4:
	...
elif btype == 2 and lc >= 2 and lc <= 5 and lr >= 2 and lr <= 5:
	var is_top: bool = (fr == 0)
	var is_bottom: bool = (fr == 3)
	var is_left: bool = (fc == 0)
	var is_right: bool = (fc == 3)
```
**Fix-Anweisung**:
1. 1. Konstanten einführen: `CARPET_TILE_MIN = 3`, `CARPET_TILE_MAX = 4`, `FRAME_TILE_MIN = 2`, `FRAME_TILE_MAX = 5`, `FRAME_SIZE = 4`. 2. Die 0/3-Prüfungen für Rahmen-Ecken durch `fc == 0` / `fc == FRAME_SIZE - 1` ersetzen. 3. Kommentare kürzen, da die Namen selbsterklärend sind.
**Risiko des Fixes**: Minimal — reines Rename von Literalen in Konstanten.
**PMTool-Task-ID**: 51408ac0-21f3-4812-8b2a-5deb598cb288

#### [ELEG-12] EventRoom: Quiz- und Angebotsdaten als riesige Inline-Arrays  ·  severity: medium  ·  aufwand: M
**Datei**: `scripts/rooms/event_room_controller.gd:19-439`
**Beschreibung**: ANGEBOT_POOL und QUESTION_POOL nehmen ~420 Zeilen ein. Die Daten sind hardcodierte Dictionaries mit Fragen, Antworten und Effekten. Das verhindert Lokalisierung, Balancing durch Designer und führt dazu, dass der Controller 694 LOC erreicht.
**Evidenz**:
```gdscript
const ANGEBOT_POOL: Array[Dictionary] = [
	{
		"title": "SONDERANGEBOT DES MONATS",
		"flavor": "ihr direkter vorgesetzter...",
		"choices": [
			{"text": "a) bonus-auszahlung...", "effects": [...]},
			...
		]
	},
	...
]
const QUESTION_POOL: Array[Dictionary] = [
	{"text": "Paragraph 3...", "answers": [...], "correct": 0},
	...
]
```
**Fix-Anweisung**:
1. 1. JSON-Resource oder Custom Resource (`EventData.gd`) anlegen. 2. Pools in `res://data/events/` als `.tres` oder `.json` auslagern. 3. Controller lädt per `load()` zur Laufzeit. 4. Effekte als Enum + Parameter statt String-Typ abbilden.
**Risiko des Fixes**: Niedrig — Daten verschieben sich; Logik bleibt erhalten. Ggf. müssen Export-Settings für JSON angepasst werden.
**PMTool-Task-ID**: e694100a-0709-45e5-a858-b28d299800b0

#### [ELEG-13] Cross-File: StyleBoxFlat-Baukasten in jedem UI-Controller neu erfunden  ·  severity: low  ·  aufwand: M
**Datei**: `scripts/ui/options_menu_controller.gd, scripts/ui/unlock_shop_controller.gd, scripts/ui/biome_select_controller.gd`
**Beschreibung**: Jeder UI-Controller erzeugt manuell `StyleBoxFlat.new()`, setzt bg_color, border_color, border_width, corner_radius und margins. Das Muster wiederholt sich Dutzende Male. Keine zentrale Factory oder Theme-Resource existiert.
**Evidenz**:
```gdscript
var s := StyleBoxFlat.new()
s.bg_color = Color(...)
s.border_color = ACCENT_CYAN
s.set_border_width_all(1)
s.content_margin_left = 10.0; s.content_margin_right = 10.0
s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
btn.add_theme_stylebox_override("normal", s)
```
**Fix-Anweisung**:
1. 1. Statische Helpers in CyberTheme anlegen: `style_box_flat(bg, border, margins)` und `style_button_states(normal, hover, pressed)`. 2. Oder besser: Ein zentrales `Theme`-Resource mit StyleBox-Vorlagen für Normal/Hover/Pressed/Disabled pro Button-Typ. 3. Alle Controller migrieren, die das manuelle Pattern nutzen.
**Risiko des Fixes**: Niedrig — visuelle Abweichungen sind leicht im Playtest auffällig.
**PMTool-Task-ID**: ab580cc7-6634-4c77-82df-65d5446575c0

### UI/UX (12)

#### [UIUX-01] CyberButton: Kein visueller Focus-Indikator bei Tastatur  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/ui/cyber/CyberButton.gd:29`
**Beschreibung**: Die _draw()-Methode prüft is_hovered() und disabled, aber nie has_focus(). Der Focus-Stylebox-Override ist ein transparentes StyleBoxFlat. Tastaturnutzer sehen nicht, wann der Button fokussiert ist.
**Evidenz**:
```gdscript
for state in ["normal", "hover", "pressed", "disabled", "focus"]:
    add_theme_stylebox_override(state, sb)

# In _draw():
var col := COL_RED if danger_mode else COL_CYAN
# ... kein has_focus()-Check, kein Focus-Ring
```
**Fix-Anweisung**:
1. 1. In _draw() einen has_focus()-Check ergänzen. 2. Bei Fokus einen 2 px magenta Rahmen oder LED-Pulse zeichnen. 3. Alternativ einen dedizierten Focus-StyleBoxFlat mit sichtbarer Border verwenden.
**Risiko des Fixes**: Minimal – reiner Rendering-Zweig, keine Logik-Änderung.
**PMTool-Task-ID**: 41fb655b-cde7-4319-8464-eaeb1457d47f

#### [UIUX-02] OptionsMenu: Tab-Buttons haben transparenten Focus-State  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:222`
**Beschreibung**: Die Sidebar-Tab-Buttons verwenden für den Focus-State dasselbe transparente StyleBoxFlat wie den Normal-State. Tastaturnutzer können nicht erkennen, welcher Tab aktuell fokussiert ist.
**Evidenz**:
```gdscript
btn.add_theme_stylebox_override("focus", btn_n)
# btn_n.bg_color = Color(0, 0, 0, 0) → vollkommen transparent
```
**Fix-Anweisung**:
1. 1. Einen sb_focus-StyleBoxFlat mit sichtbarer border_width_left=3 und AMBER-Farbe erstellen. 2. btn.add_theme_stylebox_override("focus", sb_focus) setzen. 3. Auch für _close_btn und _apply_btn analog verfahren.
**Risiko des Fixes**: Minimal – nur Theme-Override-Änderung.
**PMTool-Task-ID**: 13274c38-385f-4634-8f07-944144c06fdc

#### [UIUX-03] OptionsMenu: Custom Toggle ohne Focus-Style  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:1086`
**Beschreibung**: Der programmatisch erzeugte Toggle-Button erhält normal-, hover- und pressed-Overrides, aber keinen focus-Override. Der Godot-Default-Focus-Rahmen ist auf dunklem Hintergrund kaum sichtbar.
**Evidenz**:
```gdscript
toggle_btn.add_theme_stylebox_override("normal", track_off)
toggle_btn.add_theme_stylebox_override("hover", track_off)
toggle_btn.add_theme_stylebox_override("pressed", track_on)
# Kein add_theme_stylebox_override("focus", ...)
```
**Fix-Anweisung**:
1. 1. Ein track_focus-StyleBoxFlat mit AMBER-Rand und leichtem Glow anlegen. 2. toggle_btn.add_theme_stylebox_override("focus", track_focus) ergänzen.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 2d5c64b2-dab3-4e1b-945f-414de8fbca73

#### [UIUX-05] CyberSlider: Interaktive Höhe nur 18 px – zu klein für Touch  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/ui/cyber/CyberSlider.gd:40`
**Beschreibung**: Der Slider hat custom_minimum_size.y = 18. Bei Touch-Eingabe ist die treffbare Höhe zu gering, insbesondere da der sichtbare Track nur 8 px hoch ist und der Grabber ein 3 px breiter End-Cap.
**Evidenz**:
```gdscript
custom_minimum_size = Vector2(0, 18)
const TRACK_HEIGHT: float = 8.0
const END_CAP_W: float = 3.0
```
**Fix-Anweisung**:
1. 1. custom_minimum_size.y auf mindestens 44 erhöhen. 2. Die _draw()-Logik so anpassen, dass der Track vertikal zentriert bleibt. 3. Interner HSlider bleibt auf FULL_RECT, daher wächst die Touch-Fläche automatisch mit.
**Risiko des Fixes**: Minimal – nur Größenanpassung, keine Logik-Änderung.
**PMTool-Task-ID**: 9171fbab-eb36-457a-a110-03e38c15a07c

#### [UIUX-04] CyberToggle: Touch-Target deutlich unter 44×44 px  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/ui/cyber/CyberToggle.gd:17`
**Beschreibung**: Die Konstanten W=42 und H=16 ergeben eine Fläche von 672 px². WCAG 2.5.5 empfiehlt mindestens 44×44 px (1936 px²) für Touch-Targets.
**Evidenz**:
```gdscript
const W: float = 42.0
const H: float = 16.0

func _ready() -> void:
    custom_minimum_size = Vector2(W, H)
```
**Fix-Anweisung**:
1. 1. W auf 48 und H auf 24 erhöhen. 2. Alternativ einen unsichtbaren Control als Touch-Expand um den Toggle legen (mindestens 48×48 px). 3. Knob-Animation und Padding entsprechend anpassen.
**Risiko des Fixes**: Gering – visuelle Größe ändert sich marginal; Layout-Padding prüfen.
**PMTool-Task-ID**: 58ad29de-0874-48f4-998a-a79b605c4efe

#### [UIUX-06] Alle Custom-Cyber-Controls ohne Screen-Reader-Labels  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/ui/cyber/CyberButton.gd:6`
**Beschreibung**: Keines der Custom-Controls (CyberButton, CyberSlider, CyberToggle, CyberDropdown) setzt accessibility_name, description oder tooltip_text. Screen-Reader erhalten keine Informationen über Zweck oder Zustand.
**Evidenz**:
```gdscript
class_name CyberButton
extends Button

# Keine accessibility_name / description / tooltip_text Zuweisungen in
# CyberButton, CyberSlider, CyberToggle oder CyberDropdown
```
**Fix-Anweisung**:
1. 1. In _ready() von jedem Control tooltip_text setzen. 2. Falls Godot 4.x A11y-API verfügbar: accessibility_name und description befüllen. 3. CyberToggle zusätzlich den Zustand (on/off) in die Beschreibung aufnehmen.
**Risiko des Fixes**: Minimal – rein additive Metadaten.
**PMTool-Task-ID**: 177e1a9a-8d71-4b61-bfc1-a6fcb409d642

#### [UIUX-08] OptionsMenu: Inaktive Tab-Texte unterschreiten WCAG-Kontrast  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:223`
**Beschreibung**: Die inaktiven Tabs verwenden AMBER mit Alpha 0.35 auf fast schwarzem Hintergrund. Der geschätzte Kontrast beträgt ca. 2,1:1 und unterschreitet damit WCAG AA (4,5:1).
**Evidenz**:
```gdscript
btn.add_theme_color_override("font_color", Color(AMBER.r, AMBER.g, AMBER.b, 0.35))
```
**Fix-Anweisung**:
1. 1. Alpha auf mindestens 0,65 erhöhen. 2. Alternativ eine dedizierte dunklere AMBER-Variante mit voller Opazität verwenden (z. B. #B36300). 3. Kontrast online mit WebAIM-Tool verifizieren.
**Risiko des Fixes**: Minimal – reine Farbänderung.
**PMTool-Task-ID**: 50043cb6-4101-485d-ad24-0d48d62c68e0

#### [UIUX-09] OptionsMenu: Kein initiales Focus-Grab beim Öffnen  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:78`
**Beschreibung**: Die open()-Methode macht das Menü sichtbar, ruft aber grab_focus() auf keinem Control auf. Tastaturnutzer müssen mehrfach Tab drücken, bis ein Element erreichbar ist.
**Evidenz**:
```gdscript
func open() -> void:
    visible = true
    if not _built:
        push_error("[OptionsMenu] UI was not built ...")
        return
    _apply_loc()
    _refresh_ui()
    _switch_tab(0)
```
**Fix-Anweisung**:
1. 1. Am Ende von open() _tab_buttons[0].grab_focus() aufrufen. 2. Alternativ den zuletzt aktiven Tab fokussieren. 3. Falls ein Rebind-Dialog offen ist, Fokus auf den Cancel-Button setzen.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 4b5614e2-be12-45bc-9457-b4254be7dd49

#### [UIUX-10] ScrollContainer scrollt nicht mit Fokus mit  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:1011`
**Beschreibung**: Die programmatisch erzeugten ScrollContainer für die Tabs haben follow_focus nicht aktiviert. Tastaturnutzer können fokussierte Elemente außerhalb des sichtbaren Bereichs nicht sehen.
**Evidenz**:
```gdscript
func _make_tab_scroll(host: Control) -> ScrollContainer:
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    host.add_child(scroll)
    # Kein scroll.follow_focus = true
```
**Fix-Anweisung**:
1. 1. In _make_tab_scroll() scroll.follow_focus = true setzen. 2. Gleiches für victory_screen_controller.gd Zeile 120 prüfen und anpassen.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: 0537b268-65ec-4e82-939c-9aa0e82d4547

#### [UIUX-11] MMCHud: Damage-Floater auf 720p komplett außerhalb des Bildschirms  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/hud/MMCHud.gd:977`
**Beschreibung**: _spawn_floater positioniert das Label auf y=900. Bei einer 720p-Auflösung (1280×720) liegt der Floater 180 px unterhalb des sichtbaren Bereichs und ist unsichtbar.
**Evidenz**:
```gdscript
func _spawn_floater(text: String, color: Color) -> void:
    var lbl := Label.new()
    lbl.position = Vector2(70, 900)
    root.add_child(lbl)
    var tw := create_tween().set_parallel(true)
    tw.tween_property(lbl, "position:y", lbl.position.y - 72, 1.0)
```
**Fix-Anweisung**:
1. 1. Position relativ zur Viewport-Höhe berechnen: y = root.size.y * 0.85. 2. Oder einen dedizierten Container am unteren Rand mit Anchor-Bottom verwenden. 3. Tween-Ziel entsprechend dynamisch setzen.
**Risiko des Fixes**: Gering – Positionierungslogik ändert sich; visuelles Layout bleibt auf 1080p identisch.
**PMTool-Task-ID**: 3882097f-3ea6-4ece-a968-005f21fe2899

#### [UIUX-07] Szenenwechsel ohne Ladebildschirm oder Feedback  ·  severity: medium  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/ui/main_menu_controller.gd:266`
**Beschreibung**: Alle Szenenwechsel nutzen synchron get_tree().change_scene_to_file(). Bei größeren Szenen entsteht ein spürbarer Freeze ohne visuelles Feedback für den Nutzer.
**Evidenz**:
```gdscript
func _on_new_run_pressed() -> void:
    ...
    get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")
# Gleiches Muster in death_screen_controller.gd, victory_screen_controller.gd, ...
```
**Fix-Anweisung**:
1. 1. Ein LoadingScreen-Szene mit ProgressBar und „LADE…“-Text erstellen. 2. ResourceLoader.load_threaded_request() verwenden. 3. Während des Loads die LoadingScreen-Instanz über dem CanvasLayer anzeigen.
**Risiko des Fixes**: Mittel – Threading-Logik muss sauber abgebrochen werden können.
**PMTool-Task-ID**: 5ed1d879-b2f6-4e9c-b796-a441757b4eb8

#### [UIUX-12] OptionsMenu: HSlider-Grabber nur 6 px breit  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/options_menu_controller.gd:1180`
**Beschreibung**: Der programmatisch erzeugte Slider-Grabber ist ein 6×20-px-Texture. Bei hohen DPI-Werten oder auf Touchscreens ist das Zielelement extrem schmal und schwer zu treffen.
**Evidenz**:
```gdscript
func _make_grabber_texture(col: Color) -> ImageTexture:
    var img := Image.create(6, 20, false, Image.FORMAT_RGBA8)
    img.fill(col)
    return ImageTexture.create_from_image(img)
```
**Fix-Anweisung**:
1. 1. Grabber-Breite auf mindestens 16 px erhöhen. 2. Alternativ ein vertikales Strich-Paar mit zentralem Punkt verwenden, um die Breite visuell zu vergrößern, ohne den Track zu überdecken. 3. Touch-Area bleibt durch HSlider-Track gegeben.
**Risiko des Fixes**: Minimal.
**PMTool-Task-ID**: dbcf4a91-5374-420a-9d9b-0cb6c8425ffb

### Security (12)

#### [SEC-03] Debug-Overrides im Production-Build aktiv und nicht zurückgesetzt  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/run_manager.gd:67`
**Beschreibung**: Die Variablen debug_weapon_slots und debug_powerups werden in start_run() nicht zurückgesetzt. Die Aufrufe von apply_debug_overrides sind nicht durch OS.is_debug_build() geschützt. Ein Angreifer kann diese Werte setzen und beliebige Szenen laden.
**Evidenz**:
```gdscript
var debug_override_character: String = ""
var debug_weapon_slots: Array[String] = []
var debug_powerups: Array[Dictionary] = []

# arena_main.gd:91-92
if RunManager and (RunManager.debug_weapon_slots.size() > 0 or RunManager.debug_powerups.size() > 0):
    RunManager.apply_debug_overrides(player, _upgrade_manager)
```
**Fix-Anweisung**:
1. 1. Debug-Variablen in start_run() oder force_reset_run() leeren. 2. Aufrufe von apply_debug_overrides nur bei OS.is_debug_build() erlauben. 3. Weapon-IDs gegen eine Whitelist validieren.
**Risiko des Fixes**: Niedrig; einfache Guard-Clauses ohne Seiteneffekte.
**PMTool-Task-ID**: 259f7913-3ef6-4f77-8397-eee67893c6e0

#### [SEC-06] Hardcodierter interner API-Endpoint ohne Auth/TLS  ·  severity: high  ·  aufwand: S
**Datei**: `create_tasks.py:9`
**Beschreibung**: Das Skript enthält eine hartkodierte IP-Adresse und einen ungeschützten HTTP-Endpoint ohne TLS oder Authentifizierung. Bei Veröffentlichung des Repositories wird interne Infrastruktur preisgegeben.
**Evidenz**:
```gdscript
req = urllib.request.Request("http://100.115.61.30:8000/api/projects")
...
req = urllib.request.Request("http://100.115.61.30:8000/api/tasks", method="POST")
```
**Fix-Anweisung**:
1. 1. URL und Credentials in Umgebungsvariablen oder separate Config auslagern. 2. Config-Datei in .gitignore aufnehmen. 3. HTTPS erzwingen und API-Token verwenden.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: 1f76e925-c3e1-4105-be92-ddf055b460b6

#### [SEC-01] Savegame-Integrity-Check unvollständig und nie aufgerufen  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/core/meta_progression.gd:803`
**Beschreibung**: Der Integrity-Checksum deckt nur Highscores ab, nicht Währung, Unlocks oder Artefakte. verify_save_integrity wird nie aufgerufen. Spieler können Savegames manipulieren, ohne entdeckt zu werden.
**Evidenz**:
```gdscript
const _INTEGRITY_SALT: String = "MMC_S4V3_INT3GR1TY_2026"

func _compute_integrity_checksum() -> String:
    var payload := "%d|%d|%d|%d|%d|%d|%s" % [
        best_kills, best_level, int(best_damage),
        runs_completed, total_kills_all_time, ncpf_earned_total,
        _INTEGRITY_SALT
    ]
    return str(payload.hash())

func verify_save_integrity(cfg: ConfigFile) -> bool:
    var stored: String = str(cfg.get_value("integrity", "checksum", ""))
    ...
```
**Fix-Anweisung**:
1. 1. verify_save_integrity in load_progression direkt nach cfg.load aufrufen. 2. Alle persistierten Felder (meat_coins, unlocked_characters, unlocked_weapon_ids, artefakte) in den Hash aufnehmen. 3. Bei Integritätsverlust Savegame ablehnen und Backup laden.
**Risiko des Fixes**: Mittel; erfordert Neuformatierung der Saves oder Migration.
**PMTool-Task-ID**: df4aa6fc-3cf0-43c4-99dd-292a0cc3ae6d

#### [SEC-11] Steam Cloud Save ohne kryptographische Verifikation  ·  severity: high  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/core/meta_progression.gd:881`
**Beschreibung**: Heruntergeladene Cloud-Saves werden ohne kryptographische Signatur oder HMAC in die lokale Datei geschrieben. Ein Man-in-the-Middle oder kompromittierter Steam-Client könnte manipulierte Daten einschleusen.
**Evidenz**:
```gdscript
var cloud_data := SteamManager.cloud_read_file(CLOUD_FILENAME)
...
var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
file.store_string(cloud_data)
```
**Fix-Anweisung**:
1. 1. Cloud-Daten mit einem lokalen Secret oder Steam-App-Ticket signieren. 2. Nach Download Integrität und Authentizität prüfen. 3. Bei Verifikationsfehler lokalen Save bevorzugen.
**Risiko des Fixes**: Mittel; erfordert Änderung am Cloud-Sync-Protokoll.
**PMTool-Task-ID**: 763efa57-969f-4cb8-8e63-21cb14f90ca2

#### [SEC-04] Dynamisches Resource Loading ohne Pfad-Validierung  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/arena_main.gd:564`
**Beschreibung**: Waffen-Szenen werden mittels String-Interpolation geladen. Die weapon_id stammt aus einer Resource ohne Whitelist-Prüfung. Manipulierte .tres-Dateien ermöglichen Path-Traversal.
**Evidenz**:
```gdscript
var scene_path := "res://scenes/weapons/%s.tscn" % wd.weapon_id
var scene := load(scene_path) as PackedScene
```
**Fix-Anweisung**:
1. 1. Zentrale Weapon-ID-Whitelist einführen. 2. Vor dem load()-Aufruf prüfen, ob wd.weapon_id in der Whitelist enthalten ist. 3. Nur erlaubte Zeichen (alphanumerisch, Unterstrich) im ID zulassen.
**Risiko des Fixes**: Niedrig; klare Schnittstelle.
**PMTool-Task-ID**: 13895530-0cc7-44e1-8879-c5ca1d6535e9

#### [SEC-05] Externe Texture-Pfade ohne Validierung  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd:89`
**Beschreibung**: Der CharacterSelect lädt Texturen aus Pfaden, die in CharacterData-Ressourcen gespeichert sind. Es gibt keine Prüfung, ob die Pfade innerhalb des res://-Baums liegen.
**Evidenz**:
```gdscript
if data.spritesheet_path != "":
    var tex: Texture2D = load(data.spritesheet_path)
    if tex:
        SPRITESHEETS[data.character_id] = tex
```
**Fix-Anweisung**:
1. 1. Pfad auf res://assets/characters/ beschränken. 2. String.begins_with("res://assets/characters/") prüfen. 3. Optional: Hash der erwarteten Dateien hinterlegen.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: dce770f5-9e4f-454b-9024-a452dcb30f65

#### [SEC-07] Rekursives In-Place-Code-Injection-Skript ohne Backup  ·  severity: medium  ·  aufwand: S
**Datei**: `update_sfx.py:5`
**Beschreibung**: Das Skript durchsucht rekursiv GDScript-Dateien und schreibt Code in bestehende Funktionen. Es gibt keine Pfad-Validierung, Prüfsummen oder Backup-Mechanismen. Ein Angreifer könnte das Skript missbrauchen, um beliebige Dateien zu modifizieren.
**Evidenz**:
```gdscript
ui_files = glob.glob('meat-machine-cycle/scripts/ui/**/*.gd', recursive=True)
...
with open(fpath, 'w', encoding='utf-8') as f:
    f.writelines(new_lines)
```
**Fix-Anweisung**:
1. 1. Exakte Dateiliste statt glob verwenden. 2. Backup vor dem Schreiben erstellen. 3. Prüfsumme der Originaldatei verifizieren, bevor geschrieben wird.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: 55fb3ca8-ac0d-46ad-9fd5-a73215906093

#### [SEC-08] Path Traversal in SidecarLoader durch make_dir_recursive_absolute  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd:52`
**Beschreibung**: _ensure_parent_dir verwendet make_dir_recursive_absolute mit einem globalisierten Pfad. Ein manipulierter path-Parameter mit ../ könnte Verzeichnisse außerhalb des Projektroots erstellen.
**Evidenz**:
```gdscript
static func _ensure_parent_dir(path: String) -> void:
    var parent := path.get_base_dir()
    if parent == "":
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent))
```
**Fix-Anweisung**:
1. 1. Pfad auf res://data/biome_dashboard/ beschränken. 2. Prüfen, ob der globalisierte Pfad innerhalb des Projektroots liegt. 3. Ungültige Pfade ablehnen.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: 6e82c632-4553-47ca-a239-45b07109a589

#### [SEC-09] Unsichere Keybinding-Deserialisierung aus ConfigFile  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/settings_manager.gd:294`
**Beschreibung**: Custom Keybindings werden aus der ConfigFile gelesen und direkt als int gecastet. Es gibt keine Validierung, ob der Keycode ein gültiger Key ist. Ein manipuliertes settings.cfg kann ungültige Werte in die InputMap injizieren.
**Evidenz**:
```gdscript
for action in REMAPPABLE_ACTIONS:
    var kc: int = int(cfg.get_value("bindings", str(action), -1))
    if kc >= 0:
        _custom_bindings[action] = kc
        _apply_key_binding(action, kc)
```
**Fix-Anweisung**:
1. 1. Keycode gegen eine Whitelist erlaubter Keys validieren. 2. InputEventKey-Instanz mit dem Keycode erstellen und prüfen, ob sie gültig ist. 3. Ungültige Werte ignorieren und Defaults laden.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: 8bf0b748-6e78-4481-856d-31b260a54f86

#### [SEC-10] Beliebige Dateilektüre in BiomeRepository ohne Pfad-Einschränkung  ·  severity: medium  ·  aufwand: S
**Datei**: `meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd:280`
**Beschreibung**: Die Funktion _uses_destructible öffnet jede .gd-Datei in einem Verzeichnis und liest den gesamten Inhalt. Ein Symlink oder manipuliertes Dateisystem könnte beliebige Dateien einlesen.
**Evidenz**:
```gdscript
func _uses_destructible(path: String) -> bool:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    var text := f.get_as_text()
    return text.find("DestructibleDecoration.new()") >= 0
```
**Fix-Anweisung**:
1. 1. Nur Dateien in res://scripts/rooms/ und res://scripts/ zulassen. 2. Pfad auf erlaubtes Prefix prüfen. 3. Symlinks ignorieren, falls das Betriebssystem dies unterstützt.
**Risiko des Fixes**: Niedrig.
**PMTool-Task-ID**: 8e8683df-b754-40f9-a8f9-ae128f221081

#### [SEC-02] Hardcodierter Integrity-Salt im Quellcode  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/core/meta_progression.gd:803`
**Beschreibung**: Der Salt ist ein statischer String im Quellcode. Da der Hash-Algorithmus bekannt ist, kann ein Angreifer manipulierte Savegames mit gültigem Checksum generieren.
**Evidenz**:
```gdscript
const _INTEGRITY_SALT: String = "MMC_S4V3_INT3GR1TY_2026"
```
**Fix-Anweisung**:
1. Salt zur Laufzeit aus Geräte-/Account-spezifischen Werten ableiten (z.B. Steam-ID, Hardware-ID) oder kryptographische Signatur/HMAC verwenden.
**Risiko des Fixes**: Mittel; erfordert Änderung am Savegame-Format und Invalidierung alter Saves.
**PMTool-Task-ID**: eb355e86-8c24-4938-a168-bb8d2cfe2f6e

#### [SEC-12] Unsichere ConfigFile-Deserialisierung ohne Schema-Validierung  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/core/meta_progression.gd:647`
**Beschreibung**: load_progression deserialisiert Werte mit get_value und castet sie ad-hoc. Es gibt keine Schema-Validierung. Ein Angreifer kann unerwartete Typen oder Werte in das Savegame schreiben, die zu unvorhersehbarem Spielverhalten führen.
**Evidenz**:
```gdscript
var _version: int = int(cfg.get_value("save", "version", 1))
meat_coins = int(cfg.get_value("meta", KEY_COINS, 0))
var saved_weapons = cfg.get_value("meta", "unlocked_weapons", [])
```
**Fix-Anweisung**:
1. 1. Zentrale Schema-Validierung einführen (Dictionary mit erwarteten Typen). 2. Ungültige Werte zurückweisen und auf Defaults fallen lassen. 3. Typ-Check für Arrays durchführen.
**Risiko des Fixes**: Mittel.
**PMTool-Task-ID**: 9cf01be0-0374-4a40-948c-569473553d19

### Developer Experience (13)

#### [DX-02] Keine CONTRIBUTING.md vorhanden  ·  severity: critical  ·  aufwand: S
**Datei**: `N/A`
**Beschreibung**: Es gibt keine Datei, die Entwicklern erklärt, wie sie beitragen können. Branching-Modell, Commit-Conventions, Issue-Templates und PR-Richtlinien fehlen komplett. Dies verlangsamt Onboarding und führt zu inkonsistenten Beiträgen.
**Evidenz**:
```gdscript
find . -name "CONTRIBUTING.md" → keine Ergebnisse. Kein Verweis in README.md oder Master_Compendium.md.
```
**Fix-Anweisung**:
1. 1. CONTRIBUTING.md im Root erstellen. 2. Godot-Version, Branching (main/develop), Commit-Message-Beispiele, Test-Anforderungen und Style-Guide kurz beschreiben. 3. Verlinkung in README.md einfügen.
**Risiko des Fixes**: Minimal — reine Dokumentationsänderung.
**PMTool-Task-ID**: 02599745-73b4-406d-8238-31b2d48d459a

#### [DX-01] README.md ist leer — kein Quick-Start, keine Setup-Anleitung  ·  severity: critical  ·  aufwand: M
**Datei**: `README.md:1`
**Beschreibung**: Das Root-README enthält nur einen Verweis auf Master_Compendium.md. Es fehlen Projektbeschreibung, Godot-Version, Installations- und Build-Schritte vollständig. Neue Mitwirkende haben keinen Einstiegspunkt.
**Evidenz**:
```gdscript
# MMC

This repository documentation has been consolidated into [`Master_Compendium.md`](./Master_Compendium.md).

The original Markdown sources are archived under [`docs-archive/`](./docs-archive/).
```
**Fix-Anweisung**:
1. 1. README.md mit Projekt-Titel, Kurzbeschreibung, Screenshot/GIF und Badges erstellen. 2. Abschnitte 'Requirements' (Godot 4.6), 'Setup', 'Run in Editor', 'Run Tests', 'Contributing' hinzufügen. 3. Verweis auf Master_Compendium.md als 'Deep Dive' belassen.
**Risiko des Fixes**: Minimal — reine Dokumentationsänderung, keine Code-Änderung.
**PMTool-Task-ID**: 90b189f1-e20b-4f52-aa0f-7c11a7e467e2

#### [DX-03] Setup-Schritte fehlen komplett — Godot-Version nicht dokumentiert  ·  severity: high  ·  aufwand: S
**Datei**: `meat-machine-cycle/project.godot:16`
**Beschreibung**: Die Godot-Version (4.6) steht nur in project.godot. Nirgendwo ist dokumentiert, wie man das Projekt klont, öffnet und startet. Abhängigkeiten, empfohlene Editor-Einstellungen und Plattform-Requirements fehlen.
**Evidenz**:
```gdscript
config/features=PackedStringArray("4.6", "GL Compatibility")
```
**Fix-Anweisung**:
1. 1. In README.md einen 'Getting Started'-Abschnitt einfügen. 2. Godot 4.6 als Requirement nennen. 3. Schritte: repo klonen → Godot öffnen → 'Import' → F5 drücken. 4. Hinweis auf benötigte Addons (biome_dashboard, gdscript_test_agent) ergänzen.
**Risiko des Fixes**: Minimal — reine Dokumentationsänderung.
**PMTool-Task-ID**: a59efa77-6aa3-4ece-9fbb-bf3536f2fb6a

#### [DX-04] CI führt keine Tests aus — nur Compile-Check  ·  severity: high  ·  aufwand: M
**Datei**: `.github/workflows/build.yml:29`
**Beschreibung**: Die GitHub Actions Workflow führt nur einen GDScript-Compile-Check durch. Die 6 existierenden GDScript-Tests und 2 Python-Regressionstests werden nicht automatisch ausgeführt. Fehler schleichen sich unbemerkt ein.
**Evidenz**:
```gdscript
      - name: GDScript compile check
        run: |
          godot --headless --path meat-machine-cycle --check-only --quit 2>&1
```
**Fix-Anweisung**:
1. 1. Neuer Job-Schritt 'Run GDScript tests' hinzufügen. 2. Befehl: godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd. 3. Python-Tests mit python -m pytest oder python tests/bug_report_regressions.py ergänzen. 4. Job-Abhängigkeiten so definieren, dass Compile zuerst läuft.
**Risiko des Fixes**: Niedrig — erfordert nur Workflow-Änderung, kein Produktiv-Code.
**PMTool-Task-ID**: 87def37b-c9f7-4c5a-a378-5b756de576c4

#### [DX-05] headless_test.gd ist ein leerer Stub — kein echter Test-Runner  ·  severity: high  ·  aufwand: M
**Datei**: `meat-machine-cycle/scripts/tools/headless_test.gd:5`
**Beschreibung**: Das Skript, das als headloser Test-Entrypoint dient, gibt nur 'OK' aus und beendet sich sofort. Es führt keine Tests aus, liefert keinen Exit-Code bei Fehlern und ist in CI nicht referenziert. Der Dateiname ist irreführend.
**Evidenz**:
```gdscript
func _init() -> void:
	print("headless_test.gd: OK")
	quit(0)
```
**Fix-Anweisung**:
1. 1. headless_test.gd zu einem echten Discovery-Runner umbauen. 2. Rekursiv tests/ nach test_*.gd durchsuchen. 3. Jede gefundene Datei instanziieren und run() aufrufen. 4. Aggregierte Ergebnisse ausgeben und quit(1) bei Fehlern zurückgeben. 5. Oder: Datei löschen und run_tests.gd als zentralen Runner bewerben.
**Risiko des Fixes**: Niedrig — nur Tooling-Code, kein Gameplay-Code.
**PMTool-Task-ID**: b54ae569-852a-46c6-a188-11c550a931b3

#### [DX-06] Master_Compendium.md ist 32.137 Zeilen lang — unbrauchbar als Einstieg  ·  severity: high  ·  aufwand: L
**Datei**: `Master_Compendium.md:1`
**Beschreibung**: Das als zentrale Dokumentation beworbene Compendium ist riesig und besteht hauptsächlich aus alten Handover-Notizen. Es enthält keine navigierbare Struktur für neue Entwickler und verlangsamt das Auffinden relevanter Informationen drastisch.
**Evidenz**:
```gdscript
Total lines in file: 32137
## Table of Contents
...
## Session Handover — 2026-03-19 23:13
... (Dutzende alte Sessions)
```
**Fix-Anweisung**:
1. 1. Einen 'Developer Quick-Start'-Abschnitt an den Anfang verschieben. 2. Alte Handover-Notizen in docs-archive/ auslagern oder in ein separates Changelog-Dokument verschieben. 3. TOC mit Ankern verlinken. 4. Oder: README.md als primären Einstieg etablieren und Compendium als Archiv deklarieren.
**Risiko des Fixes**: Niedrig — nur Dokumentationsreorganisation, kein Code.
**PMTool-Task-ID**: 26a84ad9-45e6-4cc6-ba15-4987ab866110

#### [DX-10] .vscode/settings.json ist minimal — kein Debug-Launch, keine Extensions  ·  severity: medium  ·  aufwand: S
**Datei**: `.vscode/settings.json:1`
**Beschreibung**: Die VS Code-Konfiguration enthält nur den Godot-Binary-Pfad. Es fehlen Launch-Konfigurationen für das Debuggen, empfohlene Extensions (z.B. godot-tools, gdscript-formatter) und Workspace-Einstellungen für Einrückungen oder Linting.
**Evidenz**:
```gdscript
{
    "godotTools.editorPath.godot4": "/usr/bin/godot"
}
```
**Fix-Anweisung**:
1. 1. .vscode/extensions.json mit empfohlenen Extensions (geequlim.godot-tools, Scony/godot-gdscript-toolkit) erstellen. 2. .vscode/launch.json mit Konfigurationen für 'Debug Game', 'Debug Current Scene', 'Run Tests' hinzufügen. 3. settings.json um Formatierungsregeln (Einrückung 4 Spaces, Trim Trailing Whitespace) ergänzen.
**Risiko des Fixes**: Minimal — nur IDE-Konfiguration.
**PMTool-Task-ID**: 73f40842-7a41-4521-b159-7e8c7bf1dea2

#### [DX-11] Python-Tools haben keine requirements.txt oder pyproject.toml  ·  severity: medium  ·  aufwand: S
**Datei**: `tools/convert_cards.py:1`
**Beschreibung**: Im Root-Verzeichnis existieren Python-Skripte (analyze.py, convert_cards.py, create_tasks.py), aber keine Abhängigkeitsdatei. Neue Entwickler wissen nicht, welche Pakete installiert sein müssen, um die Tools auszuführen.
**Evidenz**:
```gdscript
ls tools/ → convert_cards.py
ls *.py → analyze.py, analyze_symbols.py, analyze_telemetry.py, create_tasks.py
find . -name "requirements.txt" oder "pyproject.toml" → keine Ergebnisse.
```
**Fix-Anweisung**:
1. 1. requirements.txt im Root oder tools/-Verzeichnis erstellen. 2. Alle importierten Pakete in den Python-Skripten identifizieren und eintragen. 3. Optional pyproject.toml mit [project.dependencies] und einem [project.scripts]-Abschnitt für CLI-Entrypoints hinzufügen.
**Risiko des Fixes**: Minimal — reine Tooling-Dokumentation.
**PMTool-Task-ID**: aa4cf407-01ba-40d4-abb3-56d882b6fc09

#### [DX-09] GDScript Test-Agent ist manuell — kein CI-Integration, keine Batch-Ausführung  ·  severity: medium  ·  aufwand: M
**Datei**: `meat-machine-cycle/addons/gdscript_test_agent/agent_dock.gd:1`
**Beschreibung**: Das Editor-Plugin ermöglicht zwar das manuelle Prüfen einzelner Skripte, unterstützt aber keine Batch-Ausführung über alle Skripte hinweg. Es ist nicht in CI integriert und speichert nur den Godot-Pfad, nicht den Projekt-kontext.
**Evidenz**:
```gdscript
var _godot_path_edit: LineEdit
var _script_path_edit: LineEdit
...
_run_button.text = "Check (--check-only)"
```
**Fix-Anweisung**:
1. 1. 'Check All'-Button zum Plugin hinzufügen, der rekursiv alle .gd-Dateien prüft. 2. Ausgabe als Datei speichern (user://test_agent_results.txt). 3. CLI-Modus ermöglichen: godot --headless --script agent_dock.gd --batch-check. 4. Oder Plugin durch Standard-Tooling (z.B. gdlint) ergänzen.
**Risiko des Fixes**: Niedrig — nur Editor-Plugin, kein Gameplay-Code.
**PMTool-Task-ID**: 522c132b-572a-4485-abff-ccd46d902da3

#### [DX-07] Test-Framework ist ad-hoc — kein Standard-Runner, keine Coverage  ·  severity: medium  ·  aufwand: L
**Datei**: `meat-machine-cycle/tests/biome_dashboard/run_tests.gd:1`
**Beschreibung**: Tests werden über individuelle SceneTree-Skripte ausgeführt, die jeweils ihre eigene Discovery-Logik implementieren. Es gibt kein einheitliches Assert-Framework, keine Code-Coverage und keinen einfachen Befehl, um alle Tests zu starten.
**Evidenz**:
```gdscript
extends SceneTree
## Invoke with: godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
**Fix-Anweisung**:
1. 1. Einen zentralen Test-Runner in tests/run_all.gd erstellen. 2. Dieser sollte alle Unterverzeichnisse nach run_tests.gd oder test_*.gd durchsuchen und ausführen. 3. Einheitliches Ausgabeformat (z.B. TAP oder JUnit-XML) für CI definieren. 4. Optional: GUT (Godot Unit Test) Addon evaluieren.
**Risiko des Fixes**: Mittel — erfordert Refactoring existierender Test-Skripte, aber kein Produktiv-Code.
**PMTool-Task-ID**: 0904829f-816f-42e2-9b07-9478047d5a80

#### [DX-08] Logging ist extrem dünn — nur 97 Log-Statements in 310 Skripten  ·  severity: medium  ·  aufwand: L
**Datei**: `meat-machine-cycle/scripts/core/gamepad_manager.gd:101`
**Beschreibung**: In 310 GDScript-Dateien gibt es nur 97 Vorkommen von print, push_error oder push_warning. Bei Fehlern im Spiel (z.B. im Run-Manager oder Meta-Progression) fehlen diagnostische Logs, was Remote-Debugging und Bug-Reproduktion massiv erschwert.
**Evidenz**:
```gdscript
push_warning("GamepadManager: Gamepad verbunden — " + Input.get_joy_name(device_id))
```
**Fix-Anweisung**:
1. 1. Eine zentrale Logger-Klasse erstellen (z.B. scripts/core/logger.gd) mit Leveln (DEBUG, INFO, WARN, ERROR). 2. Kritische Systeme (run_manager, meta_progression, game_manager) mit Entry/Exit-Logs versehen. 3. In Entwicklungs-Builds verbose logging ermöglichen, in Release-Builds reduzieren.
**Risiko des Fixes**: Niedrig — reine Ergänzung, kein bestehendes Verhalten geändert.
**PMTool-Task-ID**: 9a732029-1a9b-47a1-b7de-9f93cbba78a2

#### [DX-12] 19 von 2.569 Funktionen haben keinen Return-Type-Hint  ·  severity: low  ·  aufwand: S
**Datei**: `meat-machine-cycle/scripts/core/run_manager.gd:1`
**Beschreibung**: Der Type-Hint-Coverage ist mit ~99% sehr hoch. Die verbleibenden 19 Funktionen ohne Return-Type sind meist Signal-Handler oder Callbacks. Dies ist ein positives Beispiel, sollte aber auf 100% angehoben werden, um Compiler-Warnungen zu vermeiden.
**Evidenz**:
```gdscript
find meat-machine-cycle/scripts -name '*.gd' -exec grep -Hn 'func .* ->' {} \; | wc -l → 2550
find meat-machine-cycle/scripts -name '*.gd' -exec grep -Hn 'func ' {} \; | wc -l → 2569
```
**Fix-Anweisung**:
1. 1. Die 19 Funktionen ohne Return-Type identifizieren (grep -r 'func ' ohne '->'). 2. Für void-Funktionen '-> void' hinzufügen. 3. Für Variant-Rückgaben '-> Variant' explizit annotieren. 4. In CI ein Linter-Step (z.B. gdlint) einführen, der fehlende Type-Hints als Fehler behandelt.
**Risiko des Fixes**: Minimal — nur Annotationen, kein Verhaltenswechsel.
**PMTool-Task-ID**: 3e225fab-39fc-4050-ab27-f22495376b54

#### [DX-13] CI-Workflow hat kein Timeout und keine Test-Artifacts  ·  severity: low  ·  aufwand: S
**Datei**: `.github/workflows/build.yml:29`
**Beschreibung**: Der CI-Job hat kein explizites Timeout und speichert bei Fehlschlag keine Logs als Artifacts. Bei einem hängenden Godot-Import-Schritt läuft der Job 6 Stunden (GitHub-Default). Fehlerhafte Ausgaben gehen verloren, wenn der Runner terminiert.
**Evidenz**:
```gdscript
      - name: GDScript compile check
        run: |
          godot --headless --path meat-machine-cycle --check-only --quit 2>&1
```
**Fix-Anweisung**:
1. 1. 'timeout-minutes: 10' auf Job-Ebene hinzufügen. 2. Bei Fehlschlag Ausgabe in eine Datei umleiten und als Artifact hochladen (actions/upload-artifact). 3. Import-Step mit timeout 120 ist vorhanden, aber nicht auf Job-Ebene redundiert.
**Risiko des Fixes**: Minimal — reine CI-Konfiguration.
**PMTool-Task-ID**: 3617c594-4282-4da7-a9b1-2415d567043e

### Wildcard (12)

#### [WILD-01] ElevenLabs API-Key im Klartext in generate_sfx.js committed  ·  severity: critical  ·  aufwand: S
**Datei**: `meat-machine-cycle/generate_sfx.js:9`
**Beschreibung**: Ein gültig aussehender ElevenLabs-API-Key liegt im Klartext in einer versionierten JS-Datei. Jeder mit Repo-Zugriff kann den Key missbrauchen. Der Key muss sofort widerrufen und aus der Git-History entfernt werden.
**Evidenz**:
```gdscript
const API_KEY = 'sk_78a8c200ab4be0cc85ee4d980bc87faad34b73d180b8789a';
// ...
const options = {
  hostname: 'api.elevenlabs.io',
  path: '/v1/sound-generation',
  method: 'POST',
  headers: {
    'xi-api-key': API_KEY,
    'Content-Type': 'application/json',
    'Content-Length': Buffer.byteLength(body),
  },
};
```
**Fix-Anweisung**:
1. 1. API-Key bei ElevenLabs widerrufen. 2. Key aus Datei entfernen und stattdessen aus Umgebungsvariable lesen. 3. `git filter-repo` oder BFG Repo-Cleaner nutzen, um Key aus der gesamten Git-History zu entfernen. 4. Neue .env.example im Root anlegen und `*.env` in .gitignore aufnehmen.
**Risiko des Fixes**: Niedrig, solange der Key sofort widerrufen wird. Git-History-Rewrite erfordert force-push auf main und Koordination.
**PMTool-Task-ID**: ff7c184b-8c95-4296-8004-22084d22548e

#### [WILD-02] Fehlende LICENSE-Datei im Repository-Root  ·  severity: high  ·  aufwand: S
**Datei**: `README.md:1`
**Beschreibung**: Es gibt keine LICENSE, COPYING oder LIZENZ-Datei im Root. Rechtlich ist die Codebasis damit urheberrechtlich geschützt, aber ohne explizite Lizenz können Externe weder forken noch contribuieren. Das blockiert Open-Source-Community-Wachstum und birgt Compliance-Risiken bei zukünftiger Distribution.
**Evidenz**:
```gdscript
# MMC

This repository documentation has been consolidated into [`Master_Compendium.md`](./Master_Compendium.md).

The original Markdown sources are archived under [`docs-archive/`](./docs-archive/).
```
**Fix-Anweisung**:
1. 1. Lizenz wählen (z. B. MIT, GPL-3.0, proprietary). 2. LICENSE-Datei im Root anlegen. 3. Lizenz-Hinweis in README.md und project.godot ergänzen. 4. Bei proprietärer Lizenz: CONTRIBUTING.md mit Contributor License Agreement (CLA) anlegen.
**Risiko des Fixes**: Sehr niedrig. Rechtliche Klarheit wird sofort geschaffen.
**PMTool-Task-ID**: a24134aa-ab8e-41a6-9f3f-a94ef2422d51

#### [WILD-03] backup/ Ordner mit 141 MB Binärdateien versioniert  ·  severity: high  ·  aufwand: M
**Datei**: `backup/AeogoPixellated-Regular.ttf:1`
**Beschreibung**: Der backup/-Ordner enthält 141 MB an Videos, ZIPs, PNGs und Font-Dateien und ist nicht in .gitignore ausgeschlossen. Das verlangsamt Clones massiv, erhöht Speicherkosten und kann Lizenzprobleme bei den enthaltenen Fonts verursachen.
**Evidenz**:
```gdscript
141M	backup/
-rw-r--r--  1 ... 26184 ... AeogoPixellated-Regular.ttf
-rw-r--r--  1 ... 15229298 ... MMC_Backgroundvideo1.mp4
-rw-r--r--  1 ... 17133420 ... MMC_Backgroundvideo2.mp4
```
**Fix-Anweisung**:
1. 1. `backup/` in Root-.gitignore eintragen. 2. `git rm -r --cached backup/` ausführen. 3. Prüfen, ob Font-Dateien lizenziert sind und ggf. durch verlinkte Quellen ersetzen. 4. Große Dateien mittels `git filter-repo` aus der History entfernen, um Repo-Größe zu reduzieren.
**Risiko des Fixes**: Niedrig bis mittel. Daten gehen nicht verloren, da sie lokal erhalten bleiben. Git-History-Rewrite erfordert Koordination im Team.
**PMTool-Task-ID**: 0dd53988-2f98-4fcd-9c34-9aee83161008

#### [WILD-05] Generator-Skripte mit hartcodierten absoluten Pfaden  ·  severity: medium  ·  aufwand: S
**Datei**: `generate_powerup_cards.py:11`
**Beschreibung**: generate_powerup_cards.py und generate_weapon_cards.py enthalten hartcodierte absolute Pfade (`/home/itiger013/...`). Sie funktionieren nur auf einem einzigen Entwickler-Rechner und brechen auf anderen Maschinen sofort ab.
**Evidenz**:
```gdscript
BASE = "/home/itiger013/Dokumente/Github/MMC/meat-machine-cycle"
CARDS_DIR = f"{BASE}/assets/ui/powerups/sliced/cards"
ICONS_DIR = f"{BASE}/assets/ui/powerups/sliced/icons"
```
**Fix-Anweisung**:
1. 1. `BASE` durch `pathlib.Path(__file__).resolve().parent / "meat-machine-cycle"` ersetzen. 2. Gleiches für generate_weapon_cards.py anwenden. 3. Skripte auf einem sauberen Clone testen. 4. Optional: argparse-Unterstützung für benutzerdefinierte Ausgabepfade hinzufügen.
**Risiko des Fixes**: Niedrig. Nur Pfadlogik ändert sich, keine Inhaltsänderung.
**PMTool-Task-ID**: bb9b9378-797b-449d-9919-c3a40f8ef737

#### [WILD-06] Python-Tools ohne requirements.txt oder pyproject.toml  ·  severity: medium  ·  aufwand: S
**Datei**: `analyze.py:1`
**Beschreibung**: Im Repository liegen mehrere Python-Skripte (analyze.py, analyze_telemetry.py, generate_*.py, update_sfx.py), aber es gibt keine dokumentierten Abhängigkeiten. Neue Entwickler wissen nicht, welche Packages (PIL, numpy) installiert sein müssen.
**Evidenz**:
```gdscript
# Tools im Root:
# analyze.py, analyze_symbols.py, analyze_telemetry.py,
# create_tasks.py, generate_powerup_cards.py, generate_weapon_cards.py,
# index_mmc.py, update_sfx.py, tools/convert_cards.py

# Keine requirements.txt, keine pyproject.toml, keine setup.py sichtbar.
```
**Fix-Anweisung**:
1. 1. `requirements.txt` im Root anlegen mit mindestens `Pillow`, `numpy`, `requests`. 2. Optional `pyproject.toml` mit `[project.dependencies]` und `[project.scripts]` erstellen. 3. README.md mit `pip install -r requirements.txt` ergänzen. 4. CI-Job hinzufügen, der Python-Skripte auf Syntaxfehler prüft.
**Risiko des Fixes**: Niedrig. Reine Dokumentation/Metadaten-Änderung.
**PMTool-Task-ID**: 3ed82998-8d06-4725-b774-abc22db25620

#### [WILD-07] generate_powerup_cards.py: doppelte Keys + falsches Icon-Mapping  ·  severity: medium  ·  aufwand: S
**Datei**: `generate_powerup_cards.py:55`
**Beschreibung**: Im ICON_MAP-Dictionary sind `bio_expansion_l` und `magnet_spule_m` doppelt belegt bzw. falsch zugeordnet. Python überschreibt den ersten Eintrag stillschweigend, sodass `magnet_spule_m` fälschlich das `magnet_spule_l.png`-Icon verwendet.
**Evidenz**:
```gdscript
    "magnet_spule_m":        "powerup_icon_magnet_spule_l.png",
    "magnet_spule_l":        "powerup_icon_magnet_spule_l.png",
    ...
    "bio_expansion_l":       "powerup_icon_bio_expansion_l.png",
    ...
    "bio_expansion_l":       "powerup_icon_bio_expansion_l.png",
```
**Fix-Anweisung**:
1. 1. Doppelten `bio_expansion_l`-Eintrag entfernen. 2. `magnet_spule_m` auf korrektes `powerup_icon_magnet_spule_m.png` ändern. 3. Skript ausführen und generierte Karten visuell verifizieren. 4. Unit-Test hinzufügen, der prüft, dass ICON_MAP-Keys eindeutig sind und alle referenzierten PNGs existieren.
**Risiko des Fixes**: Niedrig. Bugfix ohne Seiteneffekte.
**PMTool-Task-ID**: 995be6d3-9068-443d-a42e-50283bb639ef

#### [WILD-04] Master_Compendium.md 1.4 MB und nicht automatisch aktuell  ·  severity: medium  ·  aufwand: M
**Datei**: `Master_Compendium.md:1`
**Beschreibung**: Das 1.4 MB große Master_Compendium.md wurde am 2026-04-22 generiert und ist seit dem massiven Swarm-Audit vom 2026-05-05 veraltet. Ohne Automatisierung verrottet die zentrale Dokumentation schnell und irreführt neue Agenten.
**Evidenz**:
```gdscript
---
title: 'Master_Compendium'
category: 'external'
created_at: '2026-04-22T07:02:00.649997585+00:00'
updated_at: '2026-04-22T07:28:08.883402088+00:00'
tags: []
---
```
**Fix-Anweisung**:
1. 1. Build-Skript schreiben, das Master_Compendium.md aus docs/, .claude/ und README.md neu generiert. 2. Skript in CI integrieren, das bei PRs einen Diff-Check macht. 3. Alternativ: Datei löschen und stattdessen auf die modularen Quelldateien verweisen, um Single-Point-of-Failure zu vermeiden.
**Risiko des Fixes**: Niedrig. Automatisierung reduziert manuellen Pflegeaufwand langfristig.
**PMTool-Task-ID**: f1fb0592-8676-47c5-9b4f-33e90b520d10

#### [WILD-08] CI führt nur Compile-Check, keine automatisierten Tests  ·  severity: medium  ·  aufwand: M
**Datei**: `.github/workflows/build.yml:37`
**Beschreibung**: Die GitHub Actions Pipeline prüft nur, ob das Godot-Projekt kompiliert. Es laufen keine GDScript-Unit-Tests, keine Regressionstests und keine Statische-Analyse-Tools. Das führt dazu, dass Runtime-Bugs erst spät oder nie entdeckt werden.
**Evidenz**:
```gdscript
      - name: GDScript compile check
        run: |
          godot --headless --path meat-machine-cycle --check-only --quit 2>&1
          EXIT=$?
          if [ $EXIT -ne 0 ]; then
            echo "::error::GDScript compile check failed (exit $EXIT)"
            exit $EXIT
          fi
          echo "Compile check passed."
```
**Fix-Anweisung**:
1. 1. `gdscript_test_agent`-Addon in CI aktivieren: `godot --headless --path meat-machine-cycle --script tests/biome_dashboard/run_tests.gd`. 2. Python-Regressionstests (`bug_report_regressions.py`, `glitch_404_regressions.py`) in CI integrieren. 3. Optional: `gdlint` oder `godot-script-validator` als Lint-Schritt hinzufügen. 4. CI-Status-Badge in README.md einbinden.
**Risiko des Fixes**: Niedrig. CI-Erweiterung ohne Einfluss auf Produktivcode.
**PMTool-Task-ID**: 3102673b-c1ac-45c4-8f57-3aaf35bf4078

#### [WILD-09] Kein zentraler Abgleich zwischen improvementplan.md und swarm_audit  ·  severity: medium  ·  aufwand: M
**Datei**: `improvementplan.md:1`
**Beschreibung**: Es existieren zwei umfangreiche Audit-Dokumente (`improvementplan.md` vom 2026-04-30 und `swarm_improvement_2026-05-05.md` vom 2026-05-05), aber kein zentrales Tracking, welche Findings bereits umgesetzt, verworfen oder verschoben wurden. Das führt zu doppelter Arbeit und vergessenen Fixes.
**Evidenz**:
```gdscript
# Improvement Plan — MMC — 2026-04-30 (31 findings)
# Swarm Improvement Plan — 2026-05-05 (42 confirmed findings)
# Keine zentrale Task-Liste oder Projekt-Board-Datei, die beide verknüpft.
```
**Fix-Anweisung**:
1. 1. Eine `audit_tracking.md` anlegen mit Tabellen für ID, Status (offen/erledigt/abgelehnt), Commit-Hash, Verantwortlicher. 2. Oder GitHub Issues für jedes Critical/High-Finding erstellen und mit Labels versehen. 3. Regelmäßiges Weekly-Review der offenen Findings einführen. 4. Alte `audit_results.txt` löschen oder archivieren, um Verwirrung zu vermeiden.
**Risiko des Fixes**: Niedrig. Reine Organisations-/Prozessänderung.
**PMTool-Task-ID**: 94358106-9a94-4646-8fc7-8896de5550a7

#### [WILD-10] Verwaiste leere Agenten-Ordner im Repository  ·  severity: low  ·  aufwand: S
**Datei**: `.codex/:1`
**Beschreibung**: Mehrere Agenten-Verzeichnisse (.codex, .gemini, .jules, .Jules, .kimi, .superpowers) sind nahezu leer oder enthalten nur Stub-Dateien. Sie verunreinigen die Verzeichnisstruktur und verwirren neue Entwickler.
**Evidenz**:
```gdscript
drwxr-xr-x  .codex/        (leer außer .skills/)
drwxr-xr-x  .gemini/       (leer außer .skills/)
drwxr-xr-x  .jules/        (0 Bytes)
drwxr-xr-x  .Jules/        (0 Bytes)
drwxr-xr-x  .kimi/         (leer außer .skills/)
drwxr-xr-x  .superpowers/  (leer außer brainstorm/)
```
**Fix-Anweisung**:
1. 1. Leere oder ungenutzte Verzeichnisse löschen. 2. Falls Agenten-Skills benötigt werden: ein einziges `.agents/` oder `.skills/`-Verzeichnis als Single-Source-of-Truth etablieren. 3. .gitignore aktualisieren, um zukünftige Agenten-Stubs automatisch zu ignorieren. 4. README.md mit Abschnitt "Agent Workspace Conventions" ergänzen.
**Risiko des Fixes**: Niedrig. Nur Dateisystem-Bereinigung.
**PMTool-Task-ID**: 09ac633b-507f-4494-ab17-9528956a638b

#### [WILD-11] Duplizierte task_ids.json in Root und meat-machine-cycle/  ·  severity: low  ·  aufwand: S
**Datei**: `task_ids.json:1`
**Beschreibung**: Es existieren zwei `task_ids.json`-Dateien mit unterschiedlichem Inhalt. Das führt zu Divergenz-Risiko: Agenten könnten unterschiedliche IDs verwenden, je nachdem welche Datei sie lesen.
**Evidenz**:
```gdscript
# Root task_ids.json (10 Einträge)
# meat-machine-cycle/task_ids.json (unbekannter Inhalt, andere Pfad-Ebene)
```
**Fix-Anweisung**:
1. 1. Inhalt beider Dateien vergleichen und konsolidieren. 2. Nur eine Datei beibehalten (empfohlen: Root). 3. Die andere löschen oder durch Symlink ersetzen. 4. Alle Skripte, die task_ids.json laden, auf den neuen einheitlichen Pfad umstellen.
**Risiko des Fixes**: Niedrig. Klare Datenkonsolidierung ohne Code-Logik-Änderung.
**PMTool-Task-ID**: e7755c7e-2009-4a38-8e1f-99834f05f4aa

#### [WILD-12] entities.json scheint verwaist und ungenutzt  ·  severity: low  ·  aufwand: S
**Datei**: `entities.json:1`
**Beschreibung**: Die Datei entities.json enthält nur eine leere `people`-Liste und einige Projektbezeichner. Es gibt keinen erkennbaren Code, der diese Datei einliest oder aktualisiert. Sie verrottet im Repository.
**Evidenz**:
```gdscript
{
  "people": [],
  "projects": [
    "Code",
    "Boss",
    ...
  ]
}
```
**Fix-Anweisung**:
1. 1. Prüfen, ob ein Tool oder Skript entities.json konsumiert. 2. Falls nein: Datei löschen. 3. Falls ja: Dokumentation in README.md ergänzen und ein Update-Skript bereitstellen. 4. Alternativ in `docs-archive/` verschieben, falls historisch relevant.
**Risiko des Fixes**: Minimal. Löschung ist reversibel durch Git-History.
**PMTool-Task-ID**: 5f88fede-99b5-4be7-8e0e-b79be624562f

## Priorisierte Roadmap

| Rang | ID | Titel | Severity | Aufwand | PMTool-ID |
|------|----|-------|----------|---------|-----------|
| 1 | BUG-01 | main.gd _on_victory dereferenziert RunManager vor ... | critical | S | 040c9364-a096-4fdb-aef7-257c26c2ea76 |
| 2 | PERF-04 | MMC_neon_glow.gdshader: 96 Texture-Lookups pro Fra... | critical | S | 09b1ff0f-d649-47f1-b323-c47e09842035 |
| 3 | STAB-01 | main.gd: EventBus-Signale bleiben bei Szenenwechse... | critical | S | 84d860d5-7751-4933-89cf-49e463bd3e03 |
| 4 | STAB-02 | arena_main.gd: EventBus-Leak bei Tod und Victory | critical | S | a86921f4-2b43-445e-b7de-d7934a3bc3b4 |
| 5 | STAB-03 | wave_arena_main.gd: EventBus-Leak in Basis aller W... | critical | S | 17721044-086d-4a66-8790-14ca78e29af5 |
| 6 | SPD-02 | Komplexe Options-Szene als Autoload instanziiert | critical | S | b5584e37-de08-4c44-a29c-57fbc1797249 |
| 7 | SPD-07 | 1374 von 1571 Texturen nutzen Lossless-Kompression | critical | S | 979ca4f4-52ce-4694-aae4-9be47a296715 |
| 8 | UIUX-01 | CyberButton: Kein visueller Focus-Indikator bei Ta... | critical | S | 41fb655b-cde7-4319-8464-eaeb1457d47f |
| 9 | UIUX-02 | OptionsMenu: Tab-Buttons haben transparenten Focus... | critical | S | 13274c38-385f-4634-8f07-944144c06fdc |
| 10 | DX-02 | Keine CONTRIBUTING.md vorhanden | critical | S | 02599745-73b4-406d-8238-31b2d48d459a |
| 11 | WILD-01 | ElevenLabs API-Key im Klartext in generate_sfx.js ... | critical | S | ff7c184b-8c95-4296-8004-22084d22548e |
| 12 | BUG-02 | ceo_mech.gd Tween-Kill hängt Coroutines für immer ... | critical | M | 9fe7c4fa-3df8-4a3f-8aa5-d2a21f20bfb3 |
| 13 | PERF-01 | MMCHud DirectionIndicators: queue_redraw() jeden F... | critical | M | ad7ca8e6-9de3-4b09-b3cc-56d58ab255e5 |
| 14 | SPD-01 | 19 Autoloads blockieren sequentiellen Startup | critical | M | 7be961da-8cbe-4245-a5bb-f76c58bc295d |
| 15 | SPD-03 | ArenaBootstrap preloaded 43 Waffen + 13 Charaktere | critical | M | 36804e65-badb-4117-8160-e31c60f5b837 |
| 16 | ARCH-02 | Zwei parallele HUD-Implementierungen aktiv (hud_co... | critical | M | ff3bedc6-871d-4add-9a45-e26344c5ef3c |
| 17 | ELEG-01 | MetaProgression: 7 identische buy_* Methoden + 7 r... | critical | M | 9670e271-3ff8-4a0d-949f-45e5fcccf915 |
| 18 | DX-01 | README.md ist leer — kein Quick-Start, keine Setup... | critical | M | 90b189f1-e20b-4f52-aa0f-7c11a7e467e2 |
| 19 | BUG-03 | arena_main.gd Victory-Timer hängt bei pausiertem S... | high | S | 62809949-4379-4ea0-914a-b74926d429bc |
| 20 | BUG-04 | meta_progression.gd ruft verify_save_integrity nie... | high | S | 17ab0e4f-7138-4b01-a81c-a0fa95b497b7 |
| 21 | LOG-01 | Achievement ALL_CHARS fehlen 3 spielbare Charakter... | high | S | e32b7fa4-a01d-4c0d-acfb-b93d95902828 |
| 22 | LOG-02 | XP-Gem-Drops steigen mit Schwierigkeit statt zu si... | high | S | f6df3e55-8722-4004-8abf-45e1b80d4b24 |
| 23 | LOG-03 | Event-Raum: inkonsistente HP-Clamping-Grenzen Quiz... | high | S | 2ea76e17-4ecb-42aa-9f23-6dd5924e5d45 |
| 24 | PERF-02 | CharacterController: z_index-Update bei jeder Tran... | high | S | 5b5e64cd-dfc2-4983-914c-eedff6bb6001 |
| 25 | STAB-04 | UpgradeManager: 8 EventBus-Signale ohne Disconnect... | high | S | 2b74a781-7747-4faa-a295-31ad1960a872 |
| 26 | STAB-05 | RoomManager: EventBus.enemy_killed leak pro Raum | high | S | a68b2e8a-637f-4b8b-8414-26a0669a33c7 |
| 27 | STAB-06 | ServerCloudBoss: Line2D-Beams werden bei nicht-Tod... | high | S | 1f9db266-bdd1-4544-841a-fa9250a2c31c |
| 28 | ELEG-02 | OptionsMenu: Toggle-Lambda dupliziert `_sync_toggl... | high | S | a313ec4d-0447-4858-a38e-cad99ace9021 |
| 29 | ELEG-04 | Cross-File: Cyber-Terminal-Palette in ≥3 Dateien d... | high | S | c01042b1-9406-413b-9f64-4fc4be989aba |
| 30 | ELEG-05 | OptionsMenu: Slider-Prozent-Callback 5x identisch ... | high | S | ce44c341-049e-4f7a-8433-d213dc783810 |

## Anhang A — Nicht angelegte PMTool-Tasks (Fehlerprotokoll)
*Keine Fehlschläge — alle 136 Tasks wurden erfolgreich angelegt.*

## Anhang B — Agenten-Output-Rohdaten (gekürzt)
*Siehe `.audit/findings_raw_2026-05-06.json` für die vollständigen maschinenlesbaren Rohdaten aller 11 Agenten.*
# Server-Room Boss-Features Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans / subagent-driven-development. Steps use `- [ ]` tracking.

**Goal:** Animierte Sprites + Verbund-Aura (DR + Sichtlinien) + Revive-Schild + Kühlfluid-Slow-Zonen für die 3 Server-Rack-Bosse (Biom 02).

**Architecture:** Bosse sind `ServerRackBoss` (extends `EnemyBase`), Triplex-Spawn in `server_room_main.gd`. DR über neuen `aura_damage_multiplier` (EnemyBase), koordiniert von neuem `BossLinkAura`-Node. Revive über `revive_handler`-Callable in `HealthComponent`. Zone erbt `AOEZoneBase`.

**Tech Stack:** Godot 4 / GDScript. Headless-Tests (`tools/run_tests.gd`-Muster).

**Spec:** `UMBRA-Notes/DDs/MMC/2026-06-06-server-boss-features.md`

---

## Stufe 1 — Animierte Boss-Sprites

**Files:** Modify 3 Scenes in `scenes/enemies/02_server_room/`. Sheets liegen bereits in `assets/biomes/02_server_room/enemies/bosses/mainframe_cluster/`.

Mapping & Format (alle Frames 455×256):
- `server_rack_kuehlsystem.tscn` ← `sr_boss_kuehlaggregat_5x5_20frames_spritesheet.png` (hf=5, vf=5, total=20)
- `server_rack_speicher.tscn` ← `sr_boss_hochspannungsrelais_5x4_18frames_last2_empty.png` (hf=5, vf=4, total=18)
- `server_rack_prozessor.tscn` ← `sr_boss_redundanzserver_4x4_15frames_spritesheet.png` (hf=4, vf=4, total=15)

- [ ] **Import + UIDs holen:** `godot --headless --path . --import`, dann UIDs aus den `.png.import`.
- [ ] **Scale messen pro Boss:** Figur-Höhe in einer 455×256-Zelle messen (Python/PIL); `neue_scale = alte_scale × (alte_textur_höhe) / (figur_höhe/256 × 256)`. Ziel: On-Screen-Höhe ≈ alter Sprite. Alte Scales: kuehlsystem 0.4484, speicher 0.4018, prozessor 0.3881.
- [ ] **Pro Scene umbauen** (Muster wie Trash-Gegner, verifiziert): ext_resource Textur→neues Sheet+uid, Sprite-Node `hframes`/`vframes`/`frame=0`/`hover_loop_sprite.gd`/`default_flip_h=false`/`loop_fps=8.0`/`pause_when_idle=false`/`total_frames=<N>`, scale neu. **Achtung:** Sprite-Node behält evtl. Boss-spezifische Properties — nur Textur/Script/anim-Felder ändern.
- [ ] **Verify:** headless load-Check (hframes/vframes/total korrekt, Scene lädt). Boss-`_glitch_flash`/`_get_base_modulate` unberührt.
- [ ] **Commit:** `feat(server-boss): animierte Sprites für die 3 Mainframe-Racks`

## Stufe 2 — Synth-Boot-Sound

**Files:** Create `assets/sfx/bosses/02_server_room/boss_server_reboot.mp3`; Modify `scripts/core/sfx_manager.gd`.

- [ ] **Sound generieren (ffmpeg):** Aufsteigende Glitch-Akkorde (3-4 sine-Töne, leichter Pitch-Bend nach oben) + Bitcrush (aresample/acrusher) + kurzes Noise-Tail (56k-Vibe), ~1.2s, Fade-out. Beispiel-Pipeline: mehrere `-f lavfi -i "sine=..."`, `amix`, `acrusher=bits=4`, `vibrato`, `afade`. → mp3.
- [ ] **In sfx_manager.gd registrieren:** Key `boss_server_reboot` → Pfad (analog zu den `boss_server_*`-Einträgen Zeile ~13-19).
- [ ] **Verify:** `godot --headless --import` lädt den Sound fehlerfrei.
- [ ] **Commit:** `feat(server-boss): synth Reboot-Sound (boss_server_reboot)`

## Stufe 3 — Aura-Schadensreduktion (`aura_damage_multiplier`)

**Files:** Modify `scripts/enemies/enemy_base.gd:30,155`. Test: `tests/...`.

- [ ] **Failing test:** Neuer Headless-Test: EnemyBase mit `aura_damage_multiplier=0.85`, `_on_hit_received(100,...)` → HealthComponent verliert 85 statt 100 (armor=0). Verifiziert Multiplikation.
- [ ] **Run → FAIL** (Property existiert nicht).
- [ ] **Implement:** Nach `var incoming_damage_multiplier` (Z.30): `var aura_damage_multiplier: float = 1.0`. Z.155 ändern zu: `var effective_dmg := maxf(1.0, damage - effective_armor) * incoming_damage_multiplier * aura_damage_multiplier`.
- [ ] **Run → PASS.** Bestätigt: stackt mit `incoming_damage_multiplier` (Special-Invuln 0.0 bleibt 0).
- [ ] **Commit:** `feat(enemy): aura_damage_multiplier (separater DR-Faktor)`

## Stufe 4 — `BossLinkAura`-Node (DR-Koordination + Line2D + Blitz)

**Files:** Create `scripts/rooms/boss_link_aura.gd`; Modify `scripts/rooms/server_room_main.gd` (Spawn-Stelle ~Z.206-246 + `_on_rack_died` ~Z.261).

`boss_link_aura.gd` (Node2D):
```gdscript
class_name BossLinkAura
extends Node2D
const AURA_DR := 0.85
const LINE_COLOR := Color(0.3, 0.9, 1.0, 0.55)
const LINE_WIDTH := 3.0
var _bosses: Array[Node] = []          # alle Racks (auch tote -> gefiltert)
var _lines: Array[Line2D] = []
func setup(bosses: Array) -> void:
    _bosses = bosses.duplicate()
    z_index = -4000
    for b in _bosses:
        if is_instance_valid(b) and b.has_node("Hurtbox"):
            b.get_node("Hurtbox").hit_received.connect(_on_boss_hit.bind(b))
    _refresh()
func notify_death() -> void: _refresh()   # von server_room_main._on_rack_died gerufen
func _alive() -> Array:
    return _bosses.filter(func(b): return is_instance_valid(b) and not b.is_queued_for_deletion())
func _refresh() -> void:
    var alive := _alive()
    var dr := AURA_DR if alive.size() >= 2 else 1.0
    for b in alive: b.aura_damage_multiplier = dr
    # Linien neu aufbauen: pro Paar eine
    for l in _lines: l.queue_free()
    _lines.clear()
    if alive.size() >= 2:
        for i in alive.size():
            for j in range(i+1, alive.size()):
                var l := Line2D.new(); l.width = LINE_WIDTH; l.default_color = LINE_COLOR
                l.set_meta("a", alive[i]); l.set_meta("b", alive[j])
                add_child(l); _lines.append(l)
func _process(_d) -> void:
    for l in _lines:
        var a = l.get_meta("a"); var b = l.get_meta("b")
        if is_instance_valid(a) and is_instance_valid(b):
            l.points = PackedVector2Array([a.global_position, b.global_position])
            l.width = LINE_WIDTH * (1.0 + 0.15 * sin(Time.get_ticks_msec() * 0.005))
func _on_boss_hit(_dmg, _kb, _dir, _src, boss) -> void:
    for l in _lines:
        if l.get_meta("a") == boss or l.get_meta("b") == boss:
            var tw := create_tween()
            l.default_color = Color(1,1,1,0.95); l.width = LINE_WIDTH * 2.2
            tw.tween_property(l, "default_color", LINE_COLOR, 0.22)
            tw.parallel().tween_property(l, "width", LINE_WIDTH, 0.22)
```

- [ ] **Create** `boss_link_aura.gd` wie oben.
- [ ] **server_room_main:** Nach Triplex-Spawn `BossLinkAura.new()`, `add_child`, `.setup(_rack_refs)`, Ref speichern. In `_on_rack_died` nach `_racks_alive -= 1`: `if _aura: _aura.notify_death()`.
- [ ] **Failing test:** Headless: 3 Dummy-Bosse → BossLinkAura.setup → alle `aura_damage_multiplier==0.85`; einen `queue_free` + `notify_death` → verbleibende 2 noch 0.85; zweiten frei → letzter 1.0. (Mit `await` für queue_free.)
- [ ] **Run → FAIL → Implement → PASS.**
- [ ] **Commit:** `feat(server-boss): Verbund-Aura (DR + cyan Sichtlinien + Treffer-Blitz)`

## Stufe 5 — Revive-Schild

**Files:** Modify `scripts/components/health_component.gd:31`; `scripts/enemies/server_rack_boss.gd` (Revive-Logik); `scripts/rooms/server_room_main.gd` (Würfel beim Spawn).

- [ ] **HealthComponent:** Neue `var revive_handler: Callable = Callable()`. In `take_damage` den Block `if current_hp <= 0.0:` ersetzen:
```gdscript
if current_hp <= 0.0:
    if revive_handler.is_valid() and revive_handler.call():
        return amount
    is_dead = true
    died.emit()
```
- [ ] **ServerRackBoss:** `var has_revive_shield := false`, `var _revive_used := false`. In `_ready` nach `super._ready()`: `if health_component: health_component.revive_handler = _try_revive`. Methoden:
```gdscript
func _try_revive() -> bool:
    if not has_revive_shield or _revive_used: return false
    _revive_used = true
    health_component.heal(health_component.max_hp * 0.2)
    _do_reboot_sequence()
    return true
func _do_reboot_sequence() -> void:
    if SFX: SFX.play_varied("boss_server_reboot", -1.0, 0.05)
    if ScreenShakeSystem: ScreenShakeSystem.hit_freeze(100)
    if not sprite or not is_instance_valid(sprite): return
    var reduced := SettingsManager and SettingsManager.get_reduced_motion()
    if _flash_tween and _flash_tween.is_valid(): _flash_tween.kill()
    sprite.modulate = Color(0.4, 0.4, 0.45)  # aschgrau
    _flash_tween = create_tween()
    if reduced:
        _flash_tween.tween_property(sprite, "modulate", _get_base_modulate(), 0.3)
    else:
        _flash_tween.tween_interval(0.1)
        _flash_tween.tween_property(sprite, "modulate", Color(3,3,3), 0.05)
        _flash_tween.tween_property(sprite, "modulate", _get_base_modulate(), 0.4)
```
- [ ] **server_room_main:** Nach Spawn der 3 Racks: `(_rack_refs[randi() % _rack_refs.size()] as ServerRackBoss).has_revive_shield = true`.
- [ ] **Failing test:** Headless ServerRackBoss mit `has_revive_shield=true`, max_hp 100: `take_damage(200)` → überlebt (current_hp ≈ 20, nicht dead); zweites `take_damage(200)` → dead. Ohne Schild: erstes `take_damage(200)` → sofort dead.
- [ ] **Run → FAIL → Implement → PASS.**
- [ ] **Commit:** `feat(server-boss): zufälliger Revive-Schild (20% HP) + Reboot-Effekt`

## Stufe 6 — Kühlfluid-Slow-Zonen (nur Kühlsystem-Rack)

**Files:** Create `scripts/weapons/cooling_fluid_zone.gd` + `scenes/weapons/cooling_fluid_zone.tscn`; Modify `scripts/enemies/server_rack_boss.gd` (KUEHLSYSTEM Zonen-Timer).

- [ ] **Spieler-Slow-Property klären:** `cl_krypto_miner_zone.gd` lesen — wie wird der SPIELER verlangsamt (CharacterStats-Property bzw. status). Diese Mechanik in der Zone spiegeln.
- [ ] **Create `cooling_fluid_zone.gd`** (erbt AOEZoneBase): frozenground.png als Sprite2D-Child (`modulate.a=0.7`, scale = `radius*2 / tex_width`), `z_index` (AOEZoneBase setzt -4095; passt „auf den Tiles"). `area_entered/exited` → wenn `Hurtbox.is_player`: Spieler-Slow auf 0.65 setzen / beim Verlassen + `_on_expire` restoren. `setup(0, 200, 6.0)` (kein dps).
- [ ] **Scene `cooling_fluid_zone.tscn`:** Area2D + CollisionShape2D (CircleShape2D r=200) + script.
- [ ] **ServerRackBoss:** `var _cooling_timer := 9.0` (nur KUEHLSYSTEM nutzen). In `_physics_process` (nach Special-Block): `if _rack_type==KUEHLSYSTEM: _cooling_timer -= delta; if _cooling_timer<=0: _cooling_timer = (6.0 if _enraged else 9.0); _spawn_cooling_zone()`. `_spawn_cooling_zone()` instanziiert die Zone an Spieler-Position (PlayerQueryCache.get_player()).
- [ ] **Failing test:** Headless: Zone + Dummy-Player-Hurtbox → enter → player speed 0.65; exit → 1.0.
- [ ] **Run → FAIL → Implement → PASS.**
- [ ] **Verify (Testlauf):** Zone liegt auf Tiles, alpha stimmt, Slow spürbar.
- [ ] **Commit:** `feat(server-boss): Kühlfluid-Slow-Zonen (Kühlaggregat)`

## Abschluss
- [ ] Volle Headless-Suite grün.
- [ ] Testlauf: alle 4 Features visuell (Animation, Linien+Blitz, Reboot, Zonen).
- [ ] Finaler Commit-Sweep inkl. der 46 vom User gelöschten alten Trash-Sprites (nach Referenz-Check) + bug_039-Artefakt-Entscheidung.

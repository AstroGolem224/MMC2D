---
title: 'bug_reports'
category: 'external'
created_at: '2026-06-11T20:51:11.099245671+00:00'
updated_at: '2026-06-12T20:14:02.286678232+00:00'
tags: []
---

Session started: 2026-05-28T13:32:59

---

## Bug #15 — 2026-05-28T19:22:56  · **STATUS: RESOLVED** (2026-05-28)
**Severity:** Bug
**Build:** 0.1.0-alpha · session a9c9
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Sat, 11 Apr 2026 19:24:21 +0000 · X11 · nvidia 590.48.01
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 01:37 · **Biom-Zeit:** 01:37
- **Char:** jurgen · **Level:** 1 · **XP:** 0
- **HP:** 133/175 · **Coins:** 94
- **Aktive Waffen:** DerWischmopp, PagerBombe
- **Passives:** (keine)
- **Position:** (1457.3, 1353.3)

### Beschreibung
> Jürgens Passive ist nicht implementiert. Bitte prüfen warum das nicht geht. nimm das Asset hier als marker wenn die falle aufgestellt wird und mach einen AOE Ring-shader drumherum: /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/biomes/04_cafeteria/decorations/decoration_cafeteria_biohazard_sign.png. Das hier kannst du als AOE marker drunter legen: /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/sfx/hz_cryo.png

### Letzte 10 s Events (jüngste zuerst)
- T-1.1s  pause_toggled  (true)
- T-2.1s  xp_changed  (30, 57, 8)
- T-2.1s  xp_gem_collected  (2)
- T-2.2s  xp_changed  (26, 57, 8)
- T-2.2s  xp_gem_collected  (2)
- T-2.3s  weapon_fired  (PagerBombe, (-1,-1))
- T-2.8s  xp_changed  (22, 57, 8)
- T-2.8s  xp_gem_collected  (2)
- T-2.8s  xp_changed  (18, 57, 8)
- T-2.8s  xp_gem_collected  (2)
- T-2.9s  enemy_damaged  (null, 2.0)
- T-2.9s  scrap_gained  (2)
- T-2.9s  enemy_killed  (null, (1384,1283))
- T-3.0s  xp_changed  (14, 57, 8)
- T-3.0s  xp_gem_collected  (2)
- T-3.1s  player_stats_changed  ({…3})
- T-3.1s  player_damaged  (10.552, null)
- T-3.1s  weapon_fired  (DerWischmopp, (-0,1))
- T-3.1s  damage_dealt  (18.4, (1311,1284), false)
- T-3.1s  enemy_damaged  (null, 18.4)
- T-3.1s  scrap_gained  (2)
- T-3.1s  enemy_killed  (null, (1311,1284))
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.2s  enemy_damaged ×2  (null, 2.0)
- T-3.5s  weapon_fired  (DerWischmopp, (-0,1))
- T-3.6s  damage_dealt  (10.0, (985,1144), false)
- T-3.6s  enemy_damaged  (CubicleDrone, 10.0)
- T-3.6s  player_enemy_damage_context  (CubicleDrone, {…5})
- T-3.6s  damage_dealt  (10.0, (1242,966), false)
- T-3.6s  enemy_damaged  (@CharacterBody2D@2343, 10.0)
- T-3.6s  player_enemy_damage_context  (@CharacterBody2D@2343, {…5})
- T-3.6s  damage_dealt  (10.0, (1325,1240), false)
- T-3.6s  enemy_damaged  (null, 10.0)
- T-3.6s  player_enemy_damage_context  (null, {…5})
- T-3.6s  damage_dealt  (10.0, (1419,997), false)
- T-3.6s  enemy_damaged  (null, 10.0)
- T-3.6s  player_enemy_damage_context  (null, {…5})
- T-3.6s  damage_dealt  (10.0, (1116,930), false)
- T-3.6s  enemy_damaged  (SpamBot, 10.0)
- T-3.6s  player_enemy_damage_context  (SpamBot, {…5})
- T-3.6s  damage_dealt  (10.0, (1373,1254), false)
- T-3.6s  enemy_damaged  (null, 10.0)
- T-3.6s  player_enemy_damage_context  (null, {…5})
- T-3.6s  enemy_damaged  (null, 2.0)
- T-3.6s  scrap_gained  (3)
- T-3.6s  enemy_killed  (null, (1419,997))
- T-3.7s  weapon_fired  (PagerBombe, (-0,1))
- T-3.8s  enemy_damaged ×2  (null, 2.0)
- T-3.9s  weapon_fired  (DerWischmopp, (-0,1))
- T-3.9s  xp_changed  (10, 57, 8)
- T-3.9s  xp_gem_collected  (2)
- T-4.1s  enemy_damaged ×2  (null, 2.0)
- T-4.1s  xp_changed  (6, 57, 8)
- T-4.1s  xp_gem_collected  (2)
- T-4.3s  weapon_fired  (DerWischmopp, (-1,1))
- T-4.3s  enemy_damaged  (null, 2.0)
- T-4.5s  advance_room_requested
- T-4.5s  player_stats_changed  ({…3})
- T-4.5s  upgrade_collected  (Resource)
- T-6.0s  xp_changed  (2, 57, 8)
- T-6.0s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-6.0s  player_leveled_up  (8)
- T-6.0s  xp_gem_collected  (2)
- T-6.1s  enemy_damaged  (null, 2.0)
- T-6.2s  weapon_fired  (DerWischmopp, (-1,1))
- T-6.2s  enemy_damaged  (null, 29.9)
- T-6.2s  scrap_gained  (1)
- T-6.2s  enemy_killed  (null, (1436,1379))
- T-6.4s  enemy_damaged  (null, 2.0)
- T-6.6s  weapon_fired  (PagerBombe, (-1,0))
- T-6.9s  enemy_damaged  (null, 2.0)
- T-6.9s  scrap_gained  (1)
- T-6.9s  enemy_killed  (null, (1383,1061))
- T-7.1s  enemy_damaged ×4  (null, 2.0)
- T-7.6s  weapon_fired  (DerWischmopp, (-1,1))
- T-7.6s  enemy_damaged  (null, 2.0)
- T-7.9s  weapon_fired  (PagerBombe, (-1,0))
- T-7.9s  enemy_damaged  (null, 2.0)
- T-8.0s  weapon_fired  (DerWischmopp, (-1,0))
- T-8.1s  enemy_damaged  (null, 2.0)
- T-8.3s  player_stats_changed  ({…3})
- T-8.3s  player_damaged  (10.552, null)
- T-8.4s  weapon_fired  (DerWischmopp, (-1,0))
- T-8.4s  enemy_damaged  (null, 29.9)
- T-8.4s  scrap_gained  (3)
- T-8.4s  enemy_killed  (null, (1347,1140))
- T-8.8s  weapon_fired  (DerWischmopp, (-1,1))
- T-9.2s  weapon_fired  (PagerBombe, (-1,1))
- T-9.8s  xp_changed  (45, 47, 7)
- T-9.8s  xp_gem_collected  (2)
- T-9.9s  xp_changed  (41, 47, 7)
- T-9.9s  xp_gem_collected  (2)
- T-9.9s  xp_changed  (37, 47, 7)
- T-9.9s  xp_gem_collected  (2)
- T-9.9s  xp_changed  (33, 47, 7)
- T-9.9s  xp_gem_collected  (2)
- T-9.9s  xp_changed  (29, 47, 7)
- T-9.9s  xp_gem_collected  (2)
- T-10.0s  weapon_fired  (DerWischmopp, (-1,-1))
- T-10.0s  damage_dealt  (18.4, (1463,1104), false)
- T-10.0s  enemy_damaged  (null, 18.4)
- T-10.0s  scrap_gained  (1)
- T-10.0s  enemy_killed  (null, (1463,1104))
- T-10.0s  player_enemy_damage_context  (null, {…5})
- T-10.0s  damage_dealt  (18.4, (1470,1146), false)
- T-10.0s  enemy_damaged  (null, 18.4)
- T-10.0s  scrap_gained  (3)
- T-10.0s  enemy_killed  (null, (1470,1146))
- T-10.0s  player_enemy_damage_context  (null, {…5})
- T-10.0s  damage_dealt  (18.4, (1491,1097), false)
- T-10.0s  enemy_damaged  (null, 18.4)
- T-10.0s  scrap_gained  (3)
- T-10.0s  enemy_killed  (null, (1491,1097))
- T-10.0s  player_enemy_damage_context  (null, {…5})

### Screenshot
![Bug 15](screenshots/bug_015_20260528_192256.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Jürgens Passive ist nicht implementiert. Bitte prüfen warum das nicht geht. nimm das Asset hier als marker wenn die falle aufgestellt wird und mach einen AOE Ring-shader drumherum: /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/biomes/04_cafeteria/decorations/decoration_cafeteria_biohazard_sign.png. Das hier kannst du als AOE marker drunter legen: /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/sfx/hz_cryo.png". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=jurgen Lv1, aktive Waffen=[DerWischmopp, PagerBombe], Position=(1457.3, 1353.3). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

### Resolution — 2026-05-28
**Diagnostik:** Die Passive war im Code bereits implementiert (`passive_gebaeudemanagement.gd` + `jurgen_trap.gd`, beide registriert in `character_controller.gd:369`). Spawn-Logic (alle 8s, max 3 Traps pro Raum) funktional korrekt. Warum User sie als "nicht implementiert" wahrnahm:

1. **Visuell unauffällig**: Trap nutzte ein 53×53px großes `juergens_broom.png` (Besen-Sprite) mit gedimmtem Modulate. In einer Combat-Szene mit vielen anderen Sprites ging das visuell unter — User hat die Trap zwischen Enemy-Sprites schlicht nicht gesehen.
2. **Collision-Radius zu klein**: 20px. Enemies konnten in vielen Fällen einfach drumherum laufen ohne zu triggern → Effekt selten beobachtbar.

**Betroffene Dateien:**
- `assets/shaders/aoe_ring_pulse.gdshader` (neu) — pulsierender AOE-Ring mit Halo
- `scenes/passives/jurgen_trap.tscn` (rebuild) — biohazard_sign + hz_cryo + Ring-Shader

**Fix:**
1. **Neuer Shader** `aoe_ring_pulse.gdshader`: radialer Ring um UV-Mittelpunkt mit Gauss-Fall, weichem Halo nach außen und Sinus-Pulse (Speed/Color/Radius via Uniforms tunable). Allgemein wiederverwendbar für AoE-Telegraph-Visuals.
2. **Trap-Scene rebuild**:
   - `RingSprite`: 200×200 PlaceholderTexture mit `aoe_ring_pulse` Shader, gelb (1.0, 0.85, 0.1), pulst @ 2.5 Hz — z_index=-2 unten
   - `AoeMarker`: hz_cryo PNG, scale 0.55, gelblich getöntes Modulate (cyro-blue × yellow-warm), z_index=-1
   - `SignSprite`: biohazard_sign PNG, scale 0.22, leicht nach oben versetzt — vorderster Layer
3. **Collision-Radius**: 20 → **45** (mehr als verdoppelt) — Enemies treffen die Trap zuverlässiger.

**Funktional unverändert:** 15 DMG + SLOWED Status beim ersten Kontakt, 30s Auto-Despawn, max 3 Traps gleichzeitig, Reset bei Raumwechsel. Sprite-Reuse `juergens_broom.png` ist raus (nicht mehr referenziert).

**Verifikation:** Im Run soll Jürgen jetzt alle 8s eine deutlich sichtbare Biohazard-Warnung mit gelbem Pulse-Ring + Kryo-Pad spawnen. Wenn Enemies durch laufen → 15 DMG + SLOWED. Falls trotz größerem Radius noch unzuverlässig: `CircleShape2D_0.radius` in der Scene weiter erhöhen (z.B. 60).

---
## Bug #16 — 2026-05-28T19:30:54  · **STATUS: RESOLVED** (2026-05-28)
**Severity:** Bug
**Build:** 0.1.0-alpha · session a9c9
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Sat, 11 Apr 2026 19:24:21 +0000 · X11 · nvidia 590.48.01
**Renderer:** forward_plus · VSync off · Resolution 5120x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 12:15 · **Biom-Zeit:** 12:15
- **Char:** jurgen · **Level:** 1 · **XP:** 0
- **HP:** 175/175 · **Coins:** 2359
- **Aktive Waffen:** DerWischmopp, PagerBombe, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (3544.8, 1737.5)

### Beschreibung
> PATCH TUESDAY seems to never explode. please increase health by 25% and make the explosion-animation play on death and have an AOE damage around it. it also damages other entities around it by half the amount.

### Letzte 10 s Events (jüngste zuerst)
- T-2.7s  pause_toggled  (true)
- T-2.7s  weapon_fired  (BiohazardSpitter, (-0,-1))
- T-2.8s  enemy_damaged ×6  (null, 16.30125)
- T-2.8s  scrap_gained  (3)
- T-2.8s  player_stats_changed  ({…3})
- T-2.8s  player_healed  (1.0)
- T-2.8s  enemy_killed  (null, (3779,1563))
- T-2.8s  enemy_damaged ×3  (@CharacterBody2D@36004, 2.0)
- T-2.8s  damage_dealt  (8.05, (3522,1641), false)
- T-2.8s  enemy_damaged  (@CharacterBody2D@35718, 8.05)
- T-2.8s  player_enemy_damage_context  (@CharacterBody2D@35718, {…5})
- T-2.8s  enemy_damaged ×2  (@CharacterBody2D@33718, 2.0)
- T-2.8s  weapon_fired  (PagerBombe, (-0,-1))
- T-2.8s  damage_dealt  (8.05, (3523,1644), false)
- T-2.8s  enemy_damaged  (@CharacterBody2D@35718, 8.05)
- T-2.9s  player_enemy_damage_context  (@CharacterBody2D@35718, {…5})
- T-2.9s  enemy_damaged ×4  (Abteilungsleiter, 2.0)
- T-2.9s  weapon_fired  (DerWischmopp, (-0,-1))
- T-3.0s  enemy_damaged ×2  (null, 60.5475)
- T-3.0s  player_stats_changed  ({…3})
- T-3.0s  player_healed  (20.0)
- T-3.0s  enemy_damaged  (null, 44.85)
- T-3.0s  scrap_gained  (1)
- T-3.0s  player_stats_changed  ({…3})
- T-3.0s  player_healed  (1.0)
- T-3.0s  enemy_killed  (null, (3573,1525))
- T-3.1s  enemy_damaged ×4  (null, 2.7)
- T-3.1s  weapon_fired  (BiohazardSpitter, (-0,-1))
- T-3.1s  xp_changed  (1240, 2197, 28)
- T-3.1s  xp_gem_collected  (2)
- T-3.1s  enemy_damaged  (null, 2.0)
- T-3.1s  scrap_gained  (1)
- T-3.1s  player_stats_changed  ({…3})
- T-3.1s  player_healed  (1.0)
- T-3.1s  enemy_killed  (null, (3932,1960))
- T-3.1s  enemy_damaged ×5  (Abteilungsleiter, 2.0)
- T-3.2s  xp_changed  (1234, 2197, 28)
- T-3.2s  xp_gem_collected  (2)
- T-3.3s  enemy_damaged ×6  (@CharacterBody2D@33718, 2.0)
- T-3.3s  weapon_fired  (DerWischmopp, (-1,-1))
- T-3.3s  damage_dealt  (18.4, (3526,1646), false)
- T-3.3s  enemy_damaged  (@CharacterBody2D@35718, 18.4)
- T-3.3s  player_enemy_damage_context  (@CharacterBody2D@35718, {…5})
- T-3.3s  xp_changed  (1228, 2197, 28)
- T-3.3s  xp_gem_collected  (2)
- T-3.4s  enemy_damaged ×4  (Abteilungsleiter, 2.0)
- T-3.4s  xp_changed  (1222, 2197, 28)
- T-3.4s  xp_gem_collected  (2)
- T-3.4s  xp_changed  (1216, 2197, 28)
- T-3.4s  xp_gem_collected  (2)
- T-3.4s  xp_changed  (1210, 2197, 28)
- T-3.4s  xp_gem_collected  (4)
- T-3.4s  xp_changed  (1198, 2197, 28)
- T-3.4s  xp_gem_collected  (4)
- T-3.4s  enemy_damaged  (null, 2.7)
- T-3.4s  xp_changed  (1186, 2197, 28)
- T-3.4s  xp_gem_collected  (2)
- T-3.4s  xp_changed  (1180, 2197, 28)
- T-3.4s  xp_gem_collected  (2)
- T-3.4s  xp_changed  (1174, 2197, 28)
- T-3.4s  xp_gem_collected  (4)
- T-3.4s  xp_changed  (1162, 2197, 28)
- T-3.4s  xp_gem_collected  (13)
- T-3.4s  enemy_damaged ×5  (@CharacterBody2D@35718, 2.0)
- T-3.4s  xp_changed  (1125, 2197, 28)
- T-3.4s  xp_gem_collected  (2)
- T-3.4s  enemy_damaged ×3  (null, 10.8675)
- T-3.5s  scrap_gained  (2)
- T-3.5s  player_stats_changed  ({…3})
- T-3.5s  player_healed  (1.0)
- T-3.5s  enemy_killed  (null, (3572,1630))
- T-3.5s  enemy_damaged ×2  (null, 2.7)
- T-3.5s  weapon_fired  (BiohazardSpitter, (-0,-1))
- T-3.5s  enemy_damaged ×4  (null, 10.8675)
- T-3.6s  xp_changed  (1119, 2197, 28)
- T-3.6s  xp_gem_collected  (2)
- T-3.6s  xp_changed  (1113, 2197, 28)
- T-3.6s  xp_gem_collected  (2)
- T-3.6s  xp_changed  (1107, 2197, 28)
- T-3.6s  xp_gem_collected  (4)
- T-3.6s  enemy_damaged ×2  (Abteilungsleiter, 2.0)
- T-3.6s  xp_changed  (1095, 2197, 28)
- T-3.6s  xp_gem_collected  (2)
- T-3.6s  xp_changed  (1089, 2197, 28)
- T-3.6s  xp_gem_collected  (2)
- T-3.6s  enemy_damaged  (null, 2.7)
- T-3.6s  xp_changed  (1083, 2197, 28)
- T-3.6s  xp_gem_collected  (2)
- T-3.6s  xp_changed  (1077, 2197, 28)
- T-3.6s  xp_gem_collected  (4)
- T-3.6s  enemy_damaged ×4  (@CharacterBody2D@31495, 2.0)
- T-3.7s  xp_changed  (1065, 2197, 28)
- T-3.7s  xp_gem_collected  (4)
- T-3.7s  xp_changed  (1053, 2197, 28)
- T-3.7s  xp_gem_collected  (13)
- T-3.7s  enemy_damaged  (Abteilungsleiter, 2.0)
- T-3.7s  weapon_fired  (DerWischmopp, (-1,-0))
- T-3.7s  damage_dealt  (24.84, (3543,1672), false)
- T-3.7s  enemy_damaged  (null, 24.84)
- T-3.7s  scrap_gained  (1)
- T-3.7s  player_stats_changed  ({…3})
- T-3.7s  player_healed  (1.0)
- T-3.7s  enemy_killed  (null, (3543,1672))
- T-3.7s  player_enemy_damage_context  (null, {…5})
- T-3.7s  damage_dealt  (24.84, (3577,1632), false)
- T-3.7s  enemy_damaged  (null, 24.84)
- T-3.7s  player_enemy_damage_context  (null, {…5})
- T-3.8s  damage_dealt  (10.8675, (3581,1632), false)
- T-3.8s  enemy_damaged  (null, 10.8675)
- T-3.8s  player_enemy_damage_context  (null, {…5})
- T-3.8s  damage_dealt  (10.8675, (3581,1632), false)
- T-3.8s  enemy_damaged  (null, 10.8675)
- T-3.8s  player_enemy_damage_context  (null, {…5})
- T-3.8s  enemy_damaged  (null, 10.8675)
- T-3.8s  xp_changed  (1016, 2197, 28)
- T-3.8s  xp_gem_collected  (2)
- T-3.8s  enemy_damaged ×3  (null, 2.0)
- T-3.9s  scrap_gained  (1)
- T-3.9s  player_stats_changed  ({…3})
- T-3.9s  player_healed  (1.0)
- T-3.9s  enemy_killed  (null, (3847,2225))
- T-3.9s  enemy_damaged  (Abteilungsleiter, 2.0)
- T-3.9s  weapon_fired  (BiohazardSpitter, (-1,-0))
- T-3.9s  enemy_damaged ×6  (@CharacterBody2D@31495, 2.0)
- T-3.9s  damage_dealt  (10.8675, (3580,1630), false)
- T-3.9s  enemy_damaged  (null, 10.8675)
- T-3.9s  player_enemy_damage_context  (null, {…5})
- T-3.9s  enemy_damaged ×2  (null, 10.8675)
- T-3.9s  scrap_gained  (1)
- T-3.9s  player_stats_changed  ({…3})
- T-3.9s  player_healed  (1.0)
- T-3.9s  enemy_killed  (null, (3833,1855))
- T-4.0s  damage_dealt  (10.8675, (3584,1629), false)
- T-4.0s  enemy_damaged  (null, 10.8675)
- T-4.0s  player_enemy_damage_context  (null, {…5})
- T-4.0s  enemy_damaged ×4  (null, 2.0)
- T-4.1s  scrap_gained  (3)
- T-4.1s  player_stats_changed  ({…3})
- T-4.1s  player_healed  (1.0)
- T-4.1s  enemy_killed  (null, (3914,2092))
- T-4.1s  enemy_damaged ×2  (@CharacterBody2D@33718, 2.0)
- T-4.1s  xp_changed  (1010, 2197, 28)
- T-4.1s  xp_gem_collected  (2)
- T-4.1s  weapon_fired  (DerWischmopp, (-1,0))
- T-4.1s  damage_dealt  (27.6, (3587,1628), false)
- T-4.1s  enemy_damaged  (null, 27.6)
- T-4.1s  player_enemy_damage_context  (null, {…5})
- T-4.1s  xp_changed  (1004, 2197, 28)
- T-4.1s  xp_gem_collected  (2)
- T-4.1s  enemy_damaged ×6  (null, 2.7)
- T-4.1s  weapon_fired  (PagerBombe, (-1,0))
- T-4.1s  enemy_damaged ×5  (null, 2.0)
- T-4.2s  scrap_gained  (2)
- T-4.2s  player_stats_changed  ({…3})
- T-4.2s  player_healed  (1.0)
- T-4.2s  enemy_killed  (null, (3282,1964))
- T-4.2s  enemy_damaged  (null, 2.0)
- T-4.2s  scrap_gained  (3)
- T-4.2s  player_stats_changed  ({…3})
- T-4.2s  player_healed  (1.0)
- T-4.2s  enemy_killed  (null, (3448,1816))
- T-4.2s  enemy_damaged ×5  (null, 2.7)
- T-4.3s  xp_changed  (998, 2197, 28)
- T-4.3s  xp_gem_collected  (2)
- T-4.3s  weapon_fired  (BiohazardSpitter, (-1,0))
- T-4.3s  enemy_damaged  (null, 29.9)
- T-4.3s  scrap_gained  (2)
- T-4.3s  player_stats_changed  ({…3})
- T-4.3s  player_healed  (1.0)
- T-4.3s  enemy_killed  (null, (3964,2265))
- T-4.3s  enemy_damaged ×9  (null, 2.0)
- T-4.4s  scrap_gained  (1)
- T-4.4s  player_stats_changed  ({…3})
- T-4.4s  player_healed  (1.0)
- T-4.4s  enemy_killed  (null, (3897,2112))
- T-4.4s  enemy_damaged ×11  (null, 29.9)
- T-4.4s  scrap_gained  (1)
- T-4.4s  player_stats_changed  ({…3})
- T-4.4s  player_healed  (1.0)
- T-4.4s  enemy_killed  (null, (3987,2174))
- T-4.5s  enemy_damaged ×2  (null, 8.05)
- T-4.5s  weapon_fired  (DerWischmopp, (-1,0))
- T-4.5s  xp_changed  (992, 2197, 28)
- T-4.5s  xp_gem_collected  (4)
- T-4.5s  xp_changed  (980, 2197, 28)
- T-4.5s  xp_gem_collected  (2)
- T-4.5s  xp_changed  (974, 2197, 28)
- T-4.5s  xp_gem_collected  (4)
- T-4.6s  xp_changed  (962, 2197, 28)
- T-4.6s  xp_gem_collected  (13)
- T-4.6s  xp_changed  (925, 2197, 28)
- T-4.6s  xp_gem_collected  (4)
- T-4.6s  xp_changed  (913, 2197, 28)
- T-4.6s  xp_gem_collected  (2)
- T-4.6s  xp_changed  (907, 2197, 28)
- T-4.6s  xp_gem_collected  (2)
- T-4.6s  xp_changed  (901, 2197, 28)
- T-4.6s  xp_gem_collected  (2)
- T-4.6s  xp_changed  (895, 2197, 28)
- T-4.6s  xp_gem_collected  (2)
- T-4.6s  player_healed  (1.0)
- T-4.6s  player_stats_changed  ({…3})
- T-4.6s  player_healed  (1.0)
- T-4.6s  damage_dealt  (16.30125, (3702,1585), true)
- T-4.6s  enemy_damaged  (null, 16.30125)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  damage_dealt  (16.30125, (3702,1585), true)
- T-4.6s  enemy_damaged  (null, 16.30125)
- T-4.6s  scrap_gained  (1)
- T-4.6s  player_stats_changed  ({…3})
- T-4.6s  player_healed  (1.0)
- T-4.6s  enemy_killed  (null, (3702,1585))
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  enemy_damaged ×10  (null, 2.7)
- T-4.6s  weapon_fired  (BiohazardSpitter, (-1,0))
- T-4.7s  enemy_damaged ×10  (null, 8.05)
- T-4.7s  scrap_gained  (3)
- T-4.7s  player_stats_changed  ({…3})
- T-4.7s  player_healed  (1.0)
- T-4.7s  enemy_killed  (null, (3876,1513))
- T-4.7s  enemy_damaged ×17  (null, 2.0)
- T-4.9s  damage_dealt  (10.8675, (3707,1587), false)
- T-4.9s  enemy_damaged  (null, 10.8675)
- T-4.9s  player_enemy_damage_context  (null, {…5})
- T-4.9s  enemy_damaged ×5  (@CharacterBody2D@31495, 2.0)
- T-4.9s  damage_dealt  (10.8675, (3707,1588), false)
- T-4.9s  enemy_damaged  (null, 10.8675)
- T-4.9s  player_enemy_damage_context  (null, {…5})
- T-4.9s  weapon_fired  (DerWischmopp, (-1,-0))
- T-4.9s  damage_dealt  (24.84, (3707,1588), false)
- T-4.9s  enemy_damaged  (null, 24.84)
- T-4.9s  player_enemy_damage_context  (null, {…5})
- T-4.9s  enemy_damaged  (null, 8.05)
- T-4.9s  scrap_gained  (2)
- T-4.9s  player_stats_changed  ({…3})
- T-4.9s  player_healed  (1.0)
- T-4.9s  enemy_killed  (null, (3558,1624))
- T-4.9s  enemy_damaged ×3  (null, 2.0)
- T-4.9s  scrap_gained  (1)
- T-4.9s  player_stats_changed  ({…3})
- T-4.9s  player_healed  (1.0)
- T-4.9s  enemy_killed  (null, (3788,2502))
- T-4.9s  enemy_damaged ×2  (@CharacterBody2D@35106, 2.0)
- T-5.0s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-5.1s  enemy_damaged ×5  (null, 2.0)
- T-5.1s  damage_dealt  (8.05, (3893,1499), false)
- T-5.1s  enemy_damaged  (null, 8.05)
- T-5.1s  player_enemy_damage_context  (null, {…5})
- T-5.2s  enemy_damaged ×5  (@CharacterBody2D@31495, 2.0)
- T-5.2s  damage_dealt  (10.8675, (3711,1593), false)
- T-5.2s  enemy_damaged  (null, 10.8675)
- T-5.2s  player_enemy_damage_context  (null, {…5})
- T-5.2s  damage_dealt  (10.8675, (3711,1594), false)
- T-5.2s  enemy_damaged  (null, 10.8675)
- T-5.2s  player_enemy_damage_context  (null, {…5})
- T-5.2s  enemy_damaged ×5  (null, 8.05)

### Screenshot
![Bug 16](screenshots/bug_016_20260528_193054.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "PATCH TUESDAY seems to never explode. please increase health by 25% and make the explosion-animation play on death and have an AOE damage around it. it also damages other entities around it by half the amount.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=jurgen Lv1, aktive Waffen=[DerWischmopp, PagerBombe, BiohazardSpitter], Position=(3544.8, 1737.5). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

### Resolution — 2026-05-28
**Diagnostik:** "Never explodes" stimmt nicht ganz — Patch Tuesday hat einen Suicide-State der bei <30px Player-Distanz explodiert (25 DMG, 60px Radius). Aber: wenn der Spieler ihn aus der Distanz killt (Ranged-Weapons), gab es bislang nur die Explosion-VFX-Animation (seit Bug #10 Fix), aber KEIN AoE-Damage. Das fühlt sich aus User-Sicht an wie "explodiert nie".

**Betroffene Dateien:**
- `resources/enemies/01_office/patch_tuesday_data.tres` — HP
- `scripts/enemies/patch_tuesday_sprite.gd` — Death-AoE

**Fix:**
1. **HP +25%**: `max_health 20 → 25`.
2. **Death-AoE bei jedem Tod** in `_on_parent_exiting()`:
   ```gdscript
   const DEATH_AOE_RADIUS: float = 70.0
   const DEATH_AOE_DAMAGE_PLAYER: float = 25.0
   const DEATH_AOE_DAMAGE_ENEMY: float = 12.5  # half
   ```
   - Spieler in Radius: 25 DMG via `take_damage()`
   - Andere Enemies in Radius (excl. der sterbende selbst): 12.5 DMG via `Hurtbox.receive_hit()` — Friendly-Fire zwischen Enemies, wie User gewünscht.
3. Triggert via `tree_exiting` Signal — feuert bei Spieler-Killshot, Ally-Kill, Status-DOT, Suicide etc. konsistent.

**Suicide-Edge-Case:** Beim Selbstmord macht der `enemy_suicide`-State weiterhin seine eigene 25-DMG Player-Explosion, UND danach feuert die Death-AoE zusätzlich. Spieler bekommt im worst case 50 DMG bei direktem Suicide-Treffer. Design-Choice — Suicide ist absichtlich tödlicher als ein normaler Tod. Enemies sind davon nicht betroffen (Suicide hatte nie Enemy-Damage).

**Verifikation:** Patch Tuesday auf Distanz killen → Explosion-Animation + Schadenswelle an nahegelegene Enemies/Spieler.

---
## Bug #17 — 2026-05-28T19:35:25  · **STATUS: RESOLVED** (2026-05-28)
**Severity:** Bug
**Build:** 0.1.0-alpha · session a9c9
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Sat, 11 Apr 2026 19:24:21 +0000 · X11 · nvidia 590.48.01
**Renderer:** forward_plus · VSync off · Resolution 5120x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 17:22 · **Biom-Zeit:** 17:22
- **Char:** jurgen · **Level:** 1 · **XP:** 0
- **HP:** 195/195 · **Coins:** 4220
- **Aktive Waffen:** DerWischmopp, PagerBombe, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (4175.6, 1398.7)

### Beschreibung
> Spritesheet vom Boss ist zu klein, das muss auf 3x Klausgröße skaliert werden.
> Hintergrund korrigiere ich auf transparent.

### Letzte 10 s Events (jüngste zuerst)
- T-5.0s  pause_toggled  (true)
- T-5.0s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-5.0s  boss_hp_changed  (1601.325175, 1687.325175)
- T-5.0s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-5.0s  boss_hp_changed  (1603.325175, 1687.325175)
- T-5.0s  enemy_damaged  (Abteilungsleiter, 2.0)
- T-5.1s  damage_dealt  (8.05, (4156,1246), false)
- T-5.1s  enemy_damaged  (@CharacterBody2D@67733, 8.05)
- T-5.1s  player_enemy_damage_context  (@CharacterBody2D@67733, {…5})
- T-5.1s  enemy_damaged  (null, 2.0)
- T-5.1s  scrap_gained  (2)
- T-5.1s  player_stats_changed  ({…3})
- T-5.1s  player_healed  (1.0)
- T-5.1s  enemy_killed  (null, (4548,1616))
- T-5.1s  enemy_damaged ×3  (CEOMech, 2.0)
- T-5.1s  boss_hp_changed  (1661.325175, 1687.325175)
- T-5.1s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-5.1s  boss_hp_changed  (1605.325175, 1687.325175)
- T-5.1s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-5.1s  boss_hp_changed  (1607.325175, 1687.325175)
- T-5.2s  enemy_damaged ×7  (@CharacterBody2D@68356, 2.0)
- T-5.2s  boss_hp_changed  (1609.325175, 1687.325175)
- T-5.2s  enemy_damaged ×2  (@CharacterBody2D@68543, 12.075)
- T-5.3s  weapon_fired  (BiohazardSpitter, (-0,-1))
- T-5.3s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-5.3s  boss_hp_changed  (1611.325175, 1687.325175)
- T-5.3s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-5.3s  boss_hp_changed  (1613.325175, 1687.325175)
- T-5.3s  enemy_damaged ×5  (CEOMech, 2.0)
- T-5.4s  boss_hp_changed  (1663.325175, 1687.325175)
- T-5.4s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-5.4s  boss_hp_changed  (1615.325175, 1687.325175)
- T-5.4s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-5.4s  boss_hp_changed  (1617.325175, 1687.325175)
- T-5.5s  enemy_damaged ×3  (@CharacterBody2D@68356, 2.0)
- T-5.5s  boss_hp_changed  (1619.325175, 1687.325175)
- T-5.5s  damage_dealt  (16.30125, (3811,1601), true)
- T-5.5s  enemy_damaged  (@CharacterBody2D@67439, 16.30125)
- T-5.5s  player_enemy_damage_context  (@CharacterBody2D@67439, {…5})
- T-5.5s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-5.5s  boss_hp_changed  (1621.325175, 1687.325175)
- T-5.5s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-5.5s  boss_hp_changed  (1623.325175, 1687.325175)
- T-5.5s  enemy_damaged  (Abteilungsleiter, 2.0)
- T-5.6s  weapon_fired  (PagerBombe, (-0,-1))
- T-5.6s  enemy_damaged ×4  (CEOMech, 2.0)
- T-5.6s  boss_hp_changed  (1665.325175, 1687.325175)
- T-5.6s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-5.6s  boss_hp_changed  (1625.325175, 1687.325175)
- T-5.6s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-5.6s  boss_hp_changed  (1627.325175, 1687.325175)
- T-5.7s  weapon_fired  (BiohazardSpitter, (0,-1))
- T-5.7s  damage_dealt  (8.05, (3718,1020), false)
- T-5.7s  enemy_damaged  (@CharacterBody2D@67224, 8.05)
- T-5.7s  player_enemy_damage_context  (@CharacterBody2D@67224, {…5})
- T-5.7s  damage_dealt  (12.075, (3803,1022), true)
- T-5.7s  enemy_damaged  (@CharacterBody2D@68543, 12.075)
- T-5.7s  player_enemy_damage_context  (@CharacterBody2D@68543, {…5})
- T-5.7s  enemy_damaged ×3  (@CharacterBody2D@68356, 2.0)
- T-5.7s  boss_hp_changed  (1629.325175, 1687.325175)
- T-5.7s  enemy_damaged  (@CharacterBody2D@67439, 10.8675)
- T-5.8s  xp_changed  (3124, 5469, 33)
- T-5.8s  xp_gem_collected  (4)
- T-5.8s  enemy_damaged  (null, 44.85)
- T-5.8s  scrap_gained  (1)
- T-5.8s  player_stats_changed  ({…3})
- T-5.8s  player_healed  (1.0)
- T-5.8s  enemy_killed  (null, (4610,1554))
- T-5.8s  enemy_damaged  (null, 44.85)
- T-5.8s  scrap_gained  (3)
- T-5.8s  player_stats_changed  ({…3})
- T-5.8s  player_healed  (1.0)
- T-5.8s  enemy_killed  (null, (4617,1135))
- T-5.9s  xp_changed  (3112, 5469, 33)
- T-5.9s  xp_gem_collected  (2)
- T-5.9s  xp_changed  (3106, 5469, 33)
- T-5.9s  xp_gem_collected  (2)
- T-5.9s  enemy_damaged ×4  (CEOMech, 2.0)
- T-5.9s  boss_hp_changed  (1667.325175, 1687.325175)
- T-5.9s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-5.9s  boss_hp_changed  (1631.325175, 1687.325175)
- T-5.9s  enemy_damaged ×2  (null, 2.0)
- T-5.9s  scrap_gained  (3)
- T-5.9s  player_stats_changed  ({…3})
- T-5.9s  player_healed  (1.0)
- T-5.9s  enemy_killed  (null, (3778,1220))
- T-5.9s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-5.9s  boss_hp_changed  (1633.325175, 1687.325175)
- T-5.9s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-6.0s  boss_hp_changed  (1635.325175, 1687.325175)
- T-6.0s  enemy_damaged  (@CharacterBody2D@67439, 2.7)
- T-6.0s  damage_dealt  (12.075, (3778,1221), true)
- T-6.0s  enemy_damaged  (null, 12.075)
- T-6.0s  player_enemy_damage_context  (null, {…5})
- T-6.1s  weapon_fired  (BiohazardSpitter, (0,-1))
- T-6.1s  enemy_damaged ×4  (CEOMech, 2.0)
- T-6.1s  boss_hp_changed  (1669.325175, 1687.325175)
- T-6.1s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-6.1s  boss_hp_changed  (1637.325175, 1687.325175)
- T-6.1s  enemy_damaged ×5  (@CharacterBody2D@68356, 2.0)
- T-6.1s  boss_hp_changed  (1639.325175, 1687.325175)
- T-6.2s  enemy_damaged ×6  (@CharacterBody2D@68356, 2.0)
- T-6.2s  boss_hp_changed  (1641.325175, 1687.325175)
- T-6.3s  enemy_damaged ×7  (CEOMech, 2.0)
- T-6.4s  boss_hp_changed  (1671.325175, 1687.325175)
- T-6.4s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-6.4s  boss_hp_changed  (1643.325175, 1687.325175)
- T-6.4s  enemy_damaged  (@CharacterBody2D@67861, 2.0)
- T-6.4s  damage_dealt  (8.05, (3770,1222), false)
- T-6.4s  enemy_damaged  (null, 8.05)
- T-6.4s  player_enemy_damage_context  (null, {…5})
- T-6.4s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-6.4s  boss_hp_changed  (1645.325175, 1687.325175)
- T-6.4s  enemy_damaged  (@CharacterBody2D@67439, 2.7)
- T-6.4s  weapon_fired  (BiohazardSpitter, (-1,1))
- T-6.5s  enemy_damaged ×3  (@CharacterBody2D@68356, 2.0)
- T-6.5s  boss_hp_changed  (1647.325175, 1687.325175)
- T-6.5s  enemy_damaged ×7  (CEOMech, 2.0)
- T-6.6s  boss_hp_changed  (1673.325175, 1687.325175)
- T-6.6s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-6.6s  boss_hp_changed  (1649.325175, 1687.325175)
- T-6.6s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-6.6s  boss_hp_changed  (1651.325175, 1687.325175)
- T-6.7s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-6.7s  boss_hp_changed  (1653.325175, 1687.325175)
- T-6.8s  enemy_damaged ×2  (null, 2.0)
- T-6.8s  scrap_gained  (2)
- T-6.8s  player_stats_changed  ({…3})
- T-6.8s  player_healed  (1.0)
- T-6.8s  enemy_killed  (null, (4373,1505))
- T-6.8s  enemy_damaged  (@CharacterBody2D@67733, 2.0)
- T-6.8s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-6.9s  enemy_damaged ×3  (CEOMech, 2.0)
- T-6.9s  boss_hp_changed  (1675.325175, 1687.325175)
- T-6.9s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-6.9s  boss_hp_changed  (1655.325175, 1687.325175)
- T-6.9s  enemy_damaged  (@CharacterBody2D@67861, 2.0)
- T-6.9s  weapon_fired  (PagerBombe, (-1,-1))
- T-6.9s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-6.9s  boss_hp_changed  (1657.325175, 1687.325175)
- T-6.9s  enemy_damaged  (@CharacterBody2D@67439, 2.7)
- T-6.9s  xp_changed  (3100, 5469, 33)
- T-6.9s  xp_gem_collected  (2)
- T-6.9s  xp_changed  (3094, 5469, 33)
- T-6.9s  xp_gem_collected  (4)
- T-7.0s  enemy_damaged ×3  (@CharacterBody2D@68356, 2.0)
- T-7.0s  boss_hp_changed  (1659.325175, 1687.325175)
- T-7.0s  xp_changed  (3082, 5469, 33)
- T-7.0s  xp_gem_collected  (2)
- T-7.0s  xp_changed  (3076, 5469, 33)
- T-7.0s  xp_gem_collected  (4)
- T-7.0s  xp_changed  (3064, 5469, 33)
- T-7.0s  xp_gem_collected  (4)
- T-7.0s  xp_changed  (3052, 5469, 33)
- T-7.0s  xp_gem_collected  (13)
- T-7.0s  xp_changed  (3015, 5469, 33)
- T-7.0s  xp_gem_collected  (2)
- T-7.0s  xp_changed  (3009, 5469, 33)
- T-7.0s  xp_gem_collected  (2)
- T-7.0s  enemy_damaged  (@CharacterBody2D@67439, 2.7)
- T-7.0s  xp_changed  (3003, 5469, 33)
- T-7.0s  xp_gem_collected  (2)
- T-7.1s  enemy_damaged ×2  (@CharacterBody2D@67733, 2.0)
- T-7.1s  weapon_fired  (DerWischmopp, (-0,-1))
- T-7.1s  damage_dealt  (18.4, (3919,1328), false)
- T-7.1s  enemy_damaged  (null, 18.4)
- T-7.1s  scrap_gained  (1)
- T-7.1s  player_stats_changed  ({…3})
- T-7.1s  player_healed  (1.0)
- T-7.1s  enemy_killed  (null, (3919,1328))
- T-7.1s  player_enemy_damage_context  (null, {…5})
- T-7.1s  enemy_damaged ×4  (CEOMech, 2.0)
- T-7.1s  boss_hp_changed  (1677.325175, 1687.325175)
- T-7.1s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-7.1s  boss_hp_changed  (1661.325175, 1687.325175)
- T-7.1s  enemy_damaged ×3  (@CharacterBody2D@68356, 2.0)
- T-7.1s  boss_hp_changed  (1663.325175, 1687.325175)
- T-7.2s  enemy_damaged ×4  (@CharacterBody2D@68356, 2.0)
- T-7.2s  boss_hp_changed  (1665.325175, 1687.325175)
- T-7.2s  weapon_fired  (BiohazardSpitter, (-0,-1))
- T-7.2s  damage_dealt  (8.05, (3907,1300), false)
- T-7.2s  enemy_damaged  (null, 8.05)
- T-7.2s  player_enemy_damage_context  (null, {…5})
- T-7.3s  player_stats_changed  ({…3})
- T-7.3s  player_healed  (20.0)
- T-7.3s  xp_changed  (2997, 5469, 33)
- T-7.3s  xp_gem_collected  (2)
- T-7.3s  xp_changed  (2991, 5469, 33)
- T-7.3s  xp_gem_collected  (2)
- T-7.4s  damage_dealt  (8.05, (3901,1377), false)
- T-7.4s  enemy_damaged  (null, 8.05)
- T-7.4s  scrap_gained  (1)
- T-7.4s  player_stats_changed  ({…3})
- T-7.4s  player_healed  (1.0)
- T-7.4s  enemy_killed  (null, (3901,1377))
- T-7.4s  player_enemy_damage_context  (null, {…5})
- T-7.4s  enemy_damaged  (CEOMech, 2.0)
- T-7.4s  boss_hp_changed  (1679.325175, 1687.325175)
- T-7.4s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-7.4s  boss_hp_changed  (1667.325175, 1687.325175)
- T-7.4s  enemy_damaged  (@CharacterBody2D@67861, 2.0)
- T-7.4s  xp_changed  (2985, 5469, 33)
- T-7.4s  xp_gem_collected  (2)
- T-7.4s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-7.4s  boss_hp_changed  (1669.325175, 1687.325175)
- T-7.4s  enemy_damaged ×2  (@CharacterBody2D@67439, 2.0)
- T-7.5s  weapon_fired  (DerWischmopp, (-1,-1))
- T-7.5s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-7.5s  boss_hp_changed  (1671.325175, 1687.325175)
- T-7.5s  damage_dealt  (8.05, (3815,1599), false)
- T-7.5s  enemy_damaged  (@CharacterBody2D@67439, 8.05)
- T-7.5s  player_enemy_damage_context  (@CharacterBody2D@67439, {…5})
- T-7.5s  damage_dealt  (8.05, (3897,1280), false)
- T-7.5s  enemy_damaged  (null, 8.05)
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.6s  enemy_damaged  (null, 2.0)
- T-7.6s  scrap_gained  (3)
- T-7.6s  player_stats_changed  ({…3})
- T-7.6s  player_healed  (1.0)
- T-7.6s  enemy_killed  (null, (4385,1121))
- T-7.6s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-7.6s  enemy_damaged  (CEOMech, 2.0)
- T-7.6s  boss_hp_changed  (1681.325175, 1687.325175)
- T-7.6s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-7.6s  boss_hp_changed  (1673.325175, 1687.325175)
- T-7.6s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-7.6s  boss_hp_changed  (1675.325175, 1687.325175)
- T-7.7s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-7.7s  boss_hp_changed  (1677.325175, 1687.325175)
- T-7.7s  enemy_damaged  (@CharacterBody2D@64423, 16.30125)
- T-7.8s  damage_dealt  (12.075, (4018,1141), true)
- T-7.8s  enemy_damaged  (null, 12.075)
- T-7.8s  scrap_gained  (1)
- T-7.8s  player_stats_changed  ({…3})
- T-7.8s  player_healed  (1.0)
- T-7.8s  enemy_killed  (null, (4018,1141))
- T-7.8s  player_enemy_damage_context  (null, {…5})
- T-7.8s  enemy_damaged ×2  (CEOMech, 2.0)
- T-7.9s  boss_hp_changed  (1683.325175, 1687.325175)
- T-7.9s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-7.9s  boss_hp_changed  (1679.325175, 1687.325175)
- T-7.9s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-7.9s  boss_hp_changed  (1681.325175, 1687.325175)
- T-7.9s  enemy_damaged ×2  (@CharacterBody2D@68356, 2.0)
- T-8.0s  boss_hp_changed  (1683.325175, 1687.325175)
- T-8.0s  weapon_fired  (BiohazardSpitter, (-1,-0))
- T-8.0s  player_healed  (1.0)
- T-8.0s  player_stats_changed  ({…3})
- T-8.0s  player_healed  (1.0)
- T-8.0s  enemy_damaged ×2  (null, 2.0)
- T-8.1s  xp_changed  (2979, 5469, 33)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  enemy_damaged  (CEOMech, 2.0)
- T-8.1s  boss_hp_changed  (1685.325175, 1687.325175)
- T-8.1s  enemy_damaged  (@CharacterBody2D@68356, 2.0)
- T-8.1s  boss_hp_changed  (1685.325175, 1687.325175)

### Screenshot
![Bug 17](screenshots/bug_017_20260528_193525.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Spritesheet vom Boss ist zu klein, das muss auf 3x Klausgröße skaliert werden. Hintergrund korrigiere ich auf transparent.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=jurgen Lv1, aktive Waffen=[DerWischmopp, PagerBombe, BiohazardSpitter], Position=(4175.6, 1398.7). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

### Resolution — 2026-05-28
**Betroffene Datei:** `scenes/enemies/01_office/ceo_mech.tscn`

**Berechnung:** Klaus-Sheet ist 2720×2944 mit 5×4 Frames = 544×736 px/Frame. Scale 0.102 → ~75 px gerenderte Höhe. **3× Klausgröße = 225 px**. CEO-Mech Frame ist 256×256 (4×4 Sheet, 1024×1024 Gesamt) → benötigte Scale = 225/256 ≈ **0.88**.

**Fix:** `WalkSprite.scale` von `Vector2(0.4, 0.4)` auf `Vector2(0.88, 0.88)` erhöht — Faktor 2.2× gegenüber vorher, was den Mech jetzt deutlich wuchtiger macht (~225×225 statt ~100×100 gerendert).

**Anmerkung zur Transparenz:** User hat den Hintergrund des Spritesheets parallel selbst auf transparent korrigiert. Mit transparent + Phase-Glow-Shader (Bug-Vorgänger) leuchtet jetzt nur die Mech-Silhouette farbig — der quadratische Hintergrund-Frame ist nicht mehr sichtbar.

**Verifikation:** CEO-Mech sollte jetzt sichtbar größer sein als Klaus (~3× Höhe). Falls noch zu klein/groß: einzige Schraube ist die `scale` in der tscn.

---
## Bug #18 — 2026-05-28T19:47:16  · **STATUS: RESOLVED** (2026-05-28)
**Severity:** Bug
**Build:** 0.1.0-alpha · session a9c9
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Sat, 11 Apr 2026 19:24:21 +0000 · X11 · nvidia 590.48.01
**Renderer:** forward_plus · VSync off · Resolution 5120x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/main_server_room.tscn (Arena 1)
- **Run-Zeit:** 29:44 · **Biom-Zeit:** 29:44
- **Char:** jurgen · **Level:** 34 · **XP:** 201
- **HP:** 100/100 · **Coins:** 4661
- **Aktive Waffen:** @Node2D@74149, PagerBombe, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (1561.7, -13.3)

### Beschreibung
> Jürgen läuft rückwärts...

### Letzte 10 s Events (jüngste zuerst)
- T-1.5s  pause_toggled  (true)
- T-1.7s  weapon_fired  (PagerBombe, (1,-0))
- T-2.1s  enemy_damaged  (null, 9.45)
- T-2.1s  scrap_gained  (1)
- T-2.1s  enemy_killed  (null, (1729,11))
- T-2.2s  damage_dealt  (9.45, (1725,13), false)
- T-2.2s  enemy_damaged  (null, 9.45)
- T-2.2s  player_enemy_damage_context  (null, {…5})
- T-2.3s  xp_changed  (551, 6562, 34)
- T-2.3s  xp_gem_collected  (2)
- T-2.4s  weapon_fired  (BiohazardSpitter, (1,0))
- T-2.4s  xp_changed  (546, 6562, 34)
- T-2.4s  xp_gem_collected  (2)
- T-2.4s  xp_changed  (541, 6562, 34)
- T-2.4s  xp_gem_collected  (2)
- T-2.5s  enemy_damaged  (null, 2.7)
- T-2.5s  xp_changed  (536, 6562, 34)
- T-2.5s  xp_gem_collected  (2)
- T-2.6s  enemy_damaged  (null, 7.0)
- T-2.6s  xp_changed  (531, 6562, 34)
- T-2.6s  xp_gem_collected  (2)
- T-2.7s  xp_changed  (526, 6562, 34)
- T-2.7s  xp_gem_collected  (2)
- T-2.8s  xp_changed  (521, 6562, 34)
- T-2.8s  xp_gem_collected  (4)
- T-2.8s  xp_changed  (512, 6562, 34)
- T-2.8s  xp_gem_collected  (2)
- T-2.9s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-2.9s  xp_changed  (507, 6562, 34)
- T-2.9s  xp_gem_collected  (2)
- T-2.9s  xp_changed  (502, 6562, 34)
- T-2.9s  xp_gem_collected  (2)
- T-3.0s  xp_changed  (497, 6562, 34)
- T-3.0s  xp_gem_collected  (4)
- T-3.0s  xp_changed  (488, 6562, 34)
- T-3.0s  xp_gem_collected  (2)
- T-3.0s  damage_dealt  (7.0, (1750,7), false)
- T-3.0s  enemy_damaged  (null, 7.0)
- T-3.0s  player_enemy_damage_context  (null, {…5})
- T-3.1s  xp_changed  (483, 6562, 34)
- T-3.1s  xp_gem_collected  (2)
- T-3.1s  xp_changed  (478, 6562, 34)
- T-3.1s  xp_gem_collected  (2)
- T-3.2s  xp_changed  (473, 6562, 34)
- T-3.2s  xp_gem_collected  (2)
- T-3.3s  weapon_fired ×2  (BiohazardSpitter, (1,-0))
- T-3.9s  xp_changed  (468, 6562, 34)
- T-3.9s  xp_gem_collected  (2)
- T-4.0s  xp_changed  (463, 6562, 34)
- T-4.0s  xp_gem_collected  (4)
- T-4.1s  xp_changed  (454, 6562, 34)
- T-4.1s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (449, 6562, 34)
- T-4.2s  xp_gem_collected  (2)
- T-4.3s  enemy_damaged  (null, 2.7)
- T-4.3s  scrap_gained  (2)
- T-4.3s  enemy_killed  (null, (1498,138))
- T-4.3s  enemy_damaged ×3  (null, 9.45)
- T-4.4s  scrap_gained  (2)
- T-4.4s  enemy_killed  (null, (1483,131))
- T-4.4s  xp_changed  (444, 6562, 34)
- T-4.4s  xp_gem_collected  (2)
- T-4.4s  enemy_damaged ×2  (null, 7.0)
- T-4.4s  damage_dealt  (7.0, (1490,127), false)
- T-4.4s  enemy_damaged  (null, 7.0)
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.5s  damage_dealt  (7.0, (1474,106), false)
- T-4.5s  enemy_damaged  (null, 7.0)
- T-4.5s  scrap_gained  (2)
- T-4.5s  enemy_killed  (null, (1474,106))
- T-4.5s  player_enemy_damage_context  (null, {…5})
- T-4.5s  weapon_fired  (@Node2D@74149, (1,-1))
- T-4.5s  enemy_damaged  (null, 9.45)
- T-4.5s  scrap_gained  (3)
- T-4.5s  enemy_killed  (null, (1574,27))
- T-4.5s  weapon_fired  (BiohazardSpitter, (1,-1))
- T-4.8s  enemy_damaged ×5  (null, 2.7)
- T-4.8s  scrap_gained  (3)
- T-4.8s  enemy_killed  (null, (1559,1))
- T-4.8s  enemy_damaged  (null, 2.7)
- T-4.8s  scrap_gained  (3)
- T-4.8s  enemy_killed  (null, (1537,14))
- T-4.8s  damage_dealt  (7.0, (1484,97), false)
- T-4.8s  enemy_damaged  (null, 7.0)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  enemy_damaged ×5  (null, 9.45)
- T-4.9s  scrap_gained  (2)
- T-4.9s  enemy_killed  (null, (1569,23))
- T-4.9s  enemy_damaged  (null, 9.45)
- T-4.9s  damage_dealt  (9.45, (1570,23), false)
- T-4.9s  enemy_damaged  (null, 9.45)
- T-4.9s  player_enemy_damage_context  (null, {…5})
- T-5.0s  weapon_fired ×2  (BiohazardSpitter, (1,-0))
- T-5.3s  damage_dealt  (7.0, (1484,98), false)
- T-5.3s  enemy_damaged  (null, 7.0)
- T-5.3s  player_enemy_damage_context  (null, {…5})
- T-5.3s  enemy_damaged ×8  (null, 7.0)
- T-5.5s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-5.6s  damage_dealt  (9.45, (1468,-37), false)
- T-5.6s  enemy_damaged  (null, 9.45)
- T-5.6s  scrap_gained  (2)
- T-5.6s  enemy_killed  (null, (1468,-37))
- T-5.6s  player_enemy_damage_context  (null, {…5})
- T-5.7s  enemy_damaged  (null, 7.0)
- T-5.8s  damage_dealt  (7.0, (1586,-18), false)
- T-5.8s  enemy_damaged  (null, 7.0)
- T-5.8s  player_enemy_damage_context  (null, {…5})
- T-6.0s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-6.1s  enemy_damaged ×2  (null, 7.0)
- T-6.1s  xp_changed  (439, 6562, 34)
- T-6.1s  xp_gem_collected  (2)
- T-6.1s  xp_changed  (434, 6562, 34)
- T-6.1s  xp_gem_collected  (2)
- T-6.2s  damage_dealt  (7.0, (1307,45), false)
- T-6.2s  enemy_damaged  (null, 7.0)
- T-6.2s  scrap_gained  (3)
- T-6.2s  enemy_killed  (null, (1307,45))
- T-6.2s  player_enemy_damage_context  (null, {…5})
- T-6.2s  damage_dealt  (7.0, (1308,43), false)
- T-6.2s  enemy_damaged  (null, 7.0)
- T-6.2s  player_enemy_damage_context  (null, {…5})
- T-6.4s  damage_dealt  (7.0, (1329,40), false)
- T-6.4s  enemy_damaged  (null, 7.0)
- T-6.4s  player_enemy_damage_context  (null, {…5})
- T-6.4s  damage_dealt  (7.0, (1333,38), false)
- T-6.4s  enemy_damaged  (null, 7.0)
- T-6.4s  player_enemy_damage_context  (null, {…5})
- T-6.5s  weapon_fired ×2  (@Node2D@74149, (1,-0))
- T-6.6s  damage_dealt  (7.0, (1463,-34), false)
- T-6.6s  enemy_damaged  (null, 7.0)
- T-6.6s  player_enemy_damage_context  (null, {…5})
- T-6.7s  weapon_fired  (PagerBombe, (1,-0))
- T-7.0s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-7.5s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-8.0s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-8.3s  weapon_fired  (PagerBombe, (1,-0))

### Screenshot
![Bug 18](screenshots/bug_018_20260528_194715.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Jürgen läuft rückwärts...". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_server_room.tscn Arena 1, Char=jurgen Lv34, aktive Waffen=[@Node2D@74149, PagerBombe, BiohazardSpitter], Position=(1561.7, -13.3). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

### Resolution — 2026-05-28
**Verhältnis zu Bug #9:** Selbes Pattern wie damals beim Praktikant (intern_minion) — AI-generierte Walk-Sheets liefern manchmal eine umgekehrte Frame-Reihenfolge, vorwärts gespielt sieht es aus wie ein Rückwärts-Lauf.

**Betroffene Dateien:**
- `scripts/characters/player_sprite.gd` — neuer Export
- `scenes/characters/jurgen.tscn` — Aktivierung pro Charakter

**Fix:**
1. **Neuer Export** in `player_sprite.gd`:
   ```gdscript
   @export var reverse_walk: bool = false
   ```
2. **Frame-Iteration** in der non-directional Branch (`total_frames > 0`) nutzt den Flag:
   ```gdscript
   var step: int = -1 if reverse_walk else 1
   _current_frame = (_current_frame + step + total_frames) % total_frames
   ```
3. **`jurgen.tscn`**: `reverse_walk = true` gesetzt — alle anderen Chars unverändert (default false).

**Warum nicht das PNG rebuild?** Die Asset-Pipeline (AI-Generation → Spritesheet-Build) ist außer Scope. Code-Fix ist trivial reversibel und braucht keine Asset-Re-Generation. Falls später bei einem anderen Char nochmal das gleiche Problem auftaucht: ein bool im tscn-Inspector setzen.

**Verifikation:** Jürgens Walk-Cycle muss visuell in Bewegungsrichtung laufen — Beine "schieben" nach hinten weg statt nach vorne.

---
## Bug #27 — 2026-05-29T11:02:39
**Severity:** Suggestion
**Status:** IMPLEMENTED (2026-06-01)
**Build:** 0.1.0-alpha · session 3027
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/main_ceo_arena.tscn (Arena 2)
- **Run-Zeit:** 05:22 · **Biom-Zeit:** 05:22
- **Char:** jurgen · **Level:** 1 · **XP:** 0
- **HP:** 215/215 · **Coins:** 282
- **Aktive Waffen:** DerWischmopp, ImprovisiertsTaschenmesser, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (1661.6, 1108.3)

### Beschreibung
> SHOCK-status effekt und kleiner periodischer 1DPS DOT, 5% chance auf andere gegner zu hüpfen. kabelpeitsche zusatzfeature.

### Resolution — 2026-06-01 (Feature umgesetzt)
Feature-Request für die **Kabelpeitsche** umgesetzt. Fast alle Bausteine existierten (Status-System mit generischem DOT-Tick, Chain-Lightning-Runner) — primär Konfiguration + Glue.

1. **Neuer Status `SHOCK`** — `status_effect_data.gd` (Enum-Index 11, ans Ende → .tres-Index-stabil) + Tint/Puls/Priority in `status_effect_component.gd` (elektrisches Cyan, 8 Hz Puls).
2. **`resources/status_effects/shock_data.tres`** — `dps=1.0, tick_rate=0.5, duration=3.0` → 0.5 Schaden alle 0.5s = dein "kleiner periodischer 1-DPS-DOT".
3. **SHOCK bei jedem Treffer** — `kabel_peitsche_weapon._fire_impl` setzt `proj.set_status(SHOCK_DATA, 1.0)` pro Projektil; der bestehende `Projectile._try_apply_status`-Hook appliziert SHOCK auf jeden direkten Treffer.
4. **5%-Chain pro Treffer, additiv** (User-Wahl) — jeder Treffer rollt 5% (`CHAIN_PROC_CHANCE`) → spawnt einen `ChainLightningRunner` (2 Sprünge) vom getroffenen Gegner, **zusätzlich** zur garantierten Overclock-Kette (jeder 3. Treffer). Gesprungene Ziele werden via neuem optionalem `status`-Parameter in `ChainLightningRunner.start()` ebenfalls geschockt.

**Dateien:** `status_effect_data.gd`, `status_effect_component.gd`, neu `shock_data.tres`, `kabel_peitsche_weapon.gd`, `chain_lightning_runner.gd`. **Tests:** `tests/features/test_shock_status.gd` (Status-Integrität + DOT-Mathe) — grün.

### Letzte 10 s Events (jüngste zuerst)
- T-1.1s  pause_toggled  (true)
- T-1.3s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-1.6s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-1.9s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-2.2s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-2.9s  enemy_damaged  (null, 13.7025)
- T-2.9s  scrap_gained  (1)
- T-2.9s  enemy_killed  (null, (1604,1701))
- T-3.3s  enemy_damaged ×2  (null, 13.7025)
- T-3.8s  enemy_damaged ×2  (null, 10.15)
- T-4.3s  damage_dealt  (40.6, (1582,1701), false)
- T-4.3s  enemy_damaged  (null, 40.6)
- T-4.3s  player_enemy_damage_context  (null, {…5})
- T-4.4s  enemy_damaged  (null, 13.7025)
- T-4.4s  scrap_gained  (1)
- T-4.4s  enemy_killed  (null, (1248,1097))
- T-4.6s  enemy_damaged ×2  (null, 13.7025)
- T-5.0s  player_healed  (1.0)
- T-5.0s  player_stats_changed  ({…5})
- T-5.0s  player_healed  (1.0)
- T-5.1s  xp_changed  (165, 425, 19)
- T-5.1s  xp_gem_collected  (2)
- T-5.1s  xp_changed  (161, 425, 19)
- T-5.1s  xp_gem_collected  (2)
- T-5.1s  xp_changed  (157, 425, 19)
- T-5.1s  xp_gem_collected  (2)
- T-5.2s  xp_changed  (153, 425, 19)
- T-5.2s  xp_gem_collected  (4)
- T-5.2s  enemy_damaged  (null, 2.7)
- T-5.2s  weapon_fired  (ImprovisiertsTaschenmesser, (-1,0))
- T-5.2s  damage_dealt  (31.32, (1941,1267), false)
- T-5.2s  enemy_damaged  (null, 31.32)
- T-5.2s  scrap_gained  (2)
- T-5.2s  enemy_killed  (null, (1941,1267))
- T-5.2s  player_enemy_damage_context  (null, {…5})
- T-5.3s  enemy_damaged ×2  (null, 2.7)
- T-5.4s  weapon_fired ×2  (BiohazardSpitter, (-1,0))
- T-5.6s  enemy_damaged ×4  (null, 10.15)
- T-5.7s  xp_changed  (145, 425, 19)
- T-5.7s  xp_gem_collected  (2)
- T-5.7s  xp_changed  (141, 425, 19)
- T-5.7s  xp_gem_collected  (2)
- T-5.7s  xp_changed  (137, 425, 19)
- T-5.7s  xp_gem_collected  (2)
- T-5.7s  xp_changed  (133, 425, 19)
- T-5.7s  xp_gem_collected  (2)
- T-5.7s  xp_changed  (129, 425, 19)
- T-5.7s  xp_gem_collected  (4)
- T-5.7s  xp_changed  (121, 425, 19)
- T-5.7s  xp_gem_collected  (4)
- T-5.8s  xp_changed  (113, 425, 19)
- T-5.8s  xp_gem_collected  (2)
- T-5.8s  xp_changed  (109, 425, 19)
- T-5.8s  xp_gem_collected  (4)
- T-5.8s  xp_changed  (101, 425, 19)
- T-5.8s  xp_gem_collected  (13)
- T-5.8s  player_healed  (1.0)
- T-5.8s  player_stats_changed  ({…5})
- T-5.8s  player_healed  (1.0)
- T-5.8s  weapon_fired ×2  (DerWischmopp, (0,-1))
- T-5.8s  damage_dealt  (58.725, (2099,1157), false)
- T-5.8s  enemy_damaged  (null, 58.725)
- T-5.8s  scrap_gained  (2)
- T-5.8s  enemy_killed  (null, (2099,1157))
- T-5.8s  player_enemy_damage_context  (null, {…5})
- T-5.9s  enemy_damaged  (null, 2.0)
- T-5.9s  weapon_fired  (ImprovisiertsTaschenmesser, (1,-1))
- T-5.9s  damage_dealt  (31.32, (2107,1146), false)
- T-5.9s  enemy_damaged  (null, 31.32)
- T-5.9s  player_enemy_damage_context  (null, {…5})
- T-5.9s  enemy_damaged ×3  (null, 10.15)
- T-6.0s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (10.15, (2120,1142), false)
- T-6.1s  enemy_damaged  (null, 10.15)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (10.15, (2120,1142), false)
- T-6.1s  enemy_damaged  (null, 10.15)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (10.15, (2120,1142), false)
- T-6.1s  enemy_damaged  (null, 10.15)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (40.6, (2121,1142), false)
- T-6.1s  enemy_damaged  (null, 40.6)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (10.15, (2121,1142), false)
- T-6.1s  enemy_damaged  (null, 10.15)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  weapon_fired ×2  (DerWischmopp, (1,0))
- T-6.1s  damage_dealt  (23.2, (2122,1142), false)
- T-6.1s  enemy_damaged  (null, 23.2)
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  damage_dealt  (10.15, (1872,1271), false)
- T-6.1s  enemy_damaged  (null, 10.15)
- T-6.1s  player_enemy_damage_context ×2  (null, {…5})
- T-6.3s  weapon_fired  (ImprovisiertsTaschenmesser, (1,0))
- T-6.3s  damage_dealt  (23.2, (2133,1147), false)
- T-6.3s  enemy_damaged  (null, 23.2)
- T-6.3s  player_enemy_damage_context  (null, {…5})
- T-6.4s  weapon_fired ×2  (DerWischmopp, (1,0))
- T-6.4s  damage_dealt  (10.15, (1853,1271), false)
- T-6.4s  enemy_damaged  (null, 10.15)
- T-6.4s  player_enemy_damage_context  (null, {…5})
- T-6.5s  damage_dealt  (10.15, (2153,1154), false)
- T-6.5s  enemy_damaged  (null, 10.15)
- T-6.5s  player_enemy_damage_context  (null, {…5})
- T-6.5s  condition_met_for_unique  (dash_performed)
- T-6.7s  weapon_fired  (BiohazardSpitter, (-0,1))
- T-7.0s  weapon_fired  (BiohazardSpitter, (-0,1))
- T-7.2s  xp_changed  (77, 425, 19)
- T-7.2s  xp_gem_collected  (4)
- T-7.2s  xp_changed  (69, 425, 19)
- T-7.2s  xp_gem_collected  (2)
- T-7.3s  xp_changed  (65, 425, 19)
- T-7.3s  xp_gem_collected  (2)
- T-7.3s  player_healed  (1.0)
- T-7.3s  player_stats_changed  ({…5})
- T-7.3s  player_healed  (1.0)
- T-7.3s  damage_dealt  (40.6, (1850,1044), false)
- T-7.3s  enemy_damaged  (null, 40.6)
- T-7.3s  player_enemy_damage_context  (null, {…5})
- T-7.3s  damage_dealt  (10.15, (1850,1044), false)
- T-7.3s  enemy_damaged  (null, 10.15)
- T-7.3s  scrap_gained  (1)
- T-7.3s  enemy_killed  (null, (1850,1044))
- T-7.3s  player_enemy_damage_context  (null, {…5})
- T-7.3s  damage_dealt  (10.15, (1850,1044), false)
- T-7.3s  enemy_damaged  (null, 10.15)
- T-7.3s  player_enemy_damage_context  (null, {…5})
- T-7.4s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-7.4s  xp_changed  (61, 425, 19)
- T-7.4s  xp_gem_collected  (2)
- T-7.4s  xp_changed  (57, 425, 19)
- T-7.4s  xp_gem_collected  (2)
- T-7.4s  xp_changed  (53, 425, 19)
- T-7.4s  xp_gem_collected  (4)
- T-7.5s  weapon_fired  (DerWischmopp, (1,0))
- T-7.5s  damage_dealt  (23.2, (1855,1041), false)
- T-7.5s  enemy_damaged  (null, 23.2)
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.5s  damage_dealt  (92.8, (1886,1042), false)
- T-7.5s  enemy_damaged  (null, 92.8)
- T-7.5s  scrap_gained  (2)
- T-7.5s  enemy_killed  (null, (1886,1042))
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.5s  weapon_fired  (ImprovisiertsTaschenmesser, (1,0))
- T-7.5s  damage_dealt  (23.2, (1855,1041), false)
- T-7.5s  enemy_damaged  (null, 23.2)
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.5s  damage_dealt  (23.2, (1888,1042), false)
- T-7.5s  enemy_damaged  (null, 23.2)
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.6s  damage_dealt  (10.15, (1860,1040), false)
- T-7.6s  enemy_damaged  (null, 10.15)
- T-7.6s  player_enemy_damage_context ×2  (null, {…5})
- T-7.6s  damage_dealt  (10.15, (1860,1040), false)
- T-7.6s  enemy_damaged  (null, 10.15)
- T-7.6s  player_enemy_damage_context  (null, {…5})
- T-7.7s  weapon_fired  (BiohazardSpitter, (1,1))
- T-7.7s  damage_dealt  (10.15, (1862,1041), false)
- T-7.7s  enemy_damaged  (null, 10.15)
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.7s  damage_dealt  (10.15, (1862,1041), false)
- T-7.7s  enemy_damaged  (null, 10.15)
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.8s  weapon_fired  (DerWischmopp, (1,1))
- T-7.8s  player_enemy_damage_context  (null, {…5})
- T-7.8s  weapon_fired  (ImprovisiertsTaschenmesser, (1,1))
- T-7.8s  damage_dealt  (23.2, (1866,1044), false)
- T-7.8s  enemy_damaged  (null, 23.2)
- T-7.8s  player_enemy_damage_context  (null, {…5})
- T-8.0s  xp_changed  (45, 425, 19)
- T-8.0s  xp_gem_collected  (4)
- T-8.0s  xp_changed  (37, 425, 19)
- T-8.0s  xp_gem_collected  (2)
- T-8.0s  xp_changed  (33, 425, 19)
- T-8.0s  xp_gem_collected  (4)
- T-8.0s  weapon_fired  (BiohazardSpitter, (1,1))
- T-8.0s  xp_changed  (25, 425, 19)
- T-8.0s  xp_gem_collected  (2)
- T-8.1s  damage_dealt  (13.7025, (1692,922), false)
- T-8.1s  enemy_damaged  (null, 13.7025)
- T-8.1s  player_enemy_damage_context  (null, {…5})
- T-8.1s  damage_dealt  (13.7025, (1692,922), false)
- T-8.1s  enemy_damaged  (null, 13.7025)
- T-8.1s  scrap_gained  (1)
- T-8.1s  enemy_killed  (null, (1692,922))
- T-8.1s  player_enemy_damage_context  (null, {…5})
- T-8.1s  player_healed  (1.0)
- T-8.1s  player_stats_changed  ({…5})
- T-8.1s  player_healed  (1.0)
- T-8.1s  weapon_fired  (DerWischmopp, (-1,-0))
- T-8.1s  enemy_damaged  (null, 10.15)
- T-8.2s  xp_changed  (21, 425, 19)
- T-8.2s  xp_gem_collected  (2)
- T-8.2s  xp_changed  (17, 425, 19)
- T-8.2s  xp_gem_collected  (4)
- T-8.3s  xp_changed  (9, 425, 19)
- T-8.3s  xp_gem_collected  (2)
- T-8.3s  weapon_fired ×2  (ImprovisiertsTaschenmesser, (-1,1))
- T-8.4s  damage_dealt  (92.8, (1758,969), false)
- T-8.4s  enemy_damaged  (null, 92.8)
- T-8.4s  scrap_gained  (2)
- T-8.4s  enemy_killed  (null, (1758,969))
- T-8.4s  player_enemy_damage_context  (null, {…5})
- T-8.4s  damage_dealt  (10.15, (1758,974), false)
- T-8.4s  enemy_damaged  (null, 10.15)
- T-8.4s  player_enemy_damage_context  (null, {…5})
- T-8.4s  damage_dealt  (10.15, (1710,916), false)
- T-8.4s  enemy_damaged  (null, 10.15)
- T-8.4s  player_enemy_damage_context  (null, {…5})
- T-8.5s  weapon_fired  (DerWischmopp, (-1,0))
- T-8.5s  damage_dealt  (10.15, (1721,916), false)
- T-8.5s  enemy_damaged  (null, 10.15)
- T-8.5s  player_enemy_damage_context ×2  (null, {…5})
- T-8.5s  damage_dealt  (10.15, (1722,915), false)
- T-8.5s  enemy_damaged  (null, 10.15)
- T-8.5s  player_enemy_damage_context  (null, {…5})
- T-8.6s  weapon_fired  (BiohazardSpitter, (-1,0))
- T-8.6s  damage_dealt  (10.15, (1725,912), false)
- T-8.6s  enemy_damaged  (null, 10.15)
- T-8.6s  player_enemy_damage_context  (null, {…5})
- T-8.7s  weapon_fired ×2  (BiohazardSpitter, (-1,0))
- T-9.2s  weapon_fired  (BiohazardSpitter, (-1,1))
- T-9.5s  weapon_fired  (BiohazardSpitter, (-1,1))
- T-9.8s  weapon_fired  (BiohazardSpitter, (-1,1))

### Screenshot
![Bug 27](screenshots/bug_027_20260529_110239.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Suggestion: "SHOCK-status effekt und kleiner periodischer 1DPS DOT, 5% chance auf andere gegner zu hüpfen. kabelpeitsche zusatzfeature.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_ceo_arena.tscn Arena 2, Char=jurgen Lv1, aktive Waffen=[DerWischmopp, ImprovisiertsTaschenmesser, BiohazardSpitter], Position=(1661.6, 1108.3). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #28 — 2026-05-30T06:53:53.356786+00:00
<!-- remote:81726402-6414-4f0b-842a-33de5f5693b6 -->
**Severity:** Suggestion
**Status:** IMPLEMENTED (2026-06-01)
**Tester:** Druid
**Build:** 0.1.0-alpha · session e063
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/main_kantine.tscn (Arena 3.0)
- **Run-Zeit:** 02:05 · **Biom-Zeit:** 02:05
- **Char:** jurgen · **Level:** 1.0 · **XP:** 0.0
- **HP:** 171/175 · **Coins:** 99.0
- **Aktive Waffen:** DerWischmopp, PagerBombe
- **Passives:** (keine)
- **Position:** (-33.6, 15.4)

### Beschreibung
> Die Tiles in der Cafeteria/Kantine bitte rutschig machen, zumindest die grünen. Die Charakter sollen hier drüber rutschen.

### Resolution — 2026-06-01 (Feature umgesetzt)
Feature-Request umgesetzt. Die "grünen" Tiles sind laut User die zwei konkreten Assets `tile_cafeteria_03_01.png` / `tile_cafeteria_03_02.png` (= `_TIER3[0]/[1]` im prozeduralen `kantine_floor.gd`).

1. **Tile-Erkennung** — `KantineFloor.is_slippery_world_pos(world_pos)` prüft deterministisch über dieselbe `_in_blob()`+`_hash2()`-Logik wie `_pick_tile()`, ob die Player-Zelle eines der beiden Slip-Tiles zeigt. Damit ist "rutschig" pixelgenau dort, wo der Spieler die grünen Tiles **sieht**.
2. **Trägheits-Movement (Player, biome-neutral)** — neue Felder `slip_factor` + `move_velocity` auf `CharacterController`. `run.gd`/`idle.gd`: bei `slip_factor == 0` **unverändert instant** (null Effekt in allen anderen Arenen), bei `> 0` läuft die Velocity per `move_toward` der Eingabe nach (niedrige Beschleunigung) und behält Restschwung beim Loslassen (niedrige Friction) → echtes Gleiten.
3. **Driver** — `KantineFloor._process` führt `player.slip_factor` weich (0.15s-Blend) hoch/runter je nachdem ob der Player auf einem Slip-Tile steht.

**Nebenbefund (separater Task angelegt):** Die bestehenden Slow-Zonen (Toner-Pfütze, Cryo, Kantinen-Pfütze) verlangsamen den Spieler nie — sie schreiben `move_speed_multiplier`, das nur auf `EnemyBase` existiert, nicht am Player. Eigener Backlog-Task im PMTool.

**Dateien:** `kantine_floor.gd`, `character_controller.gd`, `run.gd`, `idle.gd`. **Tests:** `tests/features/test_kantine_slip.gd` (Slip-Erkennung == gezeichnete Tile-Wahl) — grün.

### Letzte 10 s Events (jüngste zuerst)
- T-2.6s  pause_toggled  (true)
- T-2.6s  enemy_damaged ×3  (null, 37.7)
- T-2.9s  scrap_gained  (3)
- T-2.9s  enemy_killed  (null, (-334,190))
- T-3.1s  enemy_damaged  (@CharacterBody2D@2622, 2.0)
- T-3.1s  weapon_fired  (PagerBombe, (0,-1))
- T-3.4s  enemy_damaged  (@CharacterBody2D@2622, 2.0)
- T-3.6s  enemy_damaged ×6  (KtSaladTosser, 2.0)
- T-4.3s  advance_room_requested
- T-4.3s  player_stats_changed  ({…5})
- T-4.3s  stats_recalculated
- T-4.3s  upgrade_collected  (Resource)
- T-9.5s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-9.6s  enemy_damaged  (@CharacterBody2D@2622, 2.0)
- T-9.6s  weapon_fired  (PagerBombe, (0,-1))
- T-9.6s  enemy_damaged ×2  (null, 56.55)
- T-9.8s  scrap_gained  (1)
- T-9.8s  enemy_killed  (null, (-640,-31))
- T-9.9s  enemy_damaged  (KtSaladTosser, 2.0)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Suggestion: "Die Tiles in der Cafeteria/Kantine bitte rutschig machen, zumindest die grünen. Die Charakter sollen hier drüber rutschen.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_kantine.tscn Arena 3.0, Char=jurgen Lv1.0, aktive Waffen=[DerWischmopp, PagerBombe], Position=(-33.6, 15.4). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, scripts/enemies/, scripts/passives/, scripts/rooms/).
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #32 — 2026-05-31T22:27:28.641885+00:00
<!-- remote:7fbb0bb9-c187-4373-9246-f2949aa20b1d -->
**Severity:** Bug
**Status:** RESOLVED (2026-06-01)
**Tester:** UNEEEEE
**Build:** 0.12 · session beff
**System:** Windows · 10.0.19045 · Windows · NVIDIA 32.0.15.9227
**Renderer:** forward_plus · VSync on · Resolution 1920x1080

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0.0)
- **Run-Zeit:** 09:43 · **Biom-Zeit:** 09:43
- **Char:** klaus · **Level:** 1.0 · **XP:** 0.0
- **HP:** 20/100 · **Coins:** 344.0
- **Aktive Waffen:** ToasterArm
- **Passives:** (keine)
- **Position:** (-4631.2, -1952.7)

### Beschreibung
> Ist es normal, dass in diesem Build Mobs manchmal geheilt werden, wenn man sie anschießt? Macht es tatsächlich schwer, die Abteilungsleiter Mini-Bosse zu killen

### Resolution — 2026-06-01
**Diagnostik:** Das vom Reporter verdächtigte **404-Upgrade ist unschuldig** — verifiziert via Code-Analyse: `glitch_404_effect.gd` produziert nur 0×/1×/4× Damage (MISS klammert auf `0.0`, nie negativ), und die gesamte Damage-Pipeline (`enemy_base.gd:149` + `health_component.gd`) klammert eingehenden Schaden auf `≥ 0` und ruft `take_damage` nur bei `> 0` auf. **An keiner Stelle kann Schaden in Heilung kippen.** *(Bewusst NICHT am 404-Effekt gefixt — der ist gesund.)*

**Echte Ursache:** Die wahrgenommene Heilung stammt von **Clipboard Karen** (`enemy_support_heal.gd`), einem *intendierten* Support-Heiler-Gegner. Sie heilt alle 3s den schwächsten Gegner in 200px-Reichweite um 15 HP — auch Abteilungsleiter. Spawnt im Office ab 210s, Abteilungsleiter ab 270s → koexistieren. Für den Spieler war die Heilung quasi unsichtbar (2px-Linie, 0.4s) → wirkte wie "Anschießen heilt den Mob".

**Fix (Telegraphing, Mechanik bleibt):** `scripts/enemies/states/enemy_support_heal.gd`
1. **Dauer-Aura**: pulsierender grüner Ring (34px, 0.8s-Sinus-Puls) dauerhaft unter Karen — markiert sie als Heiler, auch zwischen den Ticks. Spawnt in `enter()`, wird in `exit()` aufgeräumt.
2. **Kräftigerer Heal-Beam**: breite Glow-Linie (7px) + heller Kern (3px), z_index 50/51, hält 0.15s bevor er ausblendet. Geheiltes Ziel leuchtet stärker/länger grün.

**Effekt:** Der Spieler erkennt jetzt "kill the medic first". Heilung selbst unverändert (Balance-Entscheidung des Users: telegrafieren statt nerfen).

### Letzte 10 s Events (jüngste zuerst)
- T-3.8s  pause_toggled  (true)
- T-3.9s  damage_dealt  (6.5, (-4645,-1998), false)
- T-3.9s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-3.9s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-3.9s  weapon_fired  (ToasterArm, (0,-1))
- T-4.1s  damage_dealt  (26.0, (-4601,-2088), false)
- T-4.1s  enemy_damaged  (@CharacterBody2D@9151, 26.0)
- T-4.1s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-4.3s  weapon_fired  (ToasterArm, (0,-1))
- T-4.4s  damage_dealt  (6.5, (-4543,-2213), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-4.6s  condition_met_for_unique  (dash_performed)
- T-4.6s  weapon_fired  (ToasterArm, (1,-1))
- T-4.8s  damage_dealt  (6.5, (-4546,-2208), false)
- T-4.8s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-4.8s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-4.9s  weapon_fired  (ToasterArm, (1,-1))
- T-5.3s  weapon_fired  (ToasterArm, (1,1))
- T-5.5s  damage_dealt  (6.5, (-4438,-2092), false)
- T-5.5s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-5.5s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-5.6s  weapon_fired  (ToasterArm, (1,1))
- T-5.7s  damage_dealt  (26.0, (-4366,-2022), false)
- T-5.7s  enemy_damaged  (@CharacterBody2D@9151, 26.0)
- T-5.7s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-6.0s  weapon_fired  (ToasterArm, (1,1))
- T-6.3s  weapon_fired  (ToasterArm, (-0,1))
- T-6.5s  condition_met_for_unique  (dash_performed)
- T-6.7s  player_stats_changed  ({…5})
- T-6.7s  player_damaged  (26.104, @CharacterBody2D@9151)
- T-6.7s  damage_dealt  (6.5, (-4346,-1964), false)
- T-6.7s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-6.7s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-6.8s  weapon_fired  (ToasterArm, (0,1))
- T-6.9s  damage_dealt  (12.1875, (-4342,-1857), true)
- T-6.9s  enemy_damaged  (@CharacterBody2D@9151, 12.1875)
- T-6.9s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-7.1s  weapon_fired  (ToasterArm, (0,1))
- T-7.1s  damage_dealt  (6.5, (-4341,-1759), false)
- T-7.1s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-7.1s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-7.4s  weapon_fired  (ToasterArm, (0,1))
- T-7.7s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-7.8s  condition_met_for_unique  (dash_performed)
- T-7.8s  weapon_fired  (ToasterArm, (-0,1))
- T-8.1s  damage_dealt  (6.5, (-4350,-1704), false)
- T-8.1s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-8.1s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-8.1s  weapon_fired  (ToasterArm, (-0,1))
- T-8.3s  damage_dealt  (6.5, (-4370,-1599), false)
- T-8.3s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-8.3s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-8.5s  weapon_fired  (ToasterArm, (-0,1))
- T-8.6s  damage_dealt  (6.5, (-4393,-1468), false)
- T-8.6s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-8.6s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-8.8s  weapon_fired  (ToasterArm, (-0,1))
- T-8.9s  condition_met_for_unique  (dash_performed)
- T-9.1s  weapon_fired  (ToasterArm, (0,1))
- T-9.5s  weapon_fired  (ToasterArm, (-1,0))
- T-9.7s  condition_met_for_unique  (dash_performed)
- T-9.8s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})
- T-9.8s  weapon_fired  (ToasterArm, (-1,-0))
- T-10.0s  damage_dealt  (6.5, (-4664,-1563), false)
- T-10.0s  enemy_damaged  (@CharacterBody2D@9151, 6.5)
- T-10.0s  player_enemy_damage_context  (@CharacterBody2D@9151, {…5})

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Ist es normal, dass in diesem Build Mobs manchmal geheilt werden, wenn man sie anschießt? Am ehesten würd ich das auf das 404-Upgrade zurückführen. Machts tatsächlich schwer, die Marco Rubios zu killen". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0.0, Char=klaus Lv1.0, aktive Waffen=[ToasterArm], Position=(-4631.2, -1952.7). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, scripts/enemies/, scripts/passives/, scripts/rooms/).
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #33 — 2026-06-01T00:12:33.177524+00:00
<!-- remote:6158a3ef-c1b5-496b-9723-cde5f5dc21a7 -->
**Severity:** Bug
**Status:** RESOLVED (2026-06-01)
**Tester:** UNE
**Build:** 0.12 · session b531
**System:** Windows · 10.0.19045 · Windows · NVIDIA 32.0.15.9227
**Renderer:** forward_plus · VSync on · Resolution 1920x1080

### Run-Kontext
- **Biome:** res://scenes/arenas/main_ceo_arena.tscn (Arena 2.0)
- **Run-Zeit:** 29:50 · **Biom-Zeit:** 29:50
- **Char:** dr_fleisch · **Level:** 25.0 · **XP:** 66.0
- **HP:** 105/105 · **Coins:** 3324.0
- **Aktive Waffen:** @Node2D@87259, ToasterArm, Spreadsheet
- **Passives:** (keine)
- **Position:** (-30.6, 3137.6)

### Beschreibung
> Ab und zu gibt es random level ups, wenn man von Biome zu Biome weiterspielt, ohne zwischendrin einen neuen Run zu starten. Man levelt einmal, und paar Sekunden später sofort nochmal, ohne dass man zwischendrin noch neue Kristalle aufgesammelt hätte. Das ist schon seit einigen Builds so.

### Resolution — 2026-06-01
**Diagnostik:** XP-System & Cross-Biome-Restore sind **korrekt** — verifiziert: `xp_manager.gd` nutzt einen sauberen `while`-Loop (kein Rest-XP-Nachfeuern), und `arena_bootstrap.restore_player_state` setzt Level/XP synchron im `_ready` (kein Level-1-Race). *(Bewusst NICHT am XP-System gefixt.)*

**Echte Ursache:** Die "random level ups ohne Kristalle" sind gar keine Level-Ups, sondern der *intendierte* **30s-Auto-Upgrade-Timer** (`UPGRADE_OFFER_INTERVAL = 30.0`) in allen Wave-Arenen (`wave_arena_main.gd:269`). Arena 0 (`arena_main.gd`) hat diesen Timer **nicht** → erklärt exakt das gemeldete "von Biome zu Biome". Das "zweimal kurz nacheinander" entstand, weil ein echter Level-Up den 30s-Timer **nicht** zurücksetzte: levelte man bei z.B. Timer=29s, kam direkt nach der Level-Up-Karte die Timer-Karte hinterher.

**Fix:** `scripts/rooms/wave_arena_main.gd:319` — `_upgrade_timer = 0.0` am Anfang von `_on_player_leveled_up()`. Jeder Level-Up resettet jetzt den 30s-Timer → kein Doppel-Pop mehr innerhalb von Sekunden. Der 30s-Upgrade-Rhythmus selbst bleibt (User-Entscheidung: behalten + entkoppeln statt entfernen).

### Letzte 10 s Events (jüngste zuerst)
- T-1.1s  pause_toggled  (true)
- T-1.2s  damage_dealt  (15.525, (-11,3298), false)
- T-1.2s  enemy_damaged  (@CharacterBody2D@2619669, 15.525)
- T-1.2s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-1.2s  enemy_damaged ×2  (@CharacterBody2D@2619669, 2.7)
- T-1.2s  damage_dealt  (15.525, (-11,3297), false)
- T-1.2s  enemy_damaged  (@CharacterBody2D@2619669, 15.525)
- T-1.2s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-1.2s  damage_dealt  (15.525, (-11,3297), false)
- T-1.2s  enemy_damaged  (@CharacterBody2D@2619669, 15.525)
- T-1.2s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-1.3s  weapon_fired ×2  (@Node2D@87259, (0,1))
- T-1.3s  damage_dealt  (21.735, (-14,3296), false)
- T-1.3s  enemy_damaged  (@CharacterBody2D@2619669, 21.735)
- T-1.3s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-1.3s  advance_room_requested
- T-1.3s  player_stats_changed  ({…5})
- T-1.3s  stats_recalculated
- T-1.3s  upgrade_collected  (Resource)
- T-9.0s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-9.0s  enemy_damaged ×3  (@CharacterBody2D@2494177, 2.0)
- T-9.2s  damage_dealt  (15.525, (-14,3293), false)
- T-9.2s  enemy_damaged  (@CharacterBody2D@2619669, 15.525)
- T-9.2s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-9.2s  enemy_damaged  (@CharacterBody2D@2494177, 16.1)
- T-9.2s  damage_dealt  (11.5, (-11,3388), false)
- T-9.2s  enemy_damaged  (@CharacterBody2D@2494177, 11.5)
- T-9.2s  player_enemy_damage_context  (@CharacterBody2D@2494177, {…5})
- T-9.3s  weapon_fired  (ToasterArm, (0,1))
- T-9.4s  damage_dealt  (15.525, (-13,3287), false)
- T-9.4s  enemy_damaged  (@CharacterBody2D@2619669, 15.525)
- T-9.4s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-9.4s  enemy_damaged  (@CharacterBody2D@2619669, 2.7)
- T-9.4s  weapon_fired  (@Node2D@87259, (0,1))
- T-9.5s  enemy_damaged  (@CharacterBody2D@2619669, 16.1)
- T-9.6s  weapon_fired  (ToasterArm, (0,1))
- T-9.6s  damage_dealt  (16.1, (-15,3403), false)
- T-9.6s  enemy_damaged  (@CharacterBody2D@2494177, 16.1)
- T-9.6s  player_enemy_damage_context  (@CharacterBody2D@2494177, {…5})
- T-9.6s  damage_dealt  (11.5, (-11,3282), false)
- T-9.6s  enemy_damaged  (@CharacterBody2D@2619669, 11.5)
- T-9.6s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})
- T-9.9s  weapon_fired ×2  (@Node2D@87259, (1,1))
- T-9.9s  damage_dealt  (16.1, (-18,3281), false)
- T-9.9s  enemy_damaged  (@CharacterBody2D@2619669, 16.1)
- T-9.9s  player_enemy_damage_context  (@CharacterBody2D@2619669, {…5})

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Ab und zu gibt es random level ups, wenn man von Biome zu Biome weiterspielt, ohne zwischendrin einen neuen Run zu starten. Man levelt einmal, und paar Sekunden später sofort nochmal, ohne dass man zwischendrin noch neue Kristalle aufgesammelt hätte. Das ist schon seit einigen Builds so.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_ceo_arena.tscn Arena 2.0, Char=dr_fleisch Lv25.0, aktive Waffen=[@Node2D@87259, ToasterArm, Spreadsheet], Position=(-30.6, 3137.6). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, scripts/enemies/, scripts/passives/, scripts/rooms/).
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #34 — 2026-06-01T00:43:39.940802+00:00
<!-- remote:4ea24f64-6e67-4c3f-aa69-4fd70b04ab82 -->
**Severity:** Bug
**Status:** RESOLVED (2026-06-01)
**Tester:** UNE
**Build:** 0.12 · session b531
**System:** Windows · 10.0.19045 · Windows · NVIDIA 32.0.15.9227
**Renderer:** forward_plus · VSync on · Resolution 1920x1080

### Run-Kontext
- **Biome:** res://scenes/arenas/main_fleshtek.tscn (Arena 5.0)
- **Run-Zeit:** 61:35 · **Biom-Zeit:** 61:35
- **Char:** dr_fleisch · **Level:** 26.0 · **XP:** 1051.0
- **HP:** 110/110 · **Coins:** 5761.0
- **Aktive Waffen:** @Node2D@3467967, ToasterArm, Spreadsheet
- **Passives:** (keine)
- **Position:** (-2415.7, 7657.2)

### Beschreibung
> Letzter Boss ist despawnt. Kein Boss Direction-Pfeil mehr da, aber HP Leiste existiert noch.

### Resolution — 2026-06-01
**Boss:** "Spritzen-Corona-Kugel" = Agile Transformation Boss (finaler FleshTek-Boss, `agile_transformation_boss.gd`).

**Root-Cause (Lifecycle-Asymmetrie):** Boss-Pfeil und Boss-HP-Leiste hingen an **unterschiedlichen** Mechanismen:
- **Pfeil** (`boss_indicator.gd:42-50`): per-Frame `is_instance_valid`-Sweep über die `"boss"`-Gruppe → verschwindet, sobald die Boss-Node weg ist, **signal-unabhängig**.
- **HP-Leiste** (`MMCHud.gd`): versteckte sich **nur** via `boss_died`-Signal **oder** `boss_hp_changed` mit `current <= 0`.

Wird die Boss-Node still ge-`queue_free`d (Despawn / verschluckter `boss_died`-Emit / Signal-Reihenfolge beim Tod), erreichte den HUD weder `boss_died` noch ein finaler HP=0-Tick → **Leiste blieb hängen, während der Pfeil schon weg war.** Exakt das gemeldete Symptom.

**Fix:** `hud/MMCHud.gd` — HP-Leiste an dieselbe Lebensdauer-Garantie wie den Pfeil gekoppelt. In `_process()` ein Sweep über die `"boss"`-Gruppe: lebt kein Boss mehr (und war vorher einer da → `_boss_seen_alive`-Guard gegen Fehl-Verstecken im Spawn-Frame), wird `_hide_boss_panel()` aufgerufen. Robust gegen **jeden** Silent-Free-Pfad, unabhängig davon welcher konkret zuschlug. Multi-Boss-Wellen (HR-Tribunal) sicher: versteckt erst wenn **alle** Bosse weg sind.

**Verifikation:** Headless-Projekt-Parse fehlerfrei. Live: finalen Boss besiegen/despawnen lassen → HP-Leiste verschwindet zusammen mit dem Pfeil.

### Letzte 10 s Events (jüngste zuerst)
- T-7.3s  pause_toggled  (true)
- T-7.3s  weapon_fired ×7  (ToasterArm, (-1,-1))
- T-8.0s  xp_changed  (1429, 2637, 29)
- T-8.0s  xp_gem_collected  (2)
- T-8.0s  xp_changed  (1424, 2637, 29)
- T-8.0s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1419, 2637, 29)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1414, 2637, 29)
- T-8.1s  xp_gem_collected  (2)
- T-8.2s  weapon_fired  (ToasterArm, (-1,-1))
- T-8.2s  xp_changed  (1409, 2637, 29)
- T-8.2s  xp_gem_collected  (2)
- T-8.2s  xp_changed  (1404, 2637, 29)
- T-8.2s  xp_gem_collected  (4)
- T-8.2s  xp_changed  (1395, 2637, 29)
- T-8.2s  xp_gem_collected  (2)
- T-8.3s  xp_changed  (1390, 2637, 29)
- T-8.3s  xp_gem_collected  (2)
- T-8.3s  weapon_fired  (@Node2D@3467967, (-1,-1))
- T-8.3s  xp_changed  (1385, 2637, 29)
- T-8.3s  xp_gem_collected  (2)
- T-8.3s  xp_changed  (1380, 2637, 29)
- T-8.3s  xp_gem_collected  (2)
- T-8.4s  weapon_fired  (ToasterArm, (-1,-1))
- T-8.4s  xp_changed  (1375, 2637, 29)
- T-8.4s  xp_gem_collected  (2)
- T-8.4s  player_stats_changed  ({…5})
- T-8.4s  player_healed  (20.0)
- T-8.5s  xp_changed  (1370, 2637, 29)
- T-8.5s  xp_gem_collected  (2)
- T-8.5s  xp_changed  (1365, 2637, 29)
- T-8.5s  xp_gem_collected  (2)
- T-8.6s  weapon_fired ×2  (ToasterArm, (-1,-0))
- T-8.6s  xp_changed  (1360, 2637, 29)
- T-8.6s  xp_gem_collected  (2)
- T-8.6s  xp_changed  (1355, 2637, 29)
- T-8.6s  xp_gem_collected  (2)
- T-8.8s  weapon_fired ×8  (ToasterArm, (-1,-1))
- T-9.8s  damage_dealt  (42.48046875, (-2721,7401), true)
- T-9.8s  enemy_damaged  (null, 42.48046875)
- T-9.8s  scrap_gained  (3)
- T-9.8s  player_stats_changed  ({…5})
- T-9.8s  player_healed  (1.0)
- T-9.8s  enemy_killed  (null, (-2721,7401))
- T-9.8s  player_enemy_damage_context  (null, {…5})
- T-9.8s  weapon_fired ×8  (ToasterArm, (-0,-1))

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Letzter Boss ist despawnt. Die Spritzen-Corona-Kugel. Kein Boss Pfeil mehr da, aber HP Leiste existiert noch.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_fleshtek.tscn Arena 5.0, Char=dr_fleisch Lv26.0, aktive Waffen=[@Node2D@3467967, ToasterArm, Spreadsheet], Position=(-2415.7, 7657.2). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, scripts/enemies/, scripts/passives/, scripts/rooms/).
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #35 — 2026-06-01T19:57:17
**Severity:** Bug
**Status:** RESOLVED (2026-06-01)
**Build:** 0.13 · session 0fff
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 02:49 · **Biom-Zeit:** 02:49
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 88/88 · **Coins:** 88
- **Aktive Waffen:** ToasterArm, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (153.1, -367.0)

### Beschreibung
> Alles und Klaus hat einen 3-fachen schatten, sieht komisch aus, kannst du das mal prüfen? vielleicht ist die streuung zu hoch?

### Resolution — 2026-06-01
**Betroffene Dateien:** `assets/shaders/shadow_blur.gdshader` + die 5 Atlas-Shadow-Setups (`enemy_sprite.gd`, `walk_loop_sprite.gd`, `hover_bob_sprite.gd`, `office_drone_sprite.gd`, `patch_tuesday_sprite.gd`).

**Root Cause (zwei sich verstärkende Faktoren):** Der Blob-Shadow-Shader nutzte einen **9-Tap-Box-Blur** mit absolutem Texel-Offset `ps = TEXTURE_PIXEL_SIZE * blur_size` (blur_size=21). Da `TEXTURE_PIXEL_SIZE` **und** `UV` bei `hframes`-Sprites **atlas-relativ** sind (Sub-Rect des ganzen Sheets, nicht 0..1 pro Frame), war dieser Offset ein riesiger Bruchteil der *einzelnen* Frame-Breite — bei Gegnern 8–12 %, beim Sheet-Downscale auf 128 px/Frame sogar 16–22 %. Bei nur 3 Taps pro Achse lasen sich diese Offsets als **3 getrennte Geisterkopien** statt als weicher Blur → exakt das gemeldete „3-fach Schatten / Streuung zu hoch". Latenter Zusatzbug: Der radiale Gradient (`length(UV-0.5)`) war auf die **Sheet-Mitte** zentriert statt auf den Frame.

**Fix:** Blur ist jetzt **frame-relativ und auflösungsunabhängig**:
1. Neuer Uniform `frame_uv = (1/hframes, 1/vframes)` (Default `(1,1)` für Standalone-Frame-Texturen wie Klaus' Shadow). Die 5 Atlas-Setups setzen ihn beim Material-Bau.
2. Offset = `frame_uv * spread` (spread=0.015 → sichtbarer Radius ~3 % der Frame, **konstant** über alle Entities statt 4–22 %).
3. Kernel von 9-Tap-Box auf **25-Tap-Gauss** (5×5, Gewichte [1,4,6,4,1]) verdichtet → glatt, keine diskreten Kopien.
4. Radial nutzt frame-lokale UV `fract(UV / frame_uv)` → korrekt auf den Frame zentriert.

**Bezug zum Sheet-Downscale (selbe Session):** Die 128px/Frame-Normalisierung hätte den Bug ohne diesen Fix verschärft (Offset war texel-absolut). Durch den frame-relativen Ansatz ist der Schatten jetzt robust gegen *jede* Sheet-Auflösung.

**Verifikation:** Headless: Shader lädt + kompiliert, alle 6 Sprite-Scripts parsen fehlerfrei, kein toter `blur_size`-Verweis mehr. Offset rechnerisch jetzt uniform 3 % statt 16–22 %. **Visuelle Sichtprüfung im Live-Spiel steht noch aus** (Shader-Pixel werden headless nicht rasterisiert) — falls der Blob zu weich/hart wirkt: einzige Schraube ist `spread` im Shader (kleiner = schärfer).

### Letzte 10 s Events (jüngste zuerst)
- T-1.3s  pause_toggled  (true)
- T-1.4s  weapon_fired  (ToasterArm, (1,-0))
- T-1.6s  weapon_fired  (ToasterArm, (1,-0))
- T-1.9s  weapon_fired  (ToasterArm, (1,-0))
- T-2.1s  damage_dealt  (13.0, (624,-459), false)
- T-2.1s  enemy_damaged  (null, 13.0)
- T-2.1s  scrap_gained  (1)
- T-2.1s  enemy_killed  (null, (624,-459))
- T-2.1s  player_enemy_damage_context  (null, {…5})
- T-2.2s  weapon_fired  (ToasterArm, (1,-0))
- T-2.3s  damage_dealt  (13.0, (629,-460), false)
- T-2.3s  enemy_damaged  (null, 13.0)
- T-2.3s  player_enemy_damage_context  (null, {…5})
- T-2.5s  weapon_fired  (ToasterArm, (1,-0))
- T-2.7s  weapon_fired  (ToasterArm, (1,-0))
- T-3.0s  weapon_fired  (ToasterArm, (1,-0))
- T-3.2s  advance_room_requested
- T-3.2s  player_stats_changed  ({…5})
- T-3.2s  stats_recalculated
- T-3.2s  upgrade_collected  (Resource)
- T-5.7s  xp_changed  (1, 39, 6)
- T-5.7s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-5.7s  player_leveled_up  (6)
- T-5.7s  xp_gem_collected  (2)
- T-5.8s  weapon_fired  (ToasterArm, (1,-0))
- T-6.1s  damage_dealt  (13.0, (-321,-139), false)
- T-6.1s  enemy_damaged  (null, 13.0)
- T-6.1s  scrap_gained  (2)
- T-6.1s  enemy_killed  (null, (-321,-139))
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.4s  weapon_fired  (ToasterArm, (-1,0))
- T-6.4s  damage_dealt  (13.0, (-328,-136), false)
- T-6.4s  enemy_damaged  (null, 13.0)
- T-6.4s  player_enemy_damage_context  (null, {…5})
- T-6.6s  weapon_fired  (ToasterArm, (-1,0))
- T-6.9s  weapon_fired  (ToasterArm, (-1,0))
- T-7.2s  weapon_fired  (ToasterArm, (-1,0))
- T-7.7s  damage_dealt  (19.5, (251,-394), true)
- T-7.7s  enemy_damaged  (null, 19.5)
- T-7.7s  scrap_gained  (1)
- T-7.7s  enemy_killed  (null, (251,-394))
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.8s  weapon_fired  (ToasterArm, (1,-0))
- T-8.0s  weapon_fired ×3  (ToasterArm, (1,-0))
- T-8.5s  weapon_fired  (ToasterArm, (1,-0))
- T-9.4s  damage_dealt  (18.2, (180,110), false)
- T-9.4s  enemy_damaged  (null, 18.2)
- T-9.4s  scrap_gained  (2)
- T-9.4s  enemy_killed  (null, (180,110))
- T-9.4s  player_enemy_damage_context  (null, {…5})
- T-9.6s  weapon_fired  (ToasterArm, (1,1))
- T-9.8s  xp_changed  (31, 33, 5)
- T-9.8s  xp_gem_collected  (2)
- T-9.9s  weapon_fired  (ToasterArm, (1,1))
- T-10.0s  xp_changed  (28, 33, 5)
- T-10.0s  xp_gem_collected  (2)

### Screenshot
![Bug 35](screenshots/bug_035_20260601_195717.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Alles und Klaus hat einen 3-fachen schatten, sieht komisch aus, kannst du das mal prüfen? vielleicht ist die streuung zu hoch?". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=klaus Lv1, aktive Waffen=[ToasterArm, BiohazardSpitter], Position=(153.1, -367.0). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #36 — 2026-06-01T20:00:02
**Severity:** Bug
**Status:** RESOLVED (2026-06-01)
**Build:** 0.13 · session 0fff
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 05:37 · **Biom-Zeit:** 05:37
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 88/88 · **Coins:** 296
- **Aktive Waffen:** ToasterArm, BiohazardSpitter, KabelPeitsche
- **Passives:** (keine)
- **Position:** (-294.3, -2468.1)

### Beschreibung
> Das was eben gestorben ist... das hat kein Sprite und ist unsichtbar, bitte prüfen.

### Resolution — 2026-06-01
**Diagnostik:** Der unsichtbare Gegner ist die **Corpo Drone** (`corpo_drone`, Trash-Enemy, spawnt im Office/Arena 0 — verifiziert via `scripts/arena_main.gd:19`+`:381`). Sie hatte gar keinen Sprite, weil ihre Scene auf eine **nicht mehr existierende Textur** zeigte.

**Root-Cause:** Beim Asset-Cleanup in Commit `7ae0170b` ("Spritesheets auf 128px/Frame normalisiert") wurde `corpo_drone_hover_4x4.png` von `…/trash/` in den neuen Unterordner `…/trash/corpo_drone/` verschoben. `corpo_drone.tscn` referenzierte aber weiterhin den **alten** Pfad `res://assets/biomes/01_office/enemies/trash/corpo_drone_hover_4x4.png` → Texture2D resolvte zu `null` → `Sprite2D.texture == null` → komplett unsichtbar (Collision/HP/Death-Logik liefen normal weiter, daher „stirbt, aber kein Sprite"). Der projektweite Scan war eindeutig: **genau diese eine** Office-Scene war betroffen.

**Betroffene Datei:** `scenes/enemies/01_office/corpo_drone.tscn`

**Fix:** ext_resource `9_sheet` auf den neuen Pfad korrigiert + UID ergänzt (robust gegen weitere Moves):
```
[ext_resource type="Texture2D" uid="uid://b2plv0k0l5ggo" path="res://assets/biomes/01_office/enemies/trash/corpo_drone/corpo_drone_hover_4x4.png" id="9_sheet"]
```

**Verifikation:** Headless-Scene-Instanziierung → `Sprite.texture` lädt jetzt sauber (`…/corpo_drone/corpo_drone_hover_4x4.png`, 1024×1024 = 4×4-Sheet @ 256px/Frame). Projektweiter Re-Scan: keine kaputten Office-Textur-Pfade mehr.

**Nebenbefund (separater Task, außerhalb #36):** Derselbe Scan fand 4 weitere tote Textur-Refs in **anderen** Biomes — `gym_spinning_klasse.tscn`, `gym_betriebspruefer.tscn`, `gy_mirror_clone.tscn` (alle Biome 08/Gym, Ziel-PNGs existieren nirgends) und `scenes/vfx/hit_overlay_vfx.tscn` → `assets/weapons/hit.png` (fehlt). Eigener Backlog-Task.

### Letzte 10 s Events (jüngste zuerst)
- T-1.0s  pause_toggled  (true)
- T-5.0s  damage_dealt  (13.0, (-462,-2470), false)
- T-5.0s  enemy_damaged  (@CharacterBody2D@5436, 13.0)
- T-5.0s  player_enemy_damage_context  (@CharacterBody2D@5436, {…5})
- T-5.2s  weapon_fired ×4  (ToasterArm, (-1,-0))
- T-5.5s  damage_dealt  (13.0, (-309,-2300), false)
- T-5.5s  enemy_damaged  (null, 13.0)
- T-5.5s  scrap_gained  (1)
- T-5.5s  enemy_killed  (null, (-309,-2300))
- T-5.5s  player_enemy_damage_context  (null, {…5})
- T-5.6s  weapon_fired ×5  (BiohazardSpitter, (-1,1))
- T-6.1s  damage_dealt  (13.0, (-343,-2627), false)
- T-6.1s  enemy_damaged  (null, 13.0)
- T-6.1s  scrap_gained  (1)
- T-6.1s  enemy_killed  (null, (-343,-2627))
- T-6.1s  player_enemy_damage_context  (null, {…5})
- T-6.1s  weapon_fired  (KabelPeitsche, (-1,-1))
- T-6.2s  enemy_damaged  (null, 2.7)
- T-6.2s  scrap_gained  (3)
- T-6.2s  enemy_killed  (null, (342,-2645))
- T-6.2s  weapon_fired  (ToasterArm, (-1,-0))
- T-6.2s  enemy_damaged  (null, 18.2)
- T-6.3s  damage_dealt  (13.0, (-358,-2639), false)
- T-6.3s  enemy_damaged  (null, 13.0)
- T-6.3s  player_enemy_damage_context  (null, {…5})
- T-6.4s  weapon_fired  (BiohazardSpitter, (-1,-0))
- T-6.5s  damage_dealt  (13.0, (217,-2556), false)
- T-6.5s  enemy_damaged  (null, 13.0)
- T-6.5s  scrap_gained  (2)
- T-6.5s  enemy_killed  (null, (217,-2556))
- T-6.5s  player_enemy_damage_context  (null, {…5})
- T-6.5s  weapon_fired  (ToasterArm, (-1,-0))
- T-6.7s  damage_dealt  (18.2, (363,-2600), false)
- T-6.7s  enemy_damaged  (null, 18.2)
- T-6.7s  scrap_gained  (1)
- T-6.7s  enemy_killed  (null, (363,-2600))
- T-6.7s  player_enemy_damage_context  (null, {…5})
- T-6.7s  weapon_fired  (ToasterArm, (-1,-0))
- T-6.7s  damage_dealt  (13.0, (228,-2556), false)
- T-6.7s  enemy_damaged  (null, 13.0)
- T-6.7s  player_enemy_damage_context  (null, {…5})
- T-6.8s  weapon_fired ×4  (ToasterArm, (1,0))
- T-7.5s  damage_dealt  (13.0, (329,-2592), false)
- T-7.5s  enemy_damaged  (null, 13.0)
- T-7.5s  scrap_gained  (2)
- T-7.5s  enemy_killed  (null, (329,-2592))
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.5s  damage_dealt  (13.0, (224,-2477), false)
- T-7.5s  enemy_damaged  (null, 13.0)
- T-7.5s  scrap_gained  (2)
- T-7.5s  enemy_killed  (null, (224,-2477))
- T-7.5s  player_enemy_damage_context  (null, {…5})
- T-7.5s  weapon_fired ×2  (BiohazardSpitter, (1,0))
- T-7.7s  damage_dealt  (13.0, (336,-2595), false)
- T-7.7s  enemy_damaged  (null, 13.0)
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.8s  weapon_fired ×3  (ToasterArm, (1,0))
- T-8.1s  damage_dealt  (13.0, (243,-2578), false)
- T-8.1s  enemy_damaged  (null, 13.0)
- T-8.1s  scrap_gained  (2)
- T-8.1s  enemy_killed  (null, (243,-2578))
- T-8.1s  player_enemy_damage_context  (null, {…5})
- T-8.3s  weapon_fired ×2  (BiohazardSpitter, (1,-0))
- T-8.3s  damage_dealt  (13.0, (251,-2578), false)
- T-8.3s  enemy_damaged  (null, 13.0)
- T-8.3s  player_enemy_damage_context  (null, {…5})
- T-8.6s  weapon_fired ×3  (ToasterArm, (1,-0))
- T-9.1s  weapon_fired  (ToasterArm, (1,-1))
- T-9.1s  xp_changed  (42, 82, 10)
- T-9.1s  xp_gem_collected  (2)
- T-9.2s  xp_changed  (39, 82, 10)
- T-9.2s  xp_gem_collected  (2)
- T-9.2s  damage_dealt  (13.0, (353,-2418), false)
- T-9.2s  enemy_damaged  (null, 13.0)
- T-9.2s  scrap_gained  (2)
- T-9.2s  enemy_killed  (null, (353,-2418))
- T-9.2s  player_enemy_damage_context  (null, {…5})
- T-9.3s  weapon_fired  (ToasterArm, (1,-0))
- T-9.5s  damage_dealt  (13.0, (367,-2420), false)
- T-9.5s  enemy_damaged  (null, 13.0)
- T-9.5s  player_enemy_damage_context  (null, {…5})
- T-9.5s  xp_changed  (36, 82, 10)
- T-9.5s  xp_gem_collected  (2)
- T-9.6s  weapon_fired  (ToasterArm, (1,-0))
- T-9.8s  xp_changed  (33, 82, 10)
- T-9.8s  xp_gem_collected  (2)
- T-9.8s  weapon_fired ×3  (ToasterArm, (1,-0))

### Screenshot
![Bug 36](screenshots/bug_036_20260601_200002.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Das was eben gestorben ist... das hat kein Sprite und ist unsichtbar, bitte prüfen.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=klaus Lv1, aktive Waffen=[ToasterArm, BiohazardSpitter, KabelPeitsche], Position=(-294.3, -2468.1). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #37 — 2026-06-01T20:51:50
**Severity:** Bug
**Status:** RESOLVED (2026-06-04) — Cubicle-Drone-Sprite-Scale 0.586 → 0.7325 (+25%) in scenes/enemies/01_office/cubicle_drone.tscn.
**Build:** 0.13 · session da8d
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 00:31 · **Biom-Zeit:** 00:31
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 175/175 · **Coins:** 20
- **Aktive Waffen:** ToasterArm
- **Passives:** (keine)
- **Position:** (37.3, 650.4)

### Beschreibung
> Cubicle_Drones sind zu klein, bitte um 25% vergrößern.

### Letzte 10 s Events (jüngste zuerst)
- T-1.6s  pause_toggled  (true)
- T-1.7s  weapon_fired  (ToasterArm, (1,0))
- T-1.8s  damage_dealt  (5.75, (448,717), false)
- T-1.8s  enemy_damaged  (CubicleDrone, 5.75)
- T-1.8s  player_enemy_damage_context  (CubicleDrone, {…5})
- T-2.0s  weapon_fired  (ToasterArm, (1,0))
- T-2.2s  advance_room_requested
- T-2.2s  player_stats_changed  ({…5})
- T-2.2s  stats_recalculated
- T-2.2s  upgrade_collected  (Resource)
- T-9.1s  xp_changed  (0, 23, 3)
- T-9.1s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-9.1s  player_leveled_up  (3)
- T-9.1s  xp_gem_collected  (2)
- T-9.1s  weapon_fired  (ToasterArm, (1,0))
- T-9.4s  weapon_fired  (ToasterArm, (1,0))
- T-9.6s  damage_dealt  (5.75, (18,235), false)
- T-9.6s  enemy_damaged  (null, 5.75)
- T-9.6s  scrap_gained  (3)
- T-9.6s  enemy_killed  (null, (18,235))
- T-9.6s  player_enemy_damage_context  (null, {…5})
- T-9.7s  weapon_fired  (ToasterArm, (-0,-1))
- T-9.8s  damage_dealt  (5.75, (21,225), false)
- T-9.8s  enemy_damaged  (null, 5.75)
- T-9.8s  player_enemy_damage_context  (null, {…5})
- T-9.9s  weapon_fired  (ToasterArm, (-0,-1))

### Screenshot
![Bug 37](screenshots/bug_037_20260601_205150.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Cubicle_Drones sind zu klein, bitte um 25% vergrößern.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=klaus Lv1, aktive Waffen=[ToasterArm], Position=(37.3, 650.4). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #38 — 2026-06-01T20:52:43
**Severity:** Bug
**Status:** RESOLVED (2026-06-04) — XP-Gems (chips.png) klinken sich jetzt in den Y-Sort ein (z_as_relative=false + NOTIFICATION_TRANSFORM_CHANGED, z=int(y*0.25), wie enemy_base) → liegen am Boden statt im Vordergrund. scripts/pickups/xp_gem.gd.
**Build:** 0.13 · session da8d
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Thu, 28 May 2026 15:24:04 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 2560x1364

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 01:25 · **Biom-Zeit:** 01:25
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 175/175 · **Coins:** 43
- **Aktive Waffen:** ToasterArm
- **Passives:** (keine)
- **Position:** (824.4, 1207.8)

### Beschreibung
> Chips sind im Vordergrund, die sollten aber auf dem Boden liegen. Bitte fixen.

### Letzte 10 s Events (jüngste zuerst)
- T-1.3s  pause_toggled  (true)
- T-1.4s  weapon_fired  (ToasterArm, (-0,-1))
- T-1.6s  weapon_fired  (ToasterArm, (-0,-1))
- T-1.9s  weapon_fired  (ToasterArm, (-0,-1))
- T-2.0s  damage_dealt  (5.75, (1063,1299), false)
- T-2.0s  enemy_damaged  (null, 5.75)
- T-2.0s  scrap_gained  (1)
- T-2.0s  enemy_killed  (null, (1063,1299))
- T-2.0s  player_enemy_damage_context  (null, {…5})
- T-2.2s  weapon_fired  (ToasterArm, (1,0))
- T-2.3s  damage_dealt  (8.625, (1074,1299), true)
- T-2.3s  enemy_damaged  (null, 8.625)
- T-2.3s  player_enemy_damage_context  (null, {…5})
- T-2.4s  weapon_fired  (ToasterArm, (1,0))
- T-2.6s  damage_dealt  (5.75, (1084,1300), false)
- T-2.6s  enemy_damaged  (null, 5.75)
- T-2.6s  player_enemy_damage_context  (null, {…5})
- T-2.7s  weapon_fired  (ToasterArm, (1,0))
- T-2.7s  xp_changed  (5, 27, 4)
- T-2.7s  xp_gem_collected  (2)
- T-3.0s  weapon_fired  (ToasterArm, (1,0))
- T-3.3s  weapon_fired  (ToasterArm, (1,1))
- T-3.5s  weapon_fired  (ToasterArm, (1,0))
- T-3.7s  damage_dealt  (8.625, (599,1365), true)
- T-3.7s  enemy_damaged  (null, 8.625)
- T-3.7s  scrap_gained  (3)
- T-3.7s  enemy_killed  (null, (599,1365))
- T-3.7s  player_enemy_damage_context  (null, {…5})
- T-3.8s  weapon_fired  (ToasterArm, (-1,1))
- T-3.9s  damage_dealt  (5.75, (592,1369), false)
- T-3.9s  enemy_damaged  (null, 5.75)
- T-3.9s  player_enemy_damage_context  (null, {…5})
- T-4.1s  damage_dealt  (5.75, (582,1370), false)
- T-4.1s  enemy_damaged  (null, 5.75)
- T-4.1s  player_enemy_damage_context  (null, {…5})
- T-4.1s  weapon_fired  (ToasterArm, (-1,1))
- T-4.3s  weapon_fired  (ToasterArm, (-1,1))
- T-4.6s  weapon_fired  (ToasterArm, (-1,1))
- T-4.9s  weapon_fired  (ToasterArm, (-1,1))
- T-5.0s  damage_dealt  (5.75, (733,1212), false)
- T-5.0s  enemy_damaged  (null, 5.75)
- T-5.0s  scrap_gained  (3)
- T-5.0s  enemy_killed  (null, (733,1212))
- T-5.0s  player_enemy_damage_context  (null, {…5})
- T-5.2s  weapon_fired  (ToasterArm, (-1,1))
- T-5.2s  damage_dealt  (5.75, (729,1217), false)
- T-5.2s  enemy_damaged  (null, 5.75)
- T-5.2s  player_enemy_damage_context  (null, {…5})
- T-5.4s  weapon_fired  (ToasterArm, (-1,1))
- T-5.4s  damage_dealt  (5.75, (722,1223), false)
- T-5.4s  enemy_damaged  (null, 5.75)
- T-5.4s  player_enemy_damage_context  (null, {…5})
- T-5.7s  weapon_fired  (ToasterArm, (-1,1))
- T-6.0s  weapon_fired  (ToasterArm, (-1,1))
- T-6.2s  advance_room_requested
- T-6.2s  player_stats_changed  ({…5})
- T-6.2s  stats_recalculated
- T-6.2s  xp_multiplier_changed  (1.625)
- T-6.2s  upgrade_collected  (Resource)
- T-7.1s  xp_changed  (1, 27, 4)
- T-7.1s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-7.1s  player_leveled_up  (4)
- T-7.1s  xp_gem_collected  (2)
- T-7.1s  weapon_fired  (ToasterArm, (-1,1))
- T-7.1s  xp_changed  (21, 23, 3)
- T-7.1s  xp_gem_collected  (2)
- T-7.3s  damage_dealt  (5.75, (1296,1278), false)
- T-7.3s  enemy_damaged  (null, 5.75)
- T-7.3s  scrap_gained  (1)
- T-7.3s  enemy_killed  (null, (1296,1278))
- T-7.3s  player_enemy_damage_context  (null, {…5})
- T-7.4s  weapon_fired  (ToasterArm, (1,1))
- T-7.6s  damage_dealt  (8.625, (1300,1285), true)
- T-7.6s  enemy_damaged  (null, 8.625)
- T-7.6s  player_enemy_damage_context  (null, {…5})
- T-7.7s  weapon_fired  (ToasterArm, (1,1))
- T-7.8s  damage_dealt  (5.75, (1303,1291), false)
- T-7.8s  enemy_damaged  (null, 5.75)
- T-7.8s  player_enemy_damage_context  (null, {…5})
- T-7.9s  weapon_fired  (ToasterArm, (1,1))
- T-8.2s  weapon_fired  (ToasterArm, (1,1))
- T-8.5s  weapon_fired  (ToasterArm, (1,1))
- T-8.7s  weapon_fired  (ToasterArm, (1,1))
- T-9.0s  damage_dealt  (5.75, (1204,1006), false)
- T-9.0s  enemy_damaged  (null, 5.75)
- T-9.0s  scrap_gained  (3)
- T-9.0s  enemy_killed  (null, (1204,1006))
- T-9.0s  player_enemy_damage_context  (null, {…5})
- T-9.0s  weapon_fired  (ToasterArm, (1,-0))
- T-9.2s  damage_dealt  (5.75, (1215,1007), false)
- T-9.2s  enemy_damaged  (null, 5.75)
- T-9.2s  player_enemy_damage_context  (null, {…5})
- T-9.3s  weapon_fired  (ToasterArm, (1,-0))
- T-9.5s  damage_dealt  (5.75, (1226,1007), false)
- T-9.5s  enemy_damaged  (null, 5.75)
- T-9.5s  player_enemy_damage_context  (null, {…5})
- T-9.6s  weapon_fired  (ToasterArm, (1,-0))
- T-9.8s  weapon_fired  (ToasterArm, (1,-0))

### Screenshot
![Bug 38](screenshots/bug_038_20260601_205243.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Chips sind im Vordergrund, die sollten aber auf dem Boden liegen. Bitte fixen.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=klaus Lv1, aktive Waffen=[ToasterArm], Position=(824.4, 1207.8). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #39 — 2026-06-04T20:15:43
**Severity:** Bug
**Status:** RESOLVED (2026-06-04) — boss_indicator.gd: Pfeil-Sichtbarkeit nicht mehr allein an die "boss"-Gruppe gekoppelt (Root-Cause: CEO-Mech war nicht in der Gruppe → _process löschte den per boss_spawned getrackten Boss jeden Frame → kein Pfeil). Jetzt werden lebende Bosse aus Gruppe UND boss_spawned-Tracking gezeichnet, solange einer lebt. Zusätzlich ceo_mech add_to_group("boss").
**Build:** 0.17 · session 1a6f
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Tue, 02 Jun 2026 21:16:28 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 5120x1440

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 07:20 · **Biom-Zeit:** 07:20
- **Char:** kosta · **Level:** 1 · **XP:** 0
- **HP:** 85/85 · **Coins:** 2167
- **Aktive Waffen:** Spreadsheet, KabelPeitsche, BiohazardSpitter
- **Passives:** (keine)
- **Position:** (1321.9, -1091.4)

### Beschreibung
> Boss Richtungspfeil fehlt, bitte IMMER den Boss-Richtungspfeil anzeigen solange ein Boss alive ist.

### Letzte 10 s Events (jüngste zuerst)
- T-1.3s  pause_toggled  (true)
- T-1.5s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-1.8s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-2.2s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-2.3s  xp_changed  (14, 2197, 28)
- T-2.3s  xp_gem_collected  (2)
- T-2.3s  xp_changed  (10, 2197, 28)
- T-2.3s  xp_gem_collected  (4)
- T-2.3s  advance_room_requested
- T-2.3s  player_stats_changed  ({…5})
- T-2.3s  stats_recalculated
- T-2.3s  upgrade_collected  (Resource)
- T-4.2s  xp_changed  (3, 2197, 28)
- T-4.2s  upgrade_choice_offered  (Resource, Resource, Resource)
- T-4.2s  player_leveled_up  (28)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (1830, 1831, 27)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (1826, 1831, 27)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (1822, 1831, 27)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (1818, 1831, 27)
- T-4.2s  xp_gem_collected  (4)
- T-4.2s  xp_changed  (1811, 1831, 27)
- T-4.2s  xp_gem_collected  (13)
- T-4.2s  xp_changed  (1788, 1831, 27)
- T-4.2s  xp_gem_collected  (4)
- T-4.3s  enemy_damaged ×2  (null, 9.1)
- T-4.3s  scrap_gained  (1)
- T-4.3s  enemy_killed  (null, (1400,-1084))
- T-4.3s  player_enemy_damage_context  (null, {…5})
- T-4.3s  damage_dealt  (9.1, (1398,-1082), false)
- T-4.3s  enemy_damaged  (null, 9.1)
- T-4.3s  player_enemy_damage_context  (null, {…5})
- T-4.4s  xp_changed  (1781, 1831, 27)
- T-4.4s  xp_gem_collected  (2)
- T-4.5s  damage_dealt  (26.0, (1397,-1083), false)
- T-4.5s  enemy_damaged  (null, 26.0)
- T-4.5s  player_enemy_damage_context  (null, {…5})
- T-4.5s  weapon_fired  (BiohazardSpitter, (1,-1))
- T-4.5s  damage_dealt  (27.3, (1396,-1080), true)
- T-4.5s  enemy_damaged  (null, 27.3)
- T-4.5s  player_enemy_damage_context ×2  (null, {…5})
- T-4.6s  damage_dealt  (9.1, (1396,-1077), false)
- T-4.6s  enemy_damaged  (null, 9.1)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  weapon_fired  (KabelPeitsche, (1,-1))
- T-4.6s  xp_changed  (1777, 1831, 27)
- T-4.6s  xp_gem_collected  (2)
- T-4.7s  damage_dealt  (9.1, (1398,-1073), false)
- T-4.7s  enemy_damaged  (null, 9.1)
- T-4.7s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (6.37, (1400,-1070), false)
- T-4.8s  enemy_damaged  (null, 6.37)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (36.4, (1400,-1069), false)
- T-4.8s  enemy_damaged  (null, 36.4)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (18.2, (1400,-1069), false)
- T-4.8s  enemy_damaged  (null, 18.2)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.9s  weapon_fired ×2  (KabelPeitsche, (-0,-1))
- T-5.0s  enemy_damaged ×2  (null, 24.57)
- T-5.0s  scrap_gained  (2)
- T-5.0s  enemy_killed  (null, (1271,-1097))
- T-5.0s  damage_dealt  (40.95, (1402,-1065), true)
- T-5.0s  enemy_damaged  (null, 40.95)
- T-5.0s  player_enemy_damage_context  (null, {…5})
- T-5.1s  xp_changed  (1773, 1831, 27)
- T-5.1s  xp_gem_collected  (2)
- T-5.2s  weapon_fired ×4  (BiohazardSpitter, (-1,-1))
- T-5.8s  enemy_damaged  (null, 12.285)
- T-5.8s  scrap_gained  (3)
- T-5.8s  enemy_killed  (null, (1364,-817))
- T-5.9s  weapon_fired  (KabelPeitsche, (-1,-0))
- T-6.0s  enemy_damaged  (null, 2.7)
- T-6.0s  weapon_fired  (BiohazardSpitter, (-1,-0))
- T-6.0s  enemy_damaged  (null, 9.1)
- T-6.2s  damage_dealt  (6.37, (1360,-827), false)
- T-6.2s  enemy_damaged  (null, 6.37)
- T-6.2s  player_enemy_damage_context ×2  (null, {…5})
- T-6.3s  weapon_fired  (BiohazardSpitter, (-1,-0))
- T-6.5s  damage_dealt  (9.1, (1346,-825), false)
- T-6.5s  enemy_damaged  (null, 9.1)
- T-6.5s  player_enemy_damage_context  (null, {…5})
- T-6.7s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-6.7s  xp_changed  (1769, 1831, 27)
- T-6.7s  xp_gem_collected  (2)
- T-6.8s  xp_changed  (1765, 1831, 27)
- T-6.8s  xp_gem_collected  (2)
- T-7.0s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-7.4s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-7.6s  xp_changed  (1761, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1757, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1753, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1749, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1745, 1831, 27)
- T-7.6s  xp_gem_collected  (4)
- T-7.6s  xp_changed  (1738, 1831, 27)
- T-7.6s  xp_gem_collected  (4)
- T-7.6s  xp_changed  (1731, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1727, 1831, 27)
- T-7.6s  xp_gem_collected  (2)
- T-7.6s  xp_changed  (1723, 1831, 27)
- T-7.6s  xp_gem_collected  (4)
- T-7.6s  xp_changed  (1716, 1831, 27)
- T-7.6s  xp_gem_collected  (13)
- T-7.7s  damage_dealt  (27.3, (1547,-500), false)
- T-7.7s  enemy_damaged  (null, 27.3)
- T-7.7s  scrap_gained  (3)
- T-7.7s  enemy_killed  (null, (1547,-500))
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.7s  damage_dealt  (27.3, (1547,-500), false)
- T-7.7s  enemy_damaged  (null, 27.3)
- T-7.7s  player_enemy_damage_context  (null, {…5})
- T-7.7s  enemy_damaged  (@CharacterBody2D@31142, 12.89925)
- T-7.7s  weapon_fired  (KabelPeitsche, (0,1))
- T-7.8s  damage_dealt  (54.6, (1573,-525), true)
- T-7.8s  enemy_damaged  (null, 54.6)
- T-7.8s  player_enemy_damage_context  (null, {…5})
- T-7.8s  xp_changed  (1693, 1831, 27)
- T-7.8s  xp_gem_collected  (2)
- T-7.8s  weapon_fired  (BiohazardSpitter, (1,1))
- T-7.9s  xp_changed  (1689, 1831, 27)
- T-7.9s  xp_gem_collected  (2)
- T-7.9s  xp_changed  (1685, 1831, 27)
- T-7.9s  xp_gem_collected  (2)
- T-7.9s  xp_changed  (1681, 1831, 27)
- T-7.9s  xp_gem_collected  (4)
- T-7.9s  xp_changed  (1674, 1831, 27)
- T-7.9s  xp_gem_collected  (2)
- T-7.9s  xp_changed  (1670, 1831, 27)
- T-7.9s  xp_gem_collected  (2)
- T-7.9s  player_stats_changed  ({…5})
- T-7.9s  player_healed  (20.0)
- T-8.0s  xp_changed  (1666, 1831, 27)
- T-8.0s  xp_gem_collected  (4)
- T-8.0s  xp_changed  (1659, 1831, 27)
- T-8.0s  xp_gem_collected  (2)
- T-8.0s  xp_changed  (1655, 1831, 27)
- T-8.0s  xp_gem_collected  (13)
- T-8.0s  damage_dealt  (18.2, (1644,-579), false)
- T-8.0s  enemy_damaged  (null, 18.2)
- T-8.0s  player_enemy_damage_context  (null, {…5})
- T-8.0s  enemy_damaged  (@CharacterBody2D@31142, 2.7)
- T-8.0s  xp_changed  (1632, 1831, 27)
- T-8.0s  xp_gem_collected  (2)
- T-8.0s  xp_changed  (1628, 1831, 27)
- T-8.0s  xp_gem_collected  (4)
- T-8.1s  weapon_fired  (KabelPeitsche, (1,-1))
- T-8.1s  xp_changed  (1621, 1831, 27)
- T-8.1s  xp_gem_collected  (13)
- T-8.1s  xp_changed  (1598, 1831, 27)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1594, 1831, 27)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1590, 1831, 27)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1586, 1831, 27)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1582, 1831, 27)
- T-8.1s  xp_gem_collected  (2)
- T-8.1s  xp_changed  (1578, 1831, 27)
- T-8.1s  xp_gem_collected  (4)
- T-8.1s  xp_changed  (1571, 1831, 27)
- T-8.1s  xp_gem_collected  (4)
- T-8.1s  xp_changed  (1564, 1831, 27)
- T-8.1s  xp_gem_collected  (4)
- T-8.1s  damage_dealt  (12.285, (1664,-553), false)
- T-8.1s  enemy_damaged  (null, 12.285)
- T-8.2s  scrap_gained  (2)
- T-8.2s  enemy_killed  (null, (1664,-553))
- T-8.2s  player_enemy_damage_context  (null, {…5})
- T-8.2s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-8.2s  enemy_damaged ×3  (null, 2.7)
- T-8.3s  damage_dealt  (27.3, (1648,-574), true)
- T-8.3s  enemy_damaged  (null, 27.3)
- T-8.3s  player_enemy_damage_context  (null, {…5})
- T-8.3s  weapon_fired  (KabelPeitsche, (-1,-1))
- T-8.4s  enemy_damaged ×2  (null, 9.1)
- T-8.4s  xp_changed  (1557, 1831, 27)
- T-8.4s  xp_gem_collected  (2)
- T-8.4s  xp_changed  (1553, 1831, 27)
- T-8.4s  xp_gem_collected  (2)
- T-8.5s  enemy_damaged  (null, 24.57)
- T-8.5s  player_enemy_damage_context  (null, {…5})
- T-8.5s  damage_dealt  (26.0, (1708,-522), false)
- T-8.5s  enemy_damaged  (null, 26.0)
- T-8.5s  player_enemy_damage_context  (null, {…5})
- T-8.5s  weapon_fired  (BiohazardSpitter, (-0,1))
- T-8.5s  enemy_damaged ×2  (@CharacterBody2D@31142, 2.7)
- T-8.5s  damage_dealt  (28.665, (1708,-524), true)
- T-8.5s  enemy_damaged  (null, 28.665)
- T-8.5s  player_enemy_damage_context  (null, {…5})
- T-8.6s  damage_dealt  (28.665, (1708,-525), true)
- T-8.6s  enemy_damaged  (null, 28.665)
- T-8.6s  player_enemy_damage_context  (null, {…5})
- T-8.6s  xp_changed  (1549, 1831, 27)
- T-8.6s  xp_gem_collected  (2)
- T-8.6s  xp_changed  (1545, 1831, 27)
- T-8.6s  xp_gem_collected  (2)
- T-8.6s  xp_changed  (1541, 1831, 27)
- T-8.6s  xp_gem_collected  (4)
- T-8.6s  xp_changed  (1534, 1831, 27)
- T-8.6s  xp_gem_collected  (4)
- T-8.6s  damage_dealt  (163.8, (1709,-584), true)
- T-8.6s  enemy_damaged  (null, 163.8)
- T-8.6s  player_enemy_damage_context  (null, {…5})
- T-8.6s  damage_dealt  (40.95, (1709,-584), true)
- T-8.6s  enemy_damaged  (null, 40.95)
- T-8.6s  scrap_gained  (1)
- T-8.6s  enemy_killed  (null, (1709,-584))
- T-8.6s  player_enemy_damage_context  (null, {…5})
- T-8.6s  enemy_damaged  (null, 24.57)
- T-8.6s  damage_dealt  (40.95, (1709,-584), true)
- T-8.6s  enemy_damaged  (null, 40.95)
- T-8.6s  player_enemy_damage_context  (null, {…5})
- T-8.7s  weapon_fired  (KabelPeitsche, (-0,-1))
- T-8.7s  enemy_damaged ×2  (@CharacterBody2D@40342, 13.65)
- T-8.7s  xp_changed  (1527, 1831, 27)
- T-8.7s  xp_gem_collected  (2)
- T-8.9s  damage_dealt  (6.37, (1714,-580), false)
- T-8.9s  enemy_damaged  (null, 6.37)
- T-8.9s  player_enemy_damage_context  (null, {…5})
- T-8.9s  damage_dealt  (80.0, (nan,nan), false)
- T-8.9s  enemy_damaged  (null, 80.0)
- T-8.9s  scrap_gained  (3)
- T-8.9s  enemy_killed  (null, (nan,nan))
- T-8.9s  player_enemy_damage_context  (null, {…5})
- T-8.9s  damage_dealt  (20.0, (nan,nan), false)
- T-8.9s  enemy_damaged  (@CharacterBody2D@30041, 20.0)
- T-8.9s  player_enemy_damage_context  (@CharacterBody2D@30041, {…5})
- T-8.9s  damage_dealt  (20.0, (nan,nan), false)
- T-8.9s  enemy_damaged  (@CharacterBody2D@29808, 20.0)
- T-8.9s  player_enemy_damage_context  (@CharacterBody2D@29808, {…5})
- T-8.9s  damage_dealt  (9.1, (1715,-579), false)
- T-8.9s  enemy_damaged  (null, 9.1)
- T-8.9s  player_enemy_damage_context  (null, {…5})
- T-8.9s  boss_spawned  (AbteilungsleiterBoss, 174.96, DER ABTEILUNGSLEITER)
- T-9.0s  scrap_gained  (3)
- T-9.0s  enemy_killed  (null, (1799,-360))
- T-9.0s  weapon_fired  (BiohazardSpitter, (-1,-1))
- T-9.1s  damage_dealt  (72.8, (1718,-577), false)
- T-9.1s  enemy_damaged  (null, 72.8)
- T-9.1s  player_enemy_damage_context  (null, {…5})
- T-9.1s  weapon_fired  (KabelPeitsche, (-1,-1))
- T-9.1s  damage_dealt  (13.65, (2106,-153), true)
- T-9.1s  enemy_damaged  (@CharacterBody2D@38948, 13.65)
- T-9.1s  player_enemy_damage_context  (@CharacterBody2D@38948, {…5})
- T-9.2s  enemy_damaged  (@CharacterBody2D@31142, 2.7)

### Screenshot
![Bug 39](screenshots/bug_039_20260604_201543.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Boss Richtungspfeil fehlt, bitte IMMER den Boss-Richtungspfeil anzeigen solange ein Boss alive ist.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=kosta Lv1, aktive Waffen=[Spreadsheet, KabelPeitsche, BiohazardSpitter], Position=(1321.9, -1091.4). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #40 — 2026-06-05T21:02:06
**Severity:** Bug
**Status:** RESOLVED (2026-06-06) — überholt durch die CEO-Mech-Despawn-Fixes (Commits 59068552 move_speed-Restore + 922f2df7 Aerial-Tween entfernt), die NACH diesem Report (21:02 vs 21:14/21:19) gemacht wurden. Bei erneutem Auftreten als neuer Fall behandeln.
**Build:** 0.17 · session ce93
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Tue, 02 Jun 2026 21:16:28 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 5120x1440

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 10:28 · **Biom-Zeit:** 10:28
- **Char:** dr_fleisch · **Level:** 1 · **XP:** 0
- **HP:** 119/120 · **Coins:** 4929
- **Aktive Waffen:** BiohazardSpitter, KabelPeitsche, Spreadsheet
- **Passives:** (keine)
- **Position:** (2663.1, -545.6)

### Beschreibung
> Boss despawned again

### Letzte 10 s Events (jüngste zuerst)
- T-1.8s  pause_toggled  (true)
- T-2.0s  damage_dealt  (10.15, (2478,-139), false)
- T-2.0s  enemy_damaged  (@CharacterBody2D@79729, 10.15)
- T-2.0s  player_enemy_damage_context  (@CharacterBody2D@79729, {…5})
- T-2.0s  player_stats_changed  ({…5})
- T-2.0s  player_damaged  (1.44, @Area2D@30541)
- T-2.1s  weapon_fired  (BiohazardSpitter, (1,0))
- T-2.3s  damage_dealt  (10.15, (2527,-201), false)
- T-2.3s  enemy_damaged  (@CharacterBody2D@79733, 10.15)
- T-2.3s  player_enemy_damage_context  (@CharacterBody2D@79733, {…5})
- T-2.5s  weapon_fired  (BiohazardSpitter, (1,0))
- T-2.5s  enemy_damaged ×2  (null, 13.7025)
- T-2.5s  scrap_gained  (1)
- T-2.5s  player_stats_changed  ({…5})
- T-2.5s  player_healed  (0.33333333333333)
- T-2.5s  enemy_killed  (null, (2588,-962))
- T-2.6s  enemy_damaged  (@CharacterBody2D@80741, 7.105)
- T-2.8s  weapon_fired  (BiohazardSpitter, (0,1))
- T-2.9s  enemy_damaged ×3  (null, 10.15)
- T-3.0s  damage_dealt  (7.105, (2358,-338), false)
- T-3.0s  enemy_damaged  (@CharacterBody2D@80741, 7.105)
- T-3.0s  player_enemy_damage_context  (@CharacterBody2D@80741, {…5})
- T-3.1s  scrap_gained  (3)
- T-3.1s  player_stats_changed  ({…5})
- T-3.1s  player_healed  (0.33333333333333)
- T-3.1s  enemy_killed  (null, (2069,-556))
- T-3.2s  damage_dealt  (40.6, (2817,-714), false)
- T-3.2s  enemy_damaged  (null, 40.6)
- T-3.2s  scrap_gained  (2)
- T-3.2s  player_stats_changed  ({…5})
- T-3.2s  player_healed  (0.33333333333333)
- T-3.2s  enemy_killed  (null, (2817,-714))
- T-3.2s  player_enemy_damage_context  (null, {…5})
- T-3.2s  weapon_fired  (BiohazardSpitter, (1,-1))
- T-3.3s  damage_dealt  (14.21, (2692,-287), false)
- T-3.3s  enemy_damaged  (@CharacterBody2D@79949, 14.21)
- T-3.3s  player_enemy_damage_context  (@CharacterBody2D@79949, {…5})
- T-3.3s  enemy_damaged  (@CharacterBody2D@79287, 2.7)
- T-3.4s  scrap_gained  (3)
- T-3.4s  player_stats_changed  ({…5})
- T-3.4s  player_healed  (0.33333333333333)
- T-3.4s  enemy_killed  (null, (2202,-644))
- T-3.5s  enemy_damaged  (@CharacterBody2D@79287, 9.59175)
- T-3.5s  damage_dealt  (20.3, (2577,-423), false)
- T-3.5s  enemy_damaged  (null, 20.3)
- T-3.5s  scrap_gained  (2)
- T-3.5s  player_stats_changed  ({…5})
- T-3.5s  player_healed  (0.33333333333333)
- T-3.5s  enemy_killed  (null, (2577,-423))
- T-3.5s  player_enemy_damage_context  (null, {…5})
- T-3.5s  damage_dealt  (10.15, (2580,-1015), false)
- T-3.5s  enemy_damaged  (null, 10.15)
- T-3.5s  player_enemy_damage_context  (null, {…5})
- T-3.6s  weapon_fired ×2  (KabelPeitsche, (-1,1))
- T-3.7s  enemy_damaged  (null, 15.225)
- T-3.7s  damage_dealt  (28.42, (2736,-741), false)
- T-3.7s  enemy_damaged  (null, 28.42)
- T-3.7s  scrap_gained  (3)
- T-3.7s  player_stats_changed  ({…5})
- T-3.7s  player_healed  (0.33333333333333)
- T-3.7s  enemy_killed  (null, (2736,-741))
- T-3.7s  player_enemy_damage_context  (null, {…5})
- T-3.8s  xp_changed  (2755, 4557, 32)
- T-3.8s  xp_gem_collected  (2)
- T-3.8s  xp_changed  (2751, 4557, 32)
- T-3.8s  xp_gem_collected  (2)
- T-3.8s  damage_dealt  (10.15, (2736,-737), false)
- T-3.8s  enemy_damaged  (null, 10.15)
- T-3.8s  player_enemy_damage_context  (null, {…5})
- T-3.8s  enemy_damaged  (null, 13.7025)
- T-3.8s  scrap_gained  (2)
- T-3.8s  player_stats_changed  ({…5})
- T-3.8s  player_healed  (0.33333333333333)
- T-3.8s  enemy_killed  (null, (1742,584))
- T-3.9s  enemy_damaged  (@CharacterBody2D@79287, 2.7)
- T-3.9s  xp_changed  (2747, 4557, 32)
- T-3.9s  xp_gem_collected  (2)
- T-4.0s  weapon_fired  (KabelPeitsche, (0,-1))
- T-4.0s  enemy_damaged ×3  (null, 2.0)
- T-4.0s  xp_changed  (2743, 4557, 32)
- T-4.0s  xp_gem_collected  (2)
- T-4.0s  weapon_fired  (BiohazardSpitter, (0,-1))
- T-4.1s  xp_changed  (2739, 4557, 32)
- T-4.1s  xp_gem_collected  (4)
- T-4.1s  xp_changed  (2731, 4557, 32)
- T-4.1s  xp_gem_collected  (2)
- T-4.1s  enemy_damaged  (null, 2.7)
- T-4.2s  xp_changed  (2727, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (2723, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (2719, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (2715, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  xp_changed  (2711, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.2s  player_stats_changed  ({…5})
- T-4.2s  player_healed  (6.66666666666667)
- T-4.2s  xp_changed  (2707, 4557, 32)
- T-4.2s  xp_gem_collected  (2)
- T-4.3s  xp_changed  (2703, 4557, 32)
- T-4.3s  xp_gem_collected  (4)
- T-4.3s  weapon_fired  (KabelPeitsche, (1,-1))
- T-4.3s  xp_changed  (2695, 4557, 32)
- T-4.3s  xp_gem_collected  (2)
- T-4.3s  xp_changed  (2691, 4557, 32)
- T-4.3s  xp_gem_collected  (2)
- T-4.3s  xp_changed  (2687, 4557, 32)
- T-4.3s  xp_gem_collected  (13)
- T-4.3s  enemy_damaged  (null, 13.7025)
- T-4.3s  xp_changed  (2663, 4557, 32)
- T-4.3s  xp_gem_collected  (4)
- T-4.3s  xp_changed  (2655, 4557, 32)
- T-4.3s  xp_gem_collected  (2)
- T-4.3s  weapon_fired  (BiohazardSpitter, (1,-1))
- T-4.4s  xp_changed  (2651, 4557, 32)
- T-4.4s  xp_gem_collected  (4)
- T-4.4s  damage_dealt  (10.0, (2884,-776), false)
- T-4.4s  enemy_damaged  (null, 10.0)
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@80238, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@80238, {…5})
- T-4.4s  damage_dealt  (40.0, (2710,-287), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@79949, 40.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@79949, {…5})
- T-4.4s  damage_dealt  (13.5, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@79196, 13.5)
- T-4.4s  boss_hp_changed  (2108.01525, 2499.741)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@79196, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (CEOMech, 10.0)
- T-4.4s  boss_hp_changed  (2489.741, 2499.741)
- T-4.4s  player_enemy_damage_context  (CEOMech, {…5})
- T-4.4s  damage_dealt  (10.0, (2555,-378), false)
- T-4.4s  enemy_damaged  (null, 10.0)
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (40.0, (2369,-270), false)
- T-4.4s  enemy_damaged  (null, 40.0)
- T-4.4s  scrap_gained  (1)
- T-4.4s  player_stats_changed  ({…5})
- T-4.4s  player_healed  (0.33333333333333)
- T-4.4s  enemy_killed  (null, (2369,-270))
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (Abteilungsleiter, 10.0)
- T-4.4s  player_enemy_damage_context  (Abteilungsleiter, {…5})
- T-4.4s  damage_dealt  (13.5, (2736,-737), false)
- T-4.4s  enemy_damaged  (null, 13.5)
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@73136, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@73136, {…5})
- T-4.4s  damage_dealt  (40.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (null, 40.0)
- T-4.4s  scrap_gained  (2)
- T-4.4s  player_stats_changed  ({…5})
- T-4.4s  player_healed  (0.33333333333333)
- T-4.4s  enemy_killed  (null, (nan,nan))
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@71289, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@71289, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@70091, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@70091, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@68553, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@68553, {…5})
- T-4.4s  damage_dealt  (40.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@68046, 40.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@68046, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (null, 10.0)
- T-4.4s  scrap_gained  (2)
- T-4.4s  player_stats_changed  ({…5})
- T-4.4s  player_healed  (0.33333333333333)
- T-4.4s  enemy_killed  (null, (nan,nan))
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@65599, 10.0)
- T-4.4s  player_enemy_damage_context  (@CharacterBody2D@65599, {…5})
- T-4.4s  damage_dealt  (10.0, (nan,nan), false)
- T-4.4s  enemy_damaged  (@CharacterBody2D@64305, 10.0)
- T-4.4s  player_enemy_damage_context ×2  (@CharacterBody2D@64132, {…5})
- T-4.4s  damage_dealt  (10.6575, (2077,-1011), true)
- T-4.4s  enemy_damaged  (null, 10.6575)
- T-4.4s  scrap_gained  (1)
- T-4.4s  player_stats_changed  ({…5})
- T-4.4s  player_healed  (0.33333333333333)
- T-4.4s  enemy_killed  (null, (2077,-1011))
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (15.225, (2077,-1010), true)
- T-4.4s  enemy_damaged  (null, 15.225)
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  enemy_damaged  (@CharacterBody2D@79287, 2.7)
- T-4.4s  damage_dealt  (10.6575, (2077,-1009), true)
- T-4.4s  enemy_damaged  (null, 10.6575)
- T-4.4s  player_enemy_damage_context ×2  (null, {…5})
- T-4.5s  enemy_damaged  (@CharacterBody2D@79287, 9.59175)
- T-4.5s  damage_dealt  (28.77525, (2701,-634), false)
- T-4.5s  enemy_damaged  (null, 28.77525)
- T-4.5s  scrap_gained  (1)
- T-4.5s  player_stats_changed  ({…5})
- T-4.5s  player_healed  (0.33333333333333)
- T-4.5s  enemy_killed  (null, (2701,-634))
- T-4.5s  player_enemy_damage_context  (null, {…5})
- T-4.5s  damage_dealt  (28.77525, (2699,-635), false)
- T-4.5s  enemy_damaged  (null, 28.77525)
- T-4.5s  player_enemy_damage_context  (null, {…5})
- T-4.5s  enemy_damaged  (null, 9.59175)
- T-4.5s  scrap_gained  (3)
- T-4.5s  player_stats_changed  ({…5})
- T-4.5s  player_healed  (0.33333333333333)
- T-4.5s  enemy_killed  (null, (2762,-203))
- T-4.5s  enemy_damaged  (@CharacterBody2D@79287, 9.59175)
- T-4.6s  weapon_fired  (KabelPeitsche, (1,-0))
- T-4.7s  xp_changed  (2643, 4557, 32)
- T-4.7s  xp_gem_collected  (4)
- T-4.7s  xp_changed  (2635, 4557, 32)
- T-4.7s  xp_gem_collected  (13)
- T-4.7s  damage_dealt  (10.15, (2080,-1004), false)
- T-4.7s  enemy_damaged  (null, 10.15)
- T-4.7s  player_enemy_damage_context  (null, {…5})
- T-4.7s  xp_changed  (2611, 4557, 32)
- T-4.7s  xp_gem_collected  (2)
- T-4.7s  xp_changed  (2607, 4557, 32)
- T-4.7s  xp_gem_collected  (2)
- T-4.7s  xp_changed  (2603, 4557, 32)
- T-4.7s  xp_gem_collected  (4)
- T-4.7s  enemy_damaged ×2  (null, 10.15)
- T-4.8s  scrap_gained  (2)
- T-4.8s  player_stats_changed  ({…5})
- T-4.8s  player_healed  (0.33333333333333)
- T-4.8s  enemy_killed  (null, (1999,-800))
- T-4.8s  weapon_fired  (BiohazardSpitter, (1,-0))
- T-4.8s  damage_dealt  (164.43, (2455,-720), false)
- T-4.8s  enemy_damaged  (null, 164.43)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (41.1075, (2455,-720), false)
- T-4.8s  enemy_damaged  (null, 41.1075)
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (41.1075, (2455,-720), false)
- T-4.8s  enemy_damaged  (null, 41.1075)
- T-4.8s  scrap_gained  (2)
- T-4.8s  player_stats_changed  ({…5})
- T-4.8s  player_healed  (0.33333333333333)
- T-4.8s  enemy_killed  (null, (2455,-720))
- T-4.8s  player_enemy_damage_context  (null, {…5})
- T-4.8s  damage_dealt  (14.21, (2183,-712), false)
- T-4.8s  enemy_damaged  (null, 14.21)
- T-4.8s  scrap_gained  (2)
- T-4.8s  player_stats_changed  ({…5})
- T-4.8s  player_healed  (0.33333333333333)
- T-4.8s  enemy_killed  (null, (2183,-712))

### Screenshot
![Bug 40](screenshots/bug_040_20260605_210206.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Boss despawned again". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=dr_fleisch Lv1, aktive Waffen=[BiohazardSpitter, KabelPeitsche, Spreadsheet], Position=(2663.1, -545.6). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #41 — 2026-06-08T21:13:12
**Severity:** Bug
**Status:** open
**Build:** 0.21 · session d923
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Tue, 02 Jun 2026 21:16:28 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 5120x1440

### Run-Kontext
- **Biome:** res://scenes/arenas/arena_main.tscn (Arena 0)
- **Run-Zeit:** 01:28 · **Biom-Zeit:** 01:28
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 103/110 · **Coins:** 76
- **Aktive Waffen:** DauerPraesentation, Spreadsheet
- **Passives:** (keine)
- **Position:** (406.9, 826.1)

### Beschreibung
> Was sind das für Tornados? Bitte durch slides ersetzen.

### Letzte 10 s Events (jüngste zuerst)
- T-1.3s  pause_toggled  (true)

### Screenshot
![Bug 41](screenshots/bug_041_20260608_211312.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Was sind das für Tornados? Bitte durch slides ersetzen.". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/arena_main.tscn Arena 0, Char=klaus Lv1, aktive Waffen=[DauerPraesentation, Spreadsheet], Position=(406.9, 826.1). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #42 — 2026-06-09T17:32:38
**Severity:** Bug
**Status:** open
**Build:** 0.22 · session fbb4
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Tue, 02 Jun 2026 21:16:28 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 5120x1440

### Run-Kontext
- **Biome:** res://scenes/arenas/main_ceo_arena.tscn (Arena 2)
- **Run-Zeit:** 06:46 · **Biom-Zeit:** 06:46
- **Char:** klaus · **Level:** 1 · **XP:** 0
- **HP:** 110/110 · **Coins:** 363
- **Aktive Waffen:** Staubsauger, BuroTacker, UsbGranate
- **Passives:** (keine)
- **Position:** (2439.9, 2167.6)

### Beschreibung
> Boss despawned (Merger Megalith). Ich höre ihn noch und ich glaube er ist unter den tiles. Die HP Bar war leer und er lebte trotzdem noch sehr lange bevor er verschwand. Es geht jetzt aber auch nicht weiter. Möglicherweise liegt das an der USB Granate (passive davon, das die Gegner konvertiert).

### Letzte 10 s Events (jüngste zuerst)
- T-1.3s  pause_toggled  (true)
- T-1.4s  weapon_fired ×6  (Staubsauger, (-0,-1))
- T-1.9s  damage_dealt  (7.105, (2656,2086), false)
- T-1.9s  enemy_damaged  (null, 7.105)
- T-1.9s  scrap_gained  (1)
- T-1.9s  player_stats_changed  ({…5})
- T-1.9s  player_healed  (0.33333333333333)
- T-1.9s  enemy_killed  (null, (2656,2086))
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (7.105, (2656,2086), false)
- T-1.9s  enemy_damaged  (null, 7.105)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (7.105, (2657,2087), false)
- T-1.9s  enemy_damaged  (null, 7.105)
- T-1.9s  player_enemy_damage_context ×2  (null, {…5})
- T-1.9s  damage_dealt  (7.105, (2657,2087), false)
- T-1.9s  enemy_damaged  (null, 7.105)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (7.105, (2657,2087), false)
- T-1.9s  enemy_damaged  (null, 7.105)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (10.15, (2656,2089), false)
- T-1.9s  enemy_damaged  (null, 10.15)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (40.6, (2656,2089), false)
- T-1.9s  enemy_damaged  (null, 40.6)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (10.15, (2656,2089), false)
- T-1.9s  enemy_damaged  (null, 10.15)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-1.9s  damage_dealt  (10.15, (2656,2089), false)
- T-1.9s  enemy_damaged  (null, 10.15)
- T-1.9s  player_enemy_damage_context  (null, {…5})
- T-2.0s  damage_dealt  (29.0, (nan,nan), false)
- T-2.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-2.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-2.0s  damage_dealt  (116.0, (nan,nan), false)
- T-2.0s  enemy_damaged  (MergerMegalithBoss, 116.0)
- T-2.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-2.0s  damage_dealt  (29.0, (nan,nan), false)
- T-2.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-2.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-2.0s  damage_dealt  (29.0, (nan,nan), false)
- T-2.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-2.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-2.2s  weapon_fired ×2  (BuroTacker, (1,-1))
- T-2.4s  damage_dealt  (19.03125, (2424,2624), false)
- T-2.4s  enemy_damaged  (null, 19.03125)
- T-2.4s  player_enemy_damage_context  (null, {…5})
- T-2.4s  damage_dealt  (76.125, (2424,2624), false)
- T-2.4s  enemy_damaged  (null, 76.125)
- T-2.4s  scrap_gained  (2)
- T-2.4s  player_stats_changed  ({…5})
- T-2.4s  player_healed  (0.33333333333333)
- T-2.4s  enemy_killed  (null, (2424,2624))
- T-2.4s  player_enemy_damage_context  (null, {…5})
- T-2.4s  damage_dealt  (19.03125, (2424,2624), false)
- T-2.4s  enemy_damaged  (null, 19.03125)
- T-2.4s  player_enemy_damage_context  (null, {…5})
- T-2.4s  damage_dealt  (19.03125, (2424,2624), false)
- T-2.4s  enemy_damaged  (null, 19.03125)
- T-2.4s  player_enemy_damage_context  (null, {…5})
- T-2.4s  damage_dealt  (19.03125, (2424,2624), false)
- T-2.4s  enemy_damaged  (null, 19.03125)
- T-2.4s  player_enemy_damage_context ×2  (null, {…5})
- T-2.4s  weapon_fired ×3  (Staubsauger, (1,-1))
- T-2.7s  damage_dealt  (7.25, (2421,2645), false)
- T-2.7s  enemy_damaged  (null, 7.25)
- T-2.7s  player_enemy_damage_context  (null, {…5})
- T-2.7s  damage_dealt  (10.15, (2418,2648), false)
- T-2.7s  enemy_damaged  (null, 10.15)
- T-2.7s  player_enemy_damage_context  (null, {…5})
- T-2.8s  damage_dealt  (10.15, (2417,2648), false)
- T-2.8s  enemy_damaged  (null, 10.15)
- T-2.8s  player_enemy_damage_context ×2  (null, {…5})
- T-2.8s  damage_dealt  (10.15, (2417,2648), false)
- T-2.8s  enemy_damaged  (null, 10.15)
- T-2.8s  player_enemy_damage_context  (null, {…5})
- T-2.8s  damage_dealt  (10.15, (2417,2648), false)
- T-2.8s  enemy_damaged  (null, 10.15)
- T-2.8s  player_enemy_damage_context  (null, {…5})
- T-2.8s  damage_dealt  (10.15, (2417,2648), false)
- T-2.8s  enemy_damaged  (null, 10.15)
- T-2.8s  player_enemy_damage_context  (null, {…5})
- T-2.9s  weapon_fired  (Staubsauger, (-0,1))
- T-2.9s  player_enemy_damage_context  (null, {…5})
- T-2.9s  weapon_fired  (BuroTacker, (-0,1))
- T-3.0s  xp_changed  (115, 511, 20)
- T-3.0s  xp_gem_collected  (2)
- T-3.1s  damage_dealt  (13.59375, (2412,2670), true)
- T-3.1s  enemy_damaged  (null, 13.59375)
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.1s  damage_dealt  (10.15, (2411,2670), false)
- T-3.1s  enemy_damaged  (null, 10.15)
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.1s  damage_dealt  (10.15, (2411,2670), false)
- T-3.1s  enemy_damaged  (null, 10.15)
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.1s  weapon_fired  (Staubsauger, (-0,1))
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.1s  damage_dealt  (10.15, (2411,2670), false)
- T-3.1s  enemy_damaged  (null, 10.15)
- T-3.1s  player_enemy_damage_context  (null, {…5})
- T-3.3s  weapon_fired  (UsbGranate, (-0,1))
- T-3.3s  damage_dealt  (7.25, (2406,2679), false)
- T-3.3s  enemy_damaged  (null, 7.25)
- T-3.3s  player_enemy_damage_context  (null, {…5})
- T-3.3s  weapon_fired ×2  (Staubsauger, (-0,1))
- T-3.4s  damage_dealt  (29.0, (nan,nan), false)
- T-3.4s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-3.4s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-3.4s  damage_dealt  (116.0, (nan,nan), false)
- T-3.4s  enemy_damaged  (MergerMegalithBoss, 116.0)
- T-3.4s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-3.4s  damage_dealt  (29.0, (nan,nan), false)
- T-3.4s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-3.4s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-3.4s  damage_dealt  (29.0, (nan,nan), false)
- T-3.4s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-3.4s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-3.5s  damage_dealt  (19.03125, (2400,2688), false)
- T-3.5s  enemy_damaged  (null, 19.03125)
- T-3.5s  player_enemy_damage_context ×2  (null, {…5})
- T-3.5s  damage_dealt  (19.03125, (2398,2688), false)
- T-3.5s  enemy_damaged  (null, 19.03125)
- T-3.5s  player_enemy_damage_context  (null, {…5})
- T-3.5s  damage_dealt  (19.03125, (2398,2688), false)
- T-3.5s  enemy_damaged  (null, 19.03125)
- T-3.5s  player_enemy_damage_context  (null, {…5})
- T-3.5s  damage_dealt  (19.03125, (2398,2688), false)
- T-3.5s  enemy_damaged  (null, 19.03125)
- T-3.5s  player_enemy_damage_context ×2  (null, {…5})
- T-3.5s  damage_dealt  (13.59375, (2396,2690), true)
- T-3.5s  enemy_damaged  (null, 13.59375)
- T-3.5s  player_enemy_damage_context  (null, {…5})
- T-3.6s  weapon_fired ×3  (Staubsauger, (-0,1))
- T-3.9s  xp_changed  (112, 511, 20)
- T-3.9s  xp_gem_collected  (4)
- T-4.1s  weapon_fired ×3  (Staubsauger, (0,1))
- T-4.4s  damage_dealt  (10.15, (2664,2223), false)
- T-4.4s  enemy_damaged  (null, 10.15)
- T-4.4s  scrap_gained  (2)
- T-4.4s  player_stats_changed  ({…5})
- T-4.4s  player_healed  (0.33333333333333)
- T-4.4s  enemy_killed  (null, (2664,2223))
- T-4.4s  player_enemy_damage_context  (null, {…5})
- T-4.4s  damage_dealt  (10.15, (2664,2223), false)
- T-4.4s  enemy_damaged  (null, 10.15)
- T-4.4s  player_enemy_damage_context ×2  (null, {…5})
- T-4.4s  weapon_fired ×2  (Staubsauger, (1,-0))
- T-4.6s  damage_dealt  (19.03125, (2690,2223), false)
- T-4.6s  enemy_damaged  (null, 19.03125)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  damage_dealt  (19.03125, (2690,2223), false)
- T-4.6s  enemy_damaged  (null, 19.03125)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  weapon_fired  (UsbGranate, (1,-0))
- T-4.6s  damage_dealt  (19.03125, (2691,2223), false)
- T-4.6s  enemy_damaged  (null, 19.03125)
- T-4.6s  player_enemy_damage_context ×2  (null, {…5})
- T-4.6s  damage_dealt  (19.03125, (2691,2223), false)
- T-4.6s  enemy_damaged  (null, 19.03125)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.6s  damage_dealt  (19.03125, (2691,2223), false)
- T-4.6s  enemy_damaged  (null, 19.03125)
- T-4.6s  player_enemy_damage_context  (null, {…5})
- T-4.7s  weapon_fired ×2  (BuroTacker, (1,-0))
- T-4.8s  xp_changed  (107, 511, 20)
- T-4.8s  xp_gem_collected  (2)
- T-4.9s  xp_changed  (104, 511, 20)
- T-4.9s  xp_gem_collected  (4)
- T-5.0s  weapon_fired  (Staubsauger, (1,-0))
- T-5.1s  xp_changed  (99, 511, 20)
- T-5.1s  xp_gem_collected  (2)
- T-5.1s  weapon_fired ×2  (Staubsauger, (1,-0))
- T-5.5s  weapon_fired  (BuroTacker, (1,-0))
- T-6.6s  xp_changed  (96, 511, 20)
- T-6.6s  xp_gem_collected  (4)
- T-6.9s  xp_changed  (91, 511, 20)
- T-6.9s  xp_gem_collected  (2)
- T-7.0s  xp_changed  (88, 511, 20)
- T-7.0s  xp_gem_collected  (4)
- T-7.2s  xp_changed  (83, 511, 20)
- T-7.2s  xp_gem_collected  (2)
- T-7.3s  xp_changed  (80, 511, 20)
- T-7.3s  xp_gem_collected  (2)
- T-7.3s  xp_changed  (77, 511, 20)
- T-7.3s  xp_gem_collected  (4)
- T-7.4s  xp_changed  (72, 511, 20)
- T-7.4s  xp_gem_collected  (13)
- T-7.5s  xp_changed  (57, 511, 20)
- T-7.5s  xp_gem_collected  (4)
- T-7.5s  xp_changed  (52, 511, 20)
- T-7.5s  xp_gem_collected  (2)
- T-7.5s  xp_changed  (49, 511, 20)
- T-7.5s  xp_gem_collected  (2)
- T-7.9s  damage_dealt  (10.0, (nan,nan), false)
- T-7.9s  enemy_damaged  (MergerMegalithBoss, 10.0)
- T-7.9s  player_enemy_damage_context ×2  (null, {…5})
- T-7.9s  damage_dealt  (19.03125, (2641,2380), false)
- T-7.9s  enemy_damaged  (null, 19.03125)
- T-7.9s  player_enemy_damage_context  (null, {…5})
- T-7.9s  damage_dealt  (19.03125, (2641,2380), false)
- T-7.9s  enemy_damaged  (null, 19.03125)
- T-7.9s  player_enemy_damage_context  (null, {…5})
- T-7.9s  damage_dealt  (19.03125, (2641,2380), false)
- T-7.9s  enemy_damaged  (null, 19.03125)
- T-7.9s  scrap_gained  (1)
- T-7.9s  player_stats_changed  ({…5})
- T-7.9s  player_healed  (0.33333333333333)
- T-7.9s  enemy_killed  (null, (2641,2380))
- T-7.9s  player_enemy_damage_context  (null, {…5})
- T-7.9s  damage_dealt  (76.125, (2641,2380), false)
- T-7.9s  enemy_damaged  (null, 76.125)
- T-7.9s  player_enemy_damage_context  (null, {…5})
- T-8.0s  xp_changed  (46, 511, 20)
- T-8.0s  xp_gem_collected  (2)
- T-8.0s  xp_changed  (43, 511, 20)
- T-8.0s  xp_gem_collected  (4)
- T-8.1s  weapon_fired ×6  (Staubsauger, (1,1))
- T-9.0s  damage_dealt  (19.03125, (2369,2406), false)
- T-9.0s  enemy_damaged  (null, 19.03125)
- T-9.0s  player_enemy_damage_context  (null, {…5})
- T-9.0s  damage_dealt  (19.03125, (2369,2406), false)
- T-9.0s  enemy_damaged  (null, 19.03125)
- T-9.0s  scrap_gained  (1)
- T-9.0s  player_stats_changed  ({…5})
- T-9.0s  player_healed  (0.33333333333333)
- T-9.0s  enemy_killed  (null, (2369,2406))
- T-9.0s  player_enemy_damage_context  (null, {…5})
- T-9.0s  damage_dealt  (29.0, (nan,nan), false)
- T-9.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-9.0s  player_enemy_damage_context ×2  (MergerMegalithBoss, {…5})
- T-9.0s  damage_dealt  (29.0, (nan,nan), false)
- T-9.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-9.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-9.0s  damage_dealt  (29.0, (nan,nan), false)
- T-9.0s  enemy_damaged  (MergerMegalithBoss, 29.0)
- T-9.0s  player_enemy_damage_context  (MergerMegalithBoss, {…5})
- T-9.0s  weapon_fired ×7  (BuroTacker, (-0,1))
- T-9.8s  damage_dealt  (19.03125, (2151,2226), false)
- T-9.8s  enemy_damaged  (null, 19.03125)
- T-9.8s  player_enemy_damage_context  (null, {…5})
- T-9.8s  damage_dealt  (53.2875, (2151,2226), false)
- T-9.8s  enemy_damaged  (null, 53.2875)
- T-9.8s  scrap_gained  (3)
- T-9.8s  player_stats_changed  ({…5})
- T-9.8s  player_healed  (0.33333333333333)
- T-9.8s  enemy_killed  (null, (2151,2226))
- T-9.8s  player_enemy_damage_context  (null, {…5})
- T-9.8s  damage_dealt  (19.03125, (2151,2226), false)
- T-9.8s  enemy_damaged  (null, 19.03125)
- T-9.8s  player_enemy_damage_context  (null, {…5})
- T-9.8s  damage_dealt  (13.321875, (2151,2226), false)
- T-9.8s  enemy_damaged  (null, 13.321875)
- T-9.8s  player_enemy_damage_context  (null, {…5})

### Screenshot
![Bug 42](screenshots/bug_041_20260609_173237.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "Boss despawned (Merger Megalith). Ich höre ihn noch und ich glaube er ist unter den tiles. Die HP Bar war leer und er lebte trotzdem noch sehr lange bevor er verschwand. Es geht jetzt aber auch nicht weiter. Möglicherweise liegt das an der USB Granate (passive davon, das die Gegner konvertiert).". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_ceo_arena.tscn Arena 2, Char=klaus Lv1, aktive Waffen=[Staubsauger, BuroTacker, UsbGranate], Position=(2439.9, 2167.6). Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
## Bug #43 — 2026-06-11T22:50:56
**Severity:** Bug
**Status:** open
**Build:** 0.24 · session fa61
**System:** CachyOS Linux · #1 SMP PREEMPT_DYNAMIC Tue, 02 Jun 2026 21:16:28 +0000 · X11 · nvidia 610.43.02
**Renderer:** forward_plus · VSync off · Resolution 5120x1440

### Run-Kontext
- **Biome:** res://scenes/arenas/main_gym.tscn (Arena 7)
- **Run-Zeit:** 00:57 · **Biom-Zeit:** 00:57
- **Char:** unit_404 · **Level:** 8 · **XP:** 12
- **HP:** n/a · **Coins:** 43
- **Aktive Waffen:** (keine)
- **Passives:** (keine)
- **Position:** n/a

### Beschreibung
> was killte mich?

### Letzte 10 s Events (jüngste zuerst)
(keine Events im Trace-Fenster)

### Screenshot
![Bug 43](screenshots/bug_043_20260611_225056.png)

### Prompt für AI-Fix
> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter Bug Severity=Bug: "was killte mich?". Game-State zum Bug-Zeitpunkt: Biom=res://scenes/arenas/main_gym.tscn Arena 7, Char=unit_404 Lv8, aktive Waffen=[keine], Position=n/a. Event-Trace und System-Info siehe Markdown-Block oben.
>
> Identifiziere zuerst die betroffene Code-Stelle anhand der Bug-Beschreibung (grep nach Stichwörtern, prüfe sowohl scripts/weapons/, scripts/enemies/, scripts/passives/ als auch scripts/rooms/). Verlass dich nicht auf die hier gelisteten Waffen — der Bug kann auch in Enemy- oder World-Code liegen.
>
> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar ist — rate nicht.

---
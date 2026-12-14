# Weapons

_Aggregated from Master_Compendium.md: Chapter 8, GDD §3 Weapons, NotebookLM Weapon Surface._

## Chapter 8 — Weapons & Projectiles

#### Chapter 8 — Weapons & Projectiles

##### Toaster Arm
**Script:** `scripts/weapons/toaster_arm_weapon.gd` | **Data:** `resources/weapons/toaster_arm_data.tres`
**Stats:** Damage 5 | Fire Rate 3.0 | Projectile Speed 500 | Range 400
**Effekt:** Jeder Treffer entzündet ein **Brennen-DoT** (BURNING, 3 dps für 2s, refresht pro Treffer) — `resources/status_effects/toaster_burn_data.tres`. Brennende Gegner zeigen Flammen-VFX (`scripts/vfx/burn_flames.gd`) + orangen Flacker-Tint.
**Type:** Ranged auto-fire. Klaus's starter. Fires toast-shaped projectiles.

##### Büro-Tacker
**Script:** `scripts/weapons/buro_tacker_weapon.gd` | **Data:** `resources/weapons/buro_tacker_data.tres`
**Stats:** Damage 5 | Fire Rate 1.5 | Projectile Speed 520 | Range 350
**Type:** Ranged. Rapid staple fire.

##### Staplerpistole
**Data:** `resources/weapons/staplerpistole_data.tres`
**Stats:** Damage 4 | Fire Rate 5.0 | Projectile Speed 580 | Range 300
**Status:** Bleed (100% chance). Extreme fire rate, low per-hit damage. DoT stacking weapon.

##### Der Locher
**Script:** `scripts/weapons/der_locher_weapon.gd` | **Data:** `resources/weapons/locher_data.tres`
**Stats:** Damage 22 | Fire Rate 1.3 | Range 50 | Armor Pierce 5
**Type:** Melee. Sabine's starter. High damage per hit, short range.

##### Locher-Shotgun
**Data:** `resources/weapons/locher_shotgun_data.tres`
**Stats:** Damage 18 | Fire Rate 0.85 | Projectile Speed 450 | Range 200 | Pierce 3
**Type:** Ranged burst. Shotgun spread of hole-punched paper.

##### Kettensägen-Regenschirm
**Script:** `scripts/weapons/kettensaege_weapon.gd` | **Data:** `resources/weapons/kettensaege_data.tres`
**Stats:** Damage 18 | Fire Rate 1.8 | Range 65
**Type:** Melee. Fast swing, moderate range.

##### Improvisiertes Taschenmesser
**Script:** `scripts/weapons/taschenmesser_weapon.gd` | **Data:** `resources/weapons/taschenmesser_data.tres`
**Stats:** Damage 18 | Fire Rate 2.2 | Range 50
**Type:** Melee. Fastest melee weapon, very short range.

##### Der Wischmopp
**Data:** `resources/weapons/wischmopp_data.tres`
**Stats:** Damage 12 | Fire Rate 1.8 | Range 90
**Type:** Melee. Jürgen's starter. Wide sweep area.

##### Aktenkoffer des Schmerzes
**Data:** `resources/weapons/aktenkoffer_data.tres`
**Stats:** Damage 15 | Fire Rate 2.0 | Range 50
**Type:** Melee. Slams briefcase into enemies.

##### Kabel-Peitsche
**Data:** `resources/weapons/kabel_peitsche_data.tres`
**Stats:** Damage 12 | Fire Rate 2.5 | Projectile Speed 900 | Range 140
**Type:** Ranged/melee hybrid. Fast projectile with short range creates a whip effect.

##### Papier-Shuriken Set
**Script:** `scripts/weapons/papier_shuriken_weapon.gd` | **Data:** `resources/weapons/papier_shuriken_data.tres`
**Stats:** Damage 22 | Fire Rate 1.1 | Projectile Speed 360 | Range 250
**Type:** Ranged burst. Status: Slowed (30% chance).

##### Biohazard Spitter
**Data:** `resources/weapons/biohazard_spitter_data.tres`
**Stats:** Damage 5 | Fire Rate 1.4 | Projectile Speed 280 | Range 260
**Type:** Ranged. Status: Toxic Biohazard (65% chance, 4 DPS for 3s). Dr. Fleisch's starter.

##### Ping
**Data:** `resources/weapons/ping_data.tres`
**Stats:** Damage 4 | Fire Rate 4.0 | Projectile Speed 600 | Range 400
**Type:** Ranged. Status: Marked (100% chance, 5s). Null's starter. Low damage but marks all targets for bonus damage.

##### Redacted File
**Data:** `resources/weapons/redacted_file_data.tres`
**Stats:** Damage 14 | Fire Rate 1.8 | Projectile Speed 500 | Range 280
**Type:** Ranged. Status: Silenced (100% chance, 3s). Carmen's starter.

##### GAS-9 Gehaltsflinte
**Data:** `resources/weapons/gas9_data.tres`
**Stats:** Damage 15 | Fire Rate 0.7 | Projectile Speed 420 | Range 180
**Type:** Ranged. Status: Weakened (35% chance, +35% incoming damage for 4s).

##### Retro-Pager (Pager-Bombe)
**Script:** `scripts/weapons/pager_bombe_weapon.gd` | **Data:** `resources/weapons/pager_bombe_data.tres`
**Stats:** Damage 22 | Fire Rate 0.5 | Projectile Speed 180 | Range 300
**Type:** Ranged burst. Creates slow zones on impact.

##### USB-Stick Granate
**Script:** `scripts/weapons/usb_granate_weapon.gd` | **Data:** `resources/weapons/usb_granate_data.tres`
**Stats:** Damage 18 | Fire Rate 0.4 | Projectile Speed 220 | Range 260
**Type:** Ranged. Explosive grenade.

##### Die Mikrowelle
**Data:** `resources/weapons/mikrowelle_data.tres`
**Stats:** Damage 12 | Fire Rate 0.18 | Range 300
**Type:** AOE. Unit-404's starter. Slow rotation, continuous damage area.

##### Die Dauer-Präsentation
**Data:** `resources/weapons/dauer_praesentation_data.tres`
**Stats:** Damage 10 | Fire Rate 1.0 | Range 120
**Type:** AOE. Persistent damage zone around the player.

##### Kaffeekanne-Flammenwerfer
**Script:** `scripts/weapons/kaffeekanne_flammenwerfer_weapon.gd` | **Data:** `resources/weapons/kaffeekanne_data.tres`
**Stats:** Damage 8 | Fire Rate 1.5 | Range 120
**Type:** AOE. Cone-shaped flame spray.

##### CO2-Feuerlöscher
**Script:** `scripts/weapons/co2_feuerloescher_weapon.gd` | **Data:** `resources/weapons/co2_feuerloescher_data.tres`
**Stats:** Damage 10 | Fire Rate 0.7 | Range 180
**Type:** AOE. Extinguisher blast.

##### Compliance-Megaphon
**Data:** `resources/weapons/megaphon_data.tres`
**Stats:** Damage 6 | Fire Rate 0.8 | Range 250
**Type:** AOE. Sonic cone.

##### Staubsauger
**Data:** `resources/weapons/staubsauger_data.tres`
**Stats:** Damage 6 | Fire Rate 4.5 | Projectile Speed 400 | Range 320
**Type:** Ranged. Roxy's starter. High fire rate, low damage.

##### Schwebende Tabellenkalkulation (Spreadsheet)
**Data:** `resources/weapons/spreadsheet_data.tres`
**Stats:** Damage 12 | Fire Rate 0.2 | Range 200
**Type:** Utility. Kosta's starter. Orbiting spreadsheet.

##### Meeting-Protokoll
**Data:** `resources/weapons/meeting_protokoll_data.tres`
**Stats:** Damage 6 | Fire Rate 0.25 | Range 250
**Type:** Utility. Ingrid's starter. Summon-based weapon.

##### Schlüsselband des Ruins
**Data:** `resources/weapons/schluesselband_data.tres`
**Stats:** Damage 10 | Fire Rate 0 | Range 0
**Type:** Utility. Passive/orbiting weapon.

##### PowerPoint-Fernbedienung
**Data:** `resources/weapons/powerpoint_data.tres`
**Stats:** Damage 8 | Fire Rate 0.9 | Projectile Speed 480 | Range 300
**Type:** Ranged. Fires presentation slides as projectiles.

---


---

## GDD v4 — 3. Weapons

#### 3. Weapons

##### Implementierte Waffen (27 — alle mit Scene, Script, Resource)

Stats aus den `.tres`-Resource-Dateien (`resources/weapons/`):

| Waffe | Typ | Damage | Fire Rate | Speed | Range | Besonderheit |
|-------|-----|--------|-----------|-------|-------|--------------|
| Toaster Arm | Ranged | 5 | 3.0 | 500 | 400 | Klaus-Starter. Schnelle Toast-Projektile + Brennen-DoT (3 dps/2s) pro Treffer. |
| Büro-Tacker | Ranged | 5 | 1.5 | 520 | 350 | Rapid-Fire Klammern. |
| Staplerpistole | Ranged | 4 | 5.0 | 580 | 300 | Extrem schnell. Bleed 100%. |
| Staubsauger | Ranged | 6 | 4.5 | 400 | 320 | Roxy-Starter. Schnell, niedriger Schaden. |
| Biohazard Spitter | Ranged DoT | 5 | 1.4 | 280 | 260 | Toxic 65% (4 DPS, 3s). Dr.-Fleisch-Starter. |
| Ping | Ranged Mark | 4 | 4.0 | 600 | 400 | Marked 100%. Null-Starter. |
| Redacted File | Ranged CC | 14 | 1.8 | 500 | 280 | Silenced 100%. Carmen-Starter. |
| GAS-9 Gehaltsflinte | Ranged | 15 | 0.7 | 420 | 180 | Weakened 35% (+35% incoming, 4s). |
| Papier-Shuriken Set | Ranged Burst | 22 | 1.1 | 360 | 250 | Slowed 30%. Burst-Muster. |
| Locher-Shotgun | Ranged Burst | 18 | 0.85 | 450 | 200 | Pierce 3. Burst-Fächer. |
| PowerPoint-Fernbedienung | Ranged | 8 | 0.9 | 480 | 300 | Folien-Projektile. |
| Retro-Pager | Ranged Burst | 22 | 0.5 | 180 | 300 | Langsame Projektile, Slow-Zone on impact. |
| USB-Stick Granate | Ranged Explode | 18 | 0.4 | 220 | 260 | Granaten-Mechanik. |
| Kabel-Peitsche | Ranged/Melee | 12 | 2.5 | 900 | 140 | Extrem schnelles Projektil, kurze Range. |
| Der Locher | Melee | 22 | 1.3 | — | 50 | Armor Pierce 5. Sabine-Starter. |
| Kettensägen-Regenschirm | Melee | 18 | 1.8 | — | 65 | Schneller Melee-Spin. |
| Improvisiertes Taschenmesser | Melee | 18 | 2.2 | — | 50 | Schnellster Melee. |
| Der Wischmopp | Melee Sweep | 12 | 1.8 | — | 90 | Jürgen-Starter. Weiter Sweep. |
| Aktenkoffer des Schmerzes | Melee | 15 | 2.0 | — | 50 | Koffer-Slam. |
| Die Mikrowelle | AOE | 12 | 0.18 | — | 300 | Unit-404-Starter. Rotation. |
| Dauer-Präsentation | AOE | 10 | 1.0 | — | 120 | Persistente Zone um Spieler. |
| Kaffeekanne-Flammenwerfer | AOE Cone | 8 | 1.5 | — | 120 | Kegel-Flamme. |
| CO2-Feuerlöscher | AOE | 10 | 0.7 | — | 180 | Löscher-Blast. |
| Compliance-Megaphon | AOE Cone | 6 | 0.8 | — | 250 | Schall-Kegel. |
| Spreadsheet | Utility | 12 | 0.2 | — | 200 | Kosta-Starter. Orbit. |
| Meeting-Protokoll | Utility | 6 | 0.25 | — | 250 | Ingrid-Starter. Summon. |
| Schlüsselband des Ruins | Utility | 10 | 0 | — | 0 | Passiver Orbit-Angriff. |

##### Combat System

**Schadensformel (aus `enemy_base.gd`):**
```
final_damage = max(1, incoming_damage - effective_armor) × incoming_damage_multiplier
```
Optional Overclock-Bonus wenn Status aktiv. Kein Armor-Floor von 15% im Code — Armor reduziert 1:1.

**Crit-System (aus `weapon_base.gd` + `DamageCalculator`):**
```
if randf() < crit_chance:
    damage *= crit_multiplier
```
Crit Hard Cap: 75% Chance, 4.0× Multiplikator (aus GDD v2.3, im Code nicht explizit gecapt).

**I-Frames (aus `character_controller.gd`):**

| Trigger | Dauer | Visuell |
|---------|-------|---------|
| Schaden erhalten | 0.5s | Sprite blinkt (0.08s Intervall) |
| Dash | 0.3s | `DASH_IFRAMES` |
| Revive (Kaffeefass etc.) | 2.0s | Glitch-Shader |

**Dash-Werte:**
- `DASH_SPEED = 600`
- `DASH_DURATION = 0.15s`
- `DASH_COOLDOWN = 0.8s`

##### Status-Effekte (12 implementiert — `resources/status_effects/`)

| Status | Typ-ID | Dauer | Effekt | Stacks |
|--------|--------|-------|--------|--------|
| Toxic | 0 | 5s | 3 DPS, tick 0.5s | 1 |
| Burning | 1 | 3s | 5 DPS, tick 0.5s | 1 |
| Frozen | 2 | 3s | +30% eingehender Schaden, Bewegung gestoppt | 1 |
| Overclocked | 3 | 10s | +25% eingehender Schaden | 1 |
| Corrupted | 4 | 4s | +15% eingehender Schaden | max 3 |
| Slowed | 5 | 4s | Reduzierte Bewegung | 1 |
| Weakened | 6 | 4s | +35% eingehender Schaden | 1 |
| Silenced | 7 | 3s | Deaktiviert Spezialfähigkeiten | 1 |
| Marked | 8 | 5s | Bonus-Schaden von allen Quellen | 1 |
| Bleed | 9 | 4s | 2 DPS, tick 0.5s | max 5 |
| Confused | 10 | 3s | Ziel-Umleitung | 1 |
| Toxic (Biohazard) | 0 | 3s | 4 DPS, tick 0.5s (stärkere Variante) | 1 |

---


---

## NotebookLM Briefing — Weapon Surface

#### Weapon Surface
The current weapon resource list includes 27 entries. Major examples:

- `toaster_arm`
- `redacted_file`
- `biohazard_spitter`
- `meeting_protokoll`
- `spreadsheet`
- `ping`
- `mikrowelle`
- `buro_tacker`
- `kettensaegen_regenschirm`
- `aktenkoffer`
- `der_locher`
- `der_wischmopp`
- `powerpoint`
- `schluesselband_des_ruins`
- `compliance_megaphon`

Weapon identity is one of MMC's strongest thematic assets because ordinary office objects become readable combat fantasies.

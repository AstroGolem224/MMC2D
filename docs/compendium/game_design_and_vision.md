## Game Design & Vision

### dungeon_generator.gd

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/MASTER_GDD.md`

</details>

﻿# MEAT MACHINE CYCLE — Master Game Design Document

> **Version:** 2.0 (Code-Reconciled)
> **Stand:** 2026-04-09
> **Engine:** Godot 4.6 (GDScript)
> **Quelle:** Konsolidiert aus GDD v2.3, Entity Bible v2.0, Expansion Plan v1.0, Corporate Benefits, Unique Upgrades — **abgeglichen mit Codebase Stand 2026-04-09**

---

#### Inhaltsverzeichnis

1. [Game Overview](#1-game-overview)
2. [Characters](#2-characters)
3. [Weapons](#3-weapons)
4. [Enemy Design](#4-enemy-design)
5. [Level & Biome Structure](#5-level--biome-structure)
6. [Systems](#6-systems)
7. [VFX & Visual Design](#7-vfx--visual-design)
8. [Audio](#8-audio)
9. [Tech Architecture](#9-tech-architecture)

---

#### 1. Game Overview

##### Elevator Pitch

**Meat Machine Cycle** ist ein satirischer Cyberpunk-Roguelite mit Top-Down-Perspektive, 32×32 Pixel-Art und Twin-Stick-Steuerung. Der Spieler ist eine "Meat Machine" — halb Mensch, halb Billig-Implantat — gefangen im endlosen Arbeitszyklus eines dystopischen Megakonzerns. Upgrade, sterben, auf Firmenkredit reanimiert werden, wiederholen.

> *"Kündige deinen Vertrag — mit Gewalt."*

##### Technische Eckdaten

| Parameter | Wert |
|-----------|------|
| Engine | Godot 4.6 |
| Sprache | GDScript |
| Art-Style | 32×32 Pixel Art, Neon-Urban-Satire-Palette |
| Perspektive | Top-Down |
| Steuerung | WASD + Maus-Aim (Twin-Stick), Gamepad-Support |
| Ziel-Framerate | 60 FPS |
| Viewport | 1920×1080, stretch `canvas_items`, aspect `expand` |
| Renderer | GL Compatibility (D3D12 auf Windows) |
| Ziel-Runlänge | 25–35 Minuten (Full Clear) |
| Biome | 8 implementierte Biome mit Wave-Arena-System |
| Plattform | Steam (Windows), Linux/Mac geplant |

##### Game Pillars

1. **Corporate Absurdity** — Alles ist ein Firmenprozess. Kein Cringe-Humor, trocken und präzise absurd.
2. **Meaningful Choices** — Upgrade-Auswahl, Charakter-Wahl, Synergy-Tags. Keine offensichtlich besten Optionen.
3. **One-More-Run-Compulsion** — Tod → Belohnung → Neuer Run schnell. Frühe Meta-Unlocks kommen schnell.
4. **Tight Combat Feel** — Frame-genaue Hitboxen, saubere I-Frames, befriedigende Hits.
5. **Build Diversity** — 10 Charaktere × 27 Waffen × 5 Synergie-Tags = hunderte viable Builds.

##### Setting: Neo-Regensburg, 2089

| Fraktion | Rolle | Ästhetik |
|----------|-------|----------|
| **MeatCorp™** | Arbeitgeber. Betreibt den Cycle. | Corporate-Blau, sterile Büros |
| **FleshTek Industries** | R&D-Tochter. Organisch-kybernetische Augmentierung. | Neon-Grün, organisch-technisch |
| **Die Papierlosen** (Recycling) | Ausgestoßene Arbeiter im Untergrund. | Rostbraun, DIY, Kabelsalat |
| **Der Datenstrom** (Cloud) | Korrumpierte Cloud-KI. | Glitch-Ästhetik, digitale Artefakte |

##### Core Gameplay Loop (Implementiert)

```
Main Menu → Charakter wählen → Biom wählen → Arena (Wave-Kampf)
→ Level Up → Upgrade wählen → Weiter kämpfen
→ Boss-Welle → Arena Complete → Victory Screen
→ Inter-Arena (Event Room / Shop) → Nächste Arena
→ Bei Tod: Death Screen → MeatCoins → Meta-Hub → Neuer Run
```

Das Spiel nutzt ein **Wave-Arena-System** (`WaveArenaMain`), nicht Room-to-Room-Progression. Jede Arena ist eine einzige offene Kampffläche mit eskalierenden Wellen. Enemies spawnen in zunehmender Frequenz und Stärke. Boss-Wellen erscheinen nach biom-spezifischen Timern.

**Pacing-Ziele:**

| Aktivität | Dauer |
|-----------|-------|
| Voller Run (alle Arenen) | 25–35 min |
| Einzelne Arena | 5–9 min |
| Boss-Kampf | 60–150 s |
| Tod → Nächster Run | < 60 s |

---

#### 2. Characters

##### Vollständige Roster (10 Charaktere — alle implementiert)

Stats aus den `.tres`-Resource-Dateien (`resources/characters/`):

| Charakter | HP | Speed | Damage | Crit% | Crit× | Armor | Dodge% | Startwaffe | Passive |
|-----------|-----|-------|--------|-------|--------|-------|--------|------------|---------|
| Klaus | 100 | 105 | 10 | 10% | 1.5× | 5 | 5% | Toaster Arm | Beamten-Mentalität |
| Roxy | 80 | 120 | 10 | 10% | 1.5× | 5 | 5% | Staubsauger | DIY-Implantate |
| Sabine | 95 | 260 | 10 | — | — | — | — | Der Locher | Regulatorisch |
| Unit-404 | 60 | 340 | 10 | 20% | — | 0 | — | Die Mikrowelle | 404 Error |
| Dr. Fleisch | 140 | 250 | 10 | — | — | 12 | — | Biohazard Spitter | Organisch |
| Carmen | 55 | 350 | 10 | — | — | 0 | — | Redacted File | Classified Intel |
| Kosta | 80 | 290 | 10 | — | — | — | — | Spreadsheet | Praktikanten-Glück |
| Ingrid | 70 | 310 | 10 | — | — | — | — | Meeting-Protokoll | Delegation |
| Jürgen | 120 | 240 | 10 | — | — | — | — | Der Wischmopp | Gebäudemanagement |
| Null | 75 | 300 | 10 | — | — | — | — | Ping | Datenexfiltration |

> `—` = Default-Wert aus `character_data.gd` (crit 10%/1.5×, dodge 5%, armor 5). Nur abweichende Werte sind in den `.tres` explizit gesetzt.

**Besondere CharacterData-Felder:**
- Ingrid: `passive_damage_mult = 0.7` (30% Basis-Schaden-Malus)
- Kosta: `passive_luck = 0.15`, `passive_xp_mult = 1.25`

##### Charakter-Details

**Klaus — Der Bürokrat** (Starter)
- **Resource:** `resources/characters/klaus_data.tres`
- **Startwaffe:** Toaster Arm (ranged auto-fire, Damage 5, Fire Rate 3.0, + Brennen-DoT 3 dps/2s pro Treffer)
- **Passive:** *Beamten-Mentalität* (`passive_beamten.gd`)
- **Unique:** *Kaffeefass-Exzess* — Bei letalem Schaden: Wiederbelebung + AoE 80px (40 Damage). 1× pro Run. Emittet `condition_met_for_unique("kaffeefass_exzess_revived")`.
- **Lore:** „Zuverlässiger Durchschnitts-Angestellter. Jeden Morgen: 5 Formulare, 3 Kaffeepausen, 1 existenzielle Krise."

**Roxy — Die Mechanikerin** (Unlock)
- **Resource:** `resources/characters/roxy_data.tres`
- **Startwaffe:** Staubsauger (ranged, Damage 6, Fire Rate 4.5)
- **Passive:** *DIY-Implantate* (`passive_diy.gd`)
- **Unique:** *Schwarzmarkt-Garantie* — Setzt `no_implant_malus = true`, entfernt Malus-Effekte.
- **Lore:** „Das Implantat hat beim dritten Einbau endlich funktioniert."

**Sabine — Die Sachbearbeiterin** (Unlock)
- **Resource:** `resources/characters/sabine_data.tres`
- **Startwaffe:** Der Locher (melee, Damage 22, Armor Pierce 5)
- **Passive:** *Regulatorisch* (`passive_regulatorisch.gd`) — Regulierungs-Aura
- **Lore:** „Antrag auf Genehmigung der Genehmigung liegt vor."

**Unit-404 — Der Defekte Bot** (Unlock)
- **Resource:** `resources/characters/unit_404_data.tres`
- **Startwaffe:** Die Mikrowelle (AOE, Damage 12)
- **Passive:** *404 Error* (`passive_404.gd`) — Glitch-basierte Evasion
- **Lore:** „FEHLER: Barista-Modul nicht gefunden."

**Dr. Fleisch — Der Bio-Hacker** (Unlock)
- **Resource:** `resources/characters/dr_fleisch_data.tres`
- **Startwaffe:** Biohazard Spitter (ranged DoT, Damage 5, 65% Toxic)
- **Passive:** *Organisch* (`passive_organisch.gd`):
  - 1 HP/s Regen
  - Schaden erhalten → +5% Damage Mult für 5s (max 5 Stacks)
  - Kill heilt 1% max HP
- **Lore:** „Die Anamnese lautet: unheilbar awesome."

**Carmen — Die Redaktierte** (Unlock)
- **Resource:** `resources/characters/carmen_data.tres`
- **Startwaffe:** Redacted File (ranged, Damage 14, 100% Silenced)
- **Passive:** *Classified Intel* (`passive_classified.gd`) — Stealth + Aufklärung
- **Unique:** *Akte X-7* — Kill: 50% Chance Redacted-File-Pickup spawnt.
- **Lore:** „[DIESER SATZ IST ALS STRENG GEHEIM EINGESTUFT]"

**Kosta — Der Praktikant** (Unlock)
- **Resource:** `resources/characters/kosta_data.tres`
- **Startwaffe:** Schwebende Tabellenkalkulation (utility, Damage 12)
- **Passive:** *Praktikanten-Glück* (`passive_praktikant.gd`) — +15% Luck, +25% XP-Multiplikator (in CharacterData gesetzt)
- **Unique:** *Unpaid Overtime* — Alle 10s: +10% Move Speed multiplikativ (max 10 Stacks), Reset bei Room Clear.
- **Lore:** „Kaffee ist keine Droge, es ist ein Lebensstil."

**Ingrid — Die Teamleiterin** (Unlock)
- **Resource:** `resources/characters/ingrid_data.tres`
- **Startwaffe:** Meeting-Protokoll (utility/summoner, Damage 6)
- **Passive:** *Delegation* (`passive_delegation.gd`):
  - Base Damage Mult 0.7× (30% Malus)
  - Pro Ally-Kill: +4% Damage Mult (max 6 Stacks, 5s Dauer)
  - Alle 3 Ally-Kills: +1 HP Heilung
- **Lore:** „Ich hab das an meine Drohnen delegiert."

**Jürgen — Der Gebäudemanager** (Unlock)
- **Resource:** `resources/characters/jurgen_data.tres`
- **Startwaffe:** Der Wischmopp (melee sweep, Damage 12)
- **Passive:** *Gebäudemanagement* (`passive_gebaeudemanagement.gd`) — Fallen-Platzierung (`jurgen_trap.tscn`)
- **Lore:** „Etage 3, Lüftungsschacht 7B — mein Reich."

**Null — Der Adaptive** (Unlock — alle anderen Chars required)
- **Resource:** `resources/characters/null_data.tres`
- **Startwaffe:** Ping (ranged, Damage 4, Fire Rate 4.0, 100% Marked)
- **Passive:** *Datenexfiltration* (`passive_datenexfiltration.gd`)
- **Unique:** *Rootkit* — Markierte Gegner: 50% eingehender Schaden splasht auf Gegner in 120px Radius.
- **Lore:** „01001000 01000001 01001100 01001100 01001111 00111111"

---

#### 3. Weapons

##### Implementierte Waffen (27 — alle mit Scene, Script, Resource)

Stats aus den `.tres`-Resource-Dateien (`resources/weapons/`):

| Waffe | Typ | Damage | Fire Rate | Speed | Range | Besonderheit |
|-------|-----|--------|-----------|-------|-------|--------------|
| Toaster Arm | Ranged | 5 | 3.0 | 500 | 400 | Klaus-Starter. Toast-Projektile + Brennen-DoT (3 dps/2s) pro Treffer. |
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

#### 4. Enemy Design

##### Biom 01 — Büro (13 Gegner-Typen)

Stats aus den `.tres`-Resource-Dateien (`resources/enemies/01_office/`):

| Gegner | HP | Speed | Damage | Behavior | Besonderheit |
|--------|-----|-------|--------|----------|--------------|
| Cubicle Drone | 30 | 120 | 8 | Chase | Standard-Fodder |
| Corpo-Drone | 20 | 165 | 6 | Chase | Schwarm |
| Spam Bot | 30 | 90 | 8 | Ranged | Projektil-Burst |
| Corpo Agent | 40 | 130 | 9.6 | Ranged | Burst-Fernkampf |
| Floating Excel | 100 | 55 | 8 | Chase | Langsamer Tank |
| Firewall | 72 | 50 | 12 | Tank | Schild-Träger |
| Clipboard Karen | 44 | 100 | 6.4 | Support | Heilt Verbündete |
| Patch Tuesday | 20 | 140 | 32 | Suicide | Explosion ≤30px, 25 DMG, 60px Radius |
| Printer Jam (Mini) | 320 | 0 | 9.6 | Ranged | Stationär, 3 Phasen: 5/8/12 radiale Schüsse |
| HR Manager | 600 | 90 | 8 | Chase | Tribunal-Mitglied |
| Compliance Officer | 600 | 80 | 14 | Chase | Gibt Verbündeten 50% DR |
| Performance Reviewer | 600 | 100 | 10 | Ranged | 3er-Burst DPS |
| Der Abteilungsleiter | 240 | 200 | 12 | Chase | Boss 2: Charge 340/480, Spawns, Phasen 60%/25% |
| CEO-Mech | 800 | 160 | 18 | Chase | Boss 3 (Endboss): 3 Phasen Radiale Projektile, Ground-Slam, Golden Parachute |

> **Laut `Bosses_per_Level.xlsx`:** Level 01 hat 3 Bosse: Printer Jam → Abteilungsleiter → CEO-Mech (Endboss)

##### Biom 02 — Server Room (23 Gegner-Typen)

| Gegner | HP | Speed | Damage | Behavior | Besonderheit |
|--------|-----|-------|--------|----------|--------------|
| Spinnen-Drohne | 18 | 155 | 5 | Chase | Schwarm |
| Kabel-Arm | 25 | 125 | 8 | Chase | — |
| Update-Runner | 28 | 140 | 18 | Chase | Schnell, hoch-DMG |
| Logic-Bomb | 35 | 150 | 45 | Suicide | Massive Explosion |
| Bit-Siphon | 45 | 110 | 10 | Ranged | Projektil |
| Bus-Pirate | 55 | 130 | 8 | Chase | — |
| Data-Wraith | 40 | 140 | 18 | Chase | Schnell |
| Garbage-Collector | 65 | 90 | 5 | Support | Heiler |
| Stack-Overflow | 120 | 70 | 25 | Tank | Schild |
| Kernel-Crasher | 150 | 50 | 35 | Tank | Schwer |
| Mainframe-Cluster (Boss) | 1400 | 70 | 14 | Chase | Triple-Burst, Minion-Spawns, P3 Rotating Ring |
| Hochspannungsrelais (Boss) | 3000 | 95 | 18 | Chase | Lichtbogen-Teleport, Blackout-Kaskade P2 |
| Redundanzserver (Boss) | 2800 | 55 | 14 | Chase | Salven + Minions, Revive-Schild |

##### Biom 03 — CEO Penthouse (30 Gegner-Typen)

Schlüssel-Gegner:

| Gegner | HP | Speed | Damage | Besonderheit |
|--------|-----|-------|--------|--------------|
| CEO-Bodyguard | 250 | 120 | 40 | Elite Tank |
| Tax-Evader | 65 | 155 | 18 | Hit-and-Run |
| Golden-Handshake Bot | 150 | 120 | 20 | Gepanzerter Vollstrecker |
| Board-Member | 400 | 60 | 35 | Schwerer Tank |
| Shareholder-Sentinel | 70 | 100 | 30 | Ranged Hoch-DMG |

**Bosse:**

| Boss | HP | Mechanik |
|------|-----|----------|
| Merger-Megalith | 2000 | Boss 1. Absorbiert Gegner (+3% max HP pro Absorption in 160px). Charge + Shockwave. |
| Board Member Construct | 1600 | Boss 2. Bei 50% HP: Teilung in Klon. Original 6-way, Klon 4-way Spread. |
| Reorg-Committee | 1800 | Boss 3 (Endboss). TANK/HEALER/DPS Rotation alle 8s (5s P2). Phasen 50%/20%. |

> CEO-Mech ist jetzt Level 01 (Büro) Boss 3, nicht mehr hier. Siehe `Bosses_per_Level.xlsx`.

##### Biom 04 — Kantine (kuratiert: 9 Trash + 3 Elite + 2 Boss)

Trash (9): Meat-Grinder, Metzger-Koch, Dish-Washer (Melee), Slicer-Drone, Pest-Control Bot
(Projektil), Spoon-Striker (Tank), Microwave-Mimic (Suicide), Bewertungs-Bot, Tablett-Träger (Named).

Elite (3, selten ab 90s):

| Elite | HP | Archetyp | Besonderheit |
|-------|-----|----------|--------------|
| Chef-Automaton | 260 | Tank | Schwer gepanzert |
| Kantinen-Koch | 124 | Projektil | Fernkampf 300px, Suppenterrine alle 3.5s (1.75s Rage) |
| Reinigungskraft | 169 | Melee | Wischzonen, Rage 8s mit Slam 35 DMG |

**Bosse:**

| Boss | HP | Mechanik |
|------|-----|----------|
| Der Chefkoch | 600 + Kessel | Kessel kocht Feinde → 15s Buff (+30% Speed, +20% DMG). Kessel-Zerstörung → Rage. |
| Suppentopf-Ungetüm | 3500 | 3 Phasen: Suppen-Fächer, Slam, Carpet, Meat-Grinder-Spawns. |

##### Biom 05 — FleshTek Lab (18 Gegner-Typen)

| Gegner | Besonderheit |
|--------|--------------|
| Projektmanager | Aura 200px: +25% Speed, +20% DMG für Verbündete |
| Debugger | Einmal-Revive bei 50% HP nach 1.5s |
| Umstrukturierung | Tod → spawnt N kleinere Kopien |
| Biomasse-Blob | 2-Hit-Schild vor HP-Schaden; Bruch → Stun; Regen nach 8s |
| Revisions-Loop | Beobachtet Kills, reanimiert bestes Ziel nach 4s bei 40% HP (1×) |

**Bosse:**

| Boss | Mechanik |
|------|----------|
| Betriebsrat | 5 Mitglieder, 15s Revive, Tagesordnung alle 20s, ≥3 tot → Fusion |
| Betriebsrat-Fusion | Chase + Fleisch-/Neuro-Ringe, P2 Rotating Beams bei 50% |
| Agile Transformation | Teleport + Spread, Scope-Creep: −15% incoming pro Phase |
| Chief Wellbeing Officer | Toxic Pools + Spread, P2+ heilt von Pools |
| Chef-Biologin | Tentacle-Sweep, Blob-Spawns, P3 Tracking-Shot |
| R&D-Prototyp | Trail-Pools DoT, Overclock-Bursts, P3 Dauer-Overclock |
| Inkubator | Stationär, spawnt Blobs+Arms, rotierende Schüsse |

##### Biom 06 — Recycling (5 Gegner-Typen)

| Gegner | HP | Speed | Damage | Besonderheit |
|--------|-----|-------|--------|--------------|
| Ausgestossener | 28 | 155 | 8 | Schneller Chaser |
| Flickmacher | 50 | 85 | 6 | Heiler |
| Schrottsammler | 38 | 110 | 10 | Panik bei 50% HP (Speed ×1.8, 3s) |
| Schrottgolem (Boss) | 800 | 55 | 25 | Charge, Ground Slam (35 DMG/120px), Tod → 3× Schrottsammler |
| Aktenvernichter (Boss) | 600 | 85→140 | 20 | Shred-Burst, P2 spawnt Flickmacher |

##### Biom 08 — Gym (20 Gegner-Typen)

Schlüssel-Gegner:

| Gegner | Besonderheit |
|--------|--------------|
| CrossFit-Fanatiker | Burst 240 DMG über 0.5s, 3s CD |
| Mirror-Klon | Erster Tod → 2 Klone bei 50 HP |
| Protein-Shaker | Tod/Burning → Explosion 50 DMG, hinterlässt GymPerfZone |
| KPI-Monster | Quartals-Evolution alle 30s: HP 200→800, Skalierung aller Stats |
| Spinning-Klasse | Ein HP-Pool, 5 Bikes im Orbit, 45 DMG Kontakt |
| Betriebsprüfer | Scrap-Drain 5→10, bufft Feinde +20% DMG 5s, Melee 40 + Stun |

**Bosse:**

| Boss | Mechanik |
|------|----------|
| Fitnessinstruktor (1200 HP) | CARDIO/MORPH/STRENGTH Rotation. Kettlebell 22, Groundwave 60/200px. <50% schnellere Phasen. <30% MAXIMALPULS. |
| Gewichtheber (1800 HP) | Slam-Ketten, Shockwaves, Chase 55→130 |
| Die AGO | 4× Aktionär (1500 HP, stationär). Goldene Aktie bei Tod: HP×2, DMG×1.5 für Rest. |

##### Biom 09 — Cloud / Datenstrom (5 Gegner-Typen)

| Gegner | HP | Speed | Damage | Besonderheit |
|--------|-----|-------|--------|--------------|
| Datenpaket | 22 | 175 | 9 | Ranged |
| Korrumpiertes Protokoll | 55 | 100 | 14 | <35% HP: Speed ×2.5, DMG ×1.5 |
| System-Integrität | 70 | 65 | 5 | Puls: −30% incoming für Nachbarn in 220px |
| Die Korruption (Boss P1) | 5000 | 48 | 22 | Data-Stream, Firewall-Laser, Corruption-Bomb, Minions |
| Das Void-Protokoll (Boss P3) | 7500 | 30 | 30 | Void-Cascade, Void-Beam, Blackout, Reality Collapse |

##### Shared Bosse

| Boss | HP | Biom | Mechanik |
|------|-----|------|----------|
| Der Server | 8000 | Shared | 3 Phasen, Glitch-Teleport, Überlast (invuln + 3.5× Speed). HP skaliert mit MetaProgression. |
| Fleischwolf-KI | 5000 | Shared | 3 Phasen, P2 spawnt Office-Enemies + Salve + Ring. Überlast-Modus. |
| HR-Tribunal | 3×600 | Büro/CEO | 3 Mitglieder, 10s Revive bei 30% HP, Compliance gibt 50% DR |

##### Skalierungsformeln (aus Code)

```gdscript
### dungeon_generator.gd
base_count    = clamp(4 + room_index, 4, 14)
biome_hp_mult = [1.0, 1.6, 2.4, 3.5, 3.5, 4.0, 4.5]
room_scale    = 1.0 + room_index * 0.08

### enemy_base.gd — Scrap
scrap_per_kill = randi_range(1, 3) × difficulty_mult

### XP nach Max-HP:
### Boss (≥200 HP): 5 small + 3 medium + 1 large
### Tanky (≥50 HP): 2-3 small + 1 medium
### Normal: 1-2 small
```

##### Endless-Skalierung (aus `endlosmodus_architektur.md`)
- +25% Enemy HP pro Stufe
- −7% Spawn-Intervall pro Stufe
- Alle 40s neue Welle
- Max ~90 gleichzeitige Gegner

---

#### 5. Level & Biome Structure

##### Biom-Übersicht (8 implementierte Biome)

| Biom | ID | Arena-Scene | Controller | Tileset |
|------|----|-------------|------------|---------|
| Büro-Komplex | 01 | `main.tscn` | `main.gd` / `wave_arena_main.gd` | `tiles/Office/` |
| Server Room | 02 | `main_server_room.tscn` + `main_server_biome.tscn` | `server_room_main.gd` / `server_biome_arena_main.gd` | `tiles/Server_Room/` |
| CEO Penthouse | 03 | `main_ceo_arena.tscn` | `ceo_arena_main.gd` | `tiles/Penthouse/` + `CEO/` |
| Kantine | 04 | `main_kantine.tscn` | `kantine_arena_main.gd` | `tiles/Kantine/` |
| FleshTek Lab | 05 | `main_fleshtek.tscn` | `fleshtek_arena_main.gd` | `tiles/FleshTek/` |
| Recycling | 06 | `main_recycling.tscn` | `recycling_arena_main.gd` | `tiles/recycling/` |
| Gym | 08 | `main_gym.tscn` | `gym_arena_main.gd` | `tiles/gym/` |
| Cloud | 09 | `main_cloud.tscn` | `cloud_arena_main.gd` | `tiles/cloud/` |

##### Arena-Architektur (Wave-System)

Alle Biome nutzen `WaveArenaMain` (`scripts/rooms/wave_arena_main.gd`) als Basis-Controller:

- **Spawn-Intervalle:** Interpoliert von Start- zu Minimalwert über die Kampfdauer
- **Enemy Caps:** ~90 gleichzeitige Gegner max
- **Boss-Timer:** Biom-spezifisch (typisch 3–5 Minuten)
- **Wave-Eskalation:** Gegnertypen rotieren und intensivieren sich

Jede Biom-Arena ist eine **Subklasse** von `WaveArenaMain` mit biom-spezifischen Enemy-Pools, Boss-Szenen, Timing und Umgebungsmechaniken.

##### Campaign-Modus

Definiert in `data/campaign_data.json`. RunManager verwaltet `ARENA_SEQUENCE` und `ARENA_NAMES`. Progression:
1. Arena → VictoryScreen → Inter-Arena (Event Room oder Shop) → Nächste Arena
2. `RunManager.complete_arena()` → `EventBus.arena_complete`
3. `FINAL_ARENA_INDEX` aus JSON (default 7, angepasst an Sequenzlänge)

##### Inter-Arena Content

**Event Room** (`scenes/rooms/event_room.tscn`):
- Formular 27B/6 (Multiple-Choice Quiz)
- Belohnungen: 30% / 10% / 0% / −15 Scrap je nach Antwort

**Kiosk NPC** (`scripts/npcs/kiosk_npc.gd`):
- Granate: 8 Scrap (120px Radius, 40 DMG)
- Schild: 12 Scrap (3s Invulnerabilität)
- Koffein: 5 Scrap (×1.5 Move Speed für 20s)
- Überstunden-Pille: 15 Scrap (×1.4 Damage bis Room Clear)

##### Biom-Locking

Biome werden durch Run-Victories freigeschaltet. Gespeichert in `MetaProgression.max_unlocked_biome`.

##### Endless-Modus

Nach der Kampagne: `InfiniteArenaFloor` generiert endlose Hash-basierte Tiles. Skalierung pro Stufe (siehe Skalierungsformeln). Kein Sieg-Zustand — Überlebenszeit wird getrackt.

---

#### 6. Systems

##### Upgrade-System (implementiert in `upgrade_manager.gd`)

**5 Synergie-Tags:**

| Tag | Thema | 3er-Synergie (implementiert) |
|-----|-------|------------------------------|
| FLESH | HP, Regen, Lifesteal | *(aus UpgradeManager: kein expliziter Bonus im Code)* |
| CHROME | Armor, Schilde | +10 Flat Armor |
| NERVE | Speed, Dodge, Crit | ×1.15 Move Speed |
| VOLT | Elementar, Status, AoE | *(aus UpgradeManager: kein expliziter Bonus im Code)* |
| GLITCH | Zufall, High-Risk | +1 Extra Upgrade-Auswahl |

**Dual-Tag Capstones (3+ von je 2 Tags → Unique queued):**
- CHROME + FLESH → `cyber_organik`
- NERVE + CHROME → `neural_interface`
- GLITCH + FLESH → `viral_code`
- CHROME + NERVE → `precision_engineering`
- GLITCH + VOLT → `system_malfunction`

**Rarity-Weights (aus `_get_rarity_weight`, Luck-beeinflusst):**

| Rarität | Basis-Gewicht | Luck-Einfluss |
|---------|---------------|---------------|
| Common | `max(0.1, 4.0 - luck×0.05)` | Sinkt mit Luck |
| Uncommon | `2.0 + luck×0.01` | Leicht steigend |
| Rare | `1.0 + luck×0.03` | Moderat steigend |
| Epic | `max(0.5, 0.5 + luck×0.03)` | Steigend |
| Legendary | `max(0.25, 0.25 + luck×0.04)` | Steigend |
| Cursed | `0.25` | Fest |
| Unique | `0` | Nie im Pool (forced) |

**Pity-System (Common Streak ≥3):**

| Streak | Common Mult | Rare+ Mult |
|--------|-------------|------------|
| 3 | ×0.75 | ×1.5 |
| 4 | ×0.5 | ×2.0 |
| 5+ | ×0.25 | ×3.0 |

**Implementierte Upgrades (Auswahl — vollständige Liste in `upgrade_manager.gd` Z.59–288):**

| ID | Effekt | Rarität | Tags |
|----|--------|---------|------|
| koffein_basis | +5% Speed | Common | NERVE |
| bio_expansion_s/m/l | +5/10/20 Max HP | C/U/R | FLESH |
| subdermal_patch | +40% Armor | Uncommon | CHROME |
| praezisions_chip | +10% Crit Chance | Uncommon | CHROME |
| todesstoss_modul | +25% Crit Damage | Rare | CHROME |
| attackspeed_s/m/l | +10/20/35% Attack Speed | C/U/R | NERVE |
| glass_cannon_chip | +100% Damage, −50% Max HP | Cursed | — |
| multishot | +1 Projektil, ±12° Spread | Epic | — |
| stack_overflow | 10 Kills → 50 AOE DMG | Epic | GLITCH |
| glitch_404 | Jeder 4. Hit: 50% Chance +300% Bonus | Legendary | GLITCH |

##### Unique Upgrades (13 — alle implementiert mit Effect Scripts)

| ID | Name | Effekt | Quelle |
|----|------|--------|--------|
| unique_kaffeefass_exzess | Kaffeefass-Exzess | Revive bei Lethal → AoE 80px, 40 DMG | Klaus |
| unique_schwarzmarkt_garantie | Schwarzmarkt-Garantie | `no_implant_malus = true` | Roxy |
| unique_akte_x7 | Akte X-7 | 50% Kill-Chance: Redacted-File-Pickup | Carmen |
| unique_rootkit | Rootkit | 50% Splash auf Markierte in 120px | Null |
| unique_unpaid_overtime | Unpaid Overtime | +10% Speed/10s (max 10 Stacks), Reset Room Clear | Kosta |
| unique_cyber_organik | Cyber-Organik | +1 Armor/10s, Überheilung → 50% als Temp-Armor | CHROME+FLESH |
| unique_neural_interface | Neural-Interface | Dash → Chain Lightning (DMG = Move Speed, 4 Ziele, 150px) | NERVE+CHROME |
| unique_viral_code | Viral-Code | 30% bei Status-Kill: Status springt auf nächsten (180px) | GLITCH+FLESH |
| unique_precision_engineering | Precision-Engineering | +0.5 Crit-Multiplikator | CHROME+NERVE |
| unique_system_malfunction | System-Malfunction | Kill Overclocked → Explosion (50% Enemy Max HP, 100px) | GLITCH+VOLT |
| unique_golden_parachute | Golden Parachute | Scrap→NCPF bei Tod | General |
| unique_hostile_takeover | Hostile Takeover | +15% Enemy HP global, Boss-Kill: +2 Scrap + Legendary garantiert | General |
| unique_nda_breach | NDA Breach | Vollständige Minimap enthüllt | General |

##### Meta-Progression (implementiert in `meta_progression.gd`)

**Währung:** MeatCoins™ (persistent über Runs)

**Character Unlocks (aus `MetaProgression.check_unlocks`):**

| Charakter | Bedingung |
|-----------|-----------|
| Klaus | Starter (immer verfügbar) |
| Unit-404 | 3 Bosse getötet |
| Dr. Fleisch | 20 einzigartige Upgrades gesammelt |
| Ingrid | 50 Ally-Kills lifetime |
| Kosta | 5 Runs abgeschlossen |
| Sabine | 5 Bosse getötet |
| Jürgen | 15 Event Rooms abgeschlossen |
| Null | Mit allen anderen Charakteren gewonnen |

**Corporate Benefits (NCPF):**
5-Tab Shop (PERSONAL-AKTE, BETRIEBSMITTEL, LEISTUNGSPAKET, ARTEFAKTE, MEATCORP™ PLUS). Implementiert in `scenes/ui/unlock_shop.tscn`.

##### XP-System (implementiert in `xp_manager.gd`)

```
BASE_XP_TO_LEVEL = 16
XP_SCALING = 1.2
xp_to_next_level = int(16 × pow(1.2, level - 1))
```

XP-Gem-Werte: SMALL 2, MEDIUM 4, LARGE 13. Level Up → Upgrade Selection.

##### In-Run Scrap Economy

| Quelle | Scrap |
|--------|-------|
| Normaler Gegner | 1–3 (× Difficulty Mult) |
| Kiosk-Granate | −8 |
| Kiosk-Schild | −12 |
| Kiosk-Koffein | −5 |
| Kiosk-Pille | −15 |

---

#### 7. VFX & Visual Design

##### UI Design System

- **Base Resolution:** 1920×1080
- **Sprite-Größe:** 32×32 Standard
- **Farb-Variablen (aus `ui_theme.gd`):**
  - `BG_VOID` (0.031, 0.051, 0.075): Tiefstes Hintergrund-Schwarz
  - `BG_SURFACE` (0.078, 0.106, 0.125): Panel-Hintergründe
  - `ACCENT_CYAN`: Primäre interaktive Elemente
  - `ACCENT_VIOLET`: Rare Item-Tags
  - `ACCENT_RED`: Schaden, Gefahr
  - `ACCENT_GOLD`: Legendary, Belohnungen
  - `NEON_GREEN`: FleshTek, Bio-Elemente
- **Fonts:** Orbitron-Bold (Headers), JetBrains Mono (Stats/Daten), Barlow Condensed (UI-Labels), Iceland (Pixel-Font), Rubik Iso (Spezial)
- **Effekte:** CRT-Scanlines, Film Grain, Glassmorphism-Panels (`make_glass_stylebox` mit Corner 8, Tint Alpha 0.85)

##### Waffen-VFX

14 Waffen mit code-basierten VFX (`draw_colored_polygon` / `Sprite2D` inline). 2 Szenen-basierte VFX (`impact_vfx.tscn`, `hit_overlay_vfx.tscn`).

**Impact VFX:** 10 Partikel, Explosiveness 0.92, Lifetime 0.35s, Gravity 350, Scale 2.5–5.5. Default-Farbe Orange (1, 0.55, 0.1). Self-free nach 0.5s.

**Hit Overlay VFX:** Hold 0.06s, Fade 0.28s, Z-Index 15, Scale-Faktor 0.4.

**Ground/Persistent FX:** Burning Ground, Biohazard Puddle, Acid Pool, Biohazard Zone, Mikrowelle Zone, Frozen Ground, Pager Slow Zone, GymPerfZone — alle aktiv. Ground Smoke: Stub (nicht fertig).

##### Tod-VFX

3 Varianten je nach `SettingsManager.get_gore_mode()`:
- **0 (Splatter):** Volle Gore-VFX (`death_splatter_meat/machine/mix.tscn`)
- **1 (Classic):** Explosion ohne Gore (`death_explosion.tscn`)
- **2 (Off):** Keine Tod-VFX

Boss-VFX Scale: 2.5× via `set_boss_scale`.

---

#### 8. Audio

##### Implementierte Systeme

| Autoload | Funktion |
|----------|----------|
| `MusicManager` | BGM mit Crossfade |
| `SFX` | Gepoolter AudioStreamPlayer |
| `SfxConnector` | Verbindet EventBus-Signale → SFX-Calls |

**Tod-Sound-Limiter:** Max 5 gleichzeitige Sounds in Gruppe `death_sound_player`. Volume: −3dB, Pitch: 0.9–1.1.

**Asset-Umfang:** 198 SFX-Dateien (`assets/sfx/`), 56 Musik-Dateien (`assets/music/`).

---

#### 9. Tech Architecture

##### Autoloads / Singletons (17 — alle in `project.godot`)

| Singleton | Script | Funktion |
|-----------|--------|----------|
| EventBus | `core/event_bus.gd` | Globale Signal-Pipeline (50+ Signale) |
| SettingsManager | `core/settings_manager.gd` | Settings-Persistenz (`user://settings.cfg`) |
| Loc | `core/loc.gd` | DE/EN-Lokalisierung via `Loc.t("KEY")` |
| GameManager | `core/game_manager.gd` | Game-State-Enum, Pause, Scene-Management |
| RunManager | `core/run_manager.gd` | In-Run-State (Arena-Index, HP, Kills, Scrap, Upgrades) |
| MetaProgression | `core/meta_progression.gd` | MeatCoins, NCPF, Unlocks, Highscores, Save/Load |
| SFX | `core/sfx_manager.gd` | SFX-Playback-Pool |
| SfxConnector | `core/sfx_connector.gd` | EventBus→SFX Bridge |
| MusicManager | `core/music_manager.gd` | BGM-Verwaltung mit Crossfade |
| OptionsMenu | `ui/options_menu_controller.gd` | Globales Options-Overlay |
| UITheme | `core/ui_theme.gd` | Design-Tokens, Font-Cache, StyleBox-Factory |
| ScreenShakeSystem | `systems/screen_shake.gd` | Kamera-Shake bei Impact |
| GamepadManager | `core/gamepad_manager.gd` | Gamepad-Erkennung, Deadzone, Rumble |
| Achievements | `core/achievement_tracker.gd` | Achievement-Tracking + Steam |
| SteamManager | `core/steam_manager.gd` | Steam API: Leaderboards, Presence, Stats |
| Telemetry | `core/telemetry.gd` | Analytics-Daten |
| EnemyQueryCache | `core/enemy_query_cache.gd` | Gecachte Spatial-Queries für Gegner |

##### GameManager States

```gdscript
enum GameState {
    MAIN_MENU,
    RUN_ACTIVE,
    UPGRADE_SELECTION,
    SHOP,
    BOSS_INTRO,
    DEAD,
    VICTORY,
    EVENT_ROOM,
    BETWEEN_ARENAS
}
```

##### Key Systeme

**RunManager Konstanten:**
- `EVENT_ROOM_SCENE = "res://scenes/rooms/event_room.tscn"`
- `MINIBOSS_INTERVAL = 5`
- `BOSS_INTERVAL = 10`
- `FINAL_ARENA_INDEX` aus `campaign_data.json` (default 7)

**Collision Layer Architektur (aus `project.godot`):**

| Layer | Name | Verwendung |
|-------|------|-----------|
| 1 | World | Statische Umgebung |
| 2 | PlayerBody | Spieler-Physik |
| 3 | EnemyBody | Gegner-Physik |
| 4 | PlayerHurtbox | Spieler nimmt Schaden |
| 5 | EnemyHurtbox | Gegner nehmen Schaden |
| 6 | PlayerHitbox | Spieler-Angriffe |
| 7 | EnemyHitbox | Gegner-Angriffe |
| 8 | Pickups | XP, Health, Scrap (Bit 1<<7) |

**Input Actions:**

| Action | Key | Gamepad |
|--------|-----|---------|
| move_left/right/up/down | A/D/W/S | Left Stick / D-Pad |
| primary_fire | Maus Links | Right Trigger (Axis 5) |
| secondary_fire | Maus Rechts | — |
| dash | Shift | Button 1 (B) |
| pause | Escape | Button 6 (Start) |
| interact | E | Button 0 (A) |

**Difficulty-Multiplikatoren (aus `settings_manager.gd`):**

| Difficulty | Multiplikator |
|------------|---------------|
| Leicht | 0.75× |
| Mittel | 1.0× |
| Hart | 1.25× |
| Verrückt | 1.5× |

**Settings-Defaults:**
- Master 1.0, SFX 0.8, Music 0.7
- Resolution Index 0 (1280×720)
- VSync: true
- Screen Shake: true
- Colorblind: Aus (0=Aus, 1=Deuteranopie, 2=Protanopie, 3=Tritanopie)
- Gore Mode: 0 (Splatter)
- Language: `"de"`
- Deadzone: 0.2
- Damage Numbers: true

##### Architektur-Prinzipien

- **Event-Driven:** Systeme kommunizieren über EventBus-Signale, nicht direkte Referenzen.
- **Data-Driven:** Charaktere als `CharacterData` Resource, Gegner als `EnemyData`, Waffen als `WeaponData`, Status als `StatusEffectData`.
- **Component-Pattern:** `HealthComponent`, `Hitbox`, `Hurtbox`, `StatusEffectComponent` als Child-Nodes.
- **State Machine:** Player und Enemy AI nutzen `StateMachine` + `State`-Nodes (Idle → Chase → Attack → Dead).
- **RunManager als Single Source of Truth** für In-Run-State. Persistenz über Scene-Changes via `save_player_state()` / `hp_fraction_on_exit`.
- **EnemyQueryCache** für Performance — verhindert per-Frame Group-Scans in Weapon/AI-Code.

##### Bekannte Architektur-Issues (Stand 2026-04-09)

- Run-Lifecycle: `start_run()` nicht immer korrekt aufgerufen bei Non-Transition-Entry
- XP Save/Restore: Lücken bei Arena-Bootstrap und Boss-Wave-Completion
- Steam Leaderboard: Callback-Ordering-Issues
- Große monolithische Dateien: `upgrade_manager.gd`, `options_menu_controller.gd`, `main.gd`
- `EnemyQueryCache.invalidate()` wird nach Mass-Clear nicht aufgerufen

### MMC GDD v4

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/MMC GDD_v4.md`

</details>

**Front matter metadata**

- `title`: 'MMC GDD_v4'
- `category`: 'misc'
- `created_at`: '2026-03-20T14:06:13.484Z'
- `updated_at`: '2026-03-23T15:33:09.777503100+00:00'
- `tags`: 

##### MEAT MACHINE CYCLE (MMC) — MASTER GAME DESIGN DOCUMENT (V4.0)
**Engine:** Godot 4.6 (GDScript) | **Genre:** Satirischer Cyberpunk-Roguelite (Top-Down, 2D Bullet-Heaven)
**Status:** Arena-Flow Update (Endless Survival)

###### 1. Core Pillars & USP
*   **Corporate Absurdity (Das Thema):** Dystopischer Büro-Alltag trifft auf High-Tech-Action. Die Welt der "MeatCorp™" nimmt sich todernst, und der Humor entsteht aus der absoluten Bürokratisierung von Leben und Tod. Jedes System im Spiel ist als Firmenprozess verkleidet, von Waffen aus Büroartikeln bis hin zu Heilung durch "Performance Reviews".
*   **Meaningful Choices:** Es gibt keine offensichtlich "besten" Optionen. Der Spieler muss ständig Trade-offs abwägen, insbesondere beim hochgradig kombinierbaren Upgrade-System und in den narrativen Event-Räumen.
*   **Tight Combat Feel & "Juice":** Frame-genaue Hitboxen, I-Frames beim Dashen und maximales audiovisuelles Feedback (Impact-Frames, Screen Shake, Partikel) sorgen für ein wuchtiges Spielgefühl.

###### 2. The Addiction Loop (Retention & Hooks)
Der Core-Gameplay-Loop basiert auf der psychologischen Schleife: **Action -> Loot/Promotion -> Upgrade -> Action**.
*   **Micro-Wins:** Jede getötete "Cubicle Drone" und jedes gelöschte Projektil belohnt den Spieler visuell und auditiv. Aufsteigende Töne und visuelles Glitzern beim Einsammeln von "Scrap" oder XP-Gems befeuern die Dopamin-Ausschüttung.
*   **Variable Rewards:** Der Aufstieg im Level bietet eine Auswahl aus synergierenden Upgrades (Common bis Legendary), was den "Slot-Machine"-Effekt des perfekten Builds auslöst. 
*   **Meta-Progression (Der Karriereleiter-Grind):** Jeder Tod ist ein Performance Review. Gesammelte MeatCoins™ und Non-Compliance-Penalty-Fees (NCPFs) bleiben nach dem Tod erhalten und erlauben das Freischalten neuer Charaktere, permanenter Buffs oder "MeatCorp™ Plus" Abonnements.

###### 3. Marketability Analysis
*   **Die Nische:** Ein harter 16-Bit-Look ohne Anti-Aliasing (harte Pixelkanten, 32x32 Charakter-Sprites) trifft auf eine dreckige Neon-Cyan/Magenta Farbpalette. Dies bedient exakt den Indie-Zeitgeist im "Survivor-like" Segment.
*   **Relatable Work-Humor:** Fast jeder Spieler kennt den absurden Büroalltag. MMC kanalisiert diese kollektive Frustration in ein Action-Fest, bei dem man toxische HR-Mitarbeiter oder nervige Updates ("Patch Tuesday") wortwörtlich wegschießen kann.

###### 4. Level-Architektur & Run-Flow (Arena-Modus)
**CRITICAL UPDATE:** Das Spiel hat sich vom klassischen Raum-zu-Raum-Modell verabschiedet. Runs finden nun in eskalierenden, endlosen Arenen statt. 
*   **Der Arena-Flow:** Spieler überleben in einer nahtlosen `WaveArenaMain`-Umgebung eskalierende Feindeswellen. Ein Timer oder Kill-Counter treibt die Aggression voran, bis der Biom-Boss spawnt.
*   **Inter-Arena-Modus:** Nach dem Sieg über den Boss emittiert der EventBus das Signal `arena_complete`. Der `VictoryScreen` schaltet in den Inter-Arena-Modus und leitet den Spieler in eine Ruhephase (Shop und Event-Räume wie das "Formular 27B/6") weiter, bevor die nächste Arena nahtlos geladen wird.
*   **Player-State-Persistenz:** Der `RunManager` als Autoload speichert den HP-Status (`hp_fraction_on_exit`) und die aktiven Upgrades des Spielers, um diese beim Laden der neuen Arena exakt wiederherzustellen.

###### 5. World & Biomes (Die Departments)
Jede Arena repräsentiert eine Abteilung der MeatCorp™, designt als unendlicher "Schlauch" oder weites Open-Grid.
*   **Arena 1: Der Büro-Komplex:** Endlos scrollende, offene Kachel-Landschaft voller Cubicles, Wasserspender und blendender Kopierer. Die Kamera ist fix, die Ränder durch Limits begrenzt. Boss: *Der CEO-Mech*.
*   **Arena 2: Die Server-Katakomben:** Ein horizontales "Schlauch"-Design. Die Kamera scrollt nur horizontal; Server-Racks begrenzen den Raum oben und unten, was den Kampf massiv klaustrophobisch macht. Boss: *Das HR-Tribunal*.
*   **Arena 3: Die Penthouse-Chefetage:** Luxus, Marmor, Gold-Akzente. Dekadenter Exzess mit Konferenztischen als Deckung und tödlichen Aufzugschächten. Boss: *Server Room*.
*   **Arena 4: Die Recycling-Anlage:** Rost, Schrott und Industrie. Pressen und Förderbänder manipulieren die Bewegung des Spielers aktiv. Boss: *Die Fleischwolf-KI*.

###### 6. Mechanics, Stats & Systems
*   **Upgrade-Synergien:** 5 Tag-Kategorien (FLESH, CHROME, NERVE, VOLT, GLITCH). Das Sammeln von drei Upgrades desselben Tags schaltet Set-Boni frei (z.B. VOLT: Status-Effekte dauern 50% länger). Cross-Tag-Synergien belohnen komplexe Builds (z.B. FLESH + CHROME = "Cyber-Organik", generiert Rüstungsregeneration).
*   **Unique Upgrades (Sonder-Upgrades):** Spezielle prismatische Hologramm-Karten (`UNIQUE` Rarity, `max_stacks = 1`), die den Gameplay-Loop brechen. Beispiele:
    *   *Kaffeefass-Exzess (Klaus):* Bei tödlichem Schaden sofortige 50% HP Reanimation gepaart mit einer massiven AoE-Kaffee-Explosion (Burning-Status auf alle Gegner).
    *   *Schwarzmarkt-Garantie (Roxy):* Entfernt alle negativen Malus-Effekte ihrer passiven DIY-Implantate für den restlichen Run.
*   **Status-Effekte:** Toxic (Grün, DoT), Burning (Orange-Rot, DoT), Frozen (Cyan, Stop), Overclocked (Cyan-Weiß, Damage-Vulnerability) und Corrupted (Magenta, AI-Glitch).

###### 7. Weapons & Tools
Waffen sind absurde, zweckentfremdete Büro- und Haushaltsgeräte.
*   **Toaster Arm:** Basiswaffe (Ranged). Der "Charged Shot" erzeugt einen massiven Flammenwerfer-Kegel, der Screen-Shake und orange-rote Hitze-Shader auslöst.
*   **Büro-Tacker:** Burst-Waffe. Ein Headshot (obere Hurtbox) generiert ein gelbes "STAPLED!" Impact-Frame und pinnt Gegner für 2 Sekunden an die Wand.
*   **Aktenkoffer des Schmerzes:** Ein Hybrid. Linksklick ist ein Melee-Slam, Rechtsklick verschießt einen Fächer aus 5 Papier-Shuriken. Der schnelle Modus-Wechsel bringt 2 Sekunden lang massiven Bonus-Schaden.
*   **Kabel-Peitsche:** Pierce-Waffe. Jeder dritte Hit appliziert den "Overclocked"-Status mit einem viszeralen cyan-weißen Elektro-Burst.
*   **Die Dauer-Präsentation:** Eine permanente Aura aus Projektionslicht. Gegner im Umkreis erleiden DoT. Alle 5 Sekunden "wechselt die Folie", was einen massiven Ring-Burst und Frost-Schaden verursacht.

###### 8. Entities & Characters
**Spielbare Belegschaft:**
| Charakter | Lore-Auszug | HP | Speed | Mechanik |
| :--- | :--- | :--- | :--- | :--- |
| **Klaus** | *"Wurde 'freiwillig' zum Tester befördert."* | 100 | 300 | *Beamten-Mentalität:* 10% Chance, dass Gegner ihn ignorieren. |
| **Roxy** | *"Baut Implantate aus Schrott."* | 80 | 280 | *DIY-Implantate:* Upgrades geben +1 Bonus & +1 Malus. |
| **Unit-404** | *"Softwarefehler: Hält sich für einen Barista."* | 60 | 340 | *404 Error:* Unter 30% HP greift ein tödlicher Overclock-Modus. |
| **Dr. Fleisch** | *"Operiert sich selbst."* | 140 | 250 | *Organisch:* Passiver HP-Regen, Damage-Stack bei Schmerz. |

**Feinde (Die Kollegen):**
*   **Cubicle Drone (PATROL_CHASE):** *"Hat den Memo nicht gelesen. Ist der Memo."* Schlurft stumpf umher, bei Aggro blinkt ein rotes "!" auf.
*   **Spam Bot (RANGED_BURST):** *"Re: Re: Fw: DRINGEND: Projektile!!!"* Rotiert wie ein Briefumschlag und verschießt 3er-Bursts.
*   **Patch Tuesday (SUICIDE):** *"Neustart erforderlich. Bitte nicht ausschalten."* Sprintet panisch, ein Ladebalken füllt sich, und explodiert in einer blauen "Update Installing"-Slow-Zone.
*   **Clipboard Karen (SUPPORT):** *"Ich möchte mit Ihrem Vorgesetzten sprechen."* Bleibt auf Distanz und heilt andere Gegner mit einem goldenen Strahl.

###### 9. Boss-Design (Das Management)
*   **Boss 1: CEO-Mech (Biom 1):** Ein massiver Metalltorso. Durchläuft 4 Phasen. Beim Übergang zu Phase 3 gibt es einen grellen Glitch-Flash; die Krawatte ist zerrissen und die Quote *"IHR SEID ALLE GEFEUERT!"* hallt über den Screen.
*   **Boss 2: Das HR-Tribunal (Biom 2):** Drei Entitäten (Tank, Heiler, DPS). Kernmechanik: Alle drei müssen innerhalb von 10 Sekunden getötet werden, sonst rezitieren sie das Arbeitsrecht (*"Kündigung erst nach 3 Monaten wirksam"*) und reanimieren einander.
*   **Boss 3: Server Room (Biom 3):** Der gesamte Raum ist der Boss. Wände komprimieren den Spieler, Kabeltentakel peitschen aus dem Boden. Bei Sieg triggert ein simulierter "Blue Screen of Death".
*   **Boss 4: Die Fleischwolf-KI (Biom 4):** Eine riesige Maschine, die aktiv Upgrades des Spielers kopiert und visuell adaptiert. Bei 5% HP stoppt das Spiel für eine narrative Wahl: *"VERTRAG KÜNDIGEN"* oder *"DEN CYCLE ÜBERNEHMEN"*.

###### 10. Technical Specs & VFX/Audio
*   **Rendering & Perspective (PatSys):** Wir nutzen `draw_set_transform_matrix` mit einer Y-Kompression von `0.6` und einem Skew Angle von `-0.2 rad` (~11.5 Grad), um dem 2D-Gitter eine harte, pseudo-isometrische Tiefe zu verleihen, ohne auf echtes 3D wechseln zu müssen.
*   **VFX & Juice:** Extreme Betonung auf Screen Shake, Additive Blending (`CanvasItemMaterial` auf Blend-Mode `Add` für Neon-Leuchten) und Impact-Frames (`Engine.time_scale` friert bei Crits für 0.1s ein).
*   **SFX-Design:** Der Audio-Bus arbeitet mit Sidechain-Ducking, sodass laute Kampfgeräusche die Hintergrundmusik dynamisch verdrängen. Sounds sind organische Office-Geräusche (Tastatur-Tippen, Drucker-Rattern, Stempel-Krachen), die durch `AudioStreamRandomizer` in Pitch und Volume variiert werden.
*   **Code-Architektur (Godot 4.6):** Node-basierte State Machines, ein globaler `EventBus` (Singletons) und datengetriebene Resources (`WeaponData`, `UpgradeData` mit `effect_script`). Die `WaveArenaMain` vererbt Spawn-Verhalten an spezifische Schlauch-Arenen wie den `server_room_main.gd`.

###### 11. Future Expansion (Noch nicht implementiert)
*   **Biom 5 (Die Außenstelle):** Ein Ort der organisch-technischen Fusion. Boss: *Der Betriebsrat* (Abstimmungs-Mechanik unter Zeitdruck).
*   **Biom 6 (Die Cloud):** Ein abstraktes Daten-Konstrukt für NG+. Boss: *Dein Rekord* – ein Ghost-Boss, der den besten Run des Spielers exakt kopiert.
*   **Safe-Zone NPCs:** "Die Papierlose" (Informantin für Scrap) oder Kiosk-Automaten, die Single-Use-Items (z.B. "Überstunden-Pille" für massiven Damage-Boost) verkaufen.
*   **Neue Charaktere:** "Der Praktikant" (wird von Gegnern unterschätzt, extrem fragil) und "HAL-9001" (Rogue AI mit gesperrten Upgrade-Bäumen).

### 🔮 Meat-Machine-Cycle: Comprehensive UI/UX & Layout Implementation Guide

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/UI_design_guide.md`

</details>

**Target Concept:** 2D Pixel-Art, Cyberpunk, Top-Down "Vampire Survivors" Action-Roguelite
**Design System:** Neon Terminal / Industrial Glassmorphism

This document provides strict directives for the AI-Agent to implement the UI/UX for "Meat-Machine-Cycle". The goal is to ensure flawless navigation, prevent screen clutter during chaotic gameplay, and maintain a highly immersive, authentic cyberpunk aesthetic.

---

#### 1. Global UI/UX & Art Directives

##### 1.1 Pixel Art & Resolution Strictness
*   **Base Resolution:** Establish a strict base resolution (16x16 for UI icons, 32x32 for character sprites) and do not mix conflicting grid multiples. 
*   **Palette Discipline:** Limit UI pixel art to a strict 16-32 color palette. Use hue-shifting for shading—for example, shadows on red should shift toward dark purple, and highlights should shift toward orange-yellow. 
*   **Contrast & Outlines:** To ensure UI elements and the player character pop against chaotic backgrounds, apply a 1px dark outline to essential sprites.

##### 1.2 Thematic Cyberpunk Aesthetic
*   **Color Variables:** Never use hard-coded hex colors; always bind to these specific CSS/Engine variables:
    *   `--bg-void` (`#080d13`): Deepest background black.
    *   `--bg-surface` (`#141b20`): Panel and card backgrounds.
    *   `--accent-cyan` (`#0de8f5`): Primary interactive elements and selection borders.
    *   `--accent-violet` (`#a855f7`): Secondary elements, rare item tags.
    *   `--accent-red` (`#ef4444`): Danger, damage, offline states, and negative actions.
*   **Typography:** Use a display font like `Orbitron` (Weights 400-900) for large headers and Titles. Use `JetBrains Mono` (Weights 400-700) for all data values, stats, inventory numbers, and microcopy to enforce the terminal aesthetic.
*   **Atmospheric VFX:** Layer the UI over gameplay using subtle CRT scanlines (4px height: 2px dark/2px transparent) and a 0.03 opacity SVG film grain to avoid an overly clean "digital" look.

##### 1.3 Microcopy & Tone
*   Maintain a sober, technical voice. Do not use exclamation marks, marketing language, or emojis in the UI text flow.
*   Format subtitles and systemic hints in lowercase, prefixed with `//` (e.g., `// auto-fire active`).

---

#### 2. Screen Architecture & Implementation

##### 2.1 Title-Screen
*   **Layout & Location:** Centered focal point.
*   **Amounts & Elements:**
    *   **1 Game Logo:** Anchored in the top 40% of the screen center, rendered in `Orbitron 700` with a `--neon-cyan` (`#0de8f5`) drop-shadow glow (`0 0 20px rgba(13,232,245,0.6)`).
    *   **1 Interaction Prompt:** A blinking `// press any key` text located exactly at the bottom 20% mark, centered, using `JetBrains Mono`.
    *   **Background:** Features an "Ember Particle System" with up to 120 particles drifting upwards. Disable on mobile or low-end devices to preserve performance.

##### 2.2 Title Menu
*   **Layout & Location:** Left-aligned vertical list, anchored 10% from the left edge and centered vertically to leave the right side open for atmospheric background art.
*   **Amounts & Elements:** 
    *   **Max 4 Menu Items:** Start, Character Select, Shop, Options. 
    *   **Typography & Interactions:** Menu items must be displayed in a large display font like `Orbitron` 1.6rem. Hovering over a menu item triggers a focus glow state (0.60–0.80 intensity) using `--accent-cyan`. Transition speed must be exactly 0.2s ease.

##### 2.3 Options Menu
*   **Layout & Location:** A centered Glassmorphism panel spanning 70% of the screen width and 80% of the height, elevated over a `--bg-void` (`#080d13`) background. Divided into a 2-column grid.
*   **Amounts & Elements:**
    *   **Listings:** Max 6 settings displayed per page to prevent visual clutter.
    *   **Left Column:** 6 labels aligned to the right edge of the left column. Use `JetBrains Mono` colored with `--text-secondary` (`#8a8578`).
    *   **Right Column:** 6 interactive sliders/toggles aligned to the left edge of the right column. Active toggles light up `--neon-green` (`#4caf50`).

##### 2.4 Character Selection
*   **Layout & Location:** Asymmetric split-screen. Left 60% contains a horizontal selection carousel; Right 40% contains a fixed, semi-transparent `--bg-surface` (`#141b20`) stat-card overlay.
*   **Amounts & Elements:**
    *   **3 Character Portraits:** Displayed in the carousel simultaneously (1 active in the center at 64x64 resolution for facial/detail visibility, 2 partially visible and dimmed on the edges).
    *   **4 Core Stats:** The right panel displays exactly four stats (Speed, Armor, Damage, Meat-Yield) stacked vertically. Values are wrapped in `JetBrains Mono` 0.85rem and highlighted in `--neon-cyan`.

##### 2.5 Shop (Meta-Progression)
*   **Layout & Location:** A 3x3 inventory grid positioned in the center-left. The right 30% of the screen is a dedicated dynamic tooltip panel.
*   **Amounts & Elements:**
    *   **9 Upgrades per page:** Displayed as 32x32 pixel art icons.
    *   **1 Tooltip Panel:** Shows 1 selected item’s lore, cost, and exact numerical stat-boosts when hovered. Hovering an upgrade highlights it with an `--accent-gold` (`#c9972a`) border.
    *   **Transaction:** Successful purchases flash a `--neon-green` border with the concise text `transaction complete ✓`.

##### 2.6 Game HUD During Gameplay
*   **Layout & Location:** Pushed to the absolute outer perimeters of the screen to maximize the playable viewing area during chaotic combat.
*   **Amounts & Elements:**
    *   **Player Health:** 1 horizontal bar (width: 30% of screen) anchored to the bottom-center. When health is critical, blur and tint the edges of the screen with `--neon-red` (`#ef4444`) to simulate system damage.
    *   **Weapons Array:** 1 horizontal row of up to 6 active weapon slots anchored to the top-left edge. Icons must be 16x16 resolution with a 1px dark outline to ensure they pop against the background.
    *   **Passive Items Array:** 1 horizontal row of up to 6 passive item slots anchored to the top-right edge.
    *   **Timer/Wave Counter:** 1 text element anchored to the top-center in `JetBrains Mono`.

##### 2.7 Level-Up / Powerup & Weapon Selection Screen
*   **Layout & Location:** The gameplay pauses, and the screen dims via a heavy `--bg-void` (`#080d13`) overlay to hide background noise. Cards are centered horizontally.
*   **Amounts & Elements:**
    *   **3 to 4 Selection Cards:** Strictly limit the powerup choices to a maximum of four options.
    *   **Card Contents:** Each card contains 1 item icon (32x32), 1 title (`Inter` 1rem, weight 600), and 1 subtitle/tag (`JetBrains Mono` 0.75rem, uppercase).
    *   **Rarity:** Map rarity to glow colors: Common (Grey), Uncommon (`--accent-cyan`), Rare (`--accent-violet` `#a855f7`), Legendary (`--accent-gold` `#c9972a`). Hovering elevates the card slightly and increases the border glow intensity to 0.80.

##### 2.8 Event-Rooms (Narrative/Choices)
*   **Layout & Location:** A minimalist terminal box anchored to the bottom 30% of the screen, spanning 80% of the screen width.
*   **Amounts & Elements:**
    *   **1 NPC Portrait:** Anchored to the bottom-left inside the terminal box, sized at 64x64 to allow for readable facial expressions.
    *   **Dialogue Text:** Displayed in the center of the terminal box using a typewriter effect. System prompts use lowercase and slashes, e.g., `// bio-scan complete`.
    *   **Up to 4 Dialogue Choices:** Stacked vertically on the bottom-right of the terminal box. Hovering highlights the text with `--accent-cyan` (`#0de8f5`).

##### 2.9 Death-Screen
*   **Layout & Location:** A centered Glassmorphism modal floating over a desaturated, `--neon-red` (`#ef4444`) tinted screenshot of the moment of death.
*   **Amounts & Elements:**
    *   **1 Header:** "SYSTEM FAILURE" in `Barlow Condensed` 800.
    *   **1 Subtitle:** `connection lost — host terminated` in `JetBrains Mono`.
    *   **4 Run Statistics:** A 2x2 grid displaying exactly four key metrics (e.g., Time Survived, Enemies Killed, Level Reached, Total Meat).
    *   **2 Buttons:** "Restart" and "Main Menu" anchored at the bottom center of the modal.

##### 2.10 Victory Screen
*   **Layout & Location:** A centered interface bathed in a calm `--neon-green` (`#4caf50`) ambient glow.
*   **Amounts & Elements:**
    *   **1 Header & Subtitle:** "OVERRIDE SUCCESSFUL" with a `synced ✓` subtitle.
    *   **4 Stat Counters:** Displayed in a vertical list. These numbers dynamically animate from 0 to their final value over an 800ms `cubic ease-out` curve.
    *   **1 Action Button:** A single "Continue" button anchored at the bottom center.

# Enemies


_Aggregated from Master_Compendium.md → Chapter 6 — Enemies & Bosses (non-boss entries) and adjoining GDD/briefing material._



## Biome 01 — Office (Büro)


### Cubicle Drone
**Resource:** `resources/enemies/01_office/cubicle_drone_data.tres`
**Scene:** `scenes/enemies/01_office/cubicle_drone.tscn`
**Stats:** HP 30 | Speed 120 | Damage 8 | Behavior: PATROL_CHASE
**AI:** Basic chase state machine (Idle → Chase → Attack Melee). The most common fodder enemy.
**Lore:** Mindless office worker drone, still filing TPS reports in death.

### Hopper-Zecke
**Resource:** `resources/enemies/05_fleshtek_lab/hopper_zecke_data.tres`
**Scene:** `scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn`
**Biom:** 05 — fleshtek_lab (zuvor irrtümlich Büro)
**Stats:** HP 25 | Speed 175 | Damage 9 | Behavior: PATROL_CHASE
**AI:** Fast melee chaser. Low HP, high aggression.

### Spam Bot
**Resource:** `resources/enemies/01_office/spam_bot_data.tres`
**Scene:** `scenes/enemies/01_office/spam_bot.tscn`
**Stats:** HP 30 | Speed 90 | Damage 8 | Behavior: RANGED_BURST
**AI:** Ranged attacker firing `spambot_projectile.tscn`. Kites at distance.

### Floating Excel
**Resource:** `resources/enemies/01_office/floating_excel_data.tres`
**Scene:** `scenes/enemies/01_office/floating_excel.tscn`
**Stats:** HP 100 | Speed 55 | Damage 8 | Behavior: PATROL_CHASE
**AI:** Slow tanky chaser. A floating spreadsheet that absorbs punishment.

### Firewall
**Resource:** `resources/enemies/01_office/firewall_data.tres`
**Scene:** `scenes/enemies/01_office/firewall.tscn`
**Stats:** HP 72 | Speed 50 | Damage 12 | Behavior: TANK_SHIELD
**AI:** Shield-bearing tank. Slow but high damage, blocks incoming fire from one direction.

### Corpo Agent
**Resource:** `resources/enemies/01_office/corpo_agent_data.tres`
**Scene:** `scenes/enemies/01_office/corpo_agent.tscn`
**Stats:** HP 40 | Speed 130 | Damage 9.6 | Behavior: RANGED_BURST
**AI:** Ranged burst attacker. Corporate security with moderate stats.

### Clipboard Karen
**Resource:** `resources/enemies/01_office/clipboard_karen_data.tres`
**Scene:** `scenes/enemies/01_office/clipboard_karen.tscn`
**Stats:** HP 44 | Speed 100 | Damage 6.4 | Behavior: SUPPORT
**AI:** Support healer. Heals nearby allies, stays at medium range.

### Corpo-Drone
**Resource:** `resources/enemies/01_office/corpo_drone_data.tres`
**Scene:** `scenes/enemies/01_office/corpo_drone.tscn`
**Stats:** HP 20 | Speed 165 | Damage 6 | Behavior: PATROL_CHASE
**AI:** Fast, fragile drone. Swarm enemy.

### Patch Tuesday
**Resource:** `resources/enemies/01_office/patch_tuesday_data.tres`
**Scene:** `scenes/enemies/01_office/patch_tuesday.tscn`
**Stats:** HP 20 | Speed 140 | Damage 32 | Behavior: SUICIDE
**AI:** Suicide bomber. Rushes player, explodes at ≤30px for 25 damage in 60px radius. High risk/reward.


## Biome 02 — Server Room


### Spinnen-Drohne
**Resource:** `resources/enemies/02_server_room/sr_spider_data.tres`
**Stats:** HP 18 | Speed 155 | Damage 5 | PATROL_CHASE

### Kabel-Arm
**Resource:** `resources/enemies/02_server_room/sr_kabelarm_data.tres`
**Stats:** HP 25 | Speed 125 | Damage 8 | PATROL_CHASE

### Update-Runner
**Resource:** `resources/enemies/02_server_room/sr_update_runner_data.tres`
**Stats:** HP 28 | Speed 140 | Damage 18 | PATROL_CHASE

### Logic-Bomb
**Resource:** `resources/enemies/02_server_room/sr_logic_bomb_data.tres`
**Stats:** HP 35 | Speed 150 | Damage 45 | SUICIDE
**AI:** Suicide bomber — rushes and detonates for massive damage.

### Bit-Siphon
**Resource:** `resources/enemies/02_server_room/sr_bit_siphon_data.tres`
**Stats:** HP 45 | Speed 110 | Damage 10 | RANGED_BURST

### Bus-Pirate
**Resource:** `resources/enemies/02_server_room/sr_bus_pirate_data.tres`
**Stats:** HP 55 | Speed 130 | Damage 8 | PATROL_CHASE

### Zombie-Hausmeister
**Resource:** `resources/enemies/02_server_room/sr_janitor_data.tres`
**Stats:** HP 55 | Speed 55 | Damage 9 | PATROL_CHASE

### Kabel-Techniker
**Resource:** `resources/enemies/02_server_room/sr_kabelmann_data.tres`
**Stats:** HP 35 | Speed 80 | Damage 7 | PATROL_CHASE

### Garbage-Collector
**Resource:** `resources/enemies/02_server_room/sr_garbage_collector_data.tres`
**Stats:** HP 65 | Speed 90 | Damage 5 | SUPPORT

### Data-Wraith
**Resource:** `resources/enemies/02_server_room/sr_data_wraith_data.tres`
**Stats:** HP 40 | Speed 140 | Damage 18 | PATROL_CHASE

### Packet-Sniffer
**Resource:** `resources/enemies/02_server_room/sr_packet_sniffer_data.tres`
**Stats:** HP 50 | Speed 100 | Damage 12 | RANGED_BURST

### Stack-Overflow
**Resource:** `resources/enemies/02_server_room/sr_stack_overflow_data.tres`
**Stats:** HP 120 | Speed 70 | Damage 25 | TANK_SHIELD

### I/O-Warden
**Resource:** `resources/enemies/02_server_room/sr_io_warden_data.tres`
**Stats:** HP 90 | Speed 60 | Damage 15 | TANK_SHIELD

### Kernel-Crasher
**Resource:** `resources/enemies/02_server_room/sr_kernel_crasher_data.tres`
**Stats:** HP 150 | Speed 50 | Damage 35 | TANK_SHIELD


## Biome 03 — CEO Penthouse


Notable enemies include:
- **CEO-Bodyguard** (HP 250, speed 120, damage 40, TANK) — Elite melee guard
- **Tax-Evader** (HP 65, speed 155, damage 18) — Fast hit-and-run
- **Golden-Handshake Bot** (HP 150, speed 120, damage 20, TANK) — Armored enforcer
- **Shareholder-Sentinel** (HP 70, speed 100, damage 30, RANGED) — High-damage ranged
- **Lobbyist-Laser** (HP 120, speed 95, damage 28, RANGED)
- **Board-Member** (HP 400, speed 60, damage 35, TANK) — Heavy tank
- **Kellner** (HP 22, speed 135, damage 7) — Fast weak fodder


## Biome 04 — Kantine


> **Design-Entscheidung (2026-06-01) — Roster-Kuratierung.** Der ursprüngliche Über-Bestand
> von 28 Trash/Elite-Typen wurde auf ein kuratiertes **9 Trash + 3 Elite + 2 Boss** reduziert.
> Auswahlkriterien: dedizierte Sprite-Art vorhanden + Archetyp-Abdeckung (Tank / Projektil /
> Melee-Chaser / Suicide) in beiden Klassen. `kt_microwave_mimic` wurde dabei zum **Suicider**
> umgebaut (überhitzt → explodiert, `enemy_suicide.gd`). 16 Typen ohne Art/Profil wurden komplett
> entfernt (Scene + .tres + Spawn-Ref + CSV).

**Trash (9):**
- **Meat-Grinder Mk.I** / **Metzger-Koch** / **Dish-Washer** — Melee Chaser (PATROL_CHASE)
- **Slicer-Drone** / **Pest-Control Bot** — Projektil (RANGED_BURST)
- **Spoon-Striker** — Tank (TANK_SHIELD)
- **Microwave-Mimic** — Suicide (SUICIDE, Radius 60 / 20 DMG)
- **Bewertungs-Bot** (`kantine_bewertungs_bot.gd`) — Tank/Support, 0.4× incoming für Verbündete in 200px
- **Tablett-Träger** (`kantine_tablett_traeger.gd`, WANDER_SPEED 110) — Swarm-Melee, Kontakt → 8 Tabletts je 10 DMG

**Elite (3, selten ab 90s):**
- **Chef-Automaton** (`kt_chef_automaton`, HP 260) — Tank-Elite (TANK_SHIELD)
- **Kantinen-Koch** (`kantine_koch.gd`, HP 124) — Ranged-Elite, wirft `KantineSuppenterrine` alle 3.5s (1.75s Rage <30% HP)
- **Reinigungskraft** (`kantine_reinigungskraft.gd`, HP 169) — Melee-Elite, Wischzonen + Rage 8s (Slam 35 DMG); CONFUSED leitet Targeting auf Chefkoch um

**Entfernt (16):** Zombie-Koch, Freezer-Ghost, Vending-Vanguard, Bento-Bot, Burnout-Manager,
Kettensägen-Koch, Condiment-Crusader, Dumbwaiter-Drone, Fork-Fiend, Kitchen-Mascot, Mail-Drohne,
Napkin-Nimble, Nutrient-Enforcer, Salad-Tosser, Schild-Trooper, Steam-Vent Specter.


## Biome 05 — FleshTek Lab


Notable enemies:
- **Projektmanager** (`ft_projektmanager.gd`) — Aura 200px: +25% speed, +20% outgoing damage to nearby enemies
- **Debugger** (`ft_debugger.gd`) — One-time revive at 50% HP after 1.5s death delay
- **Umstrukturierung** (`ft_umstrukturierung.gd`) — On death, spawns N smaller copies
- **Biomasse-Blob** (`ft_biomasse_blob.gd`) — 2-hit shield before taking HP damage; shield break causes stun; regenerates after 8s
- **Revisions-Loop** (`ft_revisions_loop.gd`) — Observes kills, after 4s reanimates the best-stat corpse at 40% HP (once per instance)
- **Autonomer Arm** (`ft_autonomer_arm.gd`) — Basic chase enemy


## Biome 07 — Fleshtek Outpost (Außenposten)


### Der Forscher (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_forscher_data.tres`
**Script:** `scripts/enemies/ft_o_forscher.gd`
**Stats:** HP 130 | Speed 95 | Damage 16 | RANGED_BURST | Range 280 | Cooldown 2.0s | XP 10
**AI:** Ranged attacker, hält Distanz.

### Die Überwachungsdrohne (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_drohne_data.tres`
**Script:** `scripts/enemies/ft_o_drohne.gd`
**Stats:** HP 60 | Speed 155 | Damage 14 | RANGED_BURST | Range 340 | Cooldown 1.8s | XP 6
**AI:** Schneller Ranged-Angreifer, fragil.

### Der Kortex-Glob (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_kortex_glob_data.tres`
**Script:** `scripts/enemies/ft_o_kortex_glob.gd`
**Stats:** HP 300 | Speed 65 | Damage 28 | PATROL_CHASE | XP 14
**Mechanics:** Schild absorbiert 3 Treffer → 1.8s Stun. Regeneriert nach 10s.

### Die Synapse-Spinne (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_synapse_spinne_data.tres`
**Script:** `scripts/enemies/ft_o_synapse_spinne.gd`
**Stats:** HP 95 | Speed 125 | Damage 20 | PATROL_CHASE | XP 9
**Mechanics:** Tod → spawnt 2× Überwachungsdrohne.

### Der Bohr-Läufer (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_bohr_laeufer_data.tres`
**Script:** `scripts/enemies/ft_o_bohr_laeufer.gd`
**Stats:** HP 70 | Speed 155 | Damage 22 | PATROL_CHASE | XP 8
**Mechanics:** Enrage bei ≤25% HP → Geschwindigkeit ×2.0, roter Tint.

### Das Testsubjekt (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_testsubjekt_data.tres`
**Script:** `scripts/enemies/ft_o_testsubjekt.gd`
**Stats:** HP 380 | Speed 50 | Damage 35 | PATROL_CHASE | XP 18
**AI:** Langsamer Melee-Tank, kein Special.


## Biome 06 — Recycling (Die Papierlosen)


### Ausgestossener
**Resource:** `resources/enemies/06_recycling/pl_ausgestossener_data.tres`
**Stats:** HP 28 | Speed 155 | Damage 8 | PATROL_CHASE

### Flickmacher
**Resource:** `resources/enemies/06_recycling/pl_flickmacher_data.tres`
**Script:** `scripts/enemies/pl_flickmacher.gd`
**Stats:** HP 50 | Speed 85 | Damage 6
**AI:** Heal-state support enemy.

### Schrottsammler
**Resource:** `resources/enemies/06_recycling/pl_schrottsammler_data.tres`
**Script:** `scripts/enemies/pl_schrottsammler.gd`
**Stats:** HP 38 | Speed 110 | Damage 10 | RANGED_BURST
**AI:** Panics at 50% HP (speed ×1.8 for 3s).


## Biome 08 — Gym (Fitnessstudio)


Notable enemies:
- **Cardio-Zombie** (`gy_cardio_zombie.gd`, speed 56) — slow chase
- **Treadmill-Victim** (`gy_treadmill_victim.gd`, speed 143) — fast chase
- **CrossFit-Fanatiker** (`gy_crossfit_fanatic.gd`, speed 131) — burst damage (240 over 0.5s, 3s cooldown)
- **Dumbbell-Tosser** (`gy_dumbbell_tosser.gd`) — Kiting, 22 damage, 2.5s cooldown
- **Mirror-Klon** (`gy_mirror_clone.gd`, speed 101) — On first death: splits into 2 clones at 50 HP each
- **Sauna-Ghost** (`gy_sauna_ghost.gd`, speed 98) — Heat damage aura: 6 DPS in 60px every 1.5s
- **Supplement-Seller** (`gy_supplement_seller.gd`) — Heals allies 20 HP every 3s in 200px radius
- **Yoga-Irrer** (`gy_yoga_weirdo.gd`, speed 109) — Dodge teleport every 4s, 130px
- **Protein-Shaker** (`gym_protein_shaker.gd`) — Rush 150 speed. On death or BURNING: explosion 50 damage (120/240px), leaves GymPerfZone
- **Personal Trainer** (`gym_personal_trainer.gd`) — Aura: +25% speed, +15% damage to allies. BURNING disables bands for 4s
- **KPI-Monster** (`gym_kpi_monster.gd`) — Quarterly evolution every 30s: Q1→Q4 (HP 200→800, scaling speed/damage/size). Q4: shockwave steps
- **Spinning-Klasse** (`gym_spinning_klasse.gd`) — Single HP pool, 5 "bikes" in orbit. Contact 45 damage, KB 300. FROZEN stops orbit
- **Betriebsprüfer** (`gym_betriebspruefer.gd`) — Scrap drain (5→10), Nachforderung buffs enemies +20% damage for 5s. Melee 40 + stun 1.5s
- **Aktionär** (`gym_aktionaer.gd`) — Stationary (1500 HP). Every 15s: marks target for +30% incoming damage for 5s


## Biome 09 — Cloud (Datenstrom)


### Datenpaket
**Resource:** `resources/enemies/09_cloud/ds_datenpaket_data.tres`
**Script:** `scripts/enemies/ds_datenpaket.gd`
**Stats:** HP 22 | Speed 175 | Damage 9 | RANGED_BURST

### Korrumpiertes Protokoll
**Script:** `scripts/enemies/ds_korrumpiert.gd`
**Stats:** HP 55 | Speed 100 | Damage 14
**AI:** Below 35% HP: speed ×2.5, outgoing damage ×1.5.

### System-Integrität
**Script:** `scripts/enemies/ds_integritaet.gd`
**Stats:** HP 70 | Speed 65 | Damage 5
**AI:** Pulse every 1.5s: −30% incoming damage for neighbors in 220px radius.


## Shared / Cross-Biome Bosses


### Der Server
**Resource:** `resources/enemies/shared/der_server_data.tres`
**Script:** `scripts/enemies/der_server_boss.gd`
**Stats:** HP 8000 | Speed 80 | Damage 20
**Mechanics:** 3 phases: Salvo, Glitch-Teleport, Ring, Minions. "Überlast" mode: invulnerable + speed 3.5× + Datenstrom. HP scales with MetaProgression sum.

### Fleischwolf-KI
**Resource:** `resources/enemies/shared/fleischwolf_ki_data.tres`
**Script:** `scripts/enemies/fleischwolf_ki.gd`
**Stats:** HP 5000 | Speed 130 | Damage 18
**Mechanics:** 3 phases. Phase 2: spawns office enemies + salvo + ring. "Überlast": invulnerable + speed boost. Contact hitbox fallback: 18 damage.

---

---

## GDD v4 — 4. Enemy Design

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


---

## NotebookLM Briefing — Enemy Surface

#### Enemy Surface
The enemy set is broad and only partially normalized. Important patterns:

- office enemies often satirize clerical roles and workplace tools
- later biomes increasingly abstract the corporation into systems, biotech, or data constructs
- some enemies have fully wired scene+script combinations
- some enemies exist as resource definitions with no scene currently assigned

This means enemy completeness is not uniform. The live worktree contains both implemented enemies and design-facing resource inventory.


---

## Enemy Reorganization Mapping

### Enemy Reorganization Mapping

<details><summary>Sources</summary>

- `.claude/ENEMY_REORG_MAPPING.md`

</details>

Erstellt: 2026-03-31
Status: Dokumentation vor Umsetzung

#### Aktueller Stand

- **129 .tscn** in `scenes/enemies/` (flach)
- **125 .tres** in `resources/enemies/` (flach)
- **Zielordner existieren bereits** (Step 1 abgeschlossen):
  - `scenes/enemies/{01_office, 02_server_room, 03_ceo, 04_cafeteria, 05_fleshtek_lab, 06_papierlosen, 08_gym, 09_cloud, shared}/`
  - `resources/enemies/{01_office, 02_server_room, 03_ceo, 04_cafeteria, 05_fleshtek_lab, 06_papierlosen, 08_gym, 09_cloud, shared}/`

#### Mismatches (bekannt)

##### .tres ohne passende .tscn (Boss-Daten mit anderem Dateinamen)
| .tres | Vermutung |
|-------|-----------|
| `betriebsrat_member_data.tres` | betriebsrat_boss.tscn (Boss = 05_fleshtek_lab) |
| `der_server_data.tres` | der_server_boss.tscn (Boss = shared) |
| `gym_aktionaer_data.tres` | die_ago_boss.tscn? (Boss = 08_gym) |
| `gym_fitnessinstruktor_data.tres` | der_fitnessinstruktor_boss.tscn (Boss = 08_gym) |
| `kantine_chefkoch_data.tres` | der_chefkoch_boss.tscn (Boss = 04_cafeteria) |
| `pl_aktenvernichter_data.tres` | pl_aktenvernichter_boss.tscn (Boss = 06_papierlosen) |
| `pl_schrottgolem_data.tres` | pl_schrottgolem_boss.tscn (Boss = 06_papierlosen) |

##### .tscn ohne passende .tres (Bosse/Spezialeinheiten)
| .tscn | Anmerkung |
|-------|-----------|
| `ally_drone.tscn` | Weapon-Summon, kein Enemy-Data |
| `betriebsrat_boss.tscn` | Data = betriebsrat_member_data.tres |
| `der_chefkoch_boss.tscn` | Data = kantine_chefkoch_data.tres |
| `der_fitnessinstruktor_boss.tscn` | Data = gym_fitnessinstruktor_data.tres |
| `der_server_boss.tscn` | Data = der_server_data.tres |
| `die_ago_boss.tscn` | Data = gym_aktionaer_data.tres? |
| `gym_perf_zone.tscn` | Area-Effekt, kein Character |
| `hr_tribunal.tscn` | Evtl. eigene Logik ohne _data |
| `kantine_pfuetze.tscn` | Hazard, kein Character |
| `pl_aktenvernichter_boss.tscn` | Data = pl_aktenvernichter_data.tres |
| `pl_schrottgolem_boss.tscn` | Data = pl_schrottgolem_data.tres |

---

#### Biom-Mapping: Scenes (.tscn)

##### 01_office (Buerohoelle) — arena_main.gd
Geladen von: `scripts/arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `cubicle_drone.tscn` | arena_main, main |
| `spam_bot.tscn` | arena_main |
| `patch_tuesday.tscn` | arena_main, main |
| `firewall.tscn` | arena_main |
| `clipboard_karen.tscn` | arena_main |
| `corpo_agent.tscn` | arena_main |
| `corpo_drone.tscn` | arena_main |
| `hopper_zecke.tscn` | arena_main |
| `abteilungsleiter.tscn` | arena_main |
| `printer_jam.tscn` | arena_main |
| `floating_excel.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `compliance_officer.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `hr_manager.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `healbot_mkii.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `performance_reviewer.tscn` | (kein preload gefunden, aber Office-Enemy) |

##### 02_server_room (Server-Katakomben) — server_room_main.gd
Geladen von: `scripts/rooms/server_room_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `sr_bit_siphon.tscn` | server_room_main |
| `sr_logic_bomb.tscn` | server_room_main |
| `sr_data_wraith.tscn` | server_room_main |
| `sr_packet_sniffer.tscn` | server_room_main |
| `sr_io_warden.tscn` | server_room_main |
| `sr_bus_pirate.tscn` | server_room_main |
| `sr_stack_overflow.tscn` | server_room_main |
| `sr_garbage_collector.tscn` | server_room_main |
| `sr_kernel_crasher.tscn` | server_room_main |
| `sr_janitor.tscn` | (sr_-Prefix = server_room) |
| `sr_kabelarm.tscn` | (sr_-Prefix = server_room) |
| `sr_kabelmann.tscn` | (sr_-Prefix = server_room) |
| `sr_server_kopf.tscn` | (sr_-Prefix = server_room) |
| `sr_spider.tscn` | (sr_-Prefix = server_room) |
| `sr_update_runner.tscn` | (sr_-Prefix = server_room) |
| `boss_v2.tscn` | (Server Room Boss) |

##### 03_ceo (Penthouse-Etage) — ceo_arena_main.gd
Geladen von: `scripts/rooms/ceo_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ceo_exec_assistant.tscn` | ceo_arena_main |
| `ceo_portfolio.tscn` | ceo_arena_main |
| `ceo_shareholder.tscn` | ceo_arena_main |
| `ceo_hr_inquisitor.tscn` | ceo_arena_main |
| `ceo_luxury_drone.tscn` | ceo_arena_main |
| `ceo_bodyguard.tscn` | ceo_arena_main |
| `ceo_profit_prophet.tscn` | ceo_arena_main |
| `ceo_legal_droid.tscn` | ceo_arena_main |
| `ceo_board_member.tscn` | ceo_arena_main |
| `ceo_pr_proton.tscn` | ceo_arena_main |
| `ceo_lobbyist.tscn` | ceo_arena_main |
| `ceo_quarterly_reviewer.tscn` | ceo_arena_main |
| `ceo_golden_handshake.tscn` | ceo_arena_main |
| `ceo_tax_evader.tscn` | ceo_arena_main |
| `ceo_merger_megalith.tscn` | ceo_arena_main |
| `ceo_acquisition_ace.tscn` | ceo_arena_main |
| `ceo_corporate_espion.tscn` | ceo_arena_main |
| `ceo_boardroom_bouncer.tscn` | ceo_arena_main |
| `ceo_mech.tscn` | ceo_arena_main, arena_main |
| `ceo_megafon.tscn` | (ceo_-Prefix) |
| `ceo_kellner.tscn` | (ceo_-Prefix) |
| `ceo_schild_traeger.tscn` | (ceo_-Prefix) |
| `ceo_zigarre.tscn` | (ceo_-Prefix) |
| `hr_council_1.tscn` | (CEO-Biom Sub-Boss) |
| `hr_council_2.tscn` | (CEO-Biom Sub-Boss) |
| `hr_council_3.tscn` | (CEO-Biom Sub-Boss) |
| `hr_tribunal.tscn` | ceo_arena_main, arena_main, main |

##### 04_cafeteria — kantine_arena_main.gd
Geladen von: `scripts/rooms/kantine_arena_main.gd`

| Datei | Klasse | Preloaded in |
|-------|--------|-------------|
| `kt_meat_grinder.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_butcher.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_dish_washer.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_slicer_drone.tscn` | Trash (Projektil) | kantine_arena_main |
| `kt_pest_bot.tscn` | Trash (Projektil) | kantine_arena_main |
| `kt_spoon_striker.tscn` | Trash (Tank) | kantine_arena_main |
| `kt_microwave_mimic.tscn` | Trash (Suicide) | kantine_arena_main |
| `kantine_bewertungs_bot.tscn` | Trash (Named) | kantine_arena_main |
| `kantine_tablett_traeger.tscn` | Trash (Named) | kantine_arena_main |
| `kt_chef_automaton.tscn` | Elite (Tank) | kantine_arena_main |
| `kantine_koch.tscn` | Elite (Projektil) | kantine_arena_main |
| `kantine_reinigungskraft.tscn` | Elite (Melee) | kantine_arena_main |
| `kantine_pfuetze.tscn` | Hazard | (Kantine-Prefix) |
| `kantine_suppentopf_boss.tscn` | Boss | kantine_arena_main (BOSS_SCENE) |
| `der_chefkoch_boss.tscn` | Boss | kantine_arena_main |

##### 05_fleshtek_lab (FleshTek Labors) — fleshtek_arena_main.gd
Geladen von: `scripts/rooms/fleshtek_arena_main.gd` + `scripts/main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ft_umstrukturierung_gross.tscn` | fleshtek_arena_main, main |
| `ft_umstrukturierung_mittel.tscn` | fleshtek_arena_main, main |
| `ft_umstrukturierung_klein.tscn` | fleshtek_arena_main, main |
| `ft_debugger.tscn` | fleshtek_arena_main, main |
| `ft_projektmanager.tscn` | fleshtek_arena_main, main |
| `ft_biomasse_blob.tscn` | fleshtek_arena_main, main |
| `ft_revisions_loop.tscn` | fleshtek_arena_main, main |
| `ft_autonomer_arm.tscn` | (ft_-Prefix) |
| `ft_betriebsrat_fusion.tscn` | (ft_-Prefix) |
| `betriebsrat_boss.tscn` | fleshtek_arena_main (BOSS_SCENE), main |

##### 06_papierlosen (Die Papierlosen) — papierlosen_arena_main.gd
Geladen von: `scripts/rooms/papierlosen_arena_main.gd` + `scripts/main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `pl_ausgestossener.tscn` | papierlosen_arena_main, main |
| `pl_schrottsammler.tscn` | papierlosen_arena_main, main |
| `pl_flickmacher.tscn` | papierlosen_arena_main, main |
| `pl_schrottgolem_boss.tscn` | papierlosen_arena_main (MINIBOSS) |
| `pl_aktenvernichter_boss.tscn` | papierlosen_arena_main (BOSS) |

##### 08_gym (Firmenfitnessstudio) — gym_arena_main.gd
Geladen von: `scripts/rooms/gym_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `gy_treadmill_victim.tscn` | gym_arena_main |
| `gy_dumbbell_tosser.tscn` | gym_arena_main |
| `gy_cardio_zombie.tscn` | gym_arena_main |
| `gy_sauna_ghost.tscn` | gym_arena_main |
| `gy_crossfit_fanatic.tscn` | gym_arena_main |
| `gy_lockerroom_brute.tscn` | gym_arena_main |
| `gy_towel_whipper.tscn` | gym_arena_main |
| `gy_yoga_weirdo.tscn` | gym_arena_main |
| `gy_mirror_clone.tscn` | gym_arena_main |
| `gy_weight_lifter.tscn` | gym_arena_main |
| `gy_reception_drone.tscn` | gym_arena_main |
| `gy_supplement_seller.tscn` | gym_arena_main |
| `gym_personal_trainer.tscn` | gym_arena_main |
| `gym_spinning_klasse.tscn` | gym_arena_main |
| `gym_protein_shaker.tscn` | gym_arena_main |
| `gym_kpi_monster.tscn` | gym_arena_main |
| `gym_betriebspruefer.tscn` | gym_arena_main (BETRIEBSPRUEFER_SCENE) |
| `gym_perf_zone.tscn` | (Area-Effekt, Gym-Prefix) |
| `der_fitnessinstruktor_boss.tscn` | gym_arena_main (BOSS_SCENE) |
| `die_ago_boss.tscn` | gym_arena_main (AGO_SCENE) |

##### 09_cloud (Die Cloud) — cloud_arena_main.gd
Geladen von: `scripts/rooms/cloud_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ds_datenpaket.tscn` | cloud_arena_main, server_biome_arena_main, main |
| `ds_korrumpiert.tscn` | cloud_arena_main, server_biome_arena_main, main |
| `ds_integritaet.tscn` | cloud_arena_main, server_biome_arena_main, main |

##### shared (In mehreren Biomen verwendet)
| Datei | Verwendet in |
|-------|-------------|
| `ally_drone.tscn` | meeting_protokoll_weapon.gd (Weapon-Summon) |
| `der_server_boss.tscn` | server_biome_arena_main, cloud_arena_main, main |
| `fleischwolf_ki.tscn` | ceo_arena_main, arena_main, server_room_main |
| `hr_tribunal.tscn` | ceo_arena_main, arena_main, main |

---

#### Biom-Mapping: Resources (.tres)

Folgen dem gleichen Biom-Mapping wie .tscn (gleiches Prefix).
Zusätzlich die Mismatched-Boss-Daten:

| .tres | Zielordner |
|-------|-----------|
| `betriebsrat_member_data.tres` | 05_fleshtek_lab |
| `der_server_data.tres` | shared |
| `gym_aktionaer_data.tres` | 08_gym |
| `gym_fitnessinstruktor_data.tres` | 08_gym |
| `kantine_chefkoch_data.tres` | 04_cafeteria |
| `pl_aktenvernichter_data.tres` | 06_papierlosen |
| `pl_schrottgolem_data.tres` | 06_papierlosen |

---

#### Scripts die aktualisiert werden muessen (Preload-Pfade)

| Script | Anzahl Pfade | Biome referenziert |
|--------|-----------|--------------------|
| `scripts/arena_main.gd` | 13 | 01_office + shared |
| `scripts/main.gd` | 19 | 01_office, 05, 06, 09, shared |
| `scripts/rooms/server_room_main.gd` | 10 | 02_server_room + shared |
| `scripts/rooms/ceo_arena_main.gd` | 21 | 03_ceo + shared |
| `scripts/rooms/kantine_arena_main.gd` | 29 | 04_cafeteria |
| `scripts/rooms/fleshtek_arena_main.gd` | 8 | 05_fleshtek_lab |
| `scripts/rooms/papierlosen_arena_main.gd` | 5 | 06_papierlosen |
| `scripts/rooms/server_biome_arena_main.gd` | 4 | 09_cloud + shared |
| `scripts/rooms/gym_arena_main.gd` | 19 | 08_gym |
| `scripts/rooms/cloud_arena_main.gd` | 4 | 09_cloud + shared |
| `scripts/weapons/meeting_protokoll_weapon.gd` | 1 | shared |

**Total: ~133 preload()-Pfade in 11 Scripts**

---

#### Zusammenfassung Dateien pro Zielordner

| Zielordner | .tscn | .tres |
|------------|-------|-------|
| 01_office | 15 | 15 |
| 02_server_room | 16 | 15 |
| 03_ceo | 27 | 26 |
| 04_cafeteria | 30 | 29 |
| 05_fleshtek_lab | 10 | 10 |
| 06_papierlosen | 5 | 5 |
| 08_gym | 20 | 18 |
| 09_cloud | 3 | 3 |
| shared | 3 | 4 |
| **Summe** | **129** | **125** |


---

## New Enemies — Expansion Pack

### MEAT MACHINE CYCLE — New Enemies (Expansion Pack)

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/new_enemies.md`

</details>

> **Source:** Consolidated from 'Pixel Art Prompter' and Sliced Assets (Serverroom, Kantine, CEO-Floor).  
> **Style:** Corporate Satire / Meat-Cyberpunk.  
> **Status:** Draft for Implementation.

---

#### 1. Serverroom — The Stacks (Biom 2)

*Setting: Deep within the cooling fans and cable-mess of MeatCorp™'s mainframe. Data is blood, and the server is hungry.*

##### 💾 Bit-Siphon
- **Sprite:** `Enemies1_grid_01.png`
- **Typ:** Ranged / Energy Drainer
- **Attacke Typ:** Tracking Beam
- **HP:** 45  
- **DMG:** 10 (per sec) + 10% Energy Drain  
- **Speed:** 110 px/s  
- **Special:** **Data Leech** — Every hit restores 2 HP to the Siphon and reduces player attack speed by 5% for 3s (stacks).

##### 💣 Logic-Bomb
- **Sprite:** `Enemies1_grid_02.png`
- **Typ:** Suicide / AoE
- **Attacke Typ:** Self-Destruct
- **HP:** 35  
- **DMG:** 45 (AoE)  
- **Speed:** 150 px/s  
- **Special:** **Segment Fault** — Leaves a high-voltage glitch zone for 4s that applies the "Corrupted" status.

##### 👻 Data-Wraith
- **Sprite:** `Enemies1_grid_03.png`
- **Typ:** Stealth / Assassin
- **Attacke Typ:** Melee Dash
- **HP:** 40  
- **DMG:** 18  
- **Speed:** 140 px/s  
- **Special:** **Ghost Protocol** — Becomes semi-transparent every 5s for 2s, ignoring the first hit received during this time.

##### 🐕 Packet-Sniffer
- **Sprite:** `Enemies1_grid_04.png`
- **Typ:** Ranged / Tracking
- **Attacke Typ:** Homing Projectile
- **HP:** 50  
- **DMG:** 12  
- **Speed:** 100 px/s  
- **Special:** **Deep Scan** — Projectiles reveal player position through walls for other enemies for 5s.

##### 🛡️ I/O Warden
- **Sprite:** `Enemies1_grid_05.png`
- **Typ:** Tank / Barrier
- **Attacke Typ:** Shield Bash
- **HP:** 90  
- **DMG:** 15  
- **Speed:** 60 px/s  
- **Special:** **Firewall Shield** — Frontal immunity to projectiles; reflects 20% of laser damage.

##### 🏴‍☠️ Bus-Pirate
- **Sprite:** `Enemies1_grid_06.png`
- **Typ:** Melee / Rusher
- **Attacke Typ:** Rapid Swings
- **HP:** 55  
- **DMG:** 8 (fast)  
- **Speed:** 130 px/s  
- **Special:** **Hijack** — Steals 5 Scrap from the player on the first successful hit (returned on death).

##### 📦 Stack-Overflow
- **Sprite:** `Enemies1_grid_07.png`
- **Typ:** Area Denial / Heavy
- **Attacke Typ:** Vertical Slam
- **HP:** 120  
- **DMG:** 25  
- **Speed:** 70 px/s  
- **Special:** **Memory Leak** — Slams the ground, releasing 4 projectiles in cardinal directions that leave slow-puddles.

##### 🧹 Garbage-Collector
- **Sprite:** `Enemies1_grid_08.png`
- **Typ:** Support / Scavenger
- **Attacke Typ:** Vacuum Pull
- **HP:** 65  
- **DMG:** 5  
- **Speed:** 90 px/s  
- **Special:** **Recycle** — Consumes nearby dead "Bit-Siphons" or "Logic-Bombs" to restore 20 HP and gain a temporary Damage-Buff.

##### 🔧 Kernel-Crasher
- **Sprite:** `Enemies1_grid_09.png`
- **Typ:** Heavy / Breaker
- **Attacke Typ:** Hammer Strike
- **HP:** 150  
- **DMG:** 35  
- **Speed:** 50 px/s  
- **Special:** **Hard Reset** — Strikes apply a brief 0.5s Silence, preventing player ability use.

---

#### 2. Kantine — The Processing Plant (Biom 1.5)

*Setting: Where the meat meets the machine. The food is questionable, the service is lethal.*

##### 🥩 Meat-Grinder Mk.I
- **Sprite:** `Kantine_Enemies_2_grid_01.png`
- **Typ:** Melee / Shredder
- **Attacke Typ:** Spinning Blades
- **HP:** 55  
- **DMG:** 12 (AoE)  
- **Speed:** 95 px/s  
- **Special:** **Visceral Spray** — Releases toxic meat-spray in a small radius when taking damage.

##### 🔪 Slicer-Drone
- **Sprite:** `Kantine_Enemies_2_grid_02.png`
- **Typ:** Ranged / Projectile
- **Attacke Typ:** Blade Throw
- **HP:** 35  
- **DMG:** 15  
- **Speed:** 125 px/s  
- **Special:** **Gordon's Fury** — Every 3rd blade is "Hot and Sharp," applying the "Burning" status.

##### 🥛 Nutrient-Enforcer
- **Sprite:** `Kantine_Enemies_2_grid_03.png`
- **Typ:** Support / Buffer
- **Attacke Typ:** Syringe Poke
- **HP:** 40  
- **DMG:** 6  
- **Speed:** 115 px/s  
- **Special:** **Mandatory Supplement** — Injects nearby allies with a stimulant, increasing their Speed by 20% for 5s.

##### 🧼 Dish-Washer (Lethal)
- **Sprite:** `Kantine_Enemies_2_grid_04.png`
- **Typ:** Area Denial
- **Attacke Typ:** Soap Splash / Steam
- **HP:** 75  
- **DMG:** 8 (DoT)  
- **Speed:** 80 px/s  
- **Special:** **Slippery Floor** — Leaves a detergent trail that increases player slide/reduces friction.

##### 👨‍🍳 Chef-Automaton
- **Sprite:** `Kantine_Enemies_2_grid_05.png`
- **Typ:** Heavy / Boss-lite
- **Attacke Typ:** Cleaver Throw / Slam
- **HP:** 200  
- **DMG:** 25  
- **Speed:** 85 px/s  
- **Special:** **Health Inspection** — Marks the player; marked player takes +15% damage from all Kantine enemies.

##### 🪳 Pest-Control Bot
- **Sprite:** `Kantine_Enemies_2_grid_06.png`
- **Typ:** Ranged / Toxic
- **Attacke Typ:** Gas Cloud
- **HP:** 45  
- **DMG:** 10 (DoT)  
- **Speed:** 105 px/s  
- **Special:** **Fumigation** — Releases a toxic cloud on death that lasts 6s.

##### ❄️ Freezer-Ghost
- **Sprite:** `Kantine_Enemies_2_grid_07.png`
- **Typ:** CC / Ranged
- **Attacke Typ:** Frost Bolt
- **HP:** 50  
- **DMG:** 12  
- **Speed:** 90 px/s  
- **Special:** **Deep Freeze** — Consecutive hits on the same player slow them down to a total freeze (Frozen status) for 1s.

##### 🍞 Microwave-Mimic
- **Sprite:** `Kantine_Enemies_2_grid_08.png`
- **Typ:** Ambush
- **Attacke Typ:** Surprise Bite / Radiation
- **HP:** 60  
- **DMG:** 20  
- **Speed:** 110 px/s (only when active)  
- **Special:** **BING!** — Stays dormant as a prop until the player comes close; then explodes with a radiation burst.

##### 🥤 Vending-Machine-Vanguard
- **Sprite:** `Kantine_Enemies_2_grid_09.png`
- **Typ:** Tank / Ranged
- **Attacke Typ:** Can Cannon
- **HP:** 120  
- **DMG:** 18  
- **Speed:** 50 px/s  
- **Special:** **Coin-Op Defense** — Gains 5 Armor for every 50 HP lost as it reinforces its chassis.

##### 🍱 Bento-Box Bot
- **Sprite:** `Kantine_Enemies_3_grid_01.png`
- **Typ:** Hybrid / Swarm
- **Attacke Typ:** Multiple small projectiles
- **HP:** 45  
- **DMG:** 4 (per projectile)  
- **Speed:** 110 px/s  
- **Special:** **Multi-Lunch** — Splits into 3 smaller "Snack-Bots" upon death (10 HP each).

##### 💨 Steam-Vent Specter
- **Sprite:** `Kantine_Enemies_3_grid_02.png`
- **Typ:** Ambush / CC
- **Attacke Typ:** Heat Wave
- **HP:** 55  
- **DMG:** 8 (AoE)  
- **Speed:** 150 px/s (only in steam)  
- **Special:** **Scaldhaz** — Makes the player "Overheated" for 3s, doubling dash cooldown.

##### 🍴 Fork-Fiend
- **Sprite:** `Kantine_Enemies_3_grid_03.png`
- **Typ:** Melee / Piercing
- **Attacke Typ:** Multi-Prong Stab
- **HP:** 40  
- **DMG:** 14  
- **Speed:** 140 px/s  
- **Special:** **Pronged Threat** — Every hit reduces player Armor by 2 (stays until room clear).

##### 🥄 Spoon-Striker
- **Sprite:** `Kantine_Enemies_3_grid_04.png`
- **Typ:** Melee / Heavy
- **Attacke Typ:** Scoop/Slam
- **HP:** 65  
- **DMG:** 22  
- **Speed:** 90 px/s  
- **Special:** **Scoop-up** — Short-range stun (0.4s) on horizontal slams as it "lifts" the player.

##### 🥫 Condiment-Crusader
- **Sprite:** `Kantine_Enemies_3_grid_05.png`
- **Typ:** Support / Debuffer
- **Attacke Typ:** Mustard Spray
- **HP:** 50  
- **DMG:** 5  
- **Speed:** 105 px/s  
- **Special:** **Too Spicy** — Sprays a blinding yellow liquid; reduces player sight range/light for 4s.

##### 🧻 Napkin-Nimble
- **Sprite:** `Kantine_Enemies_3_grid_06.png`
- **Typ:** Evasive / Ranged
- **Attacke Typ:** Paper Cut (Fast)
- **HP:** 30  
- **DMG:** 10  
- **Speed:** 160 px/s  
- **Special:** **Paper Trail** — Every dash leaves a 0.5s trail that blocks projectiles.

##### 📤 Dumbwaiter-Drone
- **Sprite:** `Kantine_Enemies_3_grid_07.png`
- **Typ:** Summoner
- **Attacke Typ:** Delivery Box (Heavy)
- **HP:** 80  
- **DMG:** 15  
- **Speed:** 100 px/s  
- **Special:** **Prime Service** — Spawns one "Cubicle Drone" every 10s (max 2).

##### 🥗 Salad-Tosser (Hazing)
- **Sprite:** `Kantine_Enemies_3_grid_08.png`
- **Typ:** Fast / Ranged
- **Attacke Typ:** Leaf Projectiles
- **HP:** 35  
- **DMG:** 10  
- **Speed:** 140 px/s  
- **Special:** **Dietary Supplement** — Hits have a 20% chance to reduce player damage by 5% for 4s.

##### 🤡 Kitchen-Mascot (Corrupted)
- **Sprite:** `Kantine_Enemies_3_grid_09.png`
- **Typ:** Heavy / Chaos
- **Attacke Typ:** Happy Meal Bomb
- **HP:** 180  
- **DMG:** 30  
- **Speed:** 80 px/s  
- **Special:** **Joyless Consumerism** — Laughs maniacally, pulsing a Glitch-zone that swaps WASD controls for 1s.

---

#### 3. CEO-Floor — The Penthouse (Biom 3)

*Setting: Golden halls, marble floors, and the smell of expensive printer ink and desperation. Only the elite (and their killers) survive here.*

##### 💼 Executive-Assistant (Combat Mod)
- **Sprite:** `CEO_Enemies1_grid_01.png`
- **Typ:** Ranged / Precise
- **Attacke Typ:** Laser Pointer / Briefcase Gun
- **HP:** 85  
- **DMG:** 22  
- **Speed:** 130 px/s  
- **Special:** **Priority Task** — Fires a high-precision beam that ignores the first 10 points of player Armor.

##### 📊 Portfolio-Protector
- **Sprite:** `CEO_Enemies1_grid_02.png`
- **Typ:** Shield / Support
- **Attacke Typ:** Shield Charge
- **HP:** 140  
- **DMG:** 18  
- **Speed:** 80 px/s  
- **Special:** **Asset Allocation** — Can link to a nearby ally, sharing 50% of the damage they take.

##### 👁️ Shareholder-Sentinel
- **Sprite:** `CEO_Enemies1_grid_03.png`
- **Typ:** Ranged / Surveillance
- **Attacke Typ:** Orbital Strike (Mini)
- **HP:** 70  
- **DMG:** 30  
- **Speed:** 100 px/s  
- **Special:** **Dividend Cut** — Its attacks reduce the player's Scrap-Gain by 50% for 10s on hit.

##### ⚖️ HR-Inquisitor
- **Sprite:** `CEO_Enemies1_grid_04.png`
- **Typ:** CC / Debuffer
- **Attacke Typ:** Stun Gavel / Paper Torrent
- **HP:** 95  
- **DMG:** 15  
- **Speed:** 110 px/s  
- **Special:** **Compliance Violation** — Hits apply a "Suspension" effect, reducing player Move Speed by -30% for 3s.

##### 🚁 Luxury-Drone
- **Sprite:** `CEO_Enemies1_grid_05.png`
- **Typ:** Fast / Ranged
- **Attacke Typ:** Champagne Corks (High Speed)
- **HP:** 60  
- **DMG:** 12  
- **Speed:** 180 px/s  
- **Special:** **Golden Parachute** — On death, drops a temporary "Gold" bubble that gives +10% Crit Chance for 5s.

##### 💂 CEO-Bodyguard
- **Sprite:** `CEO_Enemies1_grid_06.png`
- **Typ:** Elite Melee
- **Attacke Typ:** Power-Fist / Guard
- **HP:** 250  
- **DMG:** 40  
- **Speed:** 120 px/s  
- **Special:** **Vested Interest** — Goes into a rage state (Speed +50%) when it drops below 50% HP.

##### 👔 Profit-Prophet
- **Sprite:** `CEO_Enemies1_grid_07.png`
- **Typ:** Support / Buffer
- **Attacke Typ:** Motivational Shout (AoE)
- **HP:** 80  
- **DMG:** 5  
- **Speed:** 100 px/s  
- **Special:** **Quarterly Growth** — Heals all nearby allies for 5 HP/s for 4s (Cooldown: 12s).

##### 🤖 Legal-Dept. Droid
- **Sprite:** `CEO_Enemies1_grid_08.png`
- **Typ:** Ranged / Homing
- **Attacke Typ:** Red Tape (Binding)
- **HP:** 75  
- **DMG:** 10  
- **Speed:** 115 px/s  
- **Special:** **NDA** — Projectiles bind the player's Dash ability for 1.5s.

##### 💎 Board-Member Construct
- **Sprite:** `CEO_Enemies1_grid_09.png`
- **Typ:** Heavy Tank
- **Attacke Typ:** Crystal Shards / Gilded Slam
- **HP:** 400  
- **DMG:** 35  
- **Speed:** 60 px/s  
- **Special:** **Hostile Takeover** — Every 10s, it attempts to "buy" a nearby player-summon (if any), turning it against the player for 5s.

##### 📊 PR-Proton
- **Sprite:** `CEO_Enemies2_grid_01.png`
- **Typ:** Ranged / Illusion
- **Attacke Typ:** Narrative Shifting (Beams)
- **HP:** 85  
- **DMG:** 14  
- **Speed:** 110 px/s  
- **Special:** **Spin Doctor** — Creates 2 weak decoys of itself when first engaged.

##### 🏦 Lobbyist-Laser
- **Sprite:** `CEO_Enemies2_grid_02.png`
- **Typ:** Ranged / Heavy Beam
- **Attacke Typ:** Influence Line
- **HP:** 120  
- **DMG:** 28  
- **Speed:** 95 px/s  
- **Special:** **Regulatory Favor** — Beam goes through walls and gains 10% damage for each wall it passes through.

##### 🧐 Quarterly-Reviewer
- **Sprite:** `CEO_Enemies2_grid_03.png`
- **Typ:** CC / Support
- **Attacke Typ:** Flashlight Exam
- **HP:** 90  
- **DMG:** 8  
- **Speed:** 100 px/s  
- **Special:** **KPI Audit** — If the player hasn't moved 50px in the last 2s, they are hit with a 2s slow.

##### 🤝 Golden-Handshake Bot
- **Sprite:** `CEO_Enemies2_grid_04.png`
- **Typ:** Melee / Grappler
- **Attacke Typ:** Golden Handshake (Crush)
- **HP:** 150  
- **DMG:** 20  
- **Speed:** 120 px/s  
- **Special:** **Non-Compete Agreement** — Temporarily disables the player's Dash and Active Weapon for 1.5s on a successful grab.

##### 🥷 Tax-Evader (Stealth)
- **Sprite:** `CEO_Enemies2_grid_05.png`
- **Typ:** Assassin / Thief
- **Attacke Typ:** Ledger Slash (Bleed)
- **HP:** 65  
- **DMG:** 18  
- **Speed:** 155 px/s  
- **Special:** **Offshore Account** — Steals 20% of your current Scrap on hit; drops it plus 10% interest if killed within 10s.

##### 🏗️ Merger-Megalith
- **Sprite:** `CEO_Enemies2_grid_06.png`
- **Typ:** Heavy / Tank
- **Attacke Typ:** Structural Collapse
- **HP:** 300  
- **DMG:** 40  
- **Speed:** 45 px/s  
- **Special:** **Acquisition** — If a smaller enemy is nearby, the Megalith consumes it to heal 50 HP.

##### 🎯 Acquisition-Ace
- **Sprite:** `CEO_Enemies2_grid_07.png`
- **Typ:** Precision Ranged
- **Attacke Typ:** Signature Sniping
- **HP:** 80  
- **DMG:** 35  
- **Speed:** 130 px/s  
- **Special:** **Contractual Hit** — Marks a spot on the floor; after 1s, a high-damage lightning strike hits that spot.

##### 🕵️‍♂️ Corporate-Espion
- **Sprite:** `CEO_Enemies2_grid_08.png`
- **Typ:** Stealth / Sabotage
- **Attacke Typ:** Bug-Placement / EMP
- **HP:** 70  
- **DMG:** 12  
- **Speed:** 145 px/s  
- **Special:** **Data Breach** — Places a BUG on the player; the BUG deals 5 damage every time the player DASHES.

##### 🚪 Boardroom-Bouncer
- **Sprite:** `CEO_Enemies2_grid_09.png`
- **Typ:** Elite Tank / CC
- **Attacke Typ:** Security Sweep / Slam
- **HP:** 350  
- **DMG:** 30  
- **Speed:** 75 px/s  
- **Special:** **Denied Access** — Swings a golden velvet rope; hit players are pushed back 200px and stunned for 0.3s.

---

> *"MeatCorp™ reminds you: Every enemy is just an opportunity for optimization. Or a casualty in the next quarterly report."*

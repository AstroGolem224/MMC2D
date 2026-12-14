# Bosses


_Aggregated from Master_Compendium.md → Chapter 6 — Enemies & Bosses (boss + mini-boss entries only)._



## Biome 01 — Office (Büro)


### Printer Jam (Mini-Boss)
**Resource:** `resources/enemies/01_office/printer_jam_data.tres`
**Scene:** `scenes/enemies/01_office/printer_jam.tscn` / `printer_jam_boss.tscn`
**Script:** `scripts/enemies/printer_jam_boss.gd`
**Stats:** HP 320 | Speed 0 (stationary) | Damage 9.6 | Behavior: RANGED_BURST
**Boss Mechanics:** 3 phases of radial projectile bursts. Phase 1: 5 shots, Phase 2: 8 shots at 13 damage, Phase 3: 12 shots at 16 damage. Stationary turret boss. Fires `printer_jam_projectile.tscn`.

### HR Manager (Tribunal Member)
**Resource:** `resources/enemies/01_office/hr_manager_data.tres`
**Scene:** `scenes/enemies/01_office/hr_manager.tscn`
**Script:** `scripts/enemies/hr_manager.gd`
**Stats:** HP 600 | Speed 90 | Damage 8

### Compliance Officer (Tribunal Member)
**Resource:** `resources/enemies/01_office/compliance_officer_data.tres`
**Script:** `scripts/enemies/compliance_officer.gd`
**Stats:** HP 600 | Speed 80 | Damage 14
**Special:** While alive, grants 50% damage reduction to other tribunal members.

### Performance Reviewer (Tribunal Member)
**Resource:** `resources/enemies/01_office/performance_reviewer_data.tres`
**Script:** `scripts/enemies/performance_reviewer.gd`
**Stats:** HP 600 | Speed 100 | Damage 10
**AI:** Ranged DPS with 3-burst attack pattern.

### Der Abteilungsleiter (Boss)
**Resource:** `resources/enemies/01_office/abteilungsleiter_data.tres`
**Scene:** `scenes/enemies/01_office/abteilungsleiter_boss.tscn`
**Script:** `scripts/enemies/abteilungsleiter_boss.gd`
**Stats:** HP 240 | Speed 200 | Damage 12
**Boss Mechanics:** Multi-phase charge boss. Phase 1: chase at 110 speed. Phase 2 (60% HP): charge at 340 speed, spawns drones. Phase 3 (25% HP): charge at 480, spawns Corpo Agents. FROZEN status stops charges.

### HR-Tribunal (Boss)
**Scene:** `scenes/enemies/01_office/hr_tribunal.tscn` (via `scenes/enemies/03_ceo/hr_tribunal.tscn`)
**Script:** `scripts/enemies/hr_tribunal_boss.gd`
**Mechanics:** 3-member tribunal (HR Manager, Compliance Officer, Performance Reviewer). Each downed member revives after 10s at 30% HP. While Compliance Officer lives, others take 50% reduced damage. Second death during down-state prevents revive. Last member death triggers `EventBus.boss_died`.


## Biome 02 — Server Room


### Server Rack Bosses
Three variants of stationary rack bosses (`server_rack_boss.gd`):
- **Kühlsystem-Rack** (HP 350, stationary, damage 12) — Cryo rings, CryoHazardZone spawns, Cascade Phase 2. Has `revive_shield` mechanic.
- **Prozessor-Rack** (HP 450, speed 30, ranged burst)
- **Datenspeicher-Rack** (HP 600, stationary, damage 18)

### Das Hochspannungsrelais (Boss)
**Resource:** `resources/enemies/02_server_room/sr_relais_data.tres`
**Script:** `scripts/enemies/server_relais_boss.gd`
**Stats:** HP 3000 | Speed 95 | Damage 18
**Mechanics:** Lightning-arc teleport, surge attacks, Blackout Cascade in Phase 2. Optional `revive_shield` grants +20% HP once.

### Der Redundanzserver (Boss)
**Resource:** `resources/enemies/02_server_room/sr_redundanz_data.tres`
**Script:** `scripts/enemies/server_redundanz_boss.gd`
**Stats:** HP 2800 | Speed 55 | Damage 14
**Mechanics:** Salvos + minion spawns. Arena links a `revive_target` to another boss for shield mechanics.

### Mainframe-Cluster (Boss)
**Resource:** `resources/enemies/02_server_room/mainframe_cluster_data.tres`
**Script:** `scripts/enemies/mainframe_cluster_boss.gd`
**Stats:** HP 1400 | Speed 70 | Damage 14
**Mechanics:** Triple-burst rack attacks, spawns `ds_datenpaket` minions, Phase 3 rotating projectile ring.


## Biome 03 — CEO Penthouse


Notable enemies include:
- **CEO-Bodyguard** (HP 250, speed 120, damage 40, TANK) — Elite melee guard
- **Tax-Evader** (HP 65, speed 155, damage 18) — Fast hit-and-run
- **Golden-Handshake Bot** (HP 150, speed 120, damage 20, TANK) — Armored enforcer
- **Shareholder-Sentinel** (HP 70, speed 100, damage 30, RANGED) — High-damage ranged
- **Lobbyist-Laser** (HP 120, speed 95, damage 28, RANGED)
- **Board-Member** (HP 400, speed 60, damage 35, TANK) — Heavy tank
- **Kellner** (HP 22, speed 135, damage 7) — Fast weak fodder

### CEO-Mech (Boss)
**Script:** `scripts/enemies/ceo_mech.gd`
**Stats:** HP 800 | Speed 160 | Damage 18
**Boss Mechanics:** 3 phases. Laser sweep (LASER_DMG 18), projectile salvos, ground slam, drone spawns, aerial bombs (BOMB_DMG 30). Each phase escalates attack frequency and adds new abilities. Emits `phase_changed` signal.

### Board Member Construct (Boss)
**Resource:** `resources/enemies/03_ceo/board_member_construct_boss_data.tres`
**Script:** `scripts/enemies/board_member_construct_boss.gd`
**Stats:** HP 1600 | Speed 80 | Damage 28
**Mechanics:** At 50% HP, divides into a clone (`is_clone`). Original fires 6-way spread, clone fires 4-way. Only the original reports `boss_hp_changed`.

### Merger-Megalith (Boss)
**Resource:** `resources/enemies/03_ceo/merger_megalith_boss_data.tres`
**Script:** `scripts/enemies/merger_megalith_boss.gd`
**Stats:** HP 2000 | Speed 55 | Damage 30
**Mechanics:** Absorbs regular enemies within 160px, gaining +3% max HP per absorption. Charge attack + shockwave ring. Phase transitions at 60% and 25% HP.

### Reorg-Committee (Boss)
**Resource:** `resources/enemies/03_ceo/reorg_committee_boss_data.tres`
**Script:** `scripts/enemies/reorg_committee_boss.gd`
**Stats:** HP 1800 | Speed 85 | Damage 22
**Mechanics:** Rotates between TANK/HEALER/DPS roles every 8s (5s in Phase 2). Tank mode: 40% DR + charge. Healer: self-heal + entry spread. DPS: burst + Phase 3 rotating ring. Phases at 50% and 20% HP.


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

### Der Chefkoch (Boss)
**Script:** `scripts/enemies/der_chefkoch_boss.gd` + `kantine_chefkoch.gd`
**Stats:** Koch HP 600, plus Kessel (pot) as secondary target
**Mechanics:** Node2D with Koch + Kessel. Koch chases. `tagesmenü_ready` triggers: Kessel cooks a random enemy → 15s buff (+30% speed, +20% outgoing damage) for other enemies. Destroying Kessel triggers `enter_rage` (+60% speed, halved menu cooldown).

### Suppentopf-Ungetüm (Boss)
**Resource:** `resources/enemies/04_cafeteria/kantine_suppentopf_boss_data.tres`
**Script:** `scripts/enemies/kantine_suppentopf_boss.gd`
**Stats:** HP 3500
**Mechanics:** 3 phases: soup fan attacks, slam, carpet bombing, spawns Meat-Grinder minions with cap.


## Biome 05 — FleshTek Lab


Notable enemies:
- **Projektmanager** (`ft_projektmanager.gd`) — Aura 200px: +25% speed, +20% outgoing damage to nearby enemies
- **Debugger** (`ft_debugger.gd`) — One-time revive at 50% HP after 1.5s death delay
- **Umstrukturierung** (`ft_umstrukturierung.gd`) — On death, spawns N smaller copies
- **Biomasse-Blob** (`ft_biomasse_blob.gd`) — 2-hit shield before taking HP damage; shield break causes stun; regenerates after 8s
- **Revisions-Loop** (`ft_revisions_loop.gd`) — Observes kills, after 4s reanimates the best-stat corpse at 40% HP (once per instance)
- **Autonomer Arm** (`ft_autonomer_arm.gd`) — Basic chase enemy

### Betriebsrat (Boss)
**Script:** `scripts/enemies/betriebsrat_boss.gd`
**Mechanics:** 5× `BetriebsratMember`. 15s revive timer, 40% HP on revive. Every 20s: Tagesordnung (speaker rotation, others pause 1.5s). When 3+ permanently dead → triggers Fusion Phase.

### Betriebsrat Fusion (Boss Phase 3)
**Script:** `scripts/enemies/ft_betriebsrat_fusion.gd`
**Mechanics:** Chase + flesh/neuro rings + minion spawns. At 50% HP: Phase 2 with rotating fusion beams.

### Agile Transformation (Boss)
**Script:** `scripts/enemies/agile_transformation_boss.gd`
**Stats:** Chase 90 | Teleport + spread
**Mechanics:** Scope-Creep: gains −15% incoming damage per phase transition.

### Chief Wellbeing Officer (Boss)
**Script:** `scripts/enemies/chief_wellbeing_officer_boss.gd`
**Stats:** Chase 75
**Mechanics:** Toxic pool placement + spread. Phase 2+: heals from active pools.


## Biome 07 — Fleshtek Outpost (Außenposten)


### Chef-Biologin (Boss)
**Script:** `scripts/enemies/chef_biologin_boss.gd`
**Mechanics:** Tentacle sweep + blob spawns + tracking shot in Phase 3.

### R&D-Prototyp (Boss)
**Script:** `scripts/enemies/rnd_prototyp_boss.gd`
**Mechanics:** Trail pools (DoT), overclock bursts, Phase 3: permanent overclock + spread.

### Inkubator (Boss)
**Script:** `scripts/enemies/inkubator_boss.gd`
**Mechanics:** Stationary. Spawns blobs + arms. Rotating projectile shots.


## Biome 06 — Recycling (Die Papierlosen)


### Schrottgolem (Boss)
**Resource:** `resources/enemies/06_recycling/pl_schrottgolem_data.tres`
**Script:** `scripts/enemies/pl_schrottgolem_boss.gd`
**Stats:** HP 800 | Speed 55 | Damage 25
**Mechanics:** Slow chase, charge attack, ground slam (35 damage, 120px). On death: spawns 3× Schrottsammler.

### Aktenvernichter (Boss)
**Script:** `scripts/enemies/pl_aktenvernichter_boss.gd`
**Stats:** Chase 85→140 in Phase 2
**Mechanics:** Shred-burst attacks. Phase 2 spawns Flickmacher helpers.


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

### Der Fitnessinstruktor (Boss)
**Script:** `scripts/enemies/der_fitnessinstruktor_boss.gd` + `gym_fitnessinstruktor.gd`
**Stats:** HP 1200
**Mechanics:** CARDIO/MORPH/STRENGTH phase rotation. Kettlebell (22 damage), Groundwave (60 damage, 200px). Below 50% HP: faster phase transitions. MORPH phase: incoming damage ×2. Below 30% HP: MAXIMALPULS permanent phase.

### Gewichtheber (Boss)
**Script:** `scripts/enemies/gewichtheber_boss.gd`
**Stats:** HP 1800 | Chase 55→130
**Mechanics:** Slam chains, shockwaves at player footprint, contact 35 damage.

### Die AGO (Boss)
**Script:** `scripts/enemies/die_ago_boss.gd`
**Mechanics:** Manages 4× Aktionär sub-bosses. Spawns new sub-bosses at 60/75/30s intervals. "Goldene Aktie" on Aktionär death: remaining get HP×2, outgoing×1.5.


## Biome 09 — Cloud (Datenstrom)


### Die Korruption (Boss Phase 1)
**Resource:** `resources/enemies/09_cloud/server_cloud_boss_p1_data.tres`
**Script:** `scripts/enemies/server_cloud_boss_p1.gd`
**Stats:** HP 5000 | Speed 48 | Damage 22
**Mechanics:** Data-Stream attacks, Firewall-Laser, Corruption-Bomb, minion spawns. Emits `phase_transition_ready` on death → transitions to Phase 3.

### Das Void-Protokoll (Boss Phase 3)
**Resource:** `resources/enemies/09_cloud/server_cloud_boss_p3_data.tres`
**Script:** `scripts/enemies/server_cloud_boss_p3.gd`
**Stats:** HP 7500 | Speed 30 | Damage 30
**Mechanics:** Void-Cascade, Void-Beam, Blackout (fullscreen + AoEs), minion spawns. "Reality Collapse" at Phase 2 (50% HP): slow + %max_hp damage.


## Shared / Cross-Biome Bosses


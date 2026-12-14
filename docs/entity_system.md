# Entity Data System

**Stand:** 2026-05-11  
**Status:** Aktiv  

---

## Überblick

Das Entity Data System ist die einzige Quelle der Wahrheit für alle Spieler-Charaktere, Gegner und Bosse in MMC. Drei CSV-Dateien definieren sämtliche Werte; Python-Tooling generiert daraus Godot-`.tres`-Ressourcen und einen HTML-Viewer für Balance-Reviews.

```
data/characters.csv
data/enemies.csv          ← kanonisch
data/bosses.csv

tools/import_entity_data.py  →  meat-machine-cycle/resources/{characters,enemies,bosses}/**_data.tres
tools/generate_html.py       →  docs/entities.html
```

**Regel:** CSV editieren, dann beide Tools ausführen, dann committen.  
`.tres`-Dateien sind generierte Artefakte — nie direkt im Editor editieren, ausser für Scene-Referenzen.

---

## Datenfluss

```
1. CSV bearbeiten (data/*.csv)
2. python tools/import_entity_data.py    → .tres neu schreiben
3. python tools/generate_html.py         → docs/entities.html
4. git add data/ docs/entities.html meat-machine-cycle/resources/
5. git commit
```

---

## CSV-Schema

### `data/characters.csv`

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| character_id | string | Eindeutiger Key |
| character_name | string | Anzeigename |
| max_health | int | |
| movement_speed | int | |
| base_damage | int | |
| pickup_radius | int | |
| crit_chance | float | 0.0–1.0 |
| crit_multiplier | float | |
| dodge_chance | float | 0.0–1.0 |
| armor | float | |
| passive_damage_mult | float | Default 1.0 |
| passive_luck | float | Default 0.0 |
| passive_xp_mult | float | Default 1.0 |
| passive_ability_id | string | Script-ID des passiven Effekts |
| starting_weapon_id | string | |
| preferred_tags | string | Pipe-separated Ints: `"0\|2"` |
| is_unlocked | bool | |
| unlock_requirement | string | leer = sofort verfügbar |
| scene_path | string | `res://scenes/characters/...` |
| spritesheet_path | string | |
| card_sprite_path | string | |
| sprite_hframes | int | |
| sprite_vframes | int | |
| sprite_total_frames | int | 0 = auto |
| description | string | |
| flavor_text | string | |

### `data/enemies.csv`

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| enemy_id | string | Eindeutiger Key |
| display_name | string | |
| zone | string | z.B. `01_office`, `08_gym` — bestimmt Unterordner |
| behavior_type | string | Siehe Behavior Types |
| max_health | float | |
| damage_on_contact | float | |
| move_speed | float | |
| attack_range | float | |
| attack_cooldown | float | |
| experience_value | int | |
| loot_weight | float | |
| scene_path | string | optional — `res://scenes/enemies/<zone>/<id>.tscn` |
| projectile_scene_path | string | optional |
| heal_amount | float | SUPPORT |
| heal_radius | float | SUPPORT |
| heal_cooldown | float | SUPPORT |
| burst_count | int | RANGED_BURST |
| burst_interval | float | RANGED_BURST — Abstand zwischen Salven-Schüssen |
| projectile_speed | float | RANGED_BURST |
| shield_hp | float | TANK_SHIELD |
| suicide_radius | float | SUICIDE |
| suicide_damage | float | SUICIDE |
| description | string | Doku/Flavour |
| spec_stats | string | Doku — Entity-Bible-Referenzwerte |
| is_elite | bool (`true`/leer) | Elite-Flag (Death-VFX, Indikator etc.) |

> **CSV = Single Source of Truth fürs Balancing.** Editieren → `python3 tools/import_entity_data.py` regeneriert `resources/enemies/<zone>/<id>_data.tres`. HP, Kontaktschaden, Speed, Reichweite, Cooldown, Heal, Suicide kommen zur Laufzeit aus `enemy_data`. Kontakt-Hitbox-Schaden wird zentral in `EnemyBase._ready()` aus `enemy_data.damage_on_contact` gesetzt. Mechanik-„Form"-Werte (Phasen-Ratios, Burst-Dauer, Aura-%, Stun-Dauer) bleiben Script-Konstanten.

### `data/bosses.csv`

Alle Spalten aus `enemies.csv`, plus:

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| boss_phase | int | 1, 2 oder 3 |
| phase_count | int | Gesamtzahl Phasen |
| enrage_hp_threshold | float | HP-Prozent für Enrage (z.B. `0.3`) |
| enrage_speed_mult | float | |
| enrage_damage_mult | float | |
| special_ability_ids | string | Pipe-separated |
| intro_dialog_id | string | optional |
| death_dialog_id | string | optional |

---

## Behavior Types

| Typ | Beschreibung |
|-----|--------------|
| `PATROL_CHASE` | Patrouilliert, verfolgt Spieler bei Detection |
| `RANGED_BURST` | Bleibt auf Distanz, feuert in Salven |
| `TANK_SHIELD` | Langsam, hoher Schaden, optionaler Schild-HP-Wert |
| `SUPPORT` | Heilt Verbündete in Radius |
| `SUICIDE` | Rennt auf Spieler zu, explodiert bei Kontakt |

---

## Biom HP-Skalierung (Trash-Mobs)

Die effektive HP eines Gegners ist **einmal** zentral skaliert (in `EnemyBase._ready()`
via `set_max_hp`):

```
HP_effektiv = enemy_data.max_health × enemy_hp_multiplier
enemy_hp_multiplier = arena_scale × diff_mult × enemy_hp_arena_factor × BALANCE_ENEMY_THREAT_MULT
arena_scale       = 1 + arena_index × 0.25      (arena_index = Kampagnen-Position 0…8)
enemy_hp_arena_factor      = 1.2                 (balance_config.gd)
BALANCE_ENEMY_THREAT_MULT  = 0.9                 (balance_config.gd)
diff_mult         = [EASY 0.675, NORMAL 0.9, HARD 1.35, INSANE 1.8]
```

> **Kein Doppel-Faktor.** Die früheren `hc.max_hp *= enemy_hp_multiplier`-Zeilen in den
> Arena-Spawn-Funktionen waren toter Code (liefen vor `add_child`, von `set_max_hp`
> überschrieben) und wurden 2026-06-14 entfernt. Skalierung passiert ausschließlich zentral.

**Kampagnen-Reihenfolge** (≠ Zonen-Nummer! `campaign_data.json`):

| Pos (arena_index) | Biom | mult @NORMAL |
|---|---|---|
| 0 | Büro (zone 01) | 0.97× |
| 1 | Server-Katakomben (02) | 1.22× |
| 2 | CEO-Penthouse (03) | 1.46× |
| 3 | Kantine (04) | 1.70× |
| 4 | Recycling (zone **06**) | 1.94× |
| 5 | FleshTek-Labor (zone **05**) | 2.19× |
| 6 | Außenstelle (07) | 2.43× |
| 7 | Fitnessstudio (08) | 2.67× |
| 8 | Cloud (09) | 2.92× |

### Geglättete Schwierigkeitskurve (Stand 2026-06-14)

Maß: Treffer bis Tod des **Median-Gegners** mit frischem Klaus (Toaster Arm = 5
Schaden/Treffer, NORMAL, keine Upgrades). Per-Biom wurde die Basis-HP aller
Nicht-Boss-Gegner (Trash + Elites) uniform skaliert, sodass der Median linear
ansteigt — Biom 1 unverändert, Biom 9 = 20 Treffer (Stand 2026-06-14):

| Biom | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| Treffer→Tod | 7 | 9 | 11 | 12 | 14 | 16 | 17 | 19 | ~20 |

Intra-Biom-Varianz bleibt erhalten (Tanks zäher als Swarmer). **Bosse** sind von
dieser Skalierung ausgenommen (separat getunt). Basis-HP wird über `data/enemies.csv`
gepflegt — kein Code-Eingriff fürs Balancing nötig.

---

## Boss HP Ranges (Stand 2026-05-11)

| Biom | Zone | Bosse | HP-Bereich |
|------|------|-------|-----------|
| 1 | `01_office` | 3 | 3 000 – 4 500 |
| 2 | `02_server_room` | 3 | 7 200 – 9 000 |
| 3 | `03_ceo` | 3 | 4 800 – 18 000 |
| 4 | `04_cafeteria` | 2 | 8 000 – 10 000 |
| 5 | `05_fleshtek_lab` | 3 | 7 500 – 12 000 |
| 6 | `06_recycling` | 3 | 7 500 – 12 000 |
| 7 | `07_fleshtek_outpost` | 3 | 7 500 – 12 000 |
| 8 | `08_gym` | 3 | 10 000 – 15 000 |
| 9 | `09_cloud` | 2 | 15 000 – 22 500 |

---

## Entity-Tabellen

### Charaktere (13)

| ID | Name | HP | SPD | Crit | Dodge |
|----|------|----|-----|------|-------|
| albune | Albune | – | – | – | – |
| carmen | Carmen | – | – | – | – |
| dr_fleisch | Dr. Fleisch | – | – | – | – |
| ingrid | Ingrid | – | – | – | – |
| jurgen | Jurgen | – | – | – | – |
| klaus | Klaus | – | – | – | – |
| kosta | Kosta | – | – | – | – |
| maxim | Maxim | – | – | – | – |
| null | Null | – | – | – | – |
| robert | Robert | – | – | – | – |
| roxy | Roxy | – | – | – | – |
| sabine | Sabine | – | – | – | – |
| unit_404 | Unit 404 | – | – | – | – |

*(Werte siehe `data/characters.csv` oder `docs/entities.html` → Charaktere-Tab)*

---

### Trash-Mobs nach Biom

#### 01_office (12 Enemies, HP 20–600)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| abteilungsleiter | Der Abteilungsleiter | PATROL_CHASE | 240 | 200 | 12 |
| clipboard_karen | Clipboard Karen | SUPPORT | 44 | 100 | 6 |
| compliance_officer | Compliance Officer | PATROL_CHASE | 600 | 80 | 14 |
| corpo_agent | Corpo Agent | RANGED_BURST | 40 | 130 | 10 |
| corpo_drone | Corpo-Drone | PATROL_CHASE | 20 | 165 | 6 |
| cubicle_drone | Cubicle Drone | PATROL_CHASE | 30 | 120 | 8 |
| firewall | Firewall | TANK_SHIELD | 72 | 50 | 12 |
| hr_manager | HR Manager | PATROL_CHASE | 600 | 90 | 8 |
| patch_tuesday | Patch Tuesday | SUICIDE | 20 | 140 | 32 |
| performance_reviewer | Performance Reviewer | PATROL_CHASE | 600 | 100 | 10 |
| printer_jam_small | Printer Jam (Mini) | RANGED_BURST | 400 | 0 | 10 |
| spam_bot | Spam Bot | RANGED_BURST | 30 | 90 | 8 |

#### 02_server_room (9 Enemies, HP 38–165)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| sr_bit_siphon | Bit-Siphon | RANGED_BURST | 50 | 110 | 12 |
| sr_bus_pirate | Bus-Pirate | PATROL_CHASE | 61 | 130 | 10 |
| sr_data_wraith | Data-Wraith | PATROL_CHASE | 44 | 140 | 22 |
| sr_garbage_collector | Garbage-Collector | SUPPORT | 72 | 90 | 6 |
| sr_io_warden | I/O-Warden | TANK_SHIELD | 99 | 60 | 19 |
| sr_kernel_crasher | Kernel-Crasher | TANK_SHIELD | 165 | 50 | 44 |
| sr_logic_bomb | Logic-Bomb | SUICIDE | 38 | 150 | 56 |
| sr_packet_sniffer | Packet-Sniffer | RANGED_BURST | 55 | 100 | 15 |
| sr_stack_overflow | Stack-Overflow | TANK_SHIELD | 132 | 70 | 31 |

#### 03_ceo (17 Enemies, HP 72–420)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| ceo_acquisition_ace | Acquisition-Ace | RANGED_BURST | 96 | 130 | 35 |
| ceo_boardroom_bouncer | Boardroom-Bouncer | TANK_SHIELD | 420 | 75 | 30 |
| ceo_bodyguard | CEO-Bodyguard | TANK_SHIELD | 300 | 120 | 40 |
| ceo_corporate_espion | Corporate-Espion | PATROL_CHASE | 84 | 145 | 12 |
| ceo_exec_assistant | Executive-Assistant | RANGED_BURST | 102 | 130 | 22 |
| ceo_golden_handshake | Golden-Handshake Bot | TANK_SHIELD | 180 | 120 | 20 |
| ceo_hr_inquisitor | HR-Inquisitor | PATROL_CHASE | 114 | 110 | 15 |
| ceo_kapitalblock | Der Kapitalblock | RANGED_BURST | 384 | 42 | 30 |
| ceo_legal_droid | Legal-Dept. Droid | RANGED_BURST | 90 | 115 | 10 |
| ceo_lobbyist | Lobbyist-Laser | RANGED_BURST | 144 | 95 | 28 |
| ceo_luxury_drone | Luxury-Drone | RANGED_BURST | 72 | 180 | 12 |
| ceo_portfolio | Portfolio-Protector | TANK_SHIELD | 168 | 80 | 18 |
| ceo_pr_proton | PR-Proton | RANGED_BURST | 102 | 110 | 14 |
| ceo_profit_prophet | Profit-Prophet | SUPPORT | 96 | 100 | 5 |
| ceo_quarterly_reviewer | Quarterly-Reviewer | PATROL_CHASE | 108 | 100 | 8 |
| ceo_shareholder | Shareholder-Sentinel | RANGED_BURST | 84 | 100 | 30 |
| ceo_tax_evader | Tax-Evader | PATROL_CHASE | 78 | 155 | 18 |

#### 04_cafeteria (12 Enemies — 9 Trash + 3 Elite, HP 39–260)

Kuratiertes Roster (2026-06-01). Klasse: T = Trash, E = Elite.

| ID | Name | Klasse | Typ | HP | SPD | DMG |
|----|------|--------|-----|----|-----|-----|
| kt_meat_grinder | Meat-Grinder Mk.I | T | PATROL_CHASE | 72 | 95 | 12 |
| kt_butcher | Metzger-Koch | T | PATROL_CHASE | 78 | 65 | 13 |
| kt_dish_washer | Dish-Washer | T | PATROL_CHASE | 98 | 80 | 8 |
| kt_slicer_drone | Slicer-Drone | T | RANGED_BURST | 46 | 125 | 15 |
| kt_pest_bot | Pest-Control Bot | T | RANGED_BURST | 58 | 105 | 10 |
| kt_spoon_striker | Spoon-Striker | T | TANK_SHIELD | 84 | 90 | 22 |
| kt_microwave_mimic | Microwave-Mimic | T | SUICIDE | 78 | 110 | 20 |
| kantine_bewertungs_bot | Der Bewertungs-Bot | T | TANK_SHIELD | 78 | 110 | 0 |
| kantine_tablett_traeger | Der Tablett-Träger | T | PATROL_CHASE | 39 | 110 | 5 |
| kt_chef_automaton | Chef-Automaton | E | TANK_SHIELD | 260 | 85 | 25 |
| kantine_koch | Der Kantinen-Koch | E | RANGED_BURST | 124 | 70 | 12 |
| kantine_reinigungskraft | Die Reinigungskraft | E | PATROL_CHASE | 169 | 85 | 8 |

#### 05_fleshtek_lab (9 Enemies, HP 21–308)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| hopper_zecke | Hopper-Zecke | PATROL_CHASE | 35 | 175 | 9 |
| ft_autonomer_arm | Der Autonome Arm | RANGED_BURST | 133 | 180 | 14 |
| ft_biomasse_blob | Der Biomasse-Blob | PATROL_CHASE | 308 | 90 | 22 |
| ft_debugger | Der Debugger | RANGED_BURST | 63 | 130 | 12 |
| ft_projektmanager | Der Projektmanager | SUPPORT | 77 | 100 | 0 |
| ft_revisions_loop | Der Revisions-Loop | RANGED_BURST | 119 | 130 | 6 |
| ft_umstrukturierung_gross | Umstrukturierung (Groß) | PATROL_CHASE | 112 | 70 | 15 |
| ft_umstrukturierung_klein | Umstrukturierung (Klein) | PATROL_CHASE | 21 | 140 | 6 |
| ft_umstrukturierung_mittel | Umstrukturierung (Mittel) | PATROL_CHASE | 49 | 100 | 10 |

#### 06_recycling (3 Enemies, HP 42–75)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| pl_ausgestossener | Der Ausgestossene | PATROL_CHASE | 42 | 155 | 8 |
| pl_flickmacher | Der Flickmacher | PATROL_CHASE | 75 | 85 | 6 |
| pl_schrottsammler | Der Schrottsammler | RANGED_BURST | 57 | 110 | 10 |

#### 07_fleshtek_outpost (6 Enemies, HP 96–608)

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| ft_o_forscher | Der Forscher | RANGED_BURST | 208 | 95 | 16 |
| ft_o_drohne | Die Überwachungsdrohne | RANGED_BURST | 96 | 155 | 14 |
| ft_o_kortex_glob | Der Kortex-Glob | PATROL_CHASE | 480 | 65 | 28 |
| ft_o_synapse_spinne | Die Synapse-Spinne | PATROL_CHASE | 152 | 125 | 20 |
| ft_o_bohr_laeufer | Der Bohr-Läufer | PATROL_CHASE | 112 | 155 | 22 |
| ft_o_testsubjekt | Das Testsubjekt | PATROL_CHASE | 608 | 50 | 35 |

#### 08_gym (19 Enemies, HP 120–400)

Min-Max normalisiert auf [120, 400]. gym_aktionaer und gym_fitnessinstruktor wurden explizit auf 400 gesetzt, bevor die Normalisierung lief.

| ID | Name | Typ | HP | SPD | DMG |
|----|------|-----|----|-----|-----|
| gy_cardio_zombie | Cardio-Zombie | PATROL_CHASE | 120 | 75 | 10 |
| gy_crossfit_fanatic | CrossFit-Fanatiker | PATROL_CHASE | 183 | 175 | 16 |
| gy_dumbbell_tosser | Der Hanteln-Werfer | RANGED_BURST | 237 | 95 | 22 |
| gy_lockerroom_brute | Der Umkleide-Bulle | TANK_SHIELD | 237 | 68 | 36 |
| gy_mirror_clone | Spiegel-Klon | PATROL_CHASE | 129 | 135 | 10 |
| gy_reception_drone | Empfangs-Drohne | RANGED_BURST | 147 | 115 | 14 |
| gy_sauna_ghost | Der Sauna-Geist | PATROL_CHASE | 165 | 130 | 14 |
| gy_supplement_seller | Supplement-Dealer | SUPPORT | 201 | 88 | 12 |
| gy_towel_whipper | Der Handtuch-Pitscher | RANGED_BURST | 156 | 108 | 15 |
| gy_treadmill_victim | Das Laufband-Opfer | PATROL_CHASE | 147 | 190 | 12 |
| gy_weight_lifter | Der Gewichtheber | TANK_SHIELD | 274 | 52 | 52 |
| gy_yoga_weirdo | Yoga-Irrer | PATROL_CHASE | 174 | 145 | 13 |
| gym_aktionaer | Aktionaer | PATROL_CHASE | 251 | 0 | 0 |
| gym_betriebspruefer | Der Betriebspruefer | PATROL_CHASE | 382 | 95 | 0 |
| gym_fitnessinstruktor | Der Fitnessinstruktor | PATROL_CHASE | 251 | 210 | 25 |
| gym_kpi_monster | Das KPI-Monster | PATROL_CHASE | 219 | 120 | 20 |
| gym_personal_trainer | Der Personal Trainer | PATROL_CHASE | 265 | 140 | 15 |
| gym_protein_shaker | Der Protein-Shaker | PATROL_CHASE | 147 | 200 | 0 |
| gym_spinning_klasse | Die Spinning-Klasse | PATROL_CHASE | 400 | 120 | 45 |

#### 09_cloud (9 Enemies, HP 27–198)

| ID | Name | Typ | HP | SPD | DMG | Mechanik |
|----|------|-----|----|-----|-----|---------|
| ds_datenpaket | Datenpaket | RANGED_BURST | 40 | 175 | 9 | Teleportiert beim Spawn nah an Spieler |
| ds_korrumpiert | Korrumpiertes Protokoll | PATROL_CHASE | 99 | 100 | 14 | Berserker ≤35% HP: Speed ×2.5, DMG ×1.5 |
| ds_integritaet | System-Integrität | PATROL_CHASE | 126 | 65 | 5 | Puls alle 2s: Verbündete in 220px bekommen 30% Schadensreduktion |
| cl_ransomware_waechter | Ransomware-Wächter | PATROL_CHASE | 117 | 90 | 12 | Melee-Hit → Spieler AS −30% für 4s |
| cl_krypto_miner | Krypto-Miner | PATROL_CHASE | 198 | 40 | 8 | Alle 5s: Slow-Zone (150px, 3.5s) — Spieler 40% Speed, kein Dash |
| cl_trojaner_huelle | Trojaner-Hülle | PATROL_CHASE | 153 | 75 | 10 | Tod → spawnt 3× cl_ddos_kaskade |
| cl_ddos_kaskade | DDoS-Kaskade | PATROL_CHASE | 27 | 210 | 18 | Rusher; spawnt aus cl_trojaner_huelle |
| cl_ping_anomalie | Ping-Anomalie | PATROL_CHASE | 54 | 160 | 22 | Unsichtbar bis Spieler auf 80px herankommt |
| cl_bandbreiten_vampir | Bandbreiten-Vampir | RANGED_BURST | 81 | 110 | 5 | Treffer: +2 HP Selfheal, Spieler AS −10% für 3s |

---

### Bosse nach Biom

#### 01_office

| ID | Name | HP | Phase | Enrage |
|----|------|----|-------|--------|
| abteilungsleiter_boss | Der Abteilungsleiter | 3 000 | 1/2 | @40% |
| ceo_mech_boss | CEO-Mech | 3 429 | 1/1 | @30% |
| printer_jam_boss | Printer Jam | 4 500 | 1/2 | @50% |

#### 02_server_room

| ID | Name | HP | Phase | Enrage |
|----|------|----|-------|--------|
| server_kuehl_boss | Server-Kühlung | 7 200 | 1/2 | @50% |
| server_redundanz_boss | Server-Redundanz | 8 400 | 1/2 | @40% |
| server_relais_boss | Server-Relais | 9 000 | 1/2 | @40% |

#### 03_ceo

| ID | Name | HP |
|----|------|-----|
| board_member_construct_boss | Board Member Construct | 4 800 |
| reorg_committee_boss | Reorg Committee | 5 400 |
| merger_megalith_boss | Merger Megalith | 18 000 |

#### 04_cafeteria

| ID | Name | HP | Phase | Enrage |
|----|------|----|-------|--------|
| kantine_suppentopf_boss | Der Suppentopf | 8 000 | 1/3 | @60% |
| der_chefkoch_boss | Der Chefkoch | 10 000 | 1/1 | – |

#### 05_fleshtek_lab

| ID | Name | HP |
|----|------|-----|
| der_betriebsrat_boss | Der Betriebsrat | 7 500 |
| chief_wellbeing_officer_boss | Chief Wellbeing Officer | 10 200 |
| agile_transformation_boss | Agile Transformation | 12 000 |

#### 06_recycling

| ID | Name | HP |
|----|------|-----|
| pl_schrottgolem_boss | Schrottgolem | 7 500 |
| pl_aktenvernichter_boss | Aktenvernichter | 11 135 |
| fleischwolf_ki_boss | Fleischwolf-KI | 12 000 |

#### 07_fleshtek_outpost

| ID | Name | HP |
|----|------|-----|
| rnd_prototyp_boss | R&D-Prototyp | 7 500 |
| chef_biologin_boss | Chef-Biologin | 9 750 |
| inkubator_boss | Inkubator | 12 000 |

#### 08_gym

| ID | Name | HP |
|----|------|-----|
| der_fitnessinstruktor_boss | Der Fitnessinstruktor | 10 000 |
| die_ago_boss | Die AGO | 12 500 |
| gewichtheber_boss | Der Gewichtheber | 15 000 |

#### 09_cloud

| ID | Name | HP | Phase |
|----|------|-----|-------|
| server_cloud_boss_p1 | Der Server (Phase 1) | 15 000 | 1 |
| server_cloud_boss_p3 | Der Server (Phase 3) | 22 500 | 3 |

---

## GDScript-Architektur

### EnemyBase

Alle Enemies erben von `EnemyBase` (`scripts/enemies/enemy_base.gd`).

Wichtige Properties:
```gdscript
var incoming_damage_multiplier: float = 1.0   # Schadensreduktion
var move_speed_multiplier: float      = 1.0   # Speed-Debuffs
var outgoing_damage_multiplier: float = 1.0
```

`_on_died()` muss immer `super._on_died()` aufrufen.

### Spieler-Stats-Zugriff aus Enemy-Scripts

```gdscript
# RICHTIG — stats ist eine Property auf character_controller.gd
var stats := player.get("stats") as CharacterStats

# FALSCH — kein CharacterStats-Kindknoten
player.get_node("CharacterStats")
```

`CharacterStats` hat `attack_speed_multiplier: float`, das Waffenfeuerrate beeinflusst.

### Spawn-on-Death Pattern (cl_trojaner_huelle)

```gdscript
@export var spawn_scene: PackedScene = null
@export var spawn_count: int = 3

func _on_died() -> void:
    if spawn_scene and not _already_split:
        _already_split = true
        _spawn_fragments()
    super._on_died()

func _spawn_fragments() -> void:
    var parent := get_parent()
    for i in spawn_count:
        var angle := (TAU / spawn_count) * i
        var offset := Vector2(cos(angle), sin(angle)) * 30.0
        var frag: Node = spawn_scene.instantiate()
        parent.call_deferred("add_child", frag)
        frag.set_deferred("global_position", global_position + offset)
```

### Attack-Speed-Debuff Pattern (cl_ransomware_waechter)

```gdscript
func on_hitbox_hit_player(player: Node) -> void:
    var st := player.get("stats") as CharacterStats
    if not st: return
    _player_stats = st
    if not _debuff_active:
        _player_stats.attack_speed_multiplier -= ATTACK_SPEED_PENALTY
        _debuff_active = true
    _debuff_timer = DEBUFF_DURATION

func _remove_debuff() -> void:
    if _debuff_active and is_instance_valid(_player_stats):
        _player_stats.attack_speed_multiplier += ATTACK_SPEED_PENALTY
    _debuff_active = false

func _on_died() -> void:
    _remove_debuff()
    super._on_died()
```

### Static-Sprite Pattern

Einzelne PNG statt Spritesheet → `enemy_sprite_static.gd` verwenden. Kein `hframes`/`vframes`.

---

## Workflow: Neuen Trash-Mob hinzufügen

1. **Sprite slicen** (falls nötig) → `assets/biomes/<NN>/enemies/trash/<id>.png`
2. **enemies.csv** — neue Zeile: `enemy_id,display_name,zone,behavior_type,...`
3. **Import:** `python tools/import_entity_data.py`  
   → erzeugt `resources/enemies/<zone>/<id>_data.tres`
4. **Scene anlegen:** `scenes/enemies/<zone>/<id>.tscn`  
   → `enemy_data = ExtResource("<id>_data")`, passende State-Scripts
5. **Script** (nur bei Sonder-Mechanik): `scripts/enemies/<id>.gd extends EnemyBase`
6. **scene_path** in CSV eintragen, erneut importieren
7. **HTML:** `python tools/generate_html.py`
8. Committen: `git add data/ docs/entities.html meat-machine-cycle/resources/ meat-machine-cycle/scenes/ meat-machine-cycle/scripts/`

### Neuen Boss hinzufügen

Gleicher Flow, aber:
- Zeile in `data/bosses.csv`
- `.tres` landet in `resources/bosses/<zone>/`
- Script erbt von `EnemyBase`, Szene hat `BossData`-Resource

---

## Tooling-Referenz

| Tool | Zweck | Aufruf |
|------|-------|--------|
| `tools/import_entity_data.py` | CSV → `.tres` | `python tools/import_entity_data.py` |
| `tools/generate_html.py` | CSV → HTML-Viewer | `python tools/generate_html.py` |
| `tools/export_entity_data.py` | Einmalig: `.tres` → CSV (Migration) | nicht mehr benötigt |

### Nicht-referenzierte `.tres` bereinigen

Nach Umbenennung einer `enemy_id` bleibt die alte `.tres` als Leiche liegen. Das Import-Script gibt am Ende eine Liste aus:
```
Nicht referenzierte .tres (möglicherweise umbenannt):
  meat-machine-cycle/resources/enemies/02_server_room/sr_data_wraith_data.tres
```
Diese Dateien manuell mit `git rm` entfernen.

---

## Biom-spezifische Overhaul-Docs

Detaillierte Szenen-/Script-Listen pro Biom:

| Biom | Dokument |
|------|---------|
| 08_gym | `docs/08_gym_entities_overhaul.md` |
| 09_cloud | `docs/09_cloud_entities_overhaul.md` |
| 01–07 | `docs/0N_*_entities_overhaul.md` |

---

## Offene Punkte

- **`cl_bandbreiten_vampir`**: `on_projectile_hit_player` ist Stub — muss im Projektil-System verdrahtet werden
- **`cl_krypto_miner_zone`**: `dash_disabled` via `player.set("dash_disabled", true)` — in-engine verifizieren ob Property existiert
- **`der_server` / `fleischwolf_ki`** (zone: `shared`): HP 5000/8000 — keine Szenen-Referenzen in CSV, werden direkt aus Szene geladen
- **03_ceo Bosse**: `boss_phase` / `enrage_hp_threshold` leer — noch nicht konfiguriert

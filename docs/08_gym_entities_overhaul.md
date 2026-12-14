# 08_gym — Entity Data Overhaul

## Status: ✅ Abgeschlossen

## Biom-Struktur
- Asset-Pfad: `assets/biomes/08_gym/`
- Zone-Name in CSV: `08_gym`
- Scenes: `scenes/enemies/08_gym/`
- Resources: `resources/enemies/08_gym/`, `resources/bosses/08_gym/`

---

## Bosse (3)

| ID | Name | HP | Architektur | Scene |
|----|------|----|-------------|-------|
| `gewichtheber_boss` | Gewichtheber | 5400 | Standalone | `scenes/enemies/08_gym/gewichtheber_boss.tscn` |
| `der_fitnessinstruktor_boss` | Der Fitnessinstruktor | 3600 | Kompositionell (gym_fitnessinstruktor als Sub-Node) | `scenes/enemies/08_gym/der_fitnessinstruktor_boss.tscn` |
| `die_ago_boss` | Die A.G.O. | 4500 (pro Aktionär) | Kompositionell (4× gym_aktionaer als Sub-Nodes) | `scenes/enemies/08_gym/die_ago_boss.tscn` |

### Boss-Architektur-Details

**der_fitnessinstruktor_boss**: Root `Node2D` mit `der_fitnessinstruktor_boss.gd`, Kind-Node `Fitnessinstruktor` (CharacterBody2D) mit `gym_fitnessinstruktor.gd` + `gym_fitnessinstruktor_data.tres`. HP im HealthComponent: 3600.

**die_ago_boss**: Root `Node2D` mit `die_ago_boss.gd`, 4 `Aktionär`-Kinder (CharacterBody2D) mit `gym_aktionaer.gd` + `gym_aktionaer_data.tres`. Jeder Aktionär bei ±160px positioniert. `projection_timer_offset`: 0.0, 3.75, 7.5, 11.25. HP pro Aktionär: 4500.

---

## Trash-Mobs (17 mit Scene)

| ID | Name | Scene |
|----|------|-------|
| `gy_cardio_zombie` | Cardio-Zombie | `scenes/enemies/08_gym/gy_cardio_zombie.tscn` |
| `gy_crossfit_fanatic` | CrossFit-Fanatiker | `scenes/enemies/08_gym/gy_crossfit_fanatic.tscn` |
| `gy_dumbbell_tosser` | Der Hanteln-Werfer | `scenes/enemies/08_gym/gy_dumbbell_tosser.tscn` |
| `gy_lockerroom_brute` | Der Umkleide-Bulle | `scenes/enemies/08_gym/gy_lockerroom_brute.tscn` |
| `gy_mirror_clone` | Spiegel-Klon | `scenes/enemies/08_gym/gy_mirror_clone.tscn` |
| `gy_reception_drone` | Empfangs-Drohne | `scenes/enemies/08_gym/gy_reception_drone.tscn` |
| `gy_sauna_ghost` | Der Sauna-Geist | `scenes/enemies/08_gym/gy_sauna_ghost.tscn` |
| `gy_supplement_seller` | Supplement-Dealer | `scenes/enemies/08_gym/gy_supplement_seller.tscn` |
| `gy_towel_whipper` | Der Handtuch-Pitscher | `scenes/enemies/08_gym/gy_towel_whipper.tscn` |
| `gy_treadmill_victim` | Das Laufband-Opfer | `scenes/enemies/08_gym/gy_treadmill_victim.tscn` |
| `gy_weight_lifter` | Der Gewichtheber | `scenes/enemies/08_gym/gy_weight_lifter.tscn` |
| `gy_yoga_weirdo` | Yoga-Irrer | `scenes/enemies/08_gym/gy_yoga_weirdo.tscn` |
| `gym_betriebspruefer` | Der Betriebsprüfer | `scenes/enemies/08_gym/gym_betriebspruefer.tscn` |
| `gym_kpi_monster` | Das KPI-Monster | `scenes/enemies/08_gym/gym_kpi_monster.tscn` |
| `gym_personal_trainer` | Der Personal Trainer | `scenes/enemies/08_gym/gym_personal_trainer.tscn` |
| `gym_protein_shaker` | Der Protein-Shaker | `scenes/enemies/08_gym/gym_protein_shaker.tscn` |
| `gym_spinning_klasse` | Die Spinning-Klasse | `scenes/enemies/08_gym/gym_spinning_klasse.tscn` |

**Kein Standalone-Scene** (nur in Boss-Szenen eingebettet):
- `gym_aktionaer` — Sub-Node in `die_ago_boss.tscn`
- `gym_fitnessinstruktor` — Sub-Node in `der_fitnessinstruktor_boss.tscn`

---

## Vorgenommene Änderungen

### enemies.csv
- `scene_path` für alle 17 standalone-Enemies gesetzt
- `gym_aktionaer` und `gym_fitnessinstruktor`: scene_path bewusst leer (keine eigenen Szenen)

### bosses.csv
- `gewichtheber_boss`: HP-Fix 1300 → 5400 (Szene war autoritativ), `scene_path` gesetzt
- `der_fitnessinstruktor_boss` neu hinzugefügt (HP=3600, scene_path gesetzt)
- `die_ago_boss` neu hinzugefügt (HP=4500, scene_path gesetzt)

### Generierte Boss-.tres
- `resources/bosses/08_gym/der_fitnessinstruktor_boss_data.tres`
- `resources/bosses/08_gym/die_ago_boss_data.tres`

Hinweis: `gewichtheber_boss_data.tres` liegt in `resources/enemies/08_gym/` (historisch gewachsen, Scene referenziert diesen Pfad direkt).

---

## Offene Punkte

- **gym_perf_zone**: Szene vorhanden (`gym_perf_zone.tscn`), aber kein CSV-Eintrag — entweder hinzufügen oder klären ob es ein Spezial-Objekt ist
- **Boss-Phasen**: Alle 3 ohne Phase-Mechanik in CSV (`phase_count=1` default)
- **die_ago_boss HP**: CSV hat 4500 pro Aktionär — tatsächlicher Boss-HP-Pool sind 4×4500=18000 total, das ist im HTML-Viewer nicht abgebildet

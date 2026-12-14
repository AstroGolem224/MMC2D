# 04_cafeteria — Entity Data Overhaul

## Status: ✅ Abgeschlossen

## Biom-Struktur
- **Typ**: Schlauchlevel mit einem Boss-Spawn am Ende
- **Boss-Mechanik**: Beide Bosse spawnen **gleichzeitig** am Ende des Levels

---

## Bosse (2)

| ID | Name | HP | Phase-Übergänge | Besonderheit |
|----|------|----|-----------------|--------------|
| `der_chefkoch_boss` | Der Chefkoch | 1800 | — | Composite-Boss (Node2D-Root: Chefkoch + Kessel) |
| `kantine_suppentopf_boss` | Das Suppentopf-Ungetüm | 10500 | 60% → Phase 2, 30% → Phase 3 | 3 Phasen, Projektil-Boss |

### Scenes
- `scenes/enemies/04_cafeteria/der_chefkoch_boss.tscn` — Node2D-Koordinator (kein EnemyBase-Root)
  - Kind `Chefkoch` (CharacterBody2D): Sprite `kantine_boss_01.png`, Data → `bosses/04_cafeteria/der_chefkoch_boss_data.tres`
  - Kind `Kessel` (Node2D): Sprite `kantine_boss_cauldron_01.png`
- `scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn` — EnemyBase-Root
  - Sprite `kantine_boss_cauldron_01.png`, Data → `bosses/04_cafeteria/kantine_suppentopf_boss_data.tres`

### Projektil
- Neues Projektil-Scene: `scenes/weapons/kantine_cauldron_projectile.tscn`
- Texture: `assets/weapons/wpn_proj_slime_disc.png`
- Script: `scripts/weapons/kantine_enemy_projectile.gd` (Interface: `launch(dir, dmg, speed)`)
- `kantine_suppentopf_boss.gd` preloaded von altem `kantine_enemy_projectile.tscn` auf neues Scene umgestellt

---

## Roster (kuratiert 2026-06-01): 9 Trash + 3 Elite

**Trash (9):** kt_meat_grinder, kt_butcher, kt_dish_washer (Melee), kt_slicer_drone,
kt_pest_bot (Projektil), kt_spoon_striker (Tank), kt_microwave_mimic (Suicide),
kantine_bewertungs_bot, kantine_tablett_traeger (Named).

**Elite (3):** kt_chef_automaton (Tank), kantine_koch (Projektil), kantine_reinigungskraft (Melee).

> Der frühere Über-Bestand von 28 Typen wurde reduziert (siehe Master_Compendium → Biome 04,
> Design-Entscheidung). 16 Typen ohne Art/Profil entfernt; `kt_microwave_mimic` → Suicider.

Sprite-Pfade waren korrekt (`04_cafeteria/enemies/trash/`) — kein Massen-Replace nötig.

---

## Vorgenommene Änderungen

### enemies.csv
- `kantine_chefkoch` entfernt — war Boss-Sub-Charakter, kein eigenständiger Trash-Mob
- `kantine_suppentopf_boss` entfernt — Boss gehört in bosses.csv (HP war dort auch falsch: 3500 statt 10500)

### bosses.csv
- `der_chefkoch_boss` hinzugefügt (29 Spalten, HP=1800, scene_path gesetzt)
- `kantine_suppentopf_boss` hinzugefügt (29 Spalten, HP=10500, 3 Phasen, projectile_scene_path gesetzt)

### Gelöschte Orphan-.tres
- `resources/enemies/04_cafeteria/kantine_chefkoch_data.tres`
- `resources/enemies/04_cafeteria/kantine_suppentopf_data.tres`
- `resources/enemies/04_cafeteria/kantine_suppentopf_boss_data.tres`

### Generierte Boss-.tres
- `resources/bosses/04_cafeteria/der_chefkoch_boss_data.tres`
- `resources/bosses/04_cafeteria/kantine_suppentopf_boss_data.tres`

### Scripts
- `scripts/enemies/kantine_suppentopf_boss.gd`: Projektil-Preload → neues Cauldron-Projektil; orange Modulate aus `_ready()` entfernt

---

## Offene Punkte

- **Chefkoch Phase-Daten**: `der_chefkoch_boss` hat `phase_count=1` und keine `enrage_*`-Werte — Boss hat aktuell keine Phasen-Mechanik im Script, nur Single-Phase-Verhalten.
- **Spawn-Koordination**: Beide Bosse müssen im Level-Script gleichzeitig gespawnt werden. Aktueller Stand der Spawn-Logik nicht geprüft.
- **Boss-HP-Balancing**: 9 Trash + 3 Elite + 2 Bosse — ggf. HP-Tuning nötig.

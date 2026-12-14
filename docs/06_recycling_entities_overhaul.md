# 06_recycling — Entity Data Overhaul

## Status: ✅ Abgeschlossen

## Biom-Struktur
- Asset-Pfad: `assets/biomes/06_recycling/`
- Zone-Name in CSV: `06_recycling`
- Scenes: `scenes/enemies/06_recycling/` + Boss fleischwolf_ki in `scenes/enemies/shared/`
- Resources: `resources/enemies/06_recycling/`, `resources/bosses/06_recycling/`

---

## Bosse (3)

| ID | Name | HP | Phase | Scene |
|----|------|----|-------|-------|
| `fleischwolf_ki_boss` | Fleischwolf-KI | 5000 | 3 (60%/25%) | `scenes/enemies/shared/fleischwolf_ki.tscn` |
| `pl_aktenvernichter_boss` | Der Aktenvernichter | 4500 | — | `scenes/enemies/06_recycling/pl_aktenvernichter_boss.tscn` |
| `pl_schrottgolem_boss` | Der Schrottgolem | 2400 | — | `scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn` |

Boss-Reihenfolge in Arena: Fleischwolf-KI (2min) → Schrottgolem (4min) → Aktenvernichter (6min)

---

## Trash-Mobs (3)

| ID | Name |
|----|------|
| `pl_ausgestossener` | Der Ausgestossene |
| `pl_flickmacher` | Der Flickmacher |
| `pl_schrottsammler` | Der Schrottsammler |

---

## Vorgenommene Änderungen

### enemies.csv
- `ft_betriebsrat_fusion`, `ft_betriebsrat_member_a/b/c`: gelöscht (komplett rausgeworfen)
- `pl_aktenvernichter`, `pl_schrottgolem`: entfernt → in bosses.csv verschoben
- Verbleibend: 3 Trash-Mobs

### bosses.csv
- `fleischwolf_ki_boss` hinzugefügt (HP=5000, 3 Phasen, projectile_scene gesetzt)
- `pl_aktenvernichter_boss` hinzugefügt (HP=4500 aus Scene, war vorher 600 in enemies.csv)
- `pl_schrottgolem_boss` hinzugefügt (HP=2400 aus Scene, war vorher 800 in enemies.csv)

### Gelöschte Dateien (ft_betriebsrat_* komplett)
- `scenes/enemies/05_fleshtek_lab/ft_betriebsrat_{fusion,member_a,member_b,member_c}.tscn`
- `resources/enemies/06_recycling/ft_betriebsrat_{fusion,member_a,member_b,member_c}_data.tres`
- `scripts/enemies/ft_betriebsrat_{fusion,member_a,member_b,member_c}.gd` + `.uid`
- `data/biome_dashboard/enemies/ft_betriebsrat_{fusion,member_a,member_b,member_c}.tres`

### Gelöschte Orphan-.tres
- `resources/enemies/06_recycling/pl_aktenvernichter_data.tres`
- `resources/enemies/06_recycling/pl_schrottgolem_data.tres`
- `resources/enemies/shared/fleischwolf_ki_data.tres`

### Generierte Boss-.tres
- `resources/bosses/06_recycling/fleischwolf_ki_boss_data.tres`
- `resources/bosses/06_recycling/pl_aktenvernichter_boss_data.tres`
- `resources/bosses/06_recycling/pl_schrottgolem_boss_data.tres`

### Scene-Fixes
- `scenes/enemies/06_recycling/pl_aktenvernichter_boss.tscn`: Ressource → `resources/bosses/06_recycling/`
- `scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn`: Ressource → `resources/bosses/06_recycling/`
- `scenes/enemies/shared/fleischwolf_ki.tscn`: Ressource → `resources/bosses/06_recycling/`

### Scripts
- `scripts/main.gd`: stale `betriebsrat_boss`-Case (biome_index=4) entfernt

---

## Offene Punkte

- **fleischwolf_ki Scene in shared/**: Liegt noch in `scenes/enemies/shared/` — könnte zu `06_recycling/` verschoben werden, arena-Script müsste dann angepasst werden
- **Boss-Phasen pl_aktenvernichter/pl_schrottgolem**: Beide ohne `phase_count`/`enrage_*` — keine Phasen-Mechanik in CSV
- **fleischwolf_ki Projektil-Daten**: `burst_count`, `projectile_speed` in bosses.csv leer — im Script hardcoded

# 05_fleshtek (Lab) — Entity Data Overhaul

## Status: ✅ Abgeschlossen

## Biom-Struktur
- Asset-Pfad: `assets/biomes/05_fleshtek_lab/`
- Zone-Name in CSV: `05_fleshtek_lab`
- Scenes: `scenes/enemies/05_fleshtek_lab/`
- Resources: `resources/enemies/05_fleshtek_lab/`, `resources/bosses/05_fleshtek_lab/`

---

## Bosse (3 verbleiben im Lab)

| ID | Name | HP | Sprite |
|----|------|----|--------|
| `agile_transformation_boss` | Agile Transformation | 5100 | `05_fleshtek_lab/enemies/bosses/agile_transformation/` |
| `chief_wellbeing_officer_boss` | Chief Wellbeing Officer | 4500 | `05_fleshtek_lab/enemies/bosses/chief_wellbeing_officer/` |
| `der_betriebsrat_boss` | Der Betriebsrat | 3600 | `05_fleshtek_lab/enemies/bosses/der_betriebsrat/` |

### Verschoben nach 07_fleshtek_outpost
`chef_biologin_boss`, `inkubator_boss`, `rnd_prototyp_boss` — alle nutzen Sprites aus `07_fleshtek_outpost`, Scene-Files bleiben vorerst in `scenes/enemies/05_fleshtek_lab/`.

---

## Trash-Mobs (9 im Lab)

| ID | Sprite |
|----|--------|
| `hopper_zecke` | `05_fleshtek_lab/enemies/trash/hopper_zecke/` (Transfer aus 01_office) |
| `ft_autonomer_arm` | `05_fleshtek_lab/enemies/trash/` ✅ |
| `ft_biomasse_blob` | `05_fleshtek_lab/enemies/trash/` ✅ |
| `ft_debugger` | `05_fleshtek_lab/enemies/trash/` ✅ |
| `ft_projektmanager` | `05_fleshtek_lab/enemies/trash/` ✅ |
| `ft_revisions_loop` | `05_fleshtek_lab/enemies/trash/` ✅ |
| `ft_umstrukturierung_gross` | `ft_umstrukturierung_g_m_s.png` frame=0 (Golem) |
| `ft_umstrukturierung_mittel` | `ft_umstrukturierung_g_m_s.png` frame=1 (Auge) |
| `ft_umstrukturierung_klein` | `ft_umstrukturierung_g_m_s.png` frame=2 (Spinne) |

---

## Verschoben nach 06_recycling
`ft_betriebsrat_fusion`, `ft_betriebsrat_member_a`, `ft_betriebsrat_member_b`, `ft_betriebsrat_member_c` — nutzen `06_recycling`-Sprites.

---

## Vorgenommene Änderungen

### enemies.csv
- `hopper_zecke`: zone `01_office` → `05_fleshtek`
- `ft_betriebsrat_fusion`, `ft_betriebsrat_member_a/b/c`: zone `05_fleshtek` → `06_recycling`
- `betriebsrat_member`: gelöscht (kein Scene-File, kein Sprite)

### bosses.csv
- `agile_transformation_boss`: HP 1700→5100, scene_path gesetzt
- `chief_wellbeing_officer_boss`: HP 1500→4500, scene_path gesetzt
- `der_betriebsrat_boss`: HP 1200→3600, scene_path gesetzt
- `chef_biologin_boss`, `inkubator_boss`, `rnd_prototyp_boss`: zone→`07_fleshtek_outpost`, HP korrigiert (aus Scenes), scene_path gesetzt

### Scenes
- Alle 6 Boss-.tscn: resource path `resources/enemies/05_fleshtek_lab/` → `resources/bosses/05_fleshtek_lab/`
- `ft_umstrukturierung_gross/klein/mittel`: Sprite-Pfad auf lokale Lab-Kopie aktualisiert
- `betriebsrat_boss.tscn`: gelöscht (Leiche mit Spambot-Sprite)
- `hopper_zecke.tscn`: von `01_office/` → `05_fleshtek/` verschoben, Resource-Pfad aktualisiert
- `scenes/enemies/01_office/hopper_zecke.tscn`: gelöscht

### Gelöschte Orphan-.tres
- `resources/enemies/05_fleshtek_lab/agile_transformation_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/chef_biologin_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/chief_wellbeing_officer_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/der_betriebsrat_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/inkubator_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/rnd_prototyp_boss_data.tres`
- `resources/enemies/05_fleshtek_lab/betriebsrat_member_data.tres`
- `resources/enemies/01_office/hopper_zecke_data.tres`

### Neues Asset
- `assets/biomes/05_fleshtek_lab/enemies/trash/corpo_drone_spritesheet6x6.png` — Placeholder für ft_umstrukturierung (Kopie aus 01_office)

### Generierte Boss-.tres
- `resources/bosses/05_fleshtek_lab/` (3 Lab-Bosse)
- `resources/bosses/07_fleshtek_outpost/` (3 Outpost-Bosse, neues Verzeichnis)

---

## Offene Punkte

- **07_fleshtek_outpost**: Scene-Files für chef_biologin, inkubator, rnd_prototyp liegen noch in `scenes/enemies/05_fleshtek_lab/` — beim 07-Overhaul verschieben
- **Boss-Phasen**: Alle 3 Lab-Bosse haben `phase_count` und `enrage_*` leer — Phasen-Mechanik ausstehend

---
title: '07_fleshtek_outpost_entities_overhaul'
category: 'external'
created_at: '2026-05-11T13:40:10.326368644+00:00'
updated_at: '2026-05-11T13:40:32.477421359+00:00'
tags: []
---

## Status: ✅ Abgeschlossen

## Biom-Struktur
- Asset-Pfad: `assets/biomes/07_fleshtek_outpost/`
- Zone-Name in CSV: `07_fleshtek_outpost`
- Scenes: `scenes/enemies/07_fleshtek_outpost/`
- Resources: `resources/enemies/07_fleshtek_outpost/`, `resources/bosses/07_fleshtek_outpost/`

---

## Bosse (3)

| ID | Name | HP | Phase | Scene |
|----|------|----|-------|-------|
| `chef_biologin_boss` | Chef-Biologin | 4800 | 1 (30%/1.5x/1.5x) | `scenes/enemies/07_fleshtek_outpost/chef_biologin_boss.tscn` |
| `inkubator_boss` | Der Inkubator | 5400 | 1 | `scenes/enemies/07_fleshtek_outpost/inkubator_boss.tscn` |
| `rnd_prototyp_boss` | R&D-Prototyp | 4200 | 1 | `scenes/enemies/07_fleshtek_outpost/rnd_prototyp_boss.tscn` |

---

## Trash-Mobs (6)

| ID | Name | Typ | HP | Schaden | Speed | XP | Mechanic |
|----|------|-----|-----|---------|-------|-----|---------|
| `ft_o_forscher` | Der Forscher | RANGED_BURST | 130 | 16 | 95 | 10 | — |
| `ft_o_drohne` | Die Überwachungsdrohne | RANGED_BURST | 60 | 14 | 155 | 6 | — |
| `ft_o_kortex_glob` | Der Kortex-Glob | PATROL_CHASE | 300 | 28 | 65 | 14 | Schild (3 Treffer, 10s Regen) |
| `ft_o_synapse_spinne` | Die Synapse-Spinne | PATROL_CHASE | 95 | 20 | 125 | 9 | Tod → 2× ft_o_drohne |
| `ft_o_bohr_laeufer` | Der Bohr-Läufer | PATROL_CHASE | 70 | 22 | 155 | 8 | Enrage ≤25% HP (Speed ×2) |
| `ft_o_testsubjekt` | Das Testsubjekt | PATROL_CHASE | 380 | 35 | 50 | 18 | — |

Sprite-Quelle: `ft_o_enemies.png` (1536×1024, 3×2 Grid, 512px/Sprite), gecroppt nach `assets/biomes/07_fleshtek_outpost/enemies/trash/`.

---

## Vorgenommene Änderungen

### bosses.csv
- Zone aller 3 Bosse: `07_fleshtek_outpost` (war vorher Teil von `05_fleshtek_lab`)
- `scene_path` auf neues Verzeichnis gesetzt: `scenes/enemies/07_fleshtek_outpost/`

### Scene-Migration
- `scenes/enemies/05_fleshtek_lab/chef_biologin_boss.tscn` → `scenes/enemies/07_fleshtek_outpost/` (git mv)
- `scenes/enemies/05_fleshtek_lab/inkubator_boss.tscn` → `scenes/enemies/07_fleshtek_outpost/` (git mv)
- `scenes/enemies/05_fleshtek_lab/rnd_prototyp_boss.tscn` → `scenes/enemies/07_fleshtek_outpost/` (git mv)
- Alle 3 .tscn referenzieren `resources/bosses/07_fleshtek_outpost/` .tres

### Generierte Boss-.tres
- `resources/bosses/07_fleshtek_outpost/chef_biologin_boss_data.tres`
- `resources/bosses/07_fleshtek_outpost/inkubator_boss_data.tres`
- `resources/bosses/07_fleshtek_outpost/rnd_prototyp_boss_data.tres`

### Gelöschte Duplikate aus 05_fleshtek_lab
- `resources/bosses/05_fleshtek_lab/chef_biologin_boss_data.tres`
- `resources/bosses/05_fleshtek_lab/inkubator_boss_data.tres`
- `resources/bosses/05_fleshtek_lab/rnd_prototyp_boss_data.tres`

### Scripts
- `scripts/rooms/fleshtek_outpost_arena_main.gd`: Boss-Preloads auf `scenes/enemies/07_fleshtek_outpost/` aktualisiert

---

## Offene Punkte

- **Orphan ft_betriebsrat-Sprites** in `assets/biomes/07_fleshtek_outpost/enemies/trash/`: Bleiben bis zur finalen Biom-Bereinigung
- **Boss-Phasen**: Alle 3 ohne detaillierte Phasen-Mechanik in CSV (`phase_count=1`)
- **Sprite-Größe**: Alle 6 Trash-Sprites sind 512×512px — Skalierung in .tscn (0.18–0.24) sollte in-Engine verifiziert werden
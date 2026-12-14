# MMC2D v0.4 — Wrap-Around-Maps (Alle 9 Biome)

Eigenständige Abzweigung von MMC2D v0.34 (`f6e6878b3`) mit nahtlosen Wrap-Around-Arenen für alle 9 Biome.

## Topologie & Dimensionen

| # | Biom | ID | Topologie | Größe | Freifläche | BFS-Erreichbarkeit |
| :-: | --- | --- | :---: | :---: | :-: | :-: |
| 1 | Büro-Komplex | `01_buero` | Torus (`X+Y`) | `3072×3072` | 71,1 % | 100,0 % |
| 2 | Server-Katakomben | `02_server` | Tube (`X`) | `3072×1152` | 58,9 % | 100,0 % |
| 3 | Penthouse-Etage | `03_ceo` | Torus (`X+Y`) | `3072×3072` | 78,3 % | 100,0 % |
| 4 | Die Kantine | `04_kantine` | Tube (`X`) | `3072×1152` | 61,6 % | 100,0 % |
| 5 | Recycling-Anlage | `05_recycling` | Torus (`X+Y`) | `3072×3072` | 84,9 % | 100,0 % |
| 6 | FleshTek Labor | `06_fleshtek` | Torus (`X+Y`) | `3072×3072` | 75,5 % | 100,0 % |
| 7 | FleshTek Außenstelle | `07_fleshtek_outpost` | Torus (`X+Y`) | `3072×3072` | 83,2 % | 100,0 % |
| 8 | Firmenfitnessstudio | `08_gym` | Torus (`X+Y`) | `3072×3072` | 84,7 % | 100,0 % |
| 9 | Die Cloud | `09_cloud` | Torus (`X+Y`) | `3072×3072` | 69,0 % | 100,0 % |

## Kollisions- & Runtime-Regeln

- **Architektur-Wände (`map_wall`, Layer 1):** blocken Bewegung sowie alle Spieler- und Gegner-Projektile.
- **Flache gebackene Props (`low_prop` + `decoration`, Layer 1):** blocken Bewegung; Projektile fliegen darüber hinweg.
- **Interaktive Destructibles:** Wasserspender und Snack-Automaten spawnen als zerstörbare Nodes an festen Slots.
- **Nahtloses Wrapping:** 3×3-Torus- bzw. 3×1-Tube-Kachelung + atomarer World-Shift (`0.00 px` Kamerasprung) + Offscreen-Wrap für Gegner/Pickups/Destructibles.
- **Baked-in-Animationen:** 25 Live-Effekttypen in `meat-machine-cycle/scripts/rooms/wrap_map/wrap_map_animator.gd`.

## Neu generieren & testen

```bash
# 1. Alle 9 Maps (PNGs + JSONs) neu generieren (~15 s, inkl. BFS-Validierung)
python3 tools/generate_wrap_maps.py

# 2. Godot-Import & automatisierte Testsuite (85 Assertions)
/mnt/data2/dev/tools/gpu-lock.sh --light godot --headless --import --path meat-machine-cycle
/mnt/data2/dev/tools/gpu-lock.sh --light godot --headless --path meat-machine-cycle res://tests/wrap_map/test_wrap_maps.tscn
```

## Live-Screenshots (v0.4)

| Biom 1 — Büro-Komplex | Biom 2 — Server-Katakomben | Biom 3 — Penthouse-Etage |
| :---: | :---: | :---: |
| ![01_buero](./screenshots/01_buero.png) | ![02_server](./screenshots/02_server.png) | ![03_ceo](./screenshots/03_ceo.png) |

| Biom 4 — Die Kantine | Biom 5 — Recycling-Anlage | Biom 6 — FleshTek Labor |
| :---: | :---: | :---: |
| ![04_kantine](./screenshots/04_kantine.png) | ![05_recycling](./screenshots/05_recycling.png) | ![06_fleshtek](./screenshots/06_fleshtek.png) |

| Biom 7 — FleshTek Außenstelle | Biom 8 — Firmenfitnessstudio | Biom 9 — Die Cloud |
| :---: | :---: | :---: |
| ![07_fleshtek_outpost](./screenshots/07_fleshtek_outpost.png) | ![08_gym](./screenshots/08_gym.png) | ![09_cloud](./screenshots/09_cloud.png) |

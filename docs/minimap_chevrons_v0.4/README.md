# MMC2D v0.4 — Minimap, TAB-Vollkarte & Q-Routen-Chevrons

Adaption der taktischen Navigation aus **MMC** (`campaign_minimap.gd`, `route_guide.gd`, `target_route.gd`, `route_chevron.gdshader`) für die 2D-Wrap-Around-Arenen von **MMC2D_v0.4** (alle 9 Biome: 7× Torus `3072×3072`, 2× Tube `3072×1152`).

## Steuerung & Lokalisierung
- **`Q` / Gamepad R2 (`show_route`):** Zeigt für `6,0 s` (`1,0 s` Fade-out) leuchtende Boden-Chevrons sowie die Routen-Polylines auf HUD-Minimap & TAB-Vollkarte.
- **`TAB` / Gamepad Select (`toggle_map`):** Öffnet/schließt die 1-Perioden-Vollkarte (`CanvasLayer 12`, Spiel läuft weiter; schließt automatisch bei Pause, Upgrade- oder Waffentausch-Modal).
- Neue `Loc`-Keys (DE/EN/FR/IT/ES): `HUD_MAP`, `HUD_MAP_HINT`, `HUD_MAP_YOU`, `HUD_MAP_QUEST`, `HUD_MAP_ENEMY`.

## Architektur
1. **`WrapMapData` (`scripts/rooms/wrap_map/wrap_map_data.gd`):**
   - Bewahrt Hindernis-Typen (`wall_kinds`, `low_prop_kinds`, z. B. `glass` und `void_chasm`) für die Karten-Signatur.
   - Bietet `shortest_delta(from, to)` sowie wrap-saubere Rand-Kollisionsprüfung (`_rect_contains_wrapped`).
2. **`WrapMapRouter` (`scripts/rooms/wrap_map/wrap_map_router.gd`):**
   - Einmalig beim Arena-Start generiertes `48 px`-Grid (`64×64` Torus, `64×24` Tube) mit `18 px` Clearance.
   - Binärer Min-Heap A\* über Wrap-Nähte mit 8-Wege-Diagonal-Guard, kontinuierlichem Unwrapping, Line-of-Sight-Glättung und `500 ms` per-Target-Cache (`cached_path`, `heading_for`).
3. **`RouteGuide2D` (`scripts/ui/route_guide_2d.gd`):**
   - `z_index = -1` (über Boden/Anim-Props/Zone-Ring, unter Spieler/Gegner/`wall_top`), Gruppe `wrap_map_container`.
   - Zeichnet nur animierte Chevrons mit dunkler Ink-Kontur + weichem Glow (keine Bodenlinie), respektiert `SettingsManager.get_reduced_motion()`, phasenversetzt bei Doppelroute.
   - Farbcodierung: **Boss = Orange** (`#f2a544`), **Zone = Cyan** (`#58dfeb`) bzw. **Gold** (`#ffb84f`), **Truhe & Elite-Trigger = Grün** (`#77df82`).
4. **`WrapMinimap` (`scripts/ui/wrap_minimap.gd`):**
   - Vorgerenderte statische Biom-Textur (`384×384` Torus / `384×144` Tube) per C++-`Image.fill_rect`.
   - Spielerzentrierte HUD-Minimap oben rechts bündig unter `StatsRow` (`314×318 px`), verschiebt `MMCHud/Root/RightCluster` (`ACQUIRED MODS`) bündig darunter (`offset_top = 472`), 30-Hz-Redraw.
   - TAB-Vollkarte mit zentrierter 1-Perioden-Ansicht, Header-/Footer-Platten mit HDR-sicherem Kontrast, Mini-Tags (`BOSS`, `ZONE`, `TRUHE`, `ELITE`) und Farblegende.
5. **Pfadgeführte Indikatoren (`scripts/ui/quest_indicator.gd`, `scripts/ui/boss_indicator.gd`):**
   - Nutzen `WrapMapRouter.heading_for()` bei Offscreen-Zielen (zeigen um Wände zur nächsten Tür) und weichen `WrapMinimap.get_hud_rect()` aus.

## Verifikation (2026-12-14)
- `res://tests/minimap_route/test_minimap_and_routes.tscn`: **140 passed, 0 failed**
- `res://tests/map_quest/test_map_quests.tscn`: **154 passed, 0 failed**
- `res://tests/wrap_map/test_wrap_maps.tscn`: **85 passed, 0 failed**
- 4 Live-sRGB-Screenshots (`1280×720`, `FORMAT_RGBH -> sRGB`) in `screenshots/`:
  - `nav_01_buero_hud_and_q_chevrons.png`
  - `nav_02_fleshtek_dual_routes_boss_quest.png`
  - `nav_03_cloud_tab_fullmap_torus.png`
  - `nav_04_kantine_tab_fullmap_tube.png`

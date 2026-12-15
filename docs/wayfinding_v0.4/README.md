# MMC2D v0.4 — Gegner- & Boss-Wayfinding (`WrapFlowField`)

## Problemursache (v0.4 vor Fix)
1. **Direktvektor + lokaler Wall-Slide:** `EnemyChase` lief blind entlang `get_direction_to_player()` und wich nur lokal entlang einer einzelnen Kollisionsnormale aus — in 90°-Raumecken oder hinter Topfpflanzen/Schreibtischen führte das zum Deadlock.
2. **Fernkämpfer ohne Wand-Sichtlinie:** `EnemyChase` schaltete rein per Distanz in `Attack` (`EnemyAttackRanged`, `PerformanceReviewerAttack`, Gym-Ranged-Mobs). Spam Bots blieben daher hinter einer Bürowand stehen und feuerten endlos in die Wand.
3. **Ungeschützte Separation:** `EnemyBase._apply_separation_steering()` verschob Gegner per `global_position += offset` direkt in Wand-/Pflanzenränder.
4. **Custom-Movement-Skripte:** 32 Boss- und Biom-Gegnerskripte (Büro, Kantine, Paperless, FleshTek, Gym) umgingen `EnemyChase` mit eigenem `(target.global_position - global_position).normalized()`.

## Lösung
- **Zentrales 32-px-Wrap-Flow-Field (`WrapFlowField`):**
  - `96×96` (Torus) / `96×36` (Tube) Begehbarkeitsgrid, getrennt nach `CELL_FREE` (0), `CELL_PROP` (1, `16 px` Margin — blockiert normale Gegner, Bosse dürfen passieren) und `CELL_WALL` (2, `18 px` Margin — blockiert alle inkl. Bosse, inkl. Tube-Nord/Süd-Ränder und Cloud-`void_chasm`).
  - Dial-4-Bucket-Kürzeste-Wege-Sweep (`COST_ORTHO = 2`, `COST_DIAG = 3`, strenger Diagonal-Corner-Guard), aktualisiert nur bei Zellwechsel des Spielers (`UPDATE_MIN_INTERVAL = 0.08 s`, Koop-sicher gedrosselt).
  - O(1)-`sample_direction(from, to, is_boss)`: Open-Ground-LOS-Fast-Path, 2-Schritt-Corner-Safe-Lookahead mit Mittig-Präferenz in Korridoren und sofortigem `_find_escape_cell()`-Ausbruch aus blockierten Randzellen.
- **`EnemyBase` Steering & Wall-LOS:**
  - `get_navigation_direction_to_player()` für Verfolgung (+ lokaler Tangenten-Slip für dynamische Destructibles wie Wasserspender/Automaten); `get_direction_to_player()` bleibt für direktes Zielen und gerade Charges erhalten.
  - `has_line_of_sight_to_player()` prüft nur echte `wall_rects` (niedrige Props blockieren keine Fernkampf-Sichtlinie).
  - `_apply_separation_steering()` prüft `WrapFlowField.is_pos_clear()`.
- **Alle States, AI-Behaviors, Bosse und Biom-Mobs umgestellt.**

## Verifikation
- **Automatisierte Testsuiten (608 passed / 0 failed):**
  - `tests/wayfinding/test_enemy_wayfinding.tscn`: **87 / 0** (100 % Reachability in allen 9 Biomen, 0 isolierte Zellen, Cloud-Void-Schutz, Live-Physik-Ausbruch aus Biom-1-Raumecke für Cubicle Drones, Spam Bots & Abteilungsleiter-Boss, Schreibtischinsel-Umrundung).
  - `tests/wrap_map/test_wrap_maps.tscn`: **85 / 0**
  - `tests/map_quest/test_map_quests.tscn`: **154 / 0**
  - `tests/minimap_route/test_minimap_and_routes.tscn`: **140 / 0**
  - `tests/puss_shop/test_puss_shop.tscn`: **142 / 0**
- **Live-sRGB-Screenshots (Biom 1):**
  - `wf_01_corner_start.png` — Start in der Biom-1-Raumecke hinter Topfpflanze `P23` & L-Wand `W03`/`W07` (3 Cubicle Drones Cyan, 2 Spam Bots Orange).
  - `wf_02_rounding_doorway.png` — Gleichzeitige Umrundung durch Nord- und Süd-Türöffnung ohne Ecken-Deadlock.
  - `wf_03_corridor_engaged.png` — Alle 5 Gegner sauber im Korridor; Spam Bots stoppen erst nach freier Wand-Sichtlinie auf Klaus.
  - `wf_04_desk_detour.png` — Symmetrische Zangen-Umrundung der 4er-Schreibtischinsel (`P15..P19`) über linke & rechte Flanke.

# MMC2D v0.4 — Pixelart PUSS-Shop (ohne Formular 27B/6)

Neuer, aufgeräumter **PUSS-Shop** (`post_biome_selection.tscn`) im Pixelart-Stil für `MMC2D_v0.4` mit vollständiger **MMC-Logik** und verkürztem Kampagnen-Übergang ohne `Formular 27B/6` (`EventRoom`).

## Kampagnen-Flow
- **Vorher:** `Biom-Win → VictoryScreen → PUSS-Shop → Formular 27B/6 (EventRoom) → Nächstes Biom`
- **Neu:** `Biom-Win → VictoryScreen → PUSS-Shop → direkt nächstes Biom` (`RunManager.get_next_arena_scene()`).
- Finale nach Biom 9 zeigt weiterhin den Final-Victory-Screen + Abspann.

## Features
- **Pixelart-Ausgabeschalter:** `assets/ui/puss_shop/puss_bg_pixel.png` (`640×360`, `TEXTURE_FILTER_NEAREST`) mit Rolltor, warmen Industrielampen, Lagerregalen, Klingel/Waage und cyan-leuchtender Tresenkante.
- **3 Tabs (Maus, `Q`/`E`, `←`/`→`, Gamepad `LB`/`RB`):**
  1. `ANGEBOT (N)`: Deduplizierte Drops des Bioms, Rarity-Preise (`ScrapShopCatalog`: 50–500 Scrap), Rarity-gerahmte Icons (`CardView`), animierter Scrap- & Quittungszähler, `✓ GEKAUFT`-Status, Reject-Shake bei zu wenig Scrap.
  2. `WAFFE VERGESSEN` (wenn `saved_weapon_ids.size() >= 2`): **Slot 0 (Startwaffe) geschützt**, Zweitwaffe vormerkbar -> entfernt sie beim Weiter und setzt `RunManager.weapon_offer_pending = true` für sofortiges Waffenangebot beim nächsten Level-Up (`RunManager.should_offer_weapon()`).
  3. `LAUF`: `Weiter zum nächsten Biom`, `Optionen`, `Run beenden` (MeatCoins bleiben gutgeschrieben).
- **Pixelart-Confirm-Modal:** Erscheint bei `WEITER →` / `ESC` nur wenn noch ungekaufte Angebote verfallen würden; sonst direkter Übergang ins nächste Biom.
- **Unlock-Kontinuität:** `_do_weiter()` emittiert `EventBus.event_room_complete`, sodass `Jürgen` (`[x/15]`, Text aktualisiert auf *15 PUSS-Shops besuchen*) und das 10-Stationen-Achievement vollständig erreichbar bleiben.

## Verifikation (2026-12-15)
- `res://tests/puss_shop/test_puss_shop.tscn`: **137 passed, 0 failed**
- `res://tests/minimap_route/test_minimap_and_routes.tscn`: **140 passed, 0 failed**
- `res://tests/map_quest/test_map_quests.tscn`: **154 passed, 0 failed**
- `res://tests/wrap_map/test_wrap_maps.tscn`: **85 passed, 0 failed**
- 3 Live-sRGB-Screenshots in `screenshots/`:
  - `puss_01_offer_tab.png`
  - `puss_02_weapon_forget_tab.png`
  - `puss_03_confirm_modal.png`

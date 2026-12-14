# PUSS — Power-Up Scrap-Shop Redesign (Design)

**Datum:** 2026-06-10
**Betrifft:** `scripts/ui/post_biome_selection_controller.gd` (Biom-Ende-Shop)
**Ansatz:** B — Controller als Orchestrator + zwei neue Komponenten (Card-Pager, Stats-Bar)

## Ziel

Der Biom-Ende-Shop („Powerups mit Scrap kaufen") bekommt ein Shop-Layout nach
Mobile-Game-Vorbild, aber in der MMC-Optik: Sidebar links, Karten-Reihe mit
Pagination in der Mitte, Währungs-/Stats-Leiste unten. Titel: **PUSS**
(Power-Up Scrap-Shop). Kauf-Logik und Preise (`ScrapShopCatalog`) bleiben
unverändert.

## Layout

```
┌──────────────────────────────────────────────────────────────┐
│ PUSS                       POWER-UP SCRAP-SHOP — BIOM N      │ ← Top-Bar (Amber-Unterkante)
├───────────────┬──────────────────────────────────────────────┤
│ WEITER →      │   [Karte] [Karte] [Karte] [Karte] [Karte]    │
│ WAFFE         │    PowerupCard-Szenen (Rarity-Rahmen, Icon,  │
│  VERGESSEN    │    Titel, Effekt, Flavor) + Preis-Footer     │
│ SETTINGS      │                                              │
│               │              ◀   SEITE 1/3   ▶               │
│ QUIT TO       │                                              │
│  MAIN-MENU    │                                              │
├───────────────┴──────────────────────────────────────────────┤
│            SCRAP 240 · MEATCOINS 1284 · KILLS 312 · ZEIT 14:32│ ← Stats-Bar
└──────────────────────────────────────────────────────────────┘
```

Entfällt gegenüber dem Screenshot-Vorbild: Tabs oben, Kategorienliste,
Gift-Box, Sprechblase, Schließen-X, Fußleisten-Deko.

Farbwelt wie die übrigen MMC-Screens (victory/pause): VOID `#050508`,
CHARCOAL `#111118`, AMBER `#FF8C00` (+`#FFB347` Glow), SMOKE `#666677`,
PAPER `#E8E8D8`; Rarity-Farben `C_COMMON/C_RARE/C_EPIC/C_SPECIAL`.
Fonts: Orbitron (Titel), Genos Bold (Buttons), JetBrains Mono (Text).
Quit-Eintrag rot abgesetzt (`C_SPECIAL`-Ton), unten in der Sidebar.

## Komponenten

### 1. `PostBiomeSelectionController` (Umbau, bleibt Einstieg)

Orchestrator: baut Top-Bar, Sidebar, bettet Pager + Stats-Bar ein, hält die
Kauf-Logik (`_buy_card`, `_bought`, `_on_weiter_pressed`) und die beiden
Confirm-Dialoge. Die bisherigen Sektionen `_build_pool_section`,
`_build_weapon_section` (als Inline-Flow) und der fixe WEITER-Button unten
rechts entfallen.

Sidebar-Einträge (vertikal, aktiver Eintrag mit Amber-Linksborder):

| Eintrag | Verhalten |
|---|---|
| WEITER → | ConfirmationDialog: „Nicht gekaufte Power-Ups gehen verloren. Weiter?" → bestehende Weiter-Logik (nicht Gekaufte aus `applied_upgrade_ids` löschen, `biome_drops.clear()`, Szene → Event-Room). |
| WAFFE VERGESSEN | Schaltet den Hauptbereich auf die bestehende Waffen-Auswahl (Toggle-Buttons) um; zurück über denselben Eintrag oder „ZURÜCK". Nur aktiv bei ≥2 `saved_weapon_ids`, sonst ausgegraut (SMOKE, disabled). |
| SETTINGS | `OptionsMenu.open()` (wie Pause-Menü). |
| QUIT TO MAIN-MENU | ConfirmationDialog: „Run beenden? Meatcoins werden ausgezahlt." → Payout (s. u.) → `RunManager.end_run()` + `GameManager.quit_to_main_menu()`. |

Quit-Payout („erfolgreich abbrechen"): wie der Victory-Screen —
`RunRewardResolver.resolve({outcome: "victory", …RunManager.get_run_stats(),
streak, arena_index})`, dann `MetaProgression.book_run_reward(breakdown,
RunManager.run_id)`. `book_run_reward` ist idempotent pro `run_id`, ein
Doppel-Booking mit einem späteren Victory-/Death-Screen ist damit
ausgeschlossen. `is_final=false`, d. h. ohne Biome-Bonus — ausgezahlt wird
der bis hierher erspielte Stand.

### 2. `scripts/ui/scrap_shop_card_pager.gd` (neu)

Eigenes Control; API:

- `setup(pool: Array[UpgradeData])` — Karten bauen
- `set_bought(upgrade_id)` — Karte als „GEKAUFT ✓" markieren (grün moduliert,
  Preis-Label ersetzt, Klick tot)
- Signal `buy_requested(ud: UpgradeData)`

Intern: pro Powerup eine **`PowerupCard`-Szene** (`POWERUP_CARD_SCENE` +
`CardView.from_upgrade(ud)`) — liefert Rarity-Rahmen, **Icon**
(`powerup_icon_<id>`-Map in `card_view.gd`), lokalisierten Titel/Effekt/
Flavor. Darunter je ein Preis-Footer-Label `"<preis> SCRAP"` in
Rarity-Farbe (`ScrapShopCatalog.price_for_rarity`). Klick via `gui_input`
(linke Maustaste), Hover-Scale-Tween wie im Level-Up-Screen.

Pagination: **5 Karten pro Seite**, HBox skaliert auf verfügbare Breite
(gleicher `scale_factor`-Mechanismus wie `upgrade_selection_controller`).
◀/▶-Buttons + „SEITE x/y"-Label unter der Reihe; bei ≤5 Karten unsichtbar.
Seitenwechsel = Karten der Seite ein-/ausblenden (alle Karten werden einmal
gebaut; Kaufzustand bleibt dadurch trivial erhalten). ◀ auf Seite 1 und ▶
auf der letzten Seite sind disabled (kein Wrap-Around).

Leerer Pool: zentrierter Hinweis „Keine Power-Ups gefunden." (SMOKE), Pager
ausgeblendet.

### 3. `scripts/ui/run_stats_bar.gd` (neu)

Schmale Leiste am unteren Rand (Amber-Oberkante), Chips rechtsbündig:

- **SCRAP** — `RunManager.scrap`; live via `EventBus.scrap_gained` (der
  bestehende 0-Ping aus `_buy_card` triggert das Update mit)
- **MEATCOINS** — `MetaProgression.meat_coins`; live via
  `EventBus.meat_coins_earned`
- **KILLS** — `RunManager.kills_this_run` (statisch, im Shop passiert nichts)
- **ZEIT** — `get_run_stats().time_seconds` als `MM:SS` (statischer Snapshot)

API: `refresh()`; verbindet/trennt EventBus-Signale in
`_ready`/`_exit_tree`.

## Datenfluss

```
PostBiomeSelectionController
  ├─ baut Pool (dedup biome_drops)            [unverändert]
  ├─ pager.setup(pool)
  ├─ pager.buy_requested(ud) ─→ _buy_card(ud) [Preis-/Guthaben-Check unverändert]
  │     └─ ok → RunManager.scrap -= preis, scrap_gained.emit(0),
  │             pager.set_bought(id)  (Stats-Bar hört den Ping selbst)
  ├─ Sidebar WEITER → Confirm → _on_weiter_pressed()  [Logik unverändert]
  └─ Sidebar QUIT   → Confirm → Payout → end_run → quit_to_main_menu
```

## Fehlerfälle

- `RunManager`/`MetaProgression`/`GameManager` null (Headless/Test): alle
  Zugriffe wie bisher null-geschützt; Stats-Bar zeigt 0-Werte.
- Fehlendes Icon: `CardView` liefert null-Texture → leerer IconRect
  (bestehendes PowerupCard-Verhalten, kein Fehler).
- Nicht genug Scrap: wie bisher SFX `click_2`, kein Kauf; zusätzlich kurzes
  rotes Aufblitzen des Scrap-Chips in der Stats-Bar.

## Tests

- `tests/features/test_scrap_shop_pager.gd` (statisch, headless-sicher):
  Seitenzahl-Berechnung (0/1/5/6/11 Karten → 0/1/1/2/3 Seiten), Clamping
  der Seitennavigation, `set_bought` deaktiviert Klickpfad.
- Bestehende Tests (`test_scrap_shop_catalog`, post_biome-bezogene) bleiben
  grün; Kauf-Logik unverändert.
- Headless-Scene-Load `post_biome_selection.tscn` fehlerfrei.
- Manuell: Run bis Biom-Ende — Kauf, Blättern, Waffe vergessen, Settings,
  Weiter-Confirm, Quit-Confirm inkl. Coin-Auszahlung am Main-Menü prüfen.

## Nicht-Ziele

- Keine Änderung an Preisen, `ScrapShopCatalog`, Drop-Logik oder
  `RunRewardResolver`-Formeln.
- Kein neues EventBus-Signal (der bestehende `scrap_gained`-Ping genügt).
- Keine .tscn-basierte UI (Code-Build wie alle MMC-Screens); einzige
  Szenen-Nutzung: die bestehende `powerup_card.tscn`.

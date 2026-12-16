# Changelog — Meat Machine Cycle

## v0.4 (MMC2D_v0.4) — 2026-12-14 · Wrap-Around-Maps für alle 9 Biome

Abzweigung von MMC2D v0.34 (`f6e6878b3`) mit komplett neuen, nahtlosen Wrap-Around-Maps
inklusive gebackener Böden, 3/4-Wände, gebackener Props und Live-Animationen für alle
9 Kampagnen-Biome.

### Added

- **Biom 2 (`02_server` — Server-Katakomben) Hybrid-A-Redesign „Aus einem Guss", Größen-Kalibrierung aller Gegner/Elites/Bosse & Boss-Bomben-Cleanup (2026-12-16):**
  - **Biom 2 Hybrid-A-Map & neue handgezeichnete Serverraum-Props (`tools/wrap_maps/hybrid_a_server.py`, `tools/wrap_maps/hybrid_kit/02_server/`):**
    - Kompletter Neuaufbau der `3072×1152`-Tube-Map (`texture_filter: "linear"`, `reach=100.0%`, 0 Legacy-Props) im einheitlichen Biom-1-Grafikstil mit 3 handgezeichneten Boden-Kits (`tile_server_raised`, `tile_server_grate`, `tile_server_control`) und 17 neu generierten Serverraum-Props (Blade-/Firewall-/Damaged-/Twin-Reel-Tape-Racks, Quantum Core-Switch-Pillar, Cryo-Kühltanks, UPS-Trafobänke, Glasfaser-Patch-Schränke, 3-Monitor-NOC-Desk, Oszilloskop-Werkbank, IT-Crash-Cart, Boden-Abluftlüfter, Boden-Wartungsluken, CO2-Löscher/Warnschild, Kisten/Kabeltrommel sowie 2 neue zerstörbare Automaten unter `assets/wrap_maps/hybrid_02_server/`).
    - **6 logisch gruppierte, asymmetrische Rechenzentrums-Zonen:** Power-Substation über die X-Wrap-Naht, West Cold-Aisle Blade-Rack-Vault (inkl. funkendem/rauchendem Schadens-Rack + Crash-Cart), zentraler achteckiger Core-Switch-Raum „Der Kern", Nord-Cryo-Kühlhalle mit Edelstahl-Kühlleitungen, Süd-NOC-Operations-Bay (3 schräge Monitore + dampfender Kaffee + Werkbank) und Ost-Firewall- & Magnetband-Archiv.
    - **8 selbstöffnende Panzerschleusen (`style: "airlock"` in `WrapMapAnimator`):** Annäherungsgesteuerte Stahlschleusen mit Cyan-Sichtschlitz, Gelb-Schwarz-Warnkante, Schwellen-LEDs und Amber→Smaragd-Statusleuchten.
    - **Pixelgenau kalibrierte Live-Animationen (`WrapMapAnimator`):** 10 perspektivische Monitor-/Funken-`quad`s (`crt_terminal_hybrid`, `crt_smoke_glitch`) + 5 neue zurückhaltende Datacenter-Effekte (`server_rack_leds_hybrid`, `cryo_tank_hybrid`, `floor_fan_hybrid`, `fiber_channel_hybrid`, `tape_reels_hybrid`) sowie `coffee_steam`.
  - **Größen-Kalibrierung aller Gegner, Elites (`1.5×`) & Bosse (`2.0×–3.0×`) relativ zu Klaus (`74.0 px`):**
    - Alle 87 regulären Gegner- und Elite-Szenen über alle 9 Biome proportional zu Klaus v2 (`74.0 px`) inkl. Kollisions-/Hurtbox-Skalierung (Durchgangs-Clamp `<= 26 px`) abgeglichen; `HrTribunal` auf `2.32×–2.33×` Klaus nachbalanciert.
    - `EliteScaling.VISUAL_SCALE` auf **`1.5`** angepasst (`scripts/core/elite_scaling.gd`) und alle 16 dedizierten Elite-Szenen auf `1.45×–1.50×` Klaus (`107–111 px`) kalibriert; alle 27 Bosse verifiziert in `[2.24×, 2.92×]` Klaus.
  - **Fix für nach Boss-Tod hängenbleibende Bomben & Warnringe:**
    - `CeoMech` (`scripts/enemies/ceo_mech.gd`), `ServerCloudBossP1` (`server_cloud_boss_p1.gd`), `GewichtheberBoss` (`gewichtheber_boss.gd`) und `KantineSuppentopfBoss` (`kantine_suppentopf_boss.gd`) tracken aktive Bomben/Warnmarker und räumen sie bei `_on_died()`, `_exit_tree()` sowie über unabhängige Safety-Net-TTLs garantiert ab.
  - **Level-Reset zu Beginn jedes Bioms (Power-Ups bleiben erhalten):**
    - `RunManager.advance_arena()` setzt `xp_level = 1`, `xp_current = 0` und `last_weapon_offer_level = 0` zurück (während `applied_upgrade_ids`, `saved_weapon_ids`, `hp_fraction_on_exit`, `scrap` und `weapon_offer_pending` vollständig erhalten bleiben).
    - `XPManager.reset_level_for_biome()` (`scripts/pickups/xp_manager.gd`) wird bei Arena-Übergängen in `ArenaBootstrap.restore_player_state()` (SP) und `CharacterController.coop_carry_restore()` (Koop) aufgerufen und hält `RunManager.xp_level`/`xp_current` live synchron, sodass die XP-Kurve in Biom 2+ wieder bei Level 1 (`0 / 16 XP`) startet statt bei exponentiell hohen Biom-1-Leveln einzufrieren.
  - **Automatisierte Verifikation (alle Suiten 0 failed):** `test_wrap_maps` (`156/0`, 27 kalibrierte CRT-Quads + Biom-2-Airlocks), `test_entity_proportions` (`89/0`, inkl. Live-Cleanup-Tests für `CeoMech` & `ServerCloudBossP1`), `test_pixel_shadows` (`133/0`), `test_enemy_wayfinding` (`87/0`), `test_minimap_and_routes` (`153/0`), `test_map_quests` (`163/0`), `test_puss_shop` (`160/0`, inkl. Biom-1→Biom-2-Level-Reset & Power-Up-Erhalt), `test_result_screens` (`85/0`), `test_pickup_stability_and_magnet` (`39/0`), `test_selection_unlocks_and_merge` (`79/0`).
- **Nahtlose Wrap-Around-Maps für alle 9 Biome** (`assets/wrap_maps/*_{base,wall_top}.png`,
  `data/wrap_maps/*.json`) erzeugt über `tools/generate_wrap_maps.py`:
  - **7× 2D-Torus (`3072×3072 px`, X+Y-Wrap):** Büro-Komplex, Penthouse-Etage, Recycling-Anlage,
    FleshTek Labor, FleshTek Außenstelle, Firmenfitnessstudio, Die Cloud.
  - **2× Horizontale Tube (`3072×1152 px`, X-Wrap, feste Nord-/Südwände):** Server-Katakomben,
    Die Kantine.
- **Godot Wrap-Around-Runtime (`scripts/rooms/wrap_map/`):**
  - `WrapMapData` (JSON-Loader, Wrap-Mathematik, Begehbarkeit, Kantine-Pfützen, sichere Spawns).
  - `WrapMapRenderer` (3×3 Torus / 3×1 Tube Kachel-Rendering + `wall_top`-Overlay + Layer-1-Collider
    getrennt nach `map_wall` und `low_prop`+`decoration`).
  - `WrapMapAnimator` (gebatchte ~24-FPS-Animationen für 25 Effekttypen: CRT-Flackern,
    Glasfaser-Impulse, Server-LEDs, Kühltanks, Gold-Schimmer, Suppenkessel, Förderbänder,
    Schredder-Walzen, Verbrennungsglut, Augapfel-Tank, Bio-Adern, Inkubator, Tentakel,
    Sprintbahn, Neon-Kettlebell, Matrix-Code, Datenstrom-Brücken, 404-Beacons, GPU-Lüfter u. a.).
  - `WrapWorldController` (atomarer World-Shift mit `0.00 px` Kamerasprung beim Kachelwechsel,
    Offscreen-Wrap für Gegner/Pickups/Destructibles, feste Slots für zerstörbare Wasserspender
    und Snack-Automaten).
- **Automatisierte Verifikation (`tests/wrap_map/test_wrap_maps.tscn`):** 85 Assertions zu
  Topologie, Spawn-Sicherheit, 9-Kachel-Rendering, World-Shift, Offscreen-Wrap, Projektil-Wandstopp
  vs. Prop-Überflug und Kantine-Pfützen (`85 passed / 0 failed`).
- **Map-Quests adaptiert aus MMC (alle 9 Wrap-Around-Biome, SP + Koop):**
  - `MapQuestSpawner`, `QuestRewardMath`, `ZoneCaptureMath`, `EliteScaling` und 3 POI-Typen
    (`ZoneCapturePoi` inkl. 8 % Goldene Zone mit Bonus-Coins/XP + garantierter Epic/Legendary-Injektion,
    `ChestPoi`, `EliteTriggerPoi` mit `2.5×` Sofort-Reward + `1.6×`/`6× HP`/`2× DMG` Biom-Elite).
  - Wrap-Map-Integration über `WrapMapData` (garantiert begehbare Spawns bevorzugt außerhalb des Viewports,
    nie in Wänden oder Cloud-Void) & `WrapWorldController` (`quest_poi`-World-Shift & kürzestes Wrap-Window).
  - UI im MMC2D-v0.4-Neon-Look: `QuestIndicator` (Randpfeil mit BossIndicator-/HUD-Ausweichen +
    On-Screen-Pendelpfeil) & `WeaponSwapPanel` (Slot-0-Startwaffe geschützt, Slot-1-Tausch oder
    Ablehnen für Coins + XP, parallel zum bestehenden Level-5-Waffenangebot).
  - Character-Unlocks wie in MMC: `Dr. Fleisch` (50 Map-Quest-Elites), `Robert` (50 Zonen-Quests),
    `ALBUNE` (100 Truhen) inkl. Lifetime-Persistenz in `MetaProgression`, `[x/50]`/`[x/100]`-Fortschritt
    im Character-Select und aktualisierten Hinweisen im Unlock-Shop.
  - Automatisierte End-to-End-Testsuite `tests/map_quest/test_map_quests.tscn` (`154 passed / 0 failed`).
- **Minimap, TAB-Vollkarte & Q-Routen-Chevrons adaptiert aus MMC (alle 9 Wrap-Around-Biome):**
  - `WrapMapRouter` (`scripts/rooms/wrap_map/wrap_map_router.gd`): 48-px-A\*-Routing auf Torus- (`64×64`)
    und Tube-Wrap-Maps (`64×24`) inkl. Diagonal-Corner-Guard, Wrap-Naht-Abkürzungen, Line-of-Sight-Glättung
    und `500 ms` Ziel-Cache (`cached_path` / `heading_for`).
  - `RouteGuide2D` (`scripts/ui/route_guide_2d.gd`, Aktion `show_route`: `Q` / Gamepad `R2`): dauerhafter
    **An/Aus-Toggle** (ohne Auto-Timeout, Key-Echo-sicher) für animierte, dunkel konturierte Boden-Chevrons
    (ohne Bodenlinie, `reduced_motion`-kompatibel, Phasenversatz bei Doppelrouten) zum nächsten **Boss (Orange)**
    und zur aktiven **Map-Quest** (**Cyan** Zone / **Gold** Goldene Zone / **Grün** Truhe & Elite-Trigger).
  - `WrapMinimap` (`scripts/ui/wrap_minimap.gd`, Aktion `toggle_map`: `TAB` / Gamepad `Select`):
    - Spielerzentrierte **HUD-Minimap** oben rechts bündig unter `StatsRow` (verschiebt `ACQUIRED MODS`
      sauber und bündig darunter, 0 px Überlappung), periodisches 3×3/3×1-Kachel-Rendering, 30-Hz-Update,
      vorgerenderte Biom-Kartentextur (Wände, Glaswände, Props, Kantine-Pfützen, Cloud-Void-Schächte),
      Gegner/Elite/Boss/Quest-Marker, Live-`[Q ●]`-Statusanzeige & aktive Q-Routen-Polylines.
    - **TAB-Vollkarte** auf eigenem `CanvasLayer 12` über dem HUD (Spiel läuft weiter, schließt automatisch
      bei Pause/Upgrade/Waffentausch): 1 vollständige Periode zentriert um den Spieler (Torus X+Y, Tube X),
      Header/Legende/Hinweis (`TAB schließt · Q Route an/aus`) in 5 Sprachen (`Loc`).
  - **Pfadgeführte Offscreen-Pfeile:** `QuestIndicator` und `BossIndicator` richten Offscreen-Randpfeile
    über `WrapMapRouter.heading_for()` um Wände herum auf den nächsten begehbaren Wegpunkt aus und weichen
    der HUD-Minimap dynamisch aus.
  - Automatisierte Verifikation `tests/minimap_route/test_minimap_and_routes.tscn` (`140 passed / 0 failed`).
- **PUSS-Shop im Pixelart-Look nach Biom-Win (MMC-Logik, Formular 27B/6 entfällt):**
  - **Flow:** `Biom-Win → VictoryScreen → PUSS-Shop → direkt nächstes Biom` (`RunManager.get_next_arena_scene()`,
    `EventRoom` / Formular 27B/6 wird nicht mehr zwischengeschaltet).
  - **Pixelart-Bühne & Konsole** (`assets/ui/puss_shop/puss_bg_pixel.png`, `scripts/ui/post_biome_selection_controller.gd`):
    640×360 Pixelart-Ausgabeschalter (`TEXTURE_FILTER_NEAREST`), kompakte Pixel-Konsole mit animiertem
    Scrap- & Quittungszähler, 3 Tabs (`ANGEBOT`, `WAFFE VERGESSEN`, `LAUF`, wechselbar per Maus/`Q`/`E`/`←`/`→`/`LB`/`RB`),
    Pixel-Icon-Rahmen in Rarity-Farben, `✓ GEKAUFT`-/`ZU TEUER`-Feedback, Pixelart-Confirm-Modal und direktem `WEITER →`-Button.
  - **MMC-Waffen- & Upgrade-Regeln:** Gekaufte Power-Ups werden mit genau 1 Stack ins nächste Biom übernommen,
    ungekaufte Drops des Bioms sauber entfernt; Tab `WAFFE VERGESSEN` schützt Slot 0 (Startwaffe) und setzt beim
    Vergessen einer Zweitwaffe `RunManager.weapon_offer_pending = true` (`RunManager.should_offer_weapon()` in
    `arena_main.gd`, `wave_arena_main.gd`, `main.gd` -> sofortiges Waffenangebot beim nächsten Level-Up).
  - **Unlock-Kontinuität:** Abschluss des PUSS-Shops zählt für `event_rooms_this_run` / `event_rooms_completed`,
    sodass `Jürgen` (`[x/15]`, Hint aktualisiert auf *15 PUSS-Shops besuchen*) und das 10-Stationen-Achievement
    weiterhin freischaltbar bleiben.
  - Automatisierte Verifikation `tests/puss_shop/test_puss_shop.tscn` (`142 passed / 0 failed`).
- **Gegner- & Boss-Wayfinding (`WrapFlowField`) über alle 9 Wrap-Around-Biome:**
  - `WrapFlowField` (`scripts/rooms/wrap_map/wrap_flow_field.gd`, automatisch aktiv via `WaveArenaMain._setup_wrap_map()`):
    32-px-Begehbarkeitsgrid (`96×96` Torus / `96×36` Tube) mit 3 Klassen (`CELL_FREE`, `CELL_PROP` mit `16 px` Margin
    für Pflanzen/Schreibtische/Racks/Theken, `CELL_WALL` mit `18 px` Margin für Architekturwände, Tube-Nord/Süd-Grenzen
    und Cloud-`void_chasm`-Schächte), Dial-4-Bucket-Kürzeste-Wege-Sweep (O(V), nur bei Zellwechsel des Spielers,
    Koop-sicher gedrosselt), O(1)-`sample_direction()` mit Open-Ground-LOS-Bypass, 2-Schritt-Corner-Safe-Lookahead
    und sofortigem Margin-Escape.
  - **Zentrales Steering & Wall-LOS in `EnemyBase`:**
    - `get_navigation_direction_to_player()` (Flow-Field + lokaler Tangenten-Slip für dynamische Destructibles wie
      Wasserspender/Automaten) vs. `get_direction_to_player()` (bleibt für direktes Zielen/Charges).
    - `has_line_of_sight_to_player()` testet reine `wall_rects` (Fernkämpfer wie `Spam Bot`, `Performance Reviewer`
      und Gym-Ranged-Mobs bleiben nicht mehr hinter Wänden stehen, sondern wechseln in `Chase`, laufen durch Türen und
      schießen erst bei freier Sicht — über niedrige Props wie Pflanzen/Schreibtische feuern sie weiterhin frei).
    - `_apply_separation_steering()` prüft `WrapFlowField.is_pos_clear()`, damit Horden-Separation keine Gegner mehr in
      Wände oder Pflanzen drückt.
  - **Vollständige Abdeckung:** Alle gemeinsamen States (`EnemyChase`, `EnemyAttackRanged`, `EnemyAttackMelee`,
    `EnemyIdle`, `EnemyTankChase`, `EnemySuicide`, `EnemySupportHeal`, `BossAttack`, `PerformanceReviewerAttack`,
    `PlAktenCharge`), AI-Behaviors (`PatrolChase`, `SuicideBehavior`) sowie alle 32 Custom-Movement-Bosse & -Mobs
    (Büro, Kantine, Recycling/Paperless, FleshTek, Gym) umgestellt.
  - Automatisierte Verifikation `tests/wayfinding/test_enemy_wayfinding.tscn` (`87 passed / 0 failed`: 100 %
    Reachability in allen 9 Biomen, Cloud-Void-Schutz, Live-Physik-Ausbruch von Cubicle Drones, Spam Bots &
    Abteilungsleiter-Boss aus der Biom-1-Ecke + Schreibtisch-Insel-Umrundung).
- **Tastatursteuerung (`A`/`D` + `Space`), striktes Unlock-Shop-Gating & kombinierte Karte `Überdruck-Kaliber`:**
  - **Auswahl per `A`/`D` + `Space`:** `UpgradeSelectionController` (Power-Ups & Waffen, direkter Startfokus
    auf Karte 0 mit Neon-Cyan-Fokusrahmen, Space-Release-Guard gegen Dash-Durchschlagen, aktualisierte Hinweise
    `UPGRADE_HINT_KB`), `WeaponSwapPanel` (Map-Quest-Waffentausch) und `PostBiomeSelectionController` (PUSS-Shop:
    `A`/`D` Tabs & Confirm-Modal, `W`/`S` Zeilen, `Space` Aktion, `PUSS_HINT_KEYS`) in allen 5 Sprachen.
  - **Striktes Unlock-Shop-Gating:** Entfernt den Gesperrte-Waffen-Fallback (`available = unowned`) aus
    `arena_main.gd`, `wave_arena_main.gd` und `main.gd` (leerer Unlock-Pool fällt sauber auf Power-Up zurück);
    filtert `ArenaBootstrap.apply_random_start_weapon()` auf `MetaProgression.has_weapon_unlocked()`; verhindert
    doppelte/gesperrte Zone-Capture-Waffen in `MapQuestSpawner`; doppelter Schutz für gesperrte Waffen und
    Unique-Power-Ups (`LEISTUNGSPAKET`) in `UpgradeManager.generate_choices()` & `UpgradeSelectionController`.
  - **Kombinierte Karte `Überdruck-Kaliber` (`projektil_groesse`):** Vereint *Massekaliber* und die 3
    *Überdruckventil*-Karten (`S`/`M`/`L`) in eine `RARE`/`CHROME`-Karte (`+25%` Projektilgröße & Hitbox via
    `ProjectileSizeEffect` + `+15%` Zonen-Radius via `bonus_aoe_size_percent`), inkl. neuer Pixelart-Grafik
    (`assets/ui/powerups/sliced/icons/powerup_icon_ueberdruck_kaliber.png`), kombinierter 5-Sprachen-Beschreibung
    und Legacy-ID-Normalisierung (`UpgradeRegistry.normalize_id()`).
  - Automatisierte Verifikation `tests/upgrades/test_selection_unlocks_and_merge.tscn` (`79 passed / 0 failed`),
    gesamt alle 8 Suiten **794 passed / 0 failed**.
- **Pickup-Fix („keine Drops mehr ab höherem Level") & Port von `MagnetPickup` aus 3D-MMC:**
  - **Root-Cause-Fix (`ScreenShakeSystem` & Top-Down-Physik):** `404 Not Found` (`glitch_404_effect.gd`) löste beim
    Jackpot `ScreenShakeSystem.freeze_frame(50)` mit `Engine.time_scale = 0.0` aus. Im laufenden Physik-Tick führte
    `delta == 0.0` in `CharacterBody2D.move_and_slide()` zu `real_velocity = NaN`; im Default-`MOTION_MODE_GROUNDED`
    erbte der Spieler bei Gegnerkontakt `NaN` als `global_position`, was Godots 4.8 `GodotBroadPhase2DBVH` dauerhaft
    vergiftete (keine `area_entered`/`body_entered`-Events mehr für den Rest des Bioms).
  - `ScreenShakeSystem` (`scripts/systems/screen_shake.gd`) nutzt nun `MIN_FREEZE_TIME_SCALE = 0.02` statt `0.0`;
    `CharacterController` und `EnemyBase` laufen im Top-Down-Modus `MOTION_MODE_FLOATING` mit initialisiertem
    `_last_finite_position`; `WrapWorldController` und `QuestIndicator` (`Rect2.has_point(NaN)`) haben `is_finite`-Guards.
  - **Härtung von `MagnetArea` & allen Pickups:** `MagnetArea` übernimmt `stats.magnet_multiplier` direkt in `_ready()`
    (damit Meta-Boni wie *Magnet-Implantat* auch in Biom 1 sofort greifen) und ergänzt einen leichten 10-Hz-Distanz-Sweep
    als Backup zu `area_entered`. `XPGem`, `HealthPickup`, `MeatcoinPickup` und `RedactedFile` prüfen `COLLECT_DISTANCE`
    vor dem Schritt und klemmen mit `minf(dist, speed * delta)` gegen Overshooting.
  - **`MagnetPickup`-Port (`scripts/pickups/magnet_pickup.gd`, `assets/pickups/magnet_pickup.png`):** 1:1 aus 3D-MMC
    portiert — flache **2 % Drop-Chance** (ohne Luck-Scaling) an allen 3 Gegner-Tod-Stellen (`enemy_base.gd`,
    `pl_schrott_raeuber.gd`, `enemy_suicide.gd`), gesäubertes Hufeisen-Sprite ohne Chroma-Grün-Reste, Gruppen `"pickup"`
    & `"magnet_pickup"`, Wrap-Seam-kompatibel (`WrapWorldController`), saugt beim Einsammeln alle Pickups der gesamten
    Arena an (XP, Meatcoins, Heilung, Redacted Files, weitere Magnete) inkl. Dual-Ring-Cyan-Schockwelle und SFX.
  - Automatisierte Verifikation `tests/pickups/test_pickup_stability_and_magnet.tscn` (`39 passed / 0 failed`),
    gesamt alle 9 Suiten **833 passed / 0 failed**, plus 3 Live-Vulkan-Screenshots in `docs/pickups_magnet_v0.4/`.
- **Neues Pixelart-Hauptmenü & 2-Spalten-Pixelart-Pause-Menü (passend zum MEAT-CORP-Setting):**
  - **Gemeinsames Pixelart-Terminal-System (`scripts/ui/pixel_menu_style.gd`, `assets/ui/pixel_menu/`):**
    14 handgepixelte 3×-skalierte 9-Slice-UI-Sprites (`panel_terminal`, `panel_inset`, `panel_badge_amber/cyan`,
    `header_hazard_strip`, sowie Normal/Hover-Button-Varianten in Amber, Cyan, Grün, `UITheme.DANGER` & Disabled),
    `TEXTURE_FILTER_NEAREST`, `silkscreen_bold/regular` + `jetbrainsmono` und nicht-mutierender `>`-Fokus-Cursor.
  - **Hauptmenü (`scenes/ui/main_menu.tscn`, `scripts/ui/main_menu_controller.gd`, `scripts/ui/menu_pixel_atmosphere.gd`):**
    Neuer `640×360` Hi-Bit-Pixelart-Hintergrund (`menu_bg_pixel.png` im v0.4-PUSS-Shop-Stil: dunkle linke Stahlwand
    für maximale UI-Lesbarkeit + regennasses MEAT-CORP-Nachtbüro mit Skyline, Neon-Schild, Schreibtisch, CRT-Monitor,
    warmer Bernstein-Lampe, Kaffeetasse & Pflanze), neues freigestelltes Pixelart-Logo (`menu_logo_pixel.png`),
    subtile `Reduced-Motion`-fähige Pixel-Atmosphäre (Pixel-Regen im Fenster, nahtloses radiales Neon-/Lampen-Atmen,
    CRT-Scanline, Kaffeedampf, Schaltkasten-LEDs), Pixel-Terminal-Rahmen mit Hazard-Strip & `● ONLINE`-Status,
    Amber-`MeatCoins`-Badge mit Coin-Icon, Best-Run-Pixel-Terminal, `Save-Verwaltung`-Badge und volle `W`/`S`/Pfeile +
    `Space`/`Enter`-Navigation über alle 6 Buttons in allen 5 Sprachen.
  - **2-Spalten-Pixel-Terminal Pause-Menü (`scenes/ui/pause_menu.tscn`, `scripts/ui/pause_menu_controller.gd`):**
    Komplett neu strukturiert — durchgehende Kopfzeile (`// PAUSE //`, Charakter + aktuelles Biom, Live-Ticker-Badge
    `ZEIT | KILLS | LEVEL`), linke Spalte mit Pixel-Aktionsbuttons (`WEITER` in Signal-Grün, `NEUSTART`, `OPTIONEN`,
    `HAUPTMENÜ`, `BEENDEN` in `UITheme.DANGER`), rechte eingelassene CRT-Mitarbeiterakte mit aktiven Waffen-Chips
    (inkl. Pixelart-Waffen-Icons via `CardView.from_weapon()`) und allen 11 Charakter-Stats im 2-Spalten-Grid;
    pixel-gestylte `ConfirmationDialog`-Fenster (`SWARM-BUG-65`), `OptionsMenu`-ESC-Guard (`SWARM-BUG-20`), volle
    `W`/`S` + `Space`/`Enter` + `ESC`-Navigation und 5-Sprachen-Support.
  - Automatisierte Verifikation `tests/ui/test_pixel_menus.tscn` (`58 passed / 0 failed`), gesamt alle 10 Godot-Suiten
    **891 passed / 0 failed** + 3/3 `pytest`-Menü-Regressionschecks, plus 4 Live-Vulkan-Screenshots in
    `docs/pixel_menus_v0.4/`.
- **Heil-SFX −50 %, sichtbare Biohazard-Spitter-Zone (alle Boden-AoEs auf Wrap-Maps) & Pixelart-Redesign für Shop, Charakter- und Biomauswahl:**
  - **Heil-Sound um 50 % reduziert (`scripts/core/sfx_connector.gd`):** `SFX.play("pickup_health", -21.0)` auf
    `-27.0 dB` (`-6.0 dB` = 50 % Amplitude) gesenkt.
  - **Biohazard-Spitter-Zone & alle Boden-AoEs auf Wrap-Maps sichtbar (`scripts/rooms/wrap_map/wrap_map_renderer.gd`,
    `scripts/weapons/biohazard_zone.gd`, `scripts/weapons/biohazard_spitter_projectile.gd`, `scripts/weapons/biohazard_puddle.gd`):**
    - Root-Cause behoben: `WrapMapRenderer` setzte bisher `z_index = -100` (und `WrapMapAnimator` `+10`), wodurch der
      Wrap-Boden sämtliche Boden-AoE-Zonen (`z_index = -4095`, z. B. `BiohazardZone`, `Gas9Cloud`, `MikrowelleZone`,
      `PagerSlowZone`, `AcidPuddle`, `CoolingFluidZone`, `KantinePfuetze`, `PlTonerPuddle`) vollständig verdeckte.
      `WrapMapRenderer` rendert nun absolut auf `z_index = -4096` (`z_as_relative = false`), `WrapMapAnimator` auf
      relativem `0` — identisch zur kanonischen Boden-Ebene aller Legacy-Arenen.
    - `BiohazardZone` nutzt nun `TEXTURE_FILTER_NEAREST` auf `hz_slime_pool.png`, startet mit `0.82` Alpha (volle
      Sichtbarkeit über 65 % Laufzeit, sanfter Ausblend-Fade in den letzten 35 %) und zeichnet einen pulsierenden
      Gift-Grenzring synchron zu `apply_size_scale()`.
    - `BiohazardSpitterProjectile._despawn()` spawnt die sichtbare `BiohazardZone` + `Gas9Cloud` nun auch bei
      Max-Range-Bodenaufschlag ohne vorherigen Gegner-/Wandtreffer.
  - **3 neue Hi-Bit-Pixelart-Menüs im MEAT-CORP-Terminal-Stil (`PixelMenuStyle`, `TEXTURE_FILTER_NEAREST`,
    `silkscreen_bold/regular` + `jetbrainsmono`, `assets/ui/pixel_menu/{shop,char_select,biome_select}_bg_pixel.png`):**
    - **Corporate Benefits Unlock-Shop (`scenes/ui/unlock_shop.tscn`, `scripts/ui/unlock_shop_controller.gd`):**
      Pixelart-Tresor-Hintergrund (`640×360`), zentriertes `panel_terminal`-Terminal mit Hazard-Strip, Amber-`MeatCoins`-Badge
      (`coin_01.png`), 5 Fortschritts-Tabs (`BONI`, `WAFFEN`, `CHARAKTERE`, `ARTEFAKTE`, `LEISTUNGSPAKET`) inkl. `Q`/`E`-Wechsel
      und `ESC`-Zurück, `84×84`-`NEAREST`-Icon-Rahmen, Tier-Pips, kompakte Buy/Refund/Owned-Pixel-Buttons (Single-Source-Preise
      aus `MetaShopCatalog` unverändert).
    - **Charakterauswahl (`scripts/ui/character_select_new_controller.gd`):**
      MEAT-CORP-HR-Schleuse mit 3 beleuchteten Stahl-Podesten (animierte `NEAREST`-Walk-Sprites direkt auf den Podesten,
      klickbare Seiten-Podeste, `<`/`>`-Pfeile, 13 klickbare Pips, `A`/`D`/`Space`/`Enter`/`ESC`) und rechter
      Pixelart-Mitarbeiterakte (Passiv-Inset, symmetrisches 2×3-Stat-Grid inkl. `DODGE`, `86×86`-Startwaffen-Box,
      eingerahmte `PERSONALNOTIZ`, HR-Freigabe-/Sperr-Banner, Debug-Panel erhalten).
    - **Biomauswahl (`scripts/ui/biome_select_controller.gd`):**
      MEAT-CORP-Lastenaufzugschacht mit 3 pixelgerahmten Etagen-Monitoren (`NEAREST` auf `assets/ui/levels/*.png`),
      9 klickbaren Etagen-Pips (`01`–`09`), `A`/`D`/`Space`/`Enter`/`ESC` und rechtem Einsatz-Briefing (2×2-Taktik-Grid
      mit Dauer, Gegnern, Sektor-Typ & Zugang, 5-Segment-Gefahrenbalken inkl. Klassifizierung für Biom 9,
      `SCHICHT-PROTOKOLL` und aktiver Mitarbeiter-Ausweis mit Porträt).
  - Automatisierte Verifikation `tests/ui/test_shop_char_biome_and_fixes.tscn` (`34 passed / 0 failed`), gesamt alle
    12 Godot-Suiten **992 passed / 0 failed** + 10/10 `pytest`-Regressionschecks, plus 5 Live-Vulkan-Screenshots in
    `docs/pixel_menus_v0.4/v2_*.png`.
- **Zonen-Quest-Abschluss-Fix & Magnet-Droprate −50 %:**
  - **`ZoneCapturePoi` (`scripts/weapons/zone_capture_poi.gd`):** Ersetzt `if not is_equal_approx(next, _progress):`
    durch exakten Float-Vergleich `if next != _progress:`. Durch Godots `CMP_EPSILON = 1e-5` blieb `_progress`
    bei hohen FPS bzw. kurzen `freeze_frame`-Deltas im Fenster `(0.99999, 1.0)` hängen (Kreis visuell voll,
    `set_visual_progress(1.0)` & `_complete()` wurden übersprungen, bis man die Zone verließ und neu betrat).
    Zudem `z_index = -4092` sauber über Wrap-Boden (`-4096`) / Boden-AoEs (`-4095`) / Rauch (`-4093`) und stets
    unter Charakteren. Neue Regressionstests (CMP_EPSILON-Trap, `0.0001s`-Delta, 1000-FPS-Vollfüllung) in
    `tests/map_quest/test_map_quests.gd`.
  - **`MagnetPickup` (`scripts/pickups/magnet_pickup.gd`):** Flache Droprate um 50 % reduziert von `0.02` (**2 %**)
    auf `0.01` (**1 %**) pro Gegner-Tod; Regressionstest in `tests/pickups/test_pickup_stability_and_magnet.gd` angepasst.
- **Neues Hi-Bit-Pixelart-Schattensystem (`PixelShadow`) für alle Spieler, Gegner & Bosse (entfernt alte Blur-Halos):**
  - **Alte Blur-Schatten entfernt:** Komplette Entfernung der alten Ganzkörper-Gauß-Blur-Halos (`shadow_blur.gdshader`,
    `scale 1.28×1.03`, `TEXTURE_FILTER_LINEAR` + 25–36× CPU-`ImageTexture`-Extraktion beim Spieler-Spawn) aus allen 7
    Sprite-Skripten (`player_sprite.gd`, `enemy_sprite.gd`, `walk_loop_sprite.gd`, `hover_loop_sprite.gd`,
    `hover_bob_sprite.gd`, `office_drone_sprite.gd`, `patch_tuesday_sprite.gd`). Deko-/Prop-Schatten (`R5-VFX-03`) bleiben
    unberührt.
  - **Neues [`PixelShadow`](scripts/components/pixel_shadow.gd)-System (`assets/vfx/shadows/pixel_shadow_{sm,md,lg}.png`,
    `tools/generate_pixel_shadows.py`):**
    - 3 auflösungsangepasste, integer-gerasterte `NEAREST`-Pixelart-Kontaktschatten (`24×10`, `44×16`, `80×28`) in kühler
      3-Stufen-Mitternachts-Indigo-Palette — konstante Hi-Bit-Texeldichte vom Spieler bis zum 340-px-Boss, **0 Fragment-Shader**,
      **1 GPU-Batch** für alle Schatten auf der dedizierten Bodenebene `z_index = -4091` (`WrapMapRenderer -4096 < AoE -4095 <
      ZoneCapture -4092 < PixelShadow -4091 < Actors`).
    - Statisch gecachte Frame-0-Fuß-Vermessung (`_metrics_cache`): verankert jeden Schatten exakt unter den realen Schuhen/Rädern/
      Tentakeln statt im leeren Transparent-Padding (z. B. `chef_biologin_boss` `foot_frac = 0.80`), trennt Hit-Flash & I-Frame-Blink
      vollständig vom Schatten (Kind am Actor-Root, nicht am `Sprite`), unterstützt Hover-Höhenkompression (`hover_bob_sprite.gd`),
      Spieler-Dash-Streckung (`Reduced-Motion`-sicher) und automatisches `1.6×`-Elite-Scaling.
    - **100 % Abdeckung:** Alle 13 Charaktere (`CharacterController`), alle 125+ Gegner & Bosse (`EnemyBase` inkl. `Sprite`,
      `Sprite2D`, `WalkSprite` & Multi-Bike `GymSpinningKlasse`), Multi-Node-Bosse (`DerChefkochBoss/Kessel`, `DieAgoBoss/Tisch`,
      `HrTribunal`) sowie Summons (`AllyDrone`, `AktenDaemonAlly`).
  - **Dokumentation & Verifikation:** Architektur-/Recherche-Doku unter `docs/pixel_shadows_v0.4/SHADOW_ARCHITECTURE.md`,
    3 Live-Vulkan-Screenshots in `docs/pixel_shadows_v0.4/shadow_*.png`, neue Testsuite `tests/vfx/test_pixel_shadows.tscn`
    (`133 passed / 0 failed`), gesamt alle 14 Godot-Suiten **1.311 passed / 0 failed**.
- **Pixelart-Redesign für Todesscreen & Success/Victory-Screen + 9 biom-spezifische Hi-Bit-Pixelart-Grafiken:**
  - **9 biom-spezifische `640×360` Hi-Bit-Pixelart-Backdrops (`assets/ui/pixel_menu/biome_results/biome_result_01_buero.png` ..
    `09_cloud.png`):** Eigenes, rechts-fokussiertes Pixelart-Szenario für jede der 9 Etagen (Büro-Komplex, Server-Katakomben,
    Penthouse-Etage, Die Kantine, Recycling-Anlage, FleshTek Labor, FleshTek Außenstelle, Firmenfitnessstudio, Die Cloud),
    crisp `TEXTURE_FILTER_NEAREST` im exakten `menu_bg_pixel.png`-Stil.
  - **Gemeinsames Dual-Mood-Atmosphäre-System (`scripts/ui/result_pixel_atmosphere.gd`):** Zentrale Biom-Backdrop-Registry
    (`resolve_biome_index()`, `load_biome_backdrop()`, Charakter-Resolver) + `Reduced-Motion`-sichere Ergebnis-Atmosphäre
    (Notbeleuchtungs-Wash, Crimson-Beacon, Funken & CRT-Glitch im Death-Modus; Amber/Cyan-Glanz & Daten-Funken im Victory-/Finale-Modus).
  - **Todesscreen (`scripts/ui/death_screen_controller.gd`):** Vollständig auf `PixelMenuStyle` (9-Slice-Terminal,
    Hazard-Strip, `silkscreen_bold` + `jetbrainsmono`, 16:9-Wrapper) umgestellt — 2×3 Post-Mortem-Stat-Karten inkl.
    `NEW RECORD`-Badges & Damage-Stat, Fail-Forward `NEXT UNLOCK`-Leiste, `W`/`S`-Tastaturnavigation für Pixel-Buttons,
    schwebende Mitarbeiter-/Sektor-Ausfallplakette mit Porträt und animierter Live-Flatline-EKG-Monitor.
  - **Success-/Victory-Screen (`scripts/ui/victory_screen_controller.gd`):** Vollständig auf `PixelMenuStyle` umgestellt —
    Leistungs-Stempel, strukturiertes Combat-Log mit Bestwerten & `★ REC`-Badges, Inter-Arena-Vorschau auf PUSS-Shop & nächste
    Etage (veraltetes `VIC_BTN_NEXT`-Label in `loc.gd` in allen 5 Sprachen von `NEXT: EVENT ROOM` auf `WEITER: PUSS-SHOP` korrigiert),
    Final-Charakter-Zitat, Sektor-Freigabe-Plakette und `PixelMenuStyle`-Abspann-Dialog (`ESC`-schließbar).
  - **Verifikation:** Neue Testsuite `tests/ui/test_result_screens.tscn` (`85 passed / 0 failed`), plus 6 Live-Vulkan-Screenshots
    & 9-Biom-Übersicht in `docs/result_screens_v0.4/res_*.png`.
- **Vollständige Pixelart-UI-Umstellung aller restlichen Menüs, Overlays & Modals (`PixelMenuStyle`):**
  - **Gemeinsame Controls & Input-Helfer (`scripts/ui/pixel_menu_style.gd`, `ui/cyber/`):**
    - Neue `PixelMenuStyle`-Helfer `make_input_box()`, `style_pixel_line_edit()` und `style_pixel_text_edit()`.
    - `CyberSlider` (Cyan→Amber Pixel-Leiste mit Amber-Endcap), `CyberToggle` (`52×22` Pixel-Kippschalter Grün/Stahl),
      `CyberDropdown` (Cyan/Amber Terminal-Dropdown + Popup) und `cyber_options_theme.tres` komplett von Legacy-Magenta/Rajdhani
      auf `Silkscreen Bold` + `JetBrainsMono` + `TEXTURE_FILTER_NEAREST` umgestellt.
  - **Optionen / Arbeitsvertrag (`options/MMCOptions.tscn`, `options/MMCOptions.gd`):**
    9-Slice-Terminal-Chrome für Sidebar, Content-Panel & Titel-Badge, gepinnter Header mit Hazard-Strip über dem Scroll-Bereich,
    entferntes Legacy-CRT-Scanline-Overlay, `Q`/`E`-Tab-Wechsel (gesichert bei fokussierten Eingabefeldern), gestylter
    Bug-Report-Tab (inkl. `LineEdit`, `TextEdit`, `CyberDropdown`, `CyberToggle` & Pixel-Buttons).
  - **Save-Verwaltung (`scripts/ui/save_management_controller.gd`):** 9-Slice-Terminal (`SaveTerminalPanel`), Hazard-Strip,
    Pixel-Buttons (`Export`, `Import`, `Reset`, `Zurück`), Inset-Statusfeld, `apply_pixel_dialog_theme()` für beide
    Bestätigungsdialoge und `W`/`S`/`ESC`-Navigation.
  - **Koop-Lobby & Koop-Verbunden (`scripts/ui/coop_lobby_controller.gd`, `scripts/ui/coop_connected_controller.gd`):**
    `biome_result_02_server.png`-Pixel-Backdrop (`NEAREST`), 9-Slice-Terminal mit Live-Modus-Badge (`[LAN · ENET]` /
    `[INTERNET · WEBRTC]`), Amber-Beta-Hinweis, `CyberToggle`-Internet-Umschalter, gestylte IP-/Code-Eingabe & `CyberDropdown`,
    alle Action-Buttons im `PixelMenuStyle`, `ESC`-Zurück & Menü-FPS-Cap.
  - **Epilepsie-Warnung, Firmenchronik, Title Screen, Erstes Briefing, Waffentausch & Upgrade-Auswahl:**
    - `epilepsy_warning_screen.gd`: strikt statisches 9-Slice-Sicherheitsterminal (0 Blink-/Flacker-Effekte).
    - `credits_screen.gd`: gedimmter `menu_bg_pixel.png`-Backdrop (`NEAREST`), obere/untere Hazard-Rahmenbalken,
      `Silkscreen Bold`/`JetBrainsMono` (Klick-Skip `SWARM-BUG-64` & `AI IS LOVE`-Pin erhalten).
    - `title_screen.gd`: Amber-Pixel-Badge für `PressAnyKey`, `MEATCORP OS // v…`-Versionslabel (`JetBrainsMono`),
      veraltetes `v0.1.0`-Szenen-Label ausgeblendet.
    - `first_run_overlay.gd`: 9-Slice-Briefing-Terminal, Inset-Steuerungstabelle, scharfer `0px`-Cyan-Fortschrittsbalken
      (`SWARM-UX-11`-Pause & sicheres Dismiss erhalten).
    - `weapon_swap_panel.gd`: 9-Slice-Terminal, Inset-Icon-Box (`NEAREST`), Cyan/Amber-Pixel-Buttons inkl.
      `PixelFocusArrow`-Sync nach `INPUT_DELAY`.
    - `upgrade_selection_controller.gd`: `DOKDO`-Header ersetzt durch `Silkscreen Bold` + Hazard-Strip, scharfer
      `0px`-Amber-Kartenfokusrahmen, `PixelMenuStyle`-Recycle-Button.
  - **Verifikation:** Neue Testsuite `tests/ui/test_remaining_menus.tscn` (`66 passed / 0 failed`), alle 8 geprüften
    Godot-UI-/System-Suiten (`633 passed / 0 failed`), `24/24` statische `pytest`-Regressionschecks bestanden und
    10 Live-1080p-Vulkan-Screenshots in `docs/remaining_menus_v0.4/rem_*.png`.
- **Größenangleichung aller 13 Spieler-Charaktere & aller 27 Bosse relativ zu Klaus (`72.3 px` sichtbare Höhe):**
  - **Spieler-Charaktere (`scenes/characters/*.tscn`):** Alle 12 anderen Charaktere anhand ihrer echten sichtbaren
    Alpha-Bounding-Box und Körper-/Kopfproportionen an **Klaus (`72.3 px` = `1.00×`)** angeglichen (inkl. uniformer
    Scale-Werte): `kosta` (`0.64× → 0.96×`), `albune` (`0.77× → 1.03×` inkl. Stabspitze), `null` (`0.82× → 1.00×`),
    `maxim` (`0.82× → 0.95×` im Bürostuhl), `dr_fleisch` (`0.85× → 1.04×`), `jurgen` (`0.86× → 1.08×` inkl. Besen /
    Kopf auf Klaus-Linie), `unit_404` (`0.86× → 1.02×`), `sabine` (`0.87× → 1.00×`), `roxy` (`0.91× → 0.99×`),
    `robert` (`1.02× → 1.00×`). `klaus`, `ingrid` (`1.00×`) und `carmen` (`1.01×`) unverändert.
  - **Alle 27 Bosse (`2.0×` – `3.0×` Klaus = `144.5 px` – `216.8 px`) inkl. proportionaler Collision-/Hurtboxen:**
    - **Verkleinert (vorher > `3.0×`):** `inkubator_boss` (`4.63× → 2.92×`), `pl_aktenvernichter_boss`
      (`4.05× → 2.61×`), Server-Rack-Triplex (`server_rack_{speicher,prozessor,kuehlsystem}` `3.64×–3.65× → 2.75×`),
      `agile_transformation_boss` (`3.05× → 2.86×`), `der_chefkoch_boss` (`3.02× → 2.86×`, `Kessel` `0.60× → 1.21×`),
      `fleischwolf_ki` (`3.02× → 2.78×` + **Bugfix `DamageSprite`-Scale `2.64` (`4.53×`) → `1.62` (`2.78×`)**),
      `gewichtheber_boss` (`3.01× → 2.88×`).
    - **Vergrößert (vorher < `2.0×` / zu kompakt):** `server_cloud_boss_p3` (`1.74× → 2.81×`),
      `server_cloud_boss_p1` (`1.91× → 2.56×`), `hr_tribunal` (`1.10×–1.78× → 2.09×–2.17×` über lokale Child-Scales,
      ohne normale Office-Gegner zu verändern), `merger_megalith_boss` (`2.07× → 2.35×`), `die_ago_boss` Aktionäre
      (`0.84× → 1.05×` um den `2.68×`-Konferenztisch).
  - **Verifikation:** Neue Testsuite `tests/vfx/test_entity_proportions.tscn` (`47 passed / 0 failed`),
    `tests/vfx/test_pixel_shadows.tscn` (`133 passed / 0 failed` — alle Bodenschatten automatisch angepasst)
    sowie Vorher/Nachher-Lineup-Vergleichsbilder in `docs/entity_proportions_v0.4/`.
- **Komplettes Redesign aller 13 spielbaren Charaktere (einheitlicher Hi-Bit-32-Bit-Cyberpunk-Stil, 3-Richtungs-Animationen & neue Porträts):**
  - **Alle 13 Charaktere (`klaus`, `roxy`, `ingrid`, `carmen`, `sabine`, `kosta`, `robert`, `jurgen`, `null`, `unit_404`, `dr_fleisch`, `maxim`, `albune`):**
    - Neue einheitliche **`7×3`-Spritesheets (`672×288 px`, native `96×96 px` Zellen, `Scale 1.0`, `TEXTURE_FILTER_NEAREST`)**
      unter `assets/characters/<id>/<id>_walk_7x3.png`: **Row 0 = Süd (Front)**, **Row 1 = Ost (Rechts; West via `flip_h`)**,
      **Row 2 = Nord (Rücken)** — jeweils **Col 0 = dedizierte Idle-Pose**, **Cols 1..6 = 6-Frame-Walk-Cycle** (bzw. bei **Maxim**
      ein 6-Frame-Rollzyklus auf seinem motorisierten Cyberpunk-Bürostuhl mit drehender 5-Stern-Basis, Federung & pulsierenden Amber-Motor-LEDs).
    - Neue passende **`128×128 px` Hi-Bit-Cyberpunk-Porträts** (`assets/characters/<id>/<id>_portrait_v2.png`) für HUD,
      Charakterauswahl, Biomauswahl sowie Todes-/Victory-Screens.
    - Alle 13 Szenen (`scenes/characters/*.tscn`) und `CharacterData`-Ressourcen (`resources/characters/*_data.tres`) auf native
      `Scale 1.0`, `fps = 10.0`, `has_idle_column = true`, `faces_right = true` und `sprite_has_idle_col = true` umgestellt.
  - **Engine & Pipeline (`scripts/characters/player_sprite.gd`, `scripts/core/character_data.gd`,
    `scripts/ui/character_select_new_controller.gd`, `tools/build_character_sprite.py`):**
    - `PlayerSprite` um `has_idle_column` (still = Col 0 Idle, Bewegung = reiner Walk-Loop über Cols 1..6 ohne Idle-Stottern)
      und `faces_right` (`flip_h` nur bei West-Lauf) erweitert.
    - `CharacterSelectNewController._frame_region()` loopt bei `sprite_has_idle_col = true` sauber Cols `1..6` auf dem Podest.
    - Deterministisches Build- & QA-Tool `tools/build_character_sprite.py` (JPEG-sicheres Chroma-Keying, Multi-Pass- & 1-px-Native-Despill,
      Speckel-Cleanup, outline-schützender Arena-Readability-Lift, exakter Fuß-Baseline-Lock `y=90`, Contact-Sheet- & GIF-Export).
  - **Verifikation & Doku:** Neue Testsuite `tests/vfx/test_character_sprites_v2.tscn` (**654 passed / 0 failed** über alle 273 Zellen,
    0 Magenta-Leak-Pixel, Fuß-Baseline, alle 4 Richtungen & Idle-Snap), gesamt **944 passed / 0 failed** über 6 Godot-Suites
    (`test_character_sprites_v2`, `test_entity_proportions` `47/0`, `test_pixel_shadows` `133/0`, `test_shop_char_biome_and_fixes` `34/0`,
    `test_remaining_menus` `66/0`, `test_character_portraits` `10/0`), plus Galerie, 13er-Lineup & 4 Live-1080p-Vulkan-Screenshots in
    `docs/character_sprites_v0.4/`.
- **Perspektivgenaue Monitor-Overlays (`quad`) & Prop-Animations-Fix (Biom 1, 2, 3 & 7):**
  - **`WrapMapAnimator` (`scripts/rooms/wrap_map/wrap_map_animator.gd`):**
    - Neue Perspektiv-Quad-Helfer (`_get_quad()`, `_quad_pt()`, `_draw_quad_subrect()`) mit vollständigem Rect-Fallback
      für Legacy-Einträge: sämtliche CRT-/LCD-Overlays (`crt_terminal_hybrid`, `crt_smoke_glitch`, `crt_flicker`) werden
      jetzt strikt innerhalb der 4 gebackenen Bildschirm-Ecken gezeichnet — **0 px Überhang auf Kunststoff-Gehäuse/Bezels**.
    - **`crt_terminal_hybrid`:** Glasintegrierter transluzenter Phosphor-Wash statt deckendem Rechteck-Sticker, perspektivisch
      gescherte scrollende Codezeilen, aktive Tippzeile mit blinkendem Cursor, exakt angewinkelte Scanline, sowie eigener
      Kompakt-LCD-Modus für das Kaffeemaschinen-Display (`8×4 px`) ohne überlaufenden Keyboard-Spill.
    - **`crt_smoke_glitch` (zerstörter Cubicle-B-Monitor):** Bewahrt das gebackene zersplitterte Glasloch vollständig
      (kein 80-%-brauner Kasten mehr darüber), ergänzt angewinkelte Amber-Glitch-Streifen, knackige gold-weiße Funken direkt
      aus dem Glasloch und gestufte Pixelart-Rauchwölkchen (`_draw_pixel_wisp()`).
    - **`_draw_coffee_steam()`:** Nutzt ebenfalls gestufte Pixelart-Dampfwölkchen statt glatter Vektorkreise.
  - **Kalibrierte Map-Daten & Generatoren (`data/wrap_maps/{01_buero,02_server,03_ceo,07_fleshtek_outpost}.json`,
    `tools/wrap_maps/{hybrid_a_buero,biomes_1_to_5,biomes_6_to_9}.py`):**
    - Alle **15 Monitore/LCDs in Biom 1 (`01_buero`)** (Cubicle-B/A SW+SE-CRTs, 2er-Schreibtische, Manager-Desks inkl.
      `flip_x`, angewinkelter Konferenz-Laptop, Kaffeemaschinen-LCD) plus **3 CRTs in Biom 2 (`02_server` Cloud-Monitor),
      Biom 3 (`03_ceo` angewinkelter Gold-Laptop) & Biom 7 (`07_fleshtek_outpost` Augapfel-CRT)** auf pixelgenaue `quad`-Polygone
      umgestellt; Generatoren (`add_screen_quad()`) synchron gehalten.
    - Zudem `coffee_steam` am Bistro-Tisch (`#40`, vorher auf leerer Holzplatte) exakt auf die Kaffeetasse, Kaffeekannen-Dampf
      (`#38`) sowie die 3 Wasserspender-Blasen (`#23/#29/#35`) mittig in die blauen Wasserbehälter ausgerichtet.
  - **Verifikation:** Erweiterte Regressionstests in `tests/wrap_map/test_wrap_maps.tscn` (**134 passed / 0 failed**, prüft
    alle 18 CRT-Quads inkl. positiver Flächenorientierung & Animator-Quad-/Fallback-Logik) sowie 14 Live-Vulkan-Zoom-Captures.


### Changed

- **Abgestufte Projektil-Kollision:** Architektur-Wände (`map_wall`) blocken Bewegung sowie
  Spieler- und Gegner-Projektile; flache gebackene Props (`low_prop`) blocken nur Bewegung,
  Projektile fliegen darüber hinweg.
- **Gegner-Navigation (`scripts/enemies/states/enemy_chase.gd`):** Tangentiales Wall-Sliding
  bei Wandkontakt ergänzt.

---

## v0.27 — 2026-06-21 · Koop-Multiplayer (LAN, 1–4 Spieler)

Kompletter kooperativer Multiplayer-Modus: voller Kampagnen-Run mit bis zu 4 Spielern
über LAN/ENet, Host-Authority („Host is God"). Merge `ff8d2c89`. Singleplayer bleibt
byte-identisch (alle Koop-Pfade hinter `CoopManager.is_coop()`).

### Added

- **LAN-Koop für die gesamte Kampagne** — Lobby mit Charakterwahl + Ready-Gate, echter
  Kampagnen-Launch, alle 9 Biome koop-fähig (Office bis Cloud), Biom-für-Biom-Progression
  mit per-Spieler-Carry-Over (HP/Waffen/XP/Upgrades).
- **Host-Authority-Architektur** — der Host simuliert alle Spieler, Gegner, Waffen und
  Schaden; Clients senden nur Input und rendern host→client replizierten State. Kein
  MultiplayerSpawner (deterministische Node-Namen `Player_<peer>`/`Enemy_<seq>`).
- **Boss-Replikation** — Trash, Bosse, Mitose-/Split-Klone, Death-Spawn-Minions; Boss-VFX
  (Enrage-Tint, Reboot-Blitz, Server-Rack-Verbund-Aura inkl. Hit-Flash); .new()-Boss-Hazards
  (Kühlzone/Toxic-/Toner-Pfütze) als visual-only Repliken.
- **Individuelle Progression** — eigenes XP/Level-Up/Upgrades pro Spieler, geteiltes Scrap,
  per-Client-Meta-Boni, nicht-pausierendes Level-Up-Overlay.
- **Down-State + Spectator** — erster Tod beendet den Run nicht mehr; Run endet erst wenn
  alle Spieler down sind; tote Spieler folgen als Zuschauer einem lebenden Teamkollegen.
- **HUD-Koop** — per-Spieler-HP-Balken, Boss-Countdown host→client, Acquired-Mods-Panel
  (inkl. Cross-Biom-Carry), Projektil-Sichtbarkeit auf Clients.

### Fixed / Hardened

- **Host-Authority-Bruch der Hazard-Bosse** — server_rack/chief_wellbeing/printer_jam liefen
  ihre volle AI auf dem Client-Puppet (lokale Schaden-/Slow-Zonen, Sog-Pull, Geister-Minions);
  jetzt client-AI-gegated, Host repliziert alles.
- **Ready-Gate-Timeout-Fallback** — ein Peer, der die Arena nie als ready meldet, blockiert
  den Run nicht mehr dauerhaft (20s-Host-Fallback).
- **Disconnect-Handling** — Client-Drop lässt den Run weiterlaufen; Host-Drop schickt Clients
  ins Hauptmenü (keine Host-Migration im MVP).

### Tests

- `tests/coop/` Unit-Suite (22/0) + `tests/coop/integration/` Headless-Smoke-Suite (24/24,
  je 2-Prozess host+client über ENet). SP-Invariante: `tests/features/` 46/0 durchgehend.

### Known limitations

- macOS-Build unsigniert (Gatekeeper-Quarantäne). Host-Migration nicht implementiert
  (Nicht-MVP). Keine Online-/Internet-Verbindung (nur LAN).

## v0.16 — 2026-06-04 · Save-Management-Menü

Neues Menü zur Verwaltung des Spielstands, erreichbar über einen Textlink
„SAVE-VERWALTUNG" unten rechts im Hauptmenü.

### Added

- **Spielstand exportieren** — sichert die Meta-Progression (MeatCoins, Unlocks,
  Highscores, Lifetime-Stats, Artefakte, Uniques) als einzelne, selbstbeschreibende
  `.mmcsave`-Datei an einen frei wählbaren Ort (nativer FileDialog).
- **Spielstand importieren** — liest eine `.mmcsave` ein und übernimmt sie als
  aktiven Spielstand. Robuste Validierung: Magic-Header, Versions-Gate, zwei
  Checksum-Ebenen (Transport-Korruption + Anti-Tamper-Integrität). Fremde,
  korrupte oder zu neue Dateien werden mit klarer Meldung abgelehnt — kein Crash,
  kein Datenverlust.
- **Spielstand zurücksetzen** — setzt die Progression auf Default (mit
  Bestätigungsdialog).
- **Auto-Backup** vor jeder destruktiven Aktion (Reset/Import) als Rollback-Netz.
- Neues autoload-freies Modul `scripts/core/save_transfer.gd` (headless testbar);
  `MetaProgression` um `export_save()/import_save()/reset_save()` + Signale erweitert.
- i18n in 5 Sprachen. Headless-Tests: `tests/save_management/` (Logik 19/19, E2E 6/6).

## v0.13 — 2026-06-01 · Bugfixes (#32–#34) + Features (Kabelpeitsche / Kantine)

Behebt drei vom Online-Bug-Reporter gemeldete Bugs und setzt zwei Feature-Requests um.

### Fixed

- **#34 — Boss-HP-Leiste blieb nach Despawn hängen.**
  Boss-Pfeil und HP-Leiste hingen an unterschiedlichen Mechanismen: Der Pfeil nutzt
  einen per-Frame `is_instance_valid`-Sweep über die `"boss"`-Gruppe, die HP-Leiste
  verschwand nur via `boss_died`-Signal oder HP≤0. Wurde der Boss still ge-`queue_free`d,
  blieb die Leiste hängen. HP-Leiste an denselben Gruppen-Sweep gekoppelt (Spawn-Frame-
  Guard, Multi-Boss-sicher). → `hud/MMCHud.gd`

- **#33 — Doppeltes Upgrade-Angebot kurz nach Level-Up.**
  Der intendierte 30s-Auto-Upgrade-Timer (`UPGRADE_OFFER_INTERVAL`) in Wave-Arenen wurde
  bei einem Level-Up nicht zurückgesetzt → fiel ein Level-Up nahe an den Timer-Tick, kamen
  zwei Karten in Sekunden. Timer wird jetzt bei jedem Level-Up-Angebot resettet. XP-System
  selbst war korrekt. → `scripts/rooms/wave_arena_main.gd`

- **#32 — „Gegner werden beim Beschuss geheilt".**
  Fehldiagnose des Reporters (404-Upgrade) — die Damage-Pipeline ist negativ-geklammert.
  Echte Quelle: der intendierte Heiler-Gegner Clipboard Karen, dessen Heilung unsichtbar
  war. Heiler jetzt deutlich telegrafiert (pulsierende grüne Aura + kräftigerer Heal-Beam),
  Mechanik unverändert. → `scripts/enemies/states/enemy_support_heal.gd`

### Added

- **#27 — Kabelpeitsche: SHOCK-Status + 1-DPS-DOT + 5%-Chain.**
  Neuer `SHOCK`-Statuseffekt (`shock_data.tres`: 1 DPS, 0.5s-Tick, 3s) bei jedem Treffer,
  plus 5%-Chance pro Treffer auf einen kleinen Kettenblitz (additiv zur Overclock-Kette;
  gesprungene Ziele werden mitgeschockt).
  → `resources/status_effect_data.gd`, `status_effect_component.gd`, `kabel_peitsche_weapon.gd`,
  `chain_lightning_runner.gd`, neu `resources/status_effects/shock_data.tres`

- **#28 — Rutschige grüne Kantinen-Tiles.**
  Die Slip-Tiles (`tile_cafeteria_03_01/02`) werden deterministisch erkannt
  (`KantineFloor.is_slippery_world_pos`). Neuer Trägheits-Hook im Player (`slip_factor` +
  `move_velocity`): auf rutschigem Boden läuft die Velocity nach und behält Restschwung,
  außerhalb der Kantine unverändert instant.
  → `kantine_floor.gd`, `character_controller.gd`, `states/run.gd`, `states/idle.gd`

### Tests

- `tests/features/` — SHOCK-Status-Integrität + Kantine-Slip-Erkennung (12 Assertions, grün).

## v0.12 — 2026-05-31 · Bugfixes (Firewall / Scaling / YOLO / CEO-Mech)

Behebt vier vom In-Game-Bug-Reporter gemeldete Bugs (Session 9390, Bugs #1–#4).

### Fixed

- **#1 — Firewall Tank lief rückwärts.**
  Das Firewall-Sheet ist nach links gezeichnet, aber `default_flip_h` war am
  Sprite-Node nicht gesetzt (Default `false`) — dadurch zeigte das Sprite dauerhaft
  entgegen der Laufrichtung. `default_flip_h = true` ergänzt (analog zu
  `abteilungsleiter`, der dasselbe Sheet-Muster korrekt handhabt).
  → `scenes/enemies/01_office/firewall.tscn`

- **#2 — Gegner-Größen angepasst.**
  Reine Sprite-Skalierung (Kollision/Hurtbox unverändert, konsistent mit dem
  bestehenden Design, in dem Sprite-Scale ohnehin von der Collision entkoppelt ist).
  - Printer Jam (klein): `0.9384 → 0.4692` (−50 %) — `scenes/enemies/01_office/printer_jam.tscn`
  - Der Abteilungsleiter (Elite): `0.70376 → 0.52782` (−25 %) — `scenes/enemies/01_office/abteilungsleiter.tscn`

- **#3 — YOLO Protokoll drittelt jetzt die Heilung statt sie zu blockieren.**
  Zuvor setzte das Upgrade `CharacterStats.heal_blocked = true` (komplette Sperre) —
  und das wirkte nur auf den Stats-Spiegel, nicht auf die echte HP im
  `HealthComponent`, war also doppelt fehlerhaft. Ersetzt durch einen zentralen
  `healing_multiplier` (Standard `1.0`, YOLO `1/3`), der im einzigen Heil-Chokepoint
  `CharacterController.heal()` greift und damit **alle** Heilquellen erfasst.
  Max-HP-Aufstockungen (`_on_stats_recalculated`) bleiben bewusst unberührt.
  → `scripts/characters/character_stats.gd`, `scripts/characters/character_controller.gd`,
    `scripts/upgrades/effects/yolo_protocol_effect.gd`

- **#4 — Zweiter CEO-Mech "unsichtbar" / abwesend.**
  Boss-Welle 3 spawnt zwei `ceo_mech`-Instanzen, die sich dieselbe geteilte
  `enemy_data`-Ressource teilten (ExtResource wird nur einmal geladen). `ceo_mech.gd`
  schreibt bei Phasenwechsel/Ground-Slam/Aerial in `enemy_data.move_speed`; sobald
  ein Boss in die Aerial-Phase ging (`move_speed = 0`), fror der andere off-screen am
  Spawn-Ring ein und erreichte den Spieler nie ("abwesend, aber Spawn-Sound spielte").
  Per Headless-Repro bestätigt (`shared enemy_data? true`) und gefixt: jede Instanz
  dupliziert ihre `enemy_data` in `_ready()` (`shared enemy_data? false`).
  → `scripts/enemies/ceo_mech.gd`

### Verifikation

- Vollständiger Godot-Headless-Import ohne Parse-/Load-Fehler.
- Headless-Reproduktionstest für #4 vor/nach dem Fix (geteilte → entkoppelte Ressource).

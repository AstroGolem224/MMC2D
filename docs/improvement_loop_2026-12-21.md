# MMC2D 5h Improvement Loop — 2026-12-21

- **Repo:** `/home/itiger013/Dokumente/Github/MMC2D_v0.4` (Godot 4.8-stable Vulkan Forward+)
- **Branch / Basis:** `main` @ `e0985d1` (`origin/main`)
- **Zeitfenster:** `2026-12-21 00:25 CET` → `~05:25 CET` (5h-Budget)
- **Ziel-Säulen:** FPS · Stabilität · Gameplay · Fun · Features · Balance · UI · UX · Quests
- **Arbeitsweise:** Atomare lokale Commits auf `main` (**kein `git push`**, **kein Deploy**), Tests via `--headless` / `xvfb-run` Vulkan (RTX 5090, kein Fokus-Stealing auf dem Desktop), echte Screenshot-Inspektion aller visuellen Änderungen, 5-Sprachen-Parität (`de/en/fr/it/es`, `IMP-035`) für alle neuen `Loc`-Keys.

---

## 0. Ausgangszustand & Entdeckte Hebel (`e0985d1`)

- **Ressourcen:** 34 GiB RAM frei, RTX 5090 (28,9 GiB VRAM frei), `Fallout4.exe` läuft nicht.
- **Vortests:** `test_map_quests.tscn` meldet **`163 passed, 0 failed`** *(vorheriger 161/2-Befund trat hier nicht mehr auf; 10 ObjectDB/4 Resource Exit-Warnings bleiben unter Beobachtung)*.
- **Größte konkrete Hebel über alle 9 Säulen:**
  1. **Quests / UX / Features:** `MapQuestSpawner` hat nur 3 statische Quest-Typen (`ZONE_CAPTURE`, `CHEST`, `ELITE_TRIGGER`). `QuestIndicator` zeigt weder Distanz noch Capture-% noch „GOLD-ZONE“-Label. Keine In-Run-Toasts bei Quest-Events, keine Belohnung/Feier beim eigentlichen Kill des Quest-Elites (`_on_enemy_killed` meldet nur `elite_killed`), statische POI-Optik ohne Beacon-Puls/Completion-Burst.
  2. **Gameplay / Fun / Features:** `MMCHud` zählt `_combo` still hoch (3s-Reset), aber **ohne Tier-Farben, Scale-Punch oder Milestone-Banners** (`25x/50x/100x/200x`) — und `RunManager` trackt weder `max_combo` noch `quests_completed` noch `quest_elites_killed` (fehlen auch in Pause/Death/Victory).
  3. **UI / HUD:** **`MMCHud` zeigt keine ausgerüsteten Waffen-Slots an** (Spieler sieht im Run nicht, ob Slot 1 frei oder belegt ist und welche 2 Waffen aktiv sind). Außerdem Upgrade-Selection Tag-Synergie-Hinweise & visuelle Checks via Xvfb-Screenshots prüfen.
  4. **Balance:** Data-Driven-Audit aller 32 Waffen (inkl. realer Effektiv-DPS für Minion-/AoE-/Pellet-Waffen!) & aller 13 Charaktere + Quest-Rewards / Economy.
  5. **FPS / Stabilität:** `e0985d1` Baseline messen (inkl. post-Option-B), `main_fleshtek` (`193` Draws) & `Projectile` / `ZoneCapturePoi` / `MMCHud` Hotspots prüfen, `server_room_main.gd` M5-TODOs (Co-op `enrage`/`reboot` VFX-Replikation) & Exit-Leaks prüfen.

---

## Runden-Log

### IMP-R1 · Quests, HUD-Toast & Overclock-Buff (`f4a3ada`)
- **Neuer 4. Quest-Typ `OVERCLOCK_SHRINE`** (`overclock_shrine_poi.gd` + `.tscn`): 12s `+30%` AtkSpd, `+25%` MoveSpd, `+25%` XP + `0.5×` Chest-Coins/XP (`CharacterStats` temp-multipliers + `CharacterController` + `XPManager`).
- **Animierte POIs & Feedback:** 20 Hz Beacon-Puls (`reduced_motion`-respektiert), Completion-Burst-Ring (`Line2D`), weißer Fortschrittsbogen auf `ZoneCapturePoi`, **Elite-Kill-Kopfgeld** (`0.5×` Chest, idempotent) zusätzlich zum Trigger-Reward.
- **`QuestIndicator`:** `OVERCLOCK_SHRINE` (`#e058ff`), `QUEST_TAG_GOLD_ZONE`, Live-Capture-`%`, wrap-aware Distanz (`· Xm`, `48 px/m`) auf Off-Screen-Tags; `WrapMinimap` & `RouteGuide2D` angebunden.
- **HUD & Loc:** `HudToastBanner` & `OverclockBadge` in `MMCHud.gd`, 8 neue `Loc`-Keys (5 Sprachen).
- **Verify:** `MAP_QUEST_TEST 193/0`, `MINIMAP & ROUTES 153/0`, `IMP 1231/0`.

### IMP-R2 · Combo-Tiers, Waffen-Strip & Run-Telemetrie (`c4c2a51`)
- **Combo-System (`MMCHud.gd`):** 5 Farbstufen (`<10` Magenta, `10+` Cyan, `25+` Amber, `50+` Rot, `100+` Gold), Scale-Punch alle 5 Kills & Milestones (`25/50/100/200/500`) mit lokalisiertem Toast + SFX.
- **2-Slot `EquippedWeaponsStrip`:** oberhalb `LeftCluster`, via `CardView.from_weapon()`, aktualisiert bei `player_stats_changed` / `weapon_acquired` / `weapon_chosen` / `weapon_swap_chosen` / `language_changed`.
- **Run-Telemetrie (`RunManager`):** `max_combo_this_run`, `quests_completed_this_run`, `quest_elites_killed_this_run` in `Pause`, `Death` und `Victory`. 9 neue `Loc`-Keys (5 Sprachen).
- **Verify:** `RESULT SCREENS 85/0`, `REMAINING MENUS 101/0`, `IMP 1231/0`, Live-Xvfb-Screenshot geprüft.

### IMP-R3 · Tag-Synergie-Sichtbarkeit, HUD-Layout & Umlaut-Fixes
- **Upgrade-Karten `SynergyPill` (`upgrade_selection_controller.gd`):** Live-Fortschritt je Tag (`TAG · X/3`, leuchtend `★ TAG 2→3 · SYNERGIE!` bzw. `★ GLITCH 2→3 · CAPSTONE!`), über `FocusBorder` gelegt und für lange Übersetzungen verbreitert (`-152..152`, `13pt`, Outline).
- **Synergie-Toasts & SFX (`upgrade_manager.gd`):** Echtzeit-Toast + `levelup`-SFX bei 3er-Synergien (`FLESH/CHROME/NERVE/VOLT`), unterdrückt in `restore_upgrades()`. SP-`UpgradeManager` in Gruppe `upgrade_manager` registriert. 8 neue `Loc`-Keys (5 Sprachen).
- **Visuell gefundene HUD-Fixes:**
  - `wrap_minimap.gd`: `RIGHT_CLUSTER_SHIFTED_TOP` `472 -> 492` (Abstand `LAGEPLAN` ↔ `ACQUIRED MODS`).
  - `MMCHud.gd`: `HudToastBanner` vergrößert (`18pt`) und von `y=154..200` auf `y=204..250` abgesenkt (überlappt keine oberen `QuestIndicator`-Edge-Tags mehr); `OverclockBadge` auf `15pt`; `PowerupsPanel` auf `SIZE_SHRINK_BEGIN` mit `8/6px` Padding (Cyan-Corner-Brackets umschließen die Liste eng statt 400px nach unten zu hängen).
  - `card_view.gd`: Fallback `"DMG %s | ORBIT"` bei `fire_rate <= 0` / `range_distance <= 0` (`schluesselband_des_ruins`).
  - `loc.gd` + `first_run_overlay.gd`: deutsche ASCII-Umlaute (`Überleben`, `wählen`, `Zurück`, `Münzen`, `Stärken`) bereinigt.
- **Verify:** `IMP 1231/0`, `MINIMAP & ROUTES 153/0`, `UPGRADES 79/0`, `PIXEL MENUS 58/0`, `REMAINING MENUS 101/0`, Xvfb-Vulkan-Screenshots von HUD & `UpgradeSelection` geprüft.

### IMP-R4 · Balance-Audit, Waffen-Sync, Domänenkarte & Umlaute
- **13-Charakter-Audit (ECP):** Bestätigt als eng gebalancet (`974–1312` ECP: Glaskanonen/Speedster `974–1052`, Tanks `1263–1312`) — keine unnötigen Änderungen.
- **32-Waffen-Audit (echte Skript-DPS):**
  - `locher_shotgun_data.tres`: `damage 22.0 → 18.0` (war `56.1` max DPS + `armor_pierce=3.0`; nun exakt passend zum Header `18 DMG/Pellet (54 max)` = `45.9` max DPS).
  - `kabel_peitsche_data.tres`: `damage 14.0 → 10.0` (war `35.0` Basis-DPS *vor* Overclock-3x-Fächer, 3-Jump-Kettenblitz & `SHOCK`; nun `25.0` Basis / `29.2` Single-Target-Ø + Blitz = Zielkorridor `28–32`).
  - `aktenkoffer_data.tres`: `damage 17.0 → 15.0` (synchron zu `AktenkofferWeapon.MELEE_DMG`).
  - `schluesselband_data.tres`: `damage 10.0 → 12.0` (synchron zu `SchluesselBandWeapon.CONTACT_DMG`; Header korrigiert).
  - Veraltete Header-Kommentare in `gas9_weapon.gd`, `papier_shuriken_weapon.gd` und `taschenmesser_weapon.gd` an `.tres`/Skript-Realität angeglichen.
- **Domänenkarte (GD-REV P4.3):** `hud_toast_requested` und `overclock_updated` in `docs/eventbus_domain_map_2026-06-01.md` nachgetragen (`design_review` von `1042/2` → **`1044/0`**).
- **Deutsche Umlaute:** 23 ASCII-Umlaute in `card_localization.gd` + 2 in `loc.gd` (`SHOP_ART_*`) bereinigt (Snapshot `upgrade_pool_snapshot.json` bleibt unangetastet).
- **Neuer Regressionstest:** `tests/weapon_data/test_weapon_data_sync.gd` (prüft alle 32 `WeaponData`-Ressourcen + Sync/Balance-Caps).
- **Verify:** `design_review 1044/0`, `weapon_data 73/0`, `weapons_softcap 6/0`, `spreadsheet_weapon 20/0`, `features 101/0`, `puss_shop 163/0`, `IMP 1231/0`, `UPGRADES 79/0`, `SHOP/CHAR/BIOME 34/0`.

### IMP-R5 · Gameplay, Fun, Visuelle Klarheit & UI-Politur
- **`QuestEliteBeacon` (`scripts/weapons/quest_elite_beacon.gd` + `wave_arena_main.gd`):** Prozeduraler, pulsierender Amber-Bounty-Bodenring + schwebender Gold-Chevron über jedem `map_quest_elite` (0 Texturen, 0 Shader, 15 Hz Cap, respektiert `reduced_motion`).
- **Biome-Intro-Banner Z-Order (`arena_main.gd` + `wave_arena_main.gd`):** `move_child(overlay, 0)` — `BÜRO-KOMPLEX` etc. zeichnen nie mehr über `UpgradeSelection`, `PauseMenu` oder HUD.
- **`PowerupCard` Effekt-Auto-Fit (`scenes/ui/cards/powerup_card.gd`):** `_fit_effect_to_zone()` skaliert lange Beschreibungen (wie `Stack Overflow`) von `14pt → 10pt`, sodass `EffectLabel` in allen 5 Sprachen sauber über `FlavorLabel` bleibt.
- **Combo-Chip Border-Glow (`MMCHud.gd`):** Combo-Box-Rahmen färbt sich dynamisch nach Tier (`10+` Cyan, `25+` Amber, `50+` Rot, `100+` Gold) via gecachtem `StyleBoxFlat`-Duplikat. `PowerupsPanel` `custom_minimum_size.y = 36.0` verhindert gequetschte Corner-Brackets bei 0 Mods.
- **Gemeinsamer Unlock-Fortschritt (`MetaProgression.get_character_unlock_progress()`):** Eine Quelle für `character_select_new_controller.gd` und `unlock_shop_controller.gd` (`[cur/target]` jetzt auch im Unlock-Shop; `IMP-035` Test entsprechend aktualisiert).
- **Verify:** `IMP 1231/0`, `map_quest 193/0`, `ui_shop_char_biome 34/0`, `ui_rem 101/0`, `upgrades 79/0`, `meta_unlocks 67/0`, Xvfb-Vulkan-Screenshots von Bounty-Elite & `UpgradeSelection` geprüft.


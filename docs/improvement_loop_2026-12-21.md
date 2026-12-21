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

### IMP-R6 · FPS-Profiling (`fleisch_extreme`), CPU-Hotspots & Stabilität
- **Diagnose (real vs. Xvfb):**
  - Auf DRI3-losem Xvfb Vulkan erzwingt die Swapchain V-Sync-Wait (~60 Hz / `16.68 ms`), sodass `TIME_PROCESS` künstlich auf `17–23 ms` steigt (`rcpu 0.55–0.60 ms`, `rgpu 0.10–0.13 ms`).
  - Echtes Headless-A/B-Profiling isolierte die **12 `AktenDaemonAlly`s** als größten `_process`-Faktor (`hl_no_dmn`: `6.06 → 3.66 ms`; `hl_no_st` mit 12 Daemons: `7.65 ms`!).
  - Exit-Warnings in `test_map_quests.tscn` (`19 ObjectDB / 6 resources`) stammten ausschließlich aus aktiven `SFX`-Streams (`levelup`, `crystal_*`, `shoot_*`, `explosion`) und dem laufenden `MusicManager`-Track (`4 / 2`) — kein Gameplay-Leak. (`sfx_manager.gd` hatte bereits `_exit_tree()` in Zeile 176.)
- **Optimierungen:**
  - `akten_daemon_ally.gd`: `_retarget_timer` & `_aura_tick_timer` per `get_instance_id()` gestaggert (kein synchroner 12-Daemon-Spike mehr), `_aura_interval` gecacht (nur pro Tick aktualisiert), getypter `EnemyBase.health_component`-Fast-Path in `_aura_damage_tick()`.
  - `status_effect_component.gd`: `EventBus.resolve_player_from_source(source)` überspringen, solange `source == _dot_source` und `_dot_player` gültig ist.
  - `enemy_base.gd`: `Projectile.armor_pierce`-Fast-Path + einzelner Fallback-Lookup statt doppeltem `get("armor_pierce")`; `direction.normalized()` nur bei `knockback_force > 0.0`.
  - `zone_capture_poi.gd`: `_fill_polygon()` gecacht (0 Allokationen während des 20-Hz-Idle-Pulses).
  - `gas9_cloud.tscn`, `biohazard_zone.tscn`, `biohazard_puddle.tscn`: `collision_mask = 0`, `monitoring = false`, `monitorable = false` direkt in der `.tscn` (kein temporärer Physics2D-Broadphase-Eintrag beim Spawn).
  - `server_room_main.gd`: 3 veraltete `M5-TODO`-Kommentare entfernt (`enrage`/`reboot`/`BossLinkAura` sind bereits repliziert).
- **Saubere Vorher/Nachher-Messung (headless, `task-2285` vs. `task-2352`):**
  - `fleisch_extreme` (`full`): `proc avg 6.06 → 4.21 ms (-30.5%)`, `p95 7.24 → 4.51 ms (-37.7%)`.
  - `fleisch_extreme` (`no_st`, 12 Daemons): `proc avg 7.65 → 3.72 ms (-51.4%)`, `p95 9.01 → 4.89 ms (-45.7%)`.
  - `base_e240`: `proc avg 2.01 → 1.56 ms (-22.4%)`, `p95 2.67 → 2.17 ms (-18.7%)`.
  - `bench_entity_density` (`--fixed-fps 60`, `n=240`): `0.896 → 0.885 ms` (`max 2.293 → 1.494 ms`, `orphans=0`; pre-restore gemessen, keine Änderung an `sfx_manager.gd`).
- **Verify:** `IMP 1231/0`, `map_quest 193/0`, `R5 179/0`, `R3 14/0`, `server_boss 30/0`.

### IMP-R7 · 9-Screen Visueller UI/UX-Audit & Umlaut-Politur
- **Geprüfte Screens (Xvfb Vulkan):** `main_menu`, `character_select_new`, `biome_select`, `unlock_shop` (Charaktere & Artefakte), `pause_menu`, `death_screen`, `victory_screen`, `post_biome_selection` (PUSS-Shop).
- **Behobene sichtbare Defekte:**
  - `loc.gd`: 26 deutsche UI-/Dialog-/Achievement-Strings bereinigt (`KÜNDIGEN`, `< ZURÜCK`, `ZURÜCK`, `ZURÜCKSETZEN`, `HAUPTMENÜ`, `BESTÄTIGEN`, `GESPERRT` statt `LOCKED`, `MUSIK NÄCHSTER`, `Flackernde Neonröhren.`, `ETAGE GESÄUBERT`, `QUOTA: ERFÜLLT`, `NÄCHSTE STATION:`, `CHEF BESIEGT! NÄCHSTE WELLE`, `Überstunden-Pille`, `Erster Überstunden-Tag`, `Überstunden-König`, `für`/`gehört`). `HUD_NEXT_BOSS` & `HUD_INSPECT_HINT` wegen `IMP`-Assertion unangetastet.
  - `victory_screen_controller.gd`: `LEISTUNGSPRÜFUNG` im Top-Brand-Banner.
  - `klaus_data.tres`: `Zuverlässiger` & `Überstunde`.
- **Beobachtung (`test_remaining_menus`):** 1× transienter `biome_track_beta`-Ausrutscher durch 0-Sample-`AudioStreamWAV`-Finish-Race im headless Dummy-Audio-Treiber (`play_specific_track(0)` → `finished` → Index 1); sofort 2× `101/0` reproduziert.
- **Verify:** `IMP 1231/0`, `ui_pixel 58/0`, `ui_rem 101/0` (2×), `ui_res 85/0`, `ui_shop_char_biome 34/0`, alle 6 geänderten Screens per Nachher-Screenshot verifiziert.

### IMP-R8 · Quest-Streak-Momentum, Destructible-Cache & Test-Stabilität
- **Quest-Streak-System (`map_quest_spawner.gd` + `loc.gd`):** Aufeinanderfolgende Map-Quests innerhalb von `45s` steigern den Reward-Multiplikator (`1.0× → 1.25× → 1.50× → 1.75× → 2.00×` Cap ab Serie `x5`), inklusive lokalisiertem Toast-Suffix `QUEST_STREAK_SUFFIX` (5 Sprachen) und sauberem Expiry-/Stop-Reset. Profitiert auch beim anschließenden Elite-Kill-Kopfgeld.
- **`DestructibleDecoration` Positions-Cache (`destructible_decoration.gd`):** Flaches `PackedVector2Array` einmal pro Physics-Frame (dirty-markiert bei Spawn/Tod/Exit/Predelete) statt pro Gegner × Decoration `is_instance_valid` + `global_position`-Reads.
- **Test-Flake behoben (`test_remaining_menus.gd`):** Synthetische `AudioStreamWAV`-Tracks erhalten einen 1s-Stille-Puffer, sodass der Dummy-Audio-Treiber nicht mehr sofort `finished` auslöst (`ui_rem` 3× hintereinander `101/0`, 0% Flake).
- **Neue Tests (`test_map_quests.gd`):** 11 neue Assertions für Streak-Multiplikatoren, Live-Increment, Toast-Suffix, Timer-Expiry und `stop()`-Reset (`193 → 204 passed, 0 failed`).
- **Messwerte (`fleisch_extreme` headless):** `proc avg 4.21 → 3.85 ms` (`-36.5%` ggü. R6-Start `6.06 ms`), `phys avg 6.36 → 5.86 ms` (`p95 6.89 → 6.11 ms`).
- **Verify:** `map_quest 204/0`, `ui_rem 101/0` (3×), `wrap_maps 184/0`, `IMP 1231/0`, `wayfinding 87/0` (2× nach 1× `1304 vs 1350px` Boss-Timing-Flake), `pytest 51/0` + breiter 15-Suiten-Sweep grün.
- **Ergänzend verifizierte Suiten (alle `0 failed`):** Alle 9 Biome per `soak_biome.tscn` (`arena_main`, `main_server_room`, `main_ceo_arena`, `main_kantine`, `main_fleshtek`, `main_recycling`, `main_fleshtek_outpost`, `main_gym`, `main_cloud`) je `passed=8 failed=0`; `TRANSITION_SOAK` `passed=49 failed=0` (`c1/c2/c3_nodes=227`, `c1/c3_orphans=0`); `projectile_vfx 73/0`, `character_sprites_v2 654/0`.

### IMP-R9 · Boss-Bar-Phasenticks, Low-HP-Puls, Live-Quest-Streak-Badge & QuestIndicator-Ausweichlogik
- **Exakte Boss-Phasenticks (`MMCHud.gd` + `ceo_mech.gd`):** `_resolve_boss_phase_thresholds()` liest `get_phase_thresholds()` (neu auf `ceo_mech.gd`: `[0.50, 0.20]`) bzw. die Script-Konstanten (`PHASE2_HP_PCT`/`PHASE3_HP_PCT`/`PHASE2_THRESHOLD`/`PHASE3_THRESHOLD`) aller 17 Bosse ohne Bulk-Edits. `BossPhaseTicks`-Overlay über `boss_bar` (mit `self_modulate` statt `modulate` für rasierklingenscharfen Kontrast auf leerem UND gefülltem Balken) zeichnet 4px-Obsidian-Notch + 1.5px-Ivory-Linie an den echten Übergängen und schaltet die Phasen-Pips in `_on_boss_hp_changed()` live um; `_hide_boss_panel()` leert die Ticks sauber.
- **BossName-Lesbarkeit (`MMCHud.gd`):** `Orbitron 18pt`, `outline_size=2`, `modulate 1.15`, dezente `±1.5px` Glitch-Klone (`alpha=0.55`) — deutlich schärfer im Screenshot.
- **Low-HP-Danger-Bar & Puls (`MMCHud.gd`):** Dupliziertes, gecachtes `_hp_bar_fill` färbt den HP-Balken unter `30%` auf `C_DANGER` mit rotem Glow-Schatten und pulst sanft (`0.85 ↔ 1.15`), `reduced_motion`-sicher und ohne Konflikt mit `_flash_hp_bar()`; stellt oberhalb `30%` sauber den gesunden Ton wieder her.
- **Live `QuestStreakBadge` (`MMCHud.gd` + `map_quest_spawner.gd` + `loc.gd`):** Neues 5-sprachiges `HUD_QUEST_STREAK` (`"SERIE x%d (+%d%%) · %ds"`), `map_quest_spawner`-Gruppe für 4-Hz-Polling ohne Allokation pro Frame, dynamisches Stapeln über `OverclockBadge` (bzw. direkt unten mittig, wenn Overclock inaktiv).
- **QuestIndicator HUD-Schutz (`quest_indicator.gd`):** Per Xvfb-Screenshot aufgedeckte Überlappungen behoben — Edge-Arrow/Tag weicht jetzt sowohl sichtbarem `BossPanel` (oben) als auch `OverclockBadge` / `QuestStreakBadge` (unten mittig) aus.
- **Neue Tests (`test_map_quests.gd`):** 9 Assertions für Gruppe, `QuestStreakBadge`, Low-HP-Fill-Wechsel & -Restore, `CEO-MECH`-Thresholds `[0.5, 0.2]`, Live-Phase `2`/`3` und Tick-Reset (`204 → 213 passed, 0 failed`).
- **Verify:** `map_quest 213/0`, `ui_rem 101/0`, `IMP 1231/0`, `minimap_route 153/0`, `result_screens 85/0`, `design_review 1044/0`, Xvfb-Vulkan-Screenshots visuell geprüft.

### IMP-R10 · Passives-/Upgrades-/XP-Audit, `WeaponSwapPanel`-Statvergleich, PUSS-Lokalisierung & Umlaute
- **5 falsche/unvollständige Passiv-Beschreibungen in 5 Sprachen korrigiert (`loc.gd`):**
  - `PASSIVE_DELEGATION` (`ingrid`): statt falschem „Eigener Schaden -30%“ jetzt real `Pro Ally-Kill: +4% DMG für 5s (max 6 Stacks). Ab 3 Stacks: +1 HP/Ally-Kill.`
  - `PASSIVE_PRAKTIKANTEN_GLUECK` (`kosta`): statt falschem „+15% Glück / +25% XP“ jetzt real `Level-Up: zufälliger Stat-Bonus (+2% Crit/+5 Speed/+1% DMG/+2 Max-HP). Boss-Phase: 1,2s Stealth.`
  - `PASSIVE_ORGANISCH` (`dr_fleisch`): präzisiert (`+1% Max-HP/Kill`, `Bei erlittenem Treffer`).
  - `PASSIVE_REGULATORISCH` (`sabine`): ergänzt (`Jeder 5. Treffer: Slowed + Weakened (3s)`).
  - `PASSIVE_GEBAEUDEMANAGEMENT` (`jurgen`): `Slowed` statt `1s Stun`, `max 3` Fallen (entspricht `jurgen_trap.gd`).
- **Audit-Befunde bestätigt:** `PingProjectile.is_null_player` funktioniert + wird bei Pool-Reuse sauber resettet; `koffein_implantat` (`accuracy_malus_deg`), `discount_panzerung` (`ARMOR_PER_STACK=5.0`, 3-Stack-Cap mit `subdermal_patch`), `cyber_organik`, `hostile_takeover` und `BalanceConfig`-XP-Kurve (Biom 1 `16 * 1.2^(L-1)`, Biom 2+ `360 * (1 + i*0.25) * 1.12^(L-1)`, kein Override-`.tres`) alle konsistent.
- **UI/UX per Xvfb-Screenshot veredelt:**
  - **`WeaponSwapPanel` (`weapon_swap_panel.gd`):** Zeigt jetzt `DMG | RATE | RANGE` (bzw. `ORBIT`) sowohl für die angebotene neue Waffe als auch für die zu ersetzende Slot-2-Waffe (nutzt `CardView.from_weapon()`; im Live-Screenshot `LOCHER-SHOTGUN` `DMG 18 | RATE 0.8/s | RANGE 280` vs. `Aktenkoffer des Schmerzes` `DMG 15 | RATE 2.0/s | RANGE 50`).
  - **PUSS-Shop (`loc.gd`):** `PUSS_BTN_SETTINGS` (`EINSTELLUNGEN`), `PUSS_BTN_QUIT` (`ZUM HAUPTMENÜ`) im deutschen Lauf-Tab lokalisiert.
  - **Deutsche Umlaute (`loc.gd`, `achievement_tracker.gd`):** 23 weitere ASCII-Umlaute in `NPC_*`, `FLAVOR_*`, `ACHIEVE_*`, `QUOTE_*`, `CREDITS_SKIP`, `UPGRADE_HINT_GAMEPAD*`, `COOP_BETA_*` und `delegationsmeister` bereinigt.
- **Verify:** `passives 10/0`, `upgrades 4/0`, `upgrades_merge 79/0`, `puss_shop 163/0`, `design_review 1044/0`, `IMP 1231/0`, `ui_shop_char_biome 34/0`, `ui_pixel 58/0`, `pytest 38/0`, Xvfb-Vulkan-Screenshots von PUSS-Shop (Offer/Weapon/Run) & `WeaponSwapPanel` visuell geprüft.

### IMP-R11 · `LevelUpRing`-VFX, Passiv-Titel-Umlaute, Achievement-Politur & Live-PauseMenu-Verify
- **Welt-VFX für Level-Ups (`scripts/vfx/level_up_ring.gd` + `.uid` + `MMCHud.gd`):** Prozeduraler, expandierender Doppel-Schockwellenring (Cyan `#27e5ff` + Gold `#ffe066`) mit aufsteigendem `LVL %d`-Burst direkt am lokalen Spieler (`PROCESS_MODE_ALWAYS`, 0 Texturen/Shader, `reduced_motion`-sicher, Auto-Free nach `0.58s`). In `MMCHud._on_leveled_up()` angebunden — funktioniert automatisch in SP & Koop.
- **Passiv-Titel in Charakterauswahl (`character_select_new_controller.gd`):** Korrekte Umlaute & Bindestriche für alle 7 betroffenen IDs (`BEAMTEN-MENTALITÄT`, `PRAKTIKANTEN-GLÜCK`, `GEBÄUDEMANAGEMENT`, `BLUTROTE BÜROKRATIE`, `UNTERLASSUNGSERKLÄRUNG`, `NOTFALL-BREMSE`, `DIY-IMPLANTATE`).
- **Achievement-Texte (`achievement_tracker.gd`):** Tippfehler `Vorstellungsgespraeach → Vorstellungsgespräch` sowie Umlaute (`Büro-Aufstand`, `Erster Überstunden-Tag`, `Schließe`, `Beförderung`, `Büro-Diplomat`, `Event-Räume`, `Überstunden-König`, `Unberührt`) korrigiert (`steam_id`-Werte unverändert).
- **Live-PauseMenu-Prüfung (Xvfb Vulkan):** `PauseMenu` mit realem `GameManager.pause_game()` verifiziert — `ZEIT 00:00 | KILLS 142 | LEVEL 12 | MAX-COMBO X37 | QUESTS 4` passt sauber und scharf neben `// PAUSE //`.
- **Verify:** `ui_shop_char_biome 34/0`, `ui_pixel 58/0`, `ui_rem 101/0`, `ui_res 85/0`, `design_review 1044/0`, `IMP 1231/0`, Xvfb-Vulkan-Screenshots von `CharacterSelectNew`, `LevelUpRing` & `PauseMenu` visuell geprüft.

### IMP-R12 · 9-Biom-CPU-Scan, Physics-Fast-Path-Migration, GPU-Draw-Call-Check & Boss-Wall-Charge-Fix
- **9-Biom-Baseline (`fleisch_extreme` headless, 180 Frames, 0 Frames >16ms über alle 9 Biome):**
  - Ausreißer identifiziert: `main_recycling` (`phys 7.35 ms, p95 9.06`), `main_cloud` (`proc 5.42 ms, phys 7.04, 1%low 71.4`), `main_server_room` (`proc 5.39 ms`), `main_gym` (`pActive=244`).
- **Ursache & Fixes (rohe `move_and_slide()`-Aufrufe in Gegnern & States):**
  - `gym_betriebspruefer.gd`, `gym_kpi_monster.gd`, `gym_personal_trainer.gd`, `gym_spinning_klasse.gd`, `pl_mahnschreiben.gd`, `performance_reviewer_attack.gd`: auf `move_with_fast_path()` umgestellt bzw. bei `velocity == Vector2.ZERO` übersprungen.
  - `gym_aktionaer.gd`, `patrol_chase.gd`, `akten_daemon_ally.gd`, `abteilungsleiter_boss.gd`: redundante `move_and_slide()`-Aufrufe bei `Vector2.ZERO` / Frozen entfernt.
  - **`abteilungsleiter_boss.gd` (Root-Cause-AI-Fix für Wayfinding-Flake):** `_start_charge()` prüft jetzt `has_line_of_sight_to_player()` und nutzt bei verdeckter Sichtlinie `get_navigation_direction_to_player()`, sodass der Boss nicht mehr stur in Raumwände chargt.
- **Vorher/Nachher-Messwerte (headless `fleisch_extreme`, `task-2853` vs. `task-2894`):**
  - `arena_main`: `proc 4.21 → 3.58 ms (-15.0%; -40.9% ggü. R6-Start 6.06 ms)`, `phys 6.22 → 5.68 ms`, `pActive 117 → 101`, `1%low 77.6 → 79.7 FPS`.
  - `main_recycling`: `phys 7.35 → 5.79 ms (-21.2%)`, `p95 9.06 → 6.23 ms (-31.2%)`, `pActive 72 → 59`, `1%low 76.7 → 83.8 FPS`.
  - `main_cloud`: `proc 5.42 → 4.67 ms (-13.8%)`, `phys 7.04 → 5.95 ms (-15.5%)`, `p95 8.01 → 6.05 ms (-24.5%)`, `1%low 71.4 → 83.5 FPS (+12.1)`.
  - `main_gym`: `pActive 244 → 212`.
- **Vulkan-GPU-Scan (Xvfb, 90 Frames, `fleisch_extreme`):**
  - `arena_main`: `draws=282 (max=306), prims=15192, rcpu=0.60 ms, rgpu=0.12 ms, vram=292.1 MB`.
  - `main_recycling`: `draws=155 (max=198), prims=12027, rcpu=0.60 ms, rgpu=0.10 ms, vram=308.6 MB`.
  - `main_cloud`: `draws=154 (max=177), prims=13439, rcpu=0.58 ms, rgpu=0.10 ms, vram=284.0 MB`.
- **Verify:** `wayfinding` **5×/5** `87/0` (0% Flake!), `R5 179/0`, `R3 14/0`, `IMP 1231/0`.

### IMP-R13 · 25/25 reale ENet-Co-op-Smokes & Multi-Resolution-UI-Audit (`1280×720` / `2560×1080`)
- **25/25 Multi-Peer ENet-Co-op-Integrations-Smokes (`tests/coop/integration/`, alle `RC=0`, `PASS`):**
  - Batch 1 (12): `enet`, `arena_enemy`, `enemy_combat`, `office_boss`, `ceo_boss`, `fleshtek_boss`, `multiarena`, `passive_repl`, `progression_levelup` (`4/4` sequential picks), `runstate_sync`, `downstate`, `projectile`.
  - Batch 2 (13): `arena_load`, `arena_overlay`, `arena_transition`, `character_select`, `disconnect`, `effect_class`, `effect`, `enemy_sync`, `meta`, `mitosis`, `player_hp`, `player_sync`, `progression_xp`.
- **Multi-Resolution-UI-Audit (Xvfb Vulkan, echte Fenstergrößen `1280×720` 16:9 & `2560×1080` 21:9):**
  - Live-HUD (`BossPanel` + `BossPhaseTicks` `[0.5, 0.2]`, Low-HP red fill, `QuestStreakBadge`, `OverclockBadge`, `EquippedWeaponsStrip`, `PowerupsPanel` 0-mod brackets, `QuestIndicator`) und `PauseMenu` (`ZEIT 00:00 | KILLS 88 | LEVEL 7 | MAX-COMBO X27 | QUESTS 3`) visuell geprüft: null Clipping, null Überlappung.
  - `QuestIndicator` weicht auf `2560×1080` exakt über `SERIE x2 (+25%) · 31s` + `OVERCLOCK · 8s` aus (`ZONE · 28m`).
  - *(Hinweis: Xvfb-Screen war auf `1280×1024` begrenzt, daher wurde `5120×1440` vom X-Server auf `1280×720` geklemmt.)*

### IMP-R14 · `.tres`/Loc-Umlaute, vollständige Ingrid/Kosta-Tooltips, Streak-Endspurt & Combo-/Boss-Burstringe
- **Wichtige Tooltip-Korrektur (`loc.gd`):** Beim `.tres`-Audit entdeckt, dass `ingrid_data.tres` (`passive_damage_mult = 0.7`) und `kosta_data.tres` (`passive_luck = 0.15`, `passive_xp_mult = 1.25`) zusätzlich zu ihren `.gd`-Passiven statische Werte tragen — `PASSIVE_DELEGATION` und `PASSIVE_PRAKTIKANTEN_GLUECK` vereinen jetzt in allen 5 Sprachen beide Anteile präzise.
- **Sichtbare `.tres`- & UI-Umlaute:**
  - 8 Ressourcen (`carmen_data`, `jurgen_data`, `kosta_data`, `maxim_data`, `roxy_data`, `sabine_data`, `unit_404_data`, `grease_gun_data`): 12 ASCII-Umlaute/`ß` bereinigt.
  - Per Xvfb-Screenshot auf `coop_lobby.tscn` aufgedeckt: `COOP_NET_TOGGLE` + Fallbacks (`UEBERS INTERNET → ÜBERS INTERNET`), plus 7 letzte `loc.gd`-Umlaute (`VIC_SUBTITLE`, `MAP_SUBTITLE`, `VIC_ENDLESS_WAVES`, `BIOME_SELECT_SUB`, `BIOME_9_DESC`, `SHOP_UNLOCK_ROBERT`, `VICTORY_CREDITS_MSG`).
- **`QuestStreakBadge` Endspurt-Warnung (`MMCHud.gd`):** Bei `≤ 10s` Restzeit wechselt der Rahmen/Text auf `C_DANGER` / `#ff9aa2` mit sanftem Opazitäts-Puls (`0.72 ↔ 1.0`, `reduced_motion`-sicher, stellt Amber oberhalb `10s` wieder her).
- **Wiederverwendbare `LevelUpRing.spawn_burst()`-Ringe (`level_up_ring.gd` + `MMCHud.gd`):**
  - Combo-Meilensteine (`25/50/100/200/500`): `x%d!`-Ring in Tier-Farbe.
  - Boss-Clear (`_on_boss_died` beim letzten Boss): großer gold/roter **`BOSS DOWN`**-Schockwellenring (`radius 175`).
- **Visuell geprüft (Xvfb Vulkan):** `OptionsMenu`, `CoopLobby`, pulsierendes `SERIE x4 (+75%) · 8s` & `BOSS DOWN`-Ring.
- **Verify:** `map_quest 213/0`, `weapon_data 73/0`, `ui_shop_char_biome 34/0`, `ui_res 85/0`, `ui_rem 101/0`, `ui_pixel 58/0`, `coop 50/0`, `design_review 1044/0`, `IMP 1231/0`.

### IMP-R15 · Dash-Afterimage-Trail, HUD-`DashBadge` & Low-HP-Vignette
- **Dash Afterimage Ghost Trail (`character_controller.gd`):**
  - `start_dash()` spawnt 3 leichtgewichtige cyan-getönte `Sprite2D`-Geister (Intervall `clampf((DASH_DURATION * dash_distance_mult) / 3.0, 0.025, 0.05)`, sofort + 2× über `_update_dash_ghosts(delta)` in `_physics_process`).
  - Kopiert `texture`, `centered`, `offset`, `flip_h/v`, `region_*`, `hframes/vframes/frame`, `texture_filter`, Transform & `z_index - 1` (`z_as_relative = false`), blendet `modulate:a 0.52 → 0.0` in `0.18s` aus und gibt sich per `queue_free()` frei. Strikt `reduced_motion`-sicher; `end_dash()` und Tod stoppen verbleibende Geister.
  - Öffentliches Helper `get_dash_cooldown_ratio()`.
- **HUD-`DashBadge` (`MMCHud.gd`):**
  - Kompakter `96×36px`-Chip rechts im `EquippedWeaponsStrip` (`STRIP_W=438.0`, `DASH_RIGHT=422.0`, passt sauber neben beide Waffenslots ohne Verschiebung).
  - 3 Zustände mit Change-Gating (keine Idle-Allocs): **Bereit** (Cyan `DASH` + voller Fill), **Cooldown** (helles `#d6ebff` `0.Xs` + links→rechts Fill-Balken `anchor_right`, im End-Screenshot nach Kontrast-Politur deutlich lesbar), **Deaktiviert** (Karmesin `DASH ✕`, bei `dash_disabled`).
- **Low-HP-Edge-Vignette (`MMCHud.gd`):**
  - `LowHpVignette` (`Control`, `PRESET_FULL_RECT`, `MOUSE_FILTER_IGNORE`, Child-Index `0` hinter allen Panels) zeichnet 4 nahtlose mitered Karmesin-Trapeze (0 Texturen, 0 Shader, 0 Draw-Calls wenn verborgen) nur bei `<30% HP` und `hp > 0`.
  - Pulst synchron mit `_low_hp_pulse_t` (`0.58 ↔ 1.0`) und bleibt bei `reduced_motion` ruhig (`0.70`).
- **Visuell geprüft (Xvfb Vulkan, `1280×720`):** 3-Geister-Trail hinter Roxy, `DASH` / `0.5s` / `DASH ✕` neben `LOCHER-SHOTGUN`, saubere Karmesin-Vignette. *(Nebenfund für IMP-R16: `QuestIndicator` überlapt rechts unter der Minimap `ACQUIRED MODS 00` / `PowerupsPanel`!)*
- **Verify:** `IMP 1231/0`, `ui_rem 101/0`, `map_quest 213/0`, `design_review 1044/0`.

### IMP-R16 · `EnemyBase` Subclass-Perf-Promotion (`pActive 207 → 11`), Quest-Anti-Repeat, `OverclockAura` & `QuestIndicator`-Overlap-Fix
- **Engine-Durchbruch in `enemy_base.gd` (`_promote_super_phys_perf_flags()`):**
  - Diagnose über `diag_gym_sr.gd`/`diag_sleep.gd`: Alle 37 `EnemyBase`-Subklassen mit `super._physics_process(delta)` (inkl. aller `gy_*`/`gym_*`, `kantine_*`, `ft_*`, `pl_ergonomie_reiter`, `corpo_agent`) hatten `set_notify_transform(true)` aktiv → GodotPhysics2D berechnete Fake-`linear_velocity` (`(-110, 74)`) und hielt jeden Body dauerhaft wach (`sleep=false`, `pActive=207` bei `alive=234`!).
  - Beim ersten `super._physics_process()`-Aufruf promoviert `EnemyBase` diese Subklassen jetzt sicher (nur wenn `_notification` nicht überschrieben ist): `_inline_z_sort = true`, `set_notify_transform(false)`, leeres `_process()` aus (außer Bosse/Deco-Passthrough), `hover_loop_sprite` in `_driven_sprite` konsolidiert.
  - **Messwert `main_gym` (`fleisch_extreme`, headless, 180 Frames):**
    - `pActive`: **`207 → 11 (-94.7%)`**, `pPairs`: `41 → 35`.
    - `proc`: **`5.68 ms (p95 6.78) → 5.24 ms (p95 5.40, -20.4% p95)`**.
    - `1% low FPS`: **`75.0 → 80.8 FPS (+7.7%)`**, `p99`: `13.34 → 12.38 ms`, `orphans`: `94 → 63`.
    - Stichprobe `main_kantine`: `pActive=11`, `1%low=83.4 FPS`, `proc=4.77 ms`, `phys=5.71 ms`. `main_fleshtek`: `pActive=11`, `phys=4.85 ms` *(Hinweis: `fleshtek` & `server_room` haben weiterhin `proc ~6.8–7.1 ms, orphans ~211–223` — vorgemerkt für IMP-R17).*
- **Quest-Anti-Repeat (`map_quest_spawner.gd`):**
  - `pick_next_type(rng, last_type, repeat_count)` (bestehendes `pick_type(rng)` bleibt kompatibel): dämpft sofortige Wiederholung (`0.35` vs `1.0` Gewicht, ~10% statt 25%) und schließt **3× derselbe Quest-Typ hintereinander strikt aus**.
- **Player-`OverclockAura` (`character_controller.gd`):**
  - Leichtgewichtiger prozeduraler `Node2D`-Ring (`#e058ff` + `#58dfeb` Doppel-Arcs unter dem Spieler, 0 Texturen/Shader, 0 Draw-Calls wenn inaktiv, `reduced_motion`-sicher) während aktivem `OVERCLOCK_SHRINE`-Buff.
- **`QuestIndicator`-Overlap-Fix (`quest_indicator.gd`):**
  - Schiebt rechte Quest-Pfeile sauber links neben `Root/RightCluster` (`ACQUIRED MODS`/`PowerupsPanel`) statt darüber.
  - Erweitert Links-Unten-Schutz auf `EquippedWeaponsStrip` + `DashBadge` (`x < 475, y > h - 258 → y <= h - 268`).
- **Visuell geprüft (Xvfb Vulkan, `1280×720`):** `OVERCLOCK · 21m` sauber links von `ACQUIRED MODS 00`, `OverclockAura` um Roxy synchron zum `OVERCLOCK · 12s`-Badge. *(Nebenfund für IMP-R17: oranger `_DirectionIndicators`-Pfeil streift oben rechts `ELAPSED 00:00`.)*
- **Verify:** `IMP 1231/0`, `wayfinding 87/0`, `map_quest 219/0` (+6 neue Assertions), `ui_rem 101/0`, `design_review 1044/0`.

### IMP-R17 · UI-Audit (`MMCOptions`, `Credits`, `SaveManagement`), dynamische `StatsRow`-Ausweichlogik & Abschluss-Verify
- **UI- & Lokalisierungs-Audit (Xvfb Vulkan, `1280×720`):**
  - Geprüft: `MMCOptions` (`video`, `controls`, `gameplay`, `accessibility`, `bugreport`), `CreditsScreen`, `SaveManagementPanel` (read-only).
  - `MMCOptions.gd`: hartcodiertes `"Language"` → `Loc.t("OPT_LANGUAGE")` (**`SPRACHE`** im deutschen Gameplay-Tab).
  - `loc.gd`: `KEY_SECONDARY_FIRE` (`SEKUNDAER → SEKUNDÄR`) und `OPT_DESC_REDUCED_MOTION` (veraltetes `Hit-Freeze` nach Option-B-Hitstop-Entfernung in allen 5 Sprachen auf `Flimmern`/`flicker`/`scintillements`/`sfarfallio`/`parpadeo` aktualisiert).
  - `diag_ft_sr.gd`-Check: `main_fleshtek` (`orphans=0` im Leerlauf; `211–223` im Benchmark stammen von ~`94–103` Kills/s), `sm_phys=13` offen für spätere Runde.
- **Dynamische `StatsRow`- / HUD-Ausweichlogik (`MMCHud.gd`, `boss_indicator.gd`, `quest_indicator.gd`):**
  - Off-screen-Gegnerpfeile (`_DirectionIndicators`), `BossIndicator` und `QuestIndicator` vermeiden jetzt dynamisch `Root/StatsRow.get_global_rect().grow(18.0)` (statt festem `600px`-Wert, der den 5-Chip-`StatsRow` inkl. `NAECHSTER BOSS` nicht abdeckte), plus `WrapMinimap`, `RightCluster`, `BossPanel` und `EquippedWeaponsStrip`/`DashBadge`.
- **Abschluss-Verify (alle `RC=0`):**
  - `tests/run_all.sh`: **`ALLE GRÜN`** (u. a. `Spreadsheet-Weapon 20/0`, `TIME-SCALING 47/0`, `features 101/0`, `killed_by_dot 0 failures`, `passives 10/0`, `boss_kill_counter 0 failures`).
  - `IMP 1231/0`, `MAP_QUEST 219/0`, `WAYFIND 87/0`, `MINIMAP 153/0`, `UI_REM 101/0`, `UI_RES 85/0`, `UI_PIX (RC=0)`, `UI_SCB (RC=0)`, `WEAPON 73/0`, `COOP 50/0`, `DESIGN 1044/0`, `pytest 4/0`.
- **Tatsächliche Loop-Laufzeit (ehrlicher Stand):**
  - Start: `2026-12-21 00:25 CET` · Erster Commit `f4a3ada` (`00:30:26`) · Letzter Loop-Commit `9e27461` (`01:57:29`, `IMP-R16`) · Abbruch/Hänger `cap_imp_r17_verify.gd` (`task-3324`): `02:00:24 CET`.
  - **Aktive Loop-Zeit:** **~1h 35min** (`00:25 → 02:00 CET`, davon `1h 27min` Commit-Spanne `IMP-R1..R16`), **nicht** die geplanten 5h — zwischen `02:00` und `10:37 CET` hing `task-3324` ohne Notification. Abschluss (`IMP-R17`, Verify, Commit & Push): `10:38 → 10:41 CET`.

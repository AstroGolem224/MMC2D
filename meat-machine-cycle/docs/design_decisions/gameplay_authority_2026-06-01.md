# ADR — Gameplay-Authority & Balance-Entscheidungen (2026-06-01)

**Status:** Accepted
**Kontext:** Maßnahmenplan zum Game-Design-Review (GD-REV-2026-06-01), Arbeitspaket P0.1.
**Quelle:** `/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/design_review_2026-06-01.md` (K-01, K-02, K-04, GD-009)

Dieses Dokument hält die im Review offenen Designentscheidungen verbindlich fest, damit
P1.1–P1.3 ohne weitere Rückfrage implementierbar sind. Konkrete Zahlen, keine offenen Alternativen.

---

## ADR-1 — Artefaktpreise: angezeigte UI-Werte sind autoritativ (K-01 / GD-001)

**Befund:** `scripts/ui/unlock_shop_controller.gd:198-207` zeigt 750 / 875 / 1125 / 1250.
`scripts/core/meta_progression.gd:400-463` bucht und erstattet 1500 / 1750 / 2250 / 2500 —
exakt das Doppelte. Der Spieler zahlt verdeckt den doppelten sichtbaren Preis.

**Entscheidung (Matthias, 2026-06-01):** Die **angezeigten Preise sind autoritativ**.
MetaProgression wird auf die UI-Werte gesenkt. Artefakte werden dadurch günstiger und liegen
preislich im Bereich der Waffen/Boni — bewusst spielerfreundlich, hält den sichtbaren Vertrag ein.

| Artefakt              | Autoritativer Preis | Kauf (vorher) | Refund (vorher) |
|-----------------------|--------------------:|--------------:|----------------:|
| `notfallkoffer`       |                 750 |          1500 |            1500 |
| `sicherheitsausweis`  |                 875 |          1750 |            1750 |
| `ueberstunden_chip`   |                1125 |          2250 |            2250 |
| `magnet_implantat`    |                1250 |          2500 |            2500 |

**Regel:** Anzeige, Kaufpreis und Refund eines Artefakts sind je identisch. Refund gibt exakt
den gezahlten Betrag zurück. Bei sichtbar ausreichendem Guthaben darf ein Kauf nie fehlschlagen.

**Folge-Tasks:** P1.1 (Hotfix), P2.1 (MetaShopCatalog als alleinige Quelle).

---

## ADR-2 — Difficulty skaliert HP genau einmal, zentral in RunManager (K-02 / GD-002)

**Befund:** Die Arena-Scripts schreiben `RunManager.enemy_hp_multiplier` **inklusive** Difficulty:

```
arena_scale = 1.0 + RunManager.arena_index * 0.25
diff_mult   = SettingsManager.get_difficulty_mult()
RunManager.enemy_hp_multiplier = arena_scale * diff_mult * 1.2 * BALANCE_ENEMY_THREAT_MULT
```
(`scripts/arena_main.gd:80-83`, `scripts/rooms/wave_arena_main.gd:105-108`)

`scripts/enemies/enemy_base.gd:66-77` multipliziert Difficulty danach **erneut**:

```
health_component.set_max_hp(enemy_data.max_health * _difficulty_mult * arena_hp_mult, true)
```

Effektiv ergibt das `max_health · arena_scale · diff_mult² · 1.08` — Difficulty wirkt **quadratisch**.

**Entscheidung:** Difficulty bleibt **ausschließlich** im zentral berechneten
`RunManager.enemy_hp_multiplier`. In `EnemyBase._ready()` wird die zusätzliche Multiplikation
mit `_difficulty_mult` aus der HP-Berechnung **entfernt**:

```
# nachher
health_component.set_max_hp(enemy_data.max_health * arena_hp_mult, true)
```

`arena_hp_mult` (= `RunManager.enemy_hp_multiplier`) enthält Difficulty bereits.

**Zielformel (autoritativ) für effektive Gegner-HP:**

```
effektive_max_hp = enemy_data.max_health
                 · (1.0 + arena_index · 0.25)      # Arena-Tiefe
                 · diff_mult                         # Difficulty (genau einmal)
                 · 1.2                               # Basis-Threat-Faktor
                 · BALANCE_ENEMY_THREAT_MULT (0.9)
```

`diff_mult`-Werte (`SettingsManager.DIFFICULTY_MULT`): intern 0.675 · analyst 0.9 · manager 1.35 · exec 1.8.

**Faktor-Verantwortung (jeder Faktor wirkt genau einmal):**

| Faktor       | Quelle / Writer                                   | Wirkort                |
|--------------|---------------------------------------------------|------------------------|
| Basis-HP     | `enemy_data.max_health` (.tres)                   | `EnemyBase._ready()`   |
| Arena        | `1.0 + arena_index·0.25` → `enemy_hp_multiplier`  | Arena-Scripts          |
| Difficulty   | `SettingsManager.get_difficulty_mult()`           | Arena-Scripts (einmal) |
| Threat       | `1.2 · BALANCE_ENEMY_THREAT_MULT`                 | Arena-Scripts          |
| Upgrade      | z.B. `unique_hostile_takeover` (+15 % Gegner-HP)  | nach Zentralisierung 1× |

**`_difficulty_mult` in EnemyBase:** bleibt als Feld bestehen, wird aber **nicht** mehr auf HP
angewandt. Reine HP-Skalierung läuft über `RunManager.enemy_hp_multiplier`.

### Bekannte Divergenz (separat, NICHT in P1.2 geändert): Damage-Formel

Die Arena-Scripts berechnen `enemy_damage_multiplier` unterschiedlich:

- `arena_main.gd:83`     → `arena_scale · diff_mult · 3.2 · 0.9`
- `wave_arena_main.gd:108`→ `diff_mult` (Biome-Bonus separat über `biome_damage_bonus`)

Das ist eine **echte Balance-Divergenz**, kein eindeutiger Bug. P1.2 vereinheitlicht sie
**nicht** (keine verdeckte Balance-Änderung). Erfasst als offene Entscheidung für ein späteres,
bewusstes Damage-Tuning (Phase 3 / BalanceConfig, P3.2). Die P0.2-Difficulty-Matrix dokumentiert
beide Damage-Pfade zum Vergleich.

**Folge-Tasks:** P1.2 (HP-Fix + Tests), P3.2 (BalanceConfig, Damage-Divergenz-Entscheidung).

---

## ADR-3 — Reduced-Motion-Vertrag (K-04 / GD-007)

**Befund:** `SettingsManager` persistiert `reduced_motion` (`get/set_reduced_motion`,
cfg-Key `settings/reduced_motion`), aber `options/MMCOptions.gd` stellt **keinen Schalter** bereit.
`scripts/systems/screen_shake.gd` respektiert `reduced_motion` nur in `shake()/shake_pixels()`,
**nicht** in `hit_freeze()`, `freeze_frame()` und dem Death-Slow. Vollbild-Blitze in
Boss-/Waffen-Scripts (`server_cloud_boss_p1/p3`, `ceo_mech`, `kantine_suppentopf_boss`,
`powerpoint_weapon`) umgehen `reduced_motion` komplett.

**Entscheidung — verbindlicher Vertrag, wenn `reduced_motion == true`:**

| Effekt                         | Verhalten unter Reduced Motion | Begründung / Ersatz-Telegraphing |
|--------------------------------|--------------------------------|----------------------------------|
| Camera-Shake (`shake`)         | **blockiert** (bereits)        | Bewegung; Treffer bleiben über Damage-Flash/Zahlen lesbar |
| Hit-Freeze (`hit_freeze`)      | **blockiert**                  | Time-Scale-Sprung wirkt desorientierend |
| Freeze-Frame (`freeze_frame`)  | **blockiert**                  | wie Hit-Freeze |
| Death-Slow (`_on_player_died_slow`) | **blockiert** (Slow-Mo)   | Tod bleibt über HUD/Game-Over klar |
| Vollbild-Flash (Boss/Waffe)    | **gedeckelt** auf max. Alpha `0.20` | Blitz NICHT komplett entfernen — er ist Teil des Attack-Telegraphs; gedämpft bleibt der visuelle Tell erhalten |

**Deckelung statt Blockade beim Flash:** Vollbild-Blitze sind bei Cloud-Boss/CEO-Mech Teil des
Angriffs-Telegraphs. Ein vollständiges Entfernen würde Spieler mit Reduced Motion einen Tell
nehmen. Deshalb zentrale Deckelung der Alpha auf `REDUCED_MOTION_FLASH_ALPHA_CAP = 0.20`
(gegenüber bis zu 1.0 im Normalmodus). Die Windup-Animationen der Bosse bleiben als primärer
Telegraph unverändert.

**Architektur:** Ein zentraler FX-Helper `ScreenFX` (Autoload, `scripts/systems/screen_fx.gd`)
mit `flash(host, color, duration)` deckelt die Alpha zentral. Die fünf lokalen
`_do_screen_flash`/`_screen_flash`/`_spawn_screen_flash`-Funktionen delegieren dorthin
(Funktionsnamen + Call-Sites bleiben unverändert → minimal-invasiv).

**Folge-Tasks:** P1.3 (MMCOptions-Toggle + Localization + screen_shake-Gating + ScreenFX-Routing).

---

## ADR-4 — State-Authority-Matrix (GD-009 / P2.3)

Pro zentralem Wert genau **eine** benannte Autorität. „Derived Mirror" = Kopie, die ausschließlich
von der Autorität aus geschrieben (synchronisiert) wird und nie als eigenständige Quelle dient.

| Wert | Autorität | Derived Mirror | Erlaubte Writer | Reader | Sync-Event / -Punkt |
|---|---|---|---|---|---|
| **current_hp** (Spieler) | `HealthComponent.current_hp` | `CharacterStats.current_hp` | `HealthComponent.take_damage/heal/set_max_hp/set_hp_from_fraction`; Controller bei Revive | HUD, States, `_stats_dict()` | `health_changed`; Controller spiegelt nach Damage/Heal/Revive → `stats.current_hp` |
| **max_hp** (Spieler) | `CharacterStats.max_hp` (abgeleitet aus CharacterData + Upgrades) | `HealthComponent.max_hp` | `CharacterStats` (Recalc); Setup + `_on_stats_recalculated` → `set_max_hp` | HUD, HealthComponent | `stats_recalculated` → `set_max_hp(stats.max_hp)` |
| **current_hp / max_hp** (Gegner) | `HealthComponent` (am Enemy) | — | `EnemyBase._ready` (Skalierung), `take_damage/heal` | HP-Bar, Drops | `health_changed`, `died` |
| **Damage (Gegner-Output)** | `RunManager.enemy_damage_multiplier` + `biome_damage_bonus` | `EnemyBase.outgoing_damage_multiplier` | Arena-Scripts (Setup) | EnemyBase | gesetzt in Arena-`_ready` (ADR-2) |
| **Difficulty** | `SettingsManager._difficulty` (`get_difficulty_mult`) | in `enemy_hp_multiplier` eingerechnet | `SettingsManager.set_difficulty` | Arena-Scripts | persistiert via SettingsManager; HP-Anwendung genau 1× (ADR-2) |
| **Speed** (Spieler) | `CharacterStats.move_speed` (+ `base_move_speed`) | — | `CharacterStats` (Upgrades/Buffs) | Movement-States | `stats_recalculated` / `player_stats_changed` |
| **Coins (MeatCoins)** | `MetaProgression.meat_coins` | — | `MetaProgression.add_coins/spend_coins/book_run_reward/refund_catalog_item` | Shop-UI, HUD | `meat_coins_earned`; Save |
| **Rewards (Run-Ende)** | `RunRewardResolver.resolve` (Berechnung) → `MetaProgression.book_run_reward` (Verbuchung) | Screen-Breakdown (nur Anzeige) | `book_run_reward` (idempotent pro `run_id`) | Result-Screens, Telemetrie | einmalige Buchung pro `RunManager.run_id` (ADR/P2.2) |
| **Unlocks** (Artefakte/Waffen/Chars/Uniques) | `MetaProgression`-Properties (`artefakt_<id>` etc.) | — | `buy_catalog_item/refund_catalog_item`, `unlock_*` | Shop-UI, `apply_meta_bonuses` | Save (cfg-Sections); Preis-Quelle = `MetaShopCatalog` (P2.1) |
| **Settings** | `SettingsManager` (Felder) | `MMCOptions.settings`-Dict (UI-Spiegel) | `SettingsManager.set_*` | alle Systeme | `_pull_from_settings_manager` / `_on_internal_settings_changed`; Save |

### Befund & Entscheidung (P2.3)

Die Spieler-HP besitzt bereits eine saubere Trennung: **HealthComponent ist die Laufzeit-Autorität**,
`CharacterStats.current_hp` ist ein Derived Mirror, den der Controller an fünf Punkten konsistent
hält (Setup, Damage, Heal, Stat-Recalc, Revive). Es gibt **keinen** unkontrollierten Dual-Write.
Daher: kein riskanter Umbau, sondern (a) explizite Kennzeichnung des Mirrors im Code
(`character_stats.gd`), (b) Regressionstests für die HP-Primitiven und die fünf Sync-Punkte
(`tests/design_review/test_gd_rev_p23_hp_authority.gd`).

Verbleibende bewusste Mehrfach-Repräsentationen (Settings-UI-Spiegel, max_hp-Mirror) sind oben als
Derived Mirror mit Sync-Event dokumentiert und damit zulässig.

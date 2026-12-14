# GD-REV-2026-06-01 — Phase-1 Regressionstests (P1.4)

Sichert die Quick-Win-Fixes aus dem Maßnahmenplan gegen Regression:

- **P1.1** — Artefaktpreise: UI-Anzeige == Kauf == Refund (750/875/1125/1250, ADR-1).
- **P1.2** — Difficulty wirkt genau einmal auf Gegner-HP (kein `_difficulty_mult` in `EnemyBase`-HP).
- **P1.3** — Reduced Motion: Toggle verdrahtet, `hit_freeze`/`freeze_frame`/Death-Slow gegated,
  Vollbild-Flash zentral über `ScreenFX` gedeckelt, Persistenz + Localization vorhanden.

Die Difficulty-Matrix (4 Stufen × Arena 0/4/8) wird aus
`tests/fixtures/design_review_2026_06_01/difficulty_matrix.json` validiert.

## Ausführen

**Empfohlen — alle Suiten inkl. Import-Cache:**

```bash
bash tests/run_all.sh   # aus meat-machine-cycle/
```

Einzeln (nur wenn der Import-Cache schon steht):

```bash
godot --headless --path meat-machine-cycle --script res://tests/design_review/run_tests.gd
```

Erwartet: `PASS 72 / FAIL 0`, Exit-Code 0. Bei Fehlern Exit-Code 1 mit `FAIL:`-Zeilen.

## WICHTIG: Import-Cache zuerst

Der Godot-Asset-Cache `.godot/imported/` ist gitignored und in einem **frischen Worktree leer**.
Lädt ein Test eine schwere Szenen-/Asset-Kette (z.B. `tests/features` → `EnemyBase` →
Sprites/Audio), versucht Godot diese Assets im `--script`-Headless-Modus **on-demand zu
importieren** — und dieser Pfad **hängt** (terminiert nie). Reine Parser-/Source-Suiten
(`biome_dashboard`, `design_review`) berühren keine importierbaren Assets und sind nicht betroffen.

Lösung: **vor** den Tests einmal den Cache bauen — `tests/run_all.sh` macht das automatisch:

```bash
godot --headless --import --path meat-machine-cycle
```

(Dieser frühere „Headless-Hang" ist damit als Import-Cache-Problem identifiziert und behoben.)

## Design der Suite

Diese Suite ist zusätzlich bewusst **statisch** gehalten (Source-Parsing, Fixture-Vergleich,
reine Funktion auf frischer `ScreenFX`-Instanz) und greift nicht auf Laufzeit-Autoloads zu —
robust und schnell, unabhängig von Save-IO/Netzwerk.

## Fixtures

`tests/fixtures/design_review_2026_06_01/` (regenerierbar via `_generate.py`):

- `artefakt_prices.json` — autoritative Preise + Pre-Fix-Werte.
- `difficulty_matrix.json` — HP-Faktor before/after Fix + Damage-Divergenz, Arena 0/4/8 × 4 Stufen.
- `rewards.json` — Baseline Victory/Death/Golden-Parachute (Referenz für P2.2).

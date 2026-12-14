# Profiling-Report — P5.1 (GD-008) — <SZENARIO> — <DATUM>

> Kopie pro Szenario: `docs/profiling/profile_<szenario>_<datum>.md`.
> Rohdaten-CSV: `user://profiling/profile_<szenario>.csv` (ProfilingProbe).

## Setup (Pflicht protokollieren)
- **Hardware:** CPU / GPU / RAM
- **Godot-Build:** `godot --version`
- **Spiel-Version:** project.godot `application/config/version`
- **Renderer:** GL Compatibility / Forward+
- **Auflösung / Fenstergröße:**
- **Szenario-Seed:** (falls fix gesetzt)
- **Difficulty / Charakter / Waffe:**

## Szenario
Eines von drei (alle drei ausfüllen → je eigene Datei):
- [ ] **früher Run** (Arena 0–1, Basis-Loadout)
- [ ] **mittlerer Run** (Arena ~4, einige Upgrades)
- [ ] **Endgame** (Arena ~8, hohe Feuerrate / Multishot / Split, viele Gegner)

## Messwerte (aus ProfilingProbe-CSV + SUMMARY-Zeile)
| Metrik | Wert |
|---|---|
| Dauer (s) | |
| Ø Frame-Zeit (ms) | |
| Max Frame-Zeit (ms) | |
| Min FPS | |
| Peak Node-Count | |
| Ø Projektil-Spawns/s (`spawns`) | |
| Max Spawns/s (Spitze) | |
| Kills/s (Ø) | |
| Draw-Calls (typ.) | |
| Sichtbare Stutter-/GC-Spikes (Anzahl, subjektiv) | |

> Frame-Zeit & Object/Node-Count zusätzlich im Godot-**Debugger → Monitors** gegenprüfen.
> Spawn-/Kill-Raten auch via EventTracer-Export (`export_trace`) verifizierbar.

## Entscheidungsschwellen → P5.2 (Pooling)
Pooling NUR umsetzen, wenn im Endgame-Szenario mindestens eine Schwelle reißt:
- [ ] Max Frame-Zeit **> 16.6 ms** (unter 60 FPS) wiederholt
- [ ] Sichtbare Stutter-Spikes korreliert mit hoher Spawn-Rate
- [ ] Peak Spawns/s **> <hier Schwelle eintragen>** UND Frame-Zeit-Anstieg dabei

## Fazit / Entscheidung
- [ ] Kein Pooling nötig (Schwellen nicht gerissen) → P5.2 mit Begründung schließen
- [ ] Pooling für Standardprojektile (P5.2) — betroffene Szene/Spawnrate:
- [ ] Pooling für Impact-VFX — betroffene Stellen:

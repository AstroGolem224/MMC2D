# Spec: Character Stat Overview im Pause Menu

**Datum:** 2026-05-10  
**Status:** Approved

---

## Ziel

Den bestehenden einzeiligen `StatsLabel` (ZEIT/KILLS/LEVEL) im Pause Menu durch ein vollständiges 2-Spalten-Stat-Grid mit PNG-Pixelart-Icons ersetzen. Run-Stats (Zeit, Kills, Level) bleiben oben, Charakter-Stats (HP, DMG, Crit, etc.) kommen darunter.

---

## Architektur

### Dateien

| Datei | Änderung |
|---|---|
| `scenes/ui/pause_menu.tscn` | `StatsLabel` → `StatsGrid` (GridContainer 2 Spalten) + Modal-Höhe anpassen |
| `scripts/ui/pause_menu_controller.gd` | `_update_stats()` auf Grid umschreiben, Player-Stats auslesen |
| `assets/ui/stat_icons/` | 10 neue 16×16 PNG-Icons (SVG-generiert) |

### Kein neues Autoload/System nötig
Player-Zugriff: `get_tree().get_first_node_in_group("player")` → `CharacterController` → `.stats` (CharacterStats).  
Fallback: Wenn kein Player (z.B. Arena-Intro noch nicht fertig) → alle Werte zeigen `—`.

---

## Stats-Grid Layout

```
// PAUSE //
─────────────────────────────────────
ZEIT  03:21     KILLS  47     LVL  8
─────────────────────────────────────
[♥]  HP          187 / 220
[◈]  RÜSTUNG     12
[◎]  DODGE       18 %
[⚡] DMG          34
[✦]  CRIT        22 %
[✧]  CRIT DMG    2.1 ×
[≫]  MULTISHOT   2
[⊕]  SPLIT       1
[⌁]  DURCHDRING  0
[⏱]  ATK SPEED   +35 %
─────────────────────────────────────
[ WEITER ]   [ NEUSTART ]
[ OPTIONEN ]
[ HAUPTMENÜ ]   [ BEENDEN ]
```

2-Spalten-GridContainer: linke Spalte = Icon + Label, rechte Spalte = Wert (right-aligned, cyan).  
Modal-Höhe: von ~532px auf ~700px anwachsen lassen (offset_bottom: 292 → 380).

---

## Stat-Quellen (CharacterStats)

| Label | Ausdruck | Format |
|---|---|---|
| HP | `hc.current_hp` / `stats.max_hp` | `"187 / 220"` |
| RÜSTUNG | `stats.get_effective_armor()` | `"12"` |
| DODGE | `stats.dodge_chance * 100` | `"18 %"` |
| DMG | `stats.get_effective_damage()` | `"34"` |
| CRIT | `stats.get_effective_crit_chance() * 100` | `"22 %"` |
| CRIT DMG | `stats.crit_multiplier` | `"2.1 ×"` |
| MULTISHOT | `stats.projectile_count` | `"2"` |
| SPLIT | `stats.projectile_split` | `"1"` |
| DURCHDRING | `stats.projectile_pierce` | `"0"` |
| ATK SPEED | `(stats.get_effective_attack_speed() - 1.0) * 100` | `"+35 %"` |

---

## PNG-Icons (16×16, SVG-generiert)

Icons werden als SVG-Quellen generiert und als 16×16 PNG unter `assets/ui/stat_icons/` abgelegt:

| Dateiname | Stat | Motiv |
|---|---|---|
| `stat_hp.png` | HP | Herz-Umriss |
| `stat_armor.png` | Rüstung | Schild-Diamant |
| `stat_dodge.png` | Dodge | Pfeil-Ausweichen |
| `stat_dmg.png` | DMG | Blitz/Pfeil aufwärts |
| `stat_crit.png` | Crit | Stern/Raute |
| `stat_critdmg.png` | Crit DMG | Doppel-Stern |
| `stat_multishot.png` | Multishot | 3 Pfeile |
| `stat_split.png` | Split | Y-Gabelung |
| `stat_pierce.png` | Durchdringung | Pfeil durch Kreis |
| `stat_atkspeed.png` | Atk Speed | Uhr/Blitz |

Alle Icons: Cyan (`#00D9FF`) auf transparentem Hintergrund, 16×16px.  
SVG-Quellen werden inline im Godot-Script via `ImageTexture` erzeugt — keine externen Tools nötig.

**Alternativ:** Falls SVG-zu-PNG-Konvertierung in Godot-Build unzuverlässig, werden die Icons als echte `.png`-Dateien mit `Image.create()` + direktem Pixel-Drawing generiert (ein einmaliges Editor-Script `generate_stat_icons.gd`).

---

## Implementierungsschritte

1. **Icon-Generator-Script** (`tools/generate_stat_icons.gd`) — Editor-Tool, einmalig ausführen, erzeugt 10 PNGs unter `assets/ui/stat_icons/`
2. **Pause Menu Scene** — `StatsLabel` entfernen, `StatsGrid` (GridContainer) einfügen, Modal-Größe anpassen
3. **Pause Menu Controller** — `_update_stats()` umschreiben: Player-Lookup, Stats lesen, Grid befüllen

---

## Nicht im Scope

- Animationen / Tween auf den Stats-Werten
- Vergleich mit Basis-Stats (Delta-Anzeige)
- Stats außerhalb eines laufenden Runs (Options aus Hauptmenü)

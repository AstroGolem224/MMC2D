# Fix: Outpost-Boss — fehlender Richtungspfeil & Despawn

**Datum:** 2026-06-11  
**Biom:** 07 FleshTek Outpost  
**Betroffene Bosse:** R&D-Prototyp, Chef-Biologin, Der Inkubator

## Symptome

- Kein Boss-Richtungspfeil (Directional Indicator) am Bildschirmrand
- Boss „despawnt" — verschwindet plötzlich aus der Arena
- Console: `CharacterController: NaN position detected`
- Console: `Lambda capture at index 0 was freed`

## Root Cause

### 1. Fehlende `"boss"`-Gruppe

Die drei Outpost-Bosse emittierten `boss_spawned`, waren aber **nicht** in der `"boss"`-Gruppe. Das HUD-Validity-Sweep (`MMCHud._process`) und Multi-Boss-Leisten pollten nur diese Gruppe — der Pfeil-Tracker in `boss_indicator.gd` verlor den Boss, sobald die Position korrumpiert war.

### 2. NaN-Position durch `.normalized()` auf Null-Vektor

`rnd_prototyp_boss` und `chef_biologin_boss` berechneten Bewegung so:

```gdscript
velocity = (target.global_position - global_position).normalized() * speed
```

Steht der Boss exakt auf dem Spieler (häufig bei Overclock-Chase), liefert `.normalized()` **NaN** → `move_and_slide()` setzt `global_position` auf NaN → Boss unsichtbar, Pfeil-Math bricht.

### 3. Lambda-Capture beim Trail-Pool (R&D-Prototyp)

`get_tree().create_timer(...)` am Boss-Node hielt eine Referenz auf `self`. Nach Boss-Tod → `Lambda capture at index 0 was freed`.

## Änderungen

| Datei | Fix |
|-------|-----|
| `enemy_base.gd` | `get_direction_to_player()` nutzt `direction_to()` (NaN-sicher); NaN-Recovery wie beim Player |
| `rnd_prototyp_boss.gd` | `add_to_group("boss")`, sichere Bewegung, `super._physics_process()`, Lifetime-Timer am Pool-Node |
| `chef_biologin_boss.gd` | `add_to_group("boss")`, sichere Bewegung, `super._physics_process()` |
| `inkubator_boss.gd` | `add_to_group("boss")`, `super._physics_process()` |
| `boss_indicator.gd` | Skip non-finite Boss-Positionen beim Zeichnen |

## Testplan

1. Outpost-Arena starten, bis R&D-Prototyp spawnt (150s oder Debug-Spawn)
2. Boss off-screen laufen → gold/roter **BOSS**-Pfeil am Rand sichtbar
3. Boss auf Spielerposition laufen lassen → Boss despawnt **nicht**
4. Boss besiegen → Pfeil + HP-Leiste verschwinden sauber, kein Lambda-Fehler in Console
5. Chef-Biologin + Inkubator wiederholen

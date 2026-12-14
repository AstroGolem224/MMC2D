# Post-Biome Selection Screen — Design Spec

**Datum:** 2026-05-10  
**Projekt:** Meat Machine Cycle (MMC)  
**Status:** Approved

---

## Übersicht

Nach jedem abgeschlossenen Biom (außer dem letzten) erscheint ein neuer **Post-Biome-Selection-Screen**. Der Spieler wählt aus den Powerups die er in diesem Biom neu gesammelt hat, welche er ins nächste Biom mitnimmt. Nicht gewählte Powerups verfallen. Ein optionaler Waffen-Footer erlaubt das Vergessen einer Waffe.

---

## Kernmechanik

### Carry-Forward-Prinzip

Powerups sind während des Bioms **sofort aktiv** (kein Queuing, aktuelles System bleibt). Am Biomende entscheidet der Spieler welche neuen Drops er **weiterträgt**. Nicht weitergetragene Drops werden rückgängig gemacht.

Gesicherte Powerups aus Vorbiomen **akkumulieren** — sie bleiben immer erhalten und stehen nicht zur Wahl. Nur die **neuen Drops dieses Bioms** bilden den Auswahlpool.

### Pool-Definition

Pool = alle Powerups die der Spieler im **aktuellen Biom neu aufgehoben** hat (via `_biome_drops` Array im `UpgradeManager`). Powerups aus früheren Biomen sind nicht im Pool.

### Slot-Kapazitäten

| Slot-Typ | Kapazität | Enthält Rarities |
|---|---|---|
| Common | 3 | COMMON, UNCOMMON |
| Rare | 2 | RARE |
| Epic | 1 | EPIC, LEGENDARY |
| Cursed/Unique | 1 | CURSED, UNIQUE |

- Slots werden nur gerendert wenn der Pool mindestens einen Eintrag der jeweiligen Gruppe enthält (kein leerer Cursed-Slot wenn kein Cursed gefunden)
- Leere Slots (Pool hat weniger als Kapazität): erlaubt — kein Fallback, kein Downgrade
- Spieler kann auch weniger als die maximal möglichen Slots füllen — „Weiter" ist immer aktiv

---

## UI-Layout

### Aufbau (Layout A)

```
┌─────────────────────────────────────────────────────────┐
│  BIOM ABGESCHLOSSEN          Mitnahme ins nächste Level │
├─────────────────────────────────────────────────────────┤
│  GESICHERTE SLOTS                                        │
│  [Epic: Fleischwall] [Rare: —] [Rare: —]                │
│  [Common: —] [Common: —] [Common: —]  [Cursed: —]       │
│  ─────────────────────────────────────────────────────  │
│  POOL (dieses Bioms)                                     │
│  ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐           │
│  │ EPIC   │ │ RARE   │ │ COMMON │ │ COMMON │           │
│  │Fleisch-│ │Metall- │ │Schlag- │ │Tempo+  │           │
│  │wall    │ │haut    │ │kraft   │ │        │           │
│  └────────┘ └────────┘ └────────┘ └────────┘           │
│  ─────────────────────────────────────────────────────  │
│  WAFFE VERGESSEN (optional)                             │
│  [⚡ Ping]  [💀 Powerpoint → vergessen]  [📊 Sheet]    │
│                                                          │
│                                          [Weiter →]     │
└─────────────────────────────────────────────────────────┘
```

### Interaktion

- **Klick auf Pool-Karte** → füllt den nächsten freien Slot der passenden Rarity-Gruppe; Karte wird als „gewählt" ausgeblendet (dimmed)
- **Klick auf gefüllten Slot** → Auswahl rückgängig (Karte im Pool wieder aktiv)
- **Klick auf Waffe im Footer** → markiert sie zum Vergessen (roter Rahmen, „→ vergessen"); nochmal klicken = Markierung aufheben
- **„Weiter"-Button** → immer aktiv; leitet Bestätigung ein

### Stil

Orientiert sich am bestehenden MMC Dark-Theme: schwarzer Hintergrund (`#0d0d0d`), Monospace-Font, Rarity-Farben gemäß existierendem System:
- Common: `#888888`
- Rare: `#4a7aff`
- Epic/Legendary: `#b44fff`
- Cursed/Unique: `#ff4444`
- Waffen: `#ffaa44`

---

## Transition-Flow

```
[Biome Complete]
  └→ _on_biome_complete() / _on_arena_complete()  [main.gd]
       └→ (2s Delay) → victory_screen.tscn         [unverändert]
            └→ continue_pressed Signal
                 └→ post_biome_selection.tscn       [NEU]
                      └→ selection_confirmed(kept)
                           └→ UpgradeManager.finalize_biome_selection(kept)
                                └→ Event Room (30% Chance) / nächste Arena
```

Der Screen erscheint **nur** wenn `_biome_index < MAX_BIOMES` — nicht nach dem letzten Biom.

---

## Datenarchitektur

### `UpgradeManager` — Änderungen

```gdscript
var _biome_drops: Array[UpgradeData] = []
```

**`_on_upgrade_collected()`** — schreibt wie bisher in `_collected`, zusätzlich in `_biome_drops`.

**`get_biome_drops() -> Array[UpgradeData]`** — gibt Pool zurück (gruppiert nach SlotType).

**`finalize_biome_selection(kept: Array[UpgradeData])`**:
1. Iteriert über `_biome_drops`
2. Für jeden Drop nicht in `kept`: ruft `_remove_upgrade(upgrade)` auf
3. Leert `_biome_drops`

**`_remove_upgrade(upgrade: UpgradeData)`** (neue Methode, Inverse von `_apply_upgrade`):
- Zieht Stats aus `CharacterStats` ab (via negierte Stat-Dictionary-Werte)
- Dekrementiert `_stack_counts[upgrade.id]` und entfernt Eintrag wenn 0
- Dekrementiert `_tag_counts` für jeden Tag des Upgrades
- Zerstört `_effect_instances[upgrade.id]` falls vorhanden
- Entfernt Eintrag aus `_collected`
- Synchronisiert `RunManager.applied_upgrade_ids`

**Rarity → SlotType Mapping (statisch):**

```gdscript
enum SlotType { COMMON, RARE, EPIC, SPECIAL }

static func get_slot_type(rarity: UpgradeData.Rarity) -> SlotType:
    match rarity:
        COMMON, UNCOMMON: return SlotType.COMMON
        RARE:             return SlotType.RARE
        EPIC, LEGENDARY:  return SlotType.EPIC
        CURSED, UNIQUE:   return SlotType.SPECIAL
```

**Slot-Kapazitäten als Konstante:**

```gdscript
const SLOT_CAPACITY := { SlotType.COMMON: 3, SlotType.RARE: 2, SlotType.EPIC: 1, SlotType.SPECIAL: 1 }
```

### `RunManager` — Änderungen

`applied_upgrade_ids` wird in `_remove_upgrade()` synchron gehalten (ID wird entfernt).

### `main.gd` — Änderungen

Nach `continue_pressed` des Victory-Screens:
```gdscript
if _biome_index < MAX_BIOMES:
    var screen = preload("res://scenes/ui/post_biome_selection.tscn").instantiate()
    screen.setup(upgrade_manager.get_biome_drops(), weapon_manager.get_weapons())
    add_child(screen)
    await screen.selection_confirmed
    # screen liefert: kept_upgrades, weapon_to_forget (oder null)
    upgrade_manager.finalize_biome_selection(kept_upgrades)
    if weapon_to_forget:
        weapon_manager.forget_weapon(weapon_to_forget)
    screen.queue_free()
# weiter: Event Room / nächste Arena
```

### `WeaponManager` — Änderungen

**`forget_weapon(weapon_id: StringName)`**:
- Findet Waffe in `_weapons` per ID
- Entfernt aus Array, ruft `queue_free()` auf Node
- Emittiert `EventBus.weapon_forgotten.emit(weapon_id)`
- Synchronisiert `RunManager.saved_weapon_ids`

### Neue Dateien

| Datei | Zweck |
|---|---|
| `scripts/ui/post_biome_selection_controller.gd` | Screen-Logik: Pool-Rendering, Slot-Management, Waffen-Footer |
| `scenes/ui/post_biome_selection.tscn` | Scene-Tree: CanvasLayer > Panel > VBox (Slots, Pool, Waffen) |

---

## Edge Cases

| Situation | Verhalten |
|---|---|
| Kein Epic im Pool | Epic-Slot wird nicht gerendert |
| Kein Cursed/Unique im Pool | Cursed-Slot wird nicht gerendert |
| Pool hat 0 Powerups | Screen trotzdem gezeigt (nur Waffen-Footer aktiv) |
| Spieler lässt Slots leer | Erlaubt — „Weiter" immer aktiv |
| Spieler hat 0 oder 1 Waffe | Waffen-Footer nicht gerendert (Vergessen macht keinen Sinn) |
| Letztes Biom abgeschlossen | Post-Biome-Screen wird übersprungen |
| Synergy-Tier fällt durch Rollback | `_tag_counts` korrekt dekrementiert → Synergy-Bonus recalculated |
| Effect-Instanz hat laufende Listener | `_remove_upgrade` zerstört die Instanz → EventBus-Listener werden via `queue_free` automatisch getrennt |

---

## Out of Scope

- Keine Änderung der In-Biome-Upgrade-Auswahl (1 aus 3 nach Räumen bleibt)
- Kein UI für „welche Powerups habe ich bereits gesichert" (evtl. späteres Feature)
- Kein Undo nach „Weiter" bestätigt

# Character Select — Full Rewrite Design Spec
**Datum:** 2026-05-11  
**Scope:** `character_select_new_controller.gd` + `WeaponData` + alle Waffen-`.tres`

---

## 1. Ziel

Den Character-Selector-Screen komplett nach dem Cyberpunk-Pixel-Art-Design aus dem Screenshot + JSON-Spec umbauen. Ansatz B: Full Rewrite des Controllers, alle Build-Funktionen neu, Gameplay-Logik (Navigation, Animation, Unlock-System, Debug-Panel) unverändert übernehmen.

---

## 2. WeaponData — Neues Feld

**Datei:** `resources/weapon_data.gd`

Neues Enum + Export-Feld hinzufügen:

```gdscript
enum AttackType { PROJECTILE, AOE, MINION, MELEE }
@export var attack_type: AttackType = AttackType.PROJECTILE
```

Display-Mapping (inline-Funktion `attack_type_label() -> String`):
- `PROJECTILE` → `"Projektil"`
- `AOE` → `"AOE"`
- `MINION` → `"Minion"`
- `MELEE` → `"Nahkampf"`

**Alle Waffen-`.tres` befüllen** — Zuordnung nach vorhandenem `weapon_type` + Spielmechanik:

| Waffe | attack_type |
|-------|-------------|
| toaster_arm | PROJECTILE |
| staubsauger | PROJECTILE |
| biohazard_spitter | PROJECTILE |
| buro_tacker | PROJECTILE |
| gas9 | PROJECTILE |
| grease_gun | PROJECTILE |
| locher_shotgun | PROJECTILE |
| papier_shuriken | PROJECTILE |
| ping | PROJECTILE |
| redacted_file | PROJECTILE |
| staplerpistole | PROJECTILE |
| aktenkoffer | MELEE |
| kettensaegen_regenschirm | MELEE |
| der_locher | MELEE |
| taschenmesser | MELEE |
| der_wischmopp | MELEE |
| kabel_peitsche | MELEE |
| mainframe_stab | MELEE |
| schluesselband_des_ruins | MELEE |
| co2_feuerloescher | AOE |
| dauer_praesentation | AOE |
| kaffeekanne_flammenwerfer | AOE |
| compliance_megaphon | AOE |
| mikrowelle | AOE |
| pager_bombe | AOE |
| usb_granate | AOE |
| powerpoint | AOE |
| ausbildungsleiter | MINION |
| automatische_heftmaschine | MINION |
| fallakte | MINION |
| meeting_protokoll | MINION |
| spreadsheet | MINION |

---

## 3. Farbpalette & Konstanten

Unverändert aus `CyberTheme`. Im Controller verwendet:

| Konstante | Hex | Zweck |
|-----------|-----|-------|
| `BG_VOID` | `#03060C` | Screen-Hintergrund |
| `BG_SURFACE` | — | Panel-Füllung |
| `ACCENT_MAGENTA` | `#FF1FD2` | Aktive Karte, Name, Header |
| `ACCENT_CYAN` | `#00E6E6` | Werte, Rahmen, inaktive Karten |
| `ACCENT_CYAN_L` | — | Inaktive Kartenränder |
| `TEXT_INK` | — | Beschreibungstext |
| `TEXT_DIM` | — | Labels, Flavor-Text |
| `TEXT_FAINT` | — | Disabled-States |

---

## 4. Layout-Struktur

```
┌─────────────────────────────────────────────────────┐
│  [DBG]    ── CHARAKTER AUSWAHL ──                    │  ← title row
│                                                      │
│   [ALINE]   [KLAUS]    [ROXY]   │  ┌──────────────┐ │
│             (active)            │  │ KLAUS        │ │
│                                 │  │ Bio...       │ │
│    <  A / D ODER PFEILTASTEN >  │  │ // PASSIV    │ │
│                                 │  │ ──────────── │ │
│                                 │  │ HP       100 │ │
│                                 │  │ SPEED    185 │ │
│                                 │  │ DMG       10 │ │
│                                 │  │ CRIT      5% │ │
│                                 │  │ ARMOR      5 │ │
│                                 │  │ ──────────── │ │
│                                 │  │ STANDARD-W.  │ │
│                                 │  │ [icon] Name  │ │
│                                 │  │   PROJEKTIL  │ │
│                                 │  │   FEUERRATE  │ │
│                                 │  │   SCHADEN    │ │
│                                 │  │   STATUS     │ │
│                                 │  │ ──────────── │ │
│                                 │  │ "Flavor..."  │ │
│                                 │  └──────────────┘ │
│ [< ZURÜCK]                [START >]                  │
└─────────────────────────────────────────────────────┘
```

**HBoxContainer Split-Ratio:** Links 3.0 / Rechts 2.0 (wie bisher)

---

## 5. Titel-Zeile

Eigener `HBoxContainer` oben, Anchor Full-Width, Höhe ~50px:

- Links: `ColorRect` 1px Höhe, Magenta, `SIZE_EXPAND_FILL`, vertikal zentriert
- Mitte: `Label` "CHARAKTER AUSWAHL", Orbitron, 22px, Magenta, `SHRINK_CENTER`
- Rechts: `ColorRect` 1px Höhe, Cyan, `SIZE_EXPAND_FILL`, vertikal zentriert

---

## 6. Debug-Button (immer sichtbar)

`[DBG]`-Button anchored top-left (`offset_left=8, offset_top=8`). Immer sichtbar (nicht nur in Debug-Builds). Das Debug-Panel selbst wird nur in `OS.is_debug_build()` aufgebaut — bei Release-Builds macht der Button nichts (Button disabled wenn kein Panel).

---

## 7. Carousel (linke Seite)

Identische Logik wie bisher. Maße nach Spec:

| Slot | Portrait-Bereich | Border | Modulate |
|------|-----------------|--------|----------|
| Active (i==1) | 220×280px | 1px Magenta | 1.0 |
| Side (i!=1) | 140×185px | 1px Cyan | 0.55 alpha |

Karten-BG: Active `Color(0.012, 0.027, 0.047, 0.95)`, Side `Color(0.008, 0.016, 0.031, 0.8)`.

---

## 8. Rechtes Info-Panel — Content-Flow

`PanelContainer` mit `StyleBoxFlat`: `BG_SURFACE`, 1px Cyan-Border, Padding L/R 22px, T/B 20px.

### 8.1 Header-Bereich
- `Label` — Name, Orbitron, 24px, Magenta, links
- `Label` — `"........."`, Mono, 11px, Cyan, `SIZE_EXPAND_FILL`, rechts-aligned (Dots)

### 8.2 Beschreibung + Passiv
- `Label` — Bio-Text, Rajdhani 13px, `TEXT_INK`, autowrap
- `Spacer` 4px
- `Label` — `"// " + passive_name`, Mono 11px, `ACCENT_CYAN_L`
- `Label` — Passive-Beschreibung aus `Loc.t("PASSIVE_" + id.to_upper())`, Rajdhani 11px, `TEXT_DIM`, autowrap

### 8.3 Stat-Sektion
- `_sep()` Cyan
- Stat-Rows: **HP / SPEED / DMG / CRIT CHANCE / ARMOR**
  - Labels links: `TEXT_DIM`, Mono 12px
  - Werte rechts: `ACCENT_CYAN`, Mono 12px
  - CRIT CHANCE: Wert als `"%.0f%%"` formatiert (z.B. `"5%"`)
- `_sep()` Cyan

### 8.4 Waffen-Sektion
- Header: `Label` "STANDARD-WAFFE", Orbitron 13px, Magenta + `ColorRect` 1px Magenta rechts davon (`SIZE_EXPAND_FILL`)
- `HBoxContainer` separation 10:
  - Links: `TextureRect` 64×64, `STRETCH_KEEP_ASPECT_CENTERED` — `weapon_data.icon` oder Fallback `res://assets/weapons/<id>.png`
  - Rechts: `VBoxContainer`
    - `Label` Weapon-Name, Orbitron 14px, Magenta, centered
    - 4 Stat-Rows (wie Char-Stats aber font_size 11):
      - `PROJEKTIL` → `attack_type_label()` 
      - `FEUERRATE` → `"%.1f/s" % fire_rate`
      - `SCHADEN` → `str(int(damage))`
      - `STATUS-EFFEKT` → StatusType-Name oder `"—"`

### 8.5 Flavor-Text
- `_sep_color(ACCENT_MAGENTA, 0.4)` — eigene Hilfsfunktion, die `_sep()` mit übergebenem Color erzeugt
- `Label` — Flavor-Text, Rajdhani 11px, `TEXT_DIM`, autowrap

---

## 9. Weapon-Lookup

Im Controller `_ready()`:
```gdscript
var _weapon_by_id: Dictionary = {}
for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
    _weapon_by_id[str(w.weapon_id)] = w
```

In `_refresh()`: `var wdata: WeaponData = _weapon_by_id.get(d.starting_weapon_id, null)`

**Weapon-Icon-Fallback** (in Reihenfolge):
1. `wdata.icon` (wenn gesetzt)
2. `load("res://assets/weapons/" + d.starting_weapon_id + ".png")` — weapon_id stimmt mit Dateinamen überein (z.B. `toaster_arm`, `der_locher`)
3. `null` → TextureRect bleibt leer

---

## 10. StatusEffect-Display

```gdscript
func _status_label(w: WeaponData) -> String:
    if not w or not w.status_effect:
        return "—"
    match w.status_effect.status_type:
        StatusEffectData.StatusType.BURNING:   return "Brand"
        StatusEffectData.StatusType.TOXIC:     return "Giftig"
        StatusEffectData.StatusType.FROZEN:    return "Gefroren"
        StatusEffectData.StatusType.OVERCLOCKED: return "Übertaktet"
        StatusEffectData.StatusType.CORRUPTED: return "Korrupt"
        StatusEffectData.StatusType.SLOWED:    return "Verlangsamt"
        StatusEffectData.StatusType.WEAKENED:  return "Geschwächt"
        StatusEffectData.StatusType.SILENCED:  return "Stumm"
        StatusEffectData.StatusType.MARKED:    return "Markiert"
        StatusEffectData.StatusType.BLEED:     return "Blutend"
        StatusEffectData.StatusType.CONFUSED:  return "Verwirrt"
    return "—"
```

---

## 11. Beibehaltene Logik (unverändert)

- `_nav()`, `_unhandled_input()`, `_process()` — Navigation + Keyboard
- `_update_anim_frames()` — Sprite-Animation
- `_make_atlas()` — AtlasTexture-Erstellung
- `_is_unlocked()`, `_get_unlock_progress()` — Unlock-System
- `_on_start()`, `_go_back()` — Scene-Transitions
- `_on_debug_start()` — Debug-Start-Logik
- `_build_debug_panel()` — Debug-Panel-Inhalt (nur `OS.is_debug_build()`)

---

## 12. Betroffene Dateien

| Datei | Änderung |
|-------|----------|
| `resources/weapon_data.gd` | `AttackType` enum + `attack_type` field + `attack_type_label()` |
| `resources/weapons/*.tres` (32x) | `attack_type = N` hinzufügen |
| `scripts/ui/character_select_new_controller.gd` | Full Rewrite `_build_*` + `_refresh()` + neue Refs |

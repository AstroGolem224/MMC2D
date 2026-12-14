# MMC Neon-Look in Godot 4 — Shader + Bloom Setup

Das Problem in Godot: CSS `text-shadow: 0 0 8px var(--primary)` hat keine direkte
Entsprechung. Für echten Neon-Look brauchst du **zwei Dinge zusammen**:

1. **WorldEnvironment mit Glow/Bloom** (macht helle Pixel leuchten)
2. **Leuchtende Farben** (HDR-Werte > 1.0) ODER **Neon-Glow-Shader** pro Label

---

## Schritt 1: WorldEnvironment mit Glow aktivieren

Dies ist der **entscheidende Schritt**, der bei dir wahrscheinlich fehlt!
Ohne Glow-Postprocessing sehen Farben einfach nur gesättigt aus — mit Glow
fangen sie an zu leuchten.

### In deiner Main-Szene:

1. Füge einen `WorldEnvironment`-Node hinzu.
2. Erstelle eine neue `Environment`-Resource.
3. In der Environment-Resource:

```
Background:
  Mode = Clear Color          (oder was immer dein Spiel braucht)

Glow:
  Enabled = true              ← WICHTIG
  Levels/1 = 0.5
  Levels/2 = 0.8              ← kleinere Level = feinerer Glow
  Levels/3 = 0.5
  Levels/4 = 0.2
  Intensity = 1.2
  Strength = 1.3
  Bloom = 0.15                ← >0 lässt auch Farben unter 1.0 glühen
  Blend Mode = Screen         (oder Additive für stärkeren Effekt)
  HDR Threshold = 0.9         ← ab diesem Wert fangen Pixel an zu glühen
  HDR Scale = 2.0
```

### Project Settings → Rendering → Viewport:

```
HDR 2D = true                 ← KRITISCH! Ohne das kein echter Glow
```

Wenn `HDR 2D` aus ist, werden Farben > 1.0 geclampt und Glow funktioniert
praktisch nicht. Das ist die häufigste Ursache für "Glow geht in Godot nicht".

---

## Schritt 2: Farben > 1.0 für echtes Leuchten

Sobald HDR 2D an ist, kannst du in Scripten HDR-Farben setzen:

```gdscript
# Normal: Color(1.0, 0.17, 0.84) — gesättigtes Magenta
# HDR:    Color(1.0, 0.17, 0.84) * 2.5 — glüht richtig

label.modulate = Color(1.0, 0.17, 0.84) * 2.5
```

Im Inspector kannst du bei `Color`-Feldern mit "HDR"-Mode Werte > 1 eingeben.

### Theme-basiert:

In Themes klappt das nur über Script-Overrides. Am einfachsten pro
wichtigem Label setzen:

```gdscript
func _ready() -> void:
    $HeadlineLabel.add_theme_color_override("font_color", Color("#ff2bd6") * 2.2)
    $BossNameLabel.add_theme_color_override("font_color", Color("#ff2b5a") * 2.5)
```

---

## Schritt 3: Neon-Glow-Shader (optional, für explizit leuchtende Labels)

Für die "ganz starken" Neon-Labels (Headline auf Death Screen, Boss-Name)
kannst du zusätzlich `MMC_neon_glow.gdshader` verwenden:

```gdscript
func apply_neon(label: Label, color: Color, size: float = 4.0, intensity: float = 2.5) -> void:
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/MMC_neon_glow.gdshader")
    mat.set_shader_parameter("glow_color", color)
    mat.set_shader_parameter("glow_size", size)
    mat.set_shader_parameter("glow_intensity", intensity)
    label.material = mat
```

**Achtung:** Der Shader sampelt die Label-Texture-Alpha radial. Das klappt
gut bei Labels mit transparentem Background. Für Text mit sehr kleinen
Schriftgrößen wirkt der Glow zu breit — dann `glow_size` auf 2.0 runter.

---

## Schritt 4: CRT-Overlay (Scanlines, Vignette, RGB-Split)

`MMC_CRT_overlay.gdshader` ist ein Full-Screen-Overlay. Einrichten:

```gdscript
# In deiner Main-Szene oder als Autoload:

func _setup_crt() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 200                    # sehr hoch, damit es über allem liegt
    add_child(layer)

    var rect := ColorRect.new()
    rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rect.color = Color.WHITE             # wird vom Shader ignoriert

    var mat := ShaderMaterial.new()
    mat.shader = preload("res://shaders/MMC_CRT_overlay.gdshader")
    mat.set_shader_parameter("scanline_strength", 0.18)
    mat.set_shader_parameter("vignette_strength", 1.1)
    mat.set_shader_parameter("chromatic_offset", 0.0015)
    mat.set_shader_parameter("flicker_strength", 0.025)
    rect.material = mat

    layer.add_child(rect)
```

Der Shader liest das Screen-Texture, d.h. er rendert das darunterliegende
Bild mit RGB-Split + Scanlines + Vignette + Flicker neu. Das ist genau der
"haze look" aus dem HTML.

**Wichtig:** Der CRT-Layer muss **unter** dem Glow-Postprocessing liegen,
d.h. Glow passiert zuerst (auf 2D-Canvas), CRT-Shader dann drüber.
Das ist bei `CanvasLayer` mit hohem `layer`-Wert automatisch der Fall.

---

## Schritt 5: Sweep-Line Animation (die diagonal laufende Linie)

Rein per `AnimationPlayer` ohne Shader:

```gdscript
# In einer Szene mit CanvasLayer (hoher layer):
# - ColorRect (width=100%, height=2, color=cyan mit modulate-alpha)
# - AnimationPlayer mit einer Animation "sweep":
#     position:y: -4 → viewport_height, Dauer 9s, linear, looped

# Per Script:
var sweep := ColorRect.new()
sweep.color = Color(0.153, 0.898, 1.0, 0.4)
sweep.custom_minimum_size = Vector2(0, 2)
sweep.anchor_right = 1.0
# modulate für Glow
sweep.modulate = Color(1,1,1) * 2.0   # benötigt HDR 2D

var tw := create_tween().set_loops()
tw.tween_property(sweep, "position:y", get_viewport().size.y, 9.0).from(-4.0)
```

---

## Tipps für den finalen Look

1. **HDR 2D muss an sein** — kontrolliere: Project Settings → Rendering → Viewport → HDR 2D = true
2. **Bloom-Glow zuerst, Neon-Shader nur wo nötig** — nicht jedes Label braucht Shader. Nur Headline, Boss-Name, XP-Level-Up, Damage-Floaters.
3. **Farbwerte für Glow:** `Color(...) * 1.5` ist subtil, `* 2.5` ist "richtig neon", `* 4.0` ist "Augenkrebs".
4. **CRT-Scanline-Strength nicht > 0.25** — sonst wird alles unlesbar.
5. **Chromatic Offset nicht > 0.003** — sonst Kopfweh.

---

## Die häufigsten Fehler

| Symptom | Ursache | Fix |
|---|---|---|
| Glow funktioniert nicht | HDR 2D ist aus | Project Settings → Rendering → Viewport → HDR 2D = true |
| Glow zu schwach | Farben nicht HDR | `color * 2.0` oder höher |
| Glow nur auf sehr hellen Stellen | Bloom = 0 | Environment → Glow → Bloom = 0.15 |
| Scanlines unsichtbar | scanline_density zu hoch/niedrig | Ziel: ~720 für 1080p-Viewport |
| RGB-Split zu stark | chromatic_offset > 0.003 | Auf 0.0015 zurück |
| CRT-Shader rendert schwarz | SCREEN_TEXTURE nicht lesbar | Shader muss in CanvasLayer > 0 sein, nicht auf root |

---

## Checkliste vor dem Screenshot

- [ ] HDR 2D = true
- [ ] WorldEnvironment mit Glow-Resource vorhanden
- [ ] Bloom ≥ 0.1
- [ ] Haupt-Labels in Magenta/Cyan mit modulate * 2.0+
- [ ] CRT-Overlay auf CanvasLayer 200
- [ ] Project läuft im Forward+ Renderer (Mobile/Compat-Renderer haben eingeschränktes Glow)

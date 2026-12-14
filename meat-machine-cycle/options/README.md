# MMC Options Menu — Godot 4 Integration

Drop this `options/` folder into `res://` so you have:

```
res://options/
  MMCOptions.tscn              ← scene
  MMCOptions.gd                ← controller + all row logic
  mmc_options_theme.tres       ← theme (cyan/magenta neon)
  fonts/
    Orbitron-Bold.ttf
    ShareTechMono-Regular.ttf
    Rajdhani-SemiBold.ttf
```

## 1. Get the fonts
Same three as the HUD — place TTFs in `res://options/fonts/`:
- **Orbitron** Bold — https://fonts.google.com/specimen/Orbitron
- **Share Tech Mono** — https://fonts.google.com/specimen/Share+Tech+Mono
- **Rajdhani** SemiBold — https://fonts.google.com/specimen/Rajdhani

## 2. Add to your game
```gdscript
# In your main / pause-menu controller
@onready var options: MMCOptions = preload("res://options/MMCOptions.tscn").instantiate()

func _ready() -> void:
    add_child(options)
    options.hide()
    options.settings_changed.connect(_on_settings_changed)
    options.closed.connect(_on_options_closed)

func _on_open_options_pressed() -> void:
    options.open()

func _on_settings_changed(s: Dictionary) -> void:
    # Apply live — for example:
    AudioServer.set_bus_volume_db(0, linear_to_db(s.master_vol / 100.0))
    AudioServer.set_bus_volume_db(1, linear_to_db(s.music_vol / 100.0))
    AudioServer.set_bus_volume_db(2, linear_to_db(s.sfx_vol / 100.0))
    Engine.max_fps = s.fps
    DisplayServer.window_set_vsync_mode(
        DisplayServer.VSYNC_ENABLED if s.vsync else DisplayServer.VSYNC_DISABLED
    )
    # Persist:
    var cfg := ConfigFile.new()
    for k in s: cfg.set_value("mmc", k, s[k])
    cfg.save("user://settings.cfg")

func _on_options_closed() -> void:
    get_tree().paused = false    # if you used it as a pause menu
```

## 3. Public API

| Method | Purpose |
|---|---|
| `open()` | Fade in + show |
| `close()` | Fade out + emit `closed` |
| `set_tab(id)` | Jump to `"audio" / "video" / "controls" / "accessibility" / "operative"` |
| `get_settings()` | Current settings `Dictionary` |
| `load_settings(dict)` | Apply saved settings (call once after instancing to restore) |

## 4. Signals

```gdscript
signal settings_changed(settings: Dictionary)  # fires on EVERY change
signal closed()                                 # fires after close() fade
```

Full settings keys (see top of `MMCOptions.gd` for defaults):
`master_vol, music_vol, sfx_vol, voice_vol, track, subtitles,
display_mode, resolution, fps, vsync, preset, scanlines, chroma, palette,
mouse_sens, invert_y, aim_assist, key_up..key_pause,
ui_scale, shake, flash_reduction, colorblind, text_size, hold_sprint,
high_contrast, dmg_indicator,
callsign, department, difficulty, permadeath, hud_opacity, auto_save`

## 5. Load saved settings on startup
```gdscript
func _ready():
    var cfg := ConfigFile.new()
    if cfg.load("user://settings.cfg") == OK:
        var dict := {}
        for k in cfg.get_section_keys("mmc"):
            dict[k] = cfg.get_value("mmc", k)
        options.load_settings(dict)
```

## Parity notes vs. the web version
- ✅ Full 5-tab structure, sidebar navigation, content panel
- ✅ All row types: slider, toggle, dropdown, segmented, keybind, text, static
- ✅ Live `settings_changed` signal on every edit
- ✅ Key-rebind with click-to-listen
- ⚠️ **Background FX** (scanline overlay, sweep, vignette, corner brackets,
  angled clip-paths) are CSS effects. For full parity in Godot add a
  fragment shader on the root `ColorRect` — ~30 lines of GLSL. Ask if you
  want one.
- ⚠️ The clip-path angled cuts on panels are flat rectangles in Godot —
  you'd need a custom `StyleBox` or NinePatchRect with cut-corner art for
  exact match.

## Extending
Add a new setting: edit `settings` dict at the top of `MMCOptions.gd`,
then add one line in the relevant `_build_*()` func using the helper:
`_slider_row / _toggle_row / _dropdown_row / _segmented_row / _text_row`.

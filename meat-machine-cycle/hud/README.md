# MMC Cyberpunk HUD — Godot 4 Integration

Drop this `hud/` folder into `res://` so you have:

```
res://hud/
  MMCHud.tscn          ← the HUD scene
  MMCHud.gd            ← controller script
  mmc_theme.tres       ← shared theme (panels, bars, fonts)
  fonts/
    Orbitron-Bold.ttf
    ShareTechMono-Regular.ttf
    Rajdhani-SemiBold.ttf
```

## 1. Get the fonts
All three are on Google Fonts (free, open licence). Download and drop the TTFs
into `res://hud/fonts/`:
- **Orbitron** (Bold) — https://fonts.google.com/specimen/Orbitron
- **Share Tech Mono** — https://fonts.google.com/specimen/Share+Tech+Mono
- **Rajdhani** (SemiBold) — https://fonts.google.com/specimen/Rajdhani

## 2. Add to your game
In your main gameplay scene, instance the HUD as a child:

```gdscript
# in your Game.gd
@onready var hud: MMCHud = preload("res://hud/MMCHud.tscn").instantiate()

func _ready() -> void:
    add_child(hud)
    hud.set_hp(player.hp, player.max_hp)
    hud.set_level(player.level)
    hud.set_boss("MIDDLE MANAGER_V9", boss.hp, boss.max_hp, 1, 4)
```

## 3. Wire up your game signals
```gdscript
# Whenever values change, push them into the HUD:
player.hp_changed.connect(func(hp, max_hp): hud.set_hp(hp, max_hp))
player.xp_changed.connect(func(xp, needed): hud.set_xp(xp, needed))
player.level_up.connect(func():
    hud.set_level(player.level)
    hud.level_up())     # triggers flash + pulse
player.damaged.connect(func(dmg): hud.take_damage(dmg))
game.enemy_killed.connect(func(): hud.set_kills(game.kills))
player.picked_up_powerup.connect(func(name, rare): hud.add_powerup(name, rare))
boss.hp_changed.connect(func(hp): hud.set_boss(boss.name, hp, boss.max_hp, boss.phase, 4))
```

## 4. Full public API

| Method | Purpose |
|---|---|
| `set_hp(current, max)` | Update HP bar + readout (auto low-state) |
| `set_xp(current, needed)` | Update XP bar |
| `set_level(n)` | Set level number in the diamond |
| `set_kills(n)` | Update kill counter |
| `set_combo(n)` | Update combo multiplier |
| `set_elapsed_ms(ms)` | Set elapsed timer |
| `set_next_boss_ms(ms)` | Set next-boss countdown |
| `set_boss(name, hp, max_hp, phase, total_phases)` | Update boss bar |
| `add_powerup(name, rare, rank="I")` | Append a powerup; existing auto-ranks I→II→III→MAX |
| `take_damage(n)` | Applies HP loss + screen shake + red floater |
| `level_up()` | Triggers the level-up flash + diamond pulse |

## 5. Optional: portrait
`Root/LeftCluster/PortraitWrap/VB/Portrait` is a `TextureRect`. Swap its
`texture` to your character portrait in the inspector, or at runtime:

```gdscript
hud.portrait_rect.texture = preload("res://art/portraits/empl4471.png")
```

## Notes on parity with the web version
What Godot gives you out of the box vs. what would need custom shaders:

- ✅ Full layout, panels, bars, counters, powerup list, level diamond, stat chips
- ✅ Screen shake, level-up flash, damage floaters
- ✅ Theme-based palette (edit colors in `MMCHud.gd` constants — all UI updates)
- ⚠️ **Scanlines / CRT / chromatic aberration / glitch** are CSS-only effects
  in the web version. For full parity in Godot, add a `CanvasLayer` on top
  with a `ColorRect` using a fragment shader. A scanline shader is ~20
  lines of GLSL — ask me if you want one and I'll drop it in.
- ⚠️ Boss-name RGB glitch is approximated via text outline. For the
  animated split-glitch, you'd want a shader pass on the label.

## Changing the palette
All colors live as `const C_*` at the top of `MMCHud.gd`. Change the
magenta/cyan constants and all dynamic colors update. Static panel
borders live in `mmc_theme.tres` — edit the `border_color` fields of
the StyleBoxFlat sub-resources.

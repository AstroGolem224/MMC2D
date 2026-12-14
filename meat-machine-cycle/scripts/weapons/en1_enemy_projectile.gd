class_name En1EnemyProjectile
extends Projectile

## Gegner-Projektil aus dem 4x4-Sheet wpn_projectiles_en1.png.
## sprite_frame 0-15 wählt den Slot; VFX (Spin, Trail, Glow, Sparks) werden
## per _configure_vfx() automatisch konfiguriert — kein manuelles Setzen nötig.
@export var sprite_frame: int = 0

const _SHEET := preload("res://assets/weapons/wpn_projectile_en1b.png")

func _ready() -> void:
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		spr.texture = _SHEET
		spr.hframes = 4
		spr.vframes = 4
		spr.frame = clampi(sprite_frame, 0, 15)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_configure_vfx()
	if sprite_frame == 15 and spr:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat
	super._ready()


func _configure_vfx() -> void:
	match sprite_frame:
		0:  # Spam-Bot — Briefumschlag, leicht rotierend
			sprite_spin_rate_deg = 60.0
		1:  # Printer-Jam — CD-ROM Kreissäge
			sprite_spin_rate_deg = 300.0
		2:  # Corpo-Agent — Chrom-Heftklammer, Kinetic-Trail
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.8, 0.8, 0.8, 1.0)
		3:  # CEO-Mech — vergoldete Mini-Rakete, Smoke + Glow
			trail_mode = TrailMode.SMOKE
			trail_color = Color(1.0, 0.4, 0.1, 1.0)
			glow_enabled = true
			glow_color = Color(1.0, 0.5, 0.1, 1.0)
		4:  # Slicer-Drone — Pizzaschneider-Blatt
			sprite_spin_rate_deg = 360.0
		5:  # Vending-Vanguard — Cola-Dose, neongrün leuchtend
			sprite_spin_rate_deg = 120.0
			glow_enabled = true
			glow_color = Color(0.2, 1.0, 0.2, 1.0)
		6:  # Freezer-Ghost — Eis-Splitter, Kinetic + Cyan-Glow
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.4, 0.8, 1.0, 1.0)
			glow_enabled = true
			glow_color = Color(0.4, 0.8, 1.0, 1.0)
		7:  # Kantine-Koch — Suppenterrine, leichtes Wobble
			sprite_wobble_px = 2.5
		8:  # Debugger — Synapsen-Projektil, Pink-Kinetic + Glow
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.2, 0.8, 1.0)
			glow_enabled = true
			glow_color = Color(1.0, 0.2, 0.8, 1.0)
		9:  # Chef-Biologin — Fleisch-Blob, Wobble
			sprite_wobble_px = 3.0
		10: # Bohr-Läufer — Spiralbohrer, maximale Spin + Gelb-Funken + Kinetic
			sprite_spin_rate_deg = 720.0
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.9, 0.0, 1.0)
			sparks_enabled = true
			sparks_color = Color(1.0, 0.9, 0.0, 1.0)
		11: # Inkubator — Kokon-Sack, Grün-Glow + leichtes Wobble
			glow_enabled = true
			glow_color = Color(0.2, 1.0, 0.3, 1.0)
			sprite_wobble_px = 2.0
		12: # Toner-Anomalie — Toner-Klumpen, Orange-Kinetic + Glow
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.5, 0.1, 1.0)
			glow_enabled = true
			glow_color = Color(1.0, 0.5, 0.1, 1.0)
		13: # Festplatten-Spucker — Platinen-Splitter, Cyan-Glow + Funken
			glow_enabled = true
			glow_color = Color(0.0, 1.0, 1.0, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.0, 1.0, 1.0, 1.0)
		14: # Mahnschreiben — Origami-Fledermaus, Spin
			sprite_spin_rate_deg = 180.0
		15: # Void-Protokoll — Daten-Würfel, Pink-Kinetic + Glow + Additive
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.2, 1.0, 1.0)
			glow_enabled = true
			glow_color = Color(1.0, 0.2, 1.0, 1.0)

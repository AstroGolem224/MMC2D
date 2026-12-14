class_name En2EnemyProjectile
extends Projectile

## Gegner-Projektil aus dem 4x4-Sheet wpn_projectiole_en2b.png (Sheet 2).
## sprite_frame 0-15 wählt den Slot; VFX automatisch per _configure_vfx().
@export var sprite_frame: int = 0

const _SHEET := preload("res://assets/weapons/wpn_projectiole_en2b.png")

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
		0:  # Kabel-Techniker — Kupferdraht-Schlinge, Cyan-Lichtbögen
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.0, 1.0, 1.0, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.6, 1.0, 1.0, 1.0)
			glow_enabled = true
			glow_color = Color(0.0, 0.9, 1.0, 1.0)
		1:  # Logic-Bomb — rote Dynamitstange, tickendes Wobble
			glow_enabled = true
			glow_color = Color(1.0, 0.1, 0.1, 1.0)
			sprite_wobble_px = 2.0
		2:  # Bit-Siphon — rotierendes neon-cyanfarbenes "0"-Datenbit
			sprite_spin_rate_deg = 360.0
			glow_enabled = true
			glow_color = Color(0.0, 1.0, 1.0, 1.0)
		3:  # Headhunter — Corporate-Blau LinkedIn-Pfeil, Kinetic-Trail
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.2, 0.4, 1.0, 1.0)
		4:  # Board-Member — rotierender Goldbarren, weiße Specular-Sparks
			sprite_spin_rate_deg = 180.0
			sparks_enabled = true
			sparks_color = Color(1.0, 0.95, 0.6, 1.0)
		5:  # Salad-Tosser — mutierter Brokkoli, toxisch-grüne Sporen
			glow_enabled = true
			glow_color = Color(0.1, 1.0, 0.1, 1.0)
			sprite_wobble_px = 2.5
			sparks_enabled = true
			sparks_color = Color(0.2, 1.0, 0.2, 1.0)
		6:  # Fork-Fiend — rotierende Kantinen-Gabel
			sprite_spin_rate_deg = 300.0
		7:  # Spoon-Striker — Suppenlöffel mit neon-pinkem Glibber
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.2, 0.8, 1.0)
			sprite_wobble_px = 3.0
		8:  # Autonomer Arm — Cyber-Finger, Blutspritzer-Trail
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.8, 0.05, 0.05, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.9, 0.1, 0.1, 1.0)
		9:  # Biomasse-Blob — Fleisch-Auge, Nervenstrang-Schweif
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.7, 0.1, 0.1, 0.8)
			sprite_wobble_px = 3.0
		10: # Flickmacher — Panzertape-Rolle, silberne Fäden
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.75, 0.75, 0.8, 1.0)
			sprite_spin_rate_deg = 90.0
		11: # Schrott-Räuber — Blechdose, schwarzes Altöl
			sprite_wobble_px = 2.0
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.08, 0.08, 0.08, 0.9)
		12: # Hanteln-Werfer — gusseiserne Hantelscheibe, Maximal-Spin
			sprite_spin_rate_deg = 720.0
		13: # Cardio-Zombie — Schweißband, giftig-gelbes Aerosol
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.85, 0.85, 0.1, 0.7)
			sprite_wobble_px = 1.5
		14: # Bandbreiten-Vampir — rotes Leech-Zahnrad, Glow + Spin + Sparks
			sprite_spin_rate_deg = 180.0
			glow_enabled = true
			glow_color = Color(1.0, 0.1, 0.1, 1.0)
			sparks_enabled = true
			sparks_color = Color(1.0, 0.2, 0.2, 1.0)
		15: # Trojaner-Hülle — Hologramm-Paket, Pink-Cyan-Glitch + Additive
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.2, 1.0, 1.0)
			glow_enabled = true
			glow_color = Color(0.0, 1.0, 1.0, 1.0)

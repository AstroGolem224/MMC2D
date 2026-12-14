class_name En3EnemyProjectile
extends Projectile

## Gegner-Projektil aus dem 4x4-Sheet wpn_projectile_en3.png (Sheet 3).
## sprite_frame 0-15 wählt den Slot; VFX automatisch per _configure_vfx().
@export var sprite_frame: int = 0

const _SHEET := preload("res://assets/weapons/wpn_projectile_en3.png")

func _ready() -> void:
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		spr.texture = _SHEET
		spr.hframes = 4
		spr.vframes = 4
		spr.frame = clampi(sprite_frame, 0, 15)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_configure_vfx()
	if sprite_frame in [9, 12] and spr:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		spr.material = mat
	super._ready()


func _configure_vfx() -> void:
	match sprite_frame:
		0:  # Packet-Sniffer — neonblauer Daten-Haifischzahn, Kinetic-Trail
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.2, 0.5, 1.0, 1.0)
			glow_enabled = true
			glow_color = Color(0.2, 0.5, 1.0, 1.0)
		1:  # Data-Wraith — grüner Binärcode-Schädel, Smoke-Trail + Glow
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.1, 0.9, 0.1, 0.8)
			glow_enabled = true
			glow_color = Color(0.1, 1.0, 0.2, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.2, 1.0, 0.3, 1.0)
		2:  # Exec. Assistant — kochendes Espressotässchen, Gold-Glow
			glow_enabled = true
			glow_color = Color(1.0, 0.8, 0.0, 1.0)
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.08, 0.04, 0.0, 0.9)
			sprite_wobble_px = 2.0
		3:  # Lobbyist — Schmiergeldbündel, Rot-Glow + grüner Kinetic-Trail
			glow_enabled = true
			glow_color = Color(1.0, 0.1, 0.0, 1.0)
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.0, 0.8, 0.15, 1.0)
		4:  # Pest-Control Bot — rotierende Giftdüse, Violet-Smoke + Glow
			sprite_spin_rate_deg = 90.0
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.6, 0.05, 0.9, 0.8)
			glow_enabled = true
			glow_color = Color(0.7, 0.1, 1.0, 1.0)
		5:  # Steam-Vent — Dampfventil, weißer Smoke-Schweif
			trail_mode = TrailMode.SMOKE
			trail_color = Color(0.85, 0.85, 0.9, 0.8)
		6:  # Revisions-Loop — cyanfarbener Tether-Ring, Spin + Glow
			sprite_spin_rate_deg = 90.0
			glow_enabled = true
			glow_color = Color(0.0, 1.0, 1.0, 1.0)
		7:  # Synapse-Spinne — Hot-Pink Nervenknoten, Violet-Sparks
			glow_enabled = true
			glow_color = Color(1.0, 0.2, 0.7, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.7, 0.1, 1.0, 1.0)
		8:  # Kündigungs-Konfetti — Papiersack, buntes Wobble + Kinetic
			sprite_wobble_px = 3.0
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.8, 0.1, 1.0)
		9:  # Magnet-Kran — Gusseisenhaken, Blau-Glow + Wobble (Additive)
			glow_enabled = true
			glow_color = Color(0.2, 0.4, 1.0, 1.0)
			sprite_wobble_px = 2.5
		10: # Handtuch-Pitscher — nasses Handtuch, Spin + Cyan-Sweat-Trail
			sprite_spin_rate_deg = 180.0
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.3, 0.8, 1.0, 1.0)
		11: # Yoga-Irrer — lila Yogamatte, Biohazard-Grün-Glow + Sparks
			glow_enabled = true
			glow_color = Color(0.3, 1.0, 0.1, 1.0)
			sparks_enabled = true
			sparks_color = Color(0.2, 1.0, 0.0, 1.0)
			sprite_wobble_px = 2.0
		12: # System-Integrität — goldenes Schild-Symbol, Kinetic + Sparks (Additive)
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.85, 0.0, 1.0)
			glow_enabled = true
			glow_color = Color(1.0, 0.85, 0.0, 1.0)
			sparks_enabled = true
			sparks_color = Color(1.0, 0.9, 0.3, 1.0)
		13: # DDoS-Kaskade — schwarzer Datenstrom-Splitter, Rot-Sparks + Trail
			trail_mode = TrailMode.KINETIC
			trail_color = Color(1.0, 0.1, 0.1, 1.0)
			sparks_enabled = true
			sparks_color = Color(1.0, 0.1, 0.1, 1.0)
		14: # Spam Bot NG+ — brennender Outlook-Ordner, Feuer-Smoke + Orange-Glow
			trail_mode = TrailMode.SMOKE
			trail_color = Color(1.0, 0.35, 0.0, 0.9)
			glow_enabled = true
			glow_color = Color(1.0, 0.5, 0.0, 1.0)
			sparks_enabled = true
			sparks_color = Color(1.0, 0.9, 0.1, 1.0)
		15: # Fleischwolf-KI — poliertes Chromklingen-Messer, Max-Spin + Blut-Trail
			sprite_spin_rate_deg = 720.0
			trail_mode = TrailMode.KINETIC
			trail_color = Color(0.9, 0.05, 0.05, 1.0)

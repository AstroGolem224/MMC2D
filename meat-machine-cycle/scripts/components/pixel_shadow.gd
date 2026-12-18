## PixelShadow — Einheitlicher Hi-Bit-Pixelart-Kontaktschatten fuer Spieler, Gegner & Bosse (MMC2D v0.4).
##
## Ersetzt die alten unscharfen Ganzkoerper-Blur-Halos (shadow_blur.gdshader, scale 1.28x1.03)
## durch klassische pixelgerasterte 3-Stufen-Kontaktschatten (Enter the Gungeon / Eastward /
## Children of Morta):
##   • 3 aufloesungsangepasste NEAREST-Texturen (sm 24x10 / md 44x16 / lg 80x28) fuer
##     einheitliche Pixeldichte vom Spieler ueber Standard-Gegner bis zu 340-px-Bossen.
##   • Statisch gecachte Fuss-Vermessung auf Frame 0 (pro Texture+Grid genau 1x) -> exakte
##     Verankerung direkt unter den echten Schuhen/Raedern/Basen statt im Leer-Padding.
##   • Absoluter Boden-Shadow-Layer (z_index = -4091): ueber Wrap-Boden (-4096), AoE-Zonen (-4095),
##     Rauch (-4093) & Zonen-Quest (-4092), stets unter allen Charakteren/Gegnern/Bossen.
##   • Als Geschwister-Kind am Actor-Root (NICHT unter Sprite): kein weisses Mit-Blitzen bei
##     Hit-Flash, kein Verschwinden bei I-Frame-Blink, 100% automatisches Elite-Scaling,
##     0 Fragment-Shader-Kosten (1 GPU-Batch fuer alle Schatten).
class_name PixelShadow
extends Sprite2D

const _TEX_SM := preload("res://assets/vfx/shadows/pixel_shadow_sm_atlas.tres")  # 24x10 (shared atlas)
const _TEX_MD := preload("res://assets/vfx/shadows/pixel_shadow_md_atlas.tres")  # 44x16 (shared atlas)
const _TEX_LG := preload("res://assets/vfx/shadows/pixel_shadow_lg_atlas.tres")  # 80x28 (shared atlas)

## Absoluter Ground-Shadow-Layer: direkt ueber Boden/AoE/ZoneCapture, stets unter allen Actors.
const GROUND_Z_INDEX: int = -4091
## Dezenter Richtungs-Versatz passend zur MEAT-CORP Deckenbeleuchtung (oben links).
const DIRECTIONAL_OFFSET := Vector2(1.0, 2.0)
const ALPHA_SCAN_THRESHOLD: float = 0.35
const _IGNORED_SPRITE_NAMES: Array[String] = ["ExplosionVFX", "DamageSprite", "PixelShadow"]

## Statischer Cache: key ("path|hf|vf|frame") -> Dictionary mit normierten Frame-Metriken.
static var _metrics_cache: Dictionary = {}

var _target_sprite: Sprite2D = null
var _width_mult: float = 1.0
var _extra_y_offset: float = 0.0
var _base_pos: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE
var _base_alpha: float = 1.0
var _foot_cx_offset: float = 0.0
var _last_flip_h: bool = false
var _hover_lift_norm: float = 0.0   # 0.0 = Bodenkontakt, +1.0 = max Hoehe, -1.0 = tiefster Punkt
var _is_dashing: bool = false
var _calibrated: bool = false


## Findet das primaere visuelle Sprite2D eines Actors (unterstuetzt Sprite, Sprite2D, WalkSprite).
static func find_primary_sprite(actor: Node) -> Sprite2D:
	if not is_instance_valid(actor):
		return null
	for candidate_name: String in ["Sprite", "Sprite2D", "WalkSprite"]:
		var node := actor.get_node_or_null(candidate_name)
		if node is Sprite2D:
			return node as Sprite2D
	for child: Node in actor.get_children():
		if child is Sprite2D and not (child.name in _IGNORED_SPRITE_NAMES) and not (child is PixelShadow):
			return child as Sprite2D
	return null


## Haengt einen PixelShadow sauber am Actor-Root ein (idempotent — nie doppelt).
static func attach_to_actor(
	actor: Node2D,
	sprite_node: Sprite2D = null,
	width_mult: float = 1.0,
	y_offset: float = 0.0
) -> PixelShadow:
	if not is_instance_valid(actor):
		return null
	var spr := sprite_node if is_instance_valid(sprite_node) else find_primary_sprite(actor)
	if spr == null:
		return null
	var existing := actor.get_node_or_null("PixelShadow") as PixelShadow
	if is_instance_valid(existing):
		existing.configure(spr, width_mult, y_offset)
		return existing
	var shadow := PixelShadow.new()
	shadow.name = "PixelShadow"
	actor.add_child(shadow)
	shadow.configure(spr, width_mult, y_offset)
	return shadow


## Haengt PixelShadow(s) an jeden Gegner/Boss (inkl. Multi-Unit-Gegner wie GymSpinningKlasse).
static func attach_all_for_enemy(enemy: Node2D, width_mult: float = 1.0, y_offset: float = 0.0) -> Array[PixelShadow]:
	var result: Array[PixelShadow] = []
	if not is_instance_valid(enemy):
		return result
	var primary := find_primary_sprite(enemy)
	if primary != null:
		var s := attach_to_actor(enemy, primary, width_mult, y_offset)
		if s != null:
			result.append(s)
		return result
	# Multi-Unit-Fallback (z. B. GymSpinningKlasse mit Bike0..Bike4/Sprite2D)
	for child: Node in enemy.get_children():
		if child is Node2D and not (child is PixelShadow):
			var sub_spr := find_primary_sprite(child)
			if sub_spr != null:
				var s := attach_to_actor(child as Node2D, sub_spr, width_mult, y_offset)
				if s != null:
					result.append(s)
	return result


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = GROUND_Z_INDEX
	centered = true
	set_process(false)


func configure(sprite_node: Sprite2D, width_mult: float = 1.0, y_offset: float = 0.0) -> void:
	_target_sprite = sprite_node
	_width_mult = maxf(0.25, width_mult)
	_extra_y_offset = y_offset
	_calibrated = false
	recompute_from_sprite()


func recompute_from_sprite() -> void:
	if not is_instance_valid(_target_sprite):
		visible = false
		set_process(false)
		return
	if _target_sprite.texture == null:
		# Textur wird ggf. erst in _ready() eines Sub-Scripts zugewiesen — kurz warten.
		visible = false
		set_process(true)
		return

	var tex := _target_sprite.texture
	var hf := maxi(_target_sprite.hframes, 1)
	var vf := maxi(_target_sprite.vframes, 1)
	var tex_w := float(tex.get_width())
	var tex_h := float(tex.get_height())
	if tex_w <= 0.0 or tex_h <= 0.0:
		visible = false
		return

	var fw := tex_w / float(hf)
	var fh := tex_h / float(vf)
	var metrics := _get_or_scan_metrics(tex, hf, vf)

	var sx := absf(_target_sprite.scale.x)
	var sy := absf(_target_sprite.scale.y)
	if sx <= 0.0001:
		sx = 1.0
	if sy <= 0.0001:
		sy = 1.0

	var vis_w_full: float = fw * float(metrics["body_w_frac"]) * sx
	var vis_w_foot: float = fw * float(metrics["foot_w_frac"]) * sx
	var vis_h: float = fh * float(metrics["vis_h_frac"]) * sy
	var foot_frac_y: float = float(metrics["foot_frac_y"])
	var foot_cx_frac: float = float(metrics["foot_cx_frac"])

	# Breite als gewichtete Mischung aus Fussband-Breite (62%) und voller Koerperbreite (38%):
	# vermeidet ueberbreite Schatten durch abstehende Waffen/Arme, haelt aber breite Bosse stabil.
	var blended_w := lerpf(vis_w_foot, vis_w_full, 0.38) * 1.04 * _width_mult
	var min_w := maxf(22.0, vis_h * 0.36) * _width_mult
	var max_w := maxf(28.0, vis_w_full * 1.08) * _width_mult
	var target_w := clampf(blended_w, min_w, maxf(min_w, max_w))
	var target_h := clampf(target_w * 0.34, 9.0, 96.0)

	# Aufloesungsangepasstes Pixelart-Tier waehlen -> konstante ~2-3px Texeldichte ueber alle Groessen.
	var chosen_tex: Texture2D
	if target_w <= 68.0:
		chosen_tex = _TEX_SM
	elif target_w <= 140.0:
		chosen_tex = _TEX_MD
	else:
		chosen_tex = _TEX_LG
	texture = chosen_tex

	var st_w := float(chosen_tex.get_width())
	var st_h := float(chosen_tex.get_height())
	_base_scale = Vector2(target_w / maxf(st_w, 1.0), target_h / maxf(st_h, 1.0))

	# Exakte Fuss-Bodenebene in Actor-lokalen Koordinaten berechnen.
	var origin_y_offset := -fh * 0.5 if _target_sprite.centered else 0.0
	var origin_x_offset := -fw * 0.5 if _target_sprite.centered else 0.0
	var foot_y_local := _target_sprite.position.y + (_target_sprite.offset.y + origin_y_offset + foot_frac_y * fh) * sy
	var center_x_local := _target_sprite.position.x + (_target_sprite.offset.x + origin_x_offset + fw * 0.5) * sx
	_foot_cx_offset = (foot_cx_frac - 0.5) * fw * sx

	# 1..5 px leicht unter die Sohlenkante schieben, damit Schuhe AUF dem Kern stehen.
	var tuck_y := clampf(vis_h * 0.025, 1.0, 5.0)
	_base_pos = Vector2(
		roundf(center_x_local + DIRECTIONAL_OFFSET.x),
		roundf(foot_y_local - tuck_y + DIRECTIONAL_OFFSET.y + _extra_y_offset)
	)

	_last_flip_h = _target_sprite.flip_h
	_calibrated = true
	visible = true
	_apply_transform()

	# Zero-Overhead: nach Kalibrierung kein per-Frame-_process-Polling (Flip wird via sync_flip gepusht).
	set_process(false)


func sync_flip(flipped: bool) -> void:
	if flipped == _last_flip_h:
		return
	_last_flip_h = flipped
	if _calibrated and absf(_foot_cx_offset) >= 1.0:
		position = Vector2(roundf(_base_pos.x + _foot_cx_offset * (-1.0 if flipped else 1.0)), _base_pos.y)


func _process(_delta: float) -> void:
	if not is_instance_valid(_target_sprite):
		set_process(false)
		return
	if not _calibrated:
		if _target_sprite.texture != null:
			recompute_from_sprite()
		return
	set_process(false)


## Schwebende Gegner (z. B. hover_bob_sprite.gd): Schatten bleibt am Boden verankert,
## zieht sich beim Aufsteigen dezent zusammen und wird minimal heller — verkauft echte Hoehe.
func set_hover_height(bob_offset_px: float, max_amplitude: float = 14.0) -> void:
	if not _calibrated:
		return
	var amp := maxf(max_amplitude, 1.0)
	# Negativer bob_offset = Sprite steigt nach oben -> positives lift_norm (0..1)
	var next_lift := clampf(-bob_offset_px / amp, -1.0, 1.0)
	if absf(next_lift - _hover_lift_norm) < 0.01:
		return
	_hover_lift_norm = next_lift
	_apply_transform()


## Spieler-Dash-Feedback: leichte horizontale Streckung & Aufhellung (Reduced-Motion-kompatibel).
func set_dash_state(dashing: bool) -> void:
	if _is_dashing == dashing:
		return
	_is_dashing = dashing
	if _calibrated:
		_apply_transform()


func _apply_transform() -> void:
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	var cx_sign := -1.0 if _last_flip_h else 1.0
	position = Vector2(roundf(_base_pos.x + _foot_cx_offset * cx_sign), _base_pos.y)

	var sx_mult := 1.0
	var sy_mult := 1.0
	var alpha_mult := 1.0

	if not reduced:
		if absf(_hover_lift_norm) > 0.001:
			var hover_scale := 1.0 - _hover_lift_norm * 0.12
			sx_mult *= hover_scale
			sy_mult *= hover_scale
			alpha_mult *= clampf(1.0 - _hover_lift_norm * 0.16, 0.72, 1.08)
		if _is_dashing:
			sx_mult *= 1.12
			sy_mult *= 0.86
			alpha_mult *= 0.82

	scale = Vector2(_base_scale.x * sx_mult, _base_scale.y * sy_mult)
	modulate = Color(1.0, 1.0, 1.0, clampf(_base_alpha * alpha_mult, 0.0, 1.0))


## Scannt Frame 0 einer Textur genau EINMAL und cached Fuss-Boden, Koerperbreite & Fussband.
static func _get_or_scan_metrics(tex: Texture2D, hf: int, vf: int) -> Dictionary:
	var id_key := tex.resource_path if not tex.resource_path.is_empty() else str(tex.get_rid().get_id())
	var key := "%s|%d|%d" % [id_key, hf, vf]
	if _metrics_cache.has(key):
		return _metrics_cache[key]

	var fallback := {
		"foot_frac_y": 0.90,
		"body_w_frac": 0.65,
		"foot_w_frac": 0.50,
		"foot_cx_frac": 0.50,
		"vis_h_frac": 0.80,
	}
	var img := tex.get_image()
	if img == null or img.is_empty():
		_metrics_cache[key] = fallback
		return fallback

	var iw := img.get_width()
	var ih := img.get_height()
	@warning_ignore("integer_division")
	var fw := maxi(iw / maxi(hf, 1), 1)
	@warning_ignore("integer_division")
	var fh := maxi(ih / maxi(vf, 1), 1)

	# Adaptive Stride fuer grosse 512+px Frames (schneller Scan <0.1ms, pixelgenau fuer <=128px).
	var stride := 1
	if maxi(fw, fh) >= 384:
		stride = 3
	elif maxi(fw, fh) >= 192:
		stride = 2

	var min_x := fw
	var max_x := -1
	var min_y := fh
	var max_y := -1

	var y := 0
	while y < fh:
		var x := 0
		while x < fw:
			if img.get_pixel(x, y).a >= ALPHA_SCAN_THRESHOLD:
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
			x += stride
		y += stride

	if max_x < min_x or max_y < min_y:
		_metrics_cache[key] = fallback
		return fallback

	# Untere 25% des sichtbaren Koerpers = Fussband fuer realistische Kontaktbreite & Schwerpunkt.
	var vis_h := maxi(max_y - min_y + 1, 1)
	var foot_band_top := maxi(min_y, max_y - int(roundf(float(vis_h) * 0.25)))
	var f_min_x := fw
	var f_max_x := -1
	var fy := foot_band_top
	while fy <= max_y:
		var fx := min_x
		while fx <= max_x:
			if img.get_pixel(fx, fy).a >= ALPHA_SCAN_THRESHOLD:
				if fx < f_min_x: f_min_x = fx
				if fx > f_max_x: f_max_x = fx
			fx += stride
		fy += stride

	if f_max_x < f_min_x:
		f_min_x = min_x
		f_max_x = max_x

	var result := {
		"foot_frac_y": clampf(float(max_y + 1) / float(fh), 0.2, 1.0),
		"body_w_frac": clampf(float(max_x - min_x + 1) / float(fw), 0.12, 1.0),
		"foot_w_frac": clampf(float(f_max_x - f_min_x + 1) / float(fw), 0.12, 1.0),
		"foot_cx_frac": clampf((float(f_min_x + f_max_x) * 0.5) / float(fw), 0.2, 0.8),
		"vis_h_frac": clampf(float(vis_h) / float(fh), 0.15, 1.0),
	}
	_metrics_cache[key] = result
	return result


static func clear_cache() -> void:
	_metrics_cache.clear()

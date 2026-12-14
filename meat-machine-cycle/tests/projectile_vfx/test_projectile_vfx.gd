extends RefCounted
## Kinetik-VFX (Trail/Glow/Rauch) Regressionstests für projectile.gd.
## Hermetisch via Projectile._force_high_for_test (kein SettingsManager-/Rendering-Bedarf).
## Testet: HIGH-Gating, globaler Trail-Cap, Punkt-Trimming, Pool-Reset-Clear,
## KINETIC/SMOKE/Glow-Node-Aufbau, und dass gerollt-out Szenen ihre Config tragen.

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	# Sauberer Ausgangszustand des klassenweiten Cap-Zählers.
	Projectile._active_vfx_count = 0
	_test_high_gating()
	_test_kinetic_build()
	_test_global_cap()
	_test_point_trim_and_reset()
	_test_smoke_build()
	_test_glow_gating()
	_test_sparks_gating()
	_test_none_mode_noop()
	_test_toast_scene_config()
	_test_rollout_scenes_config()
	# Aufräumen.
	Projectile._force_high_for_test = 0
	Projectile._active_vfx_count = 0
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _make_proj(mode: int, additive: bool = true) -> Projectile:
	var p := Projectile.new()
	p.trail_mode = mode
	p.trail_additive = additive
	p.trail_color = Color(1, 0.5, 0.15, 1.0)
	p.trail_width = 12.0
	p.trail_lifetime = 0.2
	return p


# ── HIGH-Gating: unter HIGH wird kein Trail aktiviert ────────────────────────
func _test_high_gating() -> void:
	Projectile._active_vfx_count = 0
	var p := _make_proj(Projectile.TrailMode.KINETIC)
	Projectile._force_high_for_test = -1  # nicht-HIGH erzwingen
	p._activate_vfx()
	_ok(not p._trail_active, "Bei <HIGH darf KEIN Trail aktiv werden")
	_ok(Projectile._active_vfx_count == 0, "Bei <HIGH darf der Cap-Zähler nicht steigen (war %d)" % Projectile._active_vfx_count)
	Projectile._force_high_for_test = 1  # HIGH erzwingen
	p._activate_vfx()
	_ok(p._trail_active, "Bei HIGH muss der Trail aktiv werden")
	_ok(Projectile._active_vfx_count == 1, "Bei HIGH muss der Cap-Zähler auf 1 stehen (war %d)" % Projectile._active_vfx_count)
	p.free()
	Projectile._active_vfx_count = 0


# ── KINETIC-Aufbau: Line2D additiv, Gradient, Width-Curve ────────────────────
func _test_kinetic_build() -> void:
	Projectile._active_vfx_count = 0
	Projectile._force_high_for_test = 1
	var p := _make_proj(Projectile.TrailMode.KINETIC, true)
	p._activate_vfx()
	_ok(p._trail_line != null, "KINETIC muss eine Line2D bauen")
	if p._trail_line:
		_ok(p._trail_line.top_level, "Trail-Line2D muss top_level (Welt-Koordinaten) sein")
		_ok(p._trail_line.gradient != null, "Trail-Line2D muss einen Gradient haben")
		_ok(p._trail_line.width_curve != null, "Trail-Line2D muss eine width_curve (Taper) haben")
		_ok(is_equal_approx(p._trail_line.width, 12.0), "Trail-Breite muss aus trail_width kommen")
		var mat := p._trail_line.material as CanvasItemMaterial
		_ok(mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
			"trail_additive=true muss additiven Blend setzen")
	p.free()
	Projectile._active_vfx_count = 0


# ── Globaler Cap: nie mehr als MAX_CONCURRENT_TRAILS gleichzeitig ────────────
func _test_global_cap() -> void:
	Projectile._active_vfx_count = 0
	Projectile._force_high_for_test = 1
	var cap := Projectile.MAX_CONCURRENT_TRAILS
	var projs: Array[Projectile] = []
	for i in range(cap + 3):
		var p := _make_proj(Projectile.TrailMode.KINETIC)
		p._activate_vfx()
		projs.append(p)
	_ok(Projectile._active_vfx_count == cap,
		"Cap muss bei %d greifen (war %d)" % [cap, Projectile._active_vfx_count])
	var active_count := 0
	for p in projs:
		if p._trail_active:
			active_count += 1
	_ok(active_count == cap, "Genau %d Projektile dürfen Trail-aktiv sein (war %d)" % [cap, active_count])
	# Einen freigeben → Slot wird frei, nächster kann aktivieren.
	projs[0]._deactivate_trail()
	_ok(Projectile._active_vfx_count == cap - 1, "Nach Deaktivierung muss ein Slot frei sein")
	var late := _make_proj(Projectile.TrailMode.KINETIC)
	late._activate_vfx()
	_ok(late._trail_active, "Nach Slot-Freigabe muss ein neues Projektil aktivieren können")
	for p in projs:
		p.free()
	late.free()
	Projectile._active_vfx_count = 0


# ── Punkt-Trimming + Pool-Reset leert den Trail + Slot ───────────────────────
func _test_point_trim_and_reset() -> void:
	Projectile._active_vfx_count = 0
	Projectile._force_high_for_test = 1
	var p := _make_proj(Projectile.TrailMode.KINETIC)
	p.trail_lifetime = 0.1  # max_points = round(0.1*60) = 6
	p._activate_vfx()
	var max_pts := p._trail_max_points()
	# Viele Punkte über verschiedene Positionen anhängen.
	for i in range(max_pts + 20):
		p.global_position = Vector2(i * 10.0, 0.0)
		p._append_trail_point()
	_ok(p._trail_line.get_point_count() <= max_pts,
		"Trail muss auf max_points (%d) getrimmt sein (war %d)" % [max_pts, p._trail_line.get_point_count()])
	_ok(p._trail_line.get_point_count() > 0, "Trail muss Punkte enthalten")
	# Pool-Reuse-Reset muss Punkte leeren und Cap-Slot freigeben.
	p._reset_for_reuse()
	_ok(p._trail_line.get_point_count() == 0, "Reset muss Trail-Punkte leeren (war %d)" % p._trail_line.get_point_count())
	_ok(not p._trail_active, "Reset muss den Trail deaktivieren")
	_ok(Projectile._active_vfx_count == 0, "Reset muss den Cap-Slot freigeben (war %d)" % Projectile._active_vfx_count)
	p.free()
	Projectile._active_vfx_count = 0


# ── SMOKE-Aufbau: GPUParticles2D, ProcessMaterial, emitting ──────────────────
func _test_smoke_build() -> void:
	Projectile._active_vfx_count = 0
	Projectile._force_high_for_test = 1
	var p := _make_proj(Projectile.TrailMode.SMOKE)
	p.trail_color = Color(0.15, 0.15, 0.17, 1.0)
	p._activate_vfx()
	_ok(p._smoke != null, "SMOKE muss GPUParticles2D bauen")
	if p._smoke:
		_ok(not p._smoke.local_coords, "Rauch muss in Welt-Koordinaten (local_coords=false) emittieren")
		_ok(p._smoke.process_material is ParticleProcessMaterial, "Rauch braucht ein ParticleProcessMaterial")
		_ok(p._smoke.emitting, "Rauch muss nach Aktivierung emittieren")
	_ok(p._trail_active and Projectile._active_vfx_count == 1, "SMOKE zählt ebenfalls gegen den Cap")
	p.free()
	Projectile._active_vfx_count = 0


# ── Glow: additive Silhouetten-Outline, HIGH-gated, ungecapt ─────────────────
func _test_glow_gating() -> void:
	Projectile._active_vfx_count = 0
	var p := Projectile.new()
	p.trail_mode = Projectile.TrailMode.NONE
	p.glow_enabled = true
	p.glow_color = Color(1, 0.7, 0.35, 1)
	p.glow_outline_width = 2.0
	# Sprite-Child mit Textur (kein _ready im Test → _get_main_sprite findet Child).
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = Projectile._get_puff_texture()
	spr.scale = Vector2(0.16, 0.16)
	p.add_child(spr)
	Projectile._force_high_for_test = 1
	p._activate_vfx()
	_ok(p._glow != null, "glow_enabled muss bei HIGH eine Silhouetten-Kopie bauen")
	if p._glow:
		_ok(p._glow.visible, "Glow muss bei HIGH sichtbar sein")
		_ok(p._glow.texture == spr.texture, "Glow muss die Sprite-Textur übernehmen")
		_ok(p._glow.scale.length() > spr.scale.length(), "Glow-Kopie muss größer als das Original sein (Rand)")
		var m := p._glow.material as CanvasItemMaterial
		_ok(m != null and m.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "Glow muss additiv sein")
	_ok(Projectile._active_vfx_count == 0, "Glow darf NICHT gegen den Trail-Cap zählen (war %d)" % Projectile._active_vfx_count)
	# Auf <HIGH muss der Glow versteckt werden.
	Projectile._force_high_for_test = -1
	p._activate_vfx()
	_ok(p._glow != null and not p._glow.visible, "Bei <HIGH muss der Glow versteckt sein")
	p.free()
	Projectile._active_vfx_count = 0


# ── Funken: additive GPUParticles, HIGH-gated, ungecapt ──────────────────────
func _test_sparks_gating() -> void:
	Projectile._active_vfx_count = 0
	var p := Projectile.new()
	p.trail_mode = Projectile.TrailMode.NONE
	p.sparks_enabled = true
	p.sparks_color = Color(1, 0.75, 0.25, 1)
	Projectile._force_high_for_test = 1
	p._activate_vfx()
	_ok(p._sparks != null, "sparks_enabled muss bei HIGH GPUParticles bauen")
	if p._sparks:
		_ok(p._sparks.emitting, "Funken müssen bei HIGH emittieren")
		var m := p._sparks.material as CanvasItemMaterial
		_ok(m != null and m.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "Funken müssen additiv sein")
		_ok(not p._sparks.local_coords, "Funken müssen in Welt-Koordinaten trailen")
	_ok(Projectile._active_vfx_count == 0, "Funken dürfen NICHT gegen den Trail-Cap zählen")
	# <HIGH → aus.
	Projectile._force_high_for_test = -1
	p._activate_vfx()
	_ok(p._sparks != null and not p._sparks.emitting, "Bei <HIGH müssen die Funken aus sein")
	p.free()
	Projectile._active_vfx_count = 0


# ── NONE-Modus: keine VFX, kein Slot ─────────────────────────────────────────
func _test_none_mode_noop() -> void:
	Projectile._active_vfx_count = 0
	Projectile._force_high_for_test = 1
	var p := _make_proj(Projectile.TrailMode.NONE)
	p._activate_vfx()
	_ok(not p._trail_active, "NONE darf keinen Trail aktivieren")
	_ok(p._trail_line == null and p._smoke == null, "NONE darf keine VFX-Nodes bauen")
	_ok(Projectile._active_vfx_count == 0, "NONE darf den Cap nicht belegen")
	p.free()
	Projectile._active_vfx_count = 0


# ── Rollout-Smoke-Test: Toast-Szene trägt KINETIC + Glow ─────────────────────
func _test_toast_scene_config() -> void:
	var scene: PackedScene = load("res://scenes/weapons/toast_spreadsheet.tscn")
	_ok(scene != null, "toast_spreadsheet.tscn ladbar")
	if scene == null:
		return
	var p := scene.instantiate() as Projectile
	_ok(p != null, "Toast-Szene instanziiert ein Projectile")
	if p:
		_ok(p.trail_mode == Projectile.TrailMode.KINETIC, "Toast muss KINETIC-Trail konfiguriert haben (war %d)" % int(p.trail_mode))
		_ok(p.glow_enabled, "Toast muss glow_enabled tragen")
		_ok(p.trail_additive, "Toast-Trail muss additiv sein")
		p.free()


# ── Rollout-Sweep: alle verdrahteten Szenen laden + erwarteten trail_mode prüfen ─
## Fängt .tscn-Tippfehler/kaputte Properties (Property unbekannt → Szene lädt mit Default).
func _test_rollout_scenes_config() -> void:
	# scene_path : erwarteter trail_mode (1=KINETIC, 2=SMOKE)
	var expected := {
		"res://scenes/weapons/toast_spreadsheet.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/staplerpistole_projectile.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/ceo_lobbyist_laser.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/shuriken_projectile.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/powerpoint_projectile.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/redacted_file_projectile.tscn": Projectile.TrailMode.KINETIC,
		"res://scenes/weapons/grease_gun_projectile.tscn": Projectile.TrailMode.SMOKE,
	}
	for path in expected:
		var scene: PackedScene = load(path)
		_ok(scene != null, "%s ladbar" % String(path).get_file())
		if scene == null:
			continue
		var p := scene.instantiate() as Projectile
		_ok(p != null, "%s ist ein Projectile" % String(path).get_file())
		if p:
			_ok(int(p.trail_mode) == int(expected[path]),
				"%s: trail_mode erwartet %d, war %d" % [String(path).get_file(), int(expected[path]), int(p.trail_mode)])
			p.free()
	# Energie-Projektile (Toast/Arc-Whip/Red Laser) tragen zusätzlich Funken + Glow.
	var fx := {
		"res://scenes/weapons/toast_spreadsheet.tscn": true,
		"res://scenes/weapons/kabel_peitsche_projectile.tscn": true,
		"res://scenes/weapons/ceo_lobbyist_laser.tscn": true,
	}
	for path in fx:
		var sc: PackedScene = load(path)
		if sc == null:
			continue
		var pj := sc.instantiate() as Projectile
		if pj:
			_ok(pj.sparks_enabled, "%s muss sparks_enabled tragen" % String(path).get_file())
			_ok(pj.glow_enabled, "%s muss glow_enabled tragen" % String(path).get_file())
			pj.free()
	# Arc-Whip: Trail bewusst ENTFERNT (Funken/Glow bleiben, oben geprüft).
	var kp: PackedScene = load("res://scenes/weapons/kabel_peitsche_projectile.tscn")
	if kp:
		var kpi := kp.instantiate() as Projectile
		if kpi:
			_ok(int(kpi.trail_mode) == int(Projectile.TrailMode.NONE),
				"Arc-Whip darf KEINEN Trail mehr haben (war %d)" % int(kpi.trail_mode))
			kpi.free()

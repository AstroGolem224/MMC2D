extends RefCounted
## Regressionstests für die animierte "Schwebende Tabellenkalkulation" (Kosta-Starter).
## Testet: 4x4-Loop-Sheet-Asset (Größe + vereinheitlichter #FC00F9-Key), Sprite-Setup
## (hframes/vframes, Add-Blend), Drohne-bleibt-unten (keine Orbit-Rotation am Sprite),
## Frame-Animation inkl. Orbiter-Sync, und ROI-Hit-Partikel (Cap + Aufbau).

const SHEET_PATH := "res://assets/weapons/wpn_schwebende_tabellenkalkulation_loop_4x4.png"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_sheet_asset()
	var tree := Engine.get_main_loop() as SceneTree
	var prev_scene := tree.current_scene
	# spawn_into_scene braucht eine current_scene — Test-Container setzen.
	var container := Node2D.new()
	tree.root.add_child(container)
	tree.current_scene = container

	var owner_body := CharacterBody2D.new()
	owner_body.global_position = Vector2(100.0, 100.0)
	container.add_child(owner_body)

	var weapon: SpreadsheetWeapon = SpreadsheetWeapon.new()
	container.add_child(weapon)
	weapon._build_visuals()  # synchron statt call_deferred; doppelter Aufruf ist geguardet
	weapon.setup(owner_body, Callable())

	_test_sprite_sheet_setup(weapon)
	_test_drone_stays_down(weapon, owner_body)
	_test_anim_advance(weapon)
	_test_roi_burst(weapon, container)

	tree.current_scene = prev_scene
	container.queue_free()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_sheet_asset() -> void:
	var img := Image.load_from_file(SHEET_PATH)
	if img == null:
		_ok(false, "Sheet-Asset fehlt: %s" % SHEET_PATH)
		return
	_ok(img.get_width() == 1024 and img.get_height() == 1024,
		"Sheet muss 1024x1024 sein (4x4 @256px), ist %dx%d" % [img.get_width(), img.get_height()])
	# Hologramm-Sheet ist bewusst ALPHA-gekeyt: das Sprite rendert mit ADD-Blend
	# (CanvasItemMaterial, kein Chroma-Shader) — ein opaker #FC00F9-Hintergrund
	# wuerde additiv als Magenta-Flaeche leuchten. Die Magenta-Key-Konvention gilt
	# fuer Entity-Sheets mit Chroma-Pipeline, nicht fuer Add-Blend-Hologramme.
	var uniform := true
	for cy in 4:
		for cx in 4:
			if img.get_pixel(cx * 256, cy * 256).a > 0.001:
				uniform = false
	_ok(uniform, "Hintergrund nicht vereinheitlicht — Zell-Ecken muessen voll transparent sein (Alpha-Key fuer ADD-Blend)")


func _test_sprite_sheet_setup(weapon: SpreadsheetWeapon) -> void:
	var spr := weapon._sprite
	_ok(spr != null, "_build_visuals erzeugt kein Sprite")
	if spr == null:
		return
	_ok(spr.hframes == 4 and spr.vframes == 4, "Sprite muss 4x4-Sheet nutzen (hframes/vframes=4)")
	_ok(spr.texture != null and spr.texture.resource_path == SHEET_PATH,
		"Sprite-Texture muss das neue Loop-Sheet sein")
	var mat := spr.material as CanvasItemMaterial
	_ok(mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
		"Sprite braucht CanvasItemMaterial mit Blend Mode ADD (Hologramm-Look)")


func _test_drone_stays_down(weapon: SpreadsheetWeapon, owner_body: Node2D) -> void:
	var rotation_stays_zero := true
	for i in 8:
		weapon._update_orbiters(0.3, 1.0, 1.0)
		if not is_zero_approx(weapon._sprite.rotation):
			rotation_stays_zero = false
	_ok(rotation_stays_zero, "Sprite darf NICHT mit dem Orbitwinkel rotieren (Drohne immer unten)")
	var dist := weapon.global_position.distance_to(owner_body.global_position)
	_ok(absf(dist - SpreadsheetWeapon.BASE_ORBIT_RADIUS) < 0.5,
		"Orbit-Radius muss erhalten bleiben (ist %.1f, erwartet %.1f)" % [dist, SpreadsheetWeapon.BASE_ORBIT_RADIUS])

	# Extra-Orbiter: gleiche Regeln (Rotation 0, 4x4-Sheet).
	weapon._sync_orbiters(1)
	if weapon._extra_orbiters.size() == 1:
		weapon._update_orbiters(0.3, 1.0, 1.0)
		var orb_spr := weapon._extra_orbiters[0]["sprite"] as Sprite2D
		_ok(is_zero_approx(orb_spr.rotation), "Extra-Orbiter-Sprite darf nicht rotieren")
		_ok(orb_spr.hframes == 4 and orb_spr.vframes == 4, "Extra-Orbiter muss 4x4-Sheet nutzen")
		var omat := orb_spr.material as CanvasItemMaterial
		_ok(omat != null and omat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD,
			"Extra-Orbiter braucht Add-Blend")
	else:
		_ok(false, "_sync_orbiters(1) hat keinen Extra-Orbiter erzeugt (current_scene fehlt?)")


func _test_anim_advance(weapon: SpreadsheetWeapon) -> void:
	weapon._anim_timer = 0.0
	weapon._sprite.frame = 0
	weapon._advance_sheet_anim(1.0 / SpreadsheetWeapon._ANIM_FPS + 0.001)
	_ok(weapon._sprite.frame == 1, "Nach 1/fps Sekunden muss Frame 1 anliegen (ist %d)" % weapon._sprite.frame)
	if weapon._extra_orbiters.size() == 1:
		var orb_spr := weapon._extra_orbiters[0]["sprite"] as Sprite2D
		_ok(orb_spr.frame == weapon._sprite.frame, "Extra-Orbiter-Frame muss synchron laufen")
	# Wrap: volle Loop-Dauer weiter -> wieder gleicher Frame.
	var before := weapon._sprite.frame
	weapon._advance_sheet_anim(16.0 / SpreadsheetWeapon._ANIM_FPS)
	_ok(weapon._sprite.frame == before, "Animation muss nach 16 Frames sauber wrappen")


func _test_roi_burst(weapon: SpreadsheetWeapon, container: Node) -> void:
	SpreadsheetWeapon._active_roi_bursts = 0
	var p := weapon._spawn_roi_burst(Vector2(10.0, 10.0))
	_ok(p is GPUParticles2D, "ROI-Burst muss GPUParticles2D sein")
	if p is GPUParticles2D:
		var gp := p as GPUParticles2D
		_ok(gp.one_shot and gp.emitting, "ROI-Burst muss one_shot + emitting sein")
		_ok(gp.texture != null, "ROI-Burst braucht Pfeil-Textur")
		_ok(gp.process_material is ParticleProcessMaterial, "ROI-Burst braucht ParticleProcessMaterial")
		var add := gp.material as CanvasItemMaterial
		_ok(add != null and add.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, "ROI-Burst braucht Add-Blend")
	# Cap: bei vollem Budget kein weiterer Spawn.
	SpreadsheetWeapon._active_roi_bursts = SpreadsheetWeapon._ROI_MAX_ACTIVE
	var capped := weapon._spawn_roi_burst(Vector2.ZERO)
	_ok(capped == null, "ROI-Burst-Cap muss weitere Spawns verhindern")
	SpreadsheetWeapon._active_roi_bursts = 0

extends RefCounted
## Printer-Jam-Boss: alle Aktionen gehen vom SICHTBAREN Drucker-Zentrum aus.
## Die Sprite-Art sitzt im unteren Frame-Drittel (~101 Welt-px unter Origin,
## Alpha-BBox-vermessen). Vom Origin aus spawnten Salven in der Luft UEBER dem
## Drucker — genau im Laufweg des Spielers (Point-Blank-Treffer, "Weg blockiert").
## Zusicherungen:
## 1. _VISUAL_CENTER == (0, 101) — deckungsgleich mit Body-/Hurt-Shapes der Szene.
## 2. Projektil-Muzzle, Sog-Zentrum, Toner-Basis und Minion-Ring nutzen _VISUAL_CENTER.
## 3. Kein Spawn-Pfad nutzt mehr das nackte global_position als Ursprung.


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var boss_script: Script = load("res://scripts/enemies/printer_jam_boss.gd")
	var consts := boss_script.get_script_constant_map()
	var vc: Variant = consts.get("_VISUAL_CENTER")
	if vc is Vector2 and (vc as Vector2).is_equal_approx(Vector2(0.0, 101.0)):
		passed += 1
	else:
		failures.append("_VISUAL_CENTER fehlt oder != (0,101): %s" % str(vc))

	var src := boss_script.source_code
	var checks := {
		"Projektil-Muzzle": "proj.global_position = global_position + _VISUAL_CENTER",
		"Sog-Zentrum": "var center := global_position + _VISUAL_CENTER",
		"Toner-Basis": "pool.global_position = global_position + _VISUAL_CENTER + offset",
		"Minion-Ring": "global_position + _VISUAL_CENTER + Vector2(cos(angle), sin(angle))",
	}
	for name: String in checks:
		if checks[name] in src:
			passed += 1
		else:
			failures.append("%s nutzt _VISUAL_CENTER nicht" % name)

	# Kein nackter Origin-Spawn mehr (Regressionsschutz).
	if "proj.global_position = global_position\n" in src:
		failures.append("Projektil-Spawn am nackten Origin gefunden")
	else:
		passed += 1

	# Szene: Body-/Hurt-Kollision weiterhin auf (0, 101) — Script und Szene muessen
	# dasselbe Zentrum meinen.
	var fa := FileAccess.open("res://scenes/enemies/01_office/printer_jam_boss.tscn", FileAccess.READ)
	if fa:
		var scene_src := fa.get_as_text()
		var hits := scene_src.count("position = Vector2(0, 101)")
		if hits >= 2:
			passed += 1
		else:
			failures.append("Szene: erwartet >=2 Kollisions-Shapes auf (0,101), gefunden %d" % hits)
	else:
		failures.append("printer_jam_boss.tscn nicht lesbar")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

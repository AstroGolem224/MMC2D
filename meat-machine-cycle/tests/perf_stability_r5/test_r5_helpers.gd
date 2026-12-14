extends RefCounted
## R5-Delta-Audit Regressionstests (statisch / Source-Contains).
## Kein Laufzeit-Autoload, kein gebauter SceneTree noetig.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_spam_bot_paper_shower_cap()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── R5-VFX-02: SpamBot Papier-Schauer — Cap + Material-Cache + SceneHelper ───
## Muss: globalen Aktiv-Zaehler + Cap-Konstante haben, das ParticleProcessMaterial
## NICHT mehr pro Tod neu instanzieren (static Cache), und ueber
## SceneHelper.spawn_into_scene statt rohem current_scene.add_child spawnen.
func _test_spam_bot_paper_shower_cap() -> void:
	var path := "res://scripts/enemies/spam_bot.gd"
	var f := FileAccess.open(path, FileAccess.READ)
	_ok(f != null, "spam_bot.gd nicht lesbar")
	if f == null:
		return
	var src := f.get_as_text()
	f.close()

	_ok(src.contains("_active_paper_showers"),
		"spam_bot.gd muss einen Aktiv-Zaehler _active_paper_showers fuehren")
	_ok(src.contains("_MAX_ACTIVE_PAPER_SHOWERS"),
		"spam_bot.gd muss eine Cap-Konstante _MAX_ACTIVE_PAPER_SHOWERS definieren")
	_ok(src.contains("_get_paper_shower_material"),
		"spam_bot.gd muss das ParticleProcessMaterial ueber eine gecachte Factory beziehen")
	_ok(src.contains("static var _paper_shower_mat"),
		"ParticleProcessMaterial muss als static Cache gehalten werden (nicht pro Tod neu)")
	_ok(src.contains("SceneHelper.spawn_into_scene"),
		"spam_bot.gd muss ueber SceneHelper.spawn_into_scene spawnen (Szenenwechsel-Race-Schutz)")
	_ok(not src.contains("get_tree().current_scene.add_child(particles)"),
		"rohes current_scene.add_child(particles) darf nicht mehr vorkommen")

	# Verhaltensmuster statt fragiles Literal: Cap-Check MUSS vor dem Bau des
	# GPUParticles2D-Nodes greifen (fruehes return bei Cap-Erreichen).
	var cap_idx := src.find("_MAX_ACTIVE_PAPER_SHOWERS")
	var new_idx := src.find("GPUParticles2D.new()")
	_ok(cap_idx != -1 and new_idx != -1 and cap_idx < new_idx,
		"Cap-Pruefung muss vor der GPUParticles2D-Instanziierung stehen")

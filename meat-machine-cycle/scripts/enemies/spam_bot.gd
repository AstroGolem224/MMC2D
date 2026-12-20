class_name SpamBot
extends EnemyBase

# R5-VFX-02: globaler Cap gegen gleichzeitige Papier-Schauer bei Wellen-Wipes
# (analog spreadsheet_weapon._spawn_roi_burst / _ROI_MAX_ACTIVE).
const _MAX_ACTIVE_PAPER_SHOWERS := 5

static var _active_paper_showers: int = 0
static var _paper_shower_mat: ParticleProcessMaterial


func _on_died() -> void:
	_spawn_paper_shower()
	super._on_died()


static func _on_paper_shower_exiting() -> void:
	_active_paper_showers = maxi(_active_paper_showers - 1, 0)


func _spawn_paper_shower() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if _active_paper_showers >= _MAX_ACTIVE_PAPER_SHOWERS:
		return
	var particles := GPUParticles2D.new()
	particles.amount = 80
	particles.lifetime = 1.4
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.global_position = global_position
	particles.process_material = _get_paper_shower_material()
	# R5-VFX-02 (vormals R3-STAB-01): Szenenwechsel-sicher.
	if not SceneHelper.spawn_into_scene(get_tree(), particles):
		return
	_active_paper_showers += 1
	# tree_exiting feuert sowohl bei queue_free() als auch bei Szenen-Teardown —
	# verhindert Zaehler-Vergiftung bei Biom-Wechseln waehrend aktiver Partikel.
	particles.tree_exiting.connect(_on_paper_shower_exiting, CONNECT_ONE_SHOT)
	particles.emitting = true
	var tw := particles.create_tween()
	tw.tween_interval(2.5)
	tw.tween_callback(particles.queue_free)


## Einmalig gebautes, geteiltes ParticleProcessMaterial statt Neuanlage pro Tod.
static func _get_paper_shower_material() -> ParticleProcessMaterial:
	if _paper_shower_mat:
		return _paper_shower_mat
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 180.0
	mat.initial_velocity_min = 60.0
	mat.initial_velocity_max = 180.0
	mat.gravity = Vector3(0.0, 80.0, 0.0)
	mat.color = Color.WHITE
	_paper_shower_mat = mat
	return _paper_shower_mat

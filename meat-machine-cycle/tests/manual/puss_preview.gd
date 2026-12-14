extends Node
## Manueller PUSS-Preview-Harness: seedet RunManager mit Fake-Biom-Drops
## (8 Stück → Pagination sichtbar), Scrap, Kills und 2 Waffen, und wechselt
## dann in den Shop. Start:
##   godot --path . res://tests/manual/puss_preview.tscn

const DROP_COUNT: int = 8
const SEED_SCRAP: int = 300
const SEED_KILLS: int = 312
const SEED_TIME_S: float = 754.0  # → ZEIT 12:34

func _ready() -> void:
	if not RunManager:
		push_error("puss_preview: RunManager-Autoload fehlt")
		return

	var pool: Array[UpgradeData] = UpgradeRegistry.build_standard_pool()
	RunManager.biome_drops.clear()
	for i in mini(DROP_COUNT, pool.size()):
		RunManager.biome_drops.append(pool[i])
		if not RunManager.applied_upgrade_ids.has(pool[i].upgrade_id):
			RunManager.applied_upgrade_ids.append(pool[i].upgrade_id)

	RunManager.scrap = SEED_SCRAP
	RunManager.kills_this_run = SEED_KILLS
	RunManager.run_start_time = (float(Time.get_ticks_msec()) / 1000.0) - SEED_TIME_S
	RunManager.saved_weapon_ids = ["aktenkoffer", "automatische_heftmaschine"]

	get_tree().change_scene_to_file.call_deferred("res://scenes/ui/post_biome_selection.tscn")

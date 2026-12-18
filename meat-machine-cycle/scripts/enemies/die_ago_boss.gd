## die_ago_boss.gd
## AGO (Allgemeine Gesellschafterversammlung) Boss Coordinator.
## 4 Aktionaere (1500 HP each). Spawns sub-bosses every 60s.
## Tischprojektion every 15s (delegated to each Aktionaer).
## Spawn timer extends to 75s when < 4 aktionaere alive.
## AO (Ausserordentliche HV): last 2 aktionaere → spawn every 30s.
## GOLDENE AKTIE: Stirbt ein Aktionaer, erben die VERBLEIBENDEN seine Anteile —
## ihre HP verdoppeln sich, ausgeteilter Schaden steigt um x1.5 (gilt auch fuer
## die von ihnen gespawnten Sub-Bosse).
class_name DieAgoBoss
extends Node2D

const SUBBOSS_INTERVAL_FULL: float = 60.0
const SUBBOSS_INTERVAL_REDUCED: float = 75.0
const SUBBOSS_INTERVAL_AO: float = 30.0
const GOLDENE_AKTIE_HP_MULT: float = 2.0
const GOLDENE_AKTIE_DMG_MULT: float = 1.5

## Sub-boss pool — gym-only Elites, eine wird pro Spawn-Cycle zufällig gepickt.
## Cross-Biome-Bosse (Chefkoch, MergerMegalith, ReorgCommittee, CWO) wurden entfernt —
## passten thematisch nicht und brachten Kantine-/CEO-/FleshTek-Mechaniken ins Gym.
## LOAD-403: PackedScenes preloaden statt zur Spawn-Zeit per load() — vermeidet HDD-Hitch
## mitten im Kampf (Spawn alle 30–60s). Pfade sind statische Literale → preload() zulässig.
const SUBBOSS_POOL: Array[PackedScene] = [
	preload("res://scenes/enemies/08_gym/gym_kpi_monster.tscn"),
	preload("res://scenes/enemies/08_gym/gym_personal_trainer.tscn"),
	preload("res://scenes/enemies/08_gym/gym_betriebspruefer.tscn"),
]

@onready var _aktionaere: Array[GymAktionaer] = [
	$Aktionaer1 as GymAktionaer,
	$Aktionaer2 as GymAktionaer,
	$Aktionaer3 as GymAktionaer,
	$Aktionaer4 as GymAktionaer,
]
@onready var _tisch_sprite: Sprite2D = $Tisch

const TISCH_FRAME_INTERVAL: float = 0.15
var _tisch_anim_timer: float = 0.0

var _alive_count: int = 4
var _spawn_timer: float = 0.0
var _spawn_interval: float = SUBBOSS_INTERVAL_FULL
var _ao_active: bool = false
## Akkumulierter Erbschafts-Multiplikator der Goldenen Aktie (x1.5 pro Tod) —
## skaliert auch den Schaden der gespawnten Sub-Bosse.
var _inherit_dmg_mult: float = 1.0


func _ready() -> void:
	var start_max_hp: float = 0.0
	for aktionaer in _aktionaere:
		aktionaer.aktionaer_died.connect(_on_aktionaer_died)
		## Aggregierte Boss-HP-Bar über alle 4 Aktionaere (Muster: Mainframe-Cluster,
		## server_room_main._on_triplex_hp_changed).
		if aktionaer.health_component:
			start_max_hp += aktionaer.health_component.max_hp
			aktionaer.health_component.health_changed.connect(_on_aktionaer_hp_changed)
	add_to_group("boss")
	if _tisch_sprite:
		PixelShadow.attach_to_actor(self, _tisch_sprite)
	if EventBus and start_max_hp > 0.0:
		EventBus.boss_spawned.emit(self, start_max_hp, "DIE AGO")


func _on_aktionaer_hp_changed(_old: float, _new: float, _max: float) -> void:
	if not EventBus:
		return
	var alive_hp: float = 0.0
	var total_max_hp: float = 0.0
	for aktionaer in _aktionaere:
		if not is_instance_valid(aktionaer):
			continue
		var hc := aktionaer.health_component
		if hc:
			alive_hp += hc.current_hp
			total_max_hp += hc.max_hp
	EventBus.boss_hp_changed.emit(alive_hp, total_max_hp)


func _process(delta: float) -> void:
	_tick_tisch_anim(delta)
	if CoopManager._active and not CoopManager.is_host():
		return
	_spawn_timer += delta
	if _spawn_timer >= _spawn_interval:
		_spawn_timer = 0.0
		_spawn_subboss()


func _tick_tisch_anim(delta: float) -> void:
	if not is_instance_valid(_tisch_sprite):
		return
	_tisch_anim_timer += delta
	if _tisch_anim_timer >= TISCH_FRAME_INTERVAL:
		_tisch_anim_timer -= TISCH_FRAME_INTERVAL
		_tisch_sprite.frame = (_tisch_sprite.frame + 1) % (_tisch_sprite.hframes * _tisch_sprite.vframes)


func _on_aktionaer_died() -> void:
	_alive_count -= 1
	_update_spawn_interval()
	_inherit_goldene_aktie()
	## Check Aussserordentliche HV (last 2 alive)
	if _alive_count == 2 and not _ao_active:
		_ao_active = true
		_spawn_interval = SUBBOSS_INTERVAL_AO
		_spawn_timer = 0.0
		_spawn_subboss()  ## Immediate spawn on AO activation

	if _alive_count <= 0:
		_on_all_dead()


## Goldene Aktie: verbleibende Aktionaere erben die Anteile des Verstorbenen —
## HP (max + current) verdoppeln sich, ausgeteilter Schaden steigt um x1.5.
func _inherit_goldene_aktie() -> void:
	if _alive_count <= 0:
		return
	_inherit_dmg_mult *= GOLDENE_AKTIE_DMG_MULT
	for aktionaer in _aktionaere:
		if not is_instance_valid(aktionaer):
			continue
		var hc := aktionaer.health_component
		if not hc or hc.current_hp <= 0.0:
			continue
		var old_hp := hc.current_hp
		var new_max := hc.max_hp * GOLDENE_AKTIE_HP_MULT
		hc.set_max_hp(new_max, false)
		hc.current_hp = minf(hc.max_hp, old_hp * GOLDENE_AKTIE_HP_MULT)
		hc.health_changed.emit(old_hp, hc.current_hp, hc.max_hp)
		aktionaer.outgoing_damage_multiplier *= GOLDENE_AKTIE_DMG_MULT


func _update_spawn_interval() -> void:
	if _ao_active:
		return
	if _alive_count < 4:
		_spawn_interval = SUBBOSS_INTERVAL_REDUCED
	else:
		_spawn_interval = SUBBOSS_INTERVAL_FULL


func _spawn_subboss() -> void:
	if SUBBOSS_POOL.is_empty():
		return
	var packed: PackedScene = SUBBOSS_POOL[randi() % SUBBOSS_POOL.size()]
	if not packed:
		return
	var sub: Node = packed.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), sub):
		return
	## Sub-Bosse teilen den geerbten Schadens-Multiplikator der Goldenen Aktie.
	## Nach spawn_into_scene (Property erst nach _ready stabil setzbar).
	if _inherit_dmg_mult > 1.0 and sub.get("outgoing_damage_multiplier") != null:
		sub.outgoing_damage_multiplier *= _inherit_dmg_mult
	## Spawn near table center
	var offset := Vector2(randf_range(-200.0, 200.0), randf_range(-200.0, 200.0))
	sub.global_position = global_position + offset


func _on_all_dead() -> void:
	EventBus.boss_died.emit()
	queue_free()

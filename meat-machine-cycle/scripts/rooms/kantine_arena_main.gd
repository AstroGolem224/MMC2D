## kantine_arena_main.gd
## Die Kantine -- Biom 04 Arena.
## 5 Minuten Wave-Run. Kuratiertes Roster: 9 Trash + 3 Elite + 2 Boss.
## Trash (9): meat_grinder/butcher/dish_washer (Melee), slicer_drone/pest_bot (Ranged),
##            spoon_striker (Tank), microwave_mimic (Suicide), bewertungs_bot/tablett_traeger (Named).
## Elite (3): chef_automaton (Tank), kantine_koch (Ranged), reinigungskraft (Melee) -- selten, ab 90s.
## Boss bei 240s: Suppentopf-Ungetuem / Der Chefkoch (Kessel als zweites Ziel, Tagesmenue-Mechanik).
extends WaveArenaMain

const WAVE_DURATION: float = 300.0
const BOSS_SPAWN_TIME: float = 240.0

## Trash-Pool (9) -- archetyp-divers, bildet das Gros jeder Welle.
const TRASH_TYPES: Array[String] = [
	"kt_meat_grinder", "kt_butcher", "kt_dish_washer",       ## Melee Chaser
	"kt_slicer_drone", "kt_pest_bot",                        ## Projektil
	"kt_spoon_striker",                                      ## Tank
	"kt_microwave_mimic",                                    ## Suicide
	"kantine_bewertungs_bot", "kantine_tablett_traeger",     ## Named
]
## Elite-Pool (3) -- selten, ab 90s, je ein Archetyp.
const ELITE_TYPES: Array[String] = [
	"kt_chef_automaton",        ## Tank-Elite
	"kantine_koch",             ## Ranged-Elite
	"kantine_reinigungskraft",  ## Melee-Elite
]
const ELITE_CHANCE: float = 0.15
const ELITE_UNLOCK_TIME: float = 90.0

const ENEMY_SCENES: Dictionary = {
	## Trash
	"kt_meat_grinder":          preload("res://scenes/enemies/04_cafeteria/kt_meat_grinder.tscn"),
	"kt_butcher":               preload("res://scenes/enemies/04_cafeteria/kt_butcher.tscn"),
	"kt_dish_washer":           preload("res://scenes/enemies/04_cafeteria/kt_dish_washer.tscn"),
	"kt_slicer_drone":          preload("res://scenes/enemies/04_cafeteria/kt_slicer_drone.tscn"),
	"kt_pest_bot":              preload("res://scenes/enemies/04_cafeteria/kt_pest_bot.tscn"),
	"kt_spoon_striker":         preload("res://scenes/enemies/04_cafeteria/kt_spoon_striker.tscn"),
	"kt_microwave_mimic":       preload("res://scenes/enemies/04_cafeteria/kt_microwave_mimic.tscn"),
	"kantine_bewertungs_bot":   preload("res://scenes/enemies/04_cafeteria/kantine_bewertungs_bot.tscn"),
	"kantine_tablett_traeger":  preload("res://scenes/enemies/04_cafeteria/kantine_tablett_traeger.tscn"),
	## Elite
	"kt_chef_automaton":        preload("res://scenes/enemies/04_cafeteria/kt_chef_automaton.tscn"),
	"kantine_koch":             preload("res://scenes/enemies/04_cafeteria/kantine_koch.tscn"),
	"kantine_reinigungskraft":  preload("res://scenes/enemies/04_cafeteria/kantine_reinigungskraft.tscn"),
	## Boss (Phase 2 Koop): MUSS im Dict sein, damit _coop_spawn_boss via _get_enemy_scenes() aufloest.
	## _spawn_enemy iteriert NICHT ueber keys() → kein Trash-Leak.
	"kantine_suppentopf_boss":  preload("res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn"),
}
const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 600.0
const MAX_ENEMIES: int = 75


func _get_max_enemies() -> int:
	return MAX_ENEMIES

var _kantine_floor: KantineFloor = null
var _boss_spawned: bool = false


func _ready() -> void:
	_apply_biome_data(&"kantine")
	super._ready()


## -- WaveArenaMain overrides --

## Kantine-Korridor: um 10 Tiles (640px) breiter als Standard (je 5 oben/unten).
func _get_wall_top_y() -> float:
	return -420.0

func _get_wall_bottom_y() -> float:
	return 713.0

func _get_wave_duration() -> float:
	return WAVE_DURATION

func _get_spawn_interval_start() -> float:
	return 1.8

func _get_spawn_interval_min() -> float:
	return 0.5

func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _create_floor() -> Node2D:
	_kantine_floor = KantineFloor.new()
	return _kantine_floor


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig
	deco.asset_paths = [
		"res://assets/biomes/04_cafeteria/decorations/kantine_assets_01_obj_03.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_vending_machine.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_toxic_microwave.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_biohazard_sign.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_broken_oven.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_food_tray.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_plate_stack.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_holo_menu_table.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_soft_serve_machine.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_corp_nutrition_stand.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_meat_grinder.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_nutri_waste_barrel.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_cash_register.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_healthy_choices_sign.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_acid_barrel.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_meatcorp_sign.png",
		"res://assets/biomes/04_cafeteria/decorations/decoration_cafeteria_tray_stack.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/04_cafeteria/destructibles/decoration_cafeteria_toxic_cauldron.png",
		"res://assets/biomes/04_cafeteria/destructibles/decoration_cafeteria_drink_vending_machine.png",
	]
	deco.water_dispenser_files = PackedStringArray(["decoration_cafeteria_toxic_cauldron"])
	deco.snack_machine_files   = PackedStringArray(["decoration_cafeteria_drink_vending_machine"])
	## Absolute world sizes (longest axis in px): 1px ≈ 1.4 cm in this biome scale.
	## XL (~170cm): vending machines, soft-serve. L (~130cm): ovens, meat grinder, tables/stands.
	## M (~80cm): barrels, microwave, cash register. S (~50cm): trays, plates, signs.
	deco.world_size_overrides = {
		"decoration_cafeteria_vending_machine":       120,
		"decoration_cafeteria_soft_serve_machine":    115,
		"decoration_cafeteria_broken_oven":            95,
		"decoration_cafeteria_holo_menu_table":        90,
		"decoration_cafeteria_meat_grinder":           88,
		"decoration_cafeteria_corp_nutrition_stand":   85,
		"kantine_assets_01_obj_03":                    65,
		"decoration_cafeteria_toxic_microwave":        58,
		"decoration_cafeteria_nutri_waste_barrel":     55,
		"decoration_cafeteria_acid_barrel":            55,
		"decoration_cafeteria_cash_register":          50,
		"decoration_cafeteria_meatcorp_sign":          38,
		"decoration_cafeteria_tray_stack":             36,
		"decoration_cafeteria_food_tray":              35,
		"decoration_cafeteria_plate_stack":            32,
		"decoration_cafeteria_healthy_choices_sign":   30,
		"decoration_cafeteria_biohazard_sign":         28,
		## Destructibles
		"decoration_cafeteria_toxic_cauldron":         80,
		"decoration_cafeteria_drink_vending_machine": 110,
	}
	## Frequency: rare statement pieces (1) → common clutter (5).
	deco.spawn_weight_overrides = {
		"decoration_cafeteria_vending_machine":      1,
		"decoration_cafeteria_soft_serve_machine":   1,
		"decoration_cafeteria_broken_oven":          2,
		"decoration_cafeteria_holo_menu_table":      2,
		"decoration_cafeteria_meat_grinder":         2,
		"decoration_cafeteria_corp_nutrition_stand": 2,
		"kantine_assets_01_obj_03":                  3,
		"decoration_cafeteria_toxic_microwave":      3,
		"decoration_cafeteria_nutri_waste_barrel":   3,
		"decoration_cafeteria_acid_barrel":          3,
		"decoration_cafeteria_cash_register":        3,
		"decoration_cafeteria_meatcorp_sign":        4,
		"decoration_cafeteria_tray_stack":           5,
		"decoration_cafeteria_food_tray":            5,
		"decoration_cafeteria_plate_stack":          5,
		"decoration_cafeteria_healthy_choices_sign": 5,
		"decoration_cafeteria_biohazard_sign":       5,
	}
	deco.target_world_size   = 55.0
	deco.spawn_radius        = 1400.0
	deco.tile_size           = 200.0
	deco.decoration_density  = 1.0
	return deco


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_5_NAME"),
		Loc.t("BIOME_5_SUBTITLE"),
		Color(0.65, 0.88, 0.25)
	)
	_register_table_exclusions()


func _connect_boss_died() -> void:
	if EventBus == null:
		return
	if EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	EventBus.boss_died.connect(_on_boss_died, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if EventBus and EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	super._exit_tree()


func _register_table_exclusions() -> void:
	if not _kantine_floor:
		return
	var deco := room.get_node_or_null("RoomDecorator") as ArenaRoomDecorator
	if not deco:
		return
	var half: float = _kantine_floor._draw_size * _kantine_floor._TABLE_VISUAL_SCALE * 0.5 + 8.0
	for row_int: int in [_kantine_floor._top_row, _kantine_floor._upper_mid_row,
			_kantine_floor._mid_row, _kantine_floor._lower_mid_row, _kantine_floor._bot_row]:
		var row_y: float = row_int * _kantine_floor._draw_size + _kantine_floor._draw_size * 0.5
		deco.excluded_y_bands.append(Vector2(row_y - half, row_y + half))


func _get_next_boss_time() -> float:
	return BOSS_SPAWN_TIME if not _boss_spawned else -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if is_instance_valid(_kantine_floor) and _wave_timer > 0.0:
		_kantine_floor.set_contamination(_wave_timer / WAVE_DURATION)
	if not _wave_active:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer
	# einen eigenen Boss. Clients erhalten den Boss via _rpc_spawn_boss. Die Kontaminations-
	# Bodeneffekt-Zeile oben bleibt all-Peer (rein visuell, lokal).
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if not _boss_spawned and _wave_timer >= BOSS_SPAWN_TIME:
		_spawn_boss()


func _spawn_boss() -> void:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten
	# unveraendert. Laeuft nur host-seitig (Boss-Gate in _process).
	if CoopManager.is_coop():
		_spawn_boss_coop()
		return
	if not BOSS_SCENE or not is_instance_valid(room):
		return
	var spawn_pos := _coop_boss_position()
	var boss: Node = BOSS_SCENE.instantiate()
	if not boss:
		return
	_boss_spawned = true
	MusicManager.play_boss()
	_connect_boss_died()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_show_boss_label(Loc.t("BOSS_BANNER_KANTINE") if Loc else "SUPPENTOPF-UNGETÜM — TAGESMENÜ")


## Phase 2: Koop-Variante von _spawn_boss. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Clients bauen ihn via
## _rpc_spawn_boss. Kantine kennt keinen Scale/HP-Mult → 1.0/1.0. Der Victory-Trigger
## laeuft host-autoritativ ueber EventBus.boss_died → _on_boss_died → _wave_timer-Bump →
## inherited _on_wave_complete (bereits host-gegatet in WaveArenaMain). Wir bumpen denselben
## Boss-Spawn-State (Counter/Musik/Label) wie SP.
func _spawn_boss_coop() -> void:
	var boss := _coop_spawn_boss("kantine_suppentopf_boss", _coop_boss_position(), 1.0, 1.0)
	if not boss:
		return
	_boss_spawned = true
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_KANTINE") if Loc else "SUPPENTOPF-UNGETÜM — TAGESMENÜ")


## Boss-Spawn-Position wie SP (bevorzugt ueber dem Spieler, auf Wrap-Maps garantiert begehbar).
func _coop_boss_position() -> Vector2:
	if _wrap_map_data != null:
		return _get_boss_spawn_position(Vector2(0.0, -320.0), 52.0)
	var anchor := _get_living_anchor_player()
	if not is_instance_valid(anchor):
		return Vector2.ZERO
	var bpos := anchor.global_position + Vector2(0.0, -320.0)
	return Vector2(bpos.x, _clamp_spawn_y(bpos.y))


func _on_boss_died() -> void:
	if _transitioning or not _boss_spawned or not is_inside_tree():
		return
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_coop_sync_boss_music(false)
	_wave_timer = maxf(_wave_timer, WAVE_DURATION - 3.0)


func _show_boss_label(text: String) -> void:
	_coop_broadcast_boss_banner(text)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Color(0.65, 0.88, 0.25))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchors_preset = Control.PRESET_CENTER_TOP
	label.position = Vector2(-300.0, 50.0)
	label.custom_minimum_size = Vector2(600.0, 0.0)
	if hud_layer:
		hud_layer.add_child(label)
	else:
		add_child(label)
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	label.scale = Vector2.ONE if reduced_motion else Vector2(0.5, 0.5)
	var tween := label.create_tween()
	if not reduced_motion:
		tween.tween_property(label, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func _clamp_spawn_y(y: float) -> float:
	if _wrap_map_data != null:
		return clampf(y, 96.0, _wrap_map_data.height - 96.0)
	if not _kantine_floor:
		return y
	var safe_min := (_kantine_floor._top_row + 1) * _kantine_floor._draw_size + 8.0
	var safe_max := (_kantine_floor._bot_row - 1) * _kantine_floor._draw_size - 8.0
	return clampf(y, safe_min, safe_max)


func _get_wrap_map_id() -> String:
	return "04_kantine"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	var pos := player.global_position + Vector2(cos(angle), sin(angle)) * dist
	pos.y = _clamp_spawn_y(pos.y)
	return pos


func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return
	## Trash bildet das Gros; ab 90s mit ELITE_CHANCE ein Elite statt Trash.
	var type_name: String
	if _wave_timer > ELITE_UNLOCK_TIME and randf() < ELITE_CHANCE:
		type_name = ELITE_TYPES[randi() % ELITE_TYPES.size()]
	else:
		type_name = TRASH_TYPES[randi() % TRASH_TYPES.size()]
	# Phase 2: Koop — Host repliziert Trash via Basis-Helfer; Clients erreichen das nie
	# (Spawn-Gate in WaveArenaMain._process). SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene or not is_instance_valid(room):
		return
	var enemy: Node = scene.instantiate()
	## HP-Skalierung passiert zentral in EnemyBase._ready()
	## (enemy_data.max_health * enemy_hp_multiplier). Frueher stand hier ein
	## zweiter "hc.max_hp *= enemy_hp_multiplier"-Block — der war TOTER CODE
	## (lief vor add_child, wurde von set_max_hp ueberschrieben) und ein Footgun.
	## Position VOR add_child setzen — _ready() der Gegner sieht so bereits die echte
	## Spawn-Position (Reinigungskraft baut dort ihre Patrol-Waypoints).
	enemy.global_position = _get_spawn_position()
	room.add_child(enemy)

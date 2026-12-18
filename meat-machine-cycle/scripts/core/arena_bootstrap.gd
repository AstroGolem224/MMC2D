## ArenaBootstrap — Gemeinsame Bootstrap-Logik für alle Arena-Typen.
## Verhindert Bootstrap-Drift zwischen main.gd, arena_main.gd und WaveArenaMain.
## Problem: Alle drei duplizierten UpgradeManager/XPManager-Setup, Magnet, Kamera,
##          Meta-Bonus-Anwendung und Player-State-Restore → führte zu Biom-Direktstart-Bugs.
## Fix: Alle shared Setup-Methoden sind static, kein new() nötig.
##      Aufruf: ArenaBootstrap.setup_upgrade_manager(self, player)
class_name ArenaBootstrap

## Vollständige Waffendaten-Liste — Single Source of Truth für alle Arena-Typen.
static var ALL_WEAPON_DATA: Array = [
	preload("res://resources/weapons/staubsauger_data.tres"),
	preload("res://resources/weapons/toaster_arm_data.tres"),
	preload("res://resources/weapons/mikrowelle_data.tres"),
	preload("res://resources/weapons/biohazard_spitter_data.tres"),
	preload("res://resources/weapons/spreadsheet_data.tres"),
	preload("res://resources/weapons/meeting_protokoll_data.tres"),
	preload("res://resources/weapons/dauer_praesentation_data.tres"),
	preload("res://resources/weapons/buro_tacker_data.tres"),
	preload("res://resources/weapons/kabel_peitsche_data.tres"),
	preload("res://resources/weapons/powerpoint_data.tres"),
	preload("res://resources/weapons/aktenkoffer_data.tres"),
	preload("res://resources/weapons/locher_data.tres"),
	preload("res://resources/weapons/redacted_file_data.tres"),
	preload("res://resources/weapons/wischmopp_data.tres"),
	preload("res://resources/weapons/ping_data.tres"),
	preload("res://resources/weapons/kettensaege_data.tres"),
	preload("res://resources/weapons/schluesselband_data.tres"),
	preload("res://resources/weapons/megaphon_data.tres"),
	preload("res://resources/weapons/taschenmesser_data.tres"),
	preload("res://resources/weapons/pager_bombe_data.tres"),
	preload("res://resources/weapons/co2_feuerloescher_data.tres"),
	preload("res://resources/weapons/kaffeekanne_data.tres"),
	preload("res://resources/weapons/staplerpistole_data.tres"),
	preload("res://resources/weapons/locher_shotgun_data.tres"),
	preload("res://resources/weapons/usb_granate_data.tres"),
	preload("res://resources/weapons/gas9_data.tres"),
	preload("res://resources/weapons/papier_shuriken_data.tres"),
	preload("res://resources/weapons/fallakte_data.tres"),
	preload("res://resources/weapons/grease_gun_data.tres"),
	preload("res://resources/weapons/mainframe_stab_data.tres"),
	preload("res://resources/weapons/ausbildungsleiter_data.tres"),
	preload("res://resources/weapons/automatische_heftmaschine_data.tres"),
]

## Vollständige Charakterdaten-Liste — Single Source of Truth für alle UI-Controller.
static var ALL_CHARACTER_DATA: Array[CharacterData] = [
	preload("res://resources/characters/klaus_data.tres"),
	preload("res://resources/characters/roxy_data.tres"),
	preload("res://resources/characters/unit_404_data.tres"),
	preload("res://resources/characters/dr_fleisch_data.tres"),
	preload("res://resources/characters/ingrid_data.tres"),
	preload("res://resources/characters/kosta_data.tres"),
	preload("res://resources/characters/sabine_data.tres"),
	preload("res://resources/characters/carmen_data.tres"),
	preload("res://resources/characters/jurgen_data.tres"),
	preload("res://resources/characters/null_data.tres"),
	preload("res://resources/characters/maxim_data.tres"),
	preload("res://resources/characters/robert_data.tres"),
	preload("res://resources/characters/albune_data.tres"),
]


## Erstellt UpgradeManager, fügt ihn als Child hinzu und initialisiert ihn mit Player-Stats.
static func setup_upgrade_manager(arena: Node, player: CharacterBody2D) -> UpgradeManager:
	var um := UpgradeManager.new()
	arena.add_child(um)
	um.set_biome_depth(current_biome_depth())
	if player is CharacterController:
		var char_data: CharacterData = GameManager.selected_character if GameManager else null
		um.setup((player as CharacterController).stats, player, char_data)
	return um


## PT-04: Biom-Tiefe (0 = Startbiom) fuer den Rarity-Shift der Upgrade-Angebote.
## Im Koop ist der lokale RunManager der Clients nicht repliziert — dort den
## host-gebroadcasteten run_state lesen, damit alle Peers dieselbe Verteilung sehen.
static func current_biome_depth() -> int:
	if CoopManager and CoopManager.is_coop():
		return int(CoopManager.run_state_value("arena_index", 0))
	return RunManager.arena_index if RunManager else 0


## Erstellt XPManager und fügt ihn als Child hinzu.
static func setup_xp_manager(arena: Node) -> XPManager:
	var xm := XPManager.new()
	arena.add_child(xm)
	return xm


## Fügt MagnetArea zum Player hinzu (Radius 100).
static func setup_magnet(player: CharacterBody2D) -> void:
	if not is_instance_valid(player):
		return
	var magnet := MagnetArea.new()
	magnet.magnet_radius = 100.0
	player.add_child(magnet)


## Setzt Camera2D-Limits und registriert sie im ScreenShakeSystem.
static func setup_camera(player: CharacterBody2D, top: int, bottom: int, left: int, right: int) -> void:
	if not is_instance_valid(player):
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if not cam:
		return
	cam.limit_top = top
	cam.limit_bottom = bottom
	cam.limit_left = left
	cam.limit_right = right
	ScreenShakeSystem.register_camera(cam)


## Tauscht den Player-Node aus wenn char_data eine andere Scene vorgibt, initialisiert Stats.
## Gibt den (ggf. neuen) Player-Node zurück — Caller muss den Rückgabewert zuweisen.
static func apply_character_data(room: Node2D, player: CharacterBody2D, char_data: CharacterData) -> CharacterBody2D:
	if not is_instance_valid(room):
		return player
	var scene_path: String = char_data.scene_path if char_data and char_data.scene_path else "res://scenes/characters/player.tscn"
	if scene_path != "res://scenes/characters/player.tscn":
		if not ResourceLoader.exists(scene_path):
			push_error("ArenaBootstrap: character scene missing: %s" % scene_path)
			return player
		var new_scene := load(scene_path) as PackedScene
		if not new_scene:
			push_error("ArenaBootstrap: failed to load character scene: %s" % scene_path)
			return player
		var new_player := new_scene.instantiate() as CharacterBody2D
		if not new_player:
			push_error("ArenaBootstrap: character scene root is not CharacterBody2D: %s" % scene_path)
			return player
		var old := room.get_node_or_null("Player")
		if is_instance_valid(old):
			room.remove_child(old)
			old.queue_free()
		new_player.name = "Player"
		room.add_child(new_player)
		player = new_player
	else:
		var existing := room.get_node_or_null("Player") as CharacterBody2D
		if is_instance_valid(existing):
			player = existing
	if is_instance_valid(player) and player is CharacterController and char_data:
		var ctrl := player as CharacterController
		var stats: CharacterStats = ctrl.stats
		if stats:
			stats.init_from_character_data(char_data)
			ctrl.sync_health_from_stats(true)
		# Passive NACH der Stats-Init spawnen: _ready() lief beim add_child noch mit
		# leerer passive_ability_id und machte early-return (sonst spawnt nie ein Passive).
		ctrl._spawn_passive()
	return player


## Stellt HP, Upgrades und optional XP aus RunManager wieder her (Arena-Transition).
## xp_manager kann null sein wenn XP-Persistenz nicht benötigt wird (z.B. main.gd).
static func restore_player_state(player: CharacterBody2D, upgrade_manager: UpgradeManager, xp_manager: XPManager) -> void:
	if not RunManager or not RunManager.is_arena_transition or not is_instance_valid(player):
		return
	if upgrade_manager and RunManager.applied_upgrade_ids.size() > 0:
		upgrade_manager.restore_upgrades(RunManager.applied_upgrade_ids)
	var hc := player.get_node_or_null("HealthComponent") as HealthComponent
	if hc:
		var st: CharacterStats = (player as CharacterController).stats if player is CharacterController else null
		if st and hc.max_hp != st.max_hp:
			hc.set_max_hp(st.max_hp, false)
		hc.set_hp_from_fraction(RunManager.hp_fraction_on_exit)
		if st:
			st.current_hp = hc.current_hp
	if RunManager.saved_weapon_ids.size() > 0:
		var wm := player.get_node_or_null("WeaponManager") as WeaponManager
		if wm:
			var valid_paths: Array[String] = []
			for weapon_id: String in RunManager.saved_weapon_ids:
				var p := "res://scenes/weapons/%s.tscn" % weapon_id
				if ResourceLoader.exists(p):
					valid_paths.append(p)
					# LOAD-403: Waffen-Szenen-Pfade sind dynamisch (weapon_id) → kein preload möglich.
					# Threaded laden: alle Requests anstossen, dann einsammeln — parallele Disk-IO statt
					# seriellem Blockieren beim Arena-Transition-Restore.
					ResourceLoader.load_threaded_request(p)
			var restored: Array[WeaponBase] = []
			for p in valid_paths:
				var scene := ResourceLoader.load_threaded_get(p) as PackedScene
				if scene:
					var weapon := scene.instantiate() as WeaponBase
					if weapon:
						restored.append(weapon)
			if not restored.is_empty():
				wm.clear_weapons()
				for weapon in restored:
					wm.add_weapon(weapon, true)
	# Neues Biom startet wieder bei Level 1 (0 XP), damit die XP-Kurve frisch loslaeuft;
	# bestehende Power-Ups & Waffen wurden oben unveraendert wiederhergestellt.
	if xp_manager:
		xp_manager.reset_level_for_biome()


## Zufällige Startwaffe vergeben (Zufallsmodus). Löscht alle vorhandenen Waffen und gibt eine zufällige zu.
static func apply_random_start_weapon(player: CharacterBody2D) -> void:
	if not is_instance_valid(player):
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	if not wm:
		return
	# Gesperrte Waffen sind tabu: nur im Unlock-Shop freigeschaltete Waffen (Starter von klaus immer frei).
	var shuffled: Array = []
	for wd: WeaponData in ALL_WEAPON_DATA:
		if not MetaProgression or MetaProgression.has_weapon_unlocked(wd.weapon_id):
			shuffled.append(wd)
	shuffled.shuffle()
	# LOAD-403: dynamischer Pfad (weapon_id) → kein preload. Schleife bricht nach der ERSTEN
	# erfolgreich geladenen Waffe ab → genau ein load(); Threaded-Prefetch brächte hier keinen
	# Vorteil (alle anstossen wäre verschwendete Arbeit). Single sync load() bleibt.
	for wd in shuffled:
		var scene_path := "res://scenes/weapons/%s.tscn" % (wd as WeaponData).weapon_id
		if not ResourceLoader.exists(scene_path):
			continue
		var scene := load(scene_path) as PackedScene
		if scene:
			var weapon := scene.instantiate() as WeaponBase
			if weapon:
				wm.clear_weapons()
				wm.add_weapon(weapon, true)
				break

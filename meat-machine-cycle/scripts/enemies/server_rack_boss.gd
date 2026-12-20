## server_rack_boss.gd — Server-Rack Triplex
## Drei übergroße Server-Rack-Objekte als Endboss des Server-Schlauch-Levels.
##
## RackType-spezifisches Verhalten (muss vor add_child gesetzt werden):
##   DATENSPEICHER — Stationär. 8-er Spread-Salvo alle 3.5s.
##                   Datensicherung: 3s invulnerabel + 12-Ring.
##   PROZESSOR     — Slow-Chase (30 px/s). Triple-Burst alle 1.8s.
##                   Übertaktung: 3× 5-Salvo in Folge.
##   KUEHLSYSTEM   — Stationär, Escape-Teleport bei <40% HP.
##                   8-Ring alle 4.5s. Kühlausfall: 2-3 Minions.
##
## Enrage wird von server_room_main bei Tod eines Geschwister-Racks aufgerufen.
## EventBus-Boss-Signale (boss_hp_changed/boss_died) werden von server_room_main zentral gesteuert.

class_name ServerRackBoss
extends EnemyBase

enum RackType { DATENSPEICHER, PROZESSOR, KUEHLSYSTEM }

## Wird vor add_child() durch server_room_main gesetzt.
var _rack_type: RackType = RackType.DATENSPEICHER

## DATENSPEICHER
const SPEICHER_ATTACK_INTERVAL: float = 3.5
const SPEICHER_SPECIAL_INTERVAL: float = 20.0
const SPEICHER_SPREAD_COUNT: int = 8
const SPEICHER_SPREAD_DEG: float = 50.0

## PROZESSOR
const PROZESSOR_ATTACK_INTERVAL: float = 1.8
const PROZESSOR_SPECIAL_INTERVAL: float = 14.0

## KUEHLSYSTEM
const KUEHLSYSTEM_ATTACK_INTERVAL: float = 4.5
const KUEHLSYSTEM_SPECIAL_INTERVAL: float = 24.0
const KUEHLSYSTEM_RING_COUNT: int = 8
const KUEHLSYSTEM_RING_SPEED: float = 160.0

const _PROJ_SCENE := preload("res://scenes/weapons/server_enemy_projectile.tscn")
## Kühlaggregat (KUEHLSYSTEM) verschießt ein eigenes CO2-Frost-Projektil statt des Blitz-Geschosses.
const _PROJ_KUEHL_SCENE := preload("res://scenes/weapons/server_kuehl_projectile.tscn")
const _DS_DATENPAKET  := preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn")
const _DS_KORRUMPIERT := preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn")

var _attack_timer: float = 0.0
var _special_timer: float = 0.0
var _special_active: bool = false
var _teleported: bool = false
var _enraged: bool = false

## Revive-Schild: von server_room_main bei genau 1 zufälligem Rack gesetzt.
var has_revive_shield: bool = false
var _revive_used: bool = false

## Bug #20 (2026-05-28): Leash-Failsafe. Server-Schlauch ist endlos horizontal —
## Spieler kann sich weit von der Spawn-Position der 3 Racks entfernen. Failsafe
## prüft alle LEASH_CHECK_INTERVAL Sekunden, ob das Rack > LEASH_MAX_DISTANCE
## vom Spieler ist; wenn ja → Teleport in LEASH_TELEPORT_RANGE Distanz vor/hinter
## den Spieler. Garantiert dass die Mainframe-Bosse erreichbar bleiben.
const LEASH_CHECK_INTERVAL: float = 10.0
const LEASH_MAX_DISTANCE: float = 1200.0
const LEASH_TELEPORT_MIN: float = 280.0
const LEASH_TELEPORT_MAX: float = 420.0
var _leash_timer: float = 0.0

## KUEHLSYSTEM: Intervall für Kühlfluid-Slow-Zonen.
var _cooling_timer: float = 9.0

## Arena-Bounds (von server_room_main gesetzt — für KUEHLSYSTEM Escape-Teleport)
var arena_top_y: float    = -320.0
var arena_bottom_y: float =  320.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_add_boss_hitbox(16.0, 115.0)
	_setup_visuals()
	_stagger_timers()
	if health_component:
		health_component.revive_handler = _try_revive
	if MetaProgression and health_component:
		var total: int = (MetaProgression.hp_upgrades_bought
			+ MetaProgression.speed_upgrades_bought
			+ MetaProgression.damage_upgrades_bought)
		health_component.set_max_hp(health_component.max_hp * (1.0 + float(total) * 0.015), true)


func _setup_visuals() -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	sprite.modulate = _get_base_modulate()


func _stagger_timers() -> void:
	_attack_timer  = randf_range(1.0, 2.5)
	_special_timer = randf_range(10.0, 18.0)


func enrage() -> void:
	if _enraged:
		return
	_enraged = true
	## SWARM-BUG-05: Enrage-Speed auf eigenem Slot — SLOW-Expiry clampt sonst
	## move_speed_multiplier auf 1.0 und löscht den Boost.
	phase_speed_multiplier *= 1.6
	_glitch_flash(Color(2.0, 0.4, 0.1))
	if SFX:
		SFX.play_varied("boss_server_phase2", -1.5, 0.08)
	# M5-Politur: Enrage-Tint an Clients broadcasten (Speed bleibt host-autoritativ via Sync).
	var _arena := get_tree().get_first_node_in_group("wave_arena")
	if _arena and _arena.has_method("_coop_boss_vfx"):
		_arena.call("_coop_boss_vfx", String(name), &"enrage")


## ─── Revive-Schild (genau 1 zufälliges Rack, einmalig) ───

## Pre-Death-Hook (an HealthComponent.revive_handler gehängt). Liefert true, wenn
## das Rack zurückbootet statt zu sterben — heilt 20% max-HP + Reboot-Effekt.
func _try_revive() -> bool:
	if not has_revive_shield or _revive_used:
		return false
	_revive_used = true
	health_component.heal(health_component.max_hp * 0.2)
	_do_reboot_sequence()
	# M5-Politur: Reboot-Blitz an Clients (HP-Heilung kommt host-autoritativ via _rpc_sync_hp).
	var _arena := get_tree().get_first_node_in_group("wave_arena")
	if _arena and _arena.has_method("_coop_boss_vfx"):
		_arena.call("_coop_boss_vfx", String(name), &"reboot")
	return true


## M5-Politur: rein visuelle Koop-VFX-Replikate (vom Host via _rpc_boss_vfx getriggert). Client-
## seitig führt das genau die lokale VFX aus — Gameplay (Speed/HP) bleibt host-autoritativ.
func apply_coop_vfx(vfx_id: StringName, _params: Dictionary) -> void:
	match vfx_id:
		&"enrage":
			_glitch_flash(Color(2.0, 0.4, 0.1))
		&"reboot":
			_do_reboot_sequence()


func _do_reboot_sequence() -> void:
	if SFX:
		SFX.play_varied("boss_server_reboot", -1.0, 0.05)
	if ScreenShakeSystem:
		ScreenShakeSystem.shake(0.45)
		ScreenShakeSystem.zoom_kick(0.032, 130)
	if ScreenFX:
		ScreenFX.flash(self, Color(0.85, 0.92, 1.0, 0.28), 0.18)
	if not sprite or not is_instance_valid(sprite):
		return
	var reduced: bool = SettingsManager and SettingsManager.get_reduced_motion()
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(0.4, 0.4, 0.45)  # aschgrau (tot)
	_flash_tween = create_tween()
	if reduced:
		_flash_tween.tween_property(sprite, "modulate", _get_base_modulate(), 0.3)
	else:
		_flash_tween.tween_interval(0.1)
		_flash_tween.tween_property(sprite, "modulate", Color(3.0, 3.0, 3.0), 0.05)  # weißer Reboot-Blitz
		_flash_tween.tween_property(sprite, "modulate", _get_base_modulate(), 0.4)


## ─── Update ───

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_inside_tree() or is_queued_for_deletion():
		return
	# M5-Politur: Boss-AI ist host-autoritativ. Das Client-Puppet (Authority = Host) führt KEINE
	# Angriffe/Specials/Cooling/Leash aus — sonst doppelte Projektile, Geister-Minions, lokale
	# Slow-Zonen (Host-Authority-Bruch). Projektile/Minions/Hazards kommen host-repliziert.
	if CoopManager.is_coop() and not is_multiplayer_authority():
		return
	_attack_timer -= delta
	_special_timer -= delta
	_leash_timer += delta

	var attack_iv := _get_attack_interval() * (0.6 if _enraged else 1.0)
	if _attack_timer <= 0.0:
		_attack_timer = attack_iv
		_do_attack()

	if not _special_active and _special_timer <= 0.0:
		_special_timer = _get_special_interval() * (0.7 if _enraged else 1.0)
		_do_special()

	if _leash_timer >= LEASH_CHECK_INTERVAL:
		_leash_timer = 0.0
		_check_leash_to_player()

	if _rack_type == RackType.KUEHLSYSTEM:
		_cooling_timer -= delta
		if _cooling_timer <= 0.0:
			_cooling_timer = 6.0 if _enraged else 9.0
			_spawn_cooling_zone()


## Bug #20: alle LEASH_CHECK_INTERVAL Sekunden prüfen; wenn das Rack zu weit
## vom Spieler weg ist → in vorne/hinten in LEASH_TELEPORT_MIN..MAX teleportieren.
func _check_leash_to_player() -> void:
	var p := get_nearest_live_player()
	if not p:
		return
	if global_position.distance_to(p.global_position) <= LEASH_MAX_DISTANCE:
		return
	var new_pos: Vector2
	if WrapMapData.active_map_data != null:
		new_pos = WrapMapData.active_map_data.find_safe_near_position(p.global_position, LEASH_TELEPORT_MIN, LEASH_TELEPORT_MAX, 48.0)
	else:
		var side: int = 1 if randi() % 2 == 0 else -1
		var dist := randf_range(LEASH_TELEPORT_MIN, LEASH_TELEPORT_MAX)
		new_pos = p.global_position + Vector2(side * dist, 0.0)
		new_pos.y = clampf(p.global_position.y + randf_range(-120.0, 120.0), arena_top_y + 50.0, arena_bottom_y - 50.0)
	global_position = new_pos
	if SFX:
		SFX.play_varied("boss_server_teleport", -2.5, 0.1)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	## KUEHLSYSTEM Escape-Teleport bei <40% HP (host-autoritativ im Koop)
	if (not CoopManager or CoopManager.should_simulate()) and _rack_type == RackType.KUEHLSYSTEM and not _teleported and max_hp > 0.0 and new_val > 0.0:
		if new_val / max_hp < 0.40:
			_teleported = true
			_do_escape_teleport()


## ─── Angriffs-Intervalle ───

func _get_attack_interval() -> float:
	match _rack_type:
		RackType.DATENSPEICHER: return SPEICHER_ATTACK_INTERVAL
		RackType.PROZESSOR:     return PROZESSOR_ATTACK_INTERVAL
		RackType.KUEHLSYSTEM:   return KUEHLSYSTEM_ATTACK_INTERVAL
	return 3.0


func _get_special_interval() -> float:
	match _rack_type:
		RackType.DATENSPEICHER: return SPEICHER_SPECIAL_INTERVAL
		RackType.PROZESSOR:     return PROZESSOR_SPECIAL_INTERVAL
		RackType.KUEHLSYSTEM:   return KUEHLSYSTEM_SPECIAL_INTERVAL
	return 20.0


## ─── Angriffe ───

func _do_attack() -> void:
	var player := get_nearest_live_player()
	if not player:
		return
	var dir := global_position.direction_to(player.global_position)
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 16.0) * 0.60
	match _rack_type:
		RackType.DATENSPEICHER:
			var count := 10 if _enraged else SPEICHER_SPREAD_COUNT
			_fire_spread(dir, count, SPEICHER_SPREAD_DEG, dmg, 260.0)
			if SFX:
				SFX.play_varied("boss_server_salvo", -2.0, 0.06)
		RackType.PROZESSOR:
			var count := 5 if _enraged else 3
			_run_burst(dir, count, dmg)
		RackType.KUEHLSYSTEM:
			var count := 10 if _enraged else KUEHLSYSTEM_RING_COUNT
			_fire_ring(count, KUEHLSYSTEM_RING_SPEED, dmg * 0.8)
			if SFX:
				SFX.play_varied("boss_server_ring", -3.5, 0.05)


func _do_special() -> void:
	match _rack_type:
		RackType.DATENSPEICHER: _run_datensicherung()
		RackType.PROZESSOR:     _run_uebertaktung()
		RackType.KUEHLSYSTEM:   _spawn_kuehlausfall()


## ─── Spezial-Angriffe (Coroutinen) ───

func _run_datensicherung() -> void:
	_special_active = true
	## SWARM-BUG-05: Invuln auf dem Special-Slot — Status-Expiry kann die
	## Unverwundbarkeit nicht mehr auf 1.0 zurücksetzen.
	special_damage_multiplier = 0.0
	_glitch_flash(Color(0.3, 0.6, 2.0))
	if SFX:
		SFX.play_varied("boss_server_ueberlast", -3.0, 0.05)
	await get_tree().create_timer(0.5).timeout
	if not _is_alive_in_tree():
		return
	var dmg := (enemy_data.damage_on_contact if enemy_data else 16.0) * 0.55
	_fire_ring(12, 270.0, dmg)
	await get_tree().create_timer(2.5).timeout
	if _is_alive_in_tree():
		special_damage_multiplier = 1.0
		_special_active = false


func _is_alive_in_tree() -> bool:
	return is_instance_valid(self) and is_inside_tree() and not (health_component and health_component.is_dead)


func _run_uebertaktung() -> void:
	_special_active = true
	if SFX:
		SFX.play_varied("boss_server_phase2", -2.0, 0.06)
	var player := get_nearest_live_player()
	var dir := Vector2.RIGHT
	if player:
		dir = global_position.direction_to(player.global_position)
	var dmg := (enemy_data.damage_on_contact if enemy_data else 16.0) * 0.70
	for i in 3:
		await get_tree().create_timer(0.35 * float(i)).timeout
		if not _is_alive_in_tree():
			return
		_fire_spread(dir, 5, 22.0, dmg, 300.0)
	if _is_alive_in_tree():
		_special_active = false


func _spawn_kuehlausfall() -> void:
	if SFX:
		SFX.play_varied("boss_server_spawn", -2.0, 0.08)
	var count := 3 if _enraged else 2
	var scenes := [_DS_DATENPAKET, _DS_KORRUMPIERT]
	# M5-Politur: Im Koop Minions host-autoritativ deterministisch replizieren (Clients sehen sie).
	if CoopManager.is_coop():
		var arena := get_tree().get_first_node_in_group("wave_arena")
		for i in count:
			var angle := (TAU / float(count)) * float(i)
			var pos := global_position + Vector2(cos(angle), sin(angle)) * 80.0
			if arena and arena.has_method("_coop_spawn_enemy_scene"):
				arena.call("_coop_spawn_enemy_scene", scenes[i % scenes.size()].resource_path, pos)
		return
	for i in count:
		var minion: Node = scenes[i % scenes.size()].instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), minion):
			return
		var angle := (TAU / float(count)) * float(i)
		minion.global_position = global_position + Vector2(cos(angle), sin(angle)) * 80.0


## ─── Kühlfluid-Slow-Zone (KUEHLSYSTEM) ───

func _spawn_cooling_zone() -> void:
	var player := get_nearest_live_player()
	if not player:
		return
	var zone := CoolingFluidZone.new()
	if not EnemyBase.spawn_into_scene(get_tree(), zone):
		return
	zone.global_position = player.global_position
	# M5-Politur: visual-only Client-Replik (Slow bleibt host-autoritativ über die echte Zone).
	if CoopManager.is_coop() and CoopManager.is_host():
		var arena := get_tree().get_first_node_in_group("wave_arena")
		if arena and arena.has_method("_coop_spawn_effect_class"):
			arena.call("_coop_spawn_effect_class", "res://scripts/weapons/cooling_fluid_zone.gd", player.global_position, {"visual_only": true})


## ─── Projektil-Helfer ───

func _fire_spread(dir: Vector2, count: int, spread_deg: float, dmg: float, speed: float) -> void:
	if count <= 0:
		return
	var spread := deg_to_rad(spread_deg)
	for i in count:
		var t := float(i) / float(count - 1) - 0.5 if count > 1 else 0.0
		_shoot(dir.rotated(spread * t), dmg, speed)


func _fire_ring(count: int, speed: float, dmg: float) -> void:
	for i in count:
		var angle := (TAU / float(count)) * float(i)
		_shoot(Vector2(cos(angle), sin(angle)), dmg, speed)


func _run_burst(dir: Vector2, count: int, dmg: float) -> void:
	if SFX:
		SFX.play_varied("boss_server_salvo", -3.0, 0.08)
	for i in count:
		var t := float(i) / float(count - 1) - 0.5 if count > 1 else 0.0
		_shoot(dir.rotated(deg_to_rad(18.0 * t)), dmg, 300.0)
		await get_tree().create_timer(0.10).timeout
		if not _is_alive_in_tree():
			return


func _shoot(dir: Vector2, dmg: float, speed: float) -> void:
	var scene: PackedScene = _PROJ_KUEHL_SCENE if _rack_type == RackType.KUEHLSYSTEM else _PROJ_SCENE
	var proj: Node2D = Projectile.acquire(scene)
	if proj == null:
		proj = scene.instantiate() as Node2D
	if not EnemyBase.spawn_into_scene(get_tree(), proj):
		return
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, dmg * outgoing_damage_multiplier, speed)


## ─── Escape-Teleport (KUEHLSYSTEM) ───

func _do_escape_teleport() -> void:
	_glitch_flash(Color(0.3, 1.0, 0.9))
	if SFX:
		SFX.play_varied("boss_server_teleport", -2.0, 0.1)
	await get_tree().create_timer(0.15).timeout
	if not _is_alive_in_tree():
		return
	var player := get_nearest_live_player()
	if player:
		if WrapMapData.active_map_data != null:
			global_position = WrapMapData.active_map_data.find_safe_near_position(player.global_position, 200.0, 350.0, 48.0)
		else:
			var p := player.global_position
			var angle := randf() * TAU
			global_position = p + Vector2(cos(angle), sin(angle)) * randf_range(200.0, 350.0)
			global_position.y = clampf(global_position.y, arena_top_y + 50.0, arena_bottom_y - 50.0)
	_glitch_flash(_get_base_modulate())


## ─── Visuell ───

func _glitch_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.08)
	_flash_tween.tween_property(sprite, "modulate", _get_base_modulate(), 0.28)


func _get_base_modulate() -> Color:
	return Color.WHITE

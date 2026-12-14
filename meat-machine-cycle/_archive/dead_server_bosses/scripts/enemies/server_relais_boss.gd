## server_relais_boss.gd — Das Hochspannungsrelais
## Rolle: Damage-Dealer/Burst. Mobilster der drei. Teleportiert sich kurz neben
##        den Spieler (Lichtbogen-Einschlag), feuert Überspannungs-Ringe und
##        löst in Phase 2 eine Blackout-Kaskade aus.
##
## Phase 1 (100–40% HP): Lichtbogen alle 4.5s, Überspannung alle 7s
## Phase 2 (<40% HP):    Lichtbogen alle 3s, Überspannung alle 5s,
##                       Blackout-Kaskade (3× Salvo + Flash) alle 12s
##
## revive_shield: Wenn true → überlebt einmalig den Tod mit 20% HP (gesetzt von Arena).

class_name ServerRelaisBoss
extends EnemyBase

const PHASE2_HP_PCT := 0.40

## Lichtbogen — Teleport-Einschlag
const LICHTBOGEN_INTERVAL_P1 := 4.5
const LICHTBOGEN_INTERVAL_P2 := 3.0
const LICHTBOGEN_JUMP_DIST    := 140.0
const LICHTBOGEN_RING_COUNT   := 10
const LICHTBOGEN_RING_SPEED   := 310.0
const LICHTBOGEN_DMG_MULT     := 0.70

## Überspannung — Langsamer Hochspannungs-Ring mit hohem Knockback
const UEBERSPANNUNG_INTERVAL_P1 := 7.0
const UEBERSPANNUNG_INTERVAL_P2 := 5.0
const UEBERSPANNUNG_RING_COUNT  := 14
const UEBERSPANNUNG_SPEED       := 145.0
const UEBERSPANNUNG_DMG_MULT    := 0.90

## Blackout-Kaskade — 3 schnelle Salven + visueller Überlast-Flash
const BLACKOUT_INTERVAL := 12.0
const BLACKOUT_SALVO_COUNT := 6
const BLACKOUT_SALVO_SPREAD_DEG := 55.0

const _PROJ_SCENE := preload("res://scenes/weapons/server_enemy_projectile.tscn")

var revive_shield: bool = false

var _phase: int = 1
var _bogen_timer: float = 2.8
var _spannung_timer: float = 5.0
var _blackout_timer: float = BLACKOUT_INTERVAL
var _blackout_active: bool = false
var _is_jumping: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("server_trinity")
	_add_contact_hitbox()
	if MetaProgression and health_component:
		var total: int = (MetaProgression.hp_upgrades_bought
			+ MetaProgression.speed_upgrades_bought
			+ MetaProgression.damage_upgrades_bought)
		health_component.set_max_hp(health_component.max_hp * (1.0 + float(total) * 0.015), true)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "Hochspannungsrelais")


func _add_contact_hitbox() -> void:
	var hb := Hitbox.new()
	hb.damage = enemy_data.damage_on_contact if enemy_data else 18.0
	hb.knockback_force = 160.0
	hb.source_is_player = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(54.0, 62.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	hb.add_child(col)
	add_child(hb)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	## Todes-Prävention durch Redundanz-Schild
	if new_val <= 0.0 and revive_shield:
		revive_shield = false
		health_component.heal(max_hp * 0.20)
		_shock_flash(Color(1.0, 0.9, 0.1))
		if SFX:
			SFX.play_varied("boss_server_phase2", -1.0, 0.05)
		return

	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if new_val <= 0.0:
		if EventBus:
			EventBus.boss_died.emit()
		return
	if max_hp <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_enter_phase2()


func _enter_phase2() -> void:
	_phase = 2
	move_speed_multiplier = 1.45
	_blackout_timer = BLACKOUT_INTERVAL * 0.4
	_shock_flash(Color(1.0, 0.7, 0.0))
	if SFX:
		SFX.play("boss_server_phase3", -1.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	if not _is_jumping:
		var bogen_iv := LICHTBOGEN_INTERVAL_P1 if _phase == 1 else LICHTBOGEN_INTERVAL_P2
		_bogen_timer -= delta
		if _bogen_timer <= 0.0:
			_bogen_timer = bogen_iv
			_trigger_lichtbogen()

	var spannung_iv := UEBERSPANNUNG_INTERVAL_P1 if _phase == 1 else UEBERSPANNUNG_INTERVAL_P2
	_spannung_timer -= delta
	if _spannung_timer <= 0.0:
		_spannung_timer = spannung_iv
		_fire_ueberspannung()

	if _phase >= 2 and not _blackout_active:
		_blackout_timer -= delta
		if _blackout_timer <= 0.0:
			_blackout_timer = BLACKOUT_INTERVAL
			_trigger_blackout_kaskade()


## Lichtbogen: Teleportiert sich nah an den Spieler → Einschlag-Ring
func _trigger_lichtbogen() -> void:
	_is_jumping = true
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty() or not is_instance_valid(players[0]):
		_is_jumping = false
		return
	var target_pos := (players[0] as Node2D).global_position
	var angle := randf() * TAU
	var jump_pos := target_pos + Vector2(cos(angle), sin(angle)) * LICHTBOGEN_JUMP_DIST
	## Pre-flash
	_shock_flash(Color(2.0, 1.8, 0.2))
	if SFX:
		SFX.play_varied("boss_server_teleport", -2.0, 0.08)
	await get_tree().create_timer(0.14).timeout
	if not is_instance_valid(self):
		return
	global_position = jump_pos
	## Einschlag-Ring
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 18.0) * LICHTBOGEN_DMG_MULT
	for i in LICHTBOGEN_RING_COUNT:
		var a := (TAU / LICHTBOGEN_RING_COUNT) * float(i)
		_shoot_projectile(Vector2(cos(a), sin(a)), dmg, LICHTBOGEN_RING_SPEED)
	if SFX:
		SFX.play_varied("boss_server_salvo", -2.5, 0.07)
	_is_jumping = false


## Überspannung: Langsamer Ring, starkes Knockback — ausweichen ist schwer
func _fire_ueberspannung() -> void:
	if SFX:
		SFX.play_varied("boss_server_ring", -2.0, 0.04)
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 18.0) * UEBERSPANNUNG_DMG_MULT
	for i in UEBERSPANNUNG_RING_COUNT:
		var angle := (TAU / UEBERSPANNUNG_RING_COUNT) * float(i)
		var proj: Node2D = _shoot_projectile_ref(
			Vector2(cos(angle), sin(angle)), dmg, UEBERSPANNUNG_SPEED
		)
		## Gelb-Orange Färbung für Hochspannungs-Optik
		if proj != null:
			var spr := proj.get_node_or_null("Sprite") as Node2D
			if spr:
				spr.modulate = Color(1.0, 0.75, 0.1)


## Blackout-Kaskade: 3 gerichtete Salven + Überlast-Flash
func _trigger_blackout_kaskade() -> void:
	_blackout_active = true
	_shock_flash(Color(2.5, 2.0, 0.3))
	if SFX:
		SFX.play("boss_server_ueberlast", -1.0)
	for i in 3:
		await get_tree().create_timer(0.32 * float(i)).timeout
		if not is_instance_valid(self):
			break
		_fire_blackout_salvo()
		_shock_flash(Color(2.0, 1.5, 0.1))
	_blackout_active = false


func _fire_blackout_salvo() -> void:
	var players := get_tree().get_nodes_in_group("player")
	var base_dir := Vector2.RIGHT
	if players.size() > 0 and is_instance_valid(players[0]):
		var dv := (players[0] as Node2D).global_position - global_position
		if dv.length_squared() > 0.0:
			base_dir = dv.normalized()
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 18.0) * 0.55
	var spread := deg_to_rad(BLACKOUT_SALVO_SPREAD_DEG)
	for i in BLACKOUT_SALVO_COUNT:
		var t := float(i) / float(BLACKOUT_SALVO_COUNT - 1) - 0.5
		_shoot_projectile(base_dir.rotated(spread * t), dmg, 300.0)


func _shoot_projectile(dir: Vector2, dmg: float, speed: float) -> void:
	_shoot_projectile_ref(dir, dmg, speed)


func _shoot_projectile_ref(dir: Vector2, dmg: float, speed: float) -> Node2D:
	var proj: Node2D = _PROJ_SCENE.instantiate()
	var root := get_tree().current_scene
	root.add_child(proj)
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, dmg, speed)
	return proj


func _shock_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.06)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.22)

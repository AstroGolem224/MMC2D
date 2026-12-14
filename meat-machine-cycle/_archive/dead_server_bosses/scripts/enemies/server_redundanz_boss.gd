## server_redundanz_boss.gd — Der Redundanzserver
## Rolle: Support-Boss. Schleppend langsam, schießt Datenstrom-Salven, spawnt Minions.
## Spezial — Redundanz-Schild: Schützt einen Verbündeten einmalig vor dem Tod.
## Die Arena setzt `revive_charge = true` auf einem der Verbündeten beim Spawn.
## Dieser Boss selbst hat KEINEN Shield — er ist der Grund warum ein anderer ihn hat.
##
## Phase 1 (100–40% HP): 5-fach Salvo, Minions alle 11s
## Phase 2 (<40% HP):    8-fach Salvo, Minions alle 6s, Geschwindigkeit +20%

class_name ServerRedundanzBoss
extends EnemyBase

const PHASE2_HP_PCT := 0.40

const SALVO_INTERVAL_P1 := 3.8
const SALVO_INTERVAL_P2 := 2.4
const SALVO_COUNT_P1    := 5
const SALVO_COUNT_P2    := 8
const SALVO_SPREAD_DEG  := 42.0
const SALVO_DMG_MULT    := 0.65
const SALVO_SPEED       := 255.0

const MINION_INTERVAL_P1 := 11.0
const MINION_INTERVAL_P2 := 6.0

const _PROJ_SCENE     := preload("res://scenes/weapons/server_enemy_projectile.tscn")
const _DS_KORRUMPIERT := preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn")
const _DS_DATENPAKET  := preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn")

var _phase: int = 1
var _salvo_timer: float = 2.2
var _minion_timer: float = MINION_INTERVAL_P1

## Wird von der Arena auf einem der anderen Server gesetzt — nicht hier.
## Der Redundanzserver selbst managed NUR den _revive_target, den die Arena ihm übergibt.
var revive_target: Node = null  ## Arena setzt dies wenn ein Verbündeter einen Shield bekommt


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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "Redundanzserver")


func _add_contact_hitbox() -> void:
	var hb := Hitbox.new()
	hb.damage = enemy_data.damage_on_contact if enemy_data else 14.0
	hb.knockback_force = 90.0
	hb.source_is_player = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(52.0, 68.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	hb.add_child(col)
	add_child(hb)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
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
	move_speed_multiplier = 1.2
	_glitch_flash(Color(0.2, 0.9, 1.0))
	if SFX:
		SFX.play_varied("boss_server_phase2", -2.0, 0.05)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	_salvo_timer -= delta
	var salvo_iv := SALVO_INTERVAL_P1 if _phase == 1 else SALVO_INTERVAL_P2
	if _salvo_timer <= 0.0:
		_salvo_timer = salvo_iv
		_fire_salvo()

	var minion_iv := MINION_INTERVAL_P1 if _phase == 1 else MINION_INTERVAL_P2
	_minion_timer -= delta
	if _minion_timer <= 0.0:
		_minion_timer = minion_iv
		_spawn_minions()


func _fire_salvo() -> void:
	if SFX:
		SFX.play_varied("boss_server_salvo", -3.0, 0.06)
	var players := get_tree().get_nodes_in_group("player")
	var base_dir := Vector2.RIGHT
	if players.size() > 0 and is_instance_valid(players[0]):
		var dv := (players[0] as Node2D).global_position - global_position
		if dv.length_squared() > 0.0:
			base_dir = dv.normalized()
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 14.0) * SALVO_DMG_MULT
	var count := SALVO_COUNT_P1 if _phase == 1 else SALVO_COUNT_P2
	var spread := deg_to_rad(SALVO_SPREAD_DEG)
	for i in count:
		var t := float(i) / float(count - 1) - 0.5
		var dir := base_dir.rotated(spread * t)
		_shoot_projectile(dir, dmg, SALVO_SPEED)


func _spawn_minions() -> void:
	if SFX:
		SFX.play_varied("boss_server_spawn", -2.0, 0.08)
	var root := get_tree().current_scene
	for i in 2:
		var minion: Node = _DS_KORRUMPIERT.instantiate()
		root.add_child(minion)
		var angle := (TAU / 2.0) * float(i) + randf_range(0.0, 0.6)
		minion.global_position = global_position + Vector2(cos(angle), sin(angle)) * 95.0
	if _phase == 2:
		var extra: Node = _DS_DATENPAKET.instantiate()
		root.add_child(extra)
		extra.global_position = global_position + Vector2(randf_range(-100.0, 100.0), -85.0)


func _shoot_projectile(dir: Vector2, dmg: float, speed: float) -> void:
	var proj: Node2D = _PROJ_SCENE.instantiate()
	var root := get_tree().current_scene
	root.add_child(proj)
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, dmg, speed)


func _glitch_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.08)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)

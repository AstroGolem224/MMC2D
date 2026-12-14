## server_kuehl_boss.gd — Das Kühlaggregat
## Rolle: AoE-Controller. Mittel-mobil, legt Cryo-Zonen auf dem Boden,
##        feuert radiale Frost-Ringe und triggert in Phase 2 Vereisungs-Kaskaden.
##
## Phase 1 (100–50% HP): Cryo-Ring alle 6s, Kühlfluid alle 8s
## Phase 2 (<50% HP):    Cryo-Ring alle 3.5s, Kühlfluid alle 5.5s,
##                       Vereisungs-Kaskade (3× Ring in Folge) alle 14s
##
## revive_shield: Wenn true → überlebt einmalig den Tod mit 20% HP (gesetzt von Arena).

class_name ServerKuehlBoss
extends EnemyBase

const PHASE2_HP_PCT := 0.50

const RING_INTERVAL_P1 := 6.0
const RING_INTERVAL_P2 := 3.5
const RING_COUNT        := 8
const RING_SPEED        := 195.0
const RING_DMG_MULT     := 0.48

const FLUID_INTERVAL_P1 := 8.0
const FLUID_INTERVAL_P2 := 5.5
const FLUID_DPS         := 9.0
const FLUID_RADIUS      := 65.0
const FLUID_LIFETIME    := 3.8

const KASKADE_INTERVAL := 14.0

const _PROJ_SCENE := preload("res://scenes/weapons/server_enemy_projectile.tscn")

## Arena-gesteuerte Mechanik: einmalige Todes-Prävention.
var revive_shield: bool = false

var _phase: int = 1
var _ring_timer: float = 3.0
var _fluid_timer: float = FLUID_INTERVAL_P1
var _kaskade_timer: float = KASKADE_INTERVAL
var _kaskade_active: bool = false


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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "Kühlaggregat")


func _add_contact_hitbox() -> void:
	var hb := Hitbox.new()
	hb.damage = enemy_data.damage_on_contact if enemy_data else 12.0
	hb.knockback_force = 100.0
	hb.source_is_player = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(58.0, 58.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	hb.add_child(col)
	add_child(hb)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	## Todes-Prävention durch Redundanz-Schild
	if new_val <= 0.0 and revive_shield:
		revive_shield = false
		var revive_hp := max_hp * 0.20
		health_component.heal(revive_hp)
		_glitch_flash(Color(0.0, 1.0, 0.4))
		if SFX:
			SFX.play_varied("boss_server_phase2", -1.0, 0.05)
		return  # Kein super-Call — Tod wird verhindert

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
	move_speed_multiplier = 1.25
	_kaskade_timer = KASKADE_INTERVAL * 0.5
	_glitch_flash(Color(0.3, 0.7, 1.0))
	if SFX:
		SFX.play_varied("boss_server_phase2", -2.5, 0.05)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)

	var ring_iv := RING_INTERVAL_P1 if _phase == 1 else RING_INTERVAL_P2
	_ring_timer -= delta
	if _ring_timer <= 0.0:
		_ring_timer = ring_iv
		_fire_cryo_ring()

	var fluid_iv := FLUID_INTERVAL_P1 if _phase == 1 else FLUID_INTERVAL_P2
	_fluid_timer -= delta
	if _fluid_timer <= 0.0:
		_fluid_timer = fluid_iv
		_spawn_kuehlfluid()

	if _phase >= 2 and not _kaskade_active:
		_kaskade_timer -= delta
		if _kaskade_timer <= 0.0:
			_kaskade_timer = KASKADE_INTERVAL
			_trigger_kaskade()


func _fire_cryo_ring() -> void:
	if SFX:
		SFX.play_varied("boss_server_ring", -3.5, 0.05)
	var dmg: float = (enemy_data.damage_on_contact if enemy_data else 12.0) * RING_DMG_MULT
	var root := get_tree().current_scene
	for i in RING_COUNT:
		var angle := (TAU / RING_COUNT) * float(i)
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = _PROJ_SCENE.instantiate()
		root.add_child(proj)
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, dmg, RING_SPEED)
		## Cryo-Färbung
		var spr := proj.get_node_or_null("Sprite") as Node2D
		if spr:
			spr.modulate = Color(0.4, 0.82, 1.0)


func _spawn_kuehlfluid() -> void:
	if SFX:
		SFX.play_varied("boss_server_teleport", -6.0, 0.12)
	var players := get_tree().get_nodes_in_group("player")
	var center := global_position
	if players.size() > 0 and is_instance_valid(players[0]):
		center = (players[0] as Node2D).global_position
	var root := get_tree().current_scene
	for i in 3:
		var angle := (TAU / 3.0) * float(i) + randf_range(0.0, 0.8)
		var offset := Vector2(cos(angle), sin(angle)) * randf_range(45.0, 105.0)
		var zone := CryoHazardZone.new()
		root.add_child(zone)
		zone.setup(FLUID_DPS, FLUID_RADIUS, FLUID_LIFETIME)
		zone.global_position = center + offset


func _trigger_kaskade() -> void:
	_kaskade_active = true
	_glitch_flash(Color(0.5, 0.9, 1.0))
	if SFX:
		SFX.play_varied("boss_server_ueberlast", -3.0, 0.05)
	for i in 3:
		await get_tree().create_timer(0.4 * float(i)).timeout
		if is_instance_valid(self):
			_fire_cryo_ring()
	_kaskade_active = false


func _glitch_flash(color: Color) -> void:
	if not sprite or not is_instance_valid(sprite):
		return
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", color, 0.08)
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.28)

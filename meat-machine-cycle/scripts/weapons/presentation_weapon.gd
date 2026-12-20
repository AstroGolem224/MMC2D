class_name PresentationWeapon
extends WeaponBase

const BASE_RADIUS     := 60.0
const TICK_RATE       := 0.25
const TICK_DPS        := 10.0
const SLIDE_INTERVAL  := 5.0
const SLIDE_BURST_DMG := 25.0
const ROTATE_SPEED    := 0.05  # rad/s — minimale Rotation (kein Tornado-Look, Bug #41)

const _FROZEN := preload("res://resources/status_effects/frozen_data.tres")

# Dediziertes Bodenring-Asset (holografische Tech-Scheibe, transparent, 256px).
const _TEX         := preload("res://assets/weapons/dauerpraesentation_v3.png")
const _TEX_DISC_PX := 232.0  # sichtbarer Scheiben-Durchmesser in Textur-Pixeln (gemessen)
const _RING_OVERSIZE := 1.05 # Ring minimal größer als Kill-Radius, damit der Rand außen sitzt

var _area: Area2D
var _col_shape: CollisionShape2D
var _sprite_root: Node2D
var _sprite: Sprite2D
var _tick_timer: float = 0.0
var _slide_timer: float = 0.0
var _elapsed: float = 0.0
var _pulse: float = 0.0
var _last_radius: float = -1.0  # R3-PERF-03: Cache gegen Shape-/Scale-Write pro Frame


func _ready() -> void:
	auto_fire = false
	_build_area()
	_build_sprite()


func _build_sprite() -> void:
	# Node2D-Wrapper: WeaponManager._hide_weapon_sprites() versteckt nur DIREKTE
	# Sprite2D-Kinder der Waffe (das "gehaltene" Icon). Der Bodenring liegt deshalb
	# eine Ebene tiefer im Wrapper, sonst wird er beim Equippen mitversteckt.
	_sprite_root = Node2D.new()
	add_child(_sprite_root)
	_sprite = Sprite2D.new()
	_sprite.texture = _TEX
	_sprite.centered = true
	# Bodenring absolut UNTER allen y-sortierten Entities (Gegner & Player laufen
	# -4095..4096 via y*0.25), aber ueber Floor-Tiles (-4096). Vorher relativ
	# player_z - 1: lag damit ueber allen Gegnern noerdlich des Players und hat
	# sie verdeckt.
	_sprite.z_as_relative = false
	_sprite.z_index = -4093
	_sprite_root.add_child(_sprite)


func _build_area() -> void:
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 0
	_area.monitoring = false
	_area.monitorable = false
	_col_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = BASE_RADIUS
	_col_shape.shape = circle
	_area.add_child(_col_shape)
	add_child(_area)


func _get_radius() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st is CharacterStats:
		return BASE_RADIUS * (st as CharacterStats).aoe_size_scale
	return BASE_RADIUS


var _vis_acc: float = 0.0


func _process(delta: float) -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return

	_elapsed = fmod(_elapsed + delta, TAU / 2.5)
	_vis_acc += delta
	if _vis_acc >= 0.05:
		var dt_vis := _vis_acc
		_vis_acc = 0.0
		_pulse = absf(sin(_elapsed * 2.5))

		var r := _get_radius()
		# R3-PERF-03: Radius/Skalierung nur bei Änderung schreiben.
		if not is_equal_approx(r, _last_radius):
			_last_radius = r
			(_col_shape.shape as CircleShape2D).radius = r
			# Sprite-Durchmesser = 2*r (Aura-Größe), Scheibe füllt _TEX_DISC_PX der Textur.
			var s := (2.0 * r * _RING_OVERSIZE) / _TEX_DISC_PX
			_sprite.scale = Vector2(s, s)

		# Sanftes Atmen + langsame Rotation des Bodenrings (statisch unter Reduced Motion, skaliert mit VFX-Deckkraft)
		# Playtest 2026-06-12: 30% transparenter (0.78..1.0 -> 0.546..0.7)
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		_sprite.visible = vfx_scale > 0.001
		if _sprite.visible:
			if SettingsManager and SettingsManager.get_reduced_motion():
				_sprite.modulate.a = 0.62 * vfx_scale
			else:
				_sprite.modulate.a = lerpf(0.546, 0.7, _pulse) * vfx_scale
				_sprite.rotation = fmod(_sprite.rotation + ROTATE_SPEED * dt_vis, TAU)

	if CoopManager._active and not CoopManager.is_host():
		return

	var atk_spd := maxf(0.1, _get_attack_speed())
	var eff_tick := TICK_RATE / atk_spd
	_tick_timer += delta
	if _tick_timer >= eff_tick:
		_tick_timer -= eff_tick
		_apply_tick()

	var eff_slide := SLIDE_INTERVAL / atk_spd
	_slide_timer += delta
	if _slide_timer >= eff_slide:
		_slide_timer = 0.0
		_next_slide()


func _collect_enemies_in_range() -> Array[Node2D]:
	var hits: Array[Node2D] = []
	if not EnemyQueryCache:
		return hits
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	var ox := global_position.x
	var oy := global_position.y
	var r := (_last_radius if _last_radius > 0.0 else _get_radius()) + 20.0
	var r_sq := r * r
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > r or dx < -r: continue
		var dy := ep.y - oy
		if dy > r or dy < -r: continue
		if dx * dx + dy * dy > r_sq: continue
		var e := enemies[i]
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			hits.append(e)
	return hits


func _apply_tick() -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var tick_dmg := TICK_DPS * TICK_RATE
	var is_crit := false
	if st:
		var r := DamageCalculator.calculate(
			TICK_DPS * TICK_RATE, 1.0, WeaponBase.get_effective_damage_multiplier(st),
			0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		tick_dmg = r["damage"]
		is_crit = bool(r["is_crit"])
	for enemy: Node2D in _collect_enemies_in_range():
		if not is_instance_valid(enemy):
			continue
		var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
		if not is_instance_valid(hb) or hb.is_player:
			continue
		hb.receive_hit(tick_dmg, 0.0, Vector2.ZERO, self, is_crit)


func _next_slide() -> void:
	ScreenShakeSystem.shake(0.18)
	var st = _owner_body.get("stats") if _owner_body else null
	var burst_dmg := SLIDE_BURST_DMG
	var is_crit := false
	if st:
		var r := DamageCalculator.calculate(
			SLIDE_BURST_DMG, 1.0, WeaponBase.get_effective_damage_multiplier(st),
			0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		burst_dmg = r["damage"]
		is_crit = bool(r["is_crit"])
	for enemy: Node2D in _collect_enemies_in_range():
		if not is_instance_valid(enemy):
			continue
		var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
		if not is_instance_valid(hb) or hb.is_player:
			continue
		hb.receive_hit(burst_dmg, 0.0, Vector2.ZERO, self, is_crit)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			enemy.apply_status(_FROZEN, self)

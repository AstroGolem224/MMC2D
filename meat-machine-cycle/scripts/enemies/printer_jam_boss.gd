## printer_jam_boss.gd — Printer Jam Boss (01 Office, Boss 1)
## Stationary turret boss. Fires radial paper-jam projectile spreads.
##
## Phase 1 (>60% HP): 5-shot spread, 2.0s cooldown. Subtle sog pull toward boss.
## Phase 2 (60-25% HP): 8-shot double burst, toner puddles every 3s, medium pull.
## Phase 3 (<25% HP): 12-shot rotating burst, toner puddles every 1.5s,
##                    Patch Tuesday minion spawns every 8s, strong pull.
class_name PrinterJamBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const SPREAD_DAMAGE_P1: float = 10.0
const SPREAD_DAMAGE_P2: float = 13.0
const SPREAD_DAMAGE_P3: float = 16.0
const PROJ_SPEED: float = 280.0

const SHOOT_INTERVAL_P1: float = 2.0
const SHOOT_INTERVAL_P2: float = 1.5
const SHOOT_INTERVAL_P3: float = 1.0

const SHOT_COUNT_P1: int = 5
const SHOT_COUNT_P2: int = 8
const SHOT_COUNT_P3: int = 12

const PULL_FORCE_P1: float = 28.0
const PULL_FORCE_P2: float = 55.0
const PULL_FORCE_P3: float = 90.0
const PULL_RANGE:    float = 600.0

const TONER_INTERVAL_P2: float = 3.0
const TONER_INTERVAL_P3: float = 1.5
const TONER_RADIUS:      float = 44.0
const TONER_DURATION:    float = 7.0
const TONER_DAMAGE_PER_SEC: float = 12.0
## Neongruener, saeurehaltiger Toner-Schlamm (GDD-Flavour): heller Saeure-Kern + Telegraph-Ring.
const _TONER_COLOR: Color = Color(0.20, 0.85, 0.10, 0.62)
const _TONER_CORE_COLOR: Color = Color(0.55, 1.0, 0.35, 0.45)

const MINION_INTERVAL: float = 8.0
const MINION_COUNT:    int = 2

## Sichtbares Drucker-Zentrum relativ zum Node-Origin. Die Sprite-Art sitzt im
## unteren Frame-Drittel (Sheet 3x3@256, Alpha-BBox vermessen: Zentrum 61-62px
## unter Frame-Mitte, x1.65 Scale = 101 Welt-px; deckt sich mit den Body-/Hurt-
## Shapes der Szene auf (0,101)). ALLE Boss-Aktionen (Projektil-Muzzle, Sog,
## Toner, Minion-Ring) muessen von hier ausgehen — vom Origin aus spawnen sie
## in der Luft UEBER dem Drucker, genau da wo der Spieler laeuft (Point-Blank-Salven).
const _VISUAL_CENTER := Vector2(0.0, 101.0)

## Papier-Projektil (Drucker-Thema) — der Sheet-Umbau (4bc148ba) hatte den Boss
## faelschlich auf die CD-ROM (Frame 1) umgestellt.
const _PROJ_SCENE := preload("res://scenes/weapons/printer_jam_projectile.tscn")
const _PATCH_TUESDAY_SCENE := preload("res://scenes/enemies/01_office/patch_tuesday.tscn")

var _phase: int = 1
var _shoot_timer: float = 1.0
var _burst_pending: bool = false
var _burst_timer: float = 0.0
var _rotation_offset: float = 0.0
var _toner_timer: float = 2.0
var _minion_timer: float = 5.0


var _anim_timer: float = 0.0

const _DECO_CLEAR_RADIUS: float = 240.0  # ~Boss-Sprite-Halbhoehe (256px * 1.65)


## Entfernt Decorations im Spawn-Radius, damit der stationaere Turret nicht hinter
## ihnen verschwindet. Deferred aufgerufen (Spawn-Position dann gesetzt).
func _clear_overlapping_decorations() -> void:
	if not DecorationQueryCache:
		return
	var removed := false
	for d_raw: Variant in DecorationQueryCache.get_decorations():
		if not is_instance_valid(d_raw) or not (d_raw is Node2D):
			continue
		var d := d_raw as Node2D
		if (global_position + _VISUAL_CENTER).distance_to(d.global_position) <= _DECO_CLEAR_RADIUS:
			d.queue_free()
			removed = true
	if removed:
		DecorationQueryCache.invalidate()


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("printer_jam_boss")
	_add_boss_hitbox(12.0, 80.0)
	if MetaProgression and health_component:
		var total_upgrades: int = (
			MetaProgression.hp_upgrades_bought
			+ MetaProgression.speed_upgrades_bought
			+ MetaProgression.attack_speed_upgrades
			+ MetaProgression.luck_upgrades_bought
			+ MetaProgression.aoe_upgrades_bought
			+ MetaProgression.damage_upgrades_bought
			+ MetaProgression.xp_upgrades_bought
		)
		var upgrade_mult := 1.0 + float(total_upgrades) * 0.02
		health_component.set_max_hp(health_component.max_hp * upgrade_mult, true)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "PRINTER JAM")
	SFX.play("boss_server_spawn", -2.0)
	# Der Turret ist stationaer + 3x gross und y-sortiert → Decorations an seiner
	# Spawn-Stelle rendern vor ihm (Boss "hinter" Deko). Spawn-Position wird erst NACH
	# _ready gesetzt → deferred die Decos im Boss-Radius entfernen. Deterministisch auf
	# allen Peers (gleiche Arena-Deko-Platzierung), daher koop-sicher.
	call_deferred("_clear_overlapping_decorations")


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	# M5-Politur: Boss-AI (Sog-Pull/Spreads/Toner/Minions) host-autoritativ. Client-Puppet macht nur
	# die Sprite-Animation — sonst zieht der Sog den Client-Spieler lokal + doppelte Projektile/Toner.
	if CoopManager.is_coop() and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		return

	_shoot_timer -= delta
	_apply_sog_pull(delta)

	match _phase:
		1:
			if _shoot_timer <= 0.0:
				_shoot_timer = SHOOT_INTERVAL_P1
				_fire_spread(SHOT_COUNT_P1, SPREAD_DAMAGE_P1, 0.0)
		2:
			if _shoot_timer <= 0.0:
				_shoot_timer = SHOOT_INTERVAL_P2
				_fire_spread(SHOT_COUNT_P2, SPREAD_DAMAGE_P2, 0.0)
				_burst_pending = true
				_burst_timer = 0.4
			if _burst_pending:
				_burst_timer -= delta
				if _burst_timer <= 0.0:
					_burst_pending = false
					_fire_spread(SHOT_COUNT_P2, SPREAD_DAMAGE_P2, TAU / (SHOT_COUNT_P2 * 2.0))
			_toner_timer -= delta
			if _toner_timer <= 0.0:
				_toner_timer = TONER_INTERVAL_P2
				_spawn_toner_puddle()
		3:
			_rotation_offset += delta * 1.2
			if _shoot_timer <= 0.0:
				_shoot_timer = SHOOT_INTERVAL_P3
				_fire_spread(SHOT_COUNT_P3, SPREAD_DAMAGE_P3, _rotation_offset)
			_toner_timer -= delta
			if _toner_timer <= 0.0:
				_toner_timer = TONER_INTERVAL_P3
				_spawn_toner_puddle()
			_minion_timer -= delta
			if _minion_timer <= 0.0:
				_minion_timer = MINION_INTERVAL
				_spawn_patch_tuesday()


## Pulls all live players toward the boss — continuous low-strength force per frame.
func _apply_sog_pull(delta: float) -> void:
	var center := global_position + _VISUAL_CENTER
	var pull_force: float
	match _phase:
		3: pull_force = PULL_FORCE_P3
		2: pull_force = PULL_FORCE_P2
		_: pull_force = PULL_FORCE_P1
	for p_node in EnemyBase.get_live_players(target):
		var dist := p_node.global_position.distance_to(center)
		if dist > PULL_RANGE or dist < 1.0:
			continue
		var pull_dir := (center - p_node.global_position).normalized()
		## Strength falls off with distance
		var falloff := 1.0 - (dist / PULL_RANGE)
		var pull_vel := pull_dir * pull_force * falloff
		if p_node.has_method("add_external_pull"):
			p_node.add_external_pull(pull_vel)
		elif p_node is CharacterBody2D:
			(p_node as CharacterBody2D).velocity += pull_vel * delta * 60.0


func _fire_spread(count: int, dmg: float, angle_offset: float) -> void:
	for i in range(count):
		var angle := angle_offset + (float(i) / float(count)) * TAU
		var dir := Vector2(cos(angle), sin(angle))
		# LOWEND-R4-05: Projektile poolen (Muster enemy_attack_stationary); Fallback instantiate.
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position + _VISUAL_CENTER
		if proj.has_method("launch"):
			proj.launch(dir, dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _spawn_toner_puddle() -> void:
	## Drop puddle near boss at slight random offset
	var offset := Vector2(randf_range(-60.0, 60.0), randf_range(-60.0, 60.0))
	var pool := Node2D.new()
	pool.name = "Toner-Pfütze"
	var vfx_node := _TonerVisual.new(TONER_RADIUS)
	pool.add_child(vfx_node)
	if not EnemyBase.spawn_into_scene(get_tree(), pool):
		return
	pool.global_position = global_position + _VISUAL_CENTER + offset
	# M5-Politur: draw-only Client-Replik (Schaden bleibt host-autoritativ über die echte Pool-Timer).
	if CoopManager.is_coop() and CoopManager.is_host():
		var arena := get_tree().get_first_node_in_group("wave_arena")
		if arena and arena.has_method("_coop_spawn_effect_class"):
			arena.call("_coop_spawn_effect_class", "res://scripts/weapons/boss_hazard_visual.gd", pool.global_position, {
				"radius": TONER_RADIUS,
				"fill_color": _TONER_COLOR,
				"core_color": _TONER_CORE_COLOR,
				"core_scale": 0.6,
				"ring_color": Color(UITheme.TELEGRAPH_HOSTILE_RING, 0.7),
				"ring_segments": 24,
				"lifetime": TONER_DURATION,
			})

	# Snapshot outgoing_damage_multiplier by value so pool ticks survive boss death/free without accessing freed self.
	var tick_dmg: float = TONER_DAMAGE_PER_SEC * 0.4 * outgoing_damage_multiplier
	var tick_timer := Timer.new()
	tick_timer.wait_time = 0.4
	tick_timer.autostart = true
	pool.add_child(tick_timer)
	tick_timer.timeout.connect(func() -> void:
		if not is_instance_valid(pool):
			return
		if CoopManager and not CoopManager.should_simulate():
			return
		for p in EnemyBase.get_live_players():
			if p.global_position.distance_to(pool.global_position) <= TONER_RADIUS:
				if p.has_method("take_damage"):
					## SWARM-BUG-04: Player-Pfad + is_dot=true (kein I-Frame/Hurt-State pro Tick).
					p.take_damage(tick_dmg, pool, true)
	)
	var lifetime_timer := Timer.new()
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = TONER_DURATION
	lifetime_timer.timeout.connect(pool.queue_free)
	pool.add_child(lifetime_timer)
	lifetime_timer.start()


func _spawn_patch_tuesday() -> void:
	# LOWEND-R4-02: Minion-Spawns respektieren das Arena-Population-Cap (LOW-Preset).
	# Boss kann ausserhalb einer WaveArenaMain existieren -> dann kein Cap.
	var arena := get_tree().get_first_node_in_group("wave_arena")
	var count := MINION_COUNT
	if arena and arena.has_method("free_enemy_slots"):
		count = mini(count, arena.free_enemy_slots())
	if count <= 0:
		return
	# M5-Politur: Im Koop Minions host-autoritativ deterministisch replizieren (Clients sehen sie).
	if CoopManager.is_coop():
		for i in count:
			var angle := (float(i) / float(count)) * TAU + randf() * 0.4
			var pos := global_position + _VISUAL_CENTER + Vector2(cos(angle), sin(angle)) * 120.0
			if arena and arena.has_method("_coop_spawn_enemy_scene"):
				arena.call("_coop_spawn_enemy_scene", _PATCH_TUESDAY_SCENE.resource_path, pos)
		return
	for i in count:
		var minion: Node = _PATCH_TUESDAY_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), minion):
			return
		var angle := (float(i) / float(count)) * TAU + randf() * 0.4
		minion.global_position = global_position + _VISUAL_CENTER + Vector2(cos(angle), sin(angle)) * 120.0


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_shoot_timer = 0.5
		_toner_timer = 1.5
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_shoot_timer = 0.3
		_rotation_offset = 0.0
		_toner_timer = 1.0
		_minion_timer = 3.0


## Inline visual — black toner pool with hostile telegraph ring.
class _TonerVisual extends Node2D:
	var _radius: float
	func _init(r: float) -> void:
		_radius = r
	func _draw() -> void:
		## Neongruener, saeurehaltiger Toner-Schlamm + Saeure-Kern. Warn-Ring im semantischen
		## Telegraph-Rot (SWARM-UX-03; Cyan ist HUD-Info-Farbe).
		## LOWEND-R4-03: Kein Draw-Skip (schadensrelevante DoT-Zone) — Farben skalieren mit
		## vfx_alpha, Ring-Alpha geclampt, damit der Telegraph nie unsichtbar wird.
		var vfx_alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
		var fill := PrinterJamBoss._TONER_COLOR
		fill.a *= vfx_alpha
		var core := PrinterJamBoss._TONER_CORE_COLOR
		core.a *= vfx_alpha
		draw_circle(Vector2.ZERO, _radius, fill)
		draw_circle(Vector2.ZERO, _radius * 0.6, core)
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 24, Color(UITheme.TELEGRAPH_HOSTILE_RING, maxf(0.7 * vfx_alpha, 0.3)), 2.0)

func _on_died() -> void:
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()


func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)

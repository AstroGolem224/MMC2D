class_name CorruptionPuddle
extends Area2D
## Korruptions-Pfuetze — geworfen von der Corruption-Bombe (Die Korruption, Biom 09).
## Aetzender Datenmuell: persistente Bodenzone (DoT + leichter Slow), violett pulsierend.
## Vorbild: kantine_pfuetze.gd (Slow ueber stats.move_speed, DoT ueber den Player-Pfad).
## Textur: tkff_glitchzone.png (eine der Zone-Texturen aus assets/weapons/zones/).
##
## "Dauerhaft" pragmatisch interpretiert: lange Lifetime + harter Cap im spawnenden Boss
## (P1 fuehrt _puddles, friert die aelteste bei MAX_PUDDLES) — sonst flutet die Arena.

const LIFETIME: float = 12.0
const DOT_TICK: float = 0.5
const DOT_PER_SECOND: float = 14.0
## Multiplikativer Slow: stats.move_speed *= (1 - SLOW_FRACTION) beim Eintritt.
const SLOW_FRACTION: float = 0.20
const RADIUS: float = 70.0
const TINT: Color = Color(0.6, 0.1, 0.95, 1.0)

var _lifetime: float = 0.0
var _dot_timer: float = 0.0
var _redraw_accum: float = 0.0
var _pulse: float = 0.0
var _expiring: bool = false
var _slowed: Array[Node] = []
var _sprite: Sprite2D = null
var _base_scale: Vector2 = Vector2.ONE


func _ready() -> void:
	## Lesbarer Name fuer die Death-Screen-Attribution (RunManager.last_damage_source).
	name = "Korruptions-Pfuetze"
	z_as_relative = false
	z_index = -4095
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		var shape := CircleShape2D.new()
		shape.radius = RADIUS
		col.shape = shape
	collision_layer = 0
	collision_mask = 2  # Player-Body-Layer: Player-CharacterBody2D ist auf collision_layer=2
	                    # (NICHT 1 — wie kantine_pfuetze; das trifft den Player nie, da 1 & 2 == 0)
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_sprite = get_node_or_null("Sprite") as Sprite2D
	if _sprite:
		_sprite.modulate = Color(TINT.r, TINT.g, TINT.b, 0.5)
		## Auto-Scale auf den Trefferradius (unabhaengig von der Quell-Texturgroesse).
		if _sprite.texture:
			var tw := float(_sprite.texture.get_width())
			if tw > 0.0:
				_base_scale = Vector2.ONE * (RADIUS * 2.0 / tw)
				_sprite.scale = _base_scale


func _exit_tree() -> void:
	_restore_all_slowed()


func _process(delta: float) -> void:
	if _expiring:
		return
	_lifetime += delta
	if _lifetime >= LIFETIME:
		_expire()
		return
	_dot_timer += delta
	if _dot_timer >= DOT_TICK and not _slowed.is_empty():
		_dot_timer = 0.0
		_apply_dot()
	## Violettes Pulsieren — Alpha + leichte Skala. Redraw/Update auf ~20 Hz gedrosselt.
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_pulse += _redraw_accum * 3.0
		_redraw_accum = 0.0
		if _sprite:
			var fade := clampf(1.0 - (_lifetime / LIFETIME) * 0.5, 0.12, 1.0)
			var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
			var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
			if reduced_motion:
				_sprite.modulate.a = 0.45 * fade * vfx_scale
				_sprite.scale = _base_scale
			else:
				_sprite.modulate.a = (0.45 + 0.12 * sin(_pulse)) * fade * vfx_scale
				_sprite.scale = _base_scale * (1.0 + 0.05 * sin(_pulse))


func _apply_dot() -> void:
	if not CoopManager.should_simulate():
		return
	var dmg := DOT_PER_SECOND * DOT_TICK
	for body_raw: Variant in _slowed.duplicate():
		if is_instance_valid(body_raw) and body_raw is Node and EnemyBase.is_live_player(body_raw as Node) and (body_raw as Node).has_method("take_damage"):
			## is_dot=true — Tick erzeugt keine I-Frames/Hurt-State (vgl. kantine_pfuetze).
			(body_raw as Node).take_damage(dmg, self, true)


func _on_body_entered(body: Variant) -> void:
	if _expiring or not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not (body is Node) or not EnemyBase.is_live_player(body):
		return
	var b := body as Node
	if not b.is_in_group("player") or _slowed.has(b):
		return
	_slowed.append(b)
	_modify_speed(b, 1.0 - SLOW_FRACTION)


func _on_body_exited(body: Variant) -> void:
	if not is_instance_valid(body):
		var live: Array[Node] = []
		for existing_raw: Variant in _slowed:
			if is_instance_valid(existing_raw) and existing_raw is Node:
				live.append(existing_raw as Node)
		_slowed = live
		return
	if not (body is Node):
		return
	var b := body as Node
	if not _slowed.has(b):
		return
	_slowed.erase(b)
	_modify_speed(b, 1.0 / (1.0 - SLOW_FRACTION))


## Multiplikativ auf stats.move_speed (stacking-sicher: Eintritt *factor, Verlassen /factor).
## Der Player-Body kennt keinen eigenen Slow-Slot — der Slow MUSS ueber stats laufen.
func _modify_speed(body: Node, factor: float) -> void:
	if not is_instance_valid(body):
		return
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= factor


func _restore_all_slowed() -> void:
	for body_raw: Variant in _slowed:
		if is_instance_valid(body_raw) and body_raw is Node:
			_modify_speed(body_raw as Node, 1.0 / (1.0 - SLOW_FRACTION))
	_slowed.clear()


func _expire() -> void:
	if _expiring:
		return
	_expiring = true
	set_process(false)
	set_deferred("monitoring", false)
	_restore_all_slowed()
	if _sprite:
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)
	else:
		queue_free()

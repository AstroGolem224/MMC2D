class_name PingProjectile
extends Projectile
## Ping-Projektil: Markiert Gegner. Beam-Sprite streckt sich von Abschusspos bis zum Projektil.
## Null-Synergie: +20% DMG auf bereits markierte Ziele.

var is_null_player: bool = false
const MARK_BONUS: float = 1.20
const _MARKED_DATA := preload("res://resources/status_effects/marked_status.tres")

const _MAX_PULSE_RADIUS: float = 12.0
const _PULSE_SPEED: float = 28.0
const _CYAN := Color(0.1, 0.9, 1.0, 1.0)

var _pulse_radius: float = 0.0
var _origin: Vector2 = Vector2.ZERO
var _hit_entities: Array = []


func launch(direction: Vector2, dmg: float, spd: float = -1.0, pierce: int = 0, split: int = 0, proj_scene: PackedScene = null, is_crit: bool = false) -> void:
	_origin = global_position
	super.launch(direction, dmg, spd, pierce, split, proj_scene, is_crit)


## PERF-204: eigener Flugzustand zurücksetzen (Pool-Reuse). _hit_entities würde sonst
## "schon getroffen" für ALLE alten Ziele tragen → recyceltes Ping-Projektil ignoriert Treffer.
func _reset_flight_state() -> void:
	_hit_entities.clear()
	_pulse_radius = 0.0
	_origin = global_position
	is_null_player = false


func _process(delta: float) -> void:
	_pulse_radius += _PULSE_SPEED * delta
	if _pulse_radius >= _MAX_PULSE_RADIUS:
		_pulse_radius = 0.0
	queue_redraw()


func _draw() -> void:
	# Sonar-Puls als Glow-Ring am Projektilkopf
	var alpha := 1.0 - (_pulse_radius / _MAX_PULSE_RADIUS)
	if alpha > 0.0:
		draw_arc(Vector2.ZERO, _pulse_radius, 0.0, TAU, 20, Color(0.1, 0.9, 1.0, alpha * 0.9), 1.5)
	# Kleiner Kern
	draw_circle(Vector2.ZERO, 2.5, _CYAN)


func _on_area_entered(area: Area2D) -> void:
	if _hit or not CoopManager.should_simulate():
		return
	if area is Hurtbox:
		if (area as Hurtbox).is_player:
			return
		if area in _hit_entities:
			return
		_hit_entities.append(area)
		var hurtbox := area as Hurtbox
		var target_node := hurtbox.get_parent()
		var hit_dmg := damage
		if is_null_player and is_instance_valid(target_node):
			if target_node.has_method("has_status"):
				if bool(target_node.call("has_status", StatusEffectData.StatusType.MARKED)):
					hit_dmg *= MARK_BONUS
			else:
				var sc: Variant = target_node.get("_status_component")
				if is_instance_valid(sc):
					var active: Variant = sc.get("_active")
					if active is Dictionary and StatusEffectData.StatusType.MARKED in (active as Dictionary):
						hit_dmg *= MARK_BONUS
		var dir := (hurtbox.global_position - global_position).normalized()
		hurtbox.receive_hit(hit_dmg, knockback_force, dir, self, _is_crit)
		if is_instance_valid(target_node) and target_node.has_method("apply_status"):
			target_node.apply_status(_MARKED_DATA, self)
		var _cat: int = int(target_node.get("enemy_category")) if is_instance_valid(target_node) and target_node.get("enemy_category") != null else -1
		_spawn_impact(_cat)
		hit_enemy.emit(global_position)
		if split_count > 0 and randf() < SPLIT_TRIGGER_CHANCE:
			_spawn_splits(hurtbox)
		if pierce_remaining <= 0:
			_hit = true
			_despawn()  # PERF-204: Pool statt queue_free
		else:
			pierce_remaining -= 1

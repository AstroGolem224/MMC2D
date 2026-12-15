extends State
## Clipboard Karen Support — Hält Abstand zum Player, heilt nahegelegene Gegner.
## Flieht wenn Player zu nah kommt. Heilt alle 3s einen verwundeten Gegner in Reichweite.

var _enemy: EnemyBase
var _heal_timer: float = 0.0
var _heal_cooldown: float = 3.0
var _heal_amount: float = 15.0
var _heal_range: float = 200.0
var _flee_range: float = 150.0  # Wenn Player näher als das → fliehen
var _preferred_range: float = 250.0  # Ideale Distanz zum Player
## BUG-32: Dauer-Telegraph, damit der Spieler den Heiler erkennt und zuerst fokussiert.
var _aura: Line2D = null


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy and _enemy.enemy_data:
		_heal_cooldown = _enemy.enemy_data.attack_cooldown
		_heal_range = _enemy.enemy_data.attack_range
	_spawn_healer_aura()


func exit() -> void:
	if is_instance_valid(_aura):
		_aura.queue_free()
	_aura = null


## BUG-32: Pulsierender grüner Ring unter Karen — markiert sie dauerhaft als Heiler,
## auch zwischen den Heal-Ticks. Ohne diesen Marker wirkt die (unsichtbare) Heilung
## benachbarter Gegner wie "Anschießen heilt den Mob".
func _spawn_healer_aura() -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	if is_instance_valid(_aura):
		_aura.queue_free()
	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(0.2, 1.0, 0.4, 0.6)
	ring.z_index = -1
	var pts := PackedVector2Array()
	var segments := 24
	var radius := 34.0
	for i in range(segments + 1):  # +1 schließt den Kreis
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	ring.points = pts
	_enemy.add_child(ring)
	_aura = ring
	var tw := _enemy.create_tween()
	tw.set_loops()
	tw.tween_property(ring, "scale", Vector2(1.18, 1.18), 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 0.35, 0.8)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 1.0, 0.8)


func physics_update(delta: float) -> void:
	if not _enemy:
		return

	var dist_sq := _enemy.get_distance_squared_to_player()
	var dir := _enemy.get_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 70.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier

	# Bewegung: Abstand halten
	if dist_sq < _flee_range * _flee_range:
		# Fliehen!
		_enemy.velocity = -dir * speed * 1.3 + _enemy.knockback_velocity
	elif dist_sq > _preferred_range * _preferred_range:
		# Näher kommen (aber nicht zu nah) — Hindernisse per Flow-Field umgehen
		var nav_dir := _enemy.get_navigation_direction_to_player()
		_enemy.velocity = nav_dir * speed * 0.5 + _enemy.knockback_velocity
	else:
		# Ideale Distanz — leicht kreisen
		var perp := Vector2(-dir.y, dir.x)
		_enemy.velocity = perp * speed * 0.4 + _enemy.knockback_velocity

	_enemy.move_and_slide()

	# Heal-Timer
	_heal_timer += delta
	if _heal_timer >= _heal_cooldown:
		_heal_timer = 0.0
		_try_heal_nearby()


func _try_heal_nearby() -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	var enemies := EnemyQueryCache.get_enemies()
	var best_target: EnemyBase = null
	var lowest_hp_ratio: float = 1.0

	for e: Node in enemies:
		if e == _enemy or not is_instance_valid(e) or not e is EnemyBase:
			continue
		var target := e as EnemyBase
		if not target.health_component:
			continue
		var dist_sq := _enemy.global_position.distance_squared_to(target.global_position)
		if dist_sq > _heal_range * _heal_range:
			continue
		var ratio := target.health_component.get_hp_percent()
		if ratio < 1.0 and ratio < lowest_hp_ratio:
			lowest_hp_ratio = ratio
			best_target = target

	if best_target and best_target.health_component:
		best_target.health_component.heal(_heal_amount)
		_show_heal_effect(best_target)


func _show_heal_effect(target: Node2D) -> void:
	# BUG-32: Deutlich kräftigerer Heal-Flash — der geheilte Gegner leuchtet stark grün.
	var sprite: Node = (target as EnemyBase).sprite if target is EnemyBase else null
	if sprite:
		sprite.modulate = Color(0.3, 2.2, 0.3, 1.0)
		# Am Ziel verankern, nicht am Healer — sonst bleibt das Sprite gruen,
		# wenn Karen waehrend des Flashes stirbt (Tween wird mit ihr gekillt).
		var tween_flash := target.create_tween()
		tween_flash.tween_property(sprite, "modulate", Color.WHITE, 0.45)
	# BUG-32: Auffälliger Heal-Beam von Karen zum Ziel — breite Glow-Linie + heller Kern,
	# bleibt kurz stehen bevor er ausblendet, damit die Kausalkette sichtbar wird.
	var glow := Line2D.new()
	glow.width = 7.0
	glow.default_color = Color(0.2, 1.0, 0.4, 0.35)
	glow.points = PackedVector2Array([_enemy.global_position, target.global_position])
	glow.z_index = 50
	if not SceneHelper.spawn_into_scene(_enemy.get_tree(), glow):
		return
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.6, 1.0, 0.7, 0.95)
	line.points = PackedVector2Array([_enemy.global_position, target.global_position])
	line.z_index = 51
	if not SceneHelper.spawn_into_scene(_enemy.get_tree(), line):
		glow.queue_free()
		return
	# Tween am Glow verankern, NICHT am Healer: stirbt Karen im Fade-Fenster,
	# wuerde ein _enemy-gebundener Tween gekillt und beide Lines blieben dauerhaft stehen.
	var tween := glow.create_tween()
	tween.tween_interval(0.15)
	tween.tween_property(glow, "modulate:a", 0.0, 0.5)
	tween.parallel().tween_property(line, "modulate:a", 0.0, 0.5)
	tween.tween_callback(glow.queue_free)
	tween.tween_callback(func() -> void:
		if is_instance_valid(line):
			line.queue_free()
	)

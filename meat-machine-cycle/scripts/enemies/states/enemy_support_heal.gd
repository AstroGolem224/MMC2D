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
var _heal_range_sq: float = 40000.0
var _flee_range_sq: float = 22500.0
var _preferred_range_sq: float = 62500.0
var _base_speed: float = 70.0
var _is_boss: bool = false
## BUG-32: Dauer-Telegraph, damit der Spieler den Heiler erkennt und zuerst fokussiert.
var _aura: Line2D = null


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy:
		_is_boss = _enemy.is_in_group(&"boss")
		if _enemy.enemy_data:
			_heal_cooldown = _enemy.enemy_data.attack_cooldown
			_heal_range = _enemy.enemy_data.attack_range
			_base_speed = _enemy.enemy_data.move_speed
		else:
			_base_speed = 70.0
	_heal_range_sq = _heal_range * _heal_range
	_flee_range_sq = _flee_range * _flee_range
	_preferred_range_sq = _preferred_range * _preferred_range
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
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	# Bind pulse tween to ring so exit() -> ring.queue_free() automatically kills the loop tween.
	var tw := ring.create_tween()
	tw.set_loops()
	tw.tween_property(ring, "scale", Vector2(1.18, 1.18), 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 0.35, 0.8)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(ring, "modulate:a", 1.0, 0.8)


func physics_update(delta: float) -> void:
	if not _enemy:
		return

	# Heal timer still advances at 60 Hz even during offscreen movement LOD.
	_heal_timer += delta
	if _heal_timer >= _heal_cooldown:
		_heal_timer = 0.0
		_try_heal_nearby()

	var kb := _enemy.knockback_velocity
	var offscreen_lod := (not _is_boss) and (not _enemy.is_on_screen_cached()) and kb == Vector2.ZERO
	if offscreen_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return

	if _enemy.is_target_stealthed():
		if kb != Vector2.ZERO:
			_enemy.move_with_fast_path(kb, delta, _is_boss)
		else:
			_enemy.velocity = Vector2.ZERO
		return

	var dist_sq := _enemy.get_distance_squared_to_player()
	var speed: float = _base_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	var base_vel: Vector2

	# Bewegung: Abstand halten
	if dist_sq < _flee_range_sq:
		# Fliehen!
		var dir := _enemy.get_direction_to_player()
		base_vel = -dir * speed * 1.3 + kb
	elif dist_sq > _preferred_range_sq:
		# Näher kommen (aber nicht zu nah) — Hindernisse per Flow-Field umgehen
		var nav_dir := _enemy.get_navigation_direction_to_player(dist_sq)
		base_vel = nav_dir * speed * 0.5 + kb
	else:
		# Ideale Distanz — leicht kreisen
		var dir := _enemy.get_direction_to_player()
		var perp := Vector2(-dir.y, dir.x)
		base_vel = perp * speed * 0.4 + kb

	if offscreen_lod:
		_enemy.move_with_fast_path(base_vel * 2.0, delta, _is_boss)
		_enemy.velocity = base_vel
	else:
		_enemy.move_with_fast_path(base_vel, delta, _is_boss)


func _try_heal_nearby() -> void:
	if not _enemy or not is_instance_valid(_enemy):
		return
	var enemies := EnemyQueryCache.get_enemies()
	var best_target: EnemyBase = null
	var lowest_hp_ratio: float = 1.0
	var my_pos := _enemy.global_position

	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or e_raw == _enemy or not (e_raw is EnemyBase):
			continue
		var target := e_raw as EnemyBase
		if not target.health_component:
			continue
		var dist_sq := my_pos.distance_squared_to(target.global_position)
		if dist_sq > _heal_range_sq:
			continue
		var ratio := target.health_component.get_hp_percent()
		if ratio < 1.0 and ratio < lowest_hp_ratio:
			lowest_hp_ratio = ratio
			best_target = target

	if best_target and best_target.health_component:
		best_target.health_component.heal(_heal_amount)
		_show_heal_effect(best_target)


func _show_heal_effect(target: Node2D) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var rm: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	# BUG-32: Deutlich kräftigerer Heal-Flash — der geheilte Gegner leuchtet stark grün.
	var sprite: Node = (target as EnemyBase).sprite if target is EnemyBase else null
	if is_instance_valid(sprite) and not rm:
		sprite.modulate = Color(0.3, 2.2, 0.3, 1.0)
		# Am Ziel verankern, nicht am Healer — sonst bleibt das Sprite gruen,
		# wenn Karen waehrend des Flashes stirbt (Tween wird mit ihr gekillt).
		var tween_flash := target.create_tween()
		tween_flash.tween_property(sprite, "modulate", Color.WHITE, 0.45)
	# BUG-32: Auffälliger Heal-Beam von Karen zum Ziel — breite Glow-Linie + heller Kern,
	# bleibt kurz stehen bevor er ausblendet, damit die Kausalkette sichtbar wird.
	var glow := Line2D.new()
	glow.width = 7.0
	glow.default_color = Color(0.2, 1.0, 0.4, 0.35 * vfx_a)
	glow.points = PackedVector2Array([_enemy.global_position, target.global_position])
	glow.z_index = 50
	if not SceneHelper.spawn_into_scene(_enemy.get_tree(), glow):
		return
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.6, 1.0, 0.7, 0.95 * vfx_a)
	line.points = PackedVector2Array([_enemy.global_position, target.global_position])
	line.z_index = 51
	if not SceneHelper.spawn_into_scene(_enemy.get_tree(), line):
		glow.queue_free()
		return
	# Tween am Glow verankern, NICHT am Healer: stirbt Karen im Fade-Fenster,
	# wuerde ein _enemy-gebundener Tween gekillt und beide Lines blieben dauerhaft stehen.
	var tween := glow.create_tween()
	tween.tween_interval(0.15)
	if rm:
		tween.tween_interval(0.35)
	else:
		tween.tween_property(glow, "modulate:a", 0.0, 0.5)
		tween.parallel().tween_property(line, "modulate:a", 0.0, 0.5)
	tween.tween_callback(glow.queue_free)
	tween.tween_callback(func() -> void:
		if is_instance_valid(line):
			line.queue_free()
	)

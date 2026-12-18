## ft_elite_server_parasit.gd
## Elite "Server-Parasit" (Biom 07, Support/Aura).
## Flesh-Tether: zieht organische Fleisch-Kabel zu bis zu 3 Trash-Mobs in der
## Naehe. Angebundene Gegner leuchten rot und sind absolut unverwundbar
## (Hurtbox.invincible). Stirbt der Parasit, reissen die Kabel und alle zuvor
## geschuetzten Gegner werden 1.5s gestunnt.

class_name FtEliteServerParasit
extends EnemyBase

const MAX_TETHERS: int = 3
const TETHER_RANGE: float = 340.0
const RETARGET_INTERVAL: float = 0.5
const BREAK_STUN_DURATION: float = 1.5
const TETHER_COLOR := Color(0.85, 0.2, 0.25, 0.85)
const TETHER_WIDTH: float = 5.0
const TETHER_SEGMENTS: int = 8
const PROTECTED_TINT := Color(1.7, 0.35, 0.35, 1.0)

## tethered enemy -> Line2D (Kabel)
var _tethers: Dictionary = {}
var _retarget_timer: float = 0.0
var _wobble_phase: float = 0.0
var _tether_pts: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	super._ready()
	_tether_pts.resize(TETHER_SEGMENTS + 1)


func _process(delta: float) -> void:
	super._process(delta)
	_wobble_phase = fmod(_wobble_phase + delta * 3.0, TAU)
	if not CoopManager._active or is_multiplayer_authority():
		_retarget_timer -= delta
		if _retarget_timer <= 0.0:
			_retarget_timer = RETARGET_INTERVAL
			_update_tether_targets()
	_update_tether_visuals()


func _update_tether_targets() -> void:
	var break_sq := (TETHER_RANGE * 1.15) * (TETHER_RANGE * 1.15)
	# Tote/entfernte/zu weit weg gelaufene Ziele loesen
	for enemy in _tethers.keys():
		if not is_instance_valid(enemy):
			_drop_dead_tether(enemy)
		elif enemy.global_position.distance_squared_to(global_position) > break_sq:
			_release_tether(enemy, false)
	# Freie Slots mit naechsten Trash-Mobs fuellen
	var free_slots := MAX_TETHERS - _tethers.size()
	if free_slots <= 0:
		return
	var range_sq := TETHER_RANGE * TETHER_RANGE
	var enemies: Array = EnemyQueryCache.get_enemy_nodes_2d() if EnemyQueryCache else get_tree().get_nodes_in_group("enemy")
	var candidates: Array = []
	for enemy in enemies:
		if enemy == self or _tethers.has(enemy):
			continue
		if not is_instance_valid(enemy) or not (enemy is EnemyBase):
			continue
		var eb := enemy as EnemyBase
		# Nur Trash: keine Bosse, keine anderen Elites
		if eb.is_in_group("boss") or (eb.enemy_data and eb.enemy_data.is_elite):
			continue
		var dist_sq := eb.global_position.distance_squared_to(global_position)
		if dist_sq <= range_sq:
			candidates.append({"enemy": eb, "dist": dist_sq})
	candidates.sort_custom(func(a, b): return a["dist"] < b["dist"])
	for i in range(mini(free_slots, candidates.size())):
		_attach_tether(candidates[i]["enemy"])


func _attach_tether(enemy: EnemyBase) -> void:
	if _tethers.has(enemy):
		return
	var tether_count: int = int(enemy.get_meta(&"_flesh_tether_count", 0)) + 1
	enemy.set_meta(&"_flesh_tether_count", tether_count)
	if enemy.hurtbox:
		enemy.hurtbox.invincible = true
	if enemy.sprite:
		enemy.sprite.modulate = PROTECTED_TINT
	var cable := Line2D.new()
	cable.width = TETHER_WIDTH
	cable.default_color = TETHER_COLOR
	cable.joint_mode = Line2D.LINE_JOINT_ROUND
	cable.begin_cap_mode = Line2D.LINE_CAP_ROUND
	cable.end_cap_mode = Line2D.LINE_CAP_ROUND
	cable.z_as_relative = false
	cable.z_index = -10
	add_child(cable)
	_tethers[enemy] = cable


## Freed-Instanzen aus dem Dict raeumen (keine typisierte Param-Pruefung moeglich).
func _drop_dead_tether(enemy: Variant) -> void:
	var cable: Line2D = _tethers.get(enemy)
	_tethers.erase(enemy)
	if cable and is_instance_valid(cable):
		cable.queue_free()


## stun_on_release=true beim Parasit-Tod (Strafe-Stun), false bei normalem Loesen.
func _release_tether(enemy: Node, stun_on_release: bool) -> void:
	if not is_instance_valid(enemy):
		_drop_dead_tether(enemy)
		return
	if not _tethers.has(enemy):
		return
	var cable: Line2D = _tethers.get(enemy)
	_tethers.erase(enemy)
	if cable and is_instance_valid(cable):
		cable.queue_free()
	if not is_instance_valid(enemy):
		return
	var eb := enemy as EnemyBase
	var remaining: int = maxi(0, int(eb.get_meta(&"_flesh_tether_count", 1)) - 1)
	if remaining > 0:
		eb.set_meta(&"_flesh_tether_count", remaining)
	else:
		if eb.has_meta(&"_flesh_tether_count"):
			eb.remove_meta(&"_flesh_tether_count")
		if eb.hurtbox:
			eb.hurtbox.invincible = false
		if eb.sprite:
			var restored_tint := Color.WHITE
			if eb._status_component != null and is_instance_valid(eb._status_component) and eb._status_component.has_method("get_current_tint"):
				restored_tint = eb._status_component.get_current_tint()
			eb.sprite.modulate = restored_tint
	if stun_on_release:
		eb.stun(BREAK_STUN_DURATION)


func _update_tether_visuals() -> void:
	if _tether_pts.size() != TETHER_SEGMENTS + 1:
		_tether_pts.resize(TETHER_SEGMENTS + 1)
	for enemy in _tethers:
		var cable: Line2D = _tethers[enemy]
		if not is_instance_valid(enemy) or not is_instance_valid(cable):
			continue
		# Tint jeden Frame reapplyen — _flash_white-Tweens anderer Quellen
		# wuerden den Schutz-Glow sonst auf WHITE zuruecksetzen.
		if enemy.sprite:
			enemy.sprite.modulate = PROTECTED_TINT
		var target_local: Vector2 = to_local(enemy.global_position)
		var normal := target_local.normalized().orthogonal()
		for i in range(TETHER_SEGMENTS + 1):
			var t := float(i) / float(TETHER_SEGMENTS)
			var p := target_local * t
			# Organisches Haengen + Wobble: Sinus-Sag quer zur Kabelrichtung
			var sag := sin(t * PI) * (8.0 + 4.0 * sin(_wobble_phase + t * TAU))
			_tether_pts[i] = p + normal * sag + Vector2(0.0, sin(t * PI) * 6.0)
		cable.points = _tether_pts


func _on_died() -> void:
	# Kabel reissen: alle geschuetzten Gegner verlieren Invuln + Strafe-Stun
	for enemy in _tethers.keys():
		if is_instance_valid(enemy):
			_release_tether(enemy, true)
		else:
			_drop_dead_tether(enemy)
	super._on_died()


func _exit_tree() -> void:
	# Sicherheitsnetz: nie Gegner mit haengender Unverwundbarkeit zuruecklassen
	for enemy in _tethers.keys():
		if is_instance_valid(enemy):
			_release_tether(enemy, false)
		else:
			_drop_dead_tether(enemy)
	super._exit_tree()

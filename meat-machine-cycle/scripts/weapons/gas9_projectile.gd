class_name Gas9Projectile
extends Area2D
## GAS-9 Schrot-Pellet — lila Nebel-Puff, spawnt Gas9Cloud bei Impact/Reichweite.

const _CLOUD    := preload("res://scenes/weapons/gas9_cloud.tscn")
const _NEBEL1   := preload("res://assets/vfx/nebel1.png")
const _PELLET_TEX := preload("res://assets/weapons/sliced_projectiles/p2_matrix_a/wpn_proj_gas9_geld.png")

const LILA := Color(0.72, 0.08, 1.0, 0.85)

var is_player_projectile: bool = true
var _owner_player: Node = null
var _direction : Vector2 = Vector2.RIGHT
var _speed     : float   = 420.0
var _damage    : float   = 15.0
var _range     : float   = 180.0
var _traveled  : float   = 0.0
var _hit       : bool    = false
var _is_crit   : bool    = false
var _pierce_remaining: int = 0
var _hit_rids  : Dictionary = {}
var _status_effect: StatusEffectData = null
var _status_chance: float = 0.0


func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask  = (1 << 4) | 1
	## Projektile rendern immer ueber allen anderen Objekten
	z_as_relative = false
	z_index = 4096
	monitoring = true
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	var spr := Sprite2D.new()
	spr.texture = _PELLET_TEX
	spr.scale = Vector2.ONE * (34.0 / float(_PELLET_TEX.get_width()))
	add_child(spr)
	modulate.a = clampf(SettingsManager.get_vfx_alpha(), 0.05, 1.0) if SettingsManager else 1.0
	if SettingsManager:
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)


func launch(direction: Vector2, dmg: float, spd: float = -1.0,
		pierce: int = 0, _split: int = 0, _proj: PackedScene = null, is_crit: bool = false) -> void:
	_direction = direction.normalized()
	_damage    = dmg
	_pierce_remaining = maxi(0, pierce)
	_is_crit   = is_crit
	_hit_rids.clear()
	if spd > 0.0:
		_speed = spd
	rotation = _direction.angle()


func set_status(effect: StatusEffectData, chance: float) -> void:
	_status_effect = effect
	_status_chance = chance


func apply_size_scale(sc: float) -> void:
	for child in get_children():
		if child is Sprite2D:
			(child as Sprite2D).scale *= sc


func _on_vfx_alpha_changed(a: float) -> void:
	modulate.a = clampf(a, 0.05, 1.0)


## STAB-101: SettingsManager (Autoload) ueberlebt dieses Projektil — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func _physics_process(delta: float) -> void:
	if _hit:
		return
	var move := _direction * _speed * delta
	global_position += move
	_traveled += move.length()
	if _traveled >= _range:
		_explode()


func _on_area_entered(area: Area2D) -> void:
	if _hit or not CoopManager.should_simulate():
		return
	if area is Hurtbox and not (area as Hurtbox).is_player:
		var iid := area.get_instance_id()
		if iid in _hit_rids:
			return
		_hit_rids[iid] = true
		var hurtbox := area as Hurtbox
		var dir := (hurtbox.global_position - global_position).normalized()
		hurtbox.receive_hit(_damage, 30.0, dir, self, _is_crit)
		if _status_effect and _status_chance > 0.0 and randf() <= _status_chance:
			var enemy := hurtbox.get_parent()
			if is_instance_valid(enemy) and enemy.has_method("apply_status"):
				enemy.apply_status(_status_effect, self)
		if _pierce_remaining <= 0:
			_hit = true
			_explode()
		else:
			_pierce_remaining -= 1


func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	if body.is_in_group("map_wall"):
		_hit = true
		_explode()


func _explode() -> void:
	if not is_inside_tree():
		return
	_hit = true
	if not CoopManager.should_simulate():
		queue_free()
		return
	var cloud: Gas9Cloud = _CLOUD.instantiate()
	cloud._owner_player = _owner_player if is_instance_valid(_owner_player) else null
	var spawn_pos := global_position
	var dmg := _damage * 0.4
	# R3-STAB-01: Szenenwechsel-sicher; deferred bleibt (Aufruf aus Physik-Callback) ohne Orphan-Leak.
	var scn := get_tree().current_scene
	if not is_instance_valid(scn):
		cloud.queue_free()
		queue_free()
		return
	var attach_cloud := func() -> void:
		if is_instance_valid(scn) and scn.is_inside_tree() and is_instance_valid(cloud):
			scn.add_child(cloud)
			cloud.global_position = spawn_pos
			cloud.setup(dmg)
		elif is_instance_valid(cloud):
			cloud.queue_free()
	attach_cloud.call_deferred()
	queue_free()


## GAS-9 nutzt jetzt das gas9_geld-Sprite (in _ready) statt prozeduralem Blob.

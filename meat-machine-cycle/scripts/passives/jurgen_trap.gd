class_name JurgenTrap
extends Area2D
## Juergen Falle: 15 DMG + SLOWED bei erstem Kontakt. Danach selbst zerstoeren.

const DMG: float = 15.0

const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")

## Koop-Client-Replikat: rein visuell, keine Schadenslogik (Host ist autoritativ).
## Wird über init_props in wave_arena_main._rpc_spawn_effect VOR _ready gesetzt.
var is_player_projectile: bool = true
var visual_only: bool = false
var _owner_player: Node = null

const _DEFAULT_PULSE_SPEED: float = 2.5

var _triggered: bool = false
var _ring_mat: ShaderMaterial = null
var _ring_spr: Sprite2D = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 16
	# Koop-Client-Replikat (visual_only): keine Kollision/kein Schaden — der Host ist
	# autoritativ und macht den Schaden auf seiner eigenen Falle.
	if visual_only:
		monitoring = false
	else:
		monitoring = true
		area_entered.connect(_on_area_entered)
	_ring_spr = get_node_or_null("RingSprite") as Sprite2D
	if _ring_spr:
		_sync_vfx_alpha()
		if SettingsManager and SettingsManager.has_signal(&"vfx_alpha_changed"):
			if not SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
				SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)
		if _ring_spr.material is ShaderMaterial:
			_ring_mat = (_ring_spr.material as ShaderMaterial).duplicate() as ShaderMaterial
			_ring_spr.material = _ring_mat
			_sync_reduced_motion()
			if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
				if not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
					SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	# Falle nach 30s automatisch entfernen (child Timer wird bei fruehem Trigger/Free mit aufgeraeumt).
	var lifetime := Timer.new()
	lifetime.one_shot = true
	lifetime.wait_time = 30.0
	lifetime.timeout.connect(queue_free)
	add_child(lifetime)
	lifetime.start()


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	if SettingsManager and SettingsManager.has_signal(&"vfx_alpha_changed"):
		if SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
			SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func _on_reduced_motion_changed(_enabled: bool) -> void:
	_sync_reduced_motion()


func _on_vfx_alpha_changed(_alpha: float) -> void:
	_sync_vfx_alpha()


func _sync_vfx_alpha() -> void:
	if not is_instance_valid(_ring_spr):
		return
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	_ring_spr.modulate.a = vfx_scale


func _sync_reduced_motion() -> void:
	if _ring_mat == null:
		return
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	_ring_mat.set_shader_parameter("pulse_speed", 0.0 if reduced else _DEFAULT_PULSE_SPEED)


func _on_area_entered(area: Area2D) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if is_instance_valid(area) and (area is Hurtbox) and not (area as Hurtbox).is_player:
		_trigger(area.get_parent(), area as Hurtbox)


func _trigger(target: Node, hurtbox: Hurtbox) -> void:
	if _triggered or not is_instance_valid(target) or not is_instance_valid(hurtbox):
		return
	_triggered = true
	# Hurtbox kommt bereits typgeprüft aus _on_area_entered — kein erneuter
	# Namens-Lookup (schlug bei Multi-Segment-Gegnern/Boss-Teilen still fehl).
	hurtbox.receive_hit(DMG, 0.0, Vector2.ZERO, self)
	if is_instance_valid(target) and target.has_method("apply_status") and _SLOWED_DATA:
		target.apply_status(_SLOWED_DATA, self)
	queue_free()

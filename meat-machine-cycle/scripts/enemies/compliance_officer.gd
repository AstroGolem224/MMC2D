class_name ComplianceOfficer
extends TribunalMember
## HR-Tribunal: Compliance Officer — sein Ueberleben schuetzt die anderen (50% DR via Boss).
## Optik (GDD): umgibt sich mit einer pulsierenden, dunkelblauen Schutzkuppel. Die Kuppel
## erlischt im Down-State (= genau dann faellt auch die DR auf die anderen Mitglieder).

var _dome: Node2D = null


func _ready() -> void:
	super._ready()
	_dome = _ComplianceDome.new()
	_dome.z_index = -1
	add_child(_dome)


func _enter_dead_state() -> void:
	super._enter_dead_state()
	if _dome and is_instance_valid(_dome):
		_dome.set_active(false)


func revive(hp_pct: float) -> void:
	super.revive(hp_pct)
	if _dome and is_instance_valid(_dome):
		_dome.set_active(true)


## Pulsierende, dunkelblaue Schutzkuppel.
class _ComplianceDome extends Node2D:
	const RADIUS: float = 34.0
	var _tw: Tween = null
	func _ready() -> void:
		if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
				and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
		_sync_pulse()
	func _exit_tree() -> void:
		if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") \
				and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
		_kill_pulse()
	func _on_reduced_motion_changed(_enabled: bool) -> void:
		_sync_pulse()
	func set_active(active: bool) -> void:
		visible = active
		_sync_pulse()
	func _kill_pulse() -> void:
		if _tw and _tw.is_valid():
			_tw.kill()
		_tw = null
		scale = Vector2.ONE
	func _sync_pulse() -> void:
		_kill_pulse()
		if not visible or not is_inside_tree():
			return
		if SettingsManager and SettingsManager.get_reduced_motion():
			return
		_tw = create_tween().set_loops()
		_tw.tween_property(self, "scale", Vector2.ONE * 1.12, 0.8).set_trans(Tween.TRANS_SINE)
		_tw.tween_property(self, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	func _draw() -> void:
		draw_circle(Vector2.ZERO, RADIUS, Color(0.06, 0.12, 0.45, 0.28))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, Color(0.25, 0.45, 1.0, 0.7), 2.0)

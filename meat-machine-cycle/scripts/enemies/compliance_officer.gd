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
		_dome.visible = false


func revive(hp_pct: float) -> void:
	super.revive(hp_pct)
	if _dome and is_instance_valid(_dome):
		_dome.visible = true


## Pulsierende, dunkelblaue Schutzkuppel.
class _ComplianceDome extends Node2D:
	const RADIUS: float = 34.0
	func _ready() -> void:
		if SettingsManager and SettingsManager.get_reduced_motion():
			return
		var tw := create_tween().set_loops()
		tw.tween_property(self, "scale", Vector2.ONE * 1.12, 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE)
	func _draw() -> void:
		draw_circle(Vector2.ZERO, RADIUS, Color(0.06, 0.12, 0.45, 0.28))
		draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 32, Color(0.25, 0.45, 1.0, 0.7), 2.0)

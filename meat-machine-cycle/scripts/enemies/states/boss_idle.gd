extends State
## Boss-Idle: CEO-Mech entdeckt Spieler sofort (kein Detection-Range-Gating).

var _enemy: EnemyBase


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	_enemy.velocity = _enemy.knockback_velocity
	_enemy.move_and_slide()
	# Boss startet sofort den Chase — kein Verstecken
	if _enemy.target and is_instance_valid(_enemy.target):
		finished.emit("Chase", {})

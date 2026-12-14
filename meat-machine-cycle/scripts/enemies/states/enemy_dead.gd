extends State
## Gegner stirbt.

func enter(_previous_state_path: String, _data := {}) -> void:
	var enemy := character as EnemyBase
	if enemy:
		enemy._on_died()

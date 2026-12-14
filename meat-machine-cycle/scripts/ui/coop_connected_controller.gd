## Koop-Bestätigungs-Szene (M0): beweist den host-getriggerten synchronen Load.
## Bewusst RunManager-FREI — kein Charakter-/Biom-/Arena-State nötig. Der echte
## Arena-Run-Start inkl. Run-State-Replikation kommt erst in M1+.
extends Control

@onready var _info: Label = $Panel/VBox/InfoLabel
@onready var _back_btn: Button = $Panel/VBox/BackButton

func _ready() -> void:
	_back_btn.pressed.connect(_on_back)
	if CoopManager.is_host():
		# Clientseitige Peer-Liste ist erst M1 — Host zeigt die Spielerzahl.
		_info.text = "Spieler: %d" % CoopManager.player_count()
	else:
		_info.text = "Verbunden mit Host"

func _on_back() -> void:
	CoopManager.leave()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

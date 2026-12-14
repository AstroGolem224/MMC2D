extends SceneTree
## Minimales Skript für Headless-CLI-Tests.
## Start: godot --path <projekt> --headless -s res://scripts/tools/headless_test.gd

func _init() -> void:
	print("headless_test.gd: OK")
	quit(0)

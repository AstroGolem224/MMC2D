extends Node2D
## Repro: 2 CEO-Mechs spawnen, Mech A toeten, beobachten ob Mech B despawnt.
## Laufen lassen: godot --headless --path . res://tests/manual/repro_ceo_despawn.tscn

const CEO := preload("res://scenes/enemies/01_office/ceo_mech.tscn")


func _ready() -> void:
	await get_tree().process_frame
	var a: Node = CEO.instantiate()
	var b: Node = CEO.instantiate()
	add_child(a)
	add_child(b)
	(a as Node2D).global_position = Vector2(100, 100)
	(b as Node2D).global_position = Vector2(500, 100)
	for i in 5:
		await get_tree().process_frame
	print("vor Kill:  A valid=%s  B valid=%s  B in_tree=%s  boss_group=%d" % [
		is_instance_valid(a), is_instance_valid(b),
		is_instance_valid(b) and b.is_inside_tree(),
		get_tree().get_nodes_in_group("boss").size()])
	var hc: HealthComponent = a.get_node("HealthComponent")
	hc.take_damage(999999.0)
	for i in 10:
		await get_tree().process_frame
	var b_ok := is_instance_valid(b) and b.is_inside_tree()
	print("nach Kill: A valid=%s  B valid=%s  B in_tree=%s  boss_group=%d" % [
		is_instance_valid(a), is_instance_valid(b), b_ok,
		get_tree().get_nodes_in_group("boss").size()])
	if b_ok:
		# 3 Sekunden weiterlaufen lassen (Phase-/VFX-Timer), nochmal pruefen
		await get_tree().create_timer(3.0).timeout
		b_ok = is_instance_valid(b) and b.is_inside_tree()
		print("nach 3s:   B valid=%s  B in_tree=%s" % [is_instance_valid(b), b_ok])
	print("REPRO: %s" % ("B DESPAWNT" if not b_ok else "B lebt"))
	get_tree().quit(0 if b_ok else 1)

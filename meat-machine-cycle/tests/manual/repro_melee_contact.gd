extends Node
## Wegwerf-Harness: jede monitorable=false-Gegner-Szene neben den Player stellen,
## 2.5s Physik, HP-Delta messen. DAMAGE_OK/DAMAGE_ZERO pro Szene.
const SCENES := [
	"res://scenes/enemies/01_office/abteilungsleiter.tscn",
	"res://scenes/enemies/01_office/cubicle_drone.tscn",
	"res://scenes/enemies/01_office/firewall.tscn",
	"res://scenes/enemies/01_office/office_drone.tscn",
	"res://scenes/enemies/02_server_room/sr_bus_pirate.tscn",
	"res://scenes/enemies/02_server_room/sr_data_wraith.tscn",
	"res://scenes/enemies/02_server_room/sr_io_warden.tscn",
	"res://scenes/enemies/02_server_room/sr_kernel_crasher.tscn",
	"res://scenes/enemies/02_server_room/sr_stack_overflow.tscn",
	"res://scenes/enemies/03_ceo/ceo_boardroom_bouncer.tscn",
	"res://scenes/enemies/03_ceo/ceo_bodyguard.tscn",
	"res://scenes/enemies/03_ceo/ceo_corporate_espion.tscn",
	"res://scenes/enemies/03_ceo/ceo_hr_inquisitor.tscn",
	"res://scenes/enemies/03_ceo/ceo_portfolio.tscn",
	"res://scenes/enemies/03_ceo/ceo_tax_evader.tscn",
	"res://scenes/enemies/04_cafeteria/kt_butcher.tscn",
	"res://scenes/enemies/04_cafeteria/kt_chef_automaton.tscn",
	"res://scenes/enemies/04_cafeteria/kt_dish_washer.tscn",
	"res://scenes/enemies/04_cafeteria/kt_meat_grinder.tscn",
	"res://scenes/enemies/04_cafeteria/kt_microwave_mimic.tscn",
	"res://scenes/enemies/04_cafeteria/kt_spoon_striker.tscn",
	"res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_gross.tscn",
	"res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_klein.tscn",
	"res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_mittel.tscn",
]

func _ready() -> void:
	var player: Node2D = (load("res://scenes/characters/player.tscn") as PackedScene).instantiate()
	add_child(player)
	player.global_position = Vector2(500, 500)
	var hc: Node = player.get_node("HealthComponent")
	for path: String in SCENES:
		hc.current_hp = hc.max_hp
		var e: Node2D = (load(path) as PackedScene).instantiate()
		add_child(e)
		e.global_position = player.global_position + Vector2(20, 0)
		await get_tree().create_timer(2.5).timeout
		var dmg: float = hc.max_hp - hc.current_hp
		print("%s %s dmg=%.1f" % ["DAMAGE_ZERO" if dmg <= 0.0 else "DAMAGE_OK  ", path.get_file(), dmg])
		if is_instance_valid(e):
			e.queue_free()
		player.global_position = Vector2(500, 500)
		await get_tree().process_frame
	get_tree().quit(0)

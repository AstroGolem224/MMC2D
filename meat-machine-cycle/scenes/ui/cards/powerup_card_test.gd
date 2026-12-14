## Visueller Smoke-Test fuer PowerupCard.
## Spawnt drei Karten mit unterschiedlichen Rarities + eine Waffen-Karte.
## Als Main-Scene starten oder F6 im Editor.
extends Control

const POWERUP_CARD := preload("res://scenes/ui/cards/powerup_card.tscn")

func _ready() -> void:
	var container := HBoxContainer.new()
	container.anchor_right = 1.0
	container.anchor_bottom = 1.0
	container.add_theme_constant_override("separation", 16)
	add_child(container)

	# Demo-Upgrade COMMON
	var u1 := UpgradeData.new()
	u1.upgrade_id = &"bio_extraktor"
	u1.upgrade_name = "Bio-Extraktor"
	u1.description = "Jeder Kill heilt 1 HP sofort."
	u1.flavor_text = "\"Warum wegwerfen, was man braucht?\""
	u1.rarity = 0
	u1.primary_tag = 0
	_spawn(container, CardView.from_upgrade(u1))

	# Demo-Upgrade LEGENDARY
	var u2 := UpgradeData.new()
	u2.upgrade_id = &"chrome_core"
	u2.upgrade_name = "Chrome Core"
	u2.description = "Verdoppelt Ruestung und Crit-Damage. Lebt schwer, schlaegt schwerer."
	u2.flavor_text = "\"Stahl bleibt Stahl.\""
	u2.rarity = 4
	u2.primary_tag = 1
	_spawn(container, CardView.from_upgrade(u2))

	# Demo-Upgrade CURSED
	var u3 := UpgradeData.new()
	u3.upgrade_id = &"glitch_pakt"
	u3.upgrade_name = "Glitch Pakt"
	u3.description = "+30% Damage. Bei Treffer 5% Chance zu zerbrechen."
	u3.flavor_text = "\"Manche Pakte fragen nicht.\""
	u3.rarity = 5
	u3.primary_tag = 4
	u3.is_cursed = true
	_spawn(container, CardView.from_upgrade(u3))

	# Demo-Weapon
	var w := WeaponData.new()
	w.weapon_id = &"plasma_rifle"
	w.weapon_name = "Plasma Rifle"
	w.flavor_text = "\"Sauber, praezise, illegal.\""
	w.damage = 12.0
	w.fire_rate = 2.5
	w.range_distance = 400.0
	_spawn(container, CardView.from_weapon(w))

func _spawn(parent: Node, view: CardView) -> void:
	var card: Control = POWERUP_CARD.instantiate()
	card.setup(view)
	parent.add_child(card)

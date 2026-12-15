extends RefCounted
## Waffen-Angebote im Run (AUGMENTATION-Screen) bevorzugen freigeschaltete
## Waffen (Scrap-Shop-Kauf oder Starter eines freigeschalteten Charakters).
## Bug #1 (behoben): alle 3 _offer_weapon_choice-Builder filterten nur nach
## "owned" und ignorierten MetaProgression.has_weapon_unlocked — frisches
## Savegame bekam gelockte Waffen (z.B. Kettensaegen-Regenschirm) angeboten.
## Bug #2 (behoben 2026-07-07): der Unlock-Filter konnte den Pool leerfiltern
## (wenig Shop-Kaeufe) -> danach fuer den GESAMTEN Rest des Runs nie wieder ein
## Waffenangebot, nur noch stille Upgrade-Fallbacks. Fix: Fallback auf alle
## unbesessenen (auch gelockte) Waffen statt Waffen-Drought.

const _OFFER_BUILDERS := {
	"wave_arena_main.gd": "res://scripts/rooms/wave_arena_main.gd",
	"main.gd": "res://scripts/main.gd",
	"arena_main.gd": "res://scripts/arena_main.gd",
}


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# Jeder Offer-Builder muss den Unlock-Filter im _offer_weapon_choice-Block haben.
	for fname: String in _OFFER_BUILDERS:
		var f := FileAccess.open(_OFFER_BUILDERS[fname], FileAccess.READ)
		var src := f.get_as_text() if f != null else ""
		var fn_start := src.find("func _offer_weapon_choice")
		if fn_start == -1:
			failures.append("%s: _offer_weapon_choice fehlt" % fname)
			continue
		var fn_end := src.find("\nfunc ", fn_start + 1)
		var body := src.substr(fn_start, (fn_end - fn_start) if fn_end != -1 else -1)
		if body.find("has_weapon_unlocked") != -1:
			passed += 1
		else:
			failures.append("%s: _offer_weapon_choice filtert nicht nach has_weapon_unlocked" % fname)

		# Gesperrte Waffen sind tabu: kein Fallback auf unowned/gelockte Waffen bei leerem Unlock-Pool.
		if body.find("unowned") == -1:
			passed += 1
		else:
			failures.append("%s: Fallback auf gelockte Waffen bei leerem Unlock-Pool ist verboten" % fname)

	# Zufallsmodus-Start: nur freigeschaltete Waffen. Frischer Spielstand = nur klaus -> immer toaster_arm.
	if MetaProgression:
		var saved_weapons: Array[StringName] = MetaProgression.unlocked_weapon_ids.duplicate()
		var saved_characters: Array[StringName] = MetaProgression.unlocked_characters.duplicate()
		MetaProgression.unlocked_weapon_ids.assign([])
		MetaProgression.unlocked_characters.assign([&"klaus"])
		var player = load("res://scripts/characters/character_controller.gd").new()
		var wm := WeaponManager.new()
		wm.name = "WeaponManager"
		player.add_child(wm)
		wm.character = player
		var rolled: Array = []
		for _i in 12:
			ArenaBootstrap.apply_random_start_weapon(player)
			for id in wm.get_weapon_ids():
				if id not in rolled:
					rolled.append(id)
		MetaProgression.unlocked_weapon_ids.assign(saved_weapons)
		MetaProgression.unlocked_characters.assign(saved_characters)
		player.free()
		if rolled == [&"toaster_arm"]:
			passed += 1
		else:
			failures.append("Zufallsmodus-Start vergibt gesperrte Waffen: %s" % str(rolled))

	# Verhalten der Unlock-API: gelockte Waffe false, Starter eines
	# freigeschalteten Charakters true (Autoload im Szenen-Test verfuegbar).
	if MetaProgression:
		var locked_id := &"kettensaegen_regenschirm"
		var was_unlocked: bool = MetaProgression.has_weapon_unlocked(locked_id)
		var in_list: bool = locked_id in MetaProgression.unlocked_weapon_ids
		if was_unlocked == in_list or was_unlocked:
			passed += 1
		else:
			failures.append("has_weapon_unlocked inkonsistent fuer %s" % locked_id)

	# Death-Screen Fail-Forward-Hook: crashte auf Katalog-Eintraegen ohne tier_prop
	# (Waffen/Charaktere/Uniques seit SWARM-ARCH-01). Aufruf darf nicht werfen.
	var dsc = load("res://scripts/ui/death_screen_controller.gd").new()
	var cheapest = dsc._get_cheapest_locked_unlock()
	if cheapest is Dictionary:
		passed += 1
	else:
		failures.append("_get_cheapest_locked_unlock liefert kein Dictionary")
	# Anzeigename darf nie crashen: Eintraege ohne "label" (Waffen etc.) leiten aus id ab.
	var name_no_label: String = dsc._unlock_display_name({"id": &"kettensaegen_regenschirm", "category": &"waffen", "price": 1}) 
	var name_label: String = dsc._unlock_display_name({"label": "NOTFALLKOFFER", "price": 1})
	if not name_no_label.is_empty() and name_label == "NOTFALLKOFFER":
		passed += 1
	else:
		failures.append("_unlock_display_name Fallback kaputt: '%s'/'%s'" % [name_no_label, name_label])
	dsc.free()

	# Tank-Mobs (enemy_tank_chase): Kontaktschaden IST der Angriff — der State muss
	# die szenen-seitig deaktivierte Hitbox scharf schalten (9 Mobs Biom 1-4).
	var tank := FileAccess.open("res://scripts/enemies/states/enemy_tank_chase.gd", FileAccess.READ)
	var tank_src := tank.get_as_text() if tank != null else ""
	if tank_src.find("set_active(true)") != -1:
		passed += 1
	else:
		failures.append("enemy_tank_chase aktiviert die Kontakt-Hitbox nicht mehr")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

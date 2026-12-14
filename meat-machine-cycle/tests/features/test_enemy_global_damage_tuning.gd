extends RefCounted
## Globales Gegner-Schadens-Tuning (+10%, Matthias-Entscheid 2026-07-07) und die
## zentrale Kontakt-Hitbox (Playtest 20.07.26).
## Zusicherungen:
## 1. EnemyBase.GLOBAL_DAMAGE_TUNING existiert und ist > 1.0 (aktuell 1.1).
## 2. Der outgoing_damage_multiplier-Seed multipliziert das Tuning (deckt Projektile,
##    Specials und Charge-/Leap-Hitbox-States ab).
## 3. _sync_contact_hitbox speist den Kontaktschaden aus outgoing_damage_multiplier —
##    der enthaelt das Tuning UND die Run-/Biom-Multiplikatoren. Vorher stand hier nur
##    GLOBAL_DAMAGE_TUNING, wodurch enemy_damage_multiplier und biome_damage_bonus auf
##    Kontaktschaden ueberhaupt nicht wirkten.
## 4. CONTRACT: Kein Enemy-Script baut seine Kontakt-Hitbox mehr selbst via Hitbox.new().
##    Bosse muessen EnemyBase._add_boss_hitbox() nutzen — nur dort wird die Form aus der
##    Body-Collision abgeleitet und um CONTACT_HITBOX_MARGIN aufgeblasen. Hartkodierte
##    Hitboxen waren durchweg KLEINER als der Body, wodurch die Physik den Spieler
##    ausserhalb der Hitbox hielt und der Boss nie Kontaktschaden machte.
##    Ausnahme: Scripts ohne eigene Body-Collision, die eine Hitbox als Wurfgeschoss/
##    Projektil erzeugen (thrown_office_object) — siehe _PROJECTILE_EXCEPTIONS.
## 5. CONTRACT: Hitbox prueft anhaltende Ueberlappungen periodisch nach
##    (contact_tick_interval), sonst macht ein schiebender Gegner genau einen Treffer.

## Scripts, die Hitbox.new() legitim fuer ein Wurfgeschoss statt fuer Kontaktschaden nutzen.
const _PROJECTILE_EXCEPTIONS: Array[String] = ["thrown_office_object.gd"]


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var base_script: Script = load("res://scripts/enemies/enemy_base.gd")
	var consts := base_script.get_script_constant_map()
	if consts.has("GLOBAL_DAMAGE_TUNING") and float(consts["GLOBAL_DAMAGE_TUNING"]) > 1.0:
		passed += 1
	else:
		failures.append("EnemyBase.GLOBAL_DAMAGE_TUNING fehlt oder <= 1.0")

	if consts.has("CONTACT_HITBOX_MARGIN") and float(consts["CONTACT_HITBOX_MARGIN"]) > 0.0:
		passed += 1
	else:
		failures.append("EnemyBase.CONTACT_HITBOX_MARGIN fehlt oder <= 0.0")

	var base_src := base_script.source_code
	if "outgoing_damage_multiplier *= GLOBAL_DAMAGE_TUNING" in base_src:
		passed += 1
	else:
		failures.append("enemy_base: outgoing-Seed multipliziert GLOBAL_DAMAGE_TUNING nicht")
	if "enemy_data.damage_on_contact * outgoing_damage_multiplier" in base_src:
		passed += 1
	else:
		failures.append("enemy_base._sync_contact_hitbox: Kontaktschaden ohne outgoing_damage_multiplier")
	if "func _add_boss_hitbox(" in base_src:
		passed += 1
	else:
		failures.append("enemy_base: zentrale _add_boss_hitbox() fehlt")

	# Hitbox muss anhaltende Ueberlappungen nachpruefen.
	var hb_script: Script = load("res://scripts/components/hitbox.gd")
	var hb_src := hb_script.source_code
	if "contact_tick_interval" in hb_src and "get_overlapping_areas()" in hb_src:
		passed += 1
	else:
		failures.append("hitbox.gd: kein periodischer Kontakt-Tick (contact_tick_interval/get_overlapping_areas)")

	# Contract-Scan: keine handgebaute Kontakt-Hitbox mehr in Enemy-Scripts.
	var dir := DirAccess.open("res://scripts/enemies")
	if dir == null:
		failures.append("scripts/enemies nicht lesbar")
	else:
		var offenders: Array[String] = []
		var users := 0
		for f in dir.get_files():
			if not f.ends_with(".gd"):
				continue
			var fa := FileAccess.open("res://scripts/enemies/" + f, FileAccess.READ)
			if fa == null:
				continue
			var src := fa.get_as_text()
			if "_add_boss_hitbox(" in src and f != "enemy_base.gd":
				users += 1
			if f == "enemy_base.gd" or f in _PROJECTILE_EXCEPTIONS:
				continue
			if "Hitbox.new()" in src:
				offenders.append(f)
		if offenders.is_empty() and users > 0:
			passed += 1
		else:
			failures.append("Eigene Kontakt-Hitbox statt _add_boss_hitbox(): %s (Nutzer: %d)" % [str(offenders), users])

	return {"passed": passed, "failed": failures.size(), "failures": failures}

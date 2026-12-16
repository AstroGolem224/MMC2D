## Automated verification suite for MMC2D v0.4 character & boss proportions relative to Klaus.
## Ensures all 13 playable characters match Klaus (~0.94x - 1.10x visible height) and
## all 27 bosses stay cleanly within ~2.0x - 3.05x Klaus visible height.
extends Node

const CHAR_SCENES := [
	["klaus", "res://scenes/characters/player.tscn", 1.00, 1.00],
	["ingrid", "res://scenes/characters/ingrid.tscn", 0.94, 1.06],
	["carmen", "res://scenes/characters/carmen.tscn", 0.94, 1.06],
	["robert", "res://scenes/characters/robert.tscn", 0.94, 1.06],
	["roxy", "res://scenes/characters/roxy.tscn", 0.94, 1.06],
	["sabine", "res://scenes/characters/sabine.tscn", 0.94, 1.06],
	["unit_404", "res://scenes/characters/unit_404.tscn", 0.96, 1.08],
	["jurgen", "res://scenes/characters/jurgen.tscn", 0.98, 1.12],
	["dr_fleisch", "res://scenes/characters/dr_fleisch.tscn", 0.98, 1.10],
	["maxim", "res://scenes/characters/maxim.tscn", 0.92, 1.04],
	["null", "res://scenes/characters/null.tscn", 0.94, 1.06],
	["albune", "res://scenes/characters/albune.tscn", 0.96, 1.08],
	["kosta", "res://scenes/characters/kosta.tscn", 0.93, 1.04],
]

const BOSS_SCENES := [
	["printer_jam_boss", "res://scenes/enemies/01_office/printer_jam_boss.tscn", "Sprite"],
	["abteilungsleiter_boss", "res://scenes/enemies/01_office/abteilungsleiter_boss.tscn", "Sprite"],
	["ceo_mech", "res://scenes/enemies/01_office/ceo_mech.tscn", "WalkSprite"],
	["server_rack_speicher", "res://scenes/enemies/02_server_room/server_rack_speicher.tscn", "Sprite"],
	["server_rack_prozessor", "res://scenes/enemies/02_server_room/server_rack_prozessor.tscn", "Sprite"],
	["server_rack_kuehlsystem", "res://scenes/enemies/02_server_room/server_rack_kuehlsystem.tscn", "Sprite"],
	["merger_megalith_boss", "res://scenes/enemies/03_ceo/merger_megalith_boss.tscn", "Sprite"],
	["board_member_construct_boss", "res://scenes/enemies/03_ceo/board_member_construct_boss.tscn", "Sprite"],
	["reorg_committee_boss", "res://scenes/enemies/03_ceo/reorg_committee_boss.tscn", "Sprite"],
	["hr_tribunal/HRManager", "res://scenes/enemies/03_ceo/hr_tribunal.tscn", "HRManager/Sprite"],
	["hr_tribunal/ComplianceOfficer", "res://scenes/enemies/03_ceo/hr_tribunal.tscn", "ComplianceOfficer/Sprite"],
	["hr_tribunal/PerformanceReviewer", "res://scenes/enemies/03_ceo/hr_tribunal.tscn", "PerformanceReviewer/Sprite"],
	["kantine_suppentopf_boss", "res://scenes/enemies/04_cafeteria/kantine_suppentopf_boss.tscn", "Sprite2D"],
	["der_chefkoch_boss", "res://scenes/enemies/04_cafeteria/der_chefkoch_boss.tscn", "Chefkoch/Sprite"],
	["fleischwolf_ki", "res://scenes/enemies/shared/fleischwolf_ki.tscn", "Sprite"],
	["fleischwolf_ki/DamageSprite", "res://scenes/enemies/shared/fleischwolf_ki.tscn", "DamageSprite"],
	["pl_schrottgolem_boss", "res://scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn", "Sprite"],
	["pl_aktenvernichter_boss", "res://scenes/enemies/06_recycling/pl_aktenvernichter_boss.tscn", "Sprite"],
	["der_betriebsrat_boss", "res://scenes/enemies/05_fleshtek_lab/der_betriebsrat_boss.tscn", "Sprite"],
	["chief_wellbeing_officer_boss", "res://scenes/enemies/05_fleshtek_lab/chief_wellbeing_officer_boss.tscn", "Sprite"],
	["agile_transformation_boss", "res://scenes/enemies/05_fleshtek_lab/agile_transformation_boss.tscn", "Sprite"],
	["rnd_prototyp_boss", "res://scenes/enemies/07_fleshtek_outpost/rnd_prototyp_boss.tscn", "Sprite"],
	["chef_biologin_boss", "res://scenes/enemies/07_fleshtek_outpost/chef_biologin_boss.tscn", "Sprite"],
	["inkubator_boss", "res://scenes/enemies/07_fleshtek_outpost/inkubator_boss.tscn", "Sprite"],
	["der_fitnessinstruktor_boss", "res://scenes/enemies/08_gym/der_fitnessinstruktor_boss.tscn", "Fitnessinstruktor/Sprite"],
	["gewichtheber_boss", "res://scenes/enemies/08_gym/gewichtheber_boss.tscn", "Sprite"],
	["die_ago_boss/Tisch", "res://scenes/enemies/08_gym/die_ago_boss.tscn", "Tisch"],
	["server_cloud_boss_p1", "res://scenes/enemies/09_cloud/server_cloud_boss_p1.tscn", "Sprite"],
	["der_server_boss", "res://scenes/enemies/shared/der_server_boss.tscn", "Sprite"],
	["server_cloud_boss_p3", "res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn", "Sprite"],
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s" % label)
		print("  FAIL: %s" % label)


func _ready() -> void:
	await get_tree().process_frame
	var klaus_h := _measure_world_h("res://scenes/characters/player.tscn", "Sprite")
	_assert(klaus_h > 65.0 and klaus_h < 80.0, "Klaus reference visible height sane (%.1f px)" % klaus_h)

	print("-- 1) All 13 playable characters vs Klaus (%.1f px) --" % klaus_h)
	for entry in CHAR_SCENES:
		var cname: String = entry[0]
		var path: String = entry[1]
		var lo: float = entry[2]
		var hi: float = entry[3]
		var h := _measure_world_h(path, "Sprite")
		var r := h / klaus_h
		_assert(r >= lo and r <= hi, "Char %-10s visible height = %.1f px (%.2fx Klaus, expected %.2f..%.2fx)" % [cname, h, r, lo, hi])

	print("-- 2) All 27 bosses + phases within 2.0x..3.05x Klaus (%.1f..%.1f px) --" % [klaus_h * 2.0, klaus_h * 3.05])
	for entry in BOSS_SCENES:
		var bname: String = entry[0]
		var path: String = entry[1]
		var node_path: String = entry[2]
		var h := _measure_world_h(path, node_path)
		var r := h / klaus_h
		_assert(r >= 2.00 and r <= 3.05, "Boss %-32s visible height = %.1f px (%.2fx Klaus)" % [bname, h, r])

	# Verify Fleischwolf DamageSprite == Sprite scale
	var fw := (load("res://scenes/enemies/shared/fleischwolf_ki.tscn") as PackedScene).instantiate()
	var fw_s := fw.get_node("Sprite") as Sprite2D
	var fw_d := fw.get_node("DamageSprite") as Sprite2D
	_assert(fw_s != null and fw_d != null and fw_s.scale.is_equal_approx(fw_d.scale), "FleischwolfKI DamageSprite matches Sprite scale")
	fw.free()

	# Verify Chefkoch Kessel & DieAgo Aktionaere are human-proportioned (>= 1.0x Klaus)
	var kessel_h := _measure_world_h("res://scenes/enemies/04_cafeteria/der_chefkoch_boss.tscn", "Kessel/Sprite")
	_assert(kessel_h / klaus_h >= 1.10, "DerChefkoch Kessel readable size (%.2fx Klaus)" % (kessel_h / klaus_h))
	var akt_h := _measure_world_h("res://scenes/enemies/08_gym/die_ago_boss.tscn", "Aktionaer1/Sprite")
	_assert(akt_h / klaus_h >= 0.98 and akt_h / klaus_h <= 1.20, "DieAgoBoss Aktionaer matches Klaus human scale (%.2fx Klaus)" % (akt_h / klaus_h))

	print("=== ENTITY PROPORTIONS SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _measure_world_h(scene_path: String, sprite_path: String) -> float:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return 0.0
	var root := packed.instantiate()
	var sp := root.get_node_or_null(sprite_path) as Sprite2D
	if sp == null or sp.texture == null:
		root.free()
		return 0.0
	var acc_sy := 1.0
	var cur: Node = sp
	while cur != null:
		if cur is Node2D:
			acc_sy *= absf((cur as Node2D).scale.y)
		if cur == root:
			break
		cur = cur.get_parent()
	var tex := sp.texture
	var img := tex.get_image()
	var fw := int(tex.get_width() / maxi(1, sp.hframes))
	var fh := int(tex.get_height() / maxi(1, sp.vframes))
	var col := sp.frame % maxi(1, sp.hframes)
	var row := int(sp.frame / maxi(1, sp.hframes))
	var sub := img.get_region(Rect2i(col * fw, row * fh, fw, fh))
	var min_y := fh
	var max_y := -1
	for y in range(fh):
		for x in range(fw):
			if sub.get_pixel(x, y).a > 0.08:
				if y < min_y: min_y = y
				if y > max_y: max_y = y
	root.free()
	if max_y < min_y:
		return 0.0
	return float(max_y - min_y + 1) * acc_sy

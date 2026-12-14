extends RefCounted
## Autotargeting-Regression: Kegel-Waffen (Megaphon, CO2-Feuerlöscher,
## Kaffeekanne-Flammenwerfer) müssen auto_aim=true von WeaponBase erben, damit
## Auto-Aim greift, solange die Option "Manuelles Feuern" aus ist.
## Megaphon hatte einen _ready()-Override auf false — Waffe feuerte nur in
## Blickrichtung und ignorierte das Autotargeting komplett.

const _SCENES := {
	"compliance_megaphon": "res://scenes/weapons/compliance_megaphon.tscn",
	"co2_feuerloescher": "res://scenes/weapons/co2_feuerloescher.tscn",
	"kaffeekanne_flammenwerfer": "res://scenes/weapons/kaffeekanne_flammenwerfer.tscn",
}
const _SCRIPTS := {
	"megaphon_weapon.gd": "res://scripts/weapons/megaphon_weapon.gd",
	"co2_feuerloescher_weapon.gd": "res://scripts/weapons/co2_feuerloescher_weapon.gd",
	"kaffeekanne_weapon.gd": "res://scripts/weapons/kaffeekanne_weapon.gd",
}


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# Szenen-Properties: .tscn-Overrides greifen bereits bei instantiate().
	for wname: String in _SCENES:
		var w: Node = (load(_SCENES[wname]) as PackedScene).instantiate()
		if w.get("auto_aim") == true:
			passed += 1
		else:
			failures.append("%s: auto_aim != true in der Szene (Autotargeting ignoriert)" % wname)
		w.free()

	# Script-Overrides: kein hartes auto_aim=false im Code (z.B. in _ready()).
	for sname: String in _SCRIPTS:
		var f := FileAccess.open(_SCRIPTS[sname], FileAccess.READ)
		var src := f.get_as_text() if f != null else ""
		if src.find("auto_aim = false") == -1:
			passed += 1
		else:
			failures.append("%s: hartes 'auto_aim = false' übersteuert die Auto-Aim-Option" % sname)

	return {"passed": passed, "failed": failures.size(), "failures": failures}

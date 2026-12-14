## E2E-Driver (SAVE-T6): bootet das Spiel NORMAL (Autoloads live) und testet den
## vollen MetaProgression-Disk-Pfad export_save -> import_save -> reset_save, den
## die reinen --script-Tests nicht abdecken koennen. Sichert/restauriert den echten
## Save. Aufruf: godot --headless --path . res://tests/save_management/e2e_driver.tscn
extends Node

const SAVE_PATH := "user://meta_progression.save"
const BACKUP_PATH := "user://meta_progression.save.bak"
const E2E_EXPORT := "user://e2e_test_export.mmcsave"


func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	var t: Variant = f.get_as_text() if f else null
	if f: f.close()
	return t


func _restore(path: String, snap: Variant) -> void:
	if snap == null:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(snap)
			f.close()


func _ready() -> void:
	var failures: Array[String] = []
	var passed := 0

	# Snapshot des echten Saves.
	var save_snap: Variant = _read(SAVE_PATH)
	var bak_snap: Variant = _read(BACKUP_PATH)
	for p in [E2E_EXPORT, MetaProgression.PREIMPORT_BACKUP_PATH, MetaProgression.PRERESET_BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

	# 1) Export.
	MetaProgression.meat_coins = 12345
	MetaProgression.best_kills = 321
	var ex: int = MetaProgression.export_save(E2E_EXPORT)
	if ex == 0 and FileAccess.file_exists(E2E_EXPORT): passed += 1
	else: failures.append("export_save failed (code=%d, exists=%s)" % [ex, FileAccess.file_exists(E2E_EXPORT)])

	# 2) Import stellt Werte wieder her.
	MetaProgression.meat_coins = 0
	MetaProgression.best_kills = 0
	var im: int = MetaProgression.import_save(E2E_EXPORT)
	if im == 0 and MetaProgression.meat_coins == 12345 and MetaProgression.best_kills == 321: passed += 1
	else: failures.append("import_save mismatch (code=%d, coins=%d, kills=%d)" % [im, MetaProgression.meat_coins, MetaProgression.best_kills])

	# 3) Auto-Backup vor Import existiert.
	if FileAccess.file_exists(MetaProgression.PREIMPORT_BACKUP_PATH): passed += 1
	else: failures.append("pre-import backup missing")

	# 4) Fremde Datei wird abgelehnt, Save unangetastet.
	var bad := FileAccess.open("user://e2e_bad.mmcsave", FileAccess.WRITE)
	bad.store_string("not a real save file"); bad.close()
	var coins_before := MetaProgression.meat_coins
	var bad_code: int = MetaProgression.import_save("user://e2e_bad.mmcsave")
	if bad_code != 0 and MetaProgression.meat_coins == coins_before: passed += 1
	else: failures.append("bad import not rejected cleanly (code=%d)" % bad_code)
	DirAccess.remove_absolute("user://e2e_bad.mmcsave")

	# 5) Reset.
	MetaProgression.meat_coins = 9999
	MetaProgression.reset_save()
	if MetaProgression.meat_coins == 0 and FileAccess.file_exists(MetaProgression.PRERESET_BACKUP_PATH): passed += 1
	else: failures.append("reset_save failed (coins=%d)" % MetaProgression.meat_coins)

	# 6) SaveManagementPanel instanziiert & baut UI ohne Fehler.
	var panel := SaveManagementPanel.new()
	add_child(panel)
	await get_tree().process_frame
	if is_instance_valid(panel): passed += 1
	else: failures.append("SaveManagementPanel failed to instantiate")
	panel.queue_free()

	# Cleanup + Restore echter Save.
	for p in [E2E_EXPORT, MetaProgression.PREIMPORT_BACKUP_PATH, MetaProgression.PRERESET_BACKUP_PATH,
			SAVE_PATH + ".importtmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_restore(SAVE_PATH, save_snap)
	_restore(BACKUP_PATH, bak_snap)

	print("---")
	print("E2E PASS %d / FAIL %d" % [passed, failures.size()])
	for f in failures:
		print("  FAIL: %s" % f)
	get_tree().quit(1 if failures.size() > 0 else 0)

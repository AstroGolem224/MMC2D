## Tests for SidecarLoader — covers save, load, ensure (auto-create), list_dir.
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")

const TMP := "res://tests/biome_dashboard/_tmp/"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    _ensure_tmp()

    # save+load round trip
    var bd := BiomeData.new()
    bd.id = &"test_biome"
    bd.display_name = "Test Biome"
    bd.tier = "hard"
    bd.tags = PackedStringArray(["alpha", "beta"])

    var path := TMP + "test_biome.tres"
    var ok := SidecarLoader.save(bd, path)
    if not ok:
        failures.append("save returned false")
    else:
        passed += 1

    var loaded: BiomeData = SidecarLoader.load(path)
    if loaded == null:
        failures.append("load returned null")
    elif loaded.display_name == "Test Biome" and loaded.tier == "hard" and loaded.tags.size() == 2:
        passed += 1
    else:
        failures.append("round-trip data mismatch")

    # ensure() creates if absent
    var ensure_path := TMP + "ensured.tres"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(ensure_path))
    var ensured: BiomeData = SidecarLoader.ensure(ensure_path, BiomeData)
    if ensured == null:
        failures.append("ensure returned null")
    elif FileAccess.file_exists(ensure_path):
        passed += 1
    else:
        failures.append("ensure did not write file")

    # list_dir returns the two files
    var paths := SidecarLoader.list_dir(TMP)
    if paths.size() >= 2:
        passed += 1
    else:
        failures.append("list_dir returned %d, expected >= 2" % paths.size())

    _clean_tmp()
    return {"passed": passed, "failed": failures.size(), "failures": failures}


func _ensure_tmp() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))


func _clean_tmp() -> void:
    var da := DirAccess.open(TMP)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            da.remove(entry)
        entry = da.get_next()
    da.list_dir_end()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))

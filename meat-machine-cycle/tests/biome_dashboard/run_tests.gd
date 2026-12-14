## Biome Dashboard test runner. Runs all test_*.gd scripts in this directory.
## Invoke with: godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
extends SceneTree


const TEST_DIR := "res://tests/biome_dashboard/"


func _init() -> void:
    var files := _list_test_files(TEST_DIR)
    var total_passed := 0
    var total_failed := 0
    var total_runnable := 0
    var failures: Array[String] = []

    for path in files:
        var script: GDScript = load(path)
        if script == null:
            push_error("Could not load %s" % path)
            total_failed += 1
            failures.append("[%s] could not load" % path.get_file())
            continue
        var suite: Object = script.new()
        if not suite.has_method("run"):
            total_failed += 1
            failures.append("[%s] missing run()" % path.get_file())
            continue
        total_runnable += 1
        var result: Dictionary = suite.run()
        total_passed += int(result.get("passed", 0))
        total_failed += int(result.get("failed", 0))
        for f in result.get("failures", []):
            failures.append("[%s] %s" % [path.get_file(), f])

    print("---")
    print("PASS %d / FAIL %d" % [total_passed, total_failed])
    for f in failures:
        print("  FAIL: %s" % f)

    quit(1 if total_failed > 0 or total_runnable == 0 else 0)


func _list_test_files(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.begins_with("test_") and entry.ends_with(".gd"):
            out.append(dir_path + entry)
        entry = da.get_next()
    da.list_dir_end()
    return out

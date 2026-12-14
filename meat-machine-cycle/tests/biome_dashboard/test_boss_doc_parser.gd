## Tests for BossDocParser — extracts description + phases from class-level ## comment.
extends RefCounted

const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_boss.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = BossDocParser.parse(FIXTURE)

    # description: joined non-phase lines (first block up to first "Phase " line)
    var desc: String = result.get("description", "")
    if desc.find("Sample Boss") >= 0 and desc.find("two-line description") >= 0:
        passed += 1
    else:
        failures.append("description mismatch: %s" % desc)

    var phases: Array = result.get("phases", [])
    if phases.size() == 3:
        passed += 1
    else:
        failures.append("expected 3 phases, got %d" % phases.size())

    if phases.size() >= 1:
        var p1: Dictionary = phases[0]
        if String(p1.get("label", "")) == "Phase 1" \
           and String(p1.get("condition", "")).find(">50% HP") >= 0 \
           and String(p1.get("body", "")).find("Chase") >= 0 \
           and String(p1.get("body", "")).find("telegraphed lunge") >= 0:
            passed += 1
        else:
            failures.append("phase 1 parsed wrong: %s" % str(p1))

    return {"passed": passed, "failed": failures.size(), "failures": failures}

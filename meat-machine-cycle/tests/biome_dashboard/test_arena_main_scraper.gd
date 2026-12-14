## Tests for ArenaMainScraper — regex extraction of arena-main constants.
extends RefCounted

const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")

const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_arena_main.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = ArenaMainScraper.scrape(FIXTURE)

    if result.get("max_enemies", 0) == 45: passed += 1
    else: failures.append("max_enemies mismatch: %s" % result.get("max_enemies"))

    if abs(float(result.get("wave_duration", 0.0)) - 180.0) < 0.001: passed += 1
    else: failures.append("wave_duration mismatch: %s" % result.get("wave_duration"))

    if abs(float(result.get("spawn_distance_min", 0.0)) - 380.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_min mismatch: %s" % result.get("spawn_distance_min"))

    if abs(float(result.get("spawn_distance_max", 0.0)) - 560.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_max mismatch: %s" % result.get("spawn_distance_max"))

    var enemy_keys: Array = result.get("enemy_scene_keys", [])
    if enemy_keys.has("hr_manager") and enemy_keys.has("compliance_officer") and enemy_keys.size() == 2:
        passed += 1
    else:
        failures.append("enemy_scene_keys mismatch: %s" % str(enemy_keys))

    var boss_paths: Array = result.get("boss_scene_paths", [])
    if boss_paths.size() == 1 and String(boss_paths[0]).ends_with("ceo_mech.tscn"):
        passed += 1
    else:
        failures.append("boss_scene_paths mismatch: %s" % str(boss_paths))

    return {"passed": passed, "failed": failures.size(), "failures": failures}

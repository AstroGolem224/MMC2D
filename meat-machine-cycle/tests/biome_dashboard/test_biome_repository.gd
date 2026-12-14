## Tests for BiomeRepository — runs `refresh()` against the real project and asserts
## invariants (10 biomes found: 9 in scripts/rooms/ + 1 büro in scripts/).
extends RefCounted

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var repo := BiomeRepository.new()
    repo.refresh()

    if repo.biomes.size() == 10:
        passed += 1
    else:
        failures.append("expected 10 biomes, got %d (%s)" % [repo.biomes.size(), str(repo.biome_ids())])

    # Büro (MMC Biom 01) should come from EXTRA_ARENA_SCRIPTS
    var buero: Dictionary = repo.get_biome(&"buero")
    if buero.is_empty():
        failures.append("buero biome not found (EXTRA_ARENA_SCRIPTS scan broken)")
    elif String(buero.get("arena_main_script", "")).ends_with("arena_main.gd"):
        passed += 1
    else:
        failures.append("buero.arena_main_script unexpected: %s" % buero.get("arena_main_script"))

    var ceo: Dictionary = repo.get_biome(&"ceo")
    if ceo.is_empty():
        failures.append("ceo biome not found")
    else:
        if String(ceo.get("arena_main_script", "")).ends_with("ceo_arena_main.gd"):
            passed += 1
        else:
            failures.append("ceo.arena_main_script unexpected: %s" % ceo.get("arena_main_script"))
        if ceo.get("scraped", {}).has("max_enemies"):
            passed += 1
        else:
            failures.append("ceo has no scraped.max_enemies key")

    # auto-scaffold creates BiomeData for every biome
    var bd_path := "res://data/biome_dashboard/biomes/ceo.tres"
    if FileAccess.file_exists(bd_path):
        passed += 1
    else:
        failures.append("BiomeData for ceo was not auto-created at %s" % bd_path)

    # enemy catalog populated
    if repo.enemy_catalog.size() > 5:
        passed += 1
    else:
        failures.append("enemy catalog too small (%d)" % repo.enemy_catalog.size())

    return {"passed": passed, "failed": failures.size(), "failures": failures}

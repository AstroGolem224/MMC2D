## Tests for HoverNameResolver — pure name logic for asset-name-on-hover.
extends RefCounted

const Resolver := preload("res://scripts/systems/hover_name_resolver.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    # ── humanize ───────────────────────────────────────────────
    var cases := {
        "XPGem": "XP Gem",
        "cubicle_drone": "Cubicle Drone",
        "Wall@3": "Wall",
        "ScrapPickup": "Scrap Pickup",
        "bullet": "Bullet",
        "HRManager": "HR Manager",
        "Boss2Phase": "Boss 2 Phase",
        "Phase2Attack": "Phase 2 Attack",
        "": "",
        "___": "",
        "ABC": "ABC",
        "@XPGem@3": "XP Gem",
        "@BiohazardProjectile@2": "Biohazard Projectile",
        "@StaticBody2D@7": "Static Body 2 D",
    }
    for raw in cases:
        var got: String = Resolver.humanize(raw)
        if got == cases[raw]: passed += 1
        else: failures.append("humanize(%s) = '%s', expected '%s'" % [raw, got, cases[raw]])

    # ── resolve: get_display_name() hook wins ──────────────────
    var hook := preload("res://tests/biome_dashboard/fixtures/hover_double_hook.gd").new()
    if Resolver.resolve_display_name(hook) == "Hooked Name": passed += 1
    else: failures.append("hook resolve = '%s'" % Resolver.resolve_display_name(hook))
    hook.free()

    # ── resolve: enemy_data.display_name ───────────────────────
    var enemy := preload("res://tests/biome_dashboard/fixtures/hover_double_enemy.gd").new()
    if Resolver.resolve_display_name(enemy) == "Cubicle Drone": passed += 1
    else: failures.append("enemy resolve = '%s'" % Resolver.resolve_display_name(enemy))
    enemy.free()

    # ── resolve: meta display_name ─────────────────────────────
    var deco := Node.new()
    deco.name = "PlantPropA"
    deco.set_meta("display_name", "Office Plant")
    if Resolver.resolve_display_name(deco) == "Office Plant": passed += 1
    else: failures.append("meta resolve = '%s'" % Resolver.resolve_display_name(deco))
    deco.free()

    # ── resolve: humanize fallback on node.name ────────────────
    var raw_node := Node.new()
    raw_node.name = "XPGem"
    if Resolver.resolve_display_name(raw_node) == "XP Gem": passed += 1
    else: failures.append("fallback resolve = '%s'" % Resolver.resolve_display_name(raw_node))
    raw_node.free()

    # ── priority: enemy beats decoration ───────────────────────
    var e := Node.new(); e.add_to_group("enemy")
    var d := Node.new(); d.add_to_group("decoration")
    var best := Resolver.pick_best([d, e])
    if best == e: passed += 1
    else: failures.append("pick_best should pick enemy over decoration")
    e.free(); d.free()

    return {"passed": passed, "failed": failures.size(), "failures": failures}

from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def assert_contains(rel: str, needle: str) -> None:
    text = read(rel)
    assert needle in text, f"{rel} does not contain expected snippet: {needle}"


def assert_health_component_script(scene_rel: str) -> None:
    text = read(scene_rel)
    assert "res://scripts/components/health_component.gd" in text, scene_rel
    for match in re.finditer(r'\[node name="HealthComponent" type="Node" parent="[^"]*"\]', text):
        following = text[match.end() : match.end() + 120]
        assert "script = ExtResource(" in following, f"{scene_rel} HealthComponent has no script"


def test_meta_progression_persistence_hardening() -> None:
    text = read("scripts/core/meta_progression.gd")
    assert "func spend_coins(amount: int, persist: bool = true) -> bool:" in text
    assert "not spend_coins(COST, false)" in text
    assert "not spend_coins(cost, false)" in text
    assert "if lbname != board_name:\n\t\t\treturn\n\t\tif SteamManager.leaderboard_ready.is_connected" in text
    assert "var rename_err" in text and "rename_err == OK" in text
    reset_block = text[text.index("func reset_progression") : text.index("func restore_from_backup")]
    assert "save_progression()" in reset_block
    assert "DirAccess.remove_absolute" not in reset_block
    assert "if not (&\"klaus\" in unlocked_characters):" in text


def test_settings_manager_loads_safe_persistent_state() -> None:
    text = read("scripts/core/settings_manager.gd")
    assert "&\"pause\"" in text
    assert "_difficulty = clampi(int(cfg.get_value(\"settings\", \"difficulty\", Difficulty.NORMAL)), 0, Difficulty.INSANE)" in text
    assert "func _apply_hdr_2d() -> void:" in text
    assert "_apply_hdr_2d()" in text
    assert "var err := cfg.save(SAVE_PATH)" in text


def test_options_language_is_applied() -> None:
    assert_contains(
        "options/MMCOptions.gd",
        "SettingsManager.set_language(str(s.get(\"language\", \"de\")))",
    )


def test_test_runners_fail_on_failures() -> None:
    text = read("tests/biome_dashboard/run_tests.gd")
    assert "total_failed += 1" in text
    assert "total_runnable" in text
    assert "quit(1 if total_failed > 0 or total_runnable == 0 else 0)" in text
    assert_contains("test_background_enhancement.gd", "var failed := false")
    assert_contains("test_background_enhancement.gd", "quit(1 if failed else 0)")


def test_health_component_scene_contracts() -> None:
    for scene in [
        "scenes/enemies/08_gym/gym_betriebspruefer.tscn",
        "scenes/enemies/08_gym/gym_kpi_monster.tscn",
        "scenes/enemies/08_gym/die_ago_boss.tscn",
        "scenes/enemies/08_gym/der_fitnessinstruktor_boss.tscn",
    ]:
        assert_health_component_script(scene)


def test_combat_and_input_lifecycle_guards() -> None:
    assert_contains("scripts/enemies/gym_betriebspruefer.gd", "if max_hp <= 0.0:")
    for rel in ["scripts/weapons/fallakte_weapon.gd", "scripts/weapons/spreadsheet_weapon.gd"]:
        text = read(rel)
        assert "get_instance_id()" in text
        assert "_contact_timers[enemy]" not in text
    assert_contains("scripts/ui/character_select_new_controller.gd", "and not key_event.echo")


def test_hud_signal_lifecycle_is_explicit() -> None:
    text = read("hud/MMCHud.gd")
    assert "func _connect_event_bus_signal" in text
    assert "func _exit_tree() -> void:" in text
    assert "_external_connections" in text


if __name__ == "__main__":
    tests = [
        test_meta_progression_persistence_hardening,
        test_settings_manager_loads_safe_persistent_state,
        test_options_language_is_applied,
        test_test_runners_fail_on_failures,
        test_health_component_scene_contracts,
        test_combat_and_input_lifecycle_guards,
        test_hud_signal_lifecycle_is_explicit,
    ]
    failures: list[str] = []
    for test in tests:
        try:
            test()
        except AssertionError as exc:
            failures.append(f"{test.__name__}: {exc}")
    if failures:
        print(f"FAIL {len(failures)} / PASS {len(tests) - len(failures)}")
        for failure in failures:
            print(f"  {failure}")
        raise SystemExit(1)
    print(f"PASS {len(tests)} / FAIL 0")

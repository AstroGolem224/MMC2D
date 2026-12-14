from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def assert_contains(rel: str, needle: str) -> None:
    text = read(rel)
    assert needle in text, f"{rel} missing expected snippet: {needle}"


def test_damage_modifier_pipeline_exists() -> None:
    assert_contains("scripts/core/event_bus.gd", "signal player_enemy_damage_context(enemy: Node, context: Dictionary)")
    assert_contains("scripts/upgrades/upgrade_effect_base.gd", "func modify_enemy_damage(_context: Dictionary) -> void:")
    manager = read("scripts/upgrades/upgrade_manager.gd")
    assert "EventBus.player_enemy_damage_context.connect(_forward_enemy_damage_context)" in manager
    assert "func _forward_enemy_damage_context(_enemy: Node, context: Dictionary) -> void:" in manager
    assert "effect.modify_enemy_damage(context)" in manager
    enemy_base = read("scripts/enemies/enemy_base.gd")
    assert "var damage_context := {" in enemy_base
    assert "EventBus.player_enemy_damage_context.emit(self, damage_context)" in enemy_base
    assert "effective_dmg = float(damage_context.get(\"damage\", effective_dmg))" in enemy_base
    assert "if effective_dmg > 0.0 and _is_player_damage_source(_source):" in enemy_base
    assert "var is_player_projectile = source.get(\"is_player_projectile\")" in enemy_base
    assert "if is_player_projectile is bool and bool(is_player_projectile):" in enemy_base


def test_404_is_legendary_glitch_upgrade() -> None:
    manager = read("scripts/upgrades/upgrade_manager.gd")
    start = manager.index('_create_upgrade(&"404_not_found"')
    block = manager[start : start + 260]
    assert "UpgradeData.Rarity.LEGENDARY" in block
    assert "UpgradeData.Tag.GLITCH" in block


def test_glitch_404_effect_is_pre_damage_and_juiced() -> None:
    text = read("scripts/upgrades/effects/glitch_404_effect.gd")
    for snippet in [
        "const TRIGGER_EVERY: int = 4",
        "const MISS_DAMAGE: float = 0.0",
        "const JACKPOT_DAMAGE_MULTIPLIER: float = 4.0",
        "const IMPACT_FREEZE_DURATION: float = 0.05",
        "const JACKPOT_SHAKE_AMPLITUDE_PX: float = 12.0",
        "const JACKPOT_SHAKE_DURATION: float = 0.3",
        "const MUSIC_DUCK_DB: float = -12.0",
        "const MUSIC_DUCK_DURATION: float = 0.5",
        "func modify_enemy_damage(context: Dictionary) -> void:",
        "_hit_counter += 1",
        "_hit_counter = 0",
        "context[\"damage\"] = MISS_DAMAGE",
        "context[\"damage\"] = original_damage * JACKPOT_DAMAGE_MULTIPLIER",
        "DamageNumber.spawn_custom",
        "SfxConnector.play(\"slot_machine_win\"",
        "SfxConnector.play(\"error_bzzzt\"",
        "Engine.time_scale = 0.0",
        "create_timer(IMPACT_FREEZE_DURATION, true, false, true)",
        "AudioServer.set_bus_volume_db(music_bus, _music_duck_restore_db + MUSIC_DUCK_DB)",
    ]:
        assert snippet in text, f"glitch_404_effect.gd missing {snippet}"
    assert "var _music_duck_count: int = 0" in text
    assert "_music_duck_count += 1" in text
    assert "_music_duck_count = maxi(0, _music_duck_count - 1)" in text
    assert "AudioServer.set_bus_volume_db(music_bus, _music_duck_restore_db)" in text
    assert "func on_player_hit" not in text
    assert "_deal_bonus_damage" not in text


def test_damage_number_supports_custom_404_feedback() -> None:
    text = read("scripts/ui/damage_number.gd")
    assert "static func spawn_custom(" in text
    assert "glitch_jitter" in text
    assert "Tween.TRANS_BACK" in text
    assert "font_outline_color" in text


def test_sfx_aliases_are_exposed() -> None:
    sfx = read("scripts/core/sfx_manager.gd")
    assert "const _SFX_ALIASES" in sfx
    for key in ["slot_machine_win", "error_bzzzt", "server_rumble"]:
        assert f'"{key}"' in sfx
    connector = read("scripts/core/sfx_connector.gd")
    assert "func play(sound_name: String" in connector
    assert "SFX.play(sound_name" in connector


def test_404_card_glitch_ui_wiring() -> None:
    shader = read("assets/shaders/card_glitch.gdshader")
    assert "uniform float glitch_intensity" in shader
    assert "glitch_intensity" in shader
    ui = read("scripts/ui/upgrade_selection_controller.gd")
    for snippet in [
        "const GLITCH_404_ID: StringName = &\"404_not_found\"",
        "const CARD_GLITCH_SPIKE_INTERVAL: float = 1.5",
        "const CARD_GLITCH_SPIKE_DURATION: float = 0.1",
        "const CARD_GLITCH_SPIKE_INTENSITY: float = 0.8",
        "_install_404_card_glitch(index)",
        "mat.set_shader_parameter(\"glitch_intensity\", 0.0)",
        "mat.set_shader_parameter(\"glitch_intensity\", CARD_GLITCH_SPIKE_INTENSITY)",
        "mat.set_shader_parameter(\"glitch_intensity\", 0.0)",
        "SfxConnector.play(\"server_rumble\"",
    ]:
        assert snippet in ui, f"upgrade_selection_controller.gd missing {snippet}"


def test_usb_grenade_hits_are_player_damage_sources() -> None:
    assert_contains("scripts/weapons/usb_granate_projectile.gd", "@export var is_player_projectile: bool = true")


if __name__ == "__main__":
    tests = [
        test_damage_modifier_pipeline_exists,
        test_404_is_legendary_glitch_upgrade,
        test_glitch_404_effect_is_pre_damage_and_juiced,
        test_damage_number_supports_custom_404_feedback,
        test_sfx_aliases_are_exposed,
        test_404_card_glitch_ui_wiring,
        test_usb_grenade_hits_are_player_damage_sources,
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

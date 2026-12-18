"""Statische Source-Asserts fuer Swarm-Audit-Fixes (Batch comp-vfx, 2026-06-11).

SWARM-BUG-57: OVERCLOCKED darf nicht ueber den generischen damage_bonus-Pfad
auf incoming_damage_multiplier addiert/revertiert werden — der Bonus wird
ausschliesslich beim Konsum in enemy_base verrechnet. Sonst: Double-Dip beim
konsumierenden Treffer + permanenter +25%-Leak nach consume_overclocked().

SWARM-BUG-67/68: Freed-Guards nach SceneTreeTimer-awaits in VFX-Coroutinen
(Pattern wie impact_vfx.gd) — sonst Zugriff auf freed self bei Szenenwechsel.

Run: python -m pytest tests/swarm_comp_vfx_regressions.py -v
"""
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_overclocked_excluded_from_generic_damage_bonus() -> None:
    text = read("scripts/components/status_effect_component.gd")
    # Apply-, Stack-, Expiry- und _exit_tree-Pfad muessen OVERCLOCKED ausnehmen.
    occurrences = text.count("stype != StatusEffectData.StatusType.OVERCLOCKED")
    assert occurrences >= 4, (
        f"expected >=4 OVERCLOCKED exclusions on damage_bonus paths, found {occurrences}"
    )
    # Kein nacktes generisches Apply mehr ohne Ausnahme-Bedingung.
    assert "if data.damage_bonus > 0.0:\n\t\t\t_enemy.incoming_damage_multiplier += data.damage_bonus" not in text


def test_chain_lightning_runner_has_freed_guard_after_await() -> None:
    text = read("scripts/vfx/chain_lightning_runner.gd")
    idx = text.index("await get_tree().create_timer(HOP_DELAY).timeout")
    after = text[idx : idx + 400]
    assert "if not is_instance_valid(self):" in after
    assert "if not is_inside_tree():" in after


def test_stack_overflow_cube_has_freed_guard_after_await() -> None:
    text = read("scripts/vfx/stack_overflow_cube_vfx.gd")
    if "await " not in text and "create_timer(" not in text:
        assert "create_tween()" in text
        assert "tween_callback(queue_free)" in text
        return
    assert "if not tree:" in text
    idx = text.index("await tree.create_timer(_HOLD_TIME).timeout")
    after = text[idx : idx + 400]
    assert "if not is_instance_valid(self):" in after
    assert "if not is_inside_tree()" in after


if __name__ == "__main__":
    tests = [
        test_overclocked_excluded_from_generic_damage_bonus,
        test_chain_lightning_runner_has_freed_guard_after_await,
        test_stack_overflow_cube_has_freed_guard_after_await,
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

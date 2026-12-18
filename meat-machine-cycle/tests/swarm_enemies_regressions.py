"""Statische Source-Asserts fuer Swarm-Audit-Fixes (Batch enemies, 2026-06-11).

SWARM-BUG-12: gym_perf_zone braucht Membership-Guard in _on_body_exited —
sonst doppelter Buff-Entzug beim Zonen-Ablauf (permanenter Spieler-Slow).

SWARM-BUG-14: TribunalMember muss die StateMachine im Dead-State pausieren
und bei revive()/force_die() wieder aktivieren.

SWARM-BUG-33: ds_integritaet braucht is_instance_valid-Guard vor dem
is-Operator auf EnemyQueryCache-Eintraegen (stale Refs = Crash-Klasse).

SWARM-BUG-34: Aura-/Speaker-Buff-Entzug muss symmetrisch zum Apply sein
(plain -=, KEIN maxf(1.0)-Clamp — der loescht aktive SLOWED-Debuffs).

SWARM-BUG-35: Revisions-Loop darf den Charge-Timer nur bei tatsaechlichem
Kandidaten-Wechsel resetten, nicht bei jedem Kill im Radius.

SWARM-BUG-36: Gym-Roster muss super._physics_process(delta) aufrufen
(Knockback-Decay) und knockback_velocity in die Bewegung addieren.

SWARM-BUG-37: KPI-Monster darf die geteilte enemy_data-Resource nicht
mutieren und nicht RunManager-Multiplikatoren stompen.

SWARM-BUG-40: Schrott-Raeuber-Singleton-Counter nur dekrementieren, wenn
diese Instanz inkrementiert hat; Tod droppt XP-Gems + Meatcoins.

SWARM-BUG-41: Toner-Pfuetze slowt den Spieler ueber stats.move_speed
(Player-Body hat KEIN move_speed_multiplier).

SWARM-BUG-42: Suicide-Explosion markiert health_component.is_dead und
deaktiviert die Hurtbox vor den Drops (Death-Race = doppelte Drops).

SWARM-BUG-43: Heal-Beam-Tween am VFX-Node verankern, nicht am Healer —
sonst bleiben die Line2D dauerhaft stehen, wenn der Healer stirbt.

SWARM-UX-01: enemy_base uebergibt last_hit_was_crit an DamageNumber.spawn.

SWARM-UX-02: Kantinen-Pfuetze schadet ueber body.take_damage(dmg, self)
(player_damaged-Feedback + Death-Screen-Attribution).

Run: python -m pytest tests/swarm_enemies_regressions.py -v
"""
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

GYM_ROSTER = [
    "scripts/enemies/gy_cardio_zombie.gd",
    "scripts/enemies/gy_crossfit_fanatic.gd",
    "scripts/enemies/gy_lockerroom_brute.gd",
    "scripts/enemies/gy_treadmill_victim.gd",
    "scripts/enemies/gy_weight_lifter.gd",
    "scripts/enemies/gy_yoga_weirdo.gd",
    "scripts/enemies/gym_betriebspruefer.gd",
    "scripts/enemies/gym_kpi_monster.gd",
    "scripts/enemies/gym_spinning_klasse.gd",
    "scripts/enemies/gym_protein_shaker.gd",
    "scripts/enemies/gym_personal_trainer.gd",
]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_bug12_perf_zone_body_exited_membership_guard() -> None:
    text = read("scripts/enemies/gym_perf_zone.gd")
    idx = text.index("func _on_body_exited")
    block = text[idx : text.index("func ", idx + 10)]
    assert "if body not in _buffed_bodies:" in block
    assert block.index("if body not in _buffed_bodies:") < block.index("_apply_buff(body, false)")


def test_bug14_tribunal_member_pauses_state_machine() -> None:
    text = read("scripts/enemies/tribunal_member.gd")
    assert "_set_state_machine_active(false)" in text.split("func revive")[0]
    revive = text[text.index("func revive") :]
    assert "_set_state_machine_active(true)" in revive
    force_die = text[text.index("func force_die") :]
    assert "_set_state_machine_active(true)" in force_die
    helper = text[text.index("func _set_state_machine_active") :]
    assert "set_physics_process(active)" in helper
    assert "set_process(active)" in helper


def test_bug33_ds_integritaet_freed_guard_on_cache_loop() -> None:
    text = read("scripts/enemies/ds_integritaet.gd")
    assert "if not is_instance_valid(node) or node == self or not node is EnemyBase:" in text


def test_bug34_no_maxf_clamp_on_buff_removal() -> None:
    pm = read("scripts/enemies/ft_projektmanager.gd")
    assert "maxf(1.0, e.move_speed_multiplier" not in pm
    assert "maxf(1.0, e.outgoing_damage_multiplier" not in pm
    assert "e.move_speed_multiplier -= AURA_SPEED_BONUS" in pm
    member = read("scripts/enemies/betriebsrat_member.gd")
    assert "maxf(1.0, move_speed_multiplier" not in member
    assert "move_speed_multiplier -= _speaker_speed_bonus" in member


def test_bug35_charge_timer_reset_only_on_candidate_change() -> None:
    text = read("scripts/enemies/ft_revisions_loop.gd")
    idx = text.index('if _best_candidate.is_empty() or hp > _best_candidate.get("max_hp", 0.0):')
    block = text[idx : idx + 500]
    # Reset muss INNERHALB des if-Blocks liegen (doppelt eingerueckt).
    assert "\t\t_charge_timer = 0.0" in block
    assert "\n\t_charge_timer = 0.0" not in text[idx : text.index("func _trigger_reanimate")]


def test_bug36_gym_roster_respects_knockback() -> None:
    for rel in GYM_ROSTER:
        text = read(rel)
        assert "super._physics_process(delta)" in text, f"{rel}: missing super() call"
        assert "knockback_velocity" in text, f"{rel}: knockback_velocity not applied"


def test_bug37_kpi_monster_does_not_mutate_shared_resources() -> None:
    text = read("scripts/enemies/gym_kpi_monster.gd")
    assert "enemy_data.move_speed = " not in text
    assert "health_component.max_hp = " not in text
    assert "_base_outgoing * q.damage_mult" in text
    assert "health_component.set_max_hp(" in text and "* hp_mult" in text
    assert "_move_speed * move_speed_multiplier" in text


def test_bug40_schrott_raeuber_counter_and_drops() -> None:
    text = read("scripts/enemies/pl_schrott_raeuber.gd")
    assert "_counted = true" in text
    exit_tree = text[text.index("func _exit_tree") : text.index("func _on_died")]
    assert "if _counted:" in exit_tree
    died = text[text.index("func _on_died") :]
    assert "_drop_xp_gems()" in died
    assert "_drop_meatcoins()" in died


def test_bug41_toner_puddle_slows_via_stats_move_speed() -> None:
    text = read("scripts/enemies/pl_toner_puddle.gd")
    # Kein funktionaler Zugriff mehr auf das (am Player inexistente) Property.
    assert ".move_speed_multiplier *=" not in text
    assert ".move_speed_multiplier /=" not in text
    assert '"move_speed_multiplier" in' not in text
    assert 'body.get("stats") as CharacterStats' in text
    assert "st.move_speed *= factor" in text


def test_bug42_suicide_explosion_marks_dead_and_full_pipeline() -> None:
    text = read("scripts/enemies/states/enemy_suicide.gd")
    explode = text[text.index("func _explode") :]
    assert "_enemy.health_component.is_dead = true" in explode
    assert explode.index("is_dead = true") < explode.index("_drop_scrap()")
    assert 'set_deferred("monitorable", false)' in explode
    assert "_enemy._drop_meatcoins()" in explode
    assert "_enemy._spawn_death_vfx()" in explode
    assert "_enemy._play_death_sound()" in explode


def test_bug43_heal_beam_tween_anchored_on_vfx_node() -> None:
    text = read("scripts/enemies/states/enemy_support_heal.gd")
    effect = text[text.index("func _show_heal_effect") :]
    assert "glow.create_tween()" in effect
    assert "SceneHelper.spawn_into_scene(_enemy.get_tree(), glow)" in effect
    assert "SceneHelper.spawn_into_scene(_enemy.get_tree(), line)" in effect
    assert "is_instance_valid(line)" in effect
    # Beam-Tween darf nicht mehr am Healer haengen.
    assert "var tween := _enemy.create_tween()" not in effect


def test_ux01_enemy_base_passes_crit_flag_to_damage_number() -> None:
    text = read("scripts/enemies/enemy_base.gd")
    assert "DamageNumber.spawn(get_tree().current_scene, global_position, effective_dmg, last_hit_was_crit)" in text
    assert "effective_dmg, false)" not in text


def test_ux02_kantine_pfuetze_uses_player_damage_path() -> None:
    text = read("scripts/enemies/kantine_pfuetze.gd")
    dot = text[text.index("func _apply_dot") : text.index("func _on_body_entered")]
    # SWARM-BUG-04 (Integration): DoT-Tick laeuft ueber den Player-Pfad MIT
    # is_dot=true (drittes Argument), damit Ticks keine I-Frames blockieren.
    assert "body.take_damage(dmg, self, true)" in dot
    assert "hc.take_damage(dmg)" not in dot
    assert 'name = "Kantinen-Pfuetze"' in text


if __name__ == "__main__":
    tests = [
        test_bug12_perf_zone_body_exited_membership_guard,
        test_bug14_tribunal_member_pauses_state_machine,
        test_bug33_ds_integritaet_freed_guard_on_cache_loop,
        test_bug34_no_maxf_clamp_on_buff_removal,
        test_bug35_charge_timer_reset_only_on_candidate_change,
        test_bug36_gym_roster_respects_knockback,
        test_bug37_kpi_monster_does_not_mutate_shared_resources,
        test_bug40_schrott_raeuber_counter_and_drops,
        test_bug41_toner_puddle_slows_via_stats_move_speed,
        test_bug42_suicide_explosion_marks_dead_and_full_pipeline,
        test_bug43_heal_beam_tween_anchored_on_vfx_node,
        test_ux01_enemy_base_passes_crit_flag_to_damage_number,
        test_ux02_kantine_pfuetze_uses_player_damage_path,
    ]
    failures: list[str] = []
    for test in tests:
        try:
            test()
        except AssertionError as exc:
            failures.append(f"{test.__name__}: {exc}")
    if failures:
        for f in failures:
            print(f"FAIL {f}")
        raise SystemExit(1)
    print(f"OK — {len(tests)} swarm-enemies regressions gruen")

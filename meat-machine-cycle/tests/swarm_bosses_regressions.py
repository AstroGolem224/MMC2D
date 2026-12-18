"""Statische Source-Asserts fuer Swarm-Audit-Fixes (Batch bosses, 2026-06-11).

SWARM-BUG-01: Cloud-Bosse (Biom 9) muessen super._ready() rufen — sonst laeuft
EnemyBase._ready nie (kein Hurtbox-Wiring, kein Target, keine Phase 2).

SWARM-BUG-08: Jede *_boss*.gd, die EnemyBase erweitert, muss der Gruppe "boss"
beitreten (Meatcoin-Pinata, CONFUSED-Block, HUD-Sweeps, BossIndicator).
Node2D-Koordinatoren sind ausgenommen — deren innere EnemyBase-Bosse tragen
die Gruppe selbst.

SWARM-BUG-09/38: Slam/Steam-Angriffe brauchen Telegraph statt Instant-Schaden
auf der Spielerposition.

SWARM-BUG-13: Suppentopf darf die geteilte enemy_data-.tres nicht mutieren.

SWARM-BUG-31: Board-Member-Divide nur bei new_val > 0.0 (Overkill-Resurrect).

SWARM-BUG-32: Goldene Aktie erst NACH spawn_into_scene anwenden.

SWARM-BUG-39: Suppentopf-Movement respektiert move_speed_multiplier + FROZEN;
Charges der Paper-Lab-Bosse skalieren mit move_speed_multiplier.

SWARM-BUG-61: CEO-Mech-AoE-Ring-Tween am Ring binden, nicht am Mech.

SWARM-UX-07: Fitnessinstruktor + AGO emittieren boss_spawned/boss_hp_changed.

Run: python -m pytest tests/swarm_bosses_regressions.py -v
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


# ── SWARM-BUG-01 ──────────────────────────────────────────────────────────────

def test_cloud_bosses_call_super_ready() -> None:
    for rel in (
        "scripts/enemies/server_cloud_boss_p1.gd",
        "scripts/enemies/server_cloud_boss_p3.gd",
    ):
        text = read(rel)
        assert "super._ready()" in text, f"{rel}: missing super._ready() in _ready"


# ── SWARM-BUG-08 ──────────────────────────────────────────────────────────────

def test_every_enemybase_boss_joins_boss_group() -> None:
    missing: list[str] = []
    for path in sorted((ROOT / "scripts" / "enemies").glob("*_boss*.gd")):
        text = path.read_text(encoding="utf-8")
        if "extends EnemyBase" not in text:
            continue  # Node2D-Koordinator: innerer Boss traegt die Gruppe
        if 'add_to_group("boss")' not in text:
            missing.append(path.name)
    assert not missing, f"EnemyBase-Bosse ohne 'boss'-Gruppe: {missing}"


def test_cloud_bosses_join_boss_group() -> None:
    for rel in (
        "scripts/enemies/server_cloud_boss_p1.gd",
        "scripts/enemies/server_cloud_boss_p3.gd",
    ):
        assert 'add_to_group("boss")' in read(rel), f"{rel}: missing boss group"


# ── SWARM-BUG-09 ──────────────────────────────────────────────────────────────

def test_gewichtheber_slam_is_telegraphed() -> None:
    text = read("scripts/enemies/gewichtheber_boss.gd")
    assert "SLAM_TELEGRAPH" in text
    assert "_do_slam_telegraphed" in text
    assert "_aoe_damage_at" in text, "SLAM_RADIUS-AoE am Slam-Punkt fehlt"
    # Kein Instant-Shockwave mehr direkt in _do_slam ohne Telegraph-Coroutine.
    assert "await get_tree().create_timer(SLAM_TELEGRAPH).timeout" in text


# ── SWARM-BUG-13 ──────────────────────────────────────────────────────────────

def test_suppentopf_duplicates_shared_enemy_data() -> None:
    text = read("scripts/enemies/kantine_suppentopf_boss.gd")
    assert "enemy_data = enemy_data.duplicate()" in text
    assert "_base_move_speed" in text
    # Keine multiplikative Mutation mehr (Drift ueber Spawns/Runs).
    assert "enemy_data.move_speed *=" not in text


# ── SWARM-BUG-31 ──────────────────────────────────────────────────────────────

def test_board_member_divide_guard_against_overkill() -> None:
    text = read("scripts/enemies/board_member_construct_boss.gd")
    assert "new_val > 0.0 and pct <= PHASE2_HP_PCT" in text, (
        "Divide-Trigger braucht new_val>0-Guard (Overkill-Resurrect)"
    )


# ── SWARM-BUG-32 ──────────────────────────────────────────────────────────────

def test_goldene_aktie_applied_after_spawn() -> None:
    text = read("scripts/enemies/die_ago_boss.gd")
    spawn_idx = text.index("EnemyBase.spawn_into_scene(get_tree(), sub)")
    apply_idx = text.index("sub.outgoing_damage_multiplier *= _inherit_dmg_mult")
    assert apply_idx > spawn_idx, (
        "Goldene Aktie muss NACH spawn_into_scene angewendet werden, "
        "sonst ueberschreibt EnemyBase._ready den Buff"
    )
    assert "hc.set_max_hp(new_max" in text and "GOLDENE_AKTIE_HP_MULT" in text


# ── SWARM-BUG-38 ──────────────────────────────────────────────────────────────

def test_suppentopf_steam_is_telegraphed() -> None:
    text = read("scripts/enemies/kantine_suppentopf_boss.gd")
    assert "STEAM_TELEGRAPH" in text
    assert "_steam_strike" in text
    assert "_spawn_warning_ring" in text
    assert "await get_tree().create_timer(STEAM_TELEGRAPH).timeout" in text
    # Schaden ueber die Spieler-Pipeline statt HealthComponent direkt.
    assert "target.take_damage(dmg, self)" in text


# ── SWARM-BUG-39 ──────────────────────────────────────────────────────────────

def test_suppentopf_respects_slow_and_frozen() -> None:
    text = read("scripts/enemies/kantine_suppentopf_boss.gd")
    assert "enemy_data.move_speed * move_speed_multiplier" in text
    assert "StatusEffectData.StatusType.FROZEN" in text


def test_paper_lab_charges_respect_move_speed_multiplier() -> None:
    golem = read("scripts/enemies/pl_schrottgolem_boss.gd")
    assert "_charge_dir * CHARGE_SPEED * move_speed_multiplier" in golem
    akte = read("scripts/enemies/pl_aktenvernichter_boss.gd")
    assert "_charge_dir * CHARGE_SPEED_P3 * move_speed_multiplier" in akte


# ── SWARM-BUG-61 ──────────────────────────────────────────────────────────────

def test_ceo_mech_ring_tween_bound_to_ring() -> None:
    text = read("scripts/enemies/ceo_mech.gd")
    func_idx = text.index("func _spawn_aoe_ring")
    body = text[func_idx:text.index("\nfunc ", func_idx + 1)]
    assert "ring.create_tween()" in body, (
        "AoE-Ring-Tween muss am Ring haengen, sonst leakt der Ring bei Boss-Tod"
    )


# ── SWARM-UX-07 ──────────────────────────────────────────────────────────────

def test_gym_boss_waves_emit_boss_spawned() -> None:
    instruktor = read("scripts/enemies/der_fitnessinstruktor_boss.gd")
    assert "EventBus.boss_spawned.emit" in instruktor
    assert "EventBus.boss_hp_changed.emit" in instruktor
    ago = read("scripts/enemies/die_ago_boss.gd")
    assert "EventBus.boss_spawned.emit" in ago
    assert "EventBus.boss_hp_changed.emit" in ago
    assert "_on_aktionaer_hp_changed" in ago, "aggregierte AGO-HP-Bar fehlt"

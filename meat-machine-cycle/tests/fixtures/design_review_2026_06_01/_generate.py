#!/usr/bin/env python3
"""Generiert die Baseline-Fixtures fuer GD-REV-2026-06-01 (P0.2).
Quelle der Konstanten:
  SettingsManager.DIFFICULTY_MULT = [0.675, 0.9, 1.35, 1.8]   (intern/analyst/manager/exec)
  RunManager.BALANCE_ENEMY_THREAT_MULT = 0.9
  arena_scale = 1.0 + arena_index * 0.25
  HP-Faktor (RunManager.enemy_hp_multiplier) = arena_scale * diff_mult * 1.2 * 0.9
  Damage (arena_main)  = arena_scale * diff_mult * 3.2 * 0.9
  Damage (wave_arena)  = diff_mult
  COIN_GAIN_MULTIPLIER = 1.5
Lauf:  python3 _generate.py
"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
DIFFS = [("intern", 0.675), ("analyst", 0.9), ("manager", 1.35), ("exec", 1.8)]
THREAT = 0.9
BASE_THREAT = 1.2
ARENAS = [0, 4, 8]


def write(name, obj):
    with open(os.path.join(HERE, name), "w") as f:
        json.dump(obj, f, indent=2, ensure_ascii=False)
    print("wrote", name)


# ── 1. Artefaktpreise (ADR-1: angezeigte UI-Werte sind autoritativ) ──────────
artefakt_prices = {
    "_note": "UI-Werte sind autoritativ (ADR-1). ui == buy == refund pro Artefakt.",
    "artefakte": [
        {"id": "notfallkoffer",      "ui_price": 750,  "buy_price": 750,  "refund": 750,
         "buy_price_pre_fix": 1500, "refund_pre_fix": 1500},
        {"id": "sicherheitsausweis", "ui_price": 875,  "buy_price": 875,  "refund": 875,
         "buy_price_pre_fix": 1750, "refund_pre_fix": 1750},
        {"id": "ueberstunden_chip",  "ui_price": 1125, "buy_price": 1125, "refund": 1125,
         "buy_price_pre_fix": 2250, "refund_pre_fix": 2250},
        {"id": "magnet_implantat",   "ui_price": 1250, "buy_price": 1250, "refund": 1250,
         "buy_price_pre_fix": 2500, "refund_pre_fix": 2500},
    ],
}
write("artefakt_prices.json", artefakt_prices)

# ── 2. Difficulty-Matrix (ADR-2) ────────────────────────────────────────────
rows = []
for arena in ARENAS:
    arena_scale = 1.0 + arena * 0.25
    for dname, dmult in DIFFS:
        hp_mult = arena_scale * dmult * BASE_THREAT * THREAT  # = enemy_hp_multiplier
        rows.append({
            "arena_index": arena,
            "arena_scale": round(arena_scale, 4),
            "difficulty": dname,
            "diff_mult": dmult,
            "enemy_hp_multiplier": round(hp_mult, 6),
            # HP-Faktor relativ zur Basis-HP (base=1.0):
            "hp_factor_before_fix": round(dmult * hp_mult, 6),   # BUG: diff_mult quadratisch
            "hp_factor_after_fix":  round(hp_mult, 6),           # ZIEL: diff_mult einmal
            # Beispiel mit konkreter Basis-HP = 30.0:
            "example_base_hp": 30.0,
            "eff_hp_before_fix": round(30.0 * dmult * hp_mult, 3),
            "eff_hp_after_fix":  round(30.0 * hp_mult, 3),
            # Damage-Divergenz (separat, P1.2 aendert sie NICHT):
            "dmg_mult_arena_main": round(arena_scale * dmult * 3.2 * THREAT, 6),
            "dmg_mult_wave_arena": round(dmult, 6),
        })
difficulty_matrix = {
    "_note": "ADR-2: diff_mult darf HP nur EINMAL skalieren. before_fix zeigt die aktuelle "
             "doppelte (quadratische) Anwendung, after_fix den Zielzustand nach Entfernen von "
             "_difficulty_mult aus EnemyBase. dmg_* dokumentiert die bekannte Damage-Divergenz.",
    "constants": {"threat": THREAT, "base_threat": BASE_THREAT,
                  "difficulty_mult": {d: m for d, m in DIFFS}},
    "rows": rows,
}
write("difficulty_matrix.json", difficulty_matrix)

# ── 3. Reward-Beispiele (Baseline der aktuellen Formeln, P2.2-Referenz) ──────
COIN = 1.5


def time_bonus(t):
    if t <= 1800.0:
        return 30
    return max(0, 30 - int(t - 1800.0) // 60)


def victory(rooms, kills, bosses, biomes, time_s, streak, arena_index, is_final):
    tb = time_bonus(time_s)
    sb = min(streak * 5, 20)
    acm = 1.0 + arena_index * 0.25
    if is_final:
        raw = (rooms * 2 + kills * 0.3 + bosses * 15 + biomes * 25 + tb + sb) * acm
    else:
        raw = (rooms * 2 + kills * 0.3 + bosses * 10 + tb + sb) * acm
    mc = int(raw)
    granted = int(mc * COIN)
    return {"raw_meatcoins": mc, "granted_after_coin_mult": granted,
            "time_bonus": tb, "streak_bonus": sb, "arena_coin_mult": acm}


def death(kills, gp_active, scrap):
    ncpfs = scrap if gp_active else int(50 + kills * 0.1)
    granted = int(ncpfs * COIN)
    return {"ncpfs_base": ncpfs, "granted_after_coin_mult": granted, "golden_parachute": gp_active}


rewards = {
    "_note": "Baseline der aktuellen Reward-Formeln (victory/death/golden parachute). "
             "Feste Inputs -> erwartete Outputs. Referenz fuer P2.2 (RunRewardResolver, idempotent).",
    "victory_midrun": {
        "input": {"rooms": 10, "kills": 200, "bosses": 1, "biomes": 0,
                  "time_s": 600.0, "streak": 2, "arena_index": 4, "is_final": False},
        "expected": victory(10, 200, 1, 0, 600.0, 2, 4, False),
    },
    "victory_final": {
        "input": {"rooms": 40, "kills": 1200, "bosses": 8, "biomes": 8,
                  "time_s": 1500.0, "streak": 5, "arena_index": 8, "is_final": True},
        "expected": victory(40, 1200, 8, 8, 1500.0, 5, 8, True),
    },
    "death_normal": {
        "input": {"kills": 300, "golden_parachute": False, "scrap": 0},
        "expected": death(300, False, 0),
    },
    "death_golden_parachute": {
        "input": {"kills": 300, "golden_parachute": True, "scrap": 420},
        "expected": death(300, True, 420),
    },
}
write("rewards.json", rewards)
print("done")

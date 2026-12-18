"""Statische Source-Asserts fuer Swarm-Audit-Fixes (Batch Integration, 2026-06-11).

SWARM-BUG-04: CharacterController.take_damage ist kanonische Defensiv-Pipeline
(I-Frames, Dodge, Armor, Revive); DoT-Zonen rufen sie mit is_dot=true.

SWARM-BUG-10: CharacterStats.incoming_damage_multiplier existiert und wird in
beiden Schadenspfaden des Controllers multipliziert; gym_aktionaer schreibt
auf player.stats (der Player-Body hat das Feld nicht).

SWARM-BUG-56: Tod schaltet die StateMachine in den Dead-State (kein steuerbarer
"toter" Spieler im 1.5s-Fenster bis zum Death-Screen).

SWARM-BUG-65: runs_completed zaehlt nur echte Runs (Victory oder >=1 Raum) —
Kosta-Unlock nicht per Quit-Spam farmbar.

SWARM-ARCH-01: MetaShopCatalog ist die EINZIGE Preisquelle — jede Shop-Item-ID
der UI hat einen Katalogeintrag, die UI traegt keine cost-Literale mehr,
MetaProgression bucht ueber price_of statt Magic Numbers.

SWARM-ARCH-03: Pool-Lebenszyklus-Vertrag — jede Klasse mit `static var _pool`
hat clear_pool() und ist in RunManager._clear_static_pools() registriert.

SWARM-ARCH-05: RunManager.start_run hat keinen GameManager-Fallback mehr;
alle Call-Sites injizieren die character_id.

SWARM-UX-03: Telegraph-Farbsystem — hostile Zonen nutzen UITheme.TELEGRAPH_*,
keine gruenen/cyanen Schadenszonen-Literale mehr in den vier Fundstellen.

SWARM-UX-08: Hitstop/Shake skalieren mit Schadenshoehe (DoT-Ticks < 10 ohne Freeze).

SWARM-UX-12: Input-Action weapon_special existiert in project.godot (RMB + Schulter).

Run: python -m pytest tests/swarm_integration_regressions.py -v
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


# ── SWARM-BUG-04 / BUG-10 ────────────────────────────────────────────────────

def test_bug04_take_damage_is_canonical_pipeline() -> None:
    cc = read("scripts/characters/character_controller.gd")
    idx = cc.index("func take_damage(")
    block = cc[idx : cc.index("\nvar PASSIVE_MAP", idx)]
    for needle in ("if invincible:", "_try_dodge()", "_try_revive_on_lethal(",
                   "get_effective_armor()", "start_invincibility(0.5)", "is_dot"):
        assert needle in block, f"take_damage-Pipeline unvollstaendig: {needle} fehlt"


def test_bug04_dot_zones_pass_is_dot_flag() -> None:
    for rel in ("scripts/enemies/pl_toner_puddle.gd",
                "scripts/enemies/kantine_pfuetze.gd",
                "scripts/enemies/cryo_hazard_zone.gd"):
        text = read(rel)
        assert re.search(r"take_damage\([^)]*,\s*true\)", text), \
            f"{rel}: DoT-Tick ohne is_dot=true (blockiert sonst I-Frames)"


def test_bug10_incoming_damage_multiplier_wired() -> None:
    stats = read("scripts/characters/character_stats.gd")
    assert "var incoming_damage_multiplier: float = 1.0" in stats
    cc = read("scripts/characters/character_controller.gd")
    assert cc.count("incoming_damage_multiplier") >= 2, \
        "incoming_damage_multiplier muss in beiden Schadenspfaden multipliziert werden"
    ga = read("scripts/enemies/gym_aktionaer.gd")
    assert 'player.get("stats")' in ga or '_marked_player.get("stats")' in ga, \
        "gym_aktionaer muss auf player.stats schreiben (Body hat das Feld nicht)"


# ── SWARM-BUG-05 ─────────────────────────────────────────────────────────────

def test_bug05_special_damage_slot_in_formula() -> None:
    eb = read("scripts/enemies/enemy_base.gd")
    assert "var special_damage_multiplier: float = 1.0" in eb
    assert "incoming_damage_multiplier * special_damage_multiplier * aura_damage_multiplier" in eb
    assert "var phase_speed_multiplier: float = 1.0" in eb


def test_bug05_bosses_use_special_slot_not_status_slot() -> None:
    # Boss-Invuln/DR darf nicht mehr absolut auf den Status-Slot schreiben.
    for rel in ("scripts/enemies/server_rack_boss.gd",
                "scripts/enemies/der_server_boss.gd",
                "scripts/enemies/fleischwolf_ki.gd",
                "scripts/enemies/reorg_committee_boss.gd",
                "scripts/enemies/pl_schrottgolem_boss.gd",
                "scripts/enemies/gym_fitnessinstruktor.gd",
                "scripts/enemies/hr_tribunal_boss.gd",
                "scripts/enemies/agile_transformation_boss.gd"):
        text = read(rel)
        assert not re.search(r"^\s*(?:\(m as EnemyBase\)\.)?incoming_damage_multiplier\s*=", text, re.M), \
            f"{rel}: absoluter Write auf den Status-Slot incoming_damage_multiplier"
        assert "special_damage_multiplier" in text, f"{rel}: nutzt den Special-Slot nicht"


def test_bug05_phase_speed_consumed_by_movement_states() -> None:
    for rel in ("scripts/enemies/states/enemy_chase.gd",
                "scripts/enemies/states/boss_attack.gd",
                "scripts/enemies/states/enemy_idle.gd"):
        assert "phase_speed_multiplier" in read(rel), \
            f"{rel}: Movement-State multipliziert phase_speed_multiplier nicht"


def test_bug05_tribunal_shield_writes_only_on_change() -> None:
    hr = read("scripts/enemies/hr_tribunal_boss.gd")
    idx = hr.index("func _update_compliance_shield(")
    end = hr.find("\nfunc ", idx + 10)
    block = hr[idx:] if end == -1 else hr[idx:end]
    assert "if shielded == _shield_was_active:" in block
    assert block.index("if shielded == _shield_was_active:") < block.index("for m in _members:"), \
        "Member-Write muss hinter dem Zustandswechsel-Guard liegen (kein Per-Frame-Overwrite)"


# ── SWARM-BUG-56 ─────────────────────────────────────────────────────────────

def test_bug56_death_enters_dead_state() -> None:
    cc = read("scripts/characters/character_controller.gd")
    idx = cc.index("func _on_died(")
    block = cc[idx : cc.index("func ", idx + 10)]
    assert 'transition_to("Dead"' in block
    dead = read("scripts/characters/states/dead.gd")
    assert "set_all_auto_fire(false)" in dead
    assert 'set_deferred("invincible", true)' in dead


# ── SWARM-BUG-65 ─────────────────────────────────────────────────────────────

def test_bug65_runs_completed_requires_progress() -> None:
    mp = read("scripts/core/meta_progression.gd")
    idx = mp.index("func _on_run_ended(")
    block = mp[idx : mp.index("runs_completed += 1", idx)]
    assert "is_victory" in block and "rooms_cleared" in block, \
        "runs_completed darf nur bei Victory oder >=1 geclearten Raum zaehlen"


# ── SWARM-ARCH-01 ────────────────────────────────────────────────────────────

def _ui_item_ids() -> set:
    ui = read("scripts/ui/unlock_shop_controller.gd")
    ids = set()
    for const in ("BONI_ITEMS", "WAFFEN_ITEMS", "CHARAKTER_ITEMS", "UNIQUE_ITEMS"):
        idx = ui.index(f"const {const}")
        block = ui[idx : ui.index("\n]", idx)]
        ids.update(re.findall(r'\{ "id": "([^"]+)"', block))
    return ids


def _catalog_ids() -> set:
    cat = read("scripts/core/meta_shop_catalog.gd")
    return set(re.findall(r'"id": &"([^"]+)"', cat))


def test_arch01_every_ui_item_has_catalog_entry() -> None:
    missing = _ui_item_ids() - _catalog_ids()
    assert not missing, f"Shop-Item-IDs ohne MetaShopCatalog-Eintrag: {sorted(missing)}"


def test_arch01_ui_carries_no_price_literals() -> None:
    ui = read("scripts/ui/unlock_shop_controller.gd")
    assert not re.search(r'"cost": \d', ui), \
        "unlock_shop_controller darf keine cost-Literale mehr tragen (Preis = MetaShopCatalog)"
    assert "func _item_price(" in ui and "MetaShopCatalog.price_of(" in ui


def test_arch01_meta_progression_books_catalog_prices() -> None:
    mp = read("scripts/core/meta_progression.gd")
    # Stat-Wrapper: kein _buy_stat/_refund_stat mit Zahlen-Literal mehr.
    assert not re.search(r"_buy_stat\(&\"\w+\",\s*\d", mp), \
        "buy_*-Wrapper mit hartkodiertem Preis gefunden (MetaShopCatalog.price_of nutzen)"
    assert not re.search(r"_refund_stat\(&\"\w+\",\s*\d", mp), \
        "refund_*-Wrapper mit hartkodiertem Preis gefunden"
    # Waffen/Charaktere/Uniques: kein cost-Parameter mehr von der UI.
    for fn in ("func unlock_weapon(", "func unlock_character(",
               "func unlock_unique(", "func refund_weapon(",
               "func refund_character(", "func refund_unique("):
        idx = mp.index(fn)
        sig = mp[idx : mp.index(")", idx)]
        assert "cost" not in sig, f"{fn.strip()} nimmt noch einen UI-Preis entgegen"


# ── SWARM-ARCH-03 ────────────────────────────────────────────────────────────

def _pooled_classes() -> dict:
    """Map class_name -> relpath fuer jede Datei mit `static var _pool`."""
    out = {}
    for gd in (ROOT / "scripts").rglob("*.gd"):
        text = gd.read_text(encoding="utf-8", errors="replace")
        # Nur echte Deklarationen am Zeilenanfang — Doku-Kommentare (z.B. der
        # Vertragstext in run_manager.gd) zaehlen nicht.
        if not re.search(r"^static var _pool\b", text, re.MULTILINE):
            continue
        m = re.search(r"^class_name (\w+)", text, re.MULTILINE)
        assert m, f"{gd}: Pool-Klasse ohne class_name (kein RunManager-Eintrag moeglich)"
        out[m.group(1)] = gd.relative_to(ROOT).as_posix()
    return out


def test_arch03_pool_contract_clear_pool_exists() -> None:
    for cls, rel in _pooled_classes().items():
        assert "static func clear_pool" in read(rel), \
            f"{rel}: `static var _pool` ohne clear_pool() (STAB-103-Vertrag)"


def test_arch03_pool_contract_registered_in_run_manager() -> None:
    rm = read("scripts/core/run_manager.gd")
    idx = rm.index("func _clear_static_pools(")
    block = rm[idx : rm.index("\n\n", idx + 10)]
    for cls in _pooled_classes():
        assert f"{cls}.clear_pool()" in block, \
            f"{cls}.clear_pool() fehlt in RunManager._clear_static_pools()"
    # Der Helper muss von allen drei Lebenszyklus-Stellen gerufen werden.
    assert rm.count("_clear_static_pools()") >= 4  # def + 3 Call-Sites


# ── SWARM-ARCH-05 ────────────────────────────────────────────────────────────

def test_arch05_start_run_has_no_game_manager_fallback() -> None:
    rm = read("scripts/core/run_manager.gd")
    idx = rm.index("func start_run(")
    block = rm[idx : rm.index("\nfunc ", idx + 10)]
    assert "GameManager" not in block, \
        "start_run greift wieder auf GameManager zu (Autoload-Zyklus)"
    assert "character_id: StringName)" in rm[idx : idx + 60], \
        "start_run muss die character_id verpflichtend injiziert bekommen"


def test_arch05_call_sites_inject_character_id() -> None:
    for rel in ("scripts/main.gd", "scripts/arena_main.gd",
                "scripts/rooms/wave_arena_main.gd",
                "scripts/ui/character_select_new_controller.gd",
                "scripts/ui/biome_select_controller.gd"):
        text = read(rel)
        assert "start_run(StringName(GameManager.selected_character.character_id))" in text, \
            f"{rel}: start_run ohne injizierte character_id"


# ── SWARM-UX-03 ──────────────────────────────────────────────────────────────

def test_ux03_telegraph_constants_exist() -> None:
    theme = read("scripts/core/ui_theme.gd")
    for c in ("TELEGRAPH_HOSTILE", "TELEGRAPH_HOSTILE_RING", "FX_HEAL"):
        assert f"const {c}" in theme


def test_ux03_no_green_or_cyan_damage_zones() -> None:
    cases = {
        "scripts/enemies/printer_jam_boss.gd": "Color(0.2, 0.8, 0.9",
        "scripts/enemies/rnd_prototyp_boss.gd": "Color(0.2, 0.85, 0.1",
        "scripts/enemies/chief_wellbeing_officer_boss.gd": "Color(0.1, 0.85, 0.2",
        "scripts/enemies/kantine_pfuetze.gd": "Color(0.25, 0.72, 0.15",
    }
    for rel, old in cases.items():
        text = read(rel)
        assert old not in text, f"{rel}: alte Gruen/Cyan-Zonenfarbe zurueckgekehrt"
        assert "TELEGRAPH_HOSTILE" in text, f"{rel}: nutzt kein Telegraph-Farbsystem"


# ── SWARM-UX-08 ──────────────────────────────────────────────────────────────

def test_ux08_shake_and_freeze_scale_with_damage() -> None:
    ss = read("scripts/systems/screen_shake.gd")
    idx = ss.index("func _on_player_damaged(")
    block = ss[idx : ss.index("func ", idx + 10)]
    assert "_on_player_damaged(amount: float" in block, "amount-Parameter wird ignoriert (_amount)"
    assert "clampf(amount" in block, "Shake skaliert nicht mit amount"
    assert "if amount >= 10.0:" in block, "Hitstop ohne DoT-Schwelle"
    assert "hit_freeze(90)" not in block, "pauschaler 90ms-Freeze zurueckgekehrt"


# ── SWARM-UX-12 ──────────────────────────────────────────────────────────────

def test_ux12_weapon_special_action_defined() -> None:
    proj = read("project.godot")
    idx = proj.index("weapon_special={")
    block = proj[idx : proj.index("}", idx)]
    assert '"button_index":2' in block.replace(" ", ""), "RMB-Binding fehlt"
    assert "InputEventJoypadButton" in block and '"button_index":10' in block.replace(" ", ""), \
        "Gamepad-Schulter-Binding (JOY 10) fehlt"

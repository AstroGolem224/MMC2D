"""Statische Source-Asserts fuer Swarm-Audit-Fixes (Batch ui-hud, 2026-06-11).

SWARM-BUG-19: DamageNumber.spawn() braucht is_instance_valid(parent)-Guard
VOR _acquire() (threaded Szenenwechsel: current_scene 1 Frame null).

SWARM-BUG-20: ESC im Options-Menue darf nicht das Spiel hinter dem offenen
Screen resumen — Pause-Menue prueft OptionsMenu.visible, MMCOptions
schliesst selbst auf ui_cancel.

SWARM-BUG-21: Upgrade-/Waffen-Auswahl resettet _focused_index beim Oeffnen
und verzoegert _input_enabled (gehaltenes Space = Dash schlaegt sonst durch).

SWARM-BUG-22: Victory-Screen ohne weisses Pseudo-Scanlines-ColorRect
(CRT kommt global vom MMCFxOverlay).

SWARM-BUG-25: Boss-HP-Panel verschwindet nur, wenn KEIN Boss mehr lebt
(_alive_boss_count); boss_hp_changed reaktiviert das Panel bei current > 0.

SWARM-BUG-26: HUD seedet _kills + Acquired-Mods-Panel beim _ready aus dem
Run-State (restore_upgrades emittiert kein upgrade_collected).

SWARM-BUG-48: _choices wird auf die sichtbaren Karten-Slots gecappt
(RAM-Extra-Slot + Unique-Queue erzeugten eine unsichtbare 5. Karte).

SWARM-BUG-63: Biome-Select A/D-Raw-Keys filtern echo (Key-Repeat).

SWARM-BUG-64: Credits/FirstRunOverlay — Klick-Skip via gui_input am
STOP-ColorRect (Events erreichen _unhandled_input sonst nie).

SWARM-BUG-65: Quit-to-Menu hat einen ConfirmationDialog (in-scope-Teil).

SWARM-UX-04: PUSS-Shop-Flow nutzt Loc.t() statt hartcodierter dt. Strings.

SWARM-UX-05: Ein kanonisches Danger-Rot (UITheme.DANGER) — die alten
Streuner #FF2020/#ff4444/#ef4444 duerfen in scripts/ui nicht zurueckkehren.

SWARM-UX-09: Meta-Waehrung heisst ueberall MeatCoins/MC (kein 'CR',
kein 'COMPLIANCE CREDITS').

SWARM-UX-10: Death-Screen rendert Damage-Stat + Next-Unlock-Fortschritt.

SWARM-UX-11: First-Run-Briefing enthaelt Dash, pausiert den Tree und
dismisst nur auf ui_accept/pause/Mausklick.

SWARM-UX-13: MMCHud laedt keine hud/fonts-Exoten (ShareTechMono/Rajdhani)
mehr — Rollen-Fonts aus assets/fonts.

Run: python -m pytest tests/swarm_ui_hud_regressions.py -v
"""
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_bug19_damage_number_spawn_parent_guard() -> None:
    text = read("scripts/ui/damage_number.gd")
    idx = text.index("static func spawn(")
    block = text[idx : text.index("static func spawn_custom")]
    assert "if not is_instance_valid(parent):" in block
    # Guard muss VOR _acquire() liegen (sonst leakt die Pool-Instanz).
    assert block.index("if not is_instance_valid(parent):") < block.index("var instance := _acquire()")


def test_bug20_pause_menu_ignores_esc_while_options_open() -> None:
    pm = read("scripts/ui/pause_menu_controller.gd")
    idx = pm.index("func _input(")
    block = pm[idx : pm.index("func ", idx + 10)]
    assert "OptionsMenu.visible" in block
    assert block.index("OptionsMenu.visible") < block.index("_on_resume_pressed()")
    opt = read("options/MMCOptions.gd")
    assert 'event.is_action_pressed("ui_cancel")' in opt


def test_bug21_focused_index_reset_and_input_delay() -> None:
    text = read("scripts/ui/upgrade_selection_controller.gd")
    assert text.count("_set_focus(0)") >= 2
    entrance = text[text.index("func _entrance_done") :]
    block = entrance[: entrance.index("func ", 10)]
    assert "await get_tree().create_timer(0.15, true).timeout" in block
    assert "is_instance_valid(self)" in block


def test_bug22_victory_screen_has_no_white_scanline_rect() -> None:
    text = read("scripts/ui/victory_screen_controller.gd")
    assert "var scanlines := ColorRect.new()" not in text


def test_bug25_boss_panel_survives_first_boss_death() -> None:
    text = read("hud/MMCHud.gd")
    assert "func _alive_boss_count()" in text
    died = text[text.index("func _on_boss_died") :]
    died_block = died[: died.index("func ", 10)]
    assert "_alive_boss_count() == 0" in died_block
    hp = text[text.index("func _on_boss_hp_changed") :]
    hp_block = hp[: hp.index("func ", 10)]
    assert "boss_panel.visible = true" in hp_block


def test_bug26_hud_seeds_kills_and_powerups_from_run_state() -> None:
    text = read("hud/MMCHud.gd")
    assert "_kills = RunManager.kills_this_run" in text
    assert "func _seed_powerups_from_run_state()" in text
    seed = text[text.index("func _seed_powerups_from_run_state") :]
    seed_block = seed[: seed.index("func ", 10)]
    assert "UpgradeRegistry.build_standard_pool()" in seed_block
    assert "UpgradeRegistry.build_unique_pool()" in seed_block
    assert "RunManager.applied_upgrade_ids" in seed_block


def test_bug48_choices_capped_to_card_slots() -> None:
    text = read("scripts/ui/upgrade_selection_controller.gd")
    assert "_choices.resize(max_slots)" in text
    # Unique-Tausch muss vor dem resize liegen.
    assert text.index("UpgradeData.Rarity.UNIQUE:\n\t\t\t\tfor j in range(max_slots):") < text.index(
        "_choices.resize(max_slots)"
    )


def test_bug63_biome_select_filters_key_echo() -> None:
    text = read("scripts/ui/biome_select_controller.gd")
    assert text.count("not (event as InputEventKey).echo") >= 2


def test_bug64_click_skip_via_gui_input() -> None:
    credits = read("scripts/ui/credits_screen.gd")
    assert "bg.gui_input.connect" in credits
    fro = read("scripts/ui/first_run_overlay.gd")
    assert "dimmer.gui_input.connect" in fro
    # Toter doppelter Joypad-Branch entfernt.
    assert fro.count("InputEventJoypadButton") == 0


def test_bug65_quit_to_menu_has_confirmation() -> None:
    text = read("scripts/ui/pause_menu_controller.gd")
    quit_fn = text[text.index("func _on_quit_to_menu_pressed") :]
    block = quit_fn[: quit_fn.index("func ", 10)]
    assert "ConfirmationDialog.new()" in block
    assert "PAUSE_QUIT_MENU_TITLE" in block


def test_ux04_puss_flow_is_localized() -> None:
    pager = read("scripts/ui/scrap_shop_card_pager.gd")
    assert 'pl.text = "GEKAUFT' not in pager
    assert 'Loc.t("PUSS_BOUGHT")' in pager
    assert 'Loc.t("PUSS_EMPTY")' in pager
    assert 'Loc.t("PUSS_PAGE")' in pager
    assert 'Loc.t("PUSS_PRICE")' in pager
    post = read("scripts/ui/post_biome_selection_controller.gd")
    assert "return Loc.t(key)" in post
    for key in (
        "PUSS_BTN_CONTINUE",
        "PUSS_BTN_FORGET_WEAPON",
        "PUSS_BTN_SETTINGS",
        "PUSS_BTN_QUIT",
        "PUSS_CONFIRM_QUIT",
        "PUSS_OFFER_HINT",
    ):
        assert (f'Loc.t("{key}")' in post) or (f'_t("{key}")' in post), f"missing Loc key usage: {key}"
    bar = read("scripts/ui/run_stats_bar.gd")
    assert 'Loc.t("HUD_TIME")' in bar
    # Alle verwendeten PUSS_-Keys muessen in loc.gd existieren.
    loc = read("scripts/core/loc.gd")
    for key in (
        "PUSS_BOUGHT", "PUSS_EMPTY", "PUSS_PAGE", "PUSS_PRICE",
        "PUSS_BTN_CONTINUE", "PUSS_BTN_FORGET_WEAPON", "PUSS_BTN_SETTINGS",
        "PUSS_BTN_QUIT", "PUSS_CONFIRM_CONTINUE", "PUSS_CONFIRM_LOST",
        "PUSS_CONFIRM_QUIT", "PUSS_CONFIRM_QUIT_OK", "PUSS_FORGET_TITLE",
        "PUSS_WEAPON_TYPE", "PUSS_FORGET_HINT", "PUSS_BTN_BACK",
    ):
        assert loc.count(f'"{key}"') == 1, f"loc key missing/dupliziert: {key}"


def test_ux05_no_stray_danger_reds_in_ui_scripts() -> None:
    ui_dir = ROOT / "scripts" / "ui"
    strays = []
    for gd in sorted(ui_dir.glob("*.gd")):
        text = gd.read_text(encoding="utf-8")
        for stray in ("#FF2020", "#ff2020", "#ff4444"):
            if stray in text:
                strays.append(f"{gd.name}: {stray}")
    assert not strays, f"Streuner-Danger-Rot statt UITheme.DANGER: {strays}"
    theme = read("scripts/core/ui_theme.gd")
    assert "const DANGER" in theme
    assert "ACCENT_RED    := DANGER" in theme


def test_ux09_currency_is_meatcoins_everywhere() -> None:
    death = read("scripts/ui/death_screen_controller.gd")
    assert '"%d CR"' not in death
    assert '"%d MC" % ncpfs' in death
    loc = read("scripts/core/loc.gd")
    assert "COMPLIANCE CREDITS" not in loc
    assert "SEVERANCE PAY (MEATCOINS)" in loc


def test_ux10_death_screen_shows_damage_and_next_unlock() -> None:
    text = read("scripts/ui/death_screen_controller.gd")
    assert 'Loc.t("DEATH_STAT_DAMAGE")' in text
    assert "func _get_cheapest_locked_unlock()" in text
    assert "MetaShopCatalog.ENTRIES" in text
    assert 'rec["damage"]' in text
    loc = read("scripts/core/loc.gd")
    for key in ("DEATH_STAT_DAMAGE", "DEATH_NEXT_UNLOCK", "DEATH_NEXT_UNLOCK_READY"):
        assert loc.count(f'"{key}"') == 1, f"loc key missing/dupliziert: {key}"


def test_ux11_first_run_overlay_dash_pause_and_safe_dismiss() -> None:
    text = read("scripts/ui/first_run_overlay.gd")
    assert 'Loc.t("FRO_KEY_DASH")' in text
    assert "get_tree().paused = true" in text
    dismiss = text[text.index("func _dismiss") :]
    assert "get_tree().paused = false" in dismiss[: dismiss.index("func ", 10)]
    # Kein Dismiss mehr auf beliebige Taste.
    assert "event is InputEventKey" not in text[text.index("func _unhandled_input") : text.index("func _dismiss")]
    loc = read("scripts/core/loc.gd")
    assert loc.count('"FRO_KEY_DASH"') == 1
    assert loc.count('"FRO_VAL_DASH"') == 1


def test_ux13_hud_uses_role_fonts_only() -> None:
    text = read("hud/MMCHud.gd")
    # Keine hud/fonts-Exoten mehr laden — Rollen-Fonts aus assets/fonts.
    assert 'preload("res://hud/fonts/' not in text
    assert 'preload("res://assets/fonts/orbitron_bold.woff2")' in text
    assert 'preload("res://assets/fonts/jetbrainsmono_regular.woff2")' in text

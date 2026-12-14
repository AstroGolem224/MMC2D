import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import bug_pull  # noqa: E402


SAMPLE_BUG = {
    "id": "11111111-2222-3333-4444-555555555555",
    "created_at": "2026-05-29T10:00:00+00:00",
    "severity": "Bug",
    "status": "open",
    "description": "Boss verschwindet\nzweite Zeile",
    "tester_name": "Tester1",
    "build": "0.1.0-alpha",
    "session": "abcd",
    "os": "CachyOS",
    "display_server": "X11",
    "gpu": "nvidia",
    "renderer": "forward_plus",
    "resolution": "1920x1080",
    "vsync": False,
    "run_time": "05:00",
    "biome_time": "01:00",
    "biome_scene": "res://scenes/arenas/arena_main.tscn",
    "arena_index": 0,
    "character_id": "jurgen",
    "xp_level": 3,
    "xp_current": 12,
    "scrap": 99,
    "hp": "100/175",
    "position": "(10.0, 20.0)",
    "weapons": ["DerWischmopp"],
    "passives": [],
    "trace": ["- T-1.0s  weapon_fired  (DerWischmopp)"],
    "screenshot_url": "",
}


def test_build_markdown_block_contains_core_fields() -> None:
    md = bug_pull.build_markdown_block(SAMPLE_BUG, local_id=42)
    assert "## Bug #42 — 2026-05-29T10:00:00+00:00" in md
    assert "**Severity:** Bug" in md
    assert "**Status:** open" in md
    assert "<!-- remote:11111111-2222-3333-4444-555555555555 -->" in md
    assert "> Boss verschwindet" in md
    assert "> zweite Zeile" in md
    assert "**Char:** jurgen" in md
    assert "### Prompt für AI-Fix" in md
    assert "- T-1.0s  weapon_fired  (DerWischmopp)" in md


def test_already_imported_uuids_parsed() -> None:
    existing = "## Bug #1 — x\n<!-- remote:AAA -->\n## Bug #2 — y\n<!-- remote:BBB -->\n"
    assert bug_pull.imported_uuids(existing) == {"AAA", "BBB"}


def test_max_local_id() -> None:
    existing = "## Bug #5 — x\n## Bug #12 — y\n"
    assert bug_pull.max_local_id(existing) == 12
    assert bug_pull.max_local_id("") == 0


def test_filter_new_bugs_skips_imported() -> None:
    existing = "<!-- remote:11111111-2222-3333-4444-555555555555 -->\n"
    assert bug_pull.filter_new([SAMPLE_BUG], existing) == []
    assert bug_pull.filter_new([SAMPLE_BUG], "") == [SAMPLE_BUG]

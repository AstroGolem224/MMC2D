"""Regression tests for Python tools hardened in IMP-047."""
import ast
import sys
from pathlib import Path
from unittest import mock

import numpy as np
import pytest

TOOLS_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = TOOLS_DIR.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from export_entity_data import parse_tres, tres_to_character_row, tres_to_enemy_row
from generate_html import portrait_html
from import_entity_data import escape_tres_str, generate_character_tres, generate_enemy_tres
import mp4_to_spritesheet


def test_portrait_html_missing_portrait_falls_back_to_avatar():
    html = portrait_html({"character_name": "Klaus", "portrait_path": ""})
    assert 'class="avatar"' in html
    assert ">K<" in html


def test_spritesheet_tools_derive_root_from_repo():
    for script_name in ("analyze_spritesheets.py", "normalize_spritesheets_128.py"):
        src = (TOOLS_DIR / script_name).read_text(encoding="utf-8")
        assert "/home/itiger013/Dokumente/Github/MMC/" not in src
        tree = ast.parse(src)
        assert any(
            isinstance(node, ast.Assign)
            and any(isinstance(t, ast.Name) and t.id == "ROOT" for t in node.targets)
            for node in tree.body
        )
        assert (REPO_ROOT / "meat-machine-cycle").is_dir()


def test_mp4_to_spritesheet_empty_frames_raises(tmp_path):
    with mock.patch.object(mp4_to_spritesheet, "extract_frames", return_value=[]):
        with pytest.raises(ValueError, match="Keine Frames"):
            mp4_to_spritesheet.process(
                tmp_path / "empty.mp4",
                tmp_path / "sheets",
                tmp_path / "gifs",
                grid=4,
                hanchor="center",
                vanchor="bottom",
                tol=30,
                gif_duration=80,
                pingpong=True,
            )


def test_mp4_to_spritesheet_short_pingpong_no_index_error(tmp_path):
    # 3 frames < half=9 for 4x4 grid — must clamp/succeed without IndexError
    frames = []
    for i in range(3):
        arr = np.zeros((32, 32, 3), dtype=np.uint8)
        arr[:, :] = (0, 255, 0)  # green key background
        arr[8:24, 8 + i:20 + i] = (200, 40, 40)
        frames.append(arr)
    sheet_dir = tmp_path / "sheets"
    gif_dir = tmp_path / "gifs"
    sheet_dir.mkdir()
    gif_dir.mkdir()
    with mock.patch.object(mp4_to_spritesheet, "extract_frames", return_value=frames):
        res = mp4_to_spritesheet.process(
            tmp_path / "short.mp4",
            sheet_dir,
            gif_dir,
            grid=4,
            hanchor="center",
            vanchor="bottom",
            tol=30,
            gif_duration=80,
            pingpong=True,
        )
    assert res is not None
    assert (sheet_dir / res["sheet"]).exists()


def test_import_entity_data_escapes_raw_quotes_and_newlines_preserving_escaped():
    assert escape_tres_str('Say "hi"\nLine2') == r'Say \"hi\"\nLine2'
    # Already-escaped CSV quotes stay single-escaped (no double escaping)
    assert escape_tres_str(r'\"Alle Vorgänge\"') == r'\"Alle Vorgänge\"'

    char_row = {
        "character_id": "test_char",
        "character_name": 'Test "Quote"',
        "max_health": "100",
        "movement_speed": "150",
        "base_damage": "10",
        "pickup_radius": "50",
        "description": "Line 1\nLine 2",
        "flavor_text": r'\"Already Escaped\"',
    }
    tres = generate_character_tres(char_row, uid=None)
    assert r'character_name = "Test \"Quote\""' in tres
    assert r'description = "Line 1\nLine 2"' in tres
    assert r'flavor_text = "\"Already Escaped\""' in tres

    enemy_row = {
        "enemy_id": "e1",
        "display_name": 'Boss "X"',
        "behavior_type": "PATROL_CHASE",
        "max_health": "50",
        "damage_on_contact": "5",
        "move_speed": "80",
        "attack_range": "100",
        "attack_cooldown": "1.0",
        "experience_value": "10",
        "loot_weight": "1.0",
        "description": "Multi\nLine",
    }
    etres = generate_enemy_tres(enemy_row, uid=None, is_boss=False)
    assert r'display_name = "Boss \"X\""' in etres
    assert r'description = "Multi\nLine"' in etres


def test_export_entity_data_resolves_arbitrary_ext_resource_ids_and_order(tmp_path):
    enemy_tres = tmp_path / "custom_enemy_data.tres"
    enemy_tres.write_text(
        '[gd_resource type="Resource" script_class="EnemyData" load_steps=3 format=3]\n\n'
        '[ext_resource type="Script" id="1_s" path="res://resources/enemy_data.gd"]\n'
        '[ext_resource id="9_custom_bullet" type="PackedScene" path="res://scenes/weapons/custom.tscn"]\n\n'
        '[resource]\n'
        'script = ExtResource("1_s")\n'
        'enemy_id = &"custom_e"\n'
        'display_name = "Custom"\n'
        'projectile_scene = ExtResource("9_custom_bullet")\n',
        encoding="utf-8",
    )
    erow = tres_to_enemy_row(parse_tres(enemy_tres), zone="01_office")
    assert erow["projectile_scene_path"] == "res://scenes/weapons/custom.tscn"

    char_tres = tmp_path / "custom_char_data.tres"
    char_tres.write_text(
        '[gd_resource type="Resource" script_class="CharacterData" load_steps=3 format=3]\n\n'
        '[ext_resource id="7_pic" type="Texture2D" path="res://assets/custom_portrait.png"]\n\n'
        '[resource]\n'
        'character_id = "c1"\n'
        'character_name = "C1"\n'
        'portrait_texture = ExtResource("7_pic")\n',
        encoding="utf-8",
    )
    crow = tres_to_character_row(parse_tres(char_tres))
    assert crow["portrait_path"] == "res://assets/custom_portrait.png"

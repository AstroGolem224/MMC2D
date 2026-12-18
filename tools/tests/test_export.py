import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from export_entity_data import parse_tres, tres_to_enemy_row, tres_to_character_row

ROOT = Path(__file__).parent.parent.parent
CLIP_KAREN = ROOT / "meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres"
PRINTER_JAM = ROOT / "meat-machine-cycle/resources/enemies/01_office/printer_jam_boss_data.tres"
BOARD_BOSS = ROOT / "meat-machine-cycle/resources/enemies/03_ceo/board_member_construct_boss_data.tres"
DR_FLEISCH = ROOT / "meat-machine-cycle/resources/characters/dr_fleisch_data.tres"
NULL_CHAR = ROOT / "meat-machine-cycle/resources/characters/null_data.tres"


def test_parse_enemy_id():
    data = parse_tres(CLIP_KAREN)
    assert data["enemy_id"] == '&"clipboard_karen"'


def test_parse_display_name():
    data = parse_tres(CLIP_KAREN)
    assert data["display_name"] == '"Clipboard Karen"'


def test_parse_behavior_type():
    data = parse_tres(CLIP_KAREN)
    assert data["behavior_type"] == "4"


def test_parse_uid_present_for_character():
    data = parse_tres(DR_FLEISCH)
    assert data["_uid"] == "uid://cnq1wvysqmj0m"


def test_parse_uid_absent_for_enemy():
    data = parse_tres(CLIP_KAREN)
    assert data["_uid"] is None


def test_parse_portrait_ext_resource():
    data = parse_tres(NULL_CHAR)
    assert data["_ext_resources"].get("2_portrait") == "res://assets/characters/null/null_portrait_v2.png"


def test_parse_projectile_ext_resource():
    data = parse_tres(PRINTER_JAM)
    assert data["_ext_resources"].get("2_proj") == "res://scenes/weapons/printer_jam_projectile.tscn"


def test_tres_to_enemy_row_is_elite_roundtrip():
    printer_elite = ROOT / "meat-machine-cycle/resources/enemies/01_office/printer_elite_data.tres"
    row = tres_to_enemy_row(parse_tres(printer_elite), zone="01_office")
    assert row["is_elite"] == "true"
    # Gegner ohne is_elite-Zeile exportieren leer (CSV bleibt sparse)
    row_plain = tres_to_enemy_row(parse_tres(CLIP_KAREN), zone="01_office")
    assert row_plain["is_elite"] == ""


def test_tres_to_enemy_row_basic_fields():
    data = parse_tres(CLIP_KAREN)
    row = tres_to_enemy_row(data, zone="01_office")
    assert row["enemy_id"] == "clipboard_karen"
    assert row["display_name"] == "Clipboard Karen"
    assert row["behavior_type"] == "SUPPORT"
    assert row["max_health"] == "44.0"
    assert row["zone"] == "01_office"


def test_tres_to_enemy_row_projectile_path():
    data = parse_tres(PRINTER_JAM)
    row = tres_to_enemy_row(data, zone="01_office")
    assert row["projectile_scene_path"] == "res://scenes/weapons/printer_jam_projectile.tscn"


def test_tres_to_character_row_basic_fields():
    data = parse_tres(DR_FLEISCH)
    row = tres_to_character_row(data)
    assert row["character_id"] == "dr_fleisch"
    assert row["character_name"] == "Dr. Fleisch"
    assert row["max_health"] == "110"
    assert row["portrait_path"] == "res://assets/characters/dr_fleisch/dr_fleisch_portrait_v2.png"


def test_tres_to_character_row_flavor_text_stripped():
    data = parse_tres(DR_FLEISCH)
    row = tres_to_character_row(data)
    assert not row["flavor_text"].startswith('"')


def test_boss_detection_by_filename():
    assert "boss" in BOARD_BOSS.stem

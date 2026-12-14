import csv
import sys
import tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from import_entity_data import (
    fmt_float, fmt_bool, fmt_int_array, fmt_string_array,
    read_uid, generate_character_tres, generate_enemy_tres,
)

ROOT = Path(__file__).parent.parent.parent


def test_fmt_float_integer_value():
    assert fmt_float("44") == "44.0"


def test_fmt_float_decimal_value():
    assert fmt_float("6.4") == "6.4"


def test_fmt_bool_true_variants():
    assert fmt_bool("true") == "true"
    assert fmt_bool("True") == "true"
    assert fmt_bool("1") == "true"


def test_fmt_bool_false():
    assert fmt_bool("false") == "false"
    assert fmt_bool("0") == "false"


def test_fmt_int_array_pipe_separated():
    assert fmt_int_array("1|2|3") == "[1, 2, 3]"


def test_fmt_int_array_empty():
    assert fmt_int_array("") == "[]"


def test_fmt_string_array_pipe_separated():
    assert fmt_string_array("slam|phase_transition") == '["slam", "phase_transition"]'


def test_fmt_string_array_empty():
    assert fmt_string_array("") == "[]"


def test_read_uid_from_existing_file():
    char_path = ROOT / "meat-machine-cycle/resources/characters/dr_fleisch_data.tres"
    assert read_uid(char_path) == "uid://cnq1wvysqmj0m"


def test_read_uid_returns_none_when_absent():
    enemy_path = ROOT / "meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres"
    assert read_uid(enemy_path) is None


def test_read_uid_returns_none_for_missing_file():
    assert read_uid(Path("/tmp/nonexistent_file.tres")) is None


def test_generate_enemy_tres_contains_enemy_id():
    row = {
        "enemy_id": "test_enemy", "display_name": "Test Enemy", "behavior_type": "PATROL_CHASE",
        "max_health": "50", "damage_on_contact": "10", "move_speed": "80",
        "attack_range": "150", "attack_cooldown": "1.0", "experience_value": "5",
        "loot_weight": "1.0", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert 'enemy_id = &"test_enemy"' in content
    assert 'script_class="EnemyData"' in content
    assert "behavior_type = 0" in content


def test_generate_enemy_tres_support_behavior():
    row = {
        "enemy_id": "healer", "display_name": "Healer", "behavior_type": "SUPPORT",
        "max_health": "44", "damage_on_contact": "6", "move_speed": "100",
        "attack_range": "200", "attack_cooldown": "3", "experience_value": "10",
        "loot_weight": "0.6", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "5.0", "heal_radius": "150", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert "behavior_type = 4" in content
    assert "heal_amount = 5.0" in content
    assert "heal_radius = 150.0" in content


def test_generate_enemy_tres_preserves_uid():
    row = {
        "enemy_id": "e", "display_name": "E", "behavior_type": "PATROL_CHASE",
        "max_health": "10", "damage_on_contact": "1", "move_speed": "80",
        "attack_range": "100", "attack_cooldown": "1", "experience_value": "1",
        "loot_weight": "1", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid="uid://testuid123", is_boss=False)
    assert 'uid="uid://testuid123"' in content


def test_generate_boss_tres_contains_boss_fields():
    row = {
        "enemy_id": "test_boss", "display_name": "Test Boss", "behavior_type": "PATROL_CHASE",
        "max_health": "1000", "damage_on_contact": "30", "move_speed": "80",
        "attack_range": "200", "attack_cooldown": "2", "experience_value": "200",
        "loot_weight": "0", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
        "boss_phase": "1", "phase_count": "3",
        "enrage_hp_threshold": "0.3", "enrage_speed_mult": "1.5", "enrage_damage_mult": "2.0",
        "special_ability_ids": "slam|charge", "intro_dialog_id": "", "death_dialog_id": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=True)
    assert 'script_class="BossData"' in content
    assert "boss_phase = 1" in content
    assert "phase_count = 3" in content
    assert '["slam", "charge"]' in content


def test_generate_enemy_tres_with_projectile_scene():
    row = {
        "enemy_id": "ranged", "display_name": "Ranged", "behavior_type": "RANGED_BURST",
        "max_health": "100", "damage_on_contact": "5", "move_speed": "0",
        "attack_range": "400", "attack_cooldown": "2", "experience_value": "15",
        "loot_weight": "1", "scene_path": "",
        "projectile_scene_path": "res://scenes/weapons/bullet.tscn",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert 'path="res://scenes/weapons/bullet.tscn"' in content
    assert 'projectile_scene = ExtResource("2_proj")' in content


def _base_enemy_row(**overrides):
    row = {
        "enemy_id": "e", "display_name": "E", "behavior_type": "PATROL_CHASE",
        "max_health": "10", "damage_on_contact": "1", "move_speed": "80",
        "attack_range": "100", "attack_cooldown": "1", "experience_value": "1",
        "loot_weight": "1", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    row.update(overrides)
    return row


def test_generate_enemy_tres_is_elite_true():
    content = generate_enemy_tres(_base_enemy_row(is_elite="true"), uid=None, is_boss=False)
    assert "is_elite = true" in content
    # Position wie in Hand-editierten .tres: zwischen loot_weight und scene_path
    assert content.index("loot_weight") < content.index("is_elite") < content.index("scene_path")


def test_generate_enemy_tres_is_elite_omitted_when_false():
    assert "is_elite" not in generate_enemy_tres(_base_enemy_row(), uid=None, is_boss=False)
    assert "is_elite" not in generate_enemy_tres(_base_enemy_row(is_elite="false"), uid=None, is_boss=False)
    assert "is_elite" not in generate_enemy_tres(_base_enemy_row(is_elite=""), uid=None, is_boss=False)


def test_orphan_detection(tmp_path):
    from import_entity_data import find_orphaned_tres
    tres_dir = tmp_path / "enemies" / "01_office"
    tres_dir.mkdir(parents=True)
    (tres_dir / "known_data.tres").write_text("")
    (tres_dir / "orphan_data.tres").write_text("")
    known_ids = {"known"}
    orphans = find_orphaned_tres(tmp_path / "enemies", known_ids)
    assert any("orphan_data.tres" in str(o) for o in orphans)
    assert not any("known_data.tres" in str(o) for o in orphans)

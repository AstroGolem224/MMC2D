"""Haupt-Workflow: liest characters/enemies/bosses.csv und schreibt .tres-Dateien."""
import csv
import re
from pathlib import Path
from typing import Optional

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
RESOURCES = ROOT / "meat-machine-cycle" / "resources"

ENEMY_SCRIPT_UID = "uid://cm5rqsro73jvu"
ENEMY_SCRIPT_PATH = "res://resources/enemy_data.gd"
BOSS_SCRIPT_PATH = "res://resources/boss_data.gd"
CHARACTER_SCRIPT_PATH = "res://scripts/core/character_data.gd"

BEHAVIOR_TYPE_MAP = {
    "PATROL_CHASE": 0, "RANGED_BURST": 1, "TANK_SHIELD": 2,
    "SUICIDE": 3, "SUPPORT": 4,
}


def read_uid(path: Path) -> Optional[str]:
    if not path.exists():
        return None
    first_line = path.read_text(encoding="utf-8").split("\n")[0]
    m = re.search(r'uid="([^"]+)"', first_line)
    return m.group(1) if m else None


def fmt_float(v: str) -> str:
    if not v or v.strip() == "":
        return "0.0"
    try:
        f = float(v)
    except ValueError:
        raise ValueError(f"fmt_float: cannot convert {v!r} to float")
    return f"{f:.1f}" if f == int(f) else str(f)


def fmt_bool(v: str) -> str:
    if not v:
        return "false"
    return "true" if v.strip().lower() in ("true", "1", "yes") else "false"


def fmt_int_array(v: str) -> str:
    if not v.strip():
        return "[]"
    items = []
    for x in v.split("|"):
        x = x.strip()
        if x:
            try:
                items.append(str(int(x)))
            except ValueError:
                raise ValueError(f"fmt_int_array: {x!r} is not an integer")
    return f"[{', '.join(items)}]"


def escape_tres_str(v: str) -> str:
    """Escapes raw newlines and unescaped double quotes for Godot .tres strings
    while preserving already-escaped \\" and \\n sequences from CSV round-trips."""
    s = v.replace("\r\n", "\\n").replace("\r", "\\n").replace("\n", "\\n")
    return re.sub(r'(?<!\\)"', r'\"', s)


def fmt_string_array(v: str) -> str:
    if not v.strip():
        return "[]"
    items = [f'"{escape_tres_str(x.strip())}"' for x in v.split("|") if x.strip()]
    return f"[{', '.join(items)}]"


def generate_character_tres(row: dict, uid: Optional[str]) -> str:
    uid_part = f' uid="{uid}"' if uid else ""
    portrait = row.get("portrait_path", "").strip()
    if portrait:
        load_steps = 3
        ext_block = (
            f'[ext_resource type="Script" path="{CHARACTER_SCRIPT_PATH}" id="1_script"]\n'
            f'[ext_resource type="Texture2D" path="{escape_tres_str(portrait)}" id="2_portrait"]'
        )
        portrait_ref = 'ExtResource("2_portrait")'
    else:
        load_steps = 2
        ext_block = f'[ext_resource type="Script" path="{CHARACTER_SCRIPT_PATH}" id="1_script"]'
        portrait_ref = "null"

    lines = [
        f'[gd_resource type="Resource" script_class="CharacterData" load_steps={load_steps} format=3{uid_part}]',
        "", ext_block, "", "[resource]",
        'script = ExtResource("1_script")',
        f'character_name = "{escape_tres_str(row["character_name"])}"',
        f'character_id = "{escape_tres_str(row["character_id"])}"',
        f'max_health = {int(float(row["max_health"]))}',
        f'movement_speed = {int(float(row["movement_speed"]))}',
        f'base_damage = {int(float(row["base_damage"]))}',
        f'pickup_radius = {int(float(row["pickup_radius"]))}',
        f'crit_chance = {fmt_float(row.get("crit_chance", "0.1"))}',
        f'crit_multiplier = {fmt_float(row.get("crit_multiplier", "1.5"))}',
        f'dodge_chance = {fmt_float(row.get("dodge_chance", "0.0"))}',
        f'armor = {fmt_float(row.get("armor", "5.0"))}',
        f'portrait_texture = {portrait_ref}',
        f'passive_damage_mult = {fmt_float(row.get("passive_damage_mult", "1.0"))}',
        f'passive_luck = {fmt_float(row.get("passive_luck", "0.0"))}',
        f'passive_xp_mult = {fmt_float(row.get("passive_xp_mult", "1.0"))}',
        f'description = "{escape_tres_str(row.get("description", ""))}"',
        f'flavor_text = "{escape_tres_str(row.get("flavor_text", ""))}"',
        f'unlock_requirement = "{escape_tres_str(row.get("unlock_requirement", ""))}"',
        f'is_unlocked = {fmt_bool(row.get("is_unlocked", "false"))}',
        f'scene_path = "{escape_tres_str(row.get("scene_path", ""))}"',
        f'passive_ability_id = "{escape_tres_str(row.get("passive_ability_id", ""))}"',
        f'starting_weapon_id = "{escape_tres_str(row.get("starting_weapon_id", ""))}"',
        f'spritesheet_path = "{escape_tres_str(row.get("spritesheet_path", ""))}"',
        f'card_sprite_path = "{escape_tres_str(row.get("card_sprite_path", ""))}"',
        f'sprite_hframes = {int(float(row.get("sprite_hframes", "4")))}',
        f'sprite_vframes = {int(float(row.get("sprite_vframes", "4")))}',
        f'sprite_total_frames = {int(float(row.get("sprite_total_frames", "0")))}',
        f'preferred_tags = {fmt_int_array(row.get("preferred_tags", ""))}',
    ]
    return "\n".join(lines) + "\n"


def generate_enemy_tres(row: dict, uid: Optional[str], is_boss: bool = False) -> str:
    uid_part = f' uid="{uid}"' if uid else ""
    script_class = "BossData" if is_boss else "EnemyData"
    script_path = BOSS_SCRIPT_PATH if is_boss else ENEMY_SCRIPT_PATH

    scene_path = row.get("scene_path", "").strip()
    proj_path = row.get("projectile_scene_path", "").strip()

    ext_lines = []
    if is_boss:
        ext_lines.append(f'[ext_resource type="Script" path="{script_path}" id="1_script"]')
    else:
        ext_lines.append(
            f'[ext_resource type="Script" uid="{ENEMY_SCRIPT_UID}" path="{script_path}" id="1_script"]'
        )

    load_steps = 2
    proj_ref = "null"

    if proj_path:
        load_steps += 1
        ext_lines.append(f'[ext_resource type="PackedScene" path="{escape_tres_str(proj_path)}" id="2_proj"]')
        proj_ref = 'ExtResource("2_proj")'

    behavior_int = BEHAVIOR_TYPE_MAP.get(row.get("behavior_type", "PATROL_CHASE"), 0)

    lines = [
        f'[gd_resource type="Resource" script_class="{script_class}" load_steps={load_steps} format=3{uid_part}]',
        "", "\n".join(ext_lines), "", "[resource]",
        'script = ExtResource("1_script")',
        f'enemy_id = &"{escape_tres_str(row["enemy_id"])}"',
        f'display_name = "{escape_tres_str(row["display_name"])}"',
        f'behavior_type = {behavior_int}',
        f'max_health = {fmt_float(row["max_health"])}',
        f'damage_on_contact = {fmt_float(row["damage_on_contact"])}',
        f'move_speed = {fmt_float(row["move_speed"])}',
        f'attack_range = {fmt_float(row["attack_range"])}',
        f'attack_cooldown = {fmt_float(row["attack_cooldown"])}',
        f'experience_value = {int(float(row["experience_value"]))}',
        f'loot_weight = {fmt_float(row["loot_weight"])}',
    ]

    int_params = {"burst_count"}
    for param in ["heal_amount", "heal_radius", "heal_cooldown", "burst_count",
                  "burst_interval", "projectile_speed", "shield_hp",
                  "suicide_radius", "suicide_damage"]:
        val = row.get(param, "").strip()
        if val and float(val) != 0.0:
            lines.append(f'{param} = {int(float(val)) if param in int_params else fmt_float(val)}')

    if fmt_bool(row.get("is_elite") or "") == "true":
        lines.append("is_elite = true")

    if scene_path:
        lines.append(f'scene_path = "{escape_tres_str(scene_path)}"')
    else:
        lines.append('scene_path = ""')
    lines.append(f'projectile_scene = {proj_ref}')

    if is_boss:
        def _int_field(key: str, default: str) -> int:
            v = row.get(key, "").strip()
            return int(float(v)) if v else int(default)

        def _float_field(key: str, default: str) -> str:
            v = row.get(key, "").strip()
            return fmt_float(v) if v else fmt_float(default)

        lines.extend([
            f'boss_phase = {_int_field("boss_phase", "1")}',
            f'phase_count = {_int_field("phase_count", "1")}',
            f'enrage_hp_threshold = {_float_field("enrage_hp_threshold", "0.3")}',
            f'enrage_speed_mult = {_float_field("enrage_speed_mult", "1.5")}',
            f'enrage_damage_mult = {_float_field("enrage_damage_mult", "1.5")}',
            f'special_ability_ids = {fmt_string_array(row.get("special_ability_ids", ""))}',
            f'intro_dialog_id = "{escape_tres_str(row.get("intro_dialog_id", ""))}"',
            f'death_dialog_id = "{escape_tres_str(row.get("death_dialog_id", ""))}"',
        ])

    # Documentation-Felder verbatim (CSV haelt bereits die .tres-innere Form; rohe Quotes/Newlines escapen).
    for doc_field in ["description", "spec_stats"]:
        doc_val = row.get(doc_field, "")
        if doc_val and doc_val.strip():
            lines.append(f'{doc_field} = "{escape_tres_str(doc_val)}"')

    return "\n".join(lines) + "\n"


def find_orphaned_tres(enemies_dir: Path, known_ids: set) -> list[Path]:
    orphans = []
    for tres_path in enemies_dir.rglob("*_data.tres"):
        stem = tres_path.stem.replace("_data", "").replace("_boss", "")
        candidate = re.sub(r"_boss$", "", stem)
        if candidate not in known_ids and stem not in known_ids:
            orphans.append(tres_path)
    return orphans


def import_characters() -> None:
    dest = RESOURCES / "characters"
    with open(DATA_DIR / "characters.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        cid = row["character_id"]
        path = dest / f"{cid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_character_tres(row, uid), encoding="utf-8")
    print(f"Imported {len(rows)} characters")


def import_enemies() -> None:
    dest_root = RESOURCES / "enemies"
    written_ids = set()
    with open(DATA_DIR / "enemies.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        eid = row["enemy_id"]
        zone = row.get("zone", "01_office")
        dest = dest_root / zone
        dest.mkdir(parents=True, exist_ok=True)
        path = dest / f"{eid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_enemy_tres(row, uid, is_boss=False), encoding="utf-8")
        written_ids.add(eid)
    orphans = find_orphaned_tres(dest_root, written_ids)
    print(f"Imported {len(rows)} enemies")
    if orphans:
        print("Nicht referenzierte .tres (möglicherweise umbenannt):")
        for o in orphans:
            print(f"  {o.relative_to(ROOT)}")


def import_bosses() -> None:
    dest_root = RESOURCES / "bosses"
    with open(DATA_DIR / "bosses.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        bid = row["enemy_id"]
        zone = row.get("zone", "01_office")
        dest = dest_root / zone
        dest.mkdir(parents=True, exist_ok=True)
        path = dest / f"{bid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_enemy_tres(row, uid, is_boss=True), encoding="utf-8")
    print(f"Imported {len(rows)} bosses")


if __name__ == "__main__":
    import_characters()
    import_enemies()
    import_bosses()

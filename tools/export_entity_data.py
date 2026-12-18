"""Einmalige Migration: liest .tres-Dateien und schreibt characters/enemies/bosses.csv."""
import csv
import re
from pathlib import Path

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
RESOURCES = ROOT / "meat-machine-cycle" / "resources"

BEHAVIOR_INT_TO_NAME = {
    "0": "PATROL_CHASE", "1": "RANGED_BURST", "2": "TANK_SHIELD",
    "3": "SUICIDE", "4": "SUPPORT",
}

CHARACTER_COLUMNS = [
    "character_id", "character_name", "portrait_path",
    "max_health", "movement_speed", "base_damage", "pickup_radius",
    "crit_chance", "crit_multiplier", "dodge_chance", "armor",
    "passive_damage_mult", "passive_luck", "passive_xp_mult",
    "passive_ability_id", "starting_weapon_id", "preferred_tags",
    "is_unlocked", "unlock_requirement", "scene_path",
    "spritesheet_path", "card_sprite_path",
    "sprite_hframes", "sprite_vframes", "sprite_total_frames",
    "description", "flavor_text",
]

ENEMY_COLUMNS = [
    "enemy_id", "display_name", "zone", "behavior_type",
    "max_health", "damage_on_contact", "move_speed",
    "attack_range", "attack_cooldown", "experience_value", "loot_weight",
    "scene_path", "projectile_scene_path",
    "heal_amount", "heal_radius", "heal_cooldown",
    "burst_count", "burst_interval", "projectile_speed",
    "shield_hp",
    "suicide_radius", "suicide_damage",
    "description", "spec_stats", "is_elite",
]

BOSS_COLUMNS = ENEMY_COLUMNS + [
    "boss_phase", "phase_count",
    "enrage_hp_threshold", "enrage_speed_mult", "enrage_damage_mult",
    "special_ability_ids", "intro_dialog_id", "death_dialog_id",
]


def parse_tres(path: Path) -> dict:
    content = path.read_text(encoding="utf-8")
    lines = content.split("\n")
    result: dict = {}

    header = lines[0]
    m = re.search(r'uid="([^"]+)"', header)
    result["_uid"] = m.group(1) if m else None
    m = re.search(r'script_class="([^"]+)"', header)
    result["_script_class"] = m.group(1) if m else None

    ext_res: dict[str, str] = {}
    for line in lines:
        if line.startswith("[ext_resource"):
            pm = re.search(r'path="([^"]+)"', line)
            im = re.search(r'id="([^"]+)"', line)
            if pm and im:
                ext_res[im.group(1)] = pm.group(1)
    result["_ext_resources"] = ext_res

    in_resource = False
    for line in lines:
        stripped = line.strip()
        if stripped == "[resource]":
            in_resource = True
            continue
        if in_resource and stripped.startswith("[") and stripped != "[resource]":
            break
        if in_resource and " = " in stripped:
            key, value = stripped.split(" = ", 1)
            result[key.strip()] = value.strip()

    return result


def _resolve_ext_resource(data: dict, field: str, fallback_id: str) -> str:
    ext = data.get("_ext_resources", {})
    raw = data.get(field, "")
    if raw:
        m = re.search(r'ExtResource\("([^"]+)"\)', raw)
        if m:
            return ext.get(m.group(1), "")
        if raw == "null":
            return ""
    return ext.get(fallback_id, "")


def strip_quotes(v: str) -> str:
    if v.startswith('"') and v.endswith('"'):
        return v[1:-1]
    return v


def strip_string_name(v: str) -> str:
    if v.startswith('&"') and v.endswith('"'):
        return v[2:-1]
    return strip_quotes(v)


def parse_array(v: str) -> str:
    v = v.strip("[]").strip()
    if not v:
        return ""
    items = [x.strip().strip('"') for x in v.split(",") if x.strip()]
    return "|".join(items)


def tres_to_enemy_row(data: dict, zone: str) -> dict:
    row: dict[str, str] = {
        "enemy_id": strip_string_name(data.get("enemy_id", "")),
        "display_name": strip_quotes(data.get("display_name", "")),
        "zone": zone,
        "behavior_type": BEHAVIOR_INT_TO_NAME.get(data.get("behavior_type", "0"), "PATROL_CHASE"),
        "max_health": data.get("max_health", "0.0"),
        "damage_on_contact": data.get("damage_on_contact", "0.0"),
        "move_speed": data.get("move_speed", "0.0"),
        "attack_range": data.get("attack_range", "0.0"),
        "attack_cooldown": data.get("attack_cooldown", "0.0"),
        "experience_value": data.get("experience_value", "0"),
        "loot_weight": data.get("loot_weight", "0.0"),
        "scene_path": strip_quotes(data.get("scene_path", "")),
        "projectile_scene_path": _resolve_ext_resource(data, "projectile_scene", "2_proj"),
    }
    for param in ["heal_amount", "heal_radius", "heal_cooldown", "burst_count",
                  "burst_interval", "projectile_speed", "shield_hp",
                  "suicide_radius", "suicide_damage"]:
        row[param] = data.get(param, "")
    row["description"] = strip_quotes(data.get("description", ""))
    row["spec_stats"] = strip_quotes(data.get("spec_stats", ""))
    # sparse: nur explizit gesetzte Elites landen als "true" in der CSV
    row["is_elite"] = "true" if data.get("is_elite", "") == "true" else ""
    return row


def tres_to_character_row(data: dict) -> dict:
    return {
        "character_id": strip_quotes(data.get("character_id", "")),
        "character_name": strip_quotes(data.get("character_name", "")),
        "portrait_path": _resolve_ext_resource(data, "portrait_texture", "2_portrait"),
        "max_health": data.get("max_health", "100"),
        "movement_speed": data.get("movement_speed", "100"),
        "base_damage": data.get("base_damage", "10"),
        "pickup_radius": data.get("pickup_radius", "50"),
        "crit_chance": data.get("crit_chance", "0.1"),
        "crit_multiplier": data.get("crit_multiplier", "1.5"),
        "dodge_chance": data.get("dodge_chance", "0.0"),
        "armor": data.get("armor", "5.0"),
        "passive_damage_mult": data.get("passive_damage_mult", "1.0"),
        "passive_luck": data.get("passive_luck", "0.0"),
        "passive_xp_mult": data.get("passive_xp_mult", "1.0"),
        "passive_ability_id": strip_quotes(data.get("passive_ability_id", "")),
        "starting_weapon_id": strip_quotes(data.get("starting_weapon_id", "")),
        "preferred_tags": parse_array(data.get("preferred_tags", "[]")),
        "is_unlocked": data.get("is_unlocked", "false"),
        "unlock_requirement": strip_quotes(data.get("unlock_requirement", "")),
        "scene_path": strip_quotes(data.get("scene_path", "")),
        "spritesheet_path": strip_quotes(data.get("spritesheet_path", "")),
        "card_sprite_path": strip_quotes(data.get("card_sprite_path", "")),
        "sprite_hframes": data.get("sprite_hframes", "4"),
        "sprite_vframes": data.get("sprite_vframes", "4"),
        "sprite_total_frames": data.get("sprite_total_frames", "0"),
        "description": strip_quotes(data.get("description", "")),
        "flavor_text": strip_quotes(data.get("flavor_text", "")),
    }


def export_all() -> None:
    DATA_DIR.mkdir(exist_ok=True)

    char_rows = []
    for tres_path in sorted((RESOURCES / "characters").glob("*_data.tres")):
        data = parse_tres(tres_path)
        char_rows.append(tres_to_character_row(data))

    with open(DATA_DIR / "characters.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=CHARACTER_COLUMNS)
        writer.writeheader()
        writer.writerows(char_rows)
    print(f"Exported {len(char_rows)} characters")

    enemy_rows, boss_rows = [], []
    # Route by directory: resources/enemies/ -> EnemyData, resources/bosses/ -> BossData.
    # (Verified 1:1 with script_class; guarantees lossless round-trip without file moves.)
    tagged = [(p, False) for p in sorted((RESOURCES / "enemies").rglob("*_data.tres"))]
    tagged += [(p, True) for p in sorted((RESOURCES / "bosses").rglob("*_data.tres"))]
    for tres_path, is_boss in tagged:
        zone = tres_path.parent.name
        data = parse_tres(tres_path)
        row = tres_to_enemy_row(data, zone)
        if is_boss:
            for col in ["boss_phase", "phase_count", "enrage_hp_threshold",
                        "enrage_speed_mult", "enrage_damage_mult"]:
                row[col] = data.get(col, "")
            row["special_ability_ids"] = parse_array(data.get("special_ability_ids", "[]"))
            row["intro_dialog_id"] = strip_quotes(data.get("intro_dialog_id", ""))
            row["death_dialog_id"] = strip_quotes(data.get("death_dialog_id", ""))
            boss_rows.append(row)
        else:
            enemy_rows.append(row)

    with open(DATA_DIR / "enemies.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=ENEMY_COLUMNS)
        writer.writeheader()
        writer.writerows(enemy_rows)
    print(f"Exported {len(enemy_rows)} enemies")

    with open(DATA_DIR / "bosses.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=BOSS_COLUMNS)
        writer.writeheader()
        writer.writerows(boss_rows)
    print(f"Exported {len(boss_rows)} bosses")


if __name__ == "__main__":
    export_all()

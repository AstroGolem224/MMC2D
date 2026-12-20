#!/usr/bin/env python3
"""Pack a biome's enemy spritesheets into one lossless padded GPU atlas + AtlasTexture .tres files.

Keeps all original PNG files untouched on disk.
Usage:
    python3 tools/build_enemy_atlas.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent  # meat-machine-cycle/
PAD = 4

OFFICE_SHEETS = [
    ("office_drone", "assets/biomes/01_office/enemies/trash/office_drone/office_drone_walk_4x4_256.png"),
    ("cubicle_drone", "assets/biomes/01_office/enemies/trash/of_trash_cubicle_drone_3x3_256.png"),
    ("spam_bot", "assets/biomes/01_office/enemies/trash/of_trash_spam_bot_3x3_256.png"),
    ("patch_tuesday", "assets/biomes/01_office/enemies/trash/of_trash_patch_tuesday_3x3_256.png"),
    ("firewall", "assets/biomes/01_office/enemies/trash/of_trash_firewall_3x3_256.png"),
    ("clipboard_karen", "assets/biomes/01_office/enemies/trash/of_trash_clipboard_karen_3x3_256.png"),
    ("corpo_agent", "assets/biomes/01_office/enemies/trash/of_trash_corpo_agent_3x3_256.png"),
    ("corpo_drone", "assets/biomes/01_office/enemies/trash/of_trash_corpo_drone_3x3_256.png"),
    ("hr_manager", "assets/biomes/01_office/enemies/elites/of_elite_hr_manager_3x3_256.png"),
    ("compliance_officer", "assets/biomes/01_office/enemies/elites/of_elite_compliance_officer_3x3_256.png"),
    ("performance_reviewer", "assets/biomes/01_office/enemies/elites/of_elite_performance_reviewer_3x3_256.png"),
    ("hopper_zecke", "assets/biomes/05_fleshtek_lab/enemies/trash/hopper_zecke/hopper_zecke.png"),
    ("abteilungsleiter", "assets/biomes/01_office/enemies/bosses/abteilungsleiter/der_abteilungsleiter_mini_boss_spritesheet6x6.png"),
    ("printer_elite", "assets/biomes/01_office/enemies/bosses/printer_jam/printer_jam_mini_boss.png"),
]


def build_atlas(out_dir: Path, atlas_name: str, entries: list[tuple[str, str]], cols: int = 4) -> None:
    images: list[tuple[str, Image.Image]] = []
    max_w = 0
    max_h = 0
    for key, rel in entries:
        src = ROOT / rel
        if not src.exists():
            raise FileNotFoundError(f"Missing sheet: {src}")
        im = Image.open(src).convert("RGBA")
        images.append((key, im))
        max_w = max(max_w, im.width)
        max_h = max(max_h, im.height)

    cell_w = max_w + PAD * 2
    cell_h = max_h + PAD * 2
    rows = (len(images) + cols - 1) // cols
    atlas_w = cols * cell_w
    atlas_h = rows * cell_h
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))

    out_dir.mkdir(parents=True, exist_ok=True)
    atlas_png = out_dir / f"{atlas_name}.png"
    res_dir = out_dir.relative_to(ROOT).as_posix()

    for idx, (key, im) in enumerate(images):
        c = idx % cols
        r = idx // cols
        x = c * cell_w + PAD
        y = r * cell_h + PAD
        atlas.paste(im, (x, y))
        tres = out_dir / f"{key}_atlas.tres"
        tres.write_text(
            "[gd_resource type=\"AtlasTexture\" load_steps=2 format=3]\n\n"
            f"[ext_resource type=\"Texture2D\" path=\"res://{res_dir}/{atlas_name}.png\" id=\"1_atlas\"]\n\n"
            "[resource]\n"
            "atlas = ExtResource(\"1_atlas\")\n"
            f"region = Rect2({x}, {y}, {im.width}, {im.height})\n",
            encoding="utf-8",
        )

    atlas.save(atlas_png, optimize=False)
    print(f"Wrote {atlas_png} ({atlas_w}x{atlas_h}) with {len(images)} AtlasTextures")


if __name__ == "__main__":
    build_atlas(ROOT / "assets/biomes/01_office/enemies/atlas", "office_enemies_atlas", OFFICE_SHEETS, cols=4)

#!/usr/bin/env python3
"""Pack biome enemy spritesheets into lossless padded GPU atlases + AtlasTexture .tres files.

Keeps all original PNG files untouched on disk.
Usage:
    python3 tools/build_enemy_atlas.py              # rebuild 01_office atlas
    python3 tools/build_enemy_atlas.py --biomes-all # pack biomes 02_server_room..09_cloud & patch .tscn refs
"""
import argparse
import re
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

OTHER_BIOMES = [
    "02_server_room",
    "03_ceo",
    "04_cafeteria",
    "05_fleshtek_lab",
    "06_recycling",
    "07_fleshtek_outpost",
    "08_gym",
    "09_cloud",
]

EXT_TEX_RE = re.compile(r'path="res://([^"]+\.png)"')


def build_grid_atlas(out_dir: Path, atlas_name: str, entries: list[tuple[str, str]], cols: int = 4) -> None:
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
        _write_tres(out_dir / f"{key}_atlas.tres", f"{res_dir}/{atlas_name}.png", x, y, im.width, im.height)

    atlas.save(atlas_png, optimize=False)
    print(f"Wrote {atlas_png} ({atlas_w}x{atlas_h}) with {len(images)} AtlasTextures")


def _write_tres(tres_path: Path, atlas_res_path: str, x: int, y: int, w: int, h: int) -> None:
    tres_path.write_text(
        '[gd_resource type="AtlasTexture" load_steps=2 format=3]\n\n'
        f'[ext_resource type="Texture2D" path="res://{atlas_res_path}" id="1_atlas"]\n\n'
        "[resource]\n"
        'atlas = ExtResource("1_atlas")\n'
        f"region = Rect2({x}, {y}, {w}, {h})\n",
        encoding="utf-8",
    )


def build_shelf_atlas(biome: str, max_atlas_w: int = 3200, max_sheet_dim: int = 1024) -> None:
    scene_dir = ROOT / "scenes/enemies" / biome
    out_dir = ROOT / "assets/biomes" / biome / "enemies/atlas"
    atlas_name = f"{biome}_enemies_atlas"

    # Collect unique non-boss sheets belonging to this biome (and not already atlased in 01_office).
    office_paths = {rel for _, rel in OFFICE_SHEETS}
    rel_to_key: dict[str, str] = {}
    rel_to_tscns: dict[str, list[Path]] = {}
    for tscn in sorted(scene_dir.glob("*.tscn")):
        stem = tscn.stem
        if "boss" in stem or stem in ("korruption_schild",):
            continue
        txt = tscn.read_text(encoding="utf-8", errors="ignore")
        for m in EXT_TEX_RE.finditer(txt):
            rel = m.group(1)
            if f"assets/biomes/{biome}/enemies/" not in rel:
                continue
            if "/atlas/" in rel or rel in office_paths or "/bosses/" in rel:
                continue
            fp = ROOT / rel
            if not fp.exists():
                continue
            w, h = Image.open(fp).size
            if max(w, h) > max_sheet_dim:
                continue
            if rel not in rel_to_key:
                # Stable key from texture stem (handles shared sheets cleanly).
                clean = re.sub(r"[^a-zA-Z0-9_]+", "_", Path(rel).stem).strip("_").lower()
                if clean in rel_to_key.values():
                    clean = f"{clean}_{len(rel_to_key)}"
                rel_to_key[rel] = clean
            rel_to_tscns.setdefault(rel, []).append(tscn)

    if len(rel_to_key) < 2:
        print(f"Skipping {biome}: only {len(rel_to_key)} packable sheet(s)")
        return

    items: list[tuple[str, str, Image.Image]] = []
    for rel, key in rel_to_key.items():
        im = Image.open(ROOT / rel).convert("RGBA")
        items.append((key, rel, im))
    # Sort tallest first for compact shelf packing.
    items.sort(key=lambda t: (-t[2].height, -t[2].width, t[0]))

    placements: list[tuple[str, str, Image.Image, int, int]] = []
    cur_x = PAD
    cur_y = PAD
    row_h = 0
    used_w = 0
    for key, rel, im in items:
        if cur_x + im.width + PAD > max_atlas_w and cur_x > PAD:
            cur_x = PAD
            cur_y += row_h + PAD
            row_h = 0
        placements.append((key, rel, im, cur_x, cur_y))
        cur_x += im.width + PAD
        used_w = max(used_w, cur_x)
        row_h = max(row_h, im.height)
    atlas_w = used_w
    atlas_h = cur_y + row_h + PAD
    assert atlas_w <= 4096 and atlas_h <= 4096, f"{biome} atlas too large: {atlas_w}x{atlas_h}"

    out_dir.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))
    atlas_png = out_dir / f"{atlas_name}.png"
    res_dir = out_dir.relative_to(ROOT).as_posix()

    patched_tscns = 0
    for key, rel, im, x, y in placements:
        atlas.paste(im, (x, y))
        tres_path = out_dir / f"{key}_atlas.tres"
        _write_tres(tres_path, f"{res_dir}/{atlas_name}.png", x, y, im.width, im.height)
        tres_res = f"res://{res_dir}/{key}_atlas.tres"
        old_res = f"res://{rel}"
        for tscn in rel_to_tscns.get(rel, []):
            txt = tscn.read_text(encoding="utf-8")
            # Remove stale UID on the replaced ext_resource line so Godot resolves the .tres cleanly.
            new_txt = re.sub(
                r'(\[ext_resource type="Texture2D")\s+uid="[^"]*"(\s+path="' + re.escape(old_res) + r'")',
                r'\1\2',
                txt,
            ).replace(f'path="{old_res}"', f'path="{tres_res}"')
            if new_txt != txt:
                tscn.write_text(new_txt, encoding="utf-8")
                patched_tscns += 1

    atlas.save(atlas_png, optimize=False)
    print(f"Wrote {atlas_png} ({atlas_w}x{atlas_h}) with {len(placements)} sheets, patched {patched_tscns} refs")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--biomes-all", action="store_true", help="Pack biomes 02..09 and patch .tscn refs")
    ap.add_argument("--office", action="store_true", help="Rebuild 01_office atlas")
    args = ap.parse_args()
    if args.biomes_all:
        for b in OTHER_BIOMES:
            build_shelf_atlas(b)
    if args.office or not args.biomes_all:
        build_grid_atlas(ROOT / "assets/biomes/01_office/enemies/atlas", "office_enemies_atlas", OFFICE_SHEETS, cols=4)

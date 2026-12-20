"""SWARM-UX-14 — Statische Pixel-/Style-Invarianten fuer .tscn-Szenen.

Schuetzt die Pixeldichte-Konvention der Enemy-Sprites gegen stille Regressionen
bei neuen Spritesheets (z.B. Biom-5-Umstellung): Scale x Framehoehe muss in
einem erlaubten Welt-Pixel-Korridor liegen, und niemand darf versehentlich
einen Linear-Texture-Filter in eine Szene exportieren (Pixelart = Nearest).

Stand der Vermessung (2026-06-11, 125 Sprites):
  Trash:   ~50-128 Welt-px Zielhoehe
  Bosse:   ~225 Welt-px (einheitlich), Spezialfaelle siehe BIG_ALLOWLIST

Run: python -m pytest tests/swarm_pixel_invariants.py -v
"""
import re
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Korridore in Welt-Pixeln (Framehoehe x scale.y)
TRASH_MIN, TRASH_MAX = 40.0, 130.0
BOSS_MIN, BOSS_MAX = 130.0, 320.0

# Bewusste Ausnahmen oberhalb des Trash-Korridors, die nicht "boss" im Namen
# tragen (Mini-Bosse / Riesen-Gegner) — neue Eintraege hier nur mit Absicht.
BIG_ALLOWLIST = {
    "ceo_mech.tscn",              # 450 px — Finalboss-Mech, bewusst riesig
    "fleischwolf_ki.tscn",        # 225 px — Boss ohne 'boss' im Dateinamen
    "gym_kpi_monster.tscn",       # 150 px — Miniboss
    "server_rack_kuehlsystem.tscn",
    "server_rack_prozessor.tscn",
    "server_rack_speicher.tscn",
}
ABSOLUTE_MAX = 470.0

# Linear-Filter-Familie der CanvasItem.TextureFilter-Enum (2/4/6) ist fuer
# Pixelart verboten; 0 (inherit) und 1 (nearest) sind ok.
FORBIDDEN_FILTERS = {"2", "4", "6"}


def _png_size(path: Path):
    with open(path, "rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", head[16:24])


try:
    from PIL import Image as _PILImage
except ImportError:
    _PILImage = None


def _resolve_atlas_tres(tres_path: Path) -> tuple[Path, tuple[int, int, int, int]] | None:
    text = tres_path.read_text(encoding="utf-8", errors="replace")
    m_atlas = re.search(r'\[ext_resource type="Texture2D"[^\]]*?path="res://([^"]+)"', text)
    m_reg = re.search(r"region = Rect2\(([0-9.]+), ([0-9.]+), ([0-9.]+), ([0-9.]+)\)", text)
    if not m_atlas or not m_reg:
        return None
    img_path = ROOT / m_atlas.group(1)
    if not img_path.exists():
        return None
    x, y, w, h = (int(round(float(m_reg.group(i)))) for i in range(1, 5))
    return img_path, (x, y, x + w, y + h)


def _visible_frame_height(path: Path, hframes: int, vframes: int, region: tuple[int, int, int, int] | None = None) -> float | None:
    if _PILImage is not None:
        with _PILImage.open(path) as im:
            rgba = im.convert("RGBA")
            if region is not None:
                rgba = rgba.crop(region)
            fw = max(1, rgba.width // max(1, hframes))
            fh = max(1, rgba.height // max(1, vframes))
            cell = rgba.crop((0, 0, fw, fh))
            mask = cell.getchannel("A").point(lambda a: 255 if a > 13 else 0)
            bbox = mask.getbbox()
            return float(bbox[3] - bbox[1]) if bbox else float(fh)
    if region is not None:
        return (region[3] - region[1]) / max(1, vframes)
    size = _png_size(path)
    if not size:
        return None
    return size[1] / max(1, vframes)


def _iter_sprite_densities():
    """Yield (tscn-relpath, visible_frame_height*scale_y) fuer alle Enemy-Sprites."""
    for tscn in sorted((ROOT / "scenes" / "enemies").rglob("*.tscn")):
        text = tscn.read_text(encoding="utf-8", errors="replace")
        ext = re.findall(
            r'\[ext_resource type="Texture2D"[^\]]*?path="res://([^"]+)"[^\]]*?id="([^"]+)"',
            text,
        )
        id2path = {rid: rpath for rpath, rid in ext}
        for block in re.split(r"\n(?=\[node )", text):
            mtex = re.search(r'texture = ExtResource\("([^"]+)"\)', block)
            mscale = re.search(r"scale = Vector2\(([0-9.]+), ([0-9.]+)\)", block)
            if not mtex or not mscale:
                continue
            rel = id2path.get(mtex.group(1), "")
            region = None
            if rel.endswith(".png"):
                png = ROOT / rel
            elif rel.endswith("_atlas.tres"):
                resolved = _resolve_atlas_tres(ROOT / rel)
                if resolved is None:
                    continue
                png, region = resolved
            else:
                continue
            if not png.exists():
                continue
            hf = re.search(r"hframes = (\d+)", block)
            vf = re.search(r"vframes = (\d+)", block)
            vis_h = _visible_frame_height(
                png,
                int(hf.group(1)) if hf else 1,
                int(vf.group(1)) if vf else 1,
                region=region,
            )
            if vis_h is None:
                continue
            yield tscn.relative_to(ROOT).as_posix(), vis_h * float(mscale.group(2))


def test_enemy_sprite_density_corridor() -> None:
    violations = []
    seen = 0
    for rel, density in _iter_sprite_densities():
        seen += 1
        name = rel.rsplit("/", 1)[-1]
        if density > ABSOLUTE_MAX:
            violations.append(f"{rel}: {density:.1f}px > absolutes Maximum {ABSOLUTE_MAX}")
        elif density <= TRASH_MAX:
            if density < TRASH_MIN:
                violations.append(f"{rel}: {density:.1f}px unter Trash-Minimum {TRASH_MIN}")
        elif "boss" in name or name in BIG_ALLOWLIST:
            pass  # Boss-/Allowlist-Korridor bis ABSOLUTE_MAX
        else:
            violations.append(
                f"{rel}: {density:.1f}px ueber Trash-Korridor ({TRASH_MAX}) "
                f"und weder 'boss' im Namen noch in BIG_ALLOWLIST"
            )
    assert seen >= 100, f"Scan fand nur {seen} Sprites — Parser/Pfad kaputt?"
    assert not violations, "Pixeldichte-Verstoesse:\n" + "\n".join(violations)


def test_no_linear_texture_filter_in_scenes() -> None:
    violations = []
    for tscn in sorted((ROOT / "scenes").rglob("*.tscn")):
        text = tscn.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r"texture_filter = (\d+)", text):
            if m.group(1) in FORBIDDEN_FILTERS:
                violations.append(
                    f"{tscn.relative_to(ROOT).as_posix()}: texture_filter = {m.group(1)} (Linear)"
                )
    assert not violations, "Linear-Filter in Pixelart-Szenen:\n" + "\n".join(violations)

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


def _iter_sprite_densities():
    """Yield (tscn-relpath, frame_height*scale_y) fuer alle Enemy-Sprites."""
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
            if not rel.endswith(".png"):
                continue
            png = ROOT / rel
            if not png.exists():
                continue
            size = _png_size(png)
            if not size:
                continue
            vf = re.search(r"vframes = (\d+)", block)
            frame_h = size[1] / (int(vf.group(1)) if vf else 1)
            yield tscn.relative_to(ROOT).as_posix(), frame_h * float(mscale.group(2))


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

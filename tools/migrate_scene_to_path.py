#!/usr/bin/env python3
"""Einmalige Migration: scene = ExtResource("2_scene") → scene_path = "..." in .tres Dateien."""
import re
import sys
from pathlib import Path

TRES_DIRS = [
    Path("meat-machine-cycle/resources/enemies"),
    Path("meat-machine-cycle/resources/bosses"),
]

EXT_RESOURCE_RE = re.compile(
    r'\[ext_resource type="PackedScene" path="([^"]+)" id="2_scene"\]\n'
)
SCENE_REF_RE = re.compile(r'^scene = ExtResource\("2_scene"\)$', re.MULTILINE)
LOAD_STEPS_RE = re.compile(r'(load_steps=)(\d+)')


def migrate_file(path: Path, dry_run: bool) -> bool:
    text = path.read_text(encoding="utf-8")

    m = EXT_RESOURCE_RE.search(text)
    if not m:
        return False  # nicht betroffen

    scene_path = m.group(1)

    # ext_resource Zeile entfernen
    new_text = EXT_RESOURCE_RE.sub("", text)
    # scene = ExtResource(...) → scene_path = "..."
    new_text = SCENE_REF_RE.sub(f'scene_path = "{scene_path}"', new_text)
    # load_steps dekrementieren
    def decrement(match):
        return match.group(1) + str(int(match.group(2)) - 1)
    new_text = LOAD_STEPS_RE.sub(decrement, new_text, count=1)

    if dry_run:
        print(f"[DRY] {path}: scene_path = \"{scene_path}\"")
        return True

    path.write_text(new_text, encoding="utf-8")
    print(f"[OK]  {path}")
    return True


def main():
    dry_run = "--dry-run" in sys.argv
    for d in TRES_DIRS:
        if not d.is_dir():
            sys.exit(f"Verzeichnis nicht gefunden: {d} — Skript vom Repo-Root ausführen")
    changed = 0
    for d in TRES_DIRS:
        for f in sorted(d.rglob("*.tres")):
            if migrate_file(f, dry_run):
                changed += 1
    print(f"\n{'[DRY] ' if dry_run else ''}Geändert: {changed} Dateien")


if __name__ == "__main__":
    main()

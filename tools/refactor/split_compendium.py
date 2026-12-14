#!/usr/bin/env python3
"""Split Master_Compendium.md into topical (docs/world/) and section (docs/compendium/) files.

The Master_Compendium.md is a 32k-line consolidation of 151+ source files
grouped under 13 top-level (##) sections. This script produces:

  docs/world/biomes.md          Topical aggregate
  docs/world/enemies.md         Topical aggregate (Chapter 6 minus bosses + GDD enemy design)
  docs/world/bosses.md          Topical aggregate (boss-only entries from Chapter 6)
  docs/world/weapons.md         Topical aggregate
  docs/world/prompt_rules.md    AI prompt content
  docs/world/entity_bible.md    Entity Bible V2.0 + Appendix 01 + Entity Data System

  docs/compendium/<slug>.md     One file per ## section
  docs/compendium/index.md      TOC + Source Map + assembly notes + pointers to world/

Master_Compendium.md is left in place untouched.
"""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Master_Compendium.md"
WORLD_DIR = ROOT / "docs" / "world"
COMP_DIR = ROOT / "docs" / "compendium"

HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*$")
FENCE_RE = re.compile(r"^\s*(```|~~~)")


def load_lines() -> list[str]:
    return SRC.read_text(encoding="utf-8").splitlines()


def index_headings(lines: list[str]) -> list[tuple[int, int, str]]:
    """Return list of (line_no, level, title) for real markdown headings.

    Skips lines inside fenced code blocks so that `### Before:` style code
    comments are not misidentified as headings.
    """
    out: list[tuple[int, int, str]] = []
    in_fence = False
    fence_marker: str | None = None
    for i, line in enumerate(lines):
        fm = FENCE_RE.match(line)
        if fm:
            marker = fm.group(1)
            if not in_fence:
                in_fence = True
                fence_marker = marker
            elif fence_marker and line.lstrip().startswith(fence_marker):
                in_fence = False
                fence_marker = None
            continue
        if in_fence:
            continue
        m = HEADING_RE.match(line)
        if m:
            out.append((i, len(m.group(1)), m.group(2).strip()))
    return out


def find_first(headings, title: str, level: int | None = None, after: int = 0):
    for i, lvl, t in headings:
        if i < after:
            continue
        if t == title and (level is None or lvl == level):
            return i, lvl
    raise KeyError(f"Heading not found: '{title}' (level={level})")


def section_range(headings, start_line: int, start_level: int, total_lines: int) -> tuple[int, int]:
    """Returns (start_inclusive, end_exclusive) where end is the next heading at <= start_level."""
    for i, lvl, _ in headings:
        if i > start_line and lvl <= start_level:
            return start_line, i
    return start_line, total_lines


def extract(lines, headings, title: str, level: int | None = None, after: int = 0) -> str:
    start, lvl = find_first(headings, title, level=level, after=after)
    s, e = section_range(headings, start, lvl, len(lines))
    return "\n".join(lines[s:e]).rstrip() + "\n"


def is_boss_heading(title: str) -> bool:
    t = title.strip()
    if "(Boss)" in t or "(Mini-Boss)" in t or "(Boss Phase" in t:
        return True
    if t.endswith("Bosses"):
        return True
    if "(Tribunal Member)" in t:
        # HR-Tribunal members are mini-boss components — group with bosses
        return True
    return False


def slugify(title: str) -> str:
    t = title.lower()
    t = re.sub(r"[&]", "and", t)
    t = re.sub(r"[^\w\s-]", "", t)
    t = re.sub(r"\s+", "_", t.strip())
    return t


def split_chapter_six(lines, headings) -> tuple[str, str]:
    """Split Chapter 6 — Enemies & Bosses into separate enemies + bosses streams.

    Both files preserve the biome (h5) structure; each h6 entry is routed to
    enemies or bosses based on its title.
    """
    start, lvl = find_first(headings, "Chapter 6 — Enemies & Bosses", level=4)
    _, end = section_range(headings, start, lvl, len(lines))

    inner = [(i, l, t) for i, l, t in headings if start <= i < end]

    biomes: list[tuple[int, int, str, list[tuple[int, int, str, bool]]]] = []
    # Each entry: (h5_line, h5_end_placeholder, h5_title, [(h6_line, h6_end, h6_title, is_boss)])
    current_biome: list | None = None
    first_h5_line: int | None = None

    h5_positions = [(i, t) for i, l, t in inner if l == 5]
    h6_positions = [(i, l, t) for i, l, t in inner if l == 6]

    for idx, (line_no, title) in enumerate(h5_positions):
        if first_h5_line is None:
            first_h5_line = line_no
        h5_end = h5_positions[idx + 1][0] if idx + 1 < len(h5_positions) else end
        items: list[tuple[int, int, str, bool]] = []
        h6_in_biome = [(i, l, t) for i, l, t in h6_positions if line_no < i < h5_end]
        for j, (h6_line, _, h6_title) in enumerate(h6_in_biome):
            h6_end = h6_in_biome[j + 1][0] if j + 1 < len(h6_in_biome) else h5_end
            items.append((h6_line, h6_end, h6_title, is_boss_heading(h6_title)))
        biomes.append((line_no, h5_end, title, items))

    chapter_intro = "\n".join(lines[start + 1:first_h5_line]).strip() if first_h5_line else ""

    enemies_chunks: list[str] = [
        "# Enemies\n",
        "_Aggregated from Master_Compendium.md → Chapter 6 — Enemies & Bosses (non-boss entries) and adjoining GDD/briefing material._\n",
    ]
    bosses_chunks: list[str] = [
        "# Bosses\n",
        "_Aggregated from Master_Compendium.md → Chapter 6 — Enemies & Bosses (boss + mini-boss entries only)._\n",
    ]
    if chapter_intro:
        enemies_chunks.append(chapter_intro)
        bosses_chunks.append(chapter_intro)

    for h5_line, h5_end, h5_title, items in biomes:
        enemies_chunks.append(f"\n## {h5_title}\n")
        bosses_chunks.append(f"\n## {h5_title}\n")
        biome_intro_end = items[0][0] if items else h5_end
        biome_intro = "\n".join(lines[h5_line + 1:biome_intro_end]).strip()
        if biome_intro:
            enemies_chunks.append(biome_intro)
            bosses_chunks.append(biome_intro)

        enemy_items = [it for it in items if not it[3]]
        boss_items = [it for it in items if it[3]]

        for h6_line, h6_end, h6_title, _ in enemy_items:
            body = "\n".join(lines[h6_line:h6_end]).rstrip()
            # Demote h6 → h3 inside the new file (file top is h1, biome is h2)
            body = re.sub(r"^###### ", "### ", body, count=1, flags=re.MULTILINE)
            enemies_chunks.append(body)

        for h6_line, h6_end, h6_title, _ in boss_items:
            body = "\n".join(lines[h6_line:h6_end]).rstrip()
            body = re.sub(r"^###### ", "### ", body, count=1, flags=re.MULTILINE)
            bosses_chunks.append(body)

    return "\n\n".join(enemies_chunks) + "\n", "\n\n".join(bosses_chunks) + "\n"


def build_topical_files(lines, headings) -> dict[Path, str]:
    out: dict[Path, str] = {}

    enemies_md, bosses_md = split_chapter_six(lines, headings)

    # Append related GDD / briefing / docs material to enemies
    enemy_extras = []
    enemy_extras.append("\n---\n\n## GDD v4 — 4. Enemy Design\n")
    enemy_extras.append(extract(lines, headings, "4. Enemy Design", level=4))
    enemy_extras.append("\n---\n\n## NotebookLM Briefing — Enemy Surface\n")
    enemy_extras.append(extract(lines, headings, "Enemy Surface", level=4))
    enemy_extras.append("\n---\n\n## Enemy Reorganization Mapping\n")
    enemy_extras.append(extract(lines, headings, "Enemy Reorganization Mapping", level=3))
    enemy_extras.append("\n---\n\n## New Enemies — Expansion Pack\n")
    enemy_extras.append(extract(lines, headings, "MEAT MACHINE CYCLE — New Enemies (Expansion Pack)", level=3))
    enemies_md = enemies_md.rstrip() + "\n" + "\n".join(enemy_extras)
    out[WORLD_DIR / "enemies.md"] = enemies_md

    out[WORLD_DIR / "bosses.md"] = bosses_md

    # Biomes aggregate
    biomes_chunks = [
        "# Biomes\n",
        "_Aggregated from Master_Compendium.md: Chapter 7, GDD §5 Level & Biome Structure, NotebookLM Biome Map, Biome Dashboard plan/spec._\n",
        "## Chapter 7 — Biomes & Arenas\n",
        extract(lines, headings, "Chapter 7 — Biomes & Arenas", level=4),
        "\n---\n",
        "## GDD v4 — 5. Level & Biome Structure\n",
        extract(lines, headings, "5. Level & Biome Structure", level=4),
        "\n---\n",
        "## NotebookLM Briefing — Biome Map\n",
        extract(lines, headings, "Biome Map", level=4),
        "\n---\n",
        "## Biome Narrative Progression\n",
        extract(lines, headings, "Biome Narrative Progression", level=5),
        "\n---\n",
        "## Biome Dashboard — Implementation Plan\n",
        extract(lines, headings, "Biome Dashboard Implementation Plan", level=3),
    ]
    out[WORLD_DIR / "biomes.md"] = "\n".join(biomes_chunks).rstrip() + "\n"

    # Weapons aggregate
    weapons_chunks = [
        "# Weapons\n",
        "_Aggregated from Master_Compendium.md: Chapter 8, GDD §3 Weapons, NotebookLM Weapon Surface._\n",
        "## Chapter 8 — Weapons & Projectiles\n",
        extract(lines, headings, "Chapter 8 — Weapons & Projectiles", level=4),
        "\n---\n",
        "## GDD v4 — 3. Weapons\n",
        extract(lines, headings, "3. Weapons", level=4),
        "\n---\n",
        "## NotebookLM Briefing — Weapon Surface\n",
        extract(lines, headings, "Weapon Surface", level=4),
    ]
    out[WORLD_DIR / "weapons.md"] = "\n".join(weapons_chunks).rstrip() + "\n"

    # Entity Bible aggregate
    entity_chunks = [
        "# Entity Bible\n",
        "_Aggregated from Master_Compendium.md: Entity Data System, Entity Bible V2.0, Entity Bible Appendix 01._\n",
        "## Entity Data System\n",
        extract(lines, headings, "Entity Data System", level=3),
        "\n---\n",
        "## Entity Bible V2.0\n",
        extract(lines, headings, "MEAT MACHINE CYCLE — Entity Bible V2.0", level=3),
        "\n---\n",
        "## Entity Bible Appendix 01\n",
        extract(lines, headings, "MEAT MACHINE CYCLE — Entity Bible Appendix 01", level=3),
    ]
    out[WORLD_DIR / "entity_bible.md"] = "\n".join(entity_chunks).rstrip() + "\n"

    # Prompt rules aggregate — the whole AI Prompts & Agent Workflow ## section
    prompt_rules = (
        "# Prompt Rules & Agent Workflow\n\n"
        "_Aggregated from Master_Compendium.md → ## AI Prompts & Agent Workflow._\n\n"
        + extract(lines, headings, "AI Prompts & Agent Workflow", level=2)
    )
    out[WORLD_DIR / "prompt_rules.md"] = prompt_rules

    return out


def build_section_files(lines, headings) -> dict[Path, str]:
    out: dict[Path, str] = {}
    h2_titles = [(i, t) for i, l, t in headings if l == 2]
    skip_for_section_split = {
        "Table of Contents",
        "How this document was assembled",
        "Source Map",
    }
    for line_no, title in h2_titles:
        if title in skip_for_section_split:
            continue
        body = extract(lines, headings, title, level=2)
        slug = slugify(title)
        out[COMP_DIR / f"{slug}.md"] = body
    return out


def build_index(lines, headings, section_files: dict[Path, str], topical_files: dict[Path, str]) -> str:
    chunks: list[str] = [
        "# Master Compendium — Index\n",
        "Diese Datei ersetzt das Inhaltsverzeichnis des Master_Compendium.md.",
        "Die Originaldatei bleibt im Repo-Root unverändert und ist weiterhin die",
        "vollständige konsolidierte Quelle. Die einzelnen Dateien unter `docs/compendium/`",
        "und `docs/world/` extrahieren Teilbereiche für gezielten Zugriff.\n",
        "## Topische Aggregate (`docs/world/`)\n",
    ]
    for path in sorted(topical_files.keys()):
        chunks.append(f"- [{path.stem}](../world/{path.name})")
    chunks.append("\n## Sektions-Splits (`docs/compendium/`)\n")
    h2_titles = [t for _, l, t in headings if l == 2]
    skip = {"Table of Contents", "How this document was assembled", "Source Map"}
    for title in h2_titles:
        if title in skip:
            continue
        slug = slugify(title)
        chunks.append(f"- [{title}](./{slug}.md)")
    chunks.append("\n## Assembly Notes & Source Map\n")
    chunks.append(extract(lines, headings, "How this document was assembled", level=2))
    chunks.append("\n")
    chunks.append(extract(lines, headings, "Source Map", level=2))
    return "\n".join(chunks).rstrip() + "\n"


def main():
    lines = load_lines()
    headings = index_headings(lines)
    print(f"Parsed {len(lines)} lines, {len(headings)} headings.")

    topical = build_topical_files(lines, headings)
    sections = build_section_files(lines, headings)
    index = build_index(lines, headings, sections, topical)

    WORLD_DIR.mkdir(parents=True, exist_ok=True)
    COMP_DIR.mkdir(parents=True, exist_ok=True)

    for path, content in topical.items():
        path.write_text(content, encoding="utf-8")
        print(f"  wrote {path.relative_to(ROOT)}  ({len(content):,} chars)")
    for path, content in sections.items():
        path.write_text(content, encoding="utf-8")
        print(f"  wrote {path.relative_to(ROOT)}  ({len(content):,} chars)")

    (COMP_DIR / "index.md").write_text(index, encoding="utf-8")
    print(f"  wrote {(COMP_DIR / 'index.md').relative_to(ROOT)}  ({len(index):,} chars)")


if __name__ == "__main__":
    main()

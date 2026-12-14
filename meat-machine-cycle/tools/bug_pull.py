#!/usr/bin/env python3
"""Holt Bugs aus Supabase und appended neue ans lokale bug_reports.md.

Dedup über versteckte HTML-Marker <!-- remote:<uuid> --> pro Block.
Liest SUPABASE_URL + SUPABASE_SERVICE_KEY aus tools/.env (nicht committed).
"""
from __future__ import annotations

import json
import os
import re
import urllib.request
import urllib.error
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORTS_FILE = ROOT / "docs" / "bug_reports" / "bug_reports.md"
SCREENSHOT_DIR = ROOT / "docs" / "bug_reports" / "screenshots"
ENV_FILE = Path(__file__).resolve().parent / ".env"

UUID_MARKER_RE = re.compile(r"<!-- remote:([^\s]+) -->")
BUG_HEADER_RE = re.compile(r"^## Bug #(\d+)", re.MULTILINE)


def load_env() -> dict[str, str]:
    env: dict[str, str] = {}
    if ENV_FILE.exists():
        for line in ENV_FILE.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip()
    for k in ("SUPABASE_URL", "SUPABASE_SERVICE_KEY"):
        if os.environ.get(k):
            env[k] = os.environ[k]
    return env


def _http_get(url: str, headers: dict[str, str]) -> bytes:
    """Dünner urllib-Wrapper — in Tests gemockt."""
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.read()


def fetch_bugs(base_url: str, service_key: str) -> list[dict]:
    url = base_url.rstrip("/") + "/rest/v1/bugs?order=created_at.asc&select=*"
    headers = {
        "apikey": service_key,
        "Authorization": f"Bearer {service_key}",
        "Accept": "application/json",
    }
    raw = _http_get(url, headers)
    return json.loads(raw.decode("utf-8"))


def imported_uuids(existing_md: str) -> set[str]:
    return set(UUID_MARKER_RE.findall(existing_md))


def max_local_id(existing_md: str) -> int:
    ids = [int(m) for m in BUG_HEADER_RE.findall(existing_md)]
    return max(ids) if ids else 0


def filter_new(bugs: list[dict], existing_md: str) -> list[dict]:
    seen = imported_uuids(existing_md)
    return [b for b in bugs if str(b.get("id")) not in seen]


def _fmt_list(values) -> str:
    if isinstance(values, list) and values:
        return ", ".join(str(v) for v in values)
    return "(keine)"


def _ai_prompt(bug: dict) -> str:
    desc = str(bug.get("description", "")).replace("\n", " ").strip()
    weapons = _fmt_list(bug.get("weapons"))
    lines = [
        f'> Du arbeitest am Godot-4-Roguelite "Meat Machine Cycle". Reproduzierter '
        f'Bug Severity={bug.get("severity", "?")}: "{desc}". Game-State zum '
        f'Bug-Zeitpunkt: Biom={bug.get("biome_scene", "?")} Arena '
        f'{bug.get("arena_index", "?")}, Char={bug.get("character_id", "?")} '
        f'Lv{bug.get("xp_level", 0)}, aktive Waffen=[{weapons}], '
        f'Position={bug.get("position", "?")}. Event-Trace und System-Info siehe '
        f"Markdown-Block oben.",
        ">",
        "> Identifiziere zuerst die betroffene Code-Stelle anhand der "
        "Bug-Beschreibung (grep nach Stichwörtern, prüfe scripts/weapons/, "
        "scripts/enemies/, scripts/passives/, scripts/rooms/).",
        ">",
        "> Stelle Verständnisfragen wenn der Bug nicht eindeutig reproduzierbar "
        "ist — rate nicht.",
    ]
    return "\n".join(lines)


# WICHTIG: Format synchron halten mit scripts/core/bug_fetcher.gd:_build_remote_block (GDScript-Port).
def build_markdown_block(bug: dict, local_id: int, screenshot_file: str = "") -> str:
    lines = [
        f"## Bug #{local_id} — {bug.get('created_at', '?')}",
        f"<!-- remote:{bug.get('id')} -->",
        f"**Severity:** {bug.get('severity', '?')}",
        f"**Status:** {bug.get('status', 'open')}",
        f"**Tester:** {bug.get('tester_name') or '(anonym)'}",
        f"**Build:** {bug.get('build', '?')} · session {bug.get('session', '')}",
        f"**System:** {bug.get('os', '')} · {bug.get('display_server', '')} · {bug.get('gpu', '')}",
        f"**Renderer:** {bug.get('renderer', '')} · VSync {'on' if bug.get('vsync') else 'off'} · Resolution {bug.get('resolution', '')}",
        "",
        "### Run-Kontext",
        f"- **Biome:** {bug.get('biome_scene', '')} (Arena {bug.get('arena_index', '?')})",
        f"- **Run-Zeit:** {bug.get('run_time', '')} · **Biom-Zeit:** {bug.get('biome_time', '')}",
        f"- **Char:** {bug.get('character_id', '')} · **Level:** {bug.get('xp_level', 0)} · **XP:** {bug.get('xp_current', 0)}",
        f"- **HP:** {bug.get('hp', '')} · **Coins:** {bug.get('scrap', 0)}",
        f"- **Aktive Waffen:** {_fmt_list(bug.get('weapons'))}",
        f"- **Passives:** {_fmt_list(bug.get('passives'))}",
        f"- **Position:** {bug.get('position', '')}",
        "",
        "### Beschreibung",
    ]
    for dline in str(bug.get("description", "")).split("\n"):
        lines.append(f"> {dline}")
    lines.append("")
    lines.append("### Letzte 10 s Events (jüngste zuerst)")
    trace = bug.get("trace") or []
    if trace:
        lines.extend(str(t) for t in trace)
    else:
        lines.append("(keine Events im Trace-Fenster)")
    lines.append("")
    if screenshot_file:
        lines.append("### Screenshot")
        lines.append(f"![Bug {local_id}](screenshots/{screenshot_file})")
        lines.append("")
    lines.append("### Prompt für AI-Fix")
    lines.append(_ai_prompt(bug))
    lines.append("")
    lines.append("---")
    lines.append("")
    return "\n".join(lines)


def download_screenshot(url: str, local_id: int) -> str:
    if not url:
        return ""
    SCREENSHOT_DIR.mkdir(parents=True, exist_ok=True)
    fname = f"bug_{local_id:03d}_remote.png"
    try:
        data = _http_get(url, {})
        (SCREENSHOT_DIR / fname).write_bytes(data)
        return fname
    except (urllib.error.URLError, OSError) as exc:  # pragma: no cover
        print(f"  ! Screenshot-Download fehlgeschlagen ({url}): {exc}")
        return ""


def main() -> int:
    env = load_env()
    base_url = env.get("SUPABASE_URL", "")
    key = env.get("SUPABASE_SERVICE_KEY", "")
    if not base_url or not key:
        print("FEHLER: SUPABASE_URL / SUPABASE_SERVICE_KEY fehlen (tools/.env).")
        return 1

    existing = REPORTS_FILE.read_text(encoding="utf-8") if REPORTS_FILE.exists() else ""
    bugs = fetch_bugs(base_url, key)
    new_bugs = filter_new(bugs, existing)
    if not new_bugs:
        print("Keine neuen Bugs.")
        return 0

    next_id = max_local_id(existing) + 1
    blocks = []
    for bug in new_bugs:
        shot = download_screenshot(str(bug.get("screenshot_url") or ""), next_id)
        blocks.append(build_markdown_block(bug, next_id, shot))
        print(f"  + Bug #{next_id} ({bug.get('severity')}): {str(bug.get('description',''))[:60]}")
        next_id += 1

    REPORTS_FILE.parent.mkdir(parents=True, exist_ok=True)
    if not existing:
        from datetime import datetime, timezone
        header = f"# MMC Bug Reports\n\nSession started: {datetime.now(timezone.utc).isoformat()}\n\n---\n\n"
        REPORTS_FILE.write_text(header + "".join(blocks), encoding="utf-8")
    else:
        with REPORTS_FILE.open("a", encoding="utf-8") as f:
            f.write("".join(blocks))
    print(f"{len(new_bugs)} neue(r) Bug(s) → {REPORTS_FILE}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

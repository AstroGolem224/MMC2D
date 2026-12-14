#!/usr/bin/env python3
"""Generate all 9 seamless wrap-around maps (PNGs + authoritative JSONs) for MMC2D."""

from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "wrap_maps"))

from biomes_1_to_5 import (
    build_01_buero,
    build_02_server,
    build_03_ceo,
    build_04_kantine,
    build_05_recycling,
)
from biomes_6_to_9 import (
    build_06_fleshtek,
    build_07_fleshtek_outpost,
    build_08_gym,
    build_09_cloud,
)

BUILDERS = [
    ("01_buero", build_01_buero),
    ("02_server", build_02_server),
    ("03_ceo", build_03_ceo),
    ("04_kantine", build_04_kantine),
    ("05_recycling", build_05_recycling),
    ("06_fleshtek", build_06_fleshtek),
    ("07_fleshtek_outpost", build_07_fleshtek_outpost),
    ("08_gym", build_08_gym),
    ("09_cloud", build_09_cloud),
]


def main() -> int:
    selected = set(sys.argv[1:])
    t0 = time.perf_counter()
    for bid, fn in BUILDERS:
        if selected and bid not in selected:
            continue
        ts = time.perf_counter()
        res = fn()
        dt = time.perf_counter() - ts
        v = res["validation"]
        print(
            f"[OK] {bid:<20} {res['topology']:<5} {res['width']}x{res['height']} "
            f"walls={len(res['wall_rects']):<3} low_props={len(res['low_prop_rects']):<3} "
            f"anims={len(res['animated_props']):<3} open={v['open_pct']}% reach={v['reachable_pct']}% "
            f"ew={v['ew_wrap_cells']} ns={v['ns_wrap_cells']} ({dt:.2f}s)"
        )
    print(f"Done in {time.perf_counter() - t0:.2f}s.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

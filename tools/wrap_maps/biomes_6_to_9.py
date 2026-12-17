"""Wrap-around map builders for MMC2D Biomes 6 through 9 (delegating to Hybrid-A image-generator builders)."""

from __future__ import annotations

from hybrid_a_cloud import build_09_cloud_hybrid_a
from hybrid_a_fleshtek import build_06_fleshtek_hybrid_a
from hybrid_a_gym import build_08_gym_hybrid_a
from hybrid_a_outpost import build_07_fleshtek_outpost_hybrid_a


def build_06_fleshtek() -> dict:
    return build_06_fleshtek_hybrid_a()


def build_07_fleshtek_outpost() -> dict:
    return build_07_fleshtek_outpost_hybrid_a()


def build_08_gym() -> dict:
    return build_08_gym_hybrid_a()


def build_09_cloud() -> dict:
    return build_09_cloud_hybrid_a()

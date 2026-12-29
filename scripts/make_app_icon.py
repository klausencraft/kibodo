#!/usr/bin/env python3
"""Draws the Kibodo app icon ("Three rows": three keys, two keys and an orange bar) as SVG and renders
the default, dark and tinted 1024 px variants into App/Assets.xcassets with rsvg-convert.

    python3 scripts/make_app_icon.py [--out DIR]   (DIR: only write PNGs/SVGs there, for previews)

Geometry is on a 96 unit grid. The mark takes 68% of the canvas width and every key, the bar included,
has the same corner radius.
"""
from __future__ import annotations

import argparse
import shutil
import subprocess
import tempfile
from pathlib import Path

S = 1024
SCALE = S * 0.68 / 96
OFFSET = (S - 96 * SCALE) / 2
RADIUS = 6

# (x, y, width, height) on the 96 unit grid
KEYS = [(10, 14, 22, 20), (37, 14, 22, 20), (64, 14, 22, 20), (23, 38, 22, 20), (50, 38, 22, 20)]
BAR = (18, 64, 60, 20)

PALETTES = {
    "default": dict(bg="#2c3035", keys="#eceff2", bar="#ff6a2b"),
    "dark": dict(bg="#000000", keys="#eceff2", bar="#ff6a2b"),
    "tinted": dict(bg="#000000", keys="#d0d0d4", bar="#8e8e93"),
}

# App icon files per variant.
FILES = {"default": "AppIcon.png", "dark": "AppIcon-dark.png", "tinted": "AppIcon-tinted.png"}


def rect(box: tuple, fill: str) -> str:
    x, y, w, h = box
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{RADIUS}" fill="{fill}"/>'


def svg(p: dict) -> str:
    mark = "".join(rect(k, p["keys"]) for k in KEYS) + rect(BAR, p["bar"])
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <rect width="{S}" height="{S}" fill="{p['bg']}"/>
  <g transform="translate({OFFSET:.2f} {OFFSET:.2f}) scale({SCALE:.4f})">{mark}</g>
</svg>
"""


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out")
    a = ap.parse_args()
    root = Path(__file__).resolve().parent.parent
    icons = root / "App/Assets.xcassets/AppIcon.appiconset"
    out = Path(a.out) if a.out else None
    with tempfile.TemporaryDirectory() as tmp:
        for name, p in PALETTES.items():
            src = Path(tmp) / f"{name}.svg"
            src.write_text(svg(p))
            png = Path(tmp) / f"{name}.png"
            subprocess.run(["rsvg-convert", "-w", str(S), "-h", str(S), "-o", str(png), str(src)], check=True)
            if out:
                out.mkdir(parents=True, exist_ok=True)
                shutil.copy(src, out / src.name)
                shutil.copy(png, out / png.name)
                continue
            shutil.copy(png, icons / FILES[name])
            if name == "default":
                shutil.copy(png, root / "App/Assets.xcassets/AppIconImage.imageset/AppIconImage.png")
                shutil.copy(png, root / "art/readme/icon.png")
    print("written to", out or icons)


if __name__ == "__main__":
    main()

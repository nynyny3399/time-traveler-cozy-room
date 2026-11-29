"""Regenerate every 2x sketch under assets/placeholders/.

Run from repo root:  python tools/placeholder_art/build.py   (needs Pillow)
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import decor
import items
import rooms
import sorting
from cv import OUT
from PIL import Image

# decor sketches stacked into the composite preview: file, ground/centre ref point (1x), basis
PREVIEW_DECOR = [
    ("decor_back_cabinet_top_gramophone.png", (740, 439), "bottom"),  # A3 at the suggested on-floor point
    ("decor_wall_right_shelf_showcase.png", (900, 250), "center"),  # A4
]


def preview():
    base = Image.new("RGBA", (2560, 1440), (236, 230, 222, 255))
    r = OUT / "room"
    for f in ("skins/retro/window_view_retro.png", "skins/retro/wall_left_retro.png", "skins/retro/wall_right_retro.png",
              "skins/retro/floor_retro.png", "shell/room_shell.png"):
        base.alpha_composite(Image.open(r / f))
    for fname, (x, y), basis in PREVIEW_DECOR:
        im = Image.open(OUT / "decor" / fname)
        px = x * 2 - im.width // 2
        py = (y * 2 - im.height) if basis == "bottom" else (y * 2 - im.height // 2)
        base.alpha_composite(im, (px, py))
    base = base.convert("RGB")
    base.save(OUT / "_preview_room_composite.png")
    base.resize((420, 236), Image.LANCZOS).save(OUT / "_preview_room_mini_420x236.png")
    print("wrote preview composites")


if __name__ == "__main__":
    rooms.build_all()
    decor.build_all()
    sorting.build_all()
    items.build_all()
    preview()

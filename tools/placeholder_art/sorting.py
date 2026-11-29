"""Sorting-zone close-up background: opened vintage suitcase (travel_suitcase), 2560x1440."""
from __future__ import annotations

from cv import OUT, Cv

W, H = 2560, 1440
INK = (62, 44, 38, 255)

# reserved zones (2x px) — shared with the guide overlay and for wiring ClutterArea / bins later
SCATTER = (520, 480, 2040, 990)
BIN_L = (420, 1040, 1130, 1290)
BIN_R = (1430, 1040, 2140, 1290)


def _rect_pts(r):
    return [(r[0], r[1]), (r[2], r[1]), (r[2], r[3]), (r[0], r[3])]


def build(guide: bool):
    c = Cv(W, H, bg=(222, 204, 176, 255))
    # hotel-room floor planks
    for i in range(1, 8):
        y = i * H / 8
        c.stroke([(0, y), (W, y)], (200, 180, 150, 255), 8)
    for i in range(8):
        off = 240 if i % 2 else 0
        for x in range(off, W, 480):
            c.stroke([(x, i * H / 8), (x, (i + 1) * H / 8)], (200, 180, 150, 255), 8)
    # shadow + shell
    c.blurred_shape(_rect_pts((250, 120, 2310, 1420)), (60, 40, 30, 120), 30)
    c.rrect(240, 80, 2320, 1380, 70, fill=(112, 72, 54, 255), line=INK, lw=12)
    # handle (outside, bottom)
    c.rrect(1100, 1370, 1460, 1420, 24, fill=(86, 56, 42, 255), line=INK, lw=10)
    # lid lining (top) and base lining
    c.rrect(300, 140, 2260, 420, 40, fill=(206, 168, 138, 255), line=INK, lw=10)
    c.rrect(300, 470, 2260, 1320, 40, fill=(236, 220, 190, 255), line=INK, lw=10)
    # hinge band
    c.poly([(300, 424), (2260, 424), (2260, 466), (300, 466)], fill=(92, 60, 46, 255), line=INK, lw=8)
    for x in (560, 2000):
        c.rrect(x - 50, 414, x + 50, 476, 12, fill=(222, 184, 92, 255), line=INK, lw=8)
    # lid: elastic strap + stickers
    c.poly([(300, 300), (2260, 300), (2260, 340), (300, 340)], fill=(150, 70, 62, 255), line=INK, lw=8)
    for x in (700, 1280, 1860):
        c.rrect(x - 12, 292, x + 12, 348, 6, fill=(222, 184, 92, 255), line=INK, lw=8)
    for (x, y, col) in ((520, 220, (96, 160, 176, 255)), (1080, 200, (226, 150, 80, 255)), (1700, 224, (146, 176, 110, 255)), (2060, 210, (200, 110, 130, 255))):
        c.circle(x, y, 44, fill=col, line=INK, lw=8)
        c.stroke([(x - 18, y + 4), (x, y - 16), (x + 18, y + 4)], (255, 250, 236, 255), 8)
    # base: stitching, corner caps, side latches
    c.dashed_poly(_rect_pts((330, 500, 2230, 1290)), (190, 168, 134, 255), 8, dash=36, gap=26)
    for (x, y) in ((250, 90), (2310, 90), (250, 1370), (2310, 1370)):
        c.circle(x, y, 40, fill=(222, 184, 92, 255), line=INK, lw=8)
    for y in (760,):
        c.rrect(228, y - 60, 276, y + 60, 12, fill=(222, 184, 92, 255), line=INK, lw=8)
        c.rrect(2284, y - 60, 2332, y + 60, 12, fill=(222, 184, 92, 255), line=INK, lw=8)
    # soft scatter-zone cloth (subtle, so objects pop) — clean version keeps it faint
    c.rrect(SCATTER[0], SCATTER[1], SCATTER[2], SCATTER[3], 40, fill=(244, 232, 206, 255), line=(206, 184, 150, 255), lw=8)
    # two recessed bin compartments
    for r, col in ((BIN_L, (196, 214, 200, 255)), (BIN_R, (206, 196, 222, 255))):
        c.rrect(*r, 36, fill=col, line=INK, lw=10)
        c.rrect(r[0] + 28, r[1] + 28, r[2] - 28, r[3] - 28, 24, fill=_dark(col), line=None)
    if guide:
        c.dashed_poly(_rect_pts(SCATTER), (220, 60, 60, 255), 8, dash=50, gap=30)
        c.text((SCATTER[0] + 20, SCATTER[1] + 14), "SCATTER ZONE (ClutterArea)  物件散落區", 44, (220, 60, 60, 255), (255, 255, 255, 235))
        for r, label in ((BIN_L, "BIN A 現代日用箱 (ModernBin)"), (BIN_R, "BIN B 時空遺物箱 (ArtifactBin)")):
            c.dashed_poly(_rect_pts(r), (40, 110, 200, 255), 8, dash=50, gap=30)
            c.text((r[0] + 20, r[1] - 56), label, 44, (40, 110, 200, 255), (255, 255, 255, 235))
    c.save(OUT / ("sorting_suitcase_bg_guide.png" if guide else "sorting_suitcase_bg.png"))


def _dark(col):
    return tuple(int(v * 0.82) for v in col[:3]) + (255,)


def build_all():
    build(False)
    build(True)

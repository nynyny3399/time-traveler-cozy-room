"""2-wall dollhouse geometry + guide / shell / retro skin drawings (2560x1440, 2x of 1280x720)."""
from __future__ import annotations

import math

from cv import OUT, Cv, ellipse_pts

W, H = 2560, 1440

# ---- 1x design geometry (ROOM_ASSET_SPEC §3, widened to ~75% of canvas width) ----
CX = 640
TOP_Y = 96  # wall-corner top
WALL_H = 316  # corner top 96 -> corner bottom 412
HW = 480  # horizontal reach of each wall
DY = 128  # vertical drop of each wall edge over HW  (slope 128/480 = 14.9 deg)
K = DY / HW
T = 30  # wall thickness (1x)
SLAB = 44  # base slab height (1x)
SKIRT = 22  # baseboard height (1x)


def wl(u, v):  # left wall: u 0=corner .. 1=far-left end; v 0=top .. 1=bottom
    return (2 * (CX - HW * u), 2 * (TOP_Y + DY * u + WALL_H * v))


def wr(u, v):  # right wall
    return (2 * (CX + HW * u), 2 * (TOP_Y + DY * u + WALL_H * v))


def fp(a, b):  # floor diamond: a toward right vertex, b toward left vertex
    return (2 * (CX + HW * (a - b)), 2 * (TOP_Y + WALL_H + DY * (a + b)))


def add(p, q):
    return (p[0] + q[0], p[1] + q[1])


OL = (-2 * T, -2 * T * K)  # outward (thickness) vector of the left wall
OR = (2 * T, -2 * T * K)

LEFT = [wl(0, 0), wl(1, 0), wl(1, 1), wl(0, 1)]
RIGHT = [wr(0, 0), wr(1, 0), wr(1, 1), wr(0, 1)]
FLOOR = [fp(0, 0), fp(1, 0), fp(1, 1), fp(0, 1)]

# window on the left wall (centred on anchor A2 x=500, bottom edge y=290)
WU0, WU1 = (640 - 570) / 480, (640 - 430) / 480
WV1 = (290 - 96 - DY * ((WU0 + WU1) / 2)) / WALL_H
WV0 = WV1 - 112 / WALL_H
WIN = [wl(WU0, WV0), wl(WU1, WV0), wl(WU1, WV1), wl(WU0, WV1)]

# (id, 中文, ref x, ref y, basis, 1x box w, 1x box h)
ANCHORS = [
    ("A1 wall_left_frame", "左牆掛畫", 340, 250, "center", 192, 240),
    ("A2 window_sill", "窗台", 500, 290, "bottom", 200, 96),
    ("A3 back_cabinet_top", "牆角矮櫃桌面", 740, 390, "bottom", 200, 160),
    ("A4 wall_right_shelf", "右牆層架", 900, 250, "center", 192, 240),
    ("A5 floor_left_corner", "地板左角", 360, 520, "bottom", 200, 300),
    ("A6 floor_center_rug", "地板中央地毯", 640, 535, "center", 420, 160),
]
ANCHOR_COLORS = [
    (230, 80, 80, 255), (240, 150, 40, 255), (200, 60, 200, 255),
    (40, 130, 230, 255), (30, 160, 90, 255), (120, 90, 220, 255),
]


def anchor_box(a):
    _, _, x, y, basis, w, h = a
    x, y = x * 2, y * 2
    w, h = w * 2, h * 2
    if basis == "center":
        return (x - w / 2, y - h / 2, x + w / 2, y + h / 2)
    return (x - w / 2, y - h, x + w / 2, y)


# ============================================================ guide
def build_guide():
    c = Cv(W, H)
    ink = (52, 64, 84, 255)
    grid_w = (60, 150, 220, 110)
    grid_f = (50, 170, 110, 110)

    # grids (kept >= 8px)
    for i in range(1, 8):
        u = i / 8
        c.stroke([wl(u, 0), wl(u, 1)], grid_w, 8)
        c.stroke([wr(u, 0), wr(u, 1)], grid_w, 8)
        c.stroke([fp(u, 0), fp(u, 1)], grid_f, 8)
        c.stroke([fp(0, u), fp(1, u)], grid_f, 8)
    for i in range(1, 4):
        v = i / 4
        c.stroke([wl(0, v), wl(1, v)], grid_w, 8)
        c.stroke([wr(0, v), wr(1, v)], grid_w, 8)

    # room outline: interior polys + wall thickness + slab
    for poly in (LEFT, RIGHT, FLOOR):
        c.poly(poly, line=ink, lw=10)
    p0 = wl(0, 0)
    c.stroke([p0, add(p0, OL), add(add(p0, OL), OR), add(p0, OR), p0], ink, 8)
    c.stroke([wl(1, 0), add(wl(1, 0), OL), add(wl(1, 1), OL), wl(1, 1)], ink, 8)
    c.stroke([wr(1, 0), add(wr(1, 0), OR), add(wr(1, 1), OR), wr(1, 1)], ink, 8)
    lp, rp, f = add(fp(0, 1), OL), add(fp(1, 0), OR), fp(1, 1)
    sl = 2 * SLAB
    c.stroke([lp, (lp[0], lp[1] + sl), (f[0], f[1] + sl), (rp[0], rp[1] + sl), rp], ink, 8)
    c.stroke([f, (f[0], f[1] + sl)], ink, 8)
    # window hole + sill
    c.dashed_poly(WIN, (220, 40, 150, 255), 8)
    c.text(add(wl((WU0 + WU1) / 2, WV1), (0, 70)), "window hole", 32, (220, 40, 150, 255), (255, 255, 255, 230), "ma")

    # safety frames (Mini Mode)
    c.poly([(2, 2), (W - 2, 2), (W - 2, H - 2), (2, H - 2)], line=(120, 120, 120, 255), lw=8)
    for frac, col, label, right in ((0.80, (30, 30, 30, 255), "Mini safe 80%", False), (0.75, (150, 90, 30, 255), "75%", True)):
        x0, y0 = W * (1 - frac) / 2, H * (1 - frac) / 2
        c.dashed_poly([(x0, y0), (W - x0, y0), (W - x0, H - y0), (x0, H - y0)], col, 8, dash=60, gap=36)
        if right:
            c.text((W - x0 - 14, H - y0 - 8), label, 36, col, (255, 255, 255, 230), "rd")
        else:
            c.text((x0 + 14, y0 + 8), label, 36, col, (255, 255, 255, 230))
    c.dashed((W / 2, 0), (W / 2, H), (140, 140, 140, 200), 8)
    c.dashed((0, H / 2), (W, H / 2), (140, 140, 140, 200), 8)

    # anchors
    for a, col in zip(ANCHORS, ANCHOR_COLORS):
        name, cn, x, y, basis, w, h = a
        box = anchor_box(a)
        c.dashed_poly([(box[0], box[1]), (box[2], box[1]), (box[2], box[3]), (box[0], box[3])], col, 8, dash=36, gap=24)
        cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
        s = 22
        c.stroke([(cx - s, cy), (cx + s, cy)], col, 8)
        c.stroke([(cx, cy - s), (cx, cy + s)], col, 8)
        rx, ry = x * 2, y * 2
        c.circle(rx, ry, 20, fill=(255, 255, 255, 255), line=col, lw=10)
        c.circle(rx, ry, 7, fill=col)
        if basis == "bottom":  # ground contact: foot bar + stem
            c.stroke([(rx - 60, ry), (rx + 60, ry)], col, 10)
            c.stroke([(rx, ry), (rx, ry - 60)], col, 8)
        below = name.startswith(("A2", "A5", "A6"))
        ty = box[3] + 14 if below else box[1] - 56
        tx = box[0] + 8 if not name.startswith("A6") else box[0] + 8
        if name.startswith("A5"):
            tx = box[0] - 190
        c.text((tx, ty), f"{name} {cn}", 40, col, (255, 255, 255, 235))
        c.text((tx, ty + 44), f"{basis} ({x},{y}) {w}x{h}@1x", 32, col, (255, 255, 255, 235))

    # A3 note: the spec point floats above the right-wall base line; suggest the on-floor point
    sx, sy = 740, round(412 + (740 - 640) * K)
    c.circle(sx * 2, sy * 2, 18, fill=None, line=(200, 60, 200, 255), lw=10)
    c.text((sx * 2 + 30, sy * 2 + 12), f"A3 suggested floor point ({sx},{sy})", 32, (200, 60, 200, 255), (255, 255, 255, 235))

    c.text((60, H - 70), "iso edge slope 128/480 (~14.9deg @1x)  |  2560x1440  |  all lines >= 8px", 36, ink, (255, 255, 255, 235))
    c.save(OUT / "_guide_isometric_2wall.png")


# ============================================================ shell
def build_shell():
    c = Cv(W, H)
    ink = (64, 64, 64, 255)
    sl = 2 * SLAB
    lp, rp, f, tp = add(fp(0, 1), OL), add(fp(1, 0), OR), fp(1, 1), add(add(fp(0, 0), OL), OR)

    # baked drop shadow under the slab
    c.blurred_shape(
        [(lp[0] - 40, lp[1] + sl - 10), (f[0], f[1] + sl + 30), (rp[0] + 40, rp[1] + sl - 10), (tp[0], tp[1] + sl + 40)],
        (0, 0, 0, 120), 34,
    )
    c.cut([tp, rp, f, lp])  # shadow must never darken the room interior
    # slab faces
    c.poly([lp, f, (f[0], f[1] + sl), (lp[0], lp[1] + sl)], (180, 180, 180, 255), ink, 10)
    c.poly([f, rp, (rp[0], rp[1] + sl), (f[0], f[1] + sl)], (146, 146, 146, 255), ink, 10)

    # baked corner / base ambient occlusion (clipped to interior)
    cxm = wl(0, 0)[0]
    c.blurred_shape([(cxm - 40, wl(0, 0)[1]), (cxm + 40, wl(0, 0)[1]), (cxm + 40, wl(0, 1)[1]), (cxm - 40, wl(0, 1)[1])],
                    (0, 0, 0, 95), 36, LEFT)
    c.blurred_shape([(cxm - 40, wl(0, 0)[1]), (cxm + 40, wl(0, 0)[1]), (cxm + 40, wl(0, 1)[1]), (cxm - 40, wl(0, 1)[1])],
                    (0, 0, 0, 95), 36, RIGHT)
    c.blurred_shape([fp(0, 0), fp(1, 0), fp(1, .12), fp(0, .12)], (0, 0, 0, 80), 26, FLOOR)
    c.blurred_shape([fp(0, 0), fp(0, 1), fp(.12, 1), fp(.12, 0)], (0, 0, 0, 80), 26, FLOOR)

    # wall top surfaces + corner block + cut end faces
    p0 = wl(0, 0)
    c.poly([p0, wl(1, 0), add(wl(1, 0), OL), add(p0, OL)], (238, 238, 238, 255), ink, 10)
    c.poly([p0, wr(1, 0), add(wr(1, 0), OR), add(p0, OR)], (230, 230, 230, 255), ink, 10)
    c.poly([p0, add(p0, OL), add(add(p0, OL), OR), add(p0, OR)], (244, 244, 244, 255), ink, 10)
    c.poly([wl(1, 0), wl(1, 1), add(wl(1, 1), OL), add(wl(1, 0), OL)], (206, 206, 206, 255), ink, 10)
    c.poly([wr(1, 0), wr(1, 1), add(wr(1, 1), OR), add(wr(1, 0), OR)], (166, 166, 166, 255), ink, 10)

    # baseboards
    sb = SKIRT / WALL_H
    c.poly([wl(0, 1 - sb), wl(1, 1 - sb), wl(1, 1), wl(0, 1)], (218, 218, 218, 255), ink, 8)
    c.poly([wr(0, 1 - sb), wr(1, 1 - sb), wr(1, 1), wr(0, 1)], (196, 196, 196, 255), ink, 8)
    c.stroke([wl(0, 0), wl(0, 1)], ink, 10)  # inner corner line

    # window frame (left wall): outer ring, hole cut, mullions, protruding sill
    fu, fv = 14 / HW, 14 / WALL_H
    outer = [wl(WU0 - fu, WV0 - fv), wl(WU1 + fu, WV0 - fv), wl(WU1 + fu, WV1), wl(WU0 - fu, WV1)]
    c.poly(outer, (228, 228, 228, 255), ink, 10)
    c.cut(WIN)
    c.poly(WIN, line=ink, lw=8)
    um, vm = (WU0 + WU1) / 2, (WV0 + WV1) / 2
    bu, bv = 7 / HW, 7 / WALL_H
    c.poly([wl(um - bu, WV0), wl(um + bu, WV0), wl(um + bu, WV1), wl(um - bu, WV1)], (228, 228, 228, 255), ink, 8)
    c.poly([wl(WU0, vm - bv), wl(WU1, vm - bv), wl(WU1, vm + bv), wl(WU0, vm + bv)], (228, 228, 228, 255), ink, 8)
    pin = (2 * 14, 2 * 14 * K)
    ua, ub = WU0 - fu - 0.02, WU1 + fu + 0.02
    a, b = wl(ua, WV1), wl(ub, WV1)
    c.poly([a, b, add(b, pin), add(a, pin)], (244, 244, 244, 255), ink, 8)
    c.poly([add(a, pin), add(b, pin), add(add(b, pin), (0, 16)), add(add(a, pin), (0, 16))], (196, 196, 196, 255), ink, 8)

    c.save(OUT / "room" / "shell" / "room_shell.png")


# ============================================================ retro skins
def _shade(col, k):
    return tuple(min(255, int(v * k)) for v in col[:3]) + (255,)


def _wall(side, shade):
    f = wl if side == "left" else wr
    poly = LEFT if side == "left" else RIGHT
    cream, stripe = _shade((236, 226, 198), shade), _shade((222, 208, 170), shade)
    wain, wain_l = _shade((172, 190, 164), shade), _shade((140, 160, 134), shade)
    wood, line = _shade((196, 160, 120), shade), _shade((112, 88, 66), shade)
    c = Cv(W, H)
    c.poly(poly, fill=cream)
    n = 16
    for i in range(0, n, 2):
        c.poly([f(i / n, 0), f((i + 1) / n, 0), f((i + 1) / n, 1), f(i / n, 1)], fill=stripe)
    vt, vd = 0.64, 0.68
    c.poly([f(0, vd), f(1, vd), f(1, 1), f(0, 1)], fill=wain)
    for i in range(1, 8):
        c.stroke([f(i / 8, vd), f(i / 8, 1)], wain_l, 8)
    c.poly([f(0, vt), f(1, vt), f(1, vd), f(0, vd)], fill=wood, line=line, lw=8)
    c.poly([f(0, 0), f(1, 0), f(1, .035), f(0, .035)], fill=wood, line=line, lw=8)
    c.poly(poly, line=line, lw=8)
    return c


def build_wall_left():
    c = _wall("left", 1.0)
    c.cut(WIN)
    c.save(OUT / "room" / "skins" / "retro" / "wall_left_retro.png")


def build_wall_right():
    _wall("right", 0.9).save(OUT / "room" / "skins" / "retro" / "wall_right_retro.png")


def build_floor():
    c = Cv(W, H)
    base = [(206, 170, 128, 255), (194, 156, 114, 255)]
    line = (120, 88, 62, 255)
    c.poly(FLOOR, fill=base[0])
    n = 12
    for i in range(n):
        b0, b1 = i / n, (i + 1) / n
        c.poly([fp(0, b0), fp(1, b0), fp(1, b1), fp(0, b1)], fill=base[i % 2])
    for i in range(1, n):
        c.stroke([fp(0, i / n), fp(1, i / n)], line, 8)
    for i in range(n):  # staggered butt joints
        for a in ((0.30 + 0.37 * i) % 1.0, (0.72 + 0.37 * i) % 1.0):
            if 0.06 < a < 0.94:
                c.stroke([fp(a, i / n), fp(a, (i + 1) / n)], line, 8)
    c.poly(FLOOR, line=line, lw=10)
    c.save(OUT / "room" / "skins" / "retro" / "floor_retro.png")


def build_window_view():
    c = Cv(W, H)
    m_u, m_v = 0.025, 0.04
    u0, u1, v0, v1 = WU0 - m_u, WU1 + m_u, WV0 - m_v, WV1 + m_v
    wp, hp = (u1 - u0) * HW, (v1 - v0) * WALL_H  # local size in 1x px

    def mp(pts):
        return [wl(u0 + x / HW, v0 + y / WALL_H) for x, y in pts]

    def rect(x0, y0, x1, y1):
        return mp([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])

    sky = [(244, 206, 182), (247, 218, 190), (250, 230, 200), (252, 240, 214)]
    nb = 8
    for i in range(nb):
        t = i / (nb - 1) * (len(sky) - 1)
        j = min(int(t), len(sky) - 2)
        k = t - j
        col = tuple(int(sky[j][q] * (1 - k) + sky[j + 1][q] * k) for q in range(3)) + (255,)
        c.poly(rect(-4, hp * i / nb - 1, wp + 4, hp * (i + 1) / nb + 1), fill=col)
    ink = (120, 84, 70, 255)
    c.poly(mp(ellipse_pts(wp * 0.72, hp * 0.30, 15, 15)), fill=(255, 236, 190, 255), line=ink, lw=8)
    c.poly(mp(ellipse_pts(wp * 0.28, hp * 0.22, 22, 8)), fill=(255, 255, 255, 235))
    # roofs / church tower silhouette
    roofs = [(-6, 0.62, 30, (190, 140, 120)), (22, 0.52, 28, (176, 128, 112)), (52, 0.66, 26, (200, 152, 124)),
             (92, 0.55, 30, (182, 134, 114)), (124, 0.64, 30, (196, 148, 122))]
    for x, ty, w, col in roofs:
        top = hp * ty
        c.poly(mp([(x, hp + 4), (x, top + 14), (x + w / 2, top), (x + w, top + 14), (x + w, hp + 4)]), fill=col + (255,), line=ink, lw=8)
    tx = wp * 0.55
    c.poly(mp([(tx, hp + 4), (tx, hp * 0.46), (tx + 9, hp * 0.18), (tx + 18, hp * 0.46), (tx + 18, hp + 4)]), fill=(168, 120, 104, 255), line=ink, lw=8)
    c.save(OUT / "room" / "skins" / "retro" / "window_view_retro.png")


def build_all():
    build_guide()
    build_shell()
    build_window_view()
    build_wall_left()
    build_wall_right()
    build_floor()

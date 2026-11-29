"""3 MVP unlockable decor sketches at ROOM_ASSET_SPEC §5 2x sizes."""
from __future__ import annotations

from cv import OUT, Cv, bezier, ellipse_pts

K = 128 / 480
INK = (74, 55, 48, 255)


def iso_box(c: Cv, cx, by, hw, h, top, left, right, lw=10):
    """Iso box; (cx, by) = front-bottom vertex, hw = half width on screen."""
    dy = hw * K
    fb, lb, rb = (cx, by), (cx - hw, by - dy), (cx + hw, by - dy)
    ft, lt, rt, bt = (cx, by - h), (cx - hw, by - dy - h), (cx + hw, by - dy - h), (cx, by - 2 * dy - h)
    c.poly([lb, fb, ft, lt], left, INK, lw)
    c.poly([fb, rb, rt, ft], right, INK, lw)
    c.poly([lt, ft, rt, bt], top, INK, lw)
    return {"top_center": (cx, by - dy - h), "dy": dy}


def build_gramophone():
    c = Cv(400, 320)
    cx, by = 200, 310
    box = iso_box(c, cx, by, 100, 66, (196, 140, 92, 255), (150, 98, 62, 255), (122, 78, 50, 255))
    tcx, tcy = box["top_center"]
    # turntable platter
    c.ellipse(tcx - 8, tcy, 74, 74 * K, fill=(58, 52, 56, 255), line=INK, lw=8)
    c.ellipse(tcx - 8, tcy, 24, 24 * K, fill=(216, 90, 80, 255), line=INK, lw=8)
    # tone arm
    c.tube([(tcx + 60, tcy - 20), (tcx + 56, tcy - 4), (tcx + 18, tcy + 4)], (214, 190, 120, 255), 8, INK, 8)
    # horn: neck -> bell
    neck_l, neck_r = (tcx + 6, tcy - 6), (tcx + 38, tcy - 6)
    bell_c = (tcx + 24, 78)
    bell_l, bell_r = (bell_c[0] - 92, bell_c[1] + 6), (bell_c[0] + 92, bell_c[1] + 6)
    c.poly([neck_l, bell_l, bell_r, neck_r], (222, 184, 92, 255), INK, 10)
    c.ellipse(bell_c[0], bell_c[1] + 6, 92, 50, fill=(236, 202, 112, 255), line=INK, lw=10)
    c.ellipse(bell_c[0] + 4, bell_c[1] + 8, 70, 34, fill=(120, 78, 50, 255), line=INK, lw=8)
    # side crank
    c.tube([(tcx + 100, by - 40), (tcx + 128, by - 28)], (222, 184, 92, 255), 8, INK, 8)
    c.circle(tcx + 132, by - 26, 10, fill=(222, 184, 92, 255), line=INK, lw=8)
    c.save(OUT / "decor" / "decor_back_cabinet_top_gramophone.png")


def build_lamp():
    c = Cv(400, 320)
    cx = 200
    # baked warm glow (cone of light, soft edge)
    c.poly([(cx - 62, 168), (cx + 62, 168), (cx + 176, 306), (cx - 176, 306)], fill=(255, 214, 120, 70))
    # base + stem
    c.ellipse(cx, 292, 72, 20, fill=(70, 86, 110, 255), line=INK, lw=10)
    c.rrect(cx - 40, 270, cx + 40, 294, 8, fill=(70, 86, 110, 255), line=INK, lw=8)
    c.tube([(cx, 276), (cx, 190)], (140, 150, 168, 255), 14, INK, 8)
    # shade (deep blue-teal) with glowing rim
    shade = [(cx - 44, 40), (cx + 44, 40), (cx + 92, 170), (cx - 92, 170)]
    c.poly(shade, fill=(52, 96, 128, 255), line=INK, lw=10, round_r=10)
    c.ellipse(cx, 170, 92, 16, fill=(255, 226, 140, 255), line=INK, lw=8)
    c.ellipse(cx, 40, 44, 9, fill=(78, 128, 160, 255), line=INK, lw=8)
    c.stroke([(cx - 24, 70), (cx - 46, 140)], (150, 196, 224, 255), 8)  # rain streak highlights on the shade
    c.stroke([(cx + 18, 66), (cx - 2, 130)], (150, 196, 224, 255), 8)
    for (x, y) in ((cx + 128, 90), (cx - 134, 60), (cx + 150, 150)):  # rain drops
        c.poly([(x, y - 22), (x + 12, y + 2), (x, y + 14), (x - 12, y + 2)], fill=(150, 200, 236, 255), line=INK, lw=8, round_r=8)
    c.save(OUT / "decor" / "decor_back_cabinet_top_lamp.png")


def _map_right(x0, y0, w, h, shear):
    def m(u, v):
        return (x0 + w * u, y0 + h * v + shear * u)
    return m


def build_showcase():
    c = Cv(384, 480)
    W_, H_ = 276, 306
    shear = W_ * K
    m = _map_right((384 - W_) / 2, (480 - H_ - shear) / 2 - 6, W_, H_, shear)
    wood, glass_back = (150, 98, 62, 255), (36, 44, 78, 255)
    # outer frame + dark interior
    c.poly([m(0, 0), m(1, 0), m(1, 1), m(0, 1)], fill=wood, line=INK, lw=10)
    iu, iv = 0.07, 0.05
    inner = [m(iu, iv), m(1 - iu, iv), m(1 - iu, 1 - iv), m(iu, 1 - iv)]
    c.poly(inner, fill=glass_back, line=INK, lw=8)
    # star specks
    for (u, v) in ((.2, .12), (.7, .2), (.5, .3), (.82, .55), (.3, .62), (.6, .78)):
        x, y = m(u, v)
        c.circle(x, y, 5, fill=(255, 244, 200, 255))
    # shelves (2 boards -> 3 rows)
    for v in (0.37, 0.69):
        c.poly([m(iu, v), m(1 - iu, v), m(1 - iu, v + 0.05), m(iu, v + 0.05)], fill=(196, 140, 92, 255), line=INK, lw=8)
    rows = [0.37, 0.69, 1 - iv]  # shelf-top y (v) of each row bottom

    def base(u, v):
        return m(u, v)

    # row 1: amphora
    x, y = base(0.30, rows[0])
    c.poly([(x - 20, y), (x - 24, y - 30), (x - 10, y - 50), (x - 8, y - 64), (x + 8, y - 64), (x + 10, y - 50), (x + 24, y - 30), (x + 20, y)],
           fill=(204, 118, 78, 255), line=INK, lw=8, round_r=10)
    # row 1: quill
    x, y = base(0.68, rows[0])
    c.stroke([(x - 18, y), (x + 20, y - 62)], INK, 8)
    c.poly([(x + 4, y - 30), (x + 32, y - 70), (x + 20, y - 40)], fill=(236, 226, 200, 255), line=INK, lw=8)
    # row 2: hologram cat (cyan)
    x, y = base(0.5, rows[1])
    c.poly([(x - 22, y), (x - 22, y - 28), (x - 14, y - 40), (x - 14, y - 58), (x - 6, y - 50), (x + 6, y - 50), (x + 14, y - 58), (x + 14, y - 40), (x + 22, y - 28), (x + 22, y)],
           fill=(110, 226, 236, 230), line=(60, 160, 190, 255), lw=8, round_r=8)
    # row 3: pocket watch + vinyl-ish discs
    x, y = base(0.34, rows[2])
    c.circle(x, y - 28, 26, fill=(236, 202, 112, 255), line=INK, lw=8)
    x, y = base(0.68, rows[2])
    c.circle(x, y - 28, 26, fill=(60, 54, 60, 255), line=INK, lw=8)
    c.circle(x, y - 28, 8, fill=(216, 90, 80, 255))
    # glass highlights (baked)
    c.poly([m(.14, .08), m(.30, .08), m(.14, .52)], fill=(255, 255, 255, 60))
    c.poly([m(.40, .08), m(.50, .08), m(.18, .92), m(.14, .92)], fill=(255, 255, 255, 40))
    # little feet / wall-mount bar
    c.stroke([m(0.1, 1.0), m(0.1, 1.06)], INK, 10)
    c.stroke([m(0.9, 1.0), m(0.9, 1.06)], INK, 10)
    c.save(OUT / "decor" / "decor_wall_right_shelf_showcase.png")


def build_all():
    build_gramophone()
    build_lamp()
    build_showcase()

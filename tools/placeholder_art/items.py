"""12 MVP item sketches: 512x512 transparent, outlined line-art + flat fills (>= 8px strokes)."""
from __future__ import annotations

import math

from cv import OUT, Cv, bezier, ellipse_pts

INK = (74, 55, 48, 255)
LW = 12


def _new():
    return Cv(512, 512)


def _save(c, name, rot=0.0):
    c.save(OUT / "items" / f"{name}.png", rot)


def receipt():
    c = _new()
    teeth = [(362 - i * 35.3, 470 if i % 2 == 0 else 446) for i in range(7)]
    c.poly([(150, 40), (362, 40), (362, 446)] + teeth[1:] + [(150, 446)], fill=(251, 249, 241, 255), line=INK, lw=LW)
    c.stroke([(180, 90), (332, 90)], (226, 96, 84, 255), 20)
    for y, x1 in ((140, 320), (182, 290), (224, 330)):
        c.stroke([(182, y), (x1, y)], (150, 150, 166, 255), 12)
    c.stroke([(182, 276), (332, 276)], INK, 8)
    c.stroke([(182, 316), (250, 316)], (150, 150, 166, 255), 12)
    c.stroke([(290, 316), (332, 316)], INK, 14)
    for i, x in enumerate(range(186, 332, 18)):
        c.stroke([(x, 360), (x, 414)], INK, 8 if i % 2 else 12)
    _save(c, "receipt", 8)


def tangled_earphones():
    c = _new()
    s = 46

    def tre(t):
        return (256 + s * (math.sin(t) + 2 * math.sin(2 * t)), 250 + s * (math.cos(t) - 2 * math.cos(2 * t)))

    knot = [tre(i / 120 * 2 * math.pi) for i in range(121)]
    cable, white = (236, 120, 112, 255), (250, 248, 244, 255)
    jack_pt, b1_pt, b2_pt = tre(0.9), tre(4.0), tre(5.3)
    c.tube(bezier((88, 96), (150, 60), (160, 120), jack_pt), cable, 12, INK, 8)
    c.tube(bezier(b1_pt, (330, 400), (340, 440), (390, 450)), cable, 12, INK, 8)
    c.tube(bezier(b2_pt, (400, 380), (430, 380), (440, 400)), cable, 12, INK, 8)
    c.tube(knot, cable, 14, INK, 8)
    c.rrect(52, 70, 100, 122, 10, fill=(70, 74, 92, 255), line=INK, lw=LW)
    c.rrect(30, 86, 56, 106, 6, fill=(200, 204, 214, 255), line=INK, lw=8)
    for (x, y) in ((408, 452), (452, 408)):
        c.circle(x, y, 30, fill=white, line=INK, lw=LW)
        c.circle(x, y, 10, fill=(150, 150, 166, 255))
    _save(c, "tangled_earphones")


def single_sock():
    c = _new()
    pts = [(190, 50), (310, 50), (310, 240), (400, 270), (450, 330), (445, 410), (400, 440),
           (200, 440), (165, 400), (165, 300), (190, 240)]
    c.poly(pts, fill=(214, 98, 86, 255), line=INK, lw=LW, round_r=30)
    c.ellipse(212, 392, 40, 34, fill=(246, 196, 140, 255), line=INK, lw=8)
    c.ellipse(412, 380, 34, 40, fill=(246, 196, 140, 255), line=INK, lw=8)
    c.rrect(184, 44, 316, 124, 16, fill=(250, 240, 216, 255), line=INK, lw=LW)
    c.stroke([(194, 72), (306, 72)], (70, 140, 156, 255), 12)
    c.stroke([(194, 98), (306, 98)], (70, 140, 156, 255), 12)
    _save(c, "single_sock", -10)


def thermos():
    c = _new()
    c.tube(bezier((300, 58), (360, 30), (380, 100), (326, 130)), (70, 80, 96, 255), 12, INK, 8)
    c.rrect(190, 44, 322, 118, 22, fill=(70, 80, 96, 255), line=INK, lw=LW)
    c.rrect(206, 106, 306, 150, 10, fill=(196, 202, 212, 255), line=INK, lw=LW)
    c.rrect(168, 140, 344, 466, 56, fill=(98, 170, 190, 255), line=INK, lw=LW)
    c.rrect(180, 262, 332, 344, 8, fill=(250, 240, 216, 255), line=INK, lw=8)
    c.stroke([(204, 292), (300, 292)], (226, 96, 84, 255), 14)
    c.stroke([(204, 322), (270, 322)], (150, 150, 166, 255), 12)
    c.stroke([(206, 176), (206, 238)], (255, 255, 255, 190), 14)
    c.rrect(176, 408, 336, 466, 28, fill=(70, 80, 96, 255), line=INK, lw=LW)
    _save(c, "thermos")


def loose_change():
    c = _new()
    for (x, y, r, fill, ring, label) in (
        (190, 186, 112, (236, 200, 96, 255), (190, 150, 60, 255), "5"),
        (330, 250, 104, (212, 216, 224, 255), (150, 156, 170, 255), "10"),
        (232, 356, 104, (226, 150, 100, 255), (176, 100, 64, 255), "1"),
    ):
        c.circle(x, y, r, fill=fill, line=INK, lw=LW)
        c.circle(x, y, r * 0.72, fill=None, line=ring, lw=10)
        c.text((x, y + 4), label, 96, INK, anchor="mm")
    _save(c, "loose_change")


def lip_balm():
    c = _new()
    c.poly([(222, 250), (222, 150), (256, 100), (290, 150), (290, 250)], fill=(250, 172, 184, 255), line=INK, lw=LW, round_r=10)
    c.rrect(200, 240, 312, 446, 26, fill=(236, 110, 140, 255), line=INK, lw=LW)
    c.rrect(200, 240, 312, 290, 14, fill=(250, 240, 216, 255), line=INK, lw=LW)
    c.circle(240, 350, 20, fill=(255, 255, 255, 255))
    c.circle(272, 350, 20, fill=(255, 255, 255, 255))
    c.poly([(222, 360), (290, 360), (256, 404)], fill=(255, 255, 255, 255))
    c.stroke([(214, 320), (214, 420)], (255, 255, 255, 120), 10)
    _save(c, "lip_balm", 32)


def roman_amphora():
    c = _new()
    terra, dark = (208, 120, 82, 255), (112, 64, 48, 255)
    half = [(34, 50), (34, 74), (20, 94), (20, 130), (62, 160), (94, 232), (86, 322), (52, 404), (24, 452), (20, 470)]
    for sgn in (-1, 1):
        c.tube(bezier((256 + sgn * 16, 108), (256 + sgn * 120, 70), (256 + sgn * 150, 190), (256 + sgn * 86, 190)), terra, 18, INK, 10)
    pts = [(256 + x, y) for x, y in half] + [(256 - x, y) for x, y in reversed(half)]
    c.poly(pts, fill=terra, line=INK, lw=LW, round_r=14)
    lay = c.clip_layer(pts)
    for i in range(0, 12):
        x = 160 + i * 16
        lay.poly([(x, 232), (x + 16, 232), (x + 16, 270), (x, 270)], fill=dark if i % 2 == 0 else (236, 190, 120, 255))
    lay.stroke([(150, 232), (362, 232)], INK, 8)
    lay.stroke([(150, 270), (362, 270)], INK, 8)
    c.merge_clipped(lay, pts)
    c.poly(pts, line=INK, lw=LW, round_r=14)
    c.rrect(214, 34, 298, 70, 14, fill=dark, line=INK, lw=LW)
    c.rrect(230, 458, 282, 486, 10, fill=dark, line=INK, lw=LW)
    c.stroke([(222, 160), (206, 300)], (255, 230, 200, 150), 12)
    _save(c, "roman_amphora")


def pocket_watch():
    c = _new()
    gold, ivory = (232, 194, 88, 255), (252, 246, 226, 255)
    c.tube(bezier((292, 70), (390, 8), (470, 70), (452, 160)), gold, 10, INK, 8)
    c.tube(ellipse_pts(256, 68, 34, 34), gold, 14, INK, 8)
    c.rrect(228, 92, 284, 136, 10, fill=gold, line=INK, lw=LW)
    c.circle(256, 296, 170, fill=gold, line=INK, lw=LW)
    c.circle(256, 296, 138, fill=ivory, line=INK, lw=LW)
    for i in range(12):
        a = math.radians(i * 30)
        r0, r1 = (100, 126) if i % 3 == 0 else (110, 126)
        c.stroke([(256 + r0 * math.sin(a), 296 - r0 * math.cos(a)), (256 + r1 * math.sin(a), 296 - r1 * math.cos(a))], INK, 12 if i % 3 == 0 else 8)
    c.stroke([(256, 296), (256, 204)], INK, 12)
    c.stroke([(256, 296), (318, 330)], (226, 96, 84, 255), 12)
    c.circle(256, 296, 14, fill=INK)
    c.stroke([(166, 250), (190, 230)], (255, 255, 255, 190), 12)
    _save(c, "pocket_watch")


def vinyl_record():
    c = _new()
    c.circle(256, 256, 224, fill=(44, 44, 52, 255), line=INK, lw=LW)
    for r in (194, 156, 118):
        c.circle(256, 256, r, fill=None, line=(92, 92, 108, 255), lw=8)
    for a0 in (-70, 110):
        pts = [(256, 256)] + ellipse_pts(256, 256, 206, 206, a0, a0 + 26, 12)
        c.poly(pts, fill=(255, 255, 255, 46))
    c.circle(256, 256, 76, fill=(226, 96, 84, 255), line=INK, lw=LW)
    c.circle(256, 256, 44, fill=None, line=(250, 226, 200, 255), lw=8)
    c.cut(ellipse_pts(256, 256, 14, 14))
    _save(c, "vinyl_record")


def wind_chime():
    c = _new()
    c.tube(ellipse_pts(256, 38, 18, 20), (200, 160, 110, 255), 8, INK, 8)
    c.ellipse(256, 92, 130, 32, fill=(196, 150, 100, 255), line=INK, lw=LW)
    c.ellipse(256, 86, 96, 16, fill=(220, 180, 130, 255), line=None)
    for x, ln in ((124, 140), (190, 190), (256, 200), (322, 190), (388, 140)):
        top = 170
        c.stroke([(x, 112), (x, top)], (120, 100, 90, 255), 8)
        c.rrect(x - 22, top, x + 22, top + ln, 16, fill=(170, 224, 232, 255), line=INK, lw=LW)
        c.stroke([(x - 8, top + 22), (x - 8, top + ln - 24)], (255, 255, 255, 200), 8)
    c.stroke([(256, 370), (256, 400)], (120, 100, 90, 255), 8)
    c.poly([(256, 396), (292, 436), (256, 482), (220, 436)], fill=(236, 150, 120, 255), line=INK, lw=LW, round_r=6)
    _save(c, "wind_chime")


def quill_pen():
    c = _new()
    left = bezier((256, 40), (110, 110), (120, 300), (256, 400))
    right = bezier((256, 40), (410, 90), (392, 300), (256, 400))
    vane = left + list(reversed(right))
    c.poly(vane, fill=(244, 236, 214, 255))
    lay = c.clip_layer(vane)
    for y in range(110, 390, 38):
        lay.stroke([(256, y + 24), (150, y - 14)], (206, 196, 166, 255), 8)
        lay.stroke([(256, y + 24), (372, y - 18)], (206, 196, 166, 255), 8)
    lay.poly([(100, 300), (420, 300), (420, 420), (100, 420)], fill=(110, 156, 204, 150))
    c.merge_clipped(lay, vane)
    c.poly(vane, line=INK, lw=LW)
    c.stroke([(256, 40), (256, 400)], INK, 10)
    c.tube([(256, 396), (256, 450)], (244, 236, 214, 255), 14, INK, 8)
    c.poly([(240, 446), (272, 446), (256, 490)], fill=(60, 52, 64, 255), line=INK, lw=8)
    _save(c, "quill_pen", -35)


def hologram_cat():
    c = _new()
    cy_fill, cy_line = (110, 226, 236, 205), (36, 150, 184, 255)
    c.poly([(186, 430), (326, 430), (386, 120), (126, 120)], fill=(110, 226, 236, 50))
    c.ellipse(256, 452, 132, 30, fill=(60, 70, 96, 255), line=INK, lw=LW)
    c.ellipse(256, 446, 92, 18, fill=(110, 226, 236, 255), line=None)
    c.tube(bezier((330, 400), (430, 400), (450, 300), (410, 230)), cy_fill, 16, cy_line, 8)
    body = ellipse_pts(256, 330, 94, 100)
    head = ellipse_pts(256, 190, 72, 66)
    ear_l = [(196, 150), (192, 76), (244, 128)]
    ear_r = [(316, 150), (320, 76), (268, 128)]
    for shape in (body, ear_l, ear_r, head):
        c.poly(shape, fill=cy_fill, line=cy_line, lw=LW)
    c.poly(head, fill=cy_fill)
    for shape in (body, head):
        lay = c.clip_layer(shape)
        for y in range(120, 440, 34):
            lay.stroke([(150, y), (370, y)], (255, 255, 255, 110), 8)
        c.merge_clipped(lay, shape)
    c.ellipse(228, 190, 10, 15, fill=(40, 60, 96, 255))
    c.ellipse(284, 190, 10, 15, fill=(40, 60, 96, 255))
    c.poly([(246, 214), (266, 214), (256, 226)], fill=(236, 120, 140, 255))
    _save(c, "hologram_cat")


def build_all():
    for fn in (receipt, tangled_earphones, single_sock, thermos, loose_change, lip_balm,
               roman_amphora, pocket_watch, vinyl_record, wind_chime, quill_pen, hologram_cat):
        fn()

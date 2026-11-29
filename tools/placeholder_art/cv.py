"""Shared Pillow drawing helpers (supersampled, alpha-correct, min line width enforced)."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

SS = 2  # supersample factor
MIN_LW = 8  # project rule: >= 8px at the 2x canvas

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "placeholders"

_FONT_DIR = Path("C:/Windows/Fonts")


def font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    for name in (("msjhbd.ttc", "msjh.ttc") if bold else ("msjh.ttc",)) + ("arialbd.ttf", "arial.ttf"):
        p = _FONT_DIR / name
        if p.exists():
            return ImageFont.truetype(str(p), size * SS)
    return ImageFont.load_default()


def rounded(pts, r: float, n: int = 8):
    """Round the corners of a closed polygon (quadratic bezier per corner)."""
    out = []
    m = len(pts)
    for i in range(m):
        p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % m]
        d1 = math.dist(p0, p1)
        d2 = math.dist(p1, p2)
        rr = min(r, d1 / 2, d2 / 2)
        a = (p1[0] + (p0[0] - p1[0]) * rr / d1, p1[1] + (p0[1] - p1[1]) * rr / d1)
        b = (p1[0] + (p2[0] - p1[0]) * rr / d2, p1[1] + (p2[1] - p1[1]) * rr / d2)
        for k in range(n + 1):
            t = k / n
            x = (1 - t) ** 2 * a[0] + 2 * (1 - t) * t * p1[0] + t * t * b[0]
            y = (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * p1[1] + t * t * b[1]
            out.append((x, y))
    return out


def ellipse_pts(cx, cy, rx, ry, a0=0.0, a1=360.0, n=64, rot=0.0):
    pts = []
    cr, sr = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * cr - y * sr, cy + x * sr + y * cr))
    return pts


def bezier(p0, p1, p2, p3, n=24):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append((
            u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1],
        ))
    return pts


class Cv:
    """Canvas in OUTPUT pixel coordinates; internally supersampled."""

    def __init__(self, w: int, h: int, bg=(0, 0, 0, 0)):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * SS, h * SS), bg)
        self.d = ImageDraw.Draw(self.im)

    # ---- low level -------------------------------------------------
    def _paint(self, pts, pad, fn):
        xs = [p[0] * SS for p in pts]
        ys = [p[1] * SS for p in pts]
        x0 = max(0, int(min(xs) - pad))
        y0 = max(0, int(min(ys) - pad))
        x1 = min(self.im.width, int(max(xs) + pad) + 1)
        y1 = min(self.im.height, int(max(ys) + pad) + 1)
        if x1 <= x0 or y1 <= y0:
            return
        layer = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        fn(ImageDraw.Draw(layer), x0, y0)
        self.im.alpha_composite(layer, (x0, y0))

    @staticmethod
    def _s(pts, ox, oy):
        return [(x * SS - ox, y * SS - oy) for x, y in pts]

    # ---- primitives ------------------------------------------------
    def poly(self, pts, fill=None, line=None, lw=MIN_LW, round_r=0):
        if round_r:
            pts = rounded(pts, round_r)
        if fill is not None:
            self._paint(pts, 2, lambda d, ox, oy: d.polygon(self._s(pts, ox, oy), fill=fill))
        if line is not None:
            self.stroke(pts, line, lw, closed=True)

    def stroke(self, pts, color, lw=MIN_LW, closed=False):
        assert lw >= MIN_LW, f"line width {lw} < {MIN_LW}"
        seq = list(pts) + ([pts[0]] if closed else [])

        def fn(d, ox, oy):
            sp = self._s(seq, ox, oy)
            d.line(sp, fill=color, width=int(lw * SS), joint="curve")
            r = lw * SS / 2
            for x, y in sp:
                d.ellipse((x - r, y - r, x + r, y + r), fill=color)

        self._paint(seq, lw * SS + 2, fn)

    def dashed(self, a, b, color, lw=MIN_LW, dash=44, gap=28):
        total = math.dist(a, b)
        if total == 0:
            return
        ux, uy = (b[0] - a[0]) / total, (b[1] - a[1]) / total
        t = 0.0
        while t < total:
            e = min(t + dash, total)
            self.stroke([(a[0] + ux * t, a[1] + uy * t), (a[0] + ux * e, a[1] + uy * e)], color, lw)
            t += dash + gap

    def dashed_poly(self, pts, color, lw=MIN_LW, **kw):
        for i in range(len(pts)):
            self.dashed(pts[i], pts[(i + 1) % len(pts)], color, lw, **kw)

    def ellipse(self, cx, cy, rx, ry, fill=None, line=None, lw=MIN_LW, rot=0.0):
        pts = ellipse_pts(cx, cy, rx, ry, n=160, rot=rot)
        self.poly(pts, fill=fill, line=line, lw=lw)

    def circle(self, cx, cy, r, fill=None, line=None, lw=MIN_LW):
        self.ellipse(cx, cy, r, r, fill, line, lw)

    def rrect(self, x0, y0, x1, y1, r, fill=None, line=None, lw=MIN_LW):
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], fill, line, lw, round_r=r)

    def tube(self, pts, color, w, outline, ow=MIN_LW):
        """Outlined thick polyline (cable / handle / stem)."""
        self.stroke(pts, outline, w + 2 * ow)
        self.stroke(pts, color, w)

    def text(self, xy, s, size, fill, halo=None, anchor="la"):
        f = font(size)
        x, y = xy[0] * SS, xy[1] * SS
        if halo:
            for dx in (-3, 0, 3):
                for dy in (-3, 0, 3):
                    self.d.text((x + dx * SS / 2, y + dy * SS / 2), s, font=f, fill=halo, anchor=anchor)
        self.d.text((x, y), s, font=f, fill=fill, anchor=anchor)

    def cut(self, pts):
        """Punch a transparent hole (no blending)."""
        self.d.polygon([(x * SS, y * SS) for x, y in pts], fill=(0, 0, 0, 0))

    # ---- compositing helpers ---------------------------------------
    def clip_layer(self, clip_pts):
        """Return a fresh Cv; call .merge_clipped(layer, clip_pts) afterwards."""
        return Cv(self.w, self.h)

    def merge_clipped(self, layer: "Cv", clip_pts):
        mask = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(mask).polygon([(x * SS, y * SS) for x, y in clip_pts], fill=255)
        layer.im.putalpha(ImageChops.multiply(layer.im.getchannel("A"), mask))
        self.im.alpha_composite(layer.im)

    def blurred_shape(self, pts, color, blur, clip_pts=None):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon([(x * SS, y * SS) for x, y in pts], fill=color)
        layer = layer.filter(ImageFilter.GaussianBlur(blur * SS))
        if clip_pts is not None:
            mask = Image.new("L", self.im.size, 0)
            ImageDraw.Draw(mask).polygon([(x * SS, y * SS) for x, y in clip_pts], fill=255)
            layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
        self.im.alpha_composite(layer)

    def paste_cv(self, other: "Cv", xy=(0, 0)):
        self.im.alpha_composite(other.im, (int(xy[0] * SS), int(xy[1] * SS)))

    def result(self) -> Image.Image:
        return self.im.resize((self.w, self.h), Image.LANCZOS)

    def save(self, path: Path, rot: float = 0.0):
        path.parent.mkdir(parents=True, exist_ok=True)
        im = self.result()
        if rot:
            im = im.rotate(rot, resample=Image.BICUBIC, center=(self.w / 2, self.h / 2))
        im.save(path)
        print("wrote", path.relative_to(ROOT), im.size)

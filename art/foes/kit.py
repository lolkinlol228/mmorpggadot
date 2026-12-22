"""Рисование врагов: контур, свет слева сверху и палитра те же, что у героев (art/kin). Все смотрят влево.
Поза - словарь: walk фаза шага, coil замах, hit удар, back возврат, hurt урон, fall падение, breath вдох, blink."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "kin"))
from palette import INK, R as KIN, ramp   # noqa: E402

R = dict(KIN)
R.update({k: ramp(v, 190) for k, v in {
    "wolf": "a6acb8 727886 4c515f 282a36", "wolf2": "6a6f7e 4c515f 383b48 22232e", "pale": "ded8ca b6b0a6 858189 454350",
    "boar": "b07f52 7f5738 583c2e 2f2224", "boar2": "7d5a40 583c2e 42302b 261c20", "bear": "a8714a 78492f 54342a 2d1f22",
    "bear2": "744a34 54342a 3f2928 241a1f", "coal": "5b5566 3e3947 2b2733 191721", "coal2": "3e3947 2f2b37 221f2a 17151d",
    "chitin": "6d6480 4a4258 332d41 1f1b29", "chitin2": "4c445c 362f45 292335 1a1723", "rust": "d88560 a9523f 74353a 3a2029",
    "bee": "f2cf72 cc9a40 8c6232 3b2c26", "wing": "e4e4d8 b8c0be 8a949a 55606c", "membrane": "a86a72 7c4654 553140 2c1d2b",
    "batfur": "70637e 4d4359 342e40 1f1b28", "jelly": "a9d6a0 64a587 3f7569 24484a", "jelly2": "cfeab8 8cc79a 5c9a80 24484a",
    "crab": "8fb0c4 547a94 38556e 1f2f42", "crab2": "5a7c94 3e5b74 2c4358 1a2838", "belly": "e2c79a b8946a 80634e 463630",
    "rock": "b4b2a6 86868a 5d5d68 32323e", "rock2": "8a8a8c 64646e 474752 292934", "brass": "f0cc80 c0914a 80592f 42301f",
    "robe": "a07a56 74533c 503a31 2c2224", "robe2": "745540 543d32 3f2e2b 251d21", "rag": "7d7488 585064 3f3849 25212d",
    "green": "8fb07c 5c8260 3d5b4c 22352f", "soft": "b8f0d8 6cc4b0 3f8a88 22504e", "mail": "8a919d 5a616e 3e4450 20242d"}.items()})
BLACK, GLOW, HOT, WHITE = (24, 21, 30), (255, 214, 122), (244, 132, 62), (240, 234, 214)
mix = lambda a, b, k: tuple(int(round(u * (1 - k) + v * k)) for u, v in zip(a, b))
px = lambda v: math.floor(v + 0.5)                                     # половинки всегда вверх: детали не дрожат между кадрами


class Pic:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def mask(self, shapes):
        im = Image.new("1", (self.w, self.h))
        q = ImageDraw.Draw(im)
        for kind, pts, *rest in shapes:
            if kind == "l":                                            # линия с круглыми концами: лапы, хвосты
                t = rest[0] if rest else 1
                pts = [tuple(px(v) for v in p) for p in pts]
                q.line(pts, 1, t)
                if t > 2:
                    r = (t - 1) / 2
                    for x, y in pts:
                        q.ellipse([px(x - r), px(y - r), px(x + r), px(y + r)], 1)
            elif kind == "e":
                q.ellipse([px(v) for v in pts], 1)
            elif kind == "r":
                q.rectangle([px(v) for v in pts], 1)
            else:
                q.polygon([tuple(px(v) for v in p) for p in pts], 1)
        return np.array(im)

    def part(self, name, *shapes, lit=1, dark=1, line=True, tone=None):
        """lit и dark - толщина света и тени по краю."""
        ramp_, m = R[name], self.mask(shapes)
        big = np.pad(m, 8)
        at = lambda dx, dy: big[8 + dy:8 + dy + self.h, 8 + dx:8 + dx + self.w]
        if line:
            ring = nd.binary_dilation(m) & ~m
            self.a[ring] = (*mix(ramp_[3], INK, 0.12), 255)
            self.a[ring & at(0, -1)] = (*mix(ramp_[3], INK, 0.45), 255)
        t = np.ones(m.shape, int)
        if tone is not None:
            t[:] = tone
        else:
            t[~at(dark, dark) | ~at(0, dark) | ~at(1, 0)] = 2
            t[(~at(-lit, -lit) | ~at(0, -lit)) & at(1, 1) & at(0, dark)] = 0
        for k in range(3):
            self.a[m & (t == k)] = (*ramp_[k], 255)
        return m

    def dots(self, color, *pts, tone=1, over=False):
        """over - только поверх уже нарисованного."""
        c = R[color][tone] if isinstance(color, str) else color
        for x, y in pts:
            x, y = px(x), px(y)
            if 0 <= x < self.w and 0 <= y < self.h and (not over or self.a[y, x, 3]):
                self.a[y, x] = (*c[:3], c[3] if len(c) > 3 else 255)


ZERO = dict(walk=None, coil=0.0, hit=0.0, back=0.0, hurt=0.0, fall=0.0, breath=0, blink=False, row=0, i=0, special=None)
P = lambda **k: dict(ZERO, **k)
WALK = [P(walk=i / 8, i=i) for i in range(8)]
IDLE = [P(i=0), P(breath=1, i=1), P(breath=1, i=2), P(blink=True, i=3)]
HURT = [P(hurt=1.0), P(hurt=0.5, i=1)]
FALL = [P(fall=v, i=i) for i, v in enumerate((0.2, 0.45, 0.7, 0.9, 1.0, 1.0))]
ATTACK = [P(coil=v, i=i) for i, v in enumerate((0.3, 0.6, 0.85, 1.0))] + [P(hit=0.75, i=4), P(hit=1.0, i=5), P(hit=0.5, back=1, i=6), P(hit=0.15, back=1, i=7)]
OLD = [WALK, ATTACK, HURT + FALL]                                      # старая раскладка врагов, стойка в отдельном листе


def six(row, count=6):
    v = [P(coil=0.4), P(coil=0.8), P(coil=1.0), P(hit=1.0), P(hit=0.55, back=1), P(hit=0.15, back=1)]
    return [dict(q, row=row, i=i) for i, q in enumerate(v)]


NEW = [IDLE, WALK, six(0), six(1), six(2), [P(hurt=1.0)] + [FALL[k] for k in (0, 2, 3, 5)]]


def feet(p, reach, lift, order=(0, 0.5, 0.5, 0)):
    """Сдвиг стоп: ближняя передняя, ближняя задняя, дальняя передняя, дальняя задняя."""
    if p["walk"] is None:
        return [(0, 0)] * 4
    out = []
    for o in order:
        a = (p["walk"] + o) * math.tau
        out.append((-math.cos(a) * reach, -max(0.0, math.sin(a)) * lift))
    return out


def sheet(draw, w, h, rows, bottom=None):
    out = np.zeros((h * len(rows), w * 8, 4), np.uint8)
    for r, row in enumerate(rows):
        for c, p in enumerate(row):
            d = Pic(w, h)
            draw(d, p)
            out[r * h:(r + 1) * h, c * w:(c + 1) * w] = d.a
    return Image.fromarray(out)

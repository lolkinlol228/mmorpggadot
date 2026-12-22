"""Ломовая лошадь обоза: лепка одним телом (sculpt.py), смотрит влево. Лента: кадр стоя и восемь кадров шага.

    python art/foes/horse.py      # пишет assets/custom/props/cart_horse.png
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

from bog import pen
from kit import Pic
from sculpt import Body, hexes

W, H = 64, 52
MATS = {"bay": hexes("c08a5c 95613f 6f4632 4f3229 35231f 1d1416"), "dark": hexes("6a4c40 4a3430 362727 281e20 1c161a 100d11"), "sock": hexes("ece2cc c4b8a2 988c7c 6c6258 48423f 241f22"),
        "strap": hexes("9a6a4a 70483a 50332e 382528 261b20 151015"), "brass": hexes("ffe08a e8b04a b87c34 80532c 543626 291a16")}
INK, WHITE = (20, 14, 18), (246, 238, 220)


def horse(d, w):
    b = Body(W, H, 48, 34, yaw=24, pitch=15)
    b.base = 2
    bob = 0.0 if w is None else abs(math.sin(w * math.tau)) * 0.9
    nod = 0.0 if w is None else math.sin(w * math.tau * 2) * 1.0
    for x, z, ph in ((-10, 4, 0.0), (-10, -4, 0.5), (11, 4, 0.75), (11, -4, 0.25)):
        a = 0 if w is None else (w + ph) * math.tau
        dx, dy = (0, 0) if w is None else (-math.cos(a) * 5.0, max(0.0, math.sin(a)) * 3.4)
        knee = (x + dx * 0.55 - (1 if x < 0 else -1.5), 9.5 + dy * 0.8 + bob, z)
        b.limb([(x, 18 + bob, z), knee], [4.4 if x > 0 else 3.8, 2.6], "bay", 2.5)
        b.limb([knee, (x + dx, 3.4 + dy, z)], [2.4, 2.0], "bay", 1.0)
        b.ell((x + dx - 0.6, 2.6 + dy, z), (2.9, 2.6, 2.6), "sock", 1.0)
    b.ell((-7, 21 + bob, 0), (9, 8.2, 7.2), "bay", 5)
    b.ell((2, 20.6 + bob, 0), (11, 7.6, 7.2), "bay", 5)
    b.ell((11.5, 22 + bob, 0), (7.6, 8.0, 7.4), "bay", 5)
    head = (-22, 33.5 + bob + nod, 0)
    b.limb([(-10, 25 + bob, 0), (-18, 34 + bob + nod * 0.7, 0)], [6.4, 4.4], "bay", 4)
    b.limb([(-18, 35.5 + bob + nod, 0), (-26.5, 29 + bob + nod, 0)], [4.3, 2.8], "bay", 2)
    b.ell((-27.2, 28.4 + bob + nod, 0), (2.6, 2.5, 2.7), "sock", 1.5)
    for z in (-2, 2):
        b.limb([(-16.5, 38.5 + bob + nod, z), (-16.2, 42.8 + bob + nod, z * 1.3)], [1.5, 0.7], "bay", 1)
    b.limb([(-17.5, 40 + bob + nod, 0), (-12.5, 36 + bob + nod, 0), (-7.5, 29.5 + bob, 0)], [2.2, 2.9, 2.4], "dark", 1.6)      # грива
    swing = 0.0 if w is None else math.sin(w * math.tau) * 1.8
    b.limb([(18, 25 + bob, 0), (22, 20 + bob, swing), (21.5, 11 + bob, swing * 1.6)], [2.0, 2.6, 1.6], "dark", 1.5)
    ring = [(-9.5 + math.cos(a) * 1.5, 22 + bob + math.sin(a) * 9.2, math.cos(a) * 8.0) for a in np.linspace(0, math.tau, 13)]    # хомут
    b.limb(ring, [1.5] * 13, "strap", 0.6)
    b.limb([(-8, 20 + bob, 7.4), (8, 18.6 + bob, 7.6), (20, 16 + bob, 7.4)], [0.9] * 3, "strap", 0.4)
    b.ell((-8.6, 21 + bob, 8.2), (1.3, 1.3, 1.0), "brass", 0.3)
    d.a[:] = b.shade(MATS)
    put = pen(d, b)
    x, y, _ = b.spot((-19.6, 35.6 + bob + nod, 3.9))
    put(INK, (x, y), (x + 1, y), (x, y + 1))
    put(WHITE, (x + 1, y - 1))
    x, y, _ = b.spot((-28.6, 28.6 + bob + nod, 1.6))
    put(INK, (x, y))
    for k in range(6):                                                         # белая проточина на морде
        x, y, _ = b.spot((-20.5 - k * 1.1, 37.4 - k * 0.9 + bob + nod, 1.6))
        put(MATS["sock"][1], (x, y))


if __name__ == "__main__":
    out = Image.new("RGBA", (W * 9, H))
    for i in range(9):
        d = Pic(W, H)
        horse(d, None if i == 0 else (i - 1) / 8)
        out.paste(Image.fromarray(d.a), (i * W, 0))
    out.save(Path(__file__).resolve().parents[2] / "assets/custom/props/cart_horse.png")

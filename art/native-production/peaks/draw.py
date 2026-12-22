"""Предметы загадок Седых пиков: туры, подъёмник, камни с зарубками, карниз, сугроб и вмёрзший ящик.
Свет, контур и палитра общие с врагами и героями (art/foes/kit.py)."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/foes"))
from kit import INK, Pic, R, ramp   # noqa: E402

OUT = ROOT / "assets/custom/props"
R.update({k: ramp(v, 215) for k, v in {"snow": "e4eef0 b9ccd4 8199a8 3f4d5e", "ice": "c4e2ea 86b4c6 56809a 2c4358"}.items()})
R.update({k: ramp(v, 190) for k, v in {"slab": "d6cfba a39d92 6c6a70 32313c", "ribbon": "d8685a a93c40 702a35 3a1c26"}.items()})


def save(name, frames):
    w, h = frames[0].w, frames[0].h
    out = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        out[:, i * w:(i + 1) * w] = f.a
    Image.fromarray(out).save(OUT / f"{name}.png")


def cairn(d, ribbon):
    """Тур 32×42: подошва на y=38. d - сторона верхнего камня, None - лежит плашмя."""
    p = Pic(32, 42)
    p.part("rock2", ("p", [(5, 37), (4, 33), (7, 29), (14, 28), (15, 37)]))
    p.part("rock", ("p", [(14, 37), (13, 31), (17, 28), (25, 29), (28, 33), (27, 37)]))
    p.part("rock", ("p", [(7, 28), (8, 24), (13, 22), (22, 22), (25, 25), (24, 28), (16, 29)]))
    p.part("rock2", ("p", [(10, 22), (10, 19), (14, 17), (20, 17), (23, 19), (22, 22)]))
    p.dots("moss", (6, 32), (7, 31), (8, 31), (18, 24), (19, 24), (20, 25), over=True)
    p.dots("snow", (9, 24), (10, 23), (11, 23), (12, 23), tone=0, over=True)
    if ribbon:
        p.part("ribbon", ("p", [(9, 20), (23, 20), (23, 22), (9, 22)]), dark=0)
        p.part("ribbon", ("p", [(22, 21), (27, 24), (26, 28), (24, 25)]))
    if d is None:
        p.part("slab", ("e", (9, 11, 23, 17)))
        p.dots("snow", (12, 13), (13, 13), (14, 12), tone=0)
        return p
    a = d * math.tau / 16
    at = lambda fwd, side: (16 + math.cos(a) * fwd - math.sin(a) * side, 12 + (math.sin(a) * fwd + math.cos(a) * side) * 0.72)
    low = [(x, y + 3) for x, y in (at(12, 0), at(3, 5), at(-8, 4), at(-8, -4), at(3, -5))]
    top = [at(12, 0), at(3, 5), at(-8, 4), at(-8, -4), at(3, -5)]
    p.part("rock2", ("p", low), ("p", top), tone=2)
    p.part("slab", ("p", top))
    p.part("snow", ("p", [at(11, 0), at(5, 3), at(5, -3)]), line=False, tone=0)   # остриё выбелено
    for k in (-5, -2, 1):
        p.dots("slab", at(k, 0), tone=2)
    return p


def hoist(tilt):
    """Подъёмник 100×80, столб по середине, земля на y=74. tilt > 0 - площадка тяжелее корзины."""
    p = Pic(100, 80)
    for x in (44, 56):
        p.part("wood", ("p", [(x - 2, 74), (x + 2, 74), (50 + (x - 50) // 4 + 2, 14), (50 + (x - 50) // 4 - 2, 14)]))
    p.part("wood", ("r", (42, 52, 58, 55)))
    p.part("wood", ("r", (36, 72, 64, 75)))
    drop = tilt * 4
    left, right = (23, 15 - drop), (77, 15 + drop)
    for x, y, foot in ((left[0], left[1], 46 - drop), (right[0], right[1], 56 + drop)):
        for side in (-12, 12):
            p.dots(tuple(R["leather"][0]), *[(x + side * k / 24, y + (foot - y) * k / 24) for k in range(25)])
            p.dots(tuple(INK), *[(x + side * k / 24 + 1, y + (foot - y) * k / 24) for k in range(25)])
    p.part("wood", ("p", [(left[0] - 4, left[1] - 2), (right[0] + 4, right[1] - 2), (right[0] + 4, right[1] + 2), (left[0] - 4, left[1] + 2)]))
    p.part("iron", ("e", (45, 10, 55, 20)))
    p.part("gold", ("e", (48, 13, 52, 17)))
    y = 46 - drop                                             # корзина с ящиком внутри
    p.part("snow", ("e", (13, y - 6, 33, y + 4)))
    p.part("leather", ("p", [(10, y), (36, y), (33, y + 17), (13, y + 17)]))
    for row in range(3):
        p.dots("leather", *[(k, y + 4 + row * 5) for k in range(12, 35)], tone=2, over=True)
        p.dots("leather", *[(k + row % 2 * 3, y + 6 + row * 5 - j) for k in range(14, 33, 6) for j in range(3)], tone=0, over=True)
    p.part("iron", ("r", (9, y - 1, 37, y + 1)))
    y = 56 + drop                                             # площадка под камни
    p.part("wood", ("p", [(62, y), (92, y), (90, y + 4), (64, y + 4)]))
    p.dots("wood", *[(x, y + k) for x in (69, 77, 85) for k in range(1, 4)], tone=2)
    p.part("iron", ("r", (61, y - 1, 63, y + 5)))
    p.part("iron", ("r", (91, y - 1, 93, y + 5)))
    return p


def stone(n, big):
    """Камень с n зарубками, 24×22, низ на y=19."""
    p = Pic(24, 22)
    w = 6 + big
    p.part("rock", ("p", [(12 - w, 19), (12 - w - 1, 13), (12 - w + 3, 19 - 8 - big), (12 + w - 4, 19 - 9 - big), (12 + w + 1, 13), (12 + w, 19)]))
    x0 = 12 - (n * 2 - 1) // 2
    for k in range(n):
        p.dots(tuple(INK), *[(x0 + k * 2, y) for y in (13, 14, 15, 16)])
        p.dots("slab", (x0 + k * 2, 17), tone=0)
    return p


def lumps(w, h, seed, scale):
    rng = np.random.default_rng(seed)
    n = nd.gaussian_filter(rng.random((h + 40, w + 40)), scale)[20:-20, 20:-20]
    return (n - n.min()) / (n.max() - n.min())


def drift(seed=23):
    """Снег на земле под карнизом: пятно без контура, как снег на самой карте."""
    w, h = 184, 104
    y, x = np.mgrid[:h, :w]
    r = np.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2))
    n = lumps(w, h, seed, 5)
    a = np.zeros((h, w, 4), np.uint8)
    m = n - r ** 2 * 0.62 > 0.16                     # к краям снег рвётся на островки
    m = nd.binary_fill_holes(nd.binary_opening(m, iterations=2))
    for color, mask in (("6f8691", m), ("8fa6af", nd.binary_erosion(m, iterations=1)), ("a3b8bf", nd.binary_erosion(m, iterations=3) & (n > 0.42)), ("b7c8cc", nd.binary_erosion(m, iterations=5) & (n > 0.62))):
        a[mask] = [*bytes.fromhex(color), 255]
    Image.fromarray(a).save(OUT / "peaks_snow.png")


def cornice(k):
    """Карниз 112×46: снежная губа с сосульками. k трещин, 3 - остались только клочья."""
    p = Pic(112, 46)
    x = np.arange(4, 108)
    wave = lambda s: np.round(2.2 * np.sin(x / 9 + s) + 1.6 * np.sin(x / 4.3 + s * 2)).astype(int)
    if k == 3:
        for a, b in ((6, 24), (52, 66), (90, 106)):
            p.part("snow", ("p", [(a, 14), (a + 3, 9), (b - 4, 8), (b, 13), (b - 3, 16)]))
        return p
    belly = 3 + 19 * np.sin((x - 4) / 104 * math.pi) ** 0.6
    top = [(i, 9 + v) for i, v in zip(x, wave(0) // 2)]
    low = [(i, 9 + b + v) for i, b, v in zip(x, belly, wave(1.7))]
    for i in range(8, len(x) - 6, 9):                         # сосульки за губой
        n = 6 + (i * 7) % 9
        px_, py = low[i]
        p.part("ice", ("p", [(px_ - 2, py - 3), (px_ + 2, py - 3), (px_, py + n)]))
    p.part("snow", ("p", top + low[::-1]), lit=2, dark=3)
    rng = np.random.default_rng(3)
    for i in range(10, 96, 7):
        p.dots("snow", (i + 4, 15 + rng.integers(0, 6)), (i + 5, 15 + rng.integers(0, 6)), tone=0, over=True)
    for c in range(k):                                        # каждая трещина через всю губу
        cx = (38, 72)[c]
        path, yy = [], 7
        dx = 0
        for s in range(26):
            dx += (0, 1, 1, -1, 0, -1, -1, 1)[(s + c * 3) % 8]
            path += [(cx + dx, yy + s), (cx + dx + 1, yy + s)]
        p.dots(tuple(R["snow"][3]), *path, over=True)
        for s in range(5):
            p.dots(tuple(R["snow"][3]), (cx + 2 + s, 16 + s // 2), (cx - 3 - s, 21 - s // 2), over=True)
    return p


def crate(state):
    """Ящик под снегом 40×32, низ на y=28: 0 вмёрз, 1 завален, 2 открыт."""
    p = Pic(40, 32)
    if state == 1:
        p.part("snow", ("p", [(2, 28), (5, 20), (11, 13), (19, 10), (27, 12), (34, 19), (38, 28)]), lit=2, dark=2)
        p.part("snow", ("p", [(12, 28), (17, 21), (25, 20), (31, 28)]), line=False, tone=0)
        return p
    p.part("wood", ("r", (9, 12, 31, 27)))
    if state == 2:
        p.part("wood", ("p", [(8, 5), (31, 4), (32, 9), (9, 11)]))
        p.part("boot", ("r", (11, 12, 29, 16)), tone=2)
    else:
        p.dots("wood", *[(x, 17) for x in range(9, 32)], *[(x, 22) for x in range(9, 32)], tone=2)
        p.part("iron", ("r", (18, 11, 22, 18)))
        p.dots("gold", (20, 14), (20, 15), tone=0)
        p.part("snow", ("p", [(7, 13), (9, 8), (16, 6), (24, 7), (31, 9), (33, 13), (28, 12), (25, 15), (22, 12), (15, 12), (12, 15)]), lit=1)
    p.part("iron", ("r", (9, 12, 11, 27)))
    p.part("iron", ("r", (29, 12, 31, 27)))
    p.part("snow", ("p", [(3, 28), (6, 23), (12, 21), (17, 24), (24, 25), (29, 22), (35, 24), (38, 28)]), lit=2)
    return p


def lump():
    p = Pic(16, 14)
    p.part("snow", ("p", [(2, 9), (3, 4), (7, 1), (12, 3), (13, 8), (10, 12), (5, 12)]), lit=2, dark=2)
    return p


if __name__ == "__main__":
    save("peaks_cairn", [cairn(d, r) for r in (False, True) for d in (*range(16), None)])
    save("peaks_hoist", [hoist(t) for t in (-2, -1, 0, 1, 2)])
    save("peaks_stone", [stone(n, i) for i, n in enumerate((3, 5, 6, 7))])
    save("peaks_cornice", [cornice(k) for k in range(4)])
    save("peaks_crate", [crate(k) for k in range(3)])
    save("peaks_lump", [lump()])
    drift()

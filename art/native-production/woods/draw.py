"""Предметы загадок Дальнего бора: брёвна артели, клин, сундук, поленница, берлога, дупло с мёдом, фонарь, корень.
Свет, контур и палитра общие с врагами и героями (art/foes/kit.py)."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/foes"))
from kit import INK, Pic, R, ramp   # noqa: E402

OUT = ROOT / "assets/custom/props"
R.update({k: ramp(v, 190) for k, v in {"bark": "96704e 6b4b38 4a3430 291e22", "cut": "e6c898 c69a66 94683f 4a3226", "rot": "7d8264 575c4a 3c4038 23262a",
                                       "earth": "7c6049 57423a 3d2f2e 231c21", "leaf": "7fa06a 547a52 385745 1f322e"}.items()})
R["honey"] = ramp("ffe08a f0a83a b86a24 5a3420", 215)
DARK = (22, 18, 26)


def save(name, frames):
    w, h = frames[0].w, frames[0].h
    out = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        out[:, i * w:(i + 1) * w] = f.a
    Image.fromarray(out).save(OUT / f"{name}.png")


def post(d):
    """Стоячее бревно 24×34, низ на y=30. d - куда вырублена засечка: 0 вправо, 1 вниз, 2 влево, 3 вверх, 4 гнилое."""
    p = Pic(24, 34)
    rot = d == 4
    p.part("rot" if rot else "bark", ("p", [(7, 8), (17, 8), (18, 30), (6, 30)]), lit=2, dark=2)
    for x, y, n in ((9, 14, 5), (13, 12, 7), (11, 20, 4), (15, 18, 5)):
        p.dots("rot" if rot else "bark", *[(x, y + k) for k in range(n)], tone=2, over=True)
    if rot:
        p.part("rot", ("p", [(7, 11), (8, 5), (11, 10), (14, 7), (17, 11), (16, 14), (8, 14)]), dark=0)
        for x, y in ((5, 18), (17, 23)):
            p.part("cloth", ("e", (x - 2, y - 1, x + 3, y + 2)))
        p.dots("leaf", *[(x, 29 - (x * 5) % 3) for x in range(6, 19)], tone=0)
        return p
    p.part("cut", ("e", (7, 4, 17, 11)))
    p.dots("cut", (11, 7), (12, 7), (13, 7), (12, 8), tone=2)
    p.part("linen", ("r", (6, 14, 18, 16)), dark=0)          # верёвка лебёдки
    if d in (0, 2):
        s = 1 if d == 0 else -1
        p.part("cut", ("p", [(12 + s * 6, 21), (12 + s * 6, 28), (12, 27)]), line=False, tone=0)
        p.dots(tuple(INK), *[(12 + s * (6 - k), 21 + k) for k in range(6)])
    elif d == 1:
        p.part("cut", ("p", [(8, 21), (16, 21), (15, 27), (9, 27)]), line=False, tone=0)
        p.dots(tuple(INK), *[(x, 21) for x in range(8, 17)], *[(x, 27) for x in range(9, 16)])
    else:
        p.dots("cut", *[(x, y) for y in (25, 26) for x in range(6, 9)], *[(x, y) for y in (25, 26) for x in range(16, 19)], tone=0)
    return p


def fall(d, k):
    """Падающее бревно 108×108, пень на (54, 56). k = 0, 1, 2: треть, две трети, лежит."""
    p = Pic(108, 108)
    a = (0.35, 0.8, 1.0)[k] * math.pi / 2
    L = 43
    up, fwd = math.cos(a) * L, math.sin(a) * L
    dx, dy = ((1, 0), (0, 1), (-1, 0), (0, -1))[d]
    tip = (54 + dx * fwd, 55 + dy * fwd * 0.76 - up)
    base = (54, 55)
    n = math.hypot(tip[0] - base[0], tip[1] - base[1]) or 1
    nx, ny = -(tip[1] - base[1]) / n * 5, (tip[0] - base[0]) / n * 5
    p.part("cut", ("e", (49, 53, 59, 60)))
    p.part("bark", ("p", [(base[0] + nx, base[1] + ny), (tip[0] + nx, tip[1] + ny), (tip[0] - nx, tip[1] - ny), (base[0] - nx, base[1] - ny)]), lit=2, dark=2)
    for s, o in ((0.2, -0.4), (0.45, 0.3), (0.65, -0.2), (0.8, 0.5)):
        p.dots("bark", *[(base[0] + (tip[0] - base[0]) * (s + j / 40) + nx * o, base[1] + (tip[1] - base[1]) * (s + j / 40) + ny * o) for j in range(5)], tone=2, over=True)
    p.part("cut", ("e", (tip[0] - 5, tip[1] - 4, tip[0] + 5, tip[1] + 4)) if d in (1, 3) or k == 0 else ("e", (tip[0] - 3, tip[1] - 5, tip[0] + 3, tip[1] + 5)))
    p.dots("cut", (tip[0], tip[1]), (tip[0] + 1, tip[1]), tone=2)
    return p


def wedge():
    p = Pic(28, 26)
    p.part("bark", ("p", [(6, 14), (20, 14), (21, 23), (5, 23)]), dark=2)
    p.part("cut", ("e", (6, 10, 20, 17)))
    p.part("iron", ("p", [(10, 6), (14, 6), (13, 14), (11, 14)]))
    p.part("wood", ("l", [(17, 13), (23, 5)], 2))
    p.part("iron", ("p", [(19, 2), (25, 5), (24, 9), (18, 6)]))
    return p


def crate(k):
    """40×34, низ на y=30: 0 сундук под засовом, 1 открыт, 2 поленница."""
    p = Pic(40, 34)
    if k == 2:
        for row, xs in ((25, (7, 15, 23, 31)), (18, (11, 19, 27)), (11, (15, 23))):
            for x in xs:
                p.part("bark", ("e", (x - 4, row - 3, x + 5, row + 5)))
                p.part("cut", ("e", (x - 2, row - 1, x + 3, row + 3)), line=False)
                p.dots("cut", (x, row + 1), tone=2)
        return p
    p.part("wood", ("r", (8, 14, 32, 29)))
    p.dots("wood", *[(x, y) for x in range(9, 32) for y in (19, 24)], tone=2)
    if k == 1:
        p.part("wood", ("p", [(7, 5), (33, 5), (32, 11), (8, 11)]))
        p.dots(DARK, *[(x, y) for x in range(10, 31) for y in (14, 15, 16)])
        p.dots("gold", (14, 16), (17, 15), (18, 16), (24, 16), tone=0)
    else:
        p.part("wood", ("p", [(8, 14), (10, 7), (30, 7), (32, 14)]))
        p.part("bark", ("r", (3, 15, 37, 19)), dark=2)       # засов
        p.part("cut", ("e", (1, 14, 5, 20)))
    for x in (11, 28):
        p.part("iron", ("r", (x, 13 if k else 8, x + 2, 29)))
    return p


def den():
    """Берлога 88×66, низ на y=60: холм с корнями и чёрным лазом."""
    p = Pic(88, 66)
    p.part("earth", ("p", [(4, 60), (7, 42), (17, 24), (32, 12), (50, 9), (67, 18), (79, 36), (84, 60)]), lit=2, dark=4)
    for x, y in ((14, 46), (22, 32), (66, 30), (74, 46), (60, 20), (30, 22)):
        p.dots("earth", (x, y), (x + 1, y), (x + 2, y + 1), tone=2)
        p.dots("earth", (x + 1, y - 2), (x + 2, y - 2), tone=0)
    p.part("earth", ("p", [(25, 60), (26, 44), (34, 33), (46, 30), (57, 35), (63, 46), (63, 60)]), tone=2)
    p.dots(DARK, *[(x, y) for x in range(28, 62) for y in range(33, 60) if ((x - 44.5) / 16) ** 2 + ((y - 60) / 26) ** 2 < 1])
    for pts in ([(46, 12), (38, 22), (30, 34), (24, 50), (20, 59)], [(50, 11), (56, 24), (64, 38), (67, 58)], [(44, 14), (45, 26), (41, 36), (42, 43)]):
        p.part("bark", ("l", pts, 3))
    p.part("bark", ("p", [(40, 16), (42, 4), (47, 6), (50, 2), (54, 5), (55, 17)]))
    p.part("cut", ("p", [(43, 5), (47, 7), (50, 4), (53, 6), (50, 8), (45, 8)]), line=False)
    for x0, y0, w in ((12, 30, 11), (30, 12, 9), (62, 16, 12), (72, 34, 9)):
        p.part("leaf", ("p", [(x0 - 2, y0 + 4), (x0, y0), (x0 + w // 2, y0 - 2), (x0 + w, y0 + 2), (x0 + w - 1, y0 + 6), (x0 + 3, y0 + 7)]))
    return p


def hive():
    """Дуплистое дерево 56×84, низ на y=79."""
    p = Pic(56, 84)
    p.part("bark", ("p", [(18, 79), (20, 52), (17, 34), (19, 18), (25, 8), (31, 10), (36, 20), (36, 40), (38, 58), (42, 79), (33, 76), (27, 80)]), lit=2, dark=4)
    p.part("bark", ("l", [(20, 30), (11, 20), (8, 10)], 4))
    p.part("bark", ("l", [(35, 26), (44, 17), (46, 8)], 4))
    for x, y, n in ((23, 18, 9), (31, 16, 7), (23, 56, 14), (32, 60, 12), (28, 66, 9)):
        p.dots("bark", *[(x + (k // 5) % 2, y + k) for k in range(n)], tone=2, over=True)
    p.part("bark", ("e", (21, 32, 34, 52)), tone=2)
    p.dots(DARK, *[(x, y) for x in range(22, 34) for y in range(33, 52) if ((x - 27.5) / 5) ** 2 + ((y - 42) / 8) ** 2 < 1])
    p.part("honey", ("p", [(24, 42), (31, 41), (32, 48), (30, 57), (28, 50), (26, 60), (24, 49)]), dark=1)
    for x0, y0 in ((2, 4), (38, 2), (20, 0)):
        p.part("leaf", ("p", [(x0, y0 + 9), (x0 + 1, y0 + 3), (x0 + 7, y0 + 1), (x0 + 14, y0 + 4), (x0 + 15, y0 + 10), (x0 + 8, y0 + 13)]))
    return p


def lamp(lit):
    """Фонарь на столбике 24×48, низ на y=44."""
    p = Pic(24, 48)
    p.part("wood", ("p", [(5, 6), (8, 6), (8, 44), (4, 44)]))
    p.part("wood", ("r", (5, 7, 18, 9)))
    p.part("iron", ("r", (12, 13, 20, 15)))
    p.part("honey" if lit else "dark", ("r", (13, 16, 19, 23)), dark=1)
    if lit:
        p.dots("honey", (15, 18), (16, 18), (16, 19), (15, 20), tone=0)
    p.part("iron", ("r", (12, 24, 20, 26)))
    p.dots("iron", (16, 10), (16, 11), (16, 12), tone=0)
    return p


def root(k):
    """Вывернутый корень 64×48, низ на y=43. k = 1 - виден пустой раскоп."""
    p = Pic(64, 48)
    p.part("earth", ("e", (6, 33, 58, 45)))
    p.dots(DARK, *[(x, y) for x in range(18, 46) for y in range(35, 44) if ((x - 32) / 13) ** 2 + ((y - 39) / 4) ** 2 < 1])
    for pts, t in (([(32, 14), (20, 22), (12, 36)], 5), ([(32, 14), (28, 26), (24, 38)], 4), ([(34, 14), (44, 24), (52, 37)], 5), ([(34, 14), (38, 26), (40, 38)], 4)):
        p.part("bark", ("l", pts, t))
    p.part("bark", ("p", [(24, 18), (25, 6), (29, 3), (33, 7), (37, 2), (41, 6), (42, 19), (33, 23)]), dark=3)
    p.dots("bark", *[(29, y) for y in range(8, 17)], *[(36, y) for y in range(7, 18)], tone=2)
    p.part("leaf", ("p", [(20, 12), (23, 7), (29, 7), (32, 11), (27, 14)]))
    if k:
        p.part("leather", ("p", [(45, 42), (46, 37), (50, 36), (53, 39), (53, 43)]))
        p.dots("gold", (43, 43), (55, 44), (41, 44), tone=0)
    return p


def pot():
    p = Pic(16, 16)
    p.part("leather", ("p", [(3, 6), (12, 6), (13, 11), (10, 14), (5, 14), (2, 11)]))
    p.part("honey", ("e", (3, 3, 12, 8)))
    p.dots("honey", (5, 9), (5, 10), (10, 9), tone=1)
    return p


if __name__ == "__main__":
    save("woods_post", [post(d) for d in range(5)])
    save("woods_fall", [fall(d, k) for d in range(4) for k in range(3)])
    save("woods_wedge", [wedge()])
    save("woods_crate", [crate(k) for k in range(3)])
    save("woods_den", [den()])
    save("woods_hive", [hive()])
    save("woods_lamp", [lamp(k) for k in (True, False)])
    save("woods_root", [root(k) for k in range(2)])
    save("woods_pot", [pot()])

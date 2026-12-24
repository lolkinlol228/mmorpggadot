"""Рисунки чужих приёмов (40 уровень), родной размер: python art/native-production/sixth/draw.py
Камни Голема, кнут Атамана, рама Зеркального, свечи Хора, перья Буревестника, металл Северина. Краски сняты с листов боссов.
Кадры в ряд, повороты по 16 сторон начиная вправо и по часовой стрелке. Собирает их scripts/sixth_fx.gd."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/foes"))
from kit import INK, Pic, R, ramp   # noqa: E402

OUT = ROOT / "assets/custom/vfx"
R.update({k: ramp(v, 235, 0.8) for k, v in {
    "golem": "aaa69f 85838e 5c5a6e 252331", "golem2": "c4bda6 9a968f 6a6672 252331", "hot": "fff4c8 ffc45a e0602c 6a2424", "dust": "e2d2ae c4ae88 9a8468 6a5848", "dirt": "a88462 7a5a44 553d34 2c2024",
    "rope": "e8c890 c89a60 926440 3a2420", "iron": "d8dce2 9aa0ac 5c6472 1f2436", "grip": "c87060 a05a52 78393f 291824", "gild": "ffe3a0 d9a254 a06d3c 1f1417",
    "pane": "a9ead2 3b8b8a 21505c 10303c", "shard": "f4fffa a9ead2 489f99 10303c", "wax": "f6eccb d8c79c a08c6c 3a322c", "face": "d8ecc8 a9c9a6 5d7a58 243641",
    "plume": "6c86b8 48619a 324678 0a1026", "frost": "ffffff d4f4ff 94d4f8 1c2f64", "metal": "ffe9a0 ffb347 e0602c 5a2222", "ladle": "95969f 5c6472 3e3a48 1f2436"}.items()})
SIDES = 16


def line(frames):
    w, h = frames[0].w, frames[0].h
    out = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        out[:, i * w:(i + 1) * w] = f.a
    return out


def save(name, *rows):
    rows = [line(r) for r in rows]
    w = max(r.shape[1] for r in rows)
    out = np.concatenate([np.pad(r, ((0, 0), (0, w - r.shape[1]), (0, 0))) for r in rows])
    Image.fromarray(out).save(OUT / f"sixth_{name}.png", optimize=True)


def turn(x, y, a, pts):
    c, s = math.cos(a), math.sin(a)
    return [(x + u * c - v * s, y + u * s + v * c) for u, v in pts]


# ---------- камни: 30x44, низ на строке 40
STONES = [
    [(5, 40), (4, 26), (7, 11), (12, 4), (17, 6), (21, 16), (23, 30), (24, 40)],
    [(3, 40), (2, 28), (6, 19), (12, 15), (20, 16), (26, 23), (27, 40)],
    [(7, 40), (6, 24), (10, 9), (15, 1), (18, 8), (21, 22), (22, 40)],
    [(4, 40), (5, 22), (9, 13), (18, 10), (24, 14), (25, 40)],
    [(3, 40), (3, 14), (7, 6), (13, 3), (19, 4), (25, 10), (27, 40)]]
LIT = [[(5, 26), (8, 12), (12, 5), (15, 6), (12, 18), (10, 30)], [(3, 28), (7, 20), (12, 16), (17, 17), (13, 24), (8, 31)], [(7, 24), (11, 9), (15, 2), (15, 14), (12, 28)],
       [(6, 22), (10, 14), (17, 11), (17, 18), (11, 24), (8, 32)], [(4, 15), (8, 7), (13, 4), (17, 5), (13, 9), (8, 14), (6, 28)]]
SPLIT = [[(13, 5), (15, 14), (11, 21), (16, 29), (13, 39)], [(13, 16), (16, 23), (12, 30), (15, 39)], [(15, 3), (13, 13), (17, 21), (13, 30), (16, 39)],
         [(16, 11), (13, 19), (18, 27), (14, 39)], [(8, 6), (7, 16), (5, 24), (8, 32), (6, 39)]]


def stone(n, crack=0):
    d = Pic(30, 44)
    m = d.part("golem", ("p", STONES[n]), lit=2, dark=3)
    top = d.mask([("p", LIT[n])]) & m
    d.a[top] = (*R["golem2"][1], 255)
    edge = top & ~np.roll(top, 1, 0)
    d.a[edge] = (*R["golem2"][0], 255)
    for x, y in ((9, 27), (17, 33), (19, 24), (11, 35)):                 # сколы: тень сверху, свет снизу
        d.dots(R["golem"][2], (x, y), (x + 1, y), (x + 2, y + 1), over=True)
        d.dots(R["golem"][0], (x, y + 1), (x + 1, y + 1), over=True)
    if n == 4:                                                          # замковый камень со скважиной
        for shapes, c in (([("e", (8, 10, 20, 22)), ("p", [(12, 19), (16, 19), (20, 33), (8, 33)])], R["hot"][2]), ([("e", (9, 11, 19, 21)), ("p", [(12, 19), (16, 19), (19, 32), (9, 32)])], R["hot"][1]),
                          ([("e", (11, 13, 17, 19)), ("p", [(13, 18), (15, 18), (17, 30), (11, 30)])], (24, 18, 26))):
            d.a[d.mask(shapes) & m] = (*c, 255)
    if crack:
        pts = SPLIT[n]
        d.a[d.mask([("l", pts, 3 if crack > 1 else 1)]) & m] = (*R["golem"][3], 255)
        if crack > 1:
            d.a[d.mask([("l", pts, 1)]) & m] = (*R["hot"][2], 255)
            half = d.a.copy()                                           # правая половина съехала вниз
            d.a[:] = 0
            for y in range(44):
                cut = next((a[0] + (b[0] - a[0]) * (y - a[1]) / max(1, b[1] - a[1]) for a, b in zip(pts, pts[1:]) if a[1] <= y <= b[1]), pts[0][0] if y < pts[0][1] else pts[-1][0])
                cut = round(cut)
                d.a[y, :cut] = half[y, :cut]
                if y + 5 <= 41:
                    d.a[y + 5, cut + 1:] = np.where(half[y, cut:-1][:, 3:] > 0, half[y, cut:-1], d.a[y + 5, cut + 1:])
    return d


def rubble(n):
    d = Pic(30, 44)
    big = [[(4, 40), (6, 33), (12, 30), (17, 34), (18, 40)], [(9, 40), (11, 32), (18, 29), (24, 33), (26, 40)]][n % 2]
    d.part("golem", ("p", big), lit=1, dark=2)
    for i, (x, y, r) in enumerate((((21, 38, 3), (2, 39, 2), (26, 40, 1)), ((5, 38, 3), (28, 39, 1), (1, 40, 1)))[n % 2]):
        d.part("golem2" if i == 0 else "golem", ("p", [(x - r, y + r - 1), (x - r + 1, y - r), (x + r - 1, y - r), (x + r, y + r - 1)]))
    return d


def mound(k):
    """Вывороченная земля у подножия камня."""
    d = Pic(30, 44)
    w = (8, 12, 14)[k]
    d.part("dirt", ("p", [(15 - w, 42), (15 - w + 3, 38), (12, 37 - k // 2), (18, 38), (15 + w - 3, 37), (15 + w, 42)]), lit=1, dark=1)
    d.a[:38 - k // 2 + 1, 13:17] = 0
    d.dots("dirt", (15 - w + 4, 40), (20, 39), (24, 41), (9, 39), tone=0, over=True)
    return d


def chip(name, pts):
    d = Pic(10, 10)
    d.part(name, ("p", [(x + 5, y + 5) for x, y in pts]))
    return d


CHIPS = [[(-3, 1), (-1, -3), (2, -2), (3, 2), (0, 3)], [(-2, 2), (-2, -2), (1, -3), (2, 1)], [(-3, 0), (0, -2), (3, 0), (1, 2)], [(-1, 2), (-2, -1), (1, -2), (2, 1)], [(-1, 1), (0, -1), (1, 1)], [(0, 1), (0, 0), (1, 0)]]
SHARDS = [[(-4, 3), (0, -4), (3, 1)], [(-3, -3), (3, -1), (-1, 4)], [(-2, 4), (-1, -4), (2, -1)], [(-4, 0), (3, -2), (2, 2)], [(-2, 2), (1, -2), (2, 1)], [(-1, 1), (1, -1), (1, 1)]]


# ---------- кнут
def hook(a):
    d = Pic(20, 20)
    d.part("grip", ("p", turn(10, 10, a, [(-6, -2), (-3, -2), (-3, 2), (-6, 2)])))
    d.part("iron", ("p", turn(10, 10, a, [(-3, -2), (2, -2), (7, 1), (2, 1), (1, 5), (-2, 4), (-1, 1), (-3, 1)])))
    return d


def snap(k):
    """Щелчок: рваная вспышка воздуха, а не звезда."""
    d = Pic(36, 36)
    r0, r1 = ((2, 9), (7, 15), (12, 17))[k]
    for i, a in enumerate((0.2, 0.9, 1.5, 2.4, 3.0, 3.9, 4.6, 5.5)):
        q = r1 * (1.0 if i % 2 else 0.72)
        for w, c in ((1.9 - k * 0.4, R["hot"][1]), (0.9, (255, 252, 236))):
            d.a[d.mask([("p", turn(18, 18, a, [(r0, -w), (q, 0), (r0, w)]))])] = (*c, 255)
    if k == 0:
        d.a[d.mask([("e", (14, 14, 22, 22))])] = (255, 252, 236, 255)
    return d


# ---------- рама Зеркального: 40x60, низ на строке 56
def frame(k):
    """0 проступает, 1 целая, 2 разбита: дыра в стекле, 3 распалась на куски."""
    d = Pic(40, 60)
    oval = lambda q: ("e", (5 + q, 8 + q, 35 - q, 54 - q))
    if k < 3:
        d.part("gild", ("p", [(20, 0), (24, 9), (16, 9)]), lit=1)
        d.part("gild", ("p", [(8, 57), (13, 49), (18, 53), (16, 57)]), ("p", [(32, 57), (27, 49), (22, 53), (24, 57)]))
        ring = d.mask([oval(0)]) & ~d.mask([oval(5)])
        d.part("gild", oval(0), lit=1, dark=1)
        d.a[d.mask([oval(4)])] = (*R["gild"][3], 255)
        hole = d.mask([oval(5)])
        d.a[hole] = (*R["pane"][2], 255)
        for x0 in (0, 13):                                              # косые блики
            d.a[d.mask([("p", [(12 + x0, 46), (24 + x0, 14), (28 + x0, 14), (16 + x0, 46)])]) & hole] = (*R["pane"][1], 255)
        for x, y in ((6, 20), (6, 40), (33, 20), (33, 40)):
            d.part("gild", ("e", (x - 2, y - 3, x + 3, y + 3)))
        d.dots("gild", (10, 15), (9, 17), (13, 12), (16, 10), (7, 27), (7, 30), tone=0, over=True)
        if k == 0:
            keep = np.fromfunction(lambda y, x: ((x * 5 + y * 3) % 7 < 4) | (ring[y.astype(int), x.astype(int)] & ((x + y) % 5 < 4)), (60, 40))
            d.a[~keep] = 0
        if k == 2:
            star = [(20, 12), (23, 20), (29, 18), (26, 27), (31, 34), (25, 37), (27, 47), (20, 42), (14, 48), (15, 38), (9, 34), (14, 27), (10, 19), (17, 21)]
            gone = d.mask([("p", star)]) & hole
            d.a[gone] = (18, 34, 46, 255)
            rim = gone & ~(np.roll(gone, 1, 0) & np.roll(gone, -1, 0) & np.roll(gone, 1, 1) & np.roll(gone, -1, 1))
            d.a[rim] = (*R["shard"][0], 255)
            d.a[12:17, 30:34] = 0
    else:
        for pts in ([(3, 57), (4, 47), (8, 41), (11, 43), (8, 49), (9, 57)], [(37, 57), (36, 50), (32, 45), (29, 47), (32, 52), (31, 57)], [(13, 57), (18, 52), (25, 53), (27, 57)]):
            d.part("gild", ("p", pts))
        for pts in ([(11, 57), (13, 50), (16, 57)], [(24, 55), (28, 49), (29, 57)]):
            d.part("shard", ("p", pts))
    return d


# ---------- свечи: 16x28, низ на строке 25
def candle(n, k):
    """k: 0 не горит, 1..3 дрожит, 4..6 поёт, 7..9 дымит."""
    d = Pic(16, 28)
    h = (9, 7, 11)[n]
    top = 25 - h
    d.part("wax", ("e", (2, 22, 13, 26)))
    d.part("wax", ("r", (5, top, 9, 24)), lit=1, dark=1)
    d.dots("wax", (5, top), (6, top), (7, top), (5, top + 1), (6, top + 3 + n % 2), (6, top + 4), tone=0, over=True)
    d.dots("wax", *(((10, top + 2), (10, top + 3)), ((4, top + 2), (4, top + 3), (4, top + 4)), ((10, top + 4), (10, top + 5), (4, top + 6)))[n], tone=1)
    wick = (7, top - 1)
    d.dots((48, 34, 34), wick)
    x, y = 7, top - 1
    if 1 <= k <= 3:
        lean = (0, 1, -1)[k - 1]
        d.a[d.mask([("p", [(x - 2, y - 1), (x - 1, y - 4), (x + lean, y - 7), (x + 1, y - 4), (x + 2, y - 1), (x, y)])])] = (*R["metal"][1], 255)
        d.dots(R["metal"][0], (x, y - 1), (x, y - 2), (x, y - 3), (x + (lean > 0), y - 4))
        d.dots(R["metal"][2], (x + lean, y - 7), (x - 2, y - 1), (x + 2, y - 1))
    if 4 <= k <= 6:                                                     # язычок раскрывает рот
        w, up = ((3, 10), (4, 12), (3, 11))[k - 4]
        up = min(up, y)
        d.a[d.mask([("p", [(x - w, y - 2), (x - w + 1, y - 6), (x - 1, y - 8), (x, y - up), (x + 1, y - 7), (x + w - 1, y - 6), (x + w, y - 2), (x + 1, y), (x - 1, y)])])] = (*R["metal"][2], 255)
        d.a[d.mask([("p", [(x - w + 1, y - 2), (x - w + 2, y - 6), (x, y - up + 3), (x + w - 2, y - 6), (x + w - 1, y - 2), (x, y)])])] = (*R["metal"][1], 255)
        d.a[d.mask([("r", (x - 1, y - 6, x + 1, y - 1))])] = (*R["metal"][0], 255)
        d.dots((90, 28, 34), (x - 1, y - 5), (x + 1, y - 5), (x, y - 2), (x, y - 3), *(((x - 1, y - 2), (x + 1, y - 2), (x, y - 1)) if k == 5 else ()))
    if k >= 7:
        j = k - 7
        for i in range(3 + j):
            d.dots((206, 208, 200) if i % 2 else (150, 156, 158), (x + round(math.sin(i * 1.3 + j) * 1.4), y - 1 - i * 2 - j), (x + round(math.sin(i * 1.3 + j) * 1.4), y - 2 - i * 2 - j))
    return d


def drip(n):
    """Натёкший воск между свечами: по нему читается край круга."""
    d = Pic(16, 10)
    d.part("wax", *(("e", v) for v in (((2, 4, 9, 7), (8, 5, 12, 8)), ((4, 3, 12, 7), (2, 5, 5, 7)), ((3, 4, 7, 7), (10, 3, 13, 5)))[n]))
    return d


NOTE = ["....XX..", "....XXX.", "....X.XX", "....X..X", "....X...", ".XXXX...", "XXXXX...", "XXXX....", ".XX....."]
NOTE2 = ["..XXXXXX", "..XXXXXX", "..X....X", "..X....X", "..X....X", "XXX..XXX", "XXX..XXX", "XX...XX.", "........"]


def note(rows):
    d = Pic(14, 14)
    pts = [(x + 3, y + 2) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "X"]
    d.part("face", *(("r", (x, y, x, y)) for x, y in pts), tone=0)
    return d


def voice(k):
    """Лицо из Хора: бледное, под капюшоном, глаза закрыты, рот раскрывается."""
    d = Pic(14, 14)
    d.part("face", ("p", [(6, 0), (8, 0), (12, 4), (12, 9), (9, 13), (5, 13), (2, 9), (2, 4)]), tone=2)
    d.a[d.mask([("e", (4, 3, 10, 12))])] = (*R["face"][1], 255)
    d.a[d.mask([("e", (4, 3, 8, 8))])] = (*R["face"][0], 255)
    d.dots((52, 74, 80), (4, 7), (5, 6), (9, 6), (10, 7))
    d.a[d.mask([("r", ((7, 10, 7, 10), (6, 9, 8, 10), (6, 8, 8, 11))[k])])] = (30, 30, 42, 255)
    return d


# ---------- буря
def feather(a, name, long):
    """Маховое перо: узкое опахало вокруг стержня, белый конец, у основания пух."""
    d = Pic(24, 24)
    k = long / 8
    body = turn(12, 12, a, [(-5 * k, -0.6), (-3 * k, -2.4 * k), (4 * k, -2 * k), (10 * k, 0.6), (5 * k, 1.8 * k), (-3 * k, 1.4 * k), (-5 * k, 0.6)])
    m = d.part(name, ("p", body), ("l", turn(12, 12, a, [(-10 * k, 0), (-4 * k, 0)]), 1), lit=1, dark=1)
    tip = d.mask([("p", turn(12, 12, a, [(3 * k, -6), (12, -6), (12, 6), (5 * k, 6)]))]) & m
    d.a[tip] = (*R["frost"][0 if name == "plume" else 2], 255)
    d.a[d.mask([("l", turn(12, 12, a, [(-10 * k, 0), (4 * k, 0)]), 1)]) & m] = (*R["frost"][1 if name == "plume" else 0], 255)
    for u in (-1.0, 2.2):                                               # прорези опахала
        d.a[d.mask([("l", turn(12, 12, a, [(u * k, 2.2 * k), ((u - 1) * k, 0.9)]), 1)]) & m] = (*R[name][3], 255)
    return d


def gust(a, k):
    """Рваная прядь ветра: тело толще к голове, голова закручена, хвост оборван. k - как далеко разошлась."""
    d = Pic(56, 56)
    flip = 1 if math.cos(a) >= 0 else -1                                # завиток всегда вверх
    body, light = np.zeros((56, 56), bool), np.zeros((56, 56), bool)
    for q, (off, start, end, fat) in enumerate(((1, -25, 11, 3.0), (-11, -10, 15, 2.2))):
        gaps = ((0.16, 0.24), (0.34, 0.42), (0.52, 0.56), (0.7, 0.74))[:1 + k + (q > 0)]
        for i in range(121):
            u = i / 120
            if any(g0 < u < g1 + 0.03 * k for g0, g1 in gaps):
                continue
            v = min(u, 0.76)
            x, y = start + (end - start) * v, off + math.sin(v * 3.2 + q) * (3 + k)
            if u > 0.76:                                                # конец закручивается в завиток
                t = (u - 0.76) / 0.24 * 4.4
                x, y = x + math.sin(t) * (5.4 - t * 0.5), y - (1 - math.cos(t)) * (4.4 - t * 0.4)
            w = max(1.0, fat * (1 - k * 0.22) * min(1.0, u * 1.8 + 0.1) * (1.0 if u < 0.76 else 1.0 - (u - 0.76) * 2.0))
            (cx, cy), = turn(28, 28, a, [(x, y * flip)])
            for yy in range(math.floor(cy - w / 2 + 0.5), math.floor(cy - w / 2 + 0.5) + max(1, round(w))):
                for xx in range(math.floor(cx - w / 2 + 0.5), math.floor(cx - w / 2 + 0.5) + max(1, round(w))):
                    if 0 <= xx < 56 and 0 <= yy < 56:
                        body[yy, xx] = True
                        light[yy, xx] |= yy < cy - w / 2 + w * 0.6
    d.a[body] = (*R["frost"][1], 255)
    d.a[body & ~np.roll(body, -1, 0) & np.roll(body, 1, 0)] = (*R["frost"][2], 255)           # нижний край темнее: прядь видна и на траве, и на песке
    d.a[body & ~np.roll(body, 1, 0)] = (*R["frost"][0], 255)
    return d


def puff(k, name):
    """Пыль из-под ног: низкое облачко стелется, редеет снизу и рвётся на клочья."""
    d = Pic(28, 22)
    shapes = ([("e", (10, 13, 16, 18)), ("e", (13, 14, 19, 18))],
              [("e", (7, 12, 14, 18)), ("e", (12, 10, 18, 17)), ("e", (16, 13, 22, 18))],
              [("e", (4, 12, 11, 17)), ("e", (10, 8, 17, 15)), ("e", (17, 11, 24, 16))],
              [("e", (3, 11, 8, 15)), ("e", (11, 6, 16, 11)), ("e", (20, 9, 25, 13))],
              [("e", (3, 10, 6, 12)), ("e", (12, 5, 15, 7)), ("e", (22, 8, 24, 10))])[k]
    m = d.part(name, *shapes, line=False, lit=2, dark=1)
    if k > 1:                                                           # изнутри уже просвечивает земля
        hole = d.mask([("e", (6, 14, 10, 17)), ("e", (12, 11, 17, 15)), ("e", (18, 14, 23, 16))] if k == 2 else [("e", (4, 13, 8, 16)), ("e", (12, 9, 16, 12)), ("e", (20, 11, 25, 14))])
        d.a[hole & m] = 0
    return d


# ---------- металл
def ladle(k):
    """Ковш Литейщика: ровно, наклонён, опрокинут. Носик вправо."""
    d = Pic(34, 30)
    a = (0.0, 0.42, 0.8)[k]
    d.part("wood", ("l", turn(15, 15, a, [(-3, -3), (-13, -8)]), 3))
    d.part("ladle", ("p", turn(15, 15, a, [(-7, -5), (9, -5), (12, -7), (9, 0), (5, 6), (-4, 6), (-7, 1)])), lit=1, dark=2)
    d.a[d.mask([("p", turn(15, 15, a, [(-6, -5), (10, -6), (9, -3), (-5, -3)]))])] = (*R["metal"][0], 255)
    d.a[d.mask([("l", turn(15, 15, a, [(-6, -3), (8, -2.6)]), 1)])] = (*R["metal"][2], 255)
    return d


def gob(k):
    """Брызги металла: капля с хвостом, круглая, мелкие."""
    d = Pic(12, 12)
    d.part("metal", *(([("p", [(6, 1), (8, 6), (7, 9), (5, 9), (4, 6)])], [("e", (4, 4, 8, 8))], [("e", (5, 5, 7, 7))], [("r", (5, 6, 7, 7))])[k]))
    d.dots(R["metal"][0], (5, 6), over=True)
    return d


def bubble(k):
    d = Pic(12, 12)
    if k < 3:
        r = (1.5, 2.5, 3.5)[k]
        d.part("metal", ("e", (6 - r, 7 - r, 6 + r, 7 + r)))
        d.dots((255, 252, 226), (5, 6 - k // 2))
    else:
        for i in range(6):
            a = i * math.tau / 6 + 0.4
            q = 4 if k == 3 else 5
            d.dots(R["metal"][0 if k == 3 else 2], (6 + math.cos(a) * q, 6 + math.sin(a) * q * 0.8))
    return d


def main():
    n = range(5)
    save("stones", [stone(i) for i in n], [stone(i, 1) for i in n], [stone(i, 2) for i in n], [rubble(i) for i in n], [mound(i) for i in range(3)])
    save("chips", [chip("golem", p) for p in CHIPS], [chip("dirt", p) for p in CHIPS], [chip("shard", p) for p in SHARDS])
    ways = [i * math.tau / SIDES for i in range(SIDES)]
    save("hook", [hook(a) for a in ways])
    save("snap", [snap(k) for k in range(3)])
    save("frame", [frame(k) for k in range(4)])
    save("candle", *[[candle(i, k) for k in range(10)] for i in range(3)])
    save("drip", [drip(k) for k in range(3)])
    save("voice", [voice(k) for k in range(3)] + [note(NOTE), note(NOTE2)])
    save("feather", [feather(a, "plume", 8) for a in ways], [feather(a, "plume", 5) for a in ways], [feather(a, "frost", 6) for a in ways])
    save("gust", *[[gust(a, k) for a in ways] for k in range(3)])
    save("puff", [puff(k, "dust") for k in range(5)], [puff(k, "golem2") for k in range(5)])
    save("ladle", [ladle(k) for k in range(3)])
    save("melt", [gob(k) for k in range(4)], [bubble(k) for k in range(5)])


if __name__ == "__main__":
    main()

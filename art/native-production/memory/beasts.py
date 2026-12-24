"""Вещи и мелкие звери из воспоминаний. Клетка 64x64, земля на строке 46, центр 32: те же, что у людей."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/foes"))
from kit import Pic, R, ramp   # noqa: E402

G = 46
# Краски выбраны по светлоте: в игре их переводят в тона самой реликвии.
R.update({k: ramp(v, 240, 0.9) for k, v in {
    "lite": "ffffff e6e6e0 b0b0a8 3a3a44", "mid": "d8d8d0 a8a8a0 70706c 2c2c36", "low": "a8a8a0 6c6c68 46464a 24242c", "deep": "70706c 48484c 303038 1a1a22"}.items()})
INKY = (26, 24, 32)


def pic():
    return Pic(64, 64)


def stamp(d, rows, x, y, tones="kdmlw"):
    """Мелочь точками: k контур, d тёмный, m средний, l светлый, w блик."""
    c = {"k": INKY, "d": (76, 76, 80), "m": (128, 128, 124), "l": (184, 184, 176), "w": (240, 240, 236)}
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != "." and ch != " " and 0 <= y + j < 64 and 0 <= x + i < 64:
                d.a[y + j, x + i] = (*c[ch], 255)
    return d


# ---------- пруд: рваный берег с камнями, на дне нож
def pond(k=0, knife=True, bulge=0):
    d = pic()
    rim = [(6, 44), (9, 40), (15, 38), (22, 36), (32, 37), (41, 35), (50, 38), (57, 41), (59, 45), (55, 50), (46, 53), (36, 52), (26, 54), (15, 52), (8, 49)]
    d.part("mid", ("p", rim), lit=1, dark=2)
    inner = [(10, 45), (13, 42), (22, 40), (32, 41), (41, 39), (50, 41), (54, 45), (50, 49), (40, 50), (27, 51), (15, 49)]
    m = d.mask([("p", inner)])
    d.a[m] = (*R["deep"][1], 255)
    d.a[m & ~np.roll(m, 2, 0)] = (*R["deep"][3], 255)
    for x, y in ((8, 43), (24, 37), (45, 37), (56, 46), (33, 52), (17, 51)):                           # камни по берегу
        d.part("lite" if x % 2 else "mid", ("e", (x - 2, y - 2, x + 3, y + 1)))
    if knife:
        stamp(d, ["........kk", "......kkwk", "....kkwlk.", "kkkkwwlk..", "kmdkllk...", ".kkkkk...."], 25, 42)
    else:
        for x, y in ((27, 45), (34, 46)):
            d.dots("low", (x, y), (x + 1, y), (x + 2, y + 1))
    s = k * 3
    for x, y in ((15 + s, 44), (43 - s, 46), (36 + s, 42)):
        d.dots("low", *[(x + i, y) for i in range(4)], tone=0)
    if bulge:
        h = bulge * 4
        d.part("mid", ("p", [(20, 49), (22, 46 - h // 2), (27, 44 - h), (35, 43 - h), (41, 46 - h // 2), (44, 49)]), lit=2, dark=2)
        d.dots("lite", (27, 46 - h), (28, 45 - h), (29, 45 - h), tone=0)
    return d


# ---------- четверо щенков кучей под боком
PUP = ["..k.k..........", ".kmkmk....kkk..", ".kmmmmkkkkmmmk.", "kmkmmmmmmmmmmmk", "klkkmmmmmmmmmmk", "kllllmmmmmmmdmk", ".kkkkllkdddddkk", "....kkkkkkkkkk."]
AWAKE = ["..k.k..........", ".kmkmk.........", ".kmmmk.........", "kmwkmmk...kkk..", "klkmmmmkkkmmmk.", "kllllmmmmmmmmmk", ".kkkklmmmmmmdmk", "...kllkkdddddkk", "...kkkkkkkkkkk."]


def pups(k):
    """Спят рядком, каждый носом на соседе; k поднимает голову одному."""
    d = pic()
    for i, (x, y) in enumerate(((33, 35), (17, 37), (27, 39))):
        up = k == 1 and i == 2 or k == 2 and i == 1
        stamp(d, AWAKE if up else PUP, x, y - up)
    return d


def acorns():
    d = pic()
    for x, y in ((20, 45), (26, 47), (32, 44), (37, 46), (43, 45), (29, 42), (40, 42)):
        stamp(d, [".kk.", "kddk", "klwk", ".kk."], x, y - 3)
    return d


# ---------- сеть с ладонь между двумя ветками
def web(k):
    """0 целая, 1-2 ветер, 3 порвана, 4-5 чинят."""
    d = pic()
    d.part("low", ("p", [(6, 58), (9, 40), (7, 24), (12, 8), (15, 9), (12, 25), (14, 41), (13, 58)]), ("l", [(10, 30), (3, 22)], 2), ("l", [(12, 14), (26, 6), (34, 7)], 2), ("l", [(24, 6), (28, 2)], 1), lit=2)
    d.part("low", ("p", [(50, 58), (52, 42), (49, 26), (53, 10), (56, 11), (54, 27), (57, 43), (57, 58)]), ("l", [(52, 20), (60, 14)], 2), ("l", [(52, 38), (45, 45)], 2), lit=2)
    for x, y in ((3, 20), (29, 1), (61, 12), (36, 7)):
        d.part("mid", ("p", [(x - 3, y), (x, y - 3), (x + 2, y), (x, y + 2)]))
    sway = {1: 2, 2: 4, 3: 3}.get(k, 0)
    c = (31 + sway, 27)
    ends = [(13, 14), (24, 8), (38, 9), (51, 16), (50, 28), (47, 42), (31, 46), (15, 42), (12, 28)]
    torn = k == 3 or k == 4
    pts = []
    for i, e in enumerate(ends):
        if torn and i in (4, 5):
            pts.append(None)
            continue
        pts.append(e)
        d.a[d.mask([("l", [c, (e[0] + (sway // 2 if 0 < i < 8 else 0), e[1])], 1)])] = (*R["lite"][1], 255)
    for f in (0.3, 0.55, 0.8):
        for i in range(len(ends)):
            a, b = pts[i], pts[(i + 1) % len(ends)]
            if a and b and not (k == 5 and i in (4,) and f > 0.6):
                q = [(c[0] + (p[0] - c[0]) * f, c[1] + (p[1] - c[1]) * f) for p in (a, b)]
                mid = ((q[0][0] + q[1][0]) / 2 * 0.94 + c[0] * 0.06, (q[0][1] + q[1][1]) / 2 * 0.94 + c[1] * 0.06 + 1)
                d.a[d.mask([("l", [q[0], mid, q[1]], 1)])] = (*R["mid"][1], 255)
                if (i + int(f * 10)) % 2 == 0:                                                        # роса
                    x, y = round(q[0][0]), round(q[0][1])
                    d.dots("lite", (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1), tone=0)
    if torn:                                                                                          # оборванный край висит
        d.a[d.mask([("l", [c, (c[0] + 5, 36), (c[0] + 4, 44)], 1), ("l", [(50, 28), (48, 35)], 1)])] = (*R["lite"][1], 255)
    stamp(d, ["l.l", "kdk", ".k."], 22 + sway, 32)                                                   # мошка
    return d


def mite(k):
    d = pic()
    return stamp(d, [["k.k.k", ".kkk.", "kkwkk", ".kkk.", "k.k.k"], [".k.k.", "kkkkk", ".kwk.", "kkkkk", ".k.k."]][k], 30, 44)


# ---------- яблоня, бронза и рой
def apple(k):
    """k 1: бронза висит."""
    d = pic()
    d.part("low", ("p", [(36, 47), (40, 45), (41, 34), (37, 26), (42, 22), (46, 28), (47, 36), (48, 45), (53, 47)]), ("l", [(42, 28), (30, 22), (14, 23)], 3), ("l", [(45, 26), (56, 20)], 2), lit=2)
    d.part("mid", ("p", [(7, 17), (10, 10), (16, 8), (20, 3), (30, 1), (35, 3), (42, 0), (51, 3), (54, 9), (60, 13), (60, 20), (55, 25), (49, 23), (44, 25), (38, 21), (31, 23), (25, 19), (19, 22), (12, 21)]), lit=2, dark=3)
    for x, y, w in ((14, 16, 9), (26, 10, 10), (40, 9, 9), (47, 18, 9), (33, 18, 7)):                   # тень между купами листвы
        d.dots("low", *[(x + i, y + (abs(i * 2 - w) // 4 == 0) + (i % 3 == 0)) for i in range(w)], over=True)
        d.dots("lite", *[(x + i, y - 4 + (i % 2)) for i in range(1, w - 3)], over=True)
    for x, y in ((13, 14), (25, 6), (33, 13), (41, 5), (46, 12), (54, 14), (20, 17), (50, 22)):       # листья пучками
        d.dots("low", (x, y), (x + 1, y + 1), (x + 2, y), (x + 4, y + 2), (x + 5, y + 1), over=True)
        d.dots("lite", (x - 1, y - 1), (x, y - 2), over=True)
    for x, y in ((28, 13), (46, 7), (55, 21), (38, 20)):
        d.part("lite", ("e", (x - 1, y - 1, x + 2, y + 2)))
    if k:
        d.dots("lite", *[(18, i) for i in range(24, 28)], tone=1)
        d.part("lite", ("p", [(15, 28), (20, 27), (22, 31), (24, 35), (13, 35)]))
        d.dots("low", (17, 31), (18, 33), (20, 34))
    return d


def swarm(k):
    """Рой гроздью: пчёлы видны по краю и рябят."""
    d, rng = pic(), np.random.default_rng(5 + k % 2)
    r = (0, 4, 7, 9, 9)[k]
    if r:
        d.part("mid", ("p", [(18 - r * 0.7, 26), (18 + r * 0.7, 26), (18 + r, 32), (18 + r * 0.8, 28 + r * 1.4), (18, 30 + r * 1.9), (18 - r * 0.8, 28 + r * 1.4), (18 - r, 32)]), lit=2, dark=2)
        body = (d.a[..., 3] > 0).nonzero()
        for i in rng.permutation(len(body[0]))[:r * 9]:
            y, x = body[0][i], body[1][i]
            d.dots(("deep", "lite")[i % 2], (x, y), (x + 1, y), tone=1, over=True)
    for i in range(6 + r):
        a, q = rng.random() * math.tau, r + 4 + rng.random() * 9
        x, y = round(18 + math.cos(a) * q), round(32 + math.sin(a) * q)
        d.dots(INKY, (x, y), (x + 1, y))
        d.dots("lite", (x, y - 1), tone=0)
    return d


# ---------- медвежонок спит клубком, на носу снег
CUB = [
    "..............kkkkkkk.......", "............kkmllllmmkk.....", "...........kmlllmmmmmmmkk...", "....kk.kk.kmllmmmmmmmmmmmk..", "...kmmkmmkmlmmmmmmmmmmmmmmk.", "...kmmmmmmmmmmmmmmmmmmmmmmdk", "..kmmmmmmmkmmmmmmmmmmmmmmddk",
    ".wwmmmmmmmmkmmmmmmmmmmkkmddk", "wwwlmkkkmmmkmmmmmmmmmkmmkddk", "kwkllmmmmmmkmmmkkkmmkmmmmkdk", "kkkllllmmmkddmkmmmkmkmmmmkdk", ".klllllkkkdddkmmmmmkkmmmmkk.", "..kkkkkkkddddkmmmmmkdkmmkk..", ".........kkkkkkkkkkkkkkkk..."]


def cub(k):
    """Спит клубком, морда на лапе, на носу снег."""
    d = stamp(pic(), CUB, 18, 34)
    if k:                                                              # вдох: спина выше
        d.a[33:40, 30:45] = d.a[34:41, 30:45].copy()
    return d


def drift():
    """Сугроб перед берлогой."""
    d = pic()
    d.part("lite", ("p", [(2, 50), (5, 46), (12, 44), (18, 46), (27, 45), (36, 47), (44, 45), (52, 46), (59, 48), (62, 51), (50, 53), (30, 52), (14, 53)]), lit=1, dark=1)
    return d


# ---------- потолок пещеры и мыши
def ledge():
    d = pic()
    d.part("low", ("p", [(0, 2), (63, 2), (63, 9), (57, 11), (54, 19), (51, 11), (42, 9), (36, 12), (33, 10), (24, 9), (20, 11), (17, 21), (14, 12), (7, 9), (4, 13), (0, 10)]), lit=1, dark=2)
    for x, y in ((8, 5), (20, 6), (31, 4), (43, 6), (55, 5)):
        d.dots("deep", (x, y), (x + 1, y), (x + 2, y + 1), (x + 3, y + 1))
        d.dots("mid", (x, y - 1), (x + 1, y - 1))
    return d


def hang(k):
    """Висит вниз головой, крылья сложены плащом. 0 молчит, 1 кричит, 2 вздрогнула."""
    d = pic()
    s = int(k == 2)
    d.dots(INKY, (30, 20), (34, 20), (30, 21), (34, 21))
    d.part("mid", ("p", [(29, 22), (35, 22), (37 + s * 2, 28), (36 + s * 3, 36), (32, 38), (28 - s * 3, 36), (27 - s * 2, 28)]), lit=1, dark=2)
    d.dots("deep", *[(32, y) for y in range(24, 35)], (29, 30), (29, 31), (35, 30), (35, 31), (30, 34), (34, 34))
    d.part("lite", ("e", (28, 34, 36, 41)))
    d.part("mid", ("p", [(28, 39), (27, 45), (31, 41)]), ("p", [(36, 39), (37, 45), (33, 41)]))
    d.dots(INKY, (30, 37), (34, 37), (30, 38), (34, 38), *([(32, 35), (31, 36), (32, 36), (33, 36)] if k else [(32, 36)]))
    return d


def cry():
    """Крик: два рваных уголка расходятся."""
    return stamp(pic(), ["l......w", ".l....w.", "l......w", "........", "m......l", ".m....l.", ".m....l.", "m......l"], 28, 36)


HIDE = [
    "...k..k...............", "..kmkkmk...kkk........", "..kmmmmk.kkmllkk......", "..klkmmkkmllmmmmkk....", "..kllmkmllmmdmmmmmk...", "...kkkmlmmmdmmmdmmmk..", "....kmlmmmdmmmdmmmmmk.", "....kmmmmdmmmdmmmdmmmk", "...kmmmmdmmmmdmmmdmmdk", "...kmmkmdmkmmdmkmdmkdk", "...kmk.kmk.kmk.kdk.kk.", "....k...kwk.kwk.k.....", "........kkk.kkk......."]


def huddle(k):
    """Сидит на полу и прячет голову под крыло: видны уши и один глаз."""
    return stamp(pic(), HIDE if k == 0 else HIDE[:3] + ["..kkkmkkmllmmmmkk...."] + HIDE[4:], 21, 34 + 0)


# ---------- гнездо, птенец, рыба
def nest(k):
    """0 сидит злой, 1 тянется с раскрытым клювом, 2 глотает, 3 смотрит на лапу."""
    d = pic()
    d.part("deep", ("p", [(12, 38), (52, 38), (54, 43), (48, 50), (16, 50), (10, 43)]), lit=1, dark=2)
    up, out = (0, 3, -1, 1)[k], (0, 4, 0, 1)[k]
    d.part("mid", ("p", [(24, 44), (22, 36), (25, 28 - up), (32, 25 - up), (39, 28 - up), (43, 36), (41, 44)]), lit=2, dark=2)
    for x, y in ((24, 35 - up), (27, 30 - up), (40, 31 - up), (43, 37), (36, 26 - up)):              # пух торчит
        d.dots(INKY, (x - 1, y - 2), (x + 1, y - 3), (x - 2, y))
        d.dots("mid", (x - 1, y - 1), (x + 1, y - 2), (x, y - 1), tone=0)
    d.dots("deep", (30, 34), (31, 35), (33, 32), (34, 33), (31, 39), (32, 40), (36, 30), (35, 41), over=True, tone=0)
    d.part("mid", ("p", [(37, 33), (43, 33), (47, 37), (44, 38), (45, 41), (38, 41)]))
    d.part("lite", ("e", (22 - out, 16 - up, 34 - out, 28 - up)))
    for x, y in ((25, 15), (29, 14), (33, 17)):                                                      # пух дыбом
        d.dots(INKY, (x - out, y - up - 1), (x - out - 1, y - up), (x - out + 1, y - up))
        d.dots("lite", (x - out, y - up))
    bx, by = 22 - out, 22 - up
    if k == 1:
        d.part("low", ("p", [(bx, by - 2), (bx - 7, by - 4), (bx, by + 1)]), ("p", [(bx, by + 2), (bx - 6, by + 5), (bx + 1, by + 4)]))
    else:
        d.part("low", ("p", [(bx, by - 2), (bx - 6, by + 2), (bx - 5, by + 4), (bx + 1, by + 3)]))
    d.dots(INKY, *[(bx + 2 + i, by - 4 + i // 2) for i in range(5)], (bx + 4, by - 1), (bx + 5, by - 1), (bx + 4, by), (bx + 5, by))      # бровь домиком вниз: злой
    d.part("lite", ("l", [(28, 44), (27, 50)], 2), ("l", [(24, 51), (31, 51)], 1))                   # лапа поверх гнезда
    for a, b in (((9, 44), (4, 40)), ((53, 41), (60, 37)), ((50, 47), (58, 49)), ((14, 49), (7, 51)), ((45, 38), (52, 33))):
        d.part("low", ("l", [a, b], 1))
    for i, (x, y) in enumerate(((12, 41), (20, 43), (34, 42), (42, 44), (49, 41), (15, 47), (38, 47), (46, 48))):
        a = (-1) ** i
        d.dots(INKY, *[(x + j, y + 1 + a * (j // 3)) for j in range(8)], over=True)
        d.dots("low", *[(x + j, y + a * (j // 3)) for j in range(7)], over=True)
    return d


def string(k):
    """Верёвочка вокруг лапы: 0 обводит, 1 узелок."""
    d = pic()
    d.a[d.mask([("l", [(25, 48), (30, 48)], 1), ("l", [(25, 48), (20, 52 - k * 2), (14, 47)], 1)])] = (*R["lite"][0], 255)
    if k:
        d.part("lite", ("r", (23, 47, 25, 49)))
        d.dots("lite", (22, 45), (26, 45), (21, 44), (27, 44), tone=0)
    return d


# ---------- краб и колокольная бронза
def shard(k=0):
    """0 падает, 1 лежит, 2 из-под неё глаза."""
    d = pic()
    d.part("mid", ("p", [(17, 46), (19, 36), (24, 28), (32, 25), (39, 27), (43, 31), (41, 35), (46, 38), (48, 46)]), lit=2, dark=3)
    d.dots("low", *[(x, 41 - (x % 9 == 0)) for x in range(20, 46)], over=True)
    d.dots("lite", *[(x, 42) for x in range(20, 46) if x % 5], over=True)
    d.dots("deep", (32, 26), (33, 29), (31, 32), (33, 35), (32, 38), over=True)
    if k == 2:
        d.part("deep", ("p", [(21, 47), (23, 42), (30, 41), (36, 43), (37, 47)]), lit=0)
        for x in (25, 31):
            d.dots("lite", *[(x, y) for y in range(39, 45)], tone=1)
            d.part("lite", ("r", (x - 1, 37, x + 1, 39)), tone=0)
            d.dots(INKY, (x, 38), (x - 1, 38))
        d.part("lite", ("p", [(17, 47), (15, 43), (18, 41), (20, 43), (19, 45), (22, 47)]))
    return d


def crab(k):
    """0-1 бежит боком, 2 трогает клешнёй."""
    d = pic()
    for s in (-1, 1):
        for i in range(3):
            d.part("lite", ("l", [(32 + s * 4, 43), (32 + s * (7 + i * 2 - (k + i) % 2), 42 + i), (32 + s * (8 + i * 2 - (k + i) % 2), 46)], 1), line=False, tone=2)
    d.part("lite", ("p", [(26, 43), (28, 39), (36, 39), (38, 43), (35, 46), (29, 46)]))
    for x in (30, 34):
        d.dots(INKY, (x, 38), (x, 37), (x, 36), (x - 1, 36), (x + 1, 36), (x, 35))
        d.dots("lite", (x, 36), tone=0)
    d.part("lite", ("e", (21 - (k == 2) * 4, 38 - (k == 2) * 3, 26 - (k == 2) * 4, 42 - (k == 2) * 3)), ("l", [(27, 42), (24 - (k == 2) * 3, 40 - (k == 2) * 2)], 1))
    d.dots(INKY, (21 - (k == 2) * 4, 39 - (k == 2) * 3), (22 - (k == 2) * 4, 40 - (k == 2) * 3))
    d.part("lite", ("e", (38, 38, 43, 42)))
    d.dots(INKY, (43, 39), (42, 40))
    return d


def splash(k):
    return stamp(pic(), [["...w...", ".w.l.w.", "l..l..l"], ["w..l..w", "........", "l.....l"], ["l.......l", ".........", "........."]][k], 28, 40)


# ---------- будка
def kennel():
    d = pic()
    d.part("low", ("r", (16, 28, 46, 46)), lit=1, dark=2)
    for x in (22, 28, 34, 40):
        d.dots("deep", *[(x, y) for y in range(29, 46)], over=True)
    d.part("mid", ("p", [(10, 30), (31, 14), (52, 30), (49, 33), (31, 20), (13, 33)]), lit=1, dark=1)
    d.part("low", ("p", [(18, 29), (31, 21), (44, 29)]), line=False, tone=1)
    d.a[d.mask([("p", [(23, 46), (23, 37), (26, 33), (31, 31), (36, 33), (39, 37), (39, 46)])])] = (*INKY, 255)
    d.dots("mid", *[(22, y) for y in range(37, 46)], *[(40, y) for y in range(37, 46)], (24, 34), (25, 33), (37, 33), (38, 34))
    d.dots("lite", (28, 25), (29, 25), (31, 25), (33, 25), (34, 25), (30, 26))                       # косточка над лазом
    return d


# ---------- список литейщиков
def board(k):
    """k - какая строка горит, -1 никакая."""
    d = pic()
    d.part("low", ("r", (14, 10, 17, 47)), ("r", (47, 10, 50, 47)))
    d.part("low", ("p", [(10, 9), (32, 3), (54, 9), (54, 12), (10, 12)]), lit=1)
    d.part("lite", ("r", (18, 13, 46, 38)), lit=1, dark=1, tone=1)
    for i in range(6):
        y = 15 + i * 4
        x = 20
        for w in ((4, 6, 3), (6, 4), (3, 5, 4), (5, 7), (4, 3, 5), (6, 5))[i]:
            d.dots(INKY if i == k else R["low"][1], *[(x + j, y + (j * 7 + i) % 2) for j in range(w)], *([(x + j, y + 1) for j in range(w)] if i == k else []))
            x += w + 2
        if i == k:
            m = d.mask([("r", (18, y - 1, 46, y + 2))])
            old = d.a.copy()
            d.a[m] = (255, 255, 255, 255)
            ink = m & (old[..., 0] < 40)
            d.a[ink] = old[ink]
    return d


# ---------- медальон крупно: раскрыт, внутри чужая женщина
def locket(k):
    d = pic()
    if k == 0:
        d.part("mid", ("p", [(28, 28), (32, 25), (36, 28), (37, 33), (32, 39), (27, 33)]), lit=2)
        d.dots("lite", (30, 29), (31, 28), tone=0)
        d.dots("lite", (32, 23), (32, 24), (31, 22), (33, 22), tone=1)
        return d
    d.part("mid", ("p", [(8, 20), (13, 15), (21, 15), (26, 20), (27, 31), (22, 38), (17, 41), (12, 38), (7, 31)]), lit=1, dark=2)
    d.part("deep", ("p", [(12, 21), (15, 18), (20, 18), (23, 21), (23, 30), (20, 35), (17, 37), (14, 35), (11, 30)]), line=True, tone=1)
    d.dots("mid", (15, 24), (16, 26), (18, 28), (19, 30), (14, 28), tone=2)
    d.part("mid", ("p", [(34, 20), (39, 15), (49, 15), (54, 20), (55, 31), (50, 38), (44, 41), (38, 38), (33, 31)]), lit=1, dark=2)
    d.a[d.mask([("p", [(37, 21), (40, 18), (48, 18), (51, 21), (52, 30), (48, 36), (44, 38), (40, 36), (36, 30)])])] = (*R["deep"][1], 255)
    d.part("low", ("p", [(39, 32), (38, 25), (40, 20), (44, 18), (48, 20), (50, 25), (49, 32), (47, 34), (41, 34)]), lit=1)            # волосы
    d.part("lite", ("p", [(41, 23), (44, 21), (47, 23), (47, 28), (45, 31), (43, 31), (41, 28)]), line=False, tone=1)
    d.dots(INKY, (42, 25), (46, 25), (44, 29), (43, 29), (45, 29))
    d.dots("low", (44, 27), (43, 21), (42, 22))
    d.part("lite", ("p", [(39, 36), (42, 33), (46, 33), (49, 36), (44, 38)]), line=False, tone=2)
    d.part("low", ("r", (28, 22, 32, 24)), ("r", (28, 30, 32, 32)))
    d.dots("lite", *[(31, y) for y in range(4, 14, 2)], *[(32, y) for y in range(5, 15, 2)], tone=1)
    return d


def sack(k):
    d = pic()
    d.part("low", ("p", [(20, 47), (18, 40), (22, 33), (28, 30), (36, 30), (42, 34), (45, 41), (43, 47)]), lit=2, dark=2)
    d.part("mid", ("p", [(26, 30), (24, 26), (29, 28), (33, 25), (37, 28), (40, 26), (38, 31)]))
    d.dots("deep", (24, 38), (25, 41), (39, 39), (38, 42), (31, 36), (31, 40))
    if k:
        d.dots("lite", (31, 27), (32, 26), (33, 27), (35, 28), tone=0)
    return d


def ash():
    d = pic()
    d.part("low", ("p", [(12, 47), (16, 42), (23, 40), (29, 37), (36, 40), (44, 41), (50, 45), (52, 47)]), lit=1, dark=2)
    d.part("deep", ("p", [(18, 41), (30, 33), (32, 35), (21, 43)]), ("p", [(36, 40), (46, 35), (47, 37), (38, 42)]))
    d.dots("mid", (22, 44), (28, 42), (34, 44), (41, 44), (46, 45), (26, 45))
    return d

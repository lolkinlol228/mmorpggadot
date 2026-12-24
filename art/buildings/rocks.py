"""Рудные жилы и валуны той же рукой, что дома (homes.py): камень с гранями, в расколе видна руда.
python art/buildings/rocks.py [имя…]. Размер и точка опоры прежние."""
import math
import sys

from homes import OUT, STONE, Pic, hx, rnd, shade
from things import LEAF

RUST, COAL = hx("e0a070", "bb7550", "8a4a34", "57312b"), hx("8a90a0", "3d404c", "262830", "17181d")
SILVER, COBALT = hx("f2f6fa", "b9c8d8", "7f90a8", "4c5870"), hx("bfe0ff", "5f9ae0", "3a62b0", "243c74")
STEEL, SPARK = hx("a9b8d4", "6a7a9c", "46546f", "2c3650"), hx("fff0b0", "e0ac4c")
BOG, BLOOD = hx("a08a68", "7d6850", "5f4d3e", "463a32", "2b2a24"), hx("f0a060", "c8502e", "8a3428", "57231f")


def crag(p, x, foot, w, h, seed=0, tone=0, c=STONE):
    """Глыба: верх на свету, левая грань, лицо и тёмный бок. Углы чуть сбиты, поэтому двух одинаковых нет."""
    k = iter(range(99)); j = lambda: (rnd(seed, next(k)) - .5) * .12
    at = lambda u, v: (round(x + (u + j()) * (w - 1)), round(foot - (v + j() * (v > 0)) * (h - 1)))
    lb, lm, lt, top, rt, rm, rb = at(.05, 0), at(0, .42), at(.2, .82), at(.52, 1), at(.8, .86), at(1, .45), at(.95, 0)
    a, b, l, r = at(.33, .6), at(.7, .56), at(.3, 0), at(.74, 0); t = lambda i: c[min(4, i + tone)]
    for pts, i in (((lb, lm, lt, a, l), 1), ((a, b, r, l), 2), ((rt, rm, rb, r, b), 3), ((lt, top, rt, b, a), 0)): p.d.polygon(pts, fill=t(i), outline=t(i))
    p.d.line((a, b), fill=t(1)); p.d.line((a, l), fill=t(3)); p.d.line((b, r), fill=t(4)); p.d.line((lt, top), fill=c[0])
    p.d.line((lb, l, r, rb), fill=t(4))                                     # к земле камень темнеет
    return a, b


def nugget(p, x, y, w, h, c):
    """Кусок руды в породе: гранёный, под ним тень."""
    p.d.polygon(((x - 1, y + h // 2), (x + w // 3, y - 1), (x + w, y + 1), (x + w + 1, y + h), (x + w // 3, y + h + 1)), fill=STONE[4])
    p.d.polygon(((x, y + h // 2), (x + w // 3, y), (x + w - 1, y + 1), (x + w - 1, y + h - 1), (x + w // 3, y + h - 1)), fill=c[1])
    p.d.polygon(((x + w // 2, y + h // 2), (x + w - 1, y + 1), (x + w - 1, y + h - 1), (x + w // 3 + 1, y + h - 1)), fill=c[2]); p.d.line((x + 1, y + h // 2 - 1, x + w // 3, y), fill=c[0]); p.box(x + w // 3, y, max(1, w // 3), 1, c[0])


def spike(p, x, foot, w, h, c, lean=0):
    """Гранёный кристалл: светлая и тёмная стороны сходятся к острию."""
    for i in range(h):
        up = max(0, i - (h - w)); ww = w - up; q = x + round(lean * min(i, h - w) / h) + (up // 2 if lean < 0 else (up + 1) // 2)
        p.box(q, foot - i, ww, 1, c[1]); p.box(q, foot - i, max(1, ww // 3), 1, c[0]); p.box(q + ww - ww // 3, foot - i, ww // 3, 1, c[2])
    p.box(x, foot, w, 1, c[3])


def moss(p, *spots):
    for x, y, w in spots: p.box(x, y, w, 2, LEAF[2]); p.box(x, y - 1, w - 1, 1, LEAF[1]); p.box(x + 1, y - 1, 2, 1, LEAF[0])


DARK = hx("1d1c24", "121118")


def cave_mouth():
    """Вход в Пещеру эха: тёмный свод в скале, над ним корни, сбоку медная труба, по которой мастера слушали тон."""
    p = Pic(120, 88)
    for x, y, w, h, s in ((20, 50, 44, 46, 3), (54, 48, 46, 44, 8), (4, 76, 38, 48, 5), (78, 76, 38, 46, 9), (0, 78, 24, 28, 2), (96, 78, 23, 26, 6)): crag(p, x, y, w, h, s, 0)
    for i in range(54):                                                      # свод: книзу шире, внутрь темнее
        w = round(20 * min(1, ((i + 3) / 22) ** .5)); y = 24 + i
        p.box(59 - w - 2, y, w * 2 + 5, 1, STONE[4]); p.box(59 - w, y, w * 2 + 1, 1, DARK[0]); p.box(59 - max(0, w - 5), y + 1, max(1, w * 2 - 9), 1, DARK[1])
    for x, h in ((48, 9), (55, 6), (66, 11), (71, 7)): p.box(x, 25 + abs(59 - x) // 3, 1, h, LEAF[2]); p.box(x, 25 + abs(59 - x) // 3 + h, 2, 1, LEAF[1])
    for x, w in ((40, 11), (64, 9)): p.box(x, 78, w, 3, STONE[2]); p.box(x, 78, w, 1, STONE[1]); p.box(x, 81, w, 1, STONE[4])   # стёртый порог
    p.box(90, 40, 5, 38, RUST[2]); p.box(90, 40, 2, 38, RUST[0]); p.box(94, 40, 1, 38, RUST[3]); p.box(88, 37, 9, 4, RUST[1]); p.box(88, 37, 9, 1, RUST[0]); p.box(89, 58, 7, 2, RUST[3])
    moss(p, (38, 10, 9), (36, 12, 6), (76, 9, 8), (79, 11, 9), (22, 31, 6), (101, 37, 5), (10, 54, 5))
    return p, ((0, 120),)


def outcrop(c=STONE):
    """Выход породы: большая глыба, меньшая прислонилась справа, у подошвы сколы."""
    p = Pic(44, 34); crag(p, 6, 26, 24, 23, 4, 1, c); crag(p, 22, 28, 18, 17, 9, 1, c); crag(p, 2, 30, 14, 11, 2, 0, c); return p


def chips(p, c):
    p.stone(17, 28, 6, 4, 1); p.stone(36, 28, 5, 4, 1); p.box(25, 30, 3, 2, c[1]); p.box(25, 30, 2, 1, c[0]); p.box(32, 30, 2, 2, c[2])


def vein_iron():
    p = outcrop()
    for x, y, w, h in ((11, 8, 7, 5), (17, 13, 8, 6), (12, 17, 5, 4), (27, 18, 7, 6), (34, 22, 4, 4)): nugget(p, x, y, w, h, RUST)
    chips(p, RUST); return p, ((0, 44),)


def vein_coal():
    p = outcrop()
    for x, y, w, h in ((9, 10, 9, 6), (16, 14, 10, 7), (11, 18, 6, 5), (26, 17, 9, 7), (33, 23, 5, 4)): nugget(p, x, y, w, h, COAL); p.box(x + w // 2, y + 2, 2, 1, COAL[0])
    chips(p, COAL); return p, ((0, 44),)


def vein_rich(c=SILVER):
    p = Pic(44, 34); crag(p, 6, 26, 22, 18, 4, 1); spike(p, 15, 21, 6, 19, c, -2); spike(p, 22, 23, 7, 21, c, 3); crag(p, 22, 28, 18, 13, 9, 1); spike(p, 31, 23, 5, 11, c, 4); crag(p, 2, 30, 16, 12, 2); spike(p, 10, 25, 4, 9, c, -2)
    crag(p, 14, 30, 13, 7, 6, 1); chips(p, c); return p, ((0, 44),)


def vein_cobalt(): return vein_rich(COBALT)


def vein_star():
    """Звёздное железо: сталь с синевой, в ней золотые искры."""
    p, bare = vein_rich(STEEL)
    for x, y in ((16, 9), (18, 15), (26, 8), (24, 16), (34, 18), (11, 21)): p.box(x, y, 2, 2, SPARK[1]); p.box(x, y, 1, 1, SPARK[0])
    return p, bare


def vein_bog():
    """Болотное железо: бурая глыба, красные натёки, мох."""
    p = outcrop(BOG)
    for x, y, w, h in ((11, 8, 7, 5), (17, 13, 8, 6), (12, 17, 5, 4), (27, 18, 7, 6), (34, 22, 4, 4)): nugget(p, x, y, w, h, BLOOD)
    chips(p, BLOOD); moss(p, (18, 4, 6), (29, 14, 6), (4, 21, 5)); return p, ((0, 44),)


def vein_done():
    p = Pic(32, 18)
    for x, y, w, h, t in ((9, 5, 9, 6, 2), (4, 8, 8, 6, 1), (18, 7, 9, 7, 1), (12, 9, 8, 6, 0), (25, 11, 4, 3, 1)): p.stone(x, y, w, h, t)
    return p, ((0, 32),)


def rock():
    p = Pic(28, 22); crag(p, 4, 17, 16, 13, 3); crag(p, 16, 18, 9, 7, 8, 1); moss(p, (7, 16, 5), (18, 17, 4)); return p, ()


def boulder():
    """Этот валун катают, поэтому он почти круглый, со сбитыми углами."""
    p = Pic(28, 26); c = STONE
    for y in range(2, 24):
        for x in range(2, 26):
            u, v = (x - 13.5) / 11.8, (y - 12.8) / 10.8
            a = math.atan2(v, u); f = a / math.pi * 4.5 + .3; e = f % 1; k = rnd(int(f + 9), 7) * (1 - e) + rnd(int(f + 9) % 9 + 1, 7) * e
            if u * u + v * v > (.86 + .14 * k) ** 2: continue
            lit = -u * .6 - v * .85 + (rnd(int((x + y * .4) // 5), int((y - x * .3) // 5), 5) - .5) * .5; p.box(x, y, 1, 1, c[0 if lit > .62 else 1 if lit > .1 else 2 if lit > -.45 else 3])
    for pts in (((8, 5), (11, 9), (10, 13)), ((17, 12), (20, 15), (19, 19))): p.d.line(pts, fill=c[3]); p.d.line([(a - 1, b) for a, b in pts], fill=c[1])
    moss(p, (11, 4, 4)); return p, ((0, 28),)


ALL = {f.__name__: f for f in (vein_iron, vein_coal, vein_rich, vein_cobalt, vein_star, vein_bog, vein_done, rock, boulder, cave_mouth)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        p, bare = ALL[name](); im = p.finish(bare).im; im.save(OUT / f"{name}.png", optimize=True)
        if name != "boulder": shade(im).save(OUT / f"{name}_shadow.png", optimize=True)       # валун катится, тени у него нет

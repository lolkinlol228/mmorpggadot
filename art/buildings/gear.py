"""Снасти дальних земель той же рукой, что дома (homes.py): водолазы, баржа, шлюз, флюгеры, весы, рососборник, тигель.
python art/buildings/gear.py [имя…]. Размер кадра и подошва прежние."""
import math
import sys

from far import BLUE, CLOTH, RED, RUST, limb, lump
from far import GLASS as TEAL
from homes import INK, STONE, WOOD, Pic, rnd
from lands import GOLD, LIT, WEED, save
from things import block
from works import COPPER, cast

ALLBARE = ((0, 999),)
BRASS = GOLD + WOOD[2:3]


def tub(p, cx, top, bot, a, b, c, bow=4, seam=0):
    """Круглое тело стоймя: радиус от a к b, нижний край выгнут к зрителю, свет слева."""
    for y in range(top, bot + 1):
        w = a + (b - a) * (y - top) / max(1, bot - top)
        for X in range(round(-w), round(w) + 1):
            u = X / (w + .5); d = round(math.sqrt(1 - u * u) * bow) - bow; t = 1 if u < -.72 else 0 if u < -.3 else 1 if u < .3 else 2 if u < .74 else 3
            p.box(cx + X, y + d, 1, 1, c[min(len(c) - 1, t + (seam > 0 and (y - top) % seam == seam - 1))])


def disc(p, cx, cy, rx, ry, c): p.d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=c)


def chain(p, a, b):
    n = round(math.hypot(b[0] - a[0], b[1] - a[1]) / 3)
    for i in range(n + 1): x, y = round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n); p.box(x, y, 2, 2, STONE[1 if i % 2 else 3])


def plate(p, x, y, rows, red=RED):
    """Фигурка из листа: верхняя кромка светлая, нижняя тёмная. x — прочеканенная линия, r — красная эмаль."""
    on = lambda i, j: 0 <= j < len(rows) and 0 <= i < len(rows[j]) and rows[j][i] != "."
    for j, row in enumerate(rows):
        for i, k in enumerate(row):
            if k != ".": p.box(x + i, y + j, 1, 1, red[0 if not on(i, j - 1) else 1] if k == "r" else GOLD[2 if k == "x" or not on(i, j + 1) else 0 if not on(i, j - 1) else 1])


def hang(p, x, y, n, k=0):
    for i in range(n): p.box(x + round(math.sin(i / 3 + k)), y + i, 2 if i < n - 3 else 1, 1, WEED[1 if i % 5 else 0])


def air_pump():
    """Насос водолазов: два меха на качалке, шланг уходит к воде, на стойке сохнет шлем."""
    p = Pic(116, 56)
    for i in range(8): p.box(27 + i // 2, 42 - i, 54, 1, WOOD[1 if i % 4 else 3])
    p.beam(25, 43, 57, 4); p.box(25, 47, 57, 1, WOOD[4]); [p.box(q, 44, 1, 3, WOOD[3]) for q in range(36, 82, 12)]
    limb(p, [(48, 40), (55, 24), (55, 10)], 4, 4); limb(p, [(62, 40), (56, 24), (55, 10)], 4, 4)
    for cx, top, n in ((38, 20, 4), (73, 27, 3)):
        p.box(cx, 9 if cx < 50 else 13, 2, top - 6, STONE[1]); p.box(cx + 1, 9 if cx < 50 else 13, 1, top - 6, STONE[3])
        for i in range(n): lump(p, cx, top + 3 + i * 5, 9.5, 3.6, RUST, i, rough=.1); p.box(cx - 7, top + 6 + i * 5, 15, 1, RUST[3])
        tub(p, cx, top - 1, top + 2, 10, 10, WOOD, 3); disc(p, cx, top - 3, 10, 3, WOOD[1]); p.box(cx - 6, top - 5, 9, 1, WOOD[0]); p.box(cx - 2, top - 4, 5, 2, STONE[2]); p.box(cx - 2, top - 4, 4, 1, STONE[0])
    limb(p, [(28, 6), (55, 9), (83, 13)], 5, 5); p.box(53, 6, 5, 5, STONE[2]); p.box(53, 6, 4, 1, STONE[0]); p.box(55, 8, 1, 1, INK)
    limb(p, [(82, 40), (90, 43), (99, 45), (111, 45)], 4, 4, RUST)
    for x, y in ((88, 40), (95, 42), (102, 43), (109, 43)): p.box(x, y, 1, 4, RUST[3])
    p.box(13, 24, 4, 23, WOOD[1]); p.box(13, 24, 1, 23, WOOD[0]); p.box(16, 24, 1, 23, WOOD[3]); p.beam(9, 45, 12, 3)     # стойка со шлемом
    tub(p, 14, 21, 24, 7, 9, GOLD, 2); lump(p, 14, 13, 8.5, 9.5, BRASS, 3, 22, .1)
    disc(p, 12, 14, 5, 5, GOLD[2]); disc(p, 12, 14, 4, 4, INK); p.box(12, 10, 1, 9, COPPER[1]); p.box(8, 14, 9, 1, COPPER[1]); p.box(10, 12, 1, 1, TEAL[0]); p.box(20, 11, 3, 5, COPPER[1]); p.box(20, 11, 3, 1, COPPER[0])
    return p, ALLBARE


def dive(open_):
    """Водолазный колокол: медный купол на железном ободе, круглое окошко со светом и люк с маховиком."""
    p = Pic(66, 74); cx = 33
    tub(p, cx, 56, 64, 24, 25, STONE[1:], 7); tub(p, cx, 37, 59, 22, 23, COPPER, 7, 12)
    for y in range(12, 38):                                                  # купол из шести медных долей
        h = (37 - y) / 27; w = 23 * math.sqrt(max(0, 1 - h * h))
        for X in range(round(-w), round(w) + 1):
            a = math.asin(max(-1, min(1, X / max(1, w)))) / math.pi + .5; f = a * 6 % 1; d = round(math.sqrt(max(0, 1 - (X / 24) ** 2)) * 7) - 7
            if y + d > 8: p.box(cx + X, y + d, 1, 1, COPPER[min(4, (1, 0, 0, 1, 2, 3)[min(5, int(a * 6))] + (f < .12 or y == 24))])
    tub(p, cx, 36, 39, 24, 24, GOLD, 7)
    for i in range(9): a = (i + .5) / 9 * 2 - 1; p.box(round(cx + a * 22), 41 + round(math.sqrt(1 - a * a) * 7) - 7, 2, 2, GOLD[0]); p.box(round(cx + a * 22) + 1, 42 + round(math.sqrt(1 - a * a) * 7) - 7, 1, 1, GOLD[2])
    p.box(31, 5, 5, 7, STONE[2]); p.box(31, 5, 2, 7, STONE[1]); p.box(27, 2, 13, 4, STONE[2]); p.box(27, 2, 12, 1, STONE[0]); p.box(28, 5, 11, 1, STONE[3])
    disc(p, 20, 48, 6, 6, GOLD[2]); disc(p, 20, 47, 6, 6, GOLD[1]); disc(p, 20, 48, 4, 4, LIT[1]); p.box(18, 45, 3, 2, LIT[0]); p.box(20, 44, 1, 9, GOLD[2])
    p.box(31, 42, 17, 22, GOLD[1]); p.box(31, 42, 17, 1, GOLD[0]); p.box(31, 42, 1, 22, GOLD[0]); p.box(47, 43, 1, 21, GOLD[2]); p.box(33, 44, 13, 19, INK if open_ else COPPER[1])
    if open_:
        p.box(35, 53, 9, 10, LIT[2]); p.box(36, 55, 7, 8, LIT[1]); p.box(38, 57, 3, 5, LIT[0])
        for i in range(9): p.box(48 + i, 45 + i // 3, 1, 19, COPPER[1 if i < 6 else 2]); p.box(48 + i, 45 + i // 3, 1, 1, COPPER[0])
        p.box(51, 53, 3, 3, STONE[1])
    else:
        p.box(33, 44, 13, 1, COPPER[0]); p.box(45, 45, 1, 18, COPPER[3]); p.d.ellipse((35, 48, 43, 56), outline=STONE[3], width=2); p.box(39, 49, 1, 7, STONE[1]); p.box(36, 52, 7, 1, STONE[1]); p.box(38, 51, 3, 3, STONE[0])
    return p, ALLBARE


def sunk_barge():
    """Затонувшая баржа: доски борта разошлись, в трюме ящики и один колокол, мачта сломана."""
    p = Pic(164, 78)
    for x in range(5, 160):
        k = abs(x - 82) / 78; back, rim, low = round(25 + 9 * k ** 4), round(47 - 9 * k ** 3), round(64 - 19 * k ** 5)
        p.box(x, back, 1, rim - back, WOOD[4])
        for y in range(back, min(rim, back + 15)): j = (y - back) % 5; p.box(x, y, 1, 1, WOOD[4 if j == 4 or (x + (y - back) // 5 * 17) % 43 == 0 else 1 if y - back < 2 else 3])       # дальний борт изнутри
        for y in range(rim, low + 1):
            r, j = divmod(y - rim, 5); s = (x + r * 23) % 47; t = 1 + (rnd((x + r * 23) // 47, r, 4) > .5)
            p.box(x, y, 1, 1, WOOD[0 if y - rim < 1 else 4 if j == 4 or s == 0 else t - 1 if j == 0 and s < 30 else min(3, t + (rnd(x // 5, y) > .86))])
    for x in (14, 60, 92, 136): p.box(x, 46 - round(9 * (abs(x - 82) / 78) ** 3), 4, 17 if 30 < x < 130 else 14, WOOD[2]); p.box(x, 46 - round(9 * (abs(x - 82) / 78) ** 3), 1, 16 if 30 < x < 130 else 13, WOOD[1])        # стойки борта
    for pts in ([(34, 47), (40, 38), (46, 24)], [(76, 47), (82, 38), (86, 23)], [(118, 47), (123, 38), (127, 24)]): limb(p, pts, 5, 4)        # шпангоуты
    for x, y, q in ((52, 32, 13), (63, 37, 11), (132, 33, 12)):
        p.box(x, y, q, q, WOOD[1]); p.box(x, y, q, 1, WOOD[0]); p.box(x + q - 1, y, 1, q, WOOD[3]); p.box(x, y + q // 2, q, 1, WOOD[3]); p.box(x + 2, y, 1, q, STONE[3]); p.box(x + q - 4, y, 1, q, STONE[3])
    cast(p, 102, 24, 11); p.box(90, 47, 25, 3, WOOD[1]); p.box(90, 47, 25, 1, WOOD[0])
    limb(p, [(37, 49), (28, 26), (20, 6)], 6, 4); p.box(17, 3, 2, 4, WOOD[0]); p.box(21, 4, 2, 3, WOOD[2])
    for x, y, w, h in ((66, 52, 20, 9),):                                    # пробоина: рваные концы досок
        for j in range(h): a, b = int(rnd(j // 3, 7) * 7), int(rnd(j // 3, 8) * 7); p.box(x + a, y + j, w - a - b, 1, INK)
    for x, n in ((27, 12), (31, 8), (50, 9), (109, 13), (113, 9), (142, 10)): hang(p, x, 47 - round(9 * (abs(x - 82) / 78) ** 3), n, x)
    lump(p, 24, 62, 10, 4, WEED, 2, 65); lump(p, 128, 63, 12, 4, WEED, 5, 65)
    return p, ALLBARE


def lock_gate():
    """Нижний шлюз: две створки сходятся посередине, цепи от них идут к вороту плотины."""
    p = Pic(116, 66); foot = 57
    for s in (0, 1):                                                         # створки: доски, пояса, косая распорка
        for i in range(29):
            x = 29 + i if s == 0 else 86 - i; dy = i // 9; n = i // 7; edge = i % 7 == 6
            p.box(x, 19 + dy, 1, 36 + dy - dy, WOOD[4 if edge else 1 + (rnd(n, s, 3) > .5)]); p.box(x, 19 + dy, 1, 1, WOOD[0])
            for y in (25, 40): p.box(x, y + dy, 1, 4, RUST[2]); p.box(x, y + dy, 1, 1, RUST[0]); p.box(x, y + dy + 3, 1, 1, RUST[3])
            if 2 < i < 27: y = 41 - round(i * .42) + dy; p.box(x, y, 1, 4, WOOD[1]); p.box(x, y, 1, 1, WOOD[0]); p.box(x, y + 3, 1, 1, WOOD[3])
            if i % 7 == 3: p.box(x, 26 + dy, 1, 1, STONE[1]); p.box(x, 41 + dy, 1, 1, STONE[1])
    p.box(57, 21, 2, 36, INK)
    chain(p, (37, 19), (28, 6)); chain(p, (77, 19), (86, 6))
    for x in (4, 86):
        p.rubble(x, 12, 22, foot - 12, x); p.box(x + 22, 9, 4, foot - 11, STONE[4]); p.box(x + 22, 9, 3, foot - 12, STONE[3])
        for i in range(4): p.stone(x - 1 + i % 2 * 13, 18 + i * 10, 11, 7, 1)
        for i in range(6): p.box(x - 1 + i // 2, 7 - i, 24, 1, STONE[0 if i < 5 else 1])
        p.box(x - 1, 8, 24, 5, STONE[1]); p.box(x - 1, 12, 24, 1, STONE[3]); p.box(x + 23, 5, 3, 7, STONE[3]); p.box(x + 9, 9, 1, 3, STONE[3])
        lump(p, x + 4, 7, 5, 2.5, WEED, x); hang(p, x + 2, 9, 11, x); hang(p, x + 18, 12, 7, x)
    for i in range(9): x = 31 + i * 7; lump(p, x, foot, 5, 3 + rnd(i, 4) * 5, WEED, i, foot + 1, .5)
    return p, ALLBARE


def drowned_stall():
    """Рыночный ряд: прилавок стоит, полотно сгнило до лоскутов, на досках забытый товар."""
    p = Pic(74, 60)
    for x in (13, 61): p.post(x, 5, 32, 4)
    p.beam(11, 5, 55, 3)
    for i, (x, w, n) in enumerate(((15, 7, 15), (22, 6, 9), (40, 7, 17), (47, 6, 12), (54, 7, 7))):      # лоскуты полотна
        c = BLUE if i % 2 == 0 else CLOTH
        for a in range(w):
            h = n - int(rnd(a // 2, i, 9) * 5); p.box(x + a - h // 5, 7, 1, 2, c[2]); [p.box(x + a - j // 4, 8 + j, 1, 1, c[1 if a < w - 2 else 2]) for j in range(h)]; p.box(x + a, 8, 1, 1, c[0])
    p.box(6, 33, 58, 5, WOOD[1]); p.box(6, 33, 58, 1, WOOD[0]); p.box(6, 37, 58, 1, WOOD[4]); [p.box(q, 34, 1, 3, WOOD[2]) for q in (19, 33, 50)]
    for i, q in enumerate(range(7, 62, 8)): p.box(q, 38, 8, 10 - (i == 4) * 5, WOOD[2 + i % 2]); p.box(q, 38, 1, 10 - (i == 4) * 5, WOOD[4]); p.box(q + 1, 39, 1, 7 - (i == 4) * 4, WOOD[1])
    p.box(40, 43, 6, 5, INK)
    for x in (5, 60): p.post(x, 14, 34, 5)
    p.beam(3, 13, 64, 3)
    for x, c in ((16, COPPER), (26, BRASS), (38, STONE), (49, COPPER)): lump(p, x, 30, 4, 4.5, c, x, 34, .1); p.box(x - 2, 25, 4, 2, c[1]); p.box(x - 2, 25, 3, 1, c[0])
    for x, n in ((8, 15), (12, 8), (52, 6), (57, 12)): hang(p, x, 15, n, x)
    return p, ALLBARE


def cast_bells():
    """Три литых колокола на брусьях: их не успели вывезти."""
    p = Pic(92, 54)
    for x, y, w in ((4, 38, 40), (56, 39, 34)): p.beam(x, y, w, 4); p.box(x, y + 4, w, 1, WOOD[4]); p.box(x, y, 2, 4, WOOD[0])
    for x in (6, 28, 62, 80): p.stone(x, 42, 8, 6, 1)
    cast(p, 20, 12, 12); cast(p, 76, 19, 9); cast(p, 48, 13, 15)
    for x, y, r in ((9, 40, 6), (35, 45, 7), (63, 43, 6), (85, 42, 5)): lump(p, x, y, r, r * .6, WEED, x, 48, .5)
    for x, y in ((41, 34), (55, 27), (16, 29)): p.box(x, y, 3, 2, CLOTH[1]); p.box(x, y, 2, 1, CLOTH[0])        # ракушки
    return p, ALLBARE


def storm_mast():
    """Мачта с громоотводом: штырь, медный шар, цепь в землю. За неё держатся, когда дует."""
    p = Pic(40, 112)
    p.stone(7, 94, 24, 11, 1); p.stone(10, 87, 18, 9, 0); p.box(24, 97, 4, 2, STONE[3])
    for y in range(23, 90): w = 6 + (y > 45) + (y > 70); x = 18 - w // 2; p.box(x, y, w, 1, WOOD[1]); p.box(x, y, 2, 1, WOOD[0]); p.box(x + w - 2, y, 2, 1, WOOD[3])
    for i in range(7): p.box(17 + i % 2, 27 + i * 9, 1, 4, WOOD[2])
    p.beam(7, 38, 23, 4); limb(p, [(11, 42), (14, 46), (17, 50)], 2, 2); limb(p, [(25, 42), (22, 46), (19, 50)], 2, 2)
    for y in (33, 57, 79): w = 10 + (y > 50); p.box(18 - w // 2, y, w, 4, STONE[2]); p.box(18 - w // 2, y, w - 1, 1, STONE[0]); p.box(18 - w // 2, y + 3, w, 1, STONE[4])
    p.box(17, 5, 2, 18, STONE[1]); p.box(18, 7, 1, 16, STONE[3]); p.box(14, 20, 8, 4, STONE[2]); p.box(14, 20, 7, 1, STONE[0]); lump(p, 17.5, 15, 3.6, 3.6, BRASS, 1, rough=0)
    chain(p, (27, 42), (27, 86)); chain(p, (27, 86), (33, 102)); p.box(32, 99, 3, 6, STONE[1]); p.box(34, 99, 1, 6, STONE[3])
    return p, ()


CAT = """......................oo..
.......................oo.
........................oo
o...o...................oo
oo.oo..................oo.
ooooo.................oo..
o.ooooo...ooooooo....oo...
oooooooooooooooooooooo....
.oooooooooooooooooooo.....
...ooooooooooooooooo......
....oooxoooooooxooooo.....
....oooooooooooxoooooo....
....oooo......oooooooo....
....ooo.........ooo.oo....
...ooo..........oo...oo...
...oo...........oo...oo...
..ooo..........ooo..ooo...""".split("\n")
FISH = """...........oooo............
..........ooxoxo........oo.
.......ooooxoxooooo....ooo.
.....ooxooooooooooooo.oooo.
...ooooxooxooxooxooooooox..
..oo.oooxooxooxoooooooox...
.oooooooxoxooxoooooooooo...
ooooooooxooxooxooooooooox..
...oooxxooooooooooooo.oooo.
.....ooxoooooooooo.....ooo.
.......ooooooooo........oo.
.........ooxo..............""".split("\n")
COCK = """....rr....................
...rrrr...........oooo....
....ooo.........ooooooo...
...oo.ooo......ooo..oooo..
oooooooooo....ooo.ooo.ooo.
.oooooooo....ooo.oooooo.oo
...rooooo....oo.ooo..ooo.o
...rroooooo.ooo.oo.oo.oo..
....ooooooooooo.oo..oo.o..
....oooxoooooooooo..oo....
....oooxoooxoooooo...o....
....ooooxxxooooooo........
.....oooooooooooo.........
......oooooooooo..........
........oooooo............
..........oo..............
..........oo..............
.........oooo.............""".split("\n")


def vane(rows):
    """Флюгер на каменном столбе: лист меди вырублен зверем, под ним крест сторон света."""
    p = Pic(44, 104); y = 93
    for i in range(5): w = 18 - i * 2; block(p, 20 - w // 2, y, w, 8, 4, i % 2); y -= 8 + (i == 0)
    block(p, 12, y, 15, 4, 6, 0)
    p.box(19, 28, 2, 22, STONE[1]); p.box(20, 28, 1, 22, STONE[3]); p.box(9, 39, 23, 2, STONE[2]); p.box(9, 39, 22, 1, STONE[1]); p.box(17, 38, 6, 4, STONE[2]); p.box(17, 38, 5, 1, STONE[0])
    for x in (7, 31): p.box(x, 38, 3, 4, GOLD[1]); p.box(x, 38, 3, 1, GOLD[0])
    plate(p, 7, 30 - len(rows), rows); return p, ()


SIGNS = [["o.o....oo", "ooo.....o", "oooooooo.", ".oooooo..", ".o.o.oo..", ".o.o.o.o."], ["...oo....", "..oooo..o", ".o.oooooo", "oooooooo.", "..oooo.oo", "...oo...o"], [".r....oo.", "roo..oooo", ".ooo.oo.o", "..ooooo..", "...ooo...", "....o...."]]


def wind_valves():
    """Воздушный узел: три медные трубы, на каждой вентиль и зверь с флюгера. Гонят ветер к верхнему острову."""
    p = Pic(118, 88); block(p, 4, 73, 92, 10, 16, 1)
    for q in (34, 65): p.box(q, 64, 1, 9, STONE[3])
    p.box(20, 38, 74, 7, COPPER[2]); p.box(20, 38, 74, 2, COPPER[1]); p.box(20, 44, 74, 1, COPPER[4])
    for cx, s in zip((25, 57, 89), SIGNS):
        disc(p, cx + 2, 61, 10, 3, STONE[2]); tub(p, cx, 24, 60, 7, 7, COPPER, 3); tub(p, cx, 57, 61, 9, 9, GOLD, 3); tub(p, cx, 11, 24, 12, 7, COPPER, 3); tub(p, cx, 24, 26, 8, 8, GOLD, 3)
        disc(p, cx, 9, 13, 5, GOLD[1]); p.d.arc((cx - 13, 4, cx + 13, 14), 160, 300, fill=GOLD[0]); p.d.arc((cx - 13, 4, cx + 13, 14), 0, 120, fill=GOLD[2]); disc(p, cx, 9, 10, 3, INK)
        p.box(cx - 7, 28, 14, 12, WOOD[3]); p.box(cx - 6, 29, 12, 10, WOOD[2]); p.box(cx - 7, 28, 14, 1, WOOD[1]); plate(p, cx - 5, 31, s)
        p.d.ellipse((cx - 8, 43, cx + 8, 59), fill=RED[3]); p.d.ellipse((cx - 8, 42, cx + 8, 58), fill=RED[1]); p.d.arc((cx - 8, 42, cx + 8, 58), 150, 310, fill=RED[0]); disc(p, cx, 50, 5, 5, COPPER[4])
        for a in range(4): t = a * math.pi / 4; p.d.line((cx - math.cos(t) * 5, 50 - math.sin(t) * 5, cx + math.cos(t) * 5, 50 + math.sin(t) * 5), fill=STONE[2])
        p.box(cx - 1, 49, 3, 3, STONE[0])
    return p, ()


def city_scales():
    """Городские весы на помосте: слева увязанный груз, справа гири."""
    p = Pic(86, 96); block(p, 7, 91, 62, 6, 12, 1); block(p, 14, 81, 50, 4, 10, 0)
    for q in (28, 48): p.box(q, 86, 1, 5, STONE[3])
    block(p, 34, 77, 14, 7, 5, 1); p.post(38, 24, 44, 6)
    limb(p, [(42, 44), (50, 36), (56, 27)], 3, 3); limb(p, [(39, 44), (31, 36), (25, 29)], 3, 3)
    for x, y in ((12, 30), (69, 25)):                                        # подвес
        [p.d.line((x + 1, y, x + 1 + a, y + 31), fill=STONE[2]) for a in (-10, 10)]
    limb(p, [(9, 28), (41, 25), (73, 22)], 6, 6)
    for x, y in ((11, 28), (69, 23)): p.box(x, y - 2, 4, 7, GOLD[1]); p.box(x, y - 2, 3, 1, GOLD[0]); p.box(x + 3, y - 1, 1, 6, GOLD[2])
    for i in range(7): w = 1 + 2 * (i if i < 4 else 6 - i); p.box(41 - w // 2, 21 + i, w, 1, GOLD[0 if i < 3 else 1 if i < 5 else 2])
    p.box(40, 14, 3, 7, GOLD[1]); p.box(40, 14, 1, 7, GOLD[0])
    x, y = 6, 50; p.box(x, y, 14, 12, WOOD[1]); p.box(x, y, 14, 2, WOOD[0]); p.box(x + 13, y, 1, 12, WOOD[3]); p.box(x, y + 6, 14, 1, WOOD[3]); p.box(x + 6, y, 2, 12, CLOTH[1]); p.box(x + 5, y - 2, 4, 2, CLOTH[0])
    for x, q in ((61, 6), (74, 5), (67, 9)): tub(p, x, 57 - q, 57, q * .4, q * .55, STONE, 1); p.box(x - 1, 54 - q, 3, 3, STONE[1]); p.box(x, 55 - q, 1, 1, INK)
    for x, y in ((12, 61), (69, 56)):
        for j in range(5): w = (12, 12, 11, 9, 6)[j]; p.box(x - w, y + j, w * 2 + 1, 1, GOLD[(0, 1, 1, 2, 2)[j]])
    return p, ALLBARE


def dew_trap():
    """Рососборник: три наклонных листа стекла, ночью по ним стекает роса в каменное корыто."""
    p = Pic(98, 60)
    for x in (11, 36, 61, 86): limb(p, [(x, 14), (x + 2, 30), (x + 4, 45)], 3, 3)           # задние подпорки
    for i in range(3):
        for y in range(12, 43):
            x = 6 + i * 25 + round((42 - y) * .16)
            for a in range(24): s = (a + y * .7 - i * 3) % 31; p.box(x + a, y, 1, 1, TEAL[0 if 6 < s < 11 or s == 13 else 2 if a > 21 or y > 40 else 1])
        for k in range(7):                                                   # капли и дорожки росы
            a, y, n = 3 + int(rnd(i, k) * 17), 15 + int(rnd(k, i, 2) * 20), 1 + int(rnd(k, i, 3) * 4); x = 6 + i * 25 + round((42 - y) * .16) + a; p.box(x, y, 1, n, TEAL[2]); p.box(x, y + n, 1, 1, CLOTH[0])
    for i in range(4):
        for y in range(10, 44): x = 4 + i * 25 + round((42 - y) * .16); p.box(x, y, 3, 1, WOOD[1]); p.box(x, y, 1, 1, WOOD[0]); p.box(x + 2, y, 1, 1, WOOD[3])
    p.beam(9, 10, 78, 3)
    p.box(5, 42, 80, 5, STONE[3]); p.box(6, 43, 77, 3, BLUE[0]); p.box(6, 43, 77, 1, BLUE[2])
    for x, w in ((14, 13), (40, 8), (58, 16)): p.box(x, 45, w, 1, TEAL[1])
    p.rubble(3, 47, 82, 8, 5); p.box(3, 46, 82, 2, STONE[1]); p.box(3, 46, 82, 1, STONE[0]); p.box(85, 43, 2, 11, STONE[3])
    for x in (3, 44): p.stone(x, 46, 9, 9, 0)
    return p, ALLBARE


def crucible():
    """Тигель: каменная чаша, куда зеркала собирали солнце. В ней застыло последнее стекло."""
    p = Pic(56, 50); cx = 31
    tub(p, cx, 33, 46, 13, 17, STONE[1:], 5); tub(p, cx, 21, 35, 20, 17, STONE, 6)
    for x, y, h in ((17, 24, 6), (24, 31, 6), (36, 30, 7), (44, 25, 6), (29, 40, 6), (39, 39, 5)): p.box(x, y, 1, h, STONE[4]); p.box(x + 1, y, 1, h - 1, STONE[2])       # швы между камнями
    disc(p, cx, 20, 20, 8, STONE[1]); p.d.arc((cx - 20, 12, cx + 20, 28), 150, 300, fill=STONE[0], width=2); p.d.arc((cx - 20, 12, cx + 20, 28), 0, 130, fill=STONE[2])
    disc(p, cx, 20, 16, 6, STONE[4]); disc(p, cx, 21, 15, 5, TEAL[1]); p.d.arc((cx - 15, 16, cx + 15, 26), 180, 360, fill=TEAL[2])
    disc(p, cx - 4, 21, 7, 2, LIT[0]); p.box(cx - 7, 22, 6, 1, LIT[1]); p.box(cx - 13, 20, 3, 1, TEAL[0])
    for x, h, w in ((cx + 5, 13, 4), (cx + 10, 8, 3), (cx, 7, 3)):           # застывшие всплески
        for j in range(h): k = max(1, round(w * (1 - j / h))); p.box(x - k // 2, 21 - j, k, 1, TEAL[1]); p.box(x - k // 2, 21 - j, 1, 1, TEAL[0]); p.box(x - k // 2 + k - 1, 21 - j, 1 if k > 1 else 0, 1, TEAL[2])
    for x, y in ((12, 27), (13, 30), (48, 29)): p.box(x, y, 2, 3, TEAL[1]); p.box(x, y, 1, 2, TEAL[0])        # потёки через край
    return p, ALLBARE


ALL = {f.__name__: f for f in (air_pump, sunk_barge, lock_gate, drowned_stall, cast_bells, storm_mast, wind_valves, city_scales, dew_trap, crucible)}
ALL |= {"dive_bell": lambda: dive(0), "dive_bell_open": lambda: dive(1), "vane_cat": lambda: vane(CAT), "vane_fish": lambda: vane(FISH), "vane_cock": lambda: vane(COCK)}
if __name__ == "__main__": save(ALL, sys.argv[1:])

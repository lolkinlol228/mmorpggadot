"""Здания дальних земель той же рукой, что дома Пепельного Брода (homes.py). python art/buildings/lands.py [имя…]
Размер кадра и место стен прежние, поэтому расстановка, преграды и загадки не меняются."""
import math
import sys

from PIL import Image

import homes as H
from far import BLUE, CLOTH, RED, awning, limb, lump, pole, wheel
from homes import DARK, INK, MX, OUT, ROOFS, STONE, WALLS, WOOD, Pic, house, hx, rnd, shade, slope

ROOFS["copper"] = hx("86a89c", "658b83", "4d6d6a", "364d4e", "222b2b")      # позеленевшая медь Утонувшего города
WEED, GOLD, LIT, WET = hx("4f7a5c", "3a6150", "2b4a42", "20363a"), hx("d9ac54", "b0803a", "7d5a30"), H.GLASS, hx("4a6b70", "35505a", "263a45")


def base(w, h, ox, oy, b=None):
    """Кадр прежнего размера; левый угол фасада в ox, подошва в oy."""
    p = Pic(w, h)
    if b: p.im.alpha_composite(b.im, (0, 0), (0, 0)) if (ox - MX, oy - b.h + 4) == (0, 0) else p.im.paste(b.im, (ox - MX, oy - b.h + 4), b.im)
    return p


def inn():
    """Постоялый двор: каменный низ, жилой верх, вывеска с колесом; справа навес для лошадей с яслями."""
    b = house("inn", 92, 60, "red", "clay", [38], [8, 72], 20, None, "stone", (8, 40, 72)); p = Pic(168, 130); foot = 122
    for x in (118, 144): pole(p, x + 6, foot - 42, 32, 4)
    p.box(104, foot - 32, 44, 26, DARK)
    for i in range(3): p.beam(106, foot - 12 - i * 6, 40, 3)
    lump(p, 126, foot - 13, 15, 6, ROOFS["straw"], 4, foot - 9); p.box(108, foot - 10, 36, 8, WOOD[2]); p.beam(107, foot - 11, 38, 3); p.box(108, foot - 3, 36, 1, WOOD[4])
    slope(p, 104, foot, 44, 34, 26, 5, "straw")
    for x in (118, 146): pole(p, x, foot - 32, 33, 4)
    q = base(168, 130, 10, foot, b); p.im.alpha_composite(q.im)
    p.beam(28, foot - 40, 16, 2); p.box(31, foot - 38, 1, 3, INK); p.box(40, foot - 38, 1, 3, INK); wheel(p, 36, foot - 29, 6)
    return p, ((0, 0),)


def toll_booth():
    """Будка сборщика: окошко с полкой, на ней кружка для монет."""
    b = house("toll", 30, 34, "slate", "wood", [], [], None, None, None, (), 24, 13); p = base(56, 70, 8, 62, b); y = 62 - 25
    p.box(14, y, 18, 12, WOOD[3]); p.box(15, y + 1, 16, 10, LIT[1]); p.box(15, y + 1, 16, 2, LIT[2]); p.box(17, y + 5, 5, 4, LIT[0]); p.box(23, y + 1, 1, 10, WOOD[3])
    p.beam(12, y + 12, 22, 3); p.box(26, y + 8, 4, 4, STONE[1]); p.box(26, y + 8, 4, 1, STONE[0])
    return p, ()


def lookout():
    """Дозорная вышка: четыре ноги с раскосами, площадка с перилами, навес и лестница."""
    p = Pic(62, 105); foot = 97
    for x in (19, 48): p.post(x, 30, foot - 14 - 30, 4)
    for a, b in (((21, 76), (49, 48)), ((49, 76), (21, 48))): limb(p, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 2, 2, WOOD[1:])
    p.box(12, 30, 36, 14, DARK); slope(p, 11, foot, 36, foot - 25, 28, 10, "moss")
    for x in (10, 44): p.post(x, 27, foot - 27, 5); p.stone(x - 2, foot - 4, 9, 6)
    for a, b in (((13, 88), (45, 62)), ((45, 88), (13, 62))): limb(p, [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], 3, 3)
    p.beam(7, 53, 44, 4); p.box(7, 57, 44, 2, WOOD[4]); p.beam(7, 42, 44, 3)
    for x in range(13, 44, 6): p.box(x, 45, 2, 8, WOOD[2]); p.box(x, 45, 1, 8, WOOD[1])
    p.box(33, 45, 10, 8, RED[1]); p.box(33, 45, 10, 1, RED[0]); p.box(38, 46, 1, 7, RED[2])                  # плащ дозорного
    for x in (22, 31): p.box(x, 50, 2, foot - 48, WOOD[1]); p.box(x + 1, 50, 1, foot - 48, WOOD[3])
    for y in range(56, foot, 6): p.box(22, y, 11, 2, WOOD[0]); p.box(22, y + 1, 11, 1, WOOD[2])
    return p, ()


def exchange():
    """Меняльный дом: глухой каменный низ, решётки на окнах, наверху жильё с балконом, над дверью весы."""
    b = house("exchange", 84, 66, "slate", "clay", [36], [8, 64], 66, None, "stone", (9, 37, 64)); p = base(116, 142, 10, 134, b); foot = 134
    for x in (18, 74):
        for i in range(4): p.box(x + 1 + i * 3, foot - 21, 1, 11, INK)
    y = foot - 38                                                            # балкон
    p.box(32, y + 1, 40, 5, WOOD[4]); p.beam(30, y - 2, 44, 4)
    for x in range(33, 72, 5): p.box(x, y - 12, 2, 10, WOOD[2]); p.box(x, y - 12, 1, 10, WOOD[1])
    p.beam(30, y - 14, 44, 3)
    for x in (30, 70): p.beam(x, y - 14, 4, 16)
    p.box(44, foot - 31, 17, 6, WOOD[3]); p.box(45, foot - 31, 15, 1, GOLD[0]); p.box(52, foot - 31, 1, 5, GOLD[1])
    for x in (45, 56): p.box(x, foot - 28, 4, 2, GOLD[0]); p.box(x, foot - 27, 4, 1, GOLD[2])
    return p, ()


def arcade():
    """Торговый ряд: три лавки под общей крышей, у каждой свой полог и товар."""
    b = house("arcade", 108, 40, "red", "wood", [], [], None, None, None, (), 34, 15); p = base(136, 98, 14, 90, b); foot = 90
    for i, dye in enumerate((RED, BLUE, GOLD + GOLD[2:])):
        x = 16 + i * 36; p.box(x, foot - 36, 32, 24, INK)
        for k in range(5): q = x + 2 + k * 6; c = ((RED, BLUE, CLOTH)[k % 3], (WEED, STONE, BLUE)[k % 3], (GOLD, RED, CLOTH)[k % 3])[i]; lump(p, q + 2, foot - 15, 3, 3.5, (c + c)[:4], k, 99, .1)
        p.box(x - 1, foot - 13, 34, 12, WOOD[2])
        for k in range(5): p.box(x - 1 + k * 7, foot - 11, 1, 10, WOOD[3]); p.box(x + k * 7, foot - 11, 1, 6, WOOD[1])
        p.beam(x - 2, foot - 14, 36, 3); p.box(x, foot - 1, 32, 1, WOOD[4])
        awning(p, x - 2, foot - 28, 34, 7, 3, dye, 5, 6)
    for x in (13, 49, 85, 119): p.post(x, foot - 38, 38, 4); p.stone(x - 1, foot - 4, 7, 5)
    return p, ()


def stable():
    """Конюшня подворья: четыре стойла с сеном, наверху открыт лаз сеновала."""
    b = house("stable", 120, 40, "moss", "wood", [], [], None, None, None, (), 42, 20); p = base(152, 108, 12, 100, b); foot = 100
    p.box(12, foot - 32, 120, 32, DARK)
    for i in range(4):
        x = 15 + i * 29; p.box(x, foot - 12, 27, 11, WALLS["wood"][1]); p.beam(x, foot - 14, 27, 3); p.beam(x, foot - 7, 27, 2)
        lump(p, x + 13, foot - 15, 10, 4, ROOFS["straw"], i, foot - 14)
        for k in range(3): p.box(x + 4 + k * 8, foot - 12, 1, 10, WOOD[3])
    for i in range(5): p.post(12 + min(i * 29, 116), foot - 32, 32, 4); p.stone(10 + min(i * 29, 116), foot - 4, 8, 5)
    p.beam(12, foot - 33, 120, 3)
    x, y = 62, foot - 66                                                     # лаз с дверцами
    p.box(x, y, 20, 17, WOOD[3]); p.box(x + 2, y + 2, 16, 13, INK); lump(p, x + 10, y + 13, 8, 5, ROOFS["straw"], 9, y + 15)
    for k in range(5): p.box(x - 2 + k * 2, y - 2 - k, 24 - k * 4, 2, WOOD[1 if k % 2 else 2])
    p.box(x + 9, y - 10, 2, 5, WOOD[3]); p.beam(x - 1, y + 15, 22, 3)
    return p, ()


def sky_house(cut):
    """Дом мельников: каменный подклет, белёная горница, на коньке вертушка. Второй раскололо вместе с горой: видно комнату без стены."""
    b = house("sky", 74, 44, "straw", "clay", [6], [32, 54], None if cut else 14); foot = b.h - 4
    if not cut:
        p = base(106, 124, 12, 112, b)
        p.box(76, 28, 2, 18, WOOD[2]); p.box(76, 28, 1, 18, WOOD[1])
        for (dx, dy), c in (((1, -1), RED), ((1, 1), CLOTH), ((-1, 1), RED), ((-1, -1), CLOTH)):
            for i in range(2, 11): p.box(77 + dx * i - 1, 29 + dy * i - 1, 3 if i > 4 else 2, 3 if i > 4 else 2, c[1 if i % 4 else 0] if dy < 0 else c[2 if i % 4 else 1])
        p.box(75, 27, 4, 4, GOLD[1]); p.box(75, 27, 3, 1, GOLD[0]); return p, ()
    px = b.im.load(); roof = foot - 40
    for y in range(b.h):                                                     # скол идёт ступенями сверху вниз вправо
        end = 34 + (y * 26) // b.h + int(rnd(y // 5, 3) * 7) if y < roof else 54 + int(rnd(y // 6, 5) * 5)
        for x in range(b.w):
            if x > end: px[x, y] = (0, 0, 0, 0)
            elif x > end - 3 and px[x, y][3]: px[x, y] = STONE[3] if y >= foot - 8 else WOOD[4] if y < roof else WALLS["clay"][3]
    q = Pic(b.w, b.h)                                                        # за сколом задняя стена комнаты
    for x in range(36, 72): t = foot - 40 + int(rnd(x // 4, 8) * 9) + max(0, x - 56); q.box(x, t, 1, foot - 12 - t, WALLS["clay"][3 if x % 9 else 4]); q.box(x, foot - 13, 1, 5, WOOD[2 if x % 6 else 3])
    q.box(60, foot - 31, 9, 2, WOOD[1]); q.box(61, foot - 34, 3, 3, BLUE[1]); q.box(65, foot - 35, 3, 4, GOLD[1])      # полка с посудой уцелела
    for i, (a, l) in enumerate(((40, 26), (47, 22), (54, 17))): limb(q, [(a, roof - 14 + i * 5), (a + l / 2, roof - 11 + i * 6), (a + l, roof - 6 + i * 6)], 3, 2)
    q.im.alpha_composite(b.im); q.rubble(56, foot - 9, 12, 9, 4)
    for x, y, w, h, t in ((66, -7, 9, 8, 1), (73, -5, 8, 6, 0), (70, -11, 7, 6, 1)): q.stone(x, foot + y, w, h, t)
    return base(100, 104, 12, 92, q), ()


def lift():
    """Подъёмник: ворот с двумя канатами над краем скалы и корзина. Им люди попадают наверх с дороги."""
    p = Pic(108, 118); foot = 104
    for x in (28, 88): p.post(x, 34, foot - 14 - 34, 5)
    p.box(22, 36, 62, 12, DARK); wheel(p, 13, 62, 13)
    p.box(24, 54, 56, 17, WOOD[3]); p.box(24, 54, 56, 3, WOOD[1]); p.box(24, 68, 56, 3, WOOD[4])               # барабан с канатом
    for x in range(28, 76, 4): p.box(x, 53, 3, 19, ROOFS["straw"][2]); p.box(x, 54, 2, 7, ROOFS["straw"][0]); p.box(x + 2, 55, 1, 16, ROOFS["straw"][3])
    slope(p, 18, foot, 66, foot - 36, 32, 11, "straw")
    for x in (19, 80): p.post(x, 38, foot - 38, 6); p.stone(x - 3, foot - 5, 12, 8)
    p.beam(16, 46, 72, 5)
    for x in (42, 62): p.box(x, 51, 2, 36, ROOFS["straw"][1]); p.box(x + 1, 51, 1, 36, ROOFS["straw"][3]); p.box(x - 1, 49, 4, 4, STONE[1])
    for y in range(24):                                                      # корзина из лозы
        w = 17 - max(0, y - 14) ** 2 // 14
        for x in range(-w, w + 1): t = 0 if x < -w * .5 and y % 4 < 2 else 3 if x > w * .7 or y > 21 else 1 + ((x + w) // 4 + y // 4) % 2; p.box(53 + x, 88 + y, 1, 1, ROOFS["straw"][t])
    p.box(35, 86, 37, 4, WOOD[1]); p.box(35, 86, 37, 1, WOOD[0]); p.box(37, 90, 33, 2, DARK)
    return p, ((30, 76),)


def soak(p, x, foot, w, hang, seed):
    """Следы воды: ил понизу, на стенах полосы, с карниза свисает тина."""
    q = p.im.load()
    for X in range(x, x + w):
        top = 2 + int(rnd(X // 3, seed) * 4) + int(max(0, rnd(X // 11, seed, 5) - .55) * 22)
        for z in range(top):
            y = foot - z
            if q[X, y][3]: p.box(X, y, 1, 1, WEED[min(3, 1 + (z < 3) + (rnd(X // 2, z // 2, seed) > .6))])
        if q[X, foot - top][3]: p.box(X, foot - top, 1, 1, WEED[0])
    for i in range(w // 9):
        X = x + 2 + int(rnd(seed, i) * (w - 6)); l = 7 + int(rnd(seed, i, 2) * 13)
        for k in range(l): p.box(X + round(math.sin(k / 3 + i)), hang + k, 2 if k < l - 3 else 1, 1, WEED[1 if k % 5 else 0]); p.box(X + 1 + round(math.sin(k / 3 + i)), hang + k, 1, 1, WEED[3]) if k < l - 3 else None


def hole(p, x, y, w, h, seed):
    """Дыра в крыше: рваный край, видны стропила."""
    for j in range(h):
        a, b = x + int(rnd(seed, j // 2) * 5) + abs(j - h // 2) // 2, x + w - int(rnd(seed, j // 2, 1) * 5) - abs(j - h // 2) // 2
        p.box(a, y + j, b - a, 1, INK); p.box(b, y + j, 1, 1, ROOFS["copper"][0])
    for q in range(x + 5, x + w - 4, 9): limb(p, [(q + 2, y + 2), (q + 1, y + h // 2), (q, y + h - 2)], 2, 2, WOOD[1:])


def guild_house(ruin):
    """Дом мастера под медью: сто лет стоял в воде. Второй пониже, крыша провалилась, двери нет."""
    H.GLASS = WET
    b = house("guild", 64 if ruin else 72, 40 if ruin else 58, "copper", "clay", [] if ruin else [8], [8] if ruin else [36, 54], None if ruin else 14, None, None if ruin else "stone", (9, 30, 52)); H.GLASS = LIT
    w, h, ox, foot = (92, 104, 12, 90) if ruin else (100, 124, 12, 112); p = base(w, h, ox, foot, b)
    if ruin:
        hole(p, 28, 26, 25, 14, 3); hole(p, 57, 34, 16, 10, 8); p.box(46, foot - 23, 15, 23, INK); p.beam(43, foot - 26, 21, 4); p.beam(43, foot - 22, 4, 22); p.beam(60, foot - 22, 4, 20)
        for x, y, q, r in ((58, -5, 11, 7), (67, -3, 9, 5), (40, -2, 8, 4)): p.stone(x, foot + y, q, r)
    else: hole(p, 52, 33, 15, 9, 5); p.box(70, foot - 42, 9, 11, GOLD[2]); p.box(70, foot - 42, 8, 10, ROOFS["copper"][1]); p.box(72, foot - 39, 4, 4, GOLD[0])      # медная вывеска
    soak(p, ox, foot, 63 if ruin else 71, foot - (35 if ruin else 53), w); return p, ((0, 999),)


def guild_store(open_):
    """Счётный склад гильдии: широкие ворота, над ними блок для подъёма. Вода держала створки, и внутри остался воздух."""
    H.GLASS = WET; b = house("store", 100, 46, "copper", "stone", [], [10, 80], None); H.GLASS = LIT; foot = 106; p = base(128, 124, 12, foot, b)
    hole(p, 80, 42, 16, 9, 2); x, w, h = 46, 34, 30; y = foot - h
    p.box(x - 4, y - 4, w + 8, h + 4, WOOD[4]); p.beam(x - 6, y - 7, w + 12, 5); p.beam(x - 5, y - 2, 4, h + 2); p.beam(x + w + 1, y - 2, 4, h + 2)
    if open_:
        p.box(x, y, w, h, INK); p.box(x + 15, y + 2, 1, 5, WOOD[2]); p.box(x + 13, y + 7, 5, 6, LIT[1]); p.box(x + 14, y + 8, 3, 3, LIT[0])
        for a, z, s in ((4, 9, 9), (14, 11, 11), (24, 8, 8)): p.box(x + a, foot - z, s, s, WOOD[2]); p.box(x + a, foot - z, s, 1, WOOD[0]); p.box(x + a, foot - z // 2, s, 1, WOOD[3])
        for a, k in ((x - 12, 1), (x + w + 1, -1)):                          # створки распахнуты наружу
            for i in range(11): d = (11 - i if k > 0 else i) // 2; p.box(a + i, y + 1 + d, 1, h + 1, WOOD[1 + (i % 4 == 0) * 2]); p.box(a + i, y + 7 + d, 1, 2, RED[1]); p.box(a + i, y + 22 + d, 1, 2, RED[1])
    else:
        for i in range(w): p.box(x + i, y, 1, h, WOOD[3 if i % 6 == 0 or i == w // 2 else 1 if i % 6 == 1 else 2])
        for z in (5, 20): p.box(x, y + z, w, 3, RED[1]); p.box(x, y + z, w, 1, RED[0]); p.box(x, y + z + 2, w, 1, RED[2])
        p.box(x + w // 2 - 3, y + 13, 7, 5, GOLD[1]); p.box(x + w // 2 - 3, y + 13, 6, 1, GOLD[0])
    p.beam(61, y - 20, 4, 14); p.box(62, y - 7, 2, 5, STONE[1]); p.box(60, y - 3, 5, 2, STONE[2])                # блок над воротами
    p.box(20, foot - 38, 17, 8, ROOFS["copper"][2]); p.box(20, foot - 38, 16, 7, ROOFS["copper"][0]); p.box(23, foot - 36, 10, 1, GOLD[1]); p.box(23, foot - 34, 7, 1, GOLD[1])
    soak(p, 12, foot, 30, foot - 41, 7); soak(p, 86, foot, 26, foot - 41, 8); return p, ((0, 999),)


ALL = {"inn": inn, "toll_booth": toll_booth, "lookout": lookout, "exchange": exchange, "arcade": arcade, "stable": stable, "sky_house": lambda: sky_house(0), "sky_house_cut": lambda: sky_house(1), "sky_lift": lift,
       "guild_house": lambda: guild_house(0), "guild_ruin": lambda: guild_house(1), "guild_store": lambda: guild_store(0), "guild_store_open": lambda: guild_store(1)}


def save(all_, names):
    """Кадры и тени в assets/custom/props; размер кадра обязан остаться прежним."""
    for name in names or all_:
        p, bare = all_[name](); im = p.finish(bare).im; was = Image.open(OUT / f"{name}.png").size
        assert im.size == was, (name, im.size, was)
        im.save(OUT / f"{name}.png", optimize=True); shade(im).save(OUT / f"{name}_shadow.png", optimize=True); print(name, im.size, im.getbbox())


if __name__ == "__main__": save(ALL, sys.argv[1:])

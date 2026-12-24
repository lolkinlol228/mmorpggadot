"""Башни, краны, ворот плотины, дом в песках и стекольня той же рукой, что дома (homes.py). python art/buildings/works.py [имя…]
Размер кадра и место стен прежние."""
import math
import sys

from far import BLUE, CLOTH, RED, SAND, awning, limb, lump, pole, wheel
from far import GLASS as TEAL
from homes import INK, RIGHT, ROOFS, STONE, UP, WOOD, Pic, hx, rnd, side, slope, tile
from lands import GOLD, LIT, WEED, save, soak

COPPER = ROOFS["copper"]; ROPE = ROOFS["straw"]
CLAY = SAND + hx("745638", "4a382c")


def cast(p, cx, top, r, c=COPPER):
    """Литой колокол: ушко, плечи, стан, губа. Высота — две с половиной r без малого."""
    h = round(r * 2.1); p.box(cx - 2, top - 3, 5, 4, STONE[2]); p.box(cx - 2, top - 3, 4, 1, STONE[0])
    for j in range(h):
        t = j / h; w = r * (.42 + .22 * min(1, t * 5) + .1 * t + .26 * max(0, t - .72) / .28)
        for x in range(round(-w), round(w) + 1):
            u = x / w; k = 0 if -.6 < u < -.25 else 1 if u < .2 else 2 if u < .7 else 3
            if j in (round(h * .3), round(h * .72)): k = min(3, k + 1)
            p.box(cx + x, top + j, 1, 1, c[k])
    p.box(round(cx - r * .9), top + h, round(r * 1.8) + 1, 1, c[4]); p.box(cx - 1, top + h, 3, 3, STONE[3])


def guild_tower():
    """Часовая звонница: по ней город вставал и ложился. Балкон на высоте прежней воды, колокол ещё висит."""
    p = Pic(82, 206); foot = 186; x, w, deep = 18, 44, 34; dx, dy = round(RIGHT * deep), round(UP * deep)
    side(p, x + w, foot, 102, deep, "stone"); p.wall(x, foot - 102, w, 102, "stone")
    for i in range(14):                                                      # угловые камни крупнее кладки
        for q in (x - 1, x + w - 7 - i % 2 * 2): p.stone(q, foot - 7 - i * 7, 8 + i % 2 * 2, 7, 1)
    y = foot - 102                                                           # ярус звона
    p.box(x + 3, y - 23, w + 5, 23, INK); side(p, x + w, y, 23, deep, "stone")
    for i in range(5): p.box(x + w + 2 + i, y - 20 - i * 2, 1, 16, INK)
    p.beam(x + 6, y - 22, w - 12, 3); cast(p, 40, y - 17, 8, GOLD + hx("4d3a28", "2b2a24"))
    for q in (x, x + w - 6): p.rubble(q, y - 23, 7, 23, q); p.box(q, y - 23, 1, 23, STONE[0]); p.box(q + 6, y - 23, 1, 23, STONE[3])
    for yy in (y - 1, y - 27):
        for i in range(6): p.stone(x - 3 + i * 9, yy, 9, 5, i % 2)
        for i in range(dx - 3): p.box(x + w + 6 + i, yy - round(i * dy / dx), 1, 5, STONE[3]); p.box(x + w + 6 + i, yy - round(i * dy / dx), 1, 1, STONE[2])
    ax, ay = 45, 12; y0 = y - 24; l, r = x - 6, x + w + 6                     # шатёр: передний скат и тёмный правый
    for yy in range(ay, y0 + 1):
        t = (yy - ay) / (y0 - ay); a, b = ax + (l - ax) * t, ax + (r - ax) * t
        for X in range(round(a), round(b) + 1): p.box(X, yy, 1, 1, tile("copper", X - a * .5 + 60, yy - ay, 7))
        p.box(round(a), yy, 1, 1, COPPER[1]); p.box(round(b) - 1, yy, 2, 1, COPPER[0] if yy % 7 else COPPER[2])
    for i in range(round(dx + 3) * 2):                                       # правый скат по столбцам
        X = r + i / 2; low = y0 - i / 2 * dy / dx; top = ay + (X - ax) * (y0 - dy - ay) / (r + dx + 3 - ax)
        for yy in range(round(ay + (min(X, r) - ax) / (r - ax) * (y0 - ay)) - 0 if X <= r else round(top), round(low) + 1): p.box(round(X), yy, 1, 1, COPPER[4 if (yy - ay) % 7 == 0 else 3])
    for yy in range(ay, y0):                                                 # щель между скатами
        b = round(ax + (r - ax) * (yy - ay) / (y0 - ay)) + 1; e = round(ax + (yy - ay) * (r + dx + 3 - ax) / (y0 - dy - ay))
        for X in range(b, min(e, r + dx + 3) + 1):
            if yy <= y0 - max(0, X - r) * dy / dx: p.box(X, yy, 1, 1, COPPER[4 if (yy - ay + (X - b) // 2) % 7 == 0 else 3])
    p.box(ax - 1, 2, 2, 12, GOLD[1]); p.box(ax - 1, 2, 1, 12, GOLD[0]); p.box(ax - 2, 8, 4, 3, GOLD[1]); p.box(ax - 2, 8, 3, 1, GOLD[0])
    cx, cy = 40, foot - 82                                                   # часы встали
    p.d.ellipse((cx - 13, cy - 13, cx + 13, cy + 13), fill=GOLD[2]); p.d.ellipse((cx - 12, cy - 13, cx + 11, cy + 11), fill=GOLD[1]); p.d.arc((cx - 12, cy - 12, cx + 11, cy + 11), 150, 300, fill=GOLD[0], width=2); p.d.ellipse((cx - 9, cy - 9, cx + 9, cy + 9), fill=CLOTH[1])
    p.d.arc((cx - 9, cy - 9, cx + 9, cy + 9), 170, 300, fill=CLOTH[3])
    for a in range(12): p.box(round(cx + math.sin(a * math.pi / 6) * 7), round(cy - math.cos(a * math.pi / 6) * 7), 1, 1, CLOTH[4])
    p.box(cx, cy - 6, 2, 7, INK); p.box(cx, cy, 6, 2, INK)
    p.box(34, foot - 64, 12, 20, WOOD[3]); p.box(35, foot - 63, 10, 19, INK); p.beam(32, foot - 67, 16, 4); wheel(p, 54, foot - 55, 5)       # выход на балкон, ворот-рукоять
    yy = foot - 40
    for q in (22, 54): limb(p, [(q + 2, yy + 3), (q + 2, yy + 8), (q + 3, yy + 14)], 4, 3, WOOD[1:])
    p.box(12, yy + 3, 58, 3, WOOD[4]); p.beam(10, yy - 1, 60, 4)
    for i in range(10): p.box(10 + i * 6, yy, 1, 2, WOOD[3])
    for q in range(12, 69, 7): p.box(q, yy - 11, 2, 10, WOOD[1]); p.box(q + 1, yy - 11, 1, 10, WOOD[3])
    p.beam(10, yy - 13, 60, 3); p.box(47, yy - 13, 5, 3, WOOD[4])
    p.door(34, foot - 1, 13, 22)
    for z in (17, 6): p.box(34, foot - z, 13, 2, hx("7b4535")[0]); p.box(34, foot - z, 13, 1, hx("9c5a40")[0])
    soak(p, x, foot, 13, yy + 6, 4); soak(p, 52, foot, 11, yy + 6, 6)
    for i in range(4):                                                       # тина свисает с балкона
        q = 13 + i * 15; n = 7 + int(rnd(i, 5) * 9)
        for k in range(n): p.box(q + round(math.sin(k / 3 + i)), yy + 5 + k, 2 if k < n - 3 else 1, 1, WEED[1 if k % 5 else 0])
    return p, ((0, 999),)


def sky_tower():
    """Дом третьего мастера: круглая башня с медным куполом и трубой к звёздам. По карнизу висят пробные колокольчики."""
    p = Pic(104, 130); cx, foot, r = 50, 112, 22
    for y in range(40, foot + 1):                                            # круглая кладка: к краям камни уже
        row, j = (y - 40) // 6, (y - 40) % 6; w = r - (foot - y) * .03
        for X in range(round(-w), round(w) + 1):
            drop = round(math.sqrt(max(0, 1 - (X / w) ** 2)) * 6) - 6; u = math.asin(max(-1, min(1, X / w))) * 22 + (row % 2) * 5 + row * 3; k = int(u // 10); f = u % 10
            t = 1 + (rnd(k, row, 5) > .55); t += X > w * .35; t += X > w * .75
            c = STONE[min(4, t + 1)] if j == 5 or f < 1 else STONE[max(0, t - 1)] if j == 0 and f < 7 else STONE[min(3, t)]
            p.box(cx + X, y + drop, 1, 1, c)
    for X in range(-25, 26):                                                 # карниз и купол из медных долей
        d = round(math.sqrt(max(0, 1 - (X / 25.5) ** 2)) * 7) - 7; p.box(cx + X, 38 + d, 1, 5, WOOD[1 if X < 8 else 2]); p.box(cx + X, 38 + d, 1, 1, WOOD[0 if X < 8 else 1]); p.box(cx + X, 42 + d, 1, 2, WOOD[4])
    for y in range(12, 39):
        h = (38 - y) / 26; w = 23 * math.sqrt(max(0, 1 - h * h))
        for X in range(round(-w), round(w) + 1):
            d = round(math.sqrt(max(0, 1 - (X / 23) ** 2)) * 7) - 7; u = X / max(1, w); seg = int((math.asin(max(-1, min(1, u))) + 1.571) / 3.1416 * 6.999); f = (math.asin(max(-1, min(1, u))) + 1.571) / 3.1416 * 7 % 1
            t = (1, 0, 0, 1, 1, 2, 3)[seg]; t = min(3, t + 1) if f < .13 or int(h * 26) in (9, 18) or rnd(seg, y // 5, 3) > .85 else t
            if y + d >= 12: p.box(cx + X, y + d, 1, 1, COPPER[t])
    p.box(cx - 3, 9, 7, 5, GOLD[1]); p.box(cx - 3, 9, 5, 1, GOLD[0]); p.box(cx + 2, 10, 2, 4, GOLD[2])
    for i in range(33):                                                      # труба смотрит из прорези купола
        X, y = 53 + i, 33 - round(i * .68); w = 7 if i < 25 else 10; c = GOLD if i < 25 else COPPER
        p.box(X, y - w // 2, 1, w, c[1]); p.box(X, y - w // 2, 1, 2, c[0]); p.box(X, y + w // 2 - 2, 1, 2, c[2]); p.box(X, y - w // 2, 1, w, c[2]) if i in (11, 12, 25) else None
    p.box(85, 7, 2, 9, TEAL[1]); p.box(85, 7, 1, 4, TEAL[0])
    for X, y in ((30, 44), (39, 47), (58, 48), (67, 45)):
        p.box(X, y, 1, 3, INK); p.box(X - 1, y + 3, 3, 2, GOLD[0]); p.box(X - 2, y + 5, 5, 2, GOLD[1]); p.box(X + 1, y + 3, 1, 4, GOLD[2]); p.box(X, y + 7, 1, 1, INK)
    p.window(43, 57, 11, 10); p.window(60, 75, 7, 9); p.door(42, foot - 1, 13, 21)
    p.box(7, 97, 20, 3, WOOD[1]); p.box(7, 97, 20, 1, WOOD[0]); p.box(7, 99, 20, 1, WOOD[3]); p.box(9, 100, 16, 9, WOOD[2]); p.box(9, 100, 16, 1, WOOD[4]); p.box(9, 104, 16, 1, WOOD[3])       # верстак с отливками
    for X, c in ((10, GOLD), (18, COPPER)): p.box(X + 1, 91, 3, 2, c[0]); p.box(X, 93, 5, 4, c[1]); p.box(X + 4, 93, 1, 4, c[2]); p.box(X, 96, 6, 1, c[2])
    return p, ()


def sluice_wheel():
    """Ворот плотины: навес над цепями нижнего шлюза, внутри барабан с цепью и большое колесо с медными ручками."""
    p = Pic(104, 104); foot = 92; x, w = 12, 78
    for i in range(12): p.box(x + 6 + i, foot - 3 - i, w - 4, 1, STONE[2 if i % 6 else 3])                # каменный пол
    for i in range(9): p.stone(x - 3 + i * 9, foot - 3, 10, 7, i % 2)
    p.box(x + 5, foot - 52, w - 2, 38, WOOD[4])                                       # задняя стена в тени
    for q in range(x + 6, x + w + 2, 8): p.box(q, foot - 50, 7, 35, WOOD[3])
    for q in (x + 9, x + w + 2): p.post(q, foot - 52, 40, 5)
    p.box(x + 40, foot - 40, 28, 13, WOOD[2]); p.box(x + 40, foot - 40, 28, 2, WOOD[1]); p.box(x + 40, foot - 29, 28, 2, WOOD[4])        # барабан
    for i in range(6):                                                       # цепь
        q = x + 42 + i * 4; p.box(q, foot - 42, 3, 17, STONE[2]); p.box(q, foot - 42, 1, 17, STONE[0]); p.box(q + 2, foot - 41, 1, 16, STONE[4])
        for z in range(3): p.box(q, foot - 38 + z * 5, 3, 1, STONE[4])
    for z in range(7): p.box(x + 58 + z % 2, foot - 25 + z * 3, 3 - z % 2 * 2, 3, STONE[1 if z % 2 else 2])
    cx, cy = 36, foot - 26; wheel(p, cx, cy, 19)
    for k in range(7): a = k * math.pi * 2 / 7 + .3; p.d.line((cx, cy, cx + math.cos(a) * 17, cy + math.sin(a) * 17), fill=WOOD[1], width=2)
    for k in range(7): a = k * math.pi * 2 / 7 + .3; q, y = round(cx + math.cos(a) * 21), round(cy + math.sin(a) * 21); p.box(q - 2, y - 2, 4, 4, GOLD[1]); p.box(q - 2, y - 2, 3, 1, GOLD[0]); p.box(q - 2, y + 1, 4, 1, GOLD[2])
    p.box(cx - 4, cy - 4, 9, 9, STONE[3]); p.box(cx - 4, cy - 4, 8, 8, STONE[2]); p.box(cx - 4, cy - 4, 7, 2, STONE[0]); p.box(cx - 1, cy - 1, 3, 3, INK)
    slope(p, x, foot, w, 54, 34, 13, "red")
    p.beam(x - 1, foot - 51, w + 3, 4)
    for q in (x + 2, x + w - 7): p.post(q, foot - 47, 45); p.stone(q - 2, foot - 5, 9, 6)
    p.box(x + 60, foot - 44, 10, 12, CLOTH[3]); p.box(x + 60, foot - 44, 9, 11, CLOTH[0]); p.box(x + 62, foot - 41, 5, 2, RED[1]); p.box(x + 62, foot - 37, 6, 2, BLUE[1])       # памятка смотрителя
    return p, ((0, 999),)


def ropes(p, x, y0, y1): p.box(x, y0, 2, y1 - y0, ROPE[1]); [p.box(x + 1, y, 1, 2, ROPE[3]) for y in range(y0, y1, 4)]


def port_crane():
    """Портовый кран: поворотный столб, стрела над водой, на крюке ещё висит литой колокол."""
    p = Pic(104, 124)
    for i, (y, x, w) in enumerate(((103, 18, 40), (95, 23, 30))):                # две ступени из тёсаного камня
        for k in range(7): p.box(x + 1 + k // 2, y - k, w - 1, 1, STONE[2 if k < 6 else 3]); p.box(x + w + k // 2, y - k, 1, 9, STONE[3])
        for k in range(w // 10): p.stone(x + k * 10, y, 10, 9, (i + k) % 2)
    limb(p, [(36, 34), (22, 64), (10, 92)], 4, 4); limb(p, [(40, 62), (54, 46), (66, 30)], 4, 4)
    p.post(33, 14, 82, 8); p.box(32, 14, 10, 3, STONE[2]); p.box(32, 14, 9, 1, STONE[0])
    for y in (34, 60): p.box(32, y, 10, 3, STONE[3]); p.box(32, y, 9, 1, STONE[1])
    limb(p, [(25, 42), (58, 28), (92, 13)], 7, 6); p.d.line((38, 13, 91, 10), fill=ROPE[2]); p.d.line((38, 14, 91, 11), fill=ROPE[3])
    wheel(p, 36, 78, 13); p.box(89, 10, 7, 6, STONE[2]); p.box(89, 10, 6, 2, STONE[0]); ropes(p, 91, 16, 42); p.box(89, 42, 6, 4, STONE[2]); p.box(89, 42, 5, 1, STONE[0]); cast(p, 92, 50, 11)
    lump(p, 88, 71, 3, 3, WEED, 3); return p, ((0, 999),)


def quarry_crane():
    """Кран каменоломни: столб с укосиной, ворот и глыба на верёвке."""
    p = Pic(84, 87)
    limb(p, [(20, 48), (12, 62), (5, 76)], 4, 4); limb(p, [(24, 38), (34, 27), (43, 17)], 4, 3)
    p.beam(4, 74, 34, 6); p.stone(2, 77, 9, 6); p.stone(32, 77, 9, 6); p.post(18, 9, 67, 6); p.box(17, 9, 8, 3, STONE[2]); p.box(17, 9, 7, 1, STONE[0])
    limb(p, [(9, 20), (38, 14), (67, 8)], 6, 5); wheel(p, 20, 58, 10); ropes(p, 63, 11, 40)
    x, y, w = 52, 44, 19                                                      # тёсаный блок
    for k in range(6): p.box(x + k // 2 + 1, y - k, w, 1, STONE[0 if k else 1])
    for k in range(4): p.box(x + w + k, y - 3 - k + 1, 1, 14, STONE[3])
    p.box(x, y, w, 13, STONE[1]); p.box(x, y + 11, w, 2, STONE[3]); p.box(x + 3, y + 4, 5, 1, STONE[2]); p.box(x + 12, y + 7, 4, 1, STONE[2])
    ropes(p, 61, y, y + 13); p.box(62, y - 6, 3, 6, ROPE[1]); p.d.line((64, 34, 57, 39), fill=ROPE[2]); p.d.line((64, 34, 72, 39), fill=ROPE[2])
    return p, ((0, 80),)


def mud(p, x, foot, w, tall, deep, x0=0):
    """Глинобитный короб: лицо, тёмный бок, плоская крыша с бортиком."""
    dx, dy = round(RIGHT * deep), round(UP * deep)
    for i in range(dx + 1):
        for z in range(tall + 1): p.box(x + w + i, foot - round(i * dy / dx) - z, 1, 1, CLAY[4 if z < 3 or rnd(i // 3, z // 4, x) > .86 else 3])
    top = foot - tall
    for y in range(dy + 1):
        q = x + round((dy - y) * dx / dy); p.box(q, top - dy + y, w, 1, CLAY[2 if y > 4 else 3])          # крыша, у дальнего борта тень
    p.box(x, top, w, tall, CLAY[1])
    for i in range(w * tall // 90):                                          # глина легла пятнами, кое-где виден саман
        a, b = x + 2 + int(rnd(w, i, 1) * (w - 12)), top + 5 + int(rnd(w, i, 2) * (tall - 10)); k = 5 + int(rnd(w, i, 3) * 7); c = CLAY[0 if rnd(w, i, 4) > .5 else 2]; p.box(a, b, k, 2, c); p.box(a + 1, b - 1, k - 2, 4, c)
    for i in range(max(1, w // 26)):
        a, b = x + 5 + int(rnd(w, i, 6) * (w - 18)), foot - 9 - int(rnd(w, i, 7) * 5)
        for r in range(2): p.box(a + r * 2, b + r * 3, 4, 2, CLAY[3]); p.box(a + 5 + r * 2, b + r * 3, 4, 2, CLAY[3])
    p.box(x, foot - 3, w, 3, CLAY[3]); p.box(x, top, 1, tall, CLAY[0]); p.box(x + w - 1, top, 1, tall, CLAY[2])
    for q in range(-2, w + 2):                                               # бортик с оплывшим краем
        u = int(rnd(q // 6, w) * 2); p.box(x + q, top - 4 - u, 1, 7 + u, CLAY[1]); p.box(x + q, top - 4 - u, 1, 2, CLAY[0]); p.box(x + q, top + 3, 1, 1, CLAY[3])
    for i in range(dx + 1): p.box(x + w + 1 + i, top - 4 - round(i * dy / dx), 1, 6, CLAY[2]); p.box(x + w + 1 + i, top - 4 - round(i * dy / dx), 1, 1, CLAY[0])
    p.box(x + dx, top - dy - 3, w + 2, 3, CLAY[1]); p.box(x + dx, top - dy - 3, w + 2, 1, CLAY[0])


def glazed(p, x, y, w=10, h=10):
    p.box(x - 2, y - 2, w + 4, h + 4, WOOD[3]); p.box(x - 2, y - 2, w + 4, 2, WOOD[1])
    for i in range(2):
        for j in range(2): p.box(x + i * (w // 2 + 1), y + j * (h // 2 + 1), w // 2, h // 2, (TEAL[1], LIT[1], TEAL[2], TEAL[0])[i * 2 + j])
    p.beam(x - 3, y + h + 1, w + 6, 3)


def dune_house():
    """Дом стекловара: толстые глиняные стены, плоская крыша, где спят ночью, лестница и цветные окошки."""
    p = Pic(96, 104); foot = 94; mud(p, 10, foot, 64, 37, 34); y = foot - 37
    p.box(55, y - 13, 17, 8, BLUE[2]); p.box(55, y - 13, 16, 6, BLUE[1]); p.box(55, y - 13, 16, 1, BLUE[0]); p.box(56, y - 14, 5, 5, CLOTH[0]); p.box(56, y - 10, 5, 1, CLOTH[2])       # постель на крыше
    mud(p, 18, y - 2, 27, 20, 24); glazed(p, 26, y - 16, 9, 8)
    for i in range(6): q = 14 + i * 10; p.box(q, y + 5, 4, 4, WOOD[1]); p.box(q, y + 5, 3, 1, WOOD[0]); p.box(q, y + 8, 4, 2, CLAY[4])
    p.door(20, foot - 1, 12, 20); glazed(p, 48, foot - 22, 9, 8); awning(p, 13, foot - 25, 26, 7, 2, RED, 4, 5)
    for q in (13, 36): pole(p, q, foot - 21, 23, 3)
    for q in (63, 72): p.box(q, y - 11, 2, 48, WOOD[1]); p.box(q + 1, y - 11, 1, 48, WOOD[3])
    for z in range(y - 8, foot - 2, 6): p.box(63, z, 11, 2, WOOD[0]); p.box(64, z + 1, 9, 1, WOOD[2])
    return p, ((0, 999),)


def glassworks():
    """Стекольня: купольная печь с горящим устьем, труба; под навесом готовые листы, склянки и выдувальные трубки."""
    p = Pic(132, 104); cx = 41
    for y in range(6, 50):                                                   # труба
        for X in range(12): t = 0 if X in (1, 2) else 1 if X < 7 else 2 if X < 10 else 3; p.box(47 + X, y, 1, 1, CLAY[min(4, t + ((y % 5 == 0) or (X + y // 5 * 3) % 6 == 0 and t < 3))])
    p.box(45, 3, 16, 6, CLAY[1]); p.box(45, 3, 15, 2, CLAY[0]); p.box(45, 8, 16, 1, CLAY[4]); p.box(58, 4, 3, 5, CLAY[3]); p.box(48, 3, 9, 1, INK)
    for y in range(38, 96):                                                  # купол из сырцового кирпича
        h = (82 - y) / 44; w = 28 * (math.sqrt(max(0, 1 - h * h)) if h > 0 else math.sqrt(max(0, 1 - (h * 3.1) ** 2)) * .15 + .85)
        for X in range(round(-w), round(w) + 1):
            u = X / max(1, w); bow = math.sqrt(max(0, 1 - u * u)) * 5; v = y - bow + 5; row = int(v // 6); j = v % 6; a = math.asin(max(-1, min(1, u))) * (9 + max(0, 14 * (1 - max(0, h)))) + row * 4; k = int(a // 9)
            lit = -u * .7 + h * .45 + (rnd(k, row, 3) - .5) * .35; t = 0 if lit > .5 else 1 if lit > .0 else 2 if lit > -.5 else 3
            p.box(cx + X, y, 1, 1, CLAY[min(4, t + (j < 1 or a % 9 < 1))])
    p.box(22, 71, 26, 24, STONE[4])                                           # устье
    for i in range(3): p.stone(21, 73 + i * 7, 7, 7, 1); p.stone(42, 73 + i * 7, 7, 7, 1)
    for i in range(3): p.stone(20 + i * 10, 67, 10, 7, i % 2)
    p.box(28, 74, 14, 20, INK); p.box(29, 82, 12, 12, LIT[2]); p.box(30, 85, 10, 9, LIT[1]); p.box(31, 88, 7, 6, LIT[0]); p.box(33, 79, 3, 4, LIT[2]); p.box(37, 81, 2, 3, LIT[1])
    for i in range(4): p.stone(18 + i * 8, 94, 9, 5, i % 2)
    for q in (73, 118): pole(p, q, 40, 40, 3)
    p.box(68, 76, 42, 14, WOOD[3]); p.beam(68, 74, 42, 4); p.box(70, 86, 38, 2, WOOD[2])                    # верстак
    for q, c, h in ((84, LIT, 8), (91, TEAL, 11), (98, BLUE, 7)): p.box(q, 74 - h + 3, 6, h - 3, c[1]); p.box(q, 74 - h + 3, 1, h - 3, c[0]); p.box(q + 5, 74 - h + 3, 1, h - 3, c[2]); p.box(q + 2, 74 - h, 2, 3, c[1])
    for i in range(4): q = 67 + i * 4; p.box(q, 72 - i, 6, 21, TEAL[1]); p.box(q, 72 - i, 1, 21, TEAL[0]); p.box(q, 72 - i, 6, 1, TEAL[0]); p.box(q + 5, 73 - i, 1, 20, TEAL[2]); p.box(q + 2, 76, 1, 5, TEAL[0])       # листы стекла на ребре
    p.beam(65, 92, 24, 3)
    for i in range(3): limb(p, [(101 + i * 4, 66), (102 + i * 3, 80), (103 + i * 2, 94)], 2, 2, STONE[1:])
    awning(p, 62, 57, 50, 30, 3, BLUE, 4, 6)
    for q in (63, 109): pole(p, q, 58, 38, 3)
    return p, ((0, 999),)


ALL = {f.__name__: f for f in (guild_tower, sky_tower, sluice_wheel, port_crane, quarry_crane, dune_house, glassworks)}
if __name__ == "__main__": save(ALL, sys.argv[1:])

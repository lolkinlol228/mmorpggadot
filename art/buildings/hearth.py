"""Литейная той же рукой, что дома (homes.py): воздуховод, мехи, домны, штольня, желоба, прессы, ворота ямы.
python art/buildings/hearth.py [имя…]. Размер кадра, подошва и устья прежние: по ним ходят металл и боёк."""
import math
import sys

from PIL import Image

from far import RED, limb, wheel
from gear import ALLBARE, BRASS, chain, disc, tub
from homes import INK, OUT, RIGHT, STONE, UP, WOOD, Pic, hx, rnd
from lands import GOLD, LIT, save
from rocks import crag
from things import block
from works import COPPER, cast

BRICK, SOOT = hx("a8694f", "8a5040", "6c3e36", "4b2e2e", "2e2228"), hx("7a706a", "5e5552", "463f40", "302b2e", "201d22")
IRON, PLAT = hx("a3a8ad", "7c828a", "5a616b", "3f454f", "2b2f38"), hx("eef2f0", "c4ced2", "93a0aa", "5f6c78", "3d4652")
HOT, LEATHER = hx("fff0b0", "ffc850", "f08a34", "c85424", "7c2c20"), hx("a8734c", "80533a", "5f3d30", "432c28")
ORE, COAL = hx("cc8a5c", "a2603f", "77412f", "4c2b27", "2d1e20"), hx("6c6a78", "464452", "302f3a", "211f29", "15141b")
BRONZE = hx("d0a468", "a67c48", "7d5a38", "563d2c", "33271f")


def brick(p, x, y, w, h, seed=0, c=BRICK):
    """Кирпич вперевязку: ряд в пять точек, шов тёмный."""
    p.box(x, y, w, h, c[3])
    for r in range((h + 4) // 5):
        q, hh = x - r % 2 * 5, min(4, h - r * 5)
        while q < x + w:
            a, b = max(q, x), min(q + 9, x + w); t = 1 + (rnd(q, r, seed) > .6)
            if b > a: p.box(a, y + r * 5, b - a, hh, c[t]); p.box(a, y + r * 5, (b - a) * (rnd(q, r, seed + 1) > .35), 1, c[t - 1])
            q += 10


def flank(p, x, foot, tall, deep, c=BRICK):
    """Боковая стена в тени, уходит вглубь."""
    for i in range(round(RIGHT * deep) + 1):
        for z in range(tall): p.box(x + i, foot - round(i * UP / RIGHT) - z, 1, 1, c[4 if z % 5 == 4 or (i + z // 5 * 3) % 6 == 5 else 3])


def drum(p, cx, top, bot, a, b, bow, sooty=0):
    """Круглая кирпичная кладка: к краям кирпичи уже, верх закопчён на sooty рядов."""
    for y in range(top, bot + 1):
        r, j = divmod(y - top, 5); w = a + (b - a) * (y - top) / (bot - top)
        for X in range(round(-w), round(w) + 1):
            u = X / (w + .5); d = round(math.sqrt(1 - u * u) * bow) - bow; v = math.asin(u) * 28 + r % 2 * 5 + 200; k = int(v // 10)
            t = (0 if u < -.35 else 1 if u < .3 else 2 if u < .72 else 3) + (rnd(k, r, 5) > .6); c = SOOT if r < sooty - (rnd(k, 3) > .5) * 2 else BRICK
            p.box(cx + X, y + d, 1, 1, c[4 if j == 4 or v % 10 < 1 else min(3, max(1, t) - (j == 0 and u < .5))])


def hood(p, cx, foot, r, tall, fill):
    """Арка из тёсаного камня: проём, клинья свода, косяки. tall — высота прямой части."""
    for y in range(-r, tall + 1): w = r if y >= 0 else round(math.sqrt(r * r - y * y)); p.box(cx - w, foot - tall + y, w * 2 + 1, 1, fill)
    for k in range(9):
        a = math.pi * (k + .5) / 9; x, y = cx + math.cos(a) * (r + 2), foot - tall - math.sin(a) * (r + 2); p.stone(round(x) - 2, round(y) - 2, 5, 5, 1 if k % 2 else 0)
    for z in range(tall // 6 + 1):
        for x in (cx - r - 4, cx + r): p.stone(x, foot - tall + z * 6, 5, 6, z % 2)


def rock(p, x, y, w, h, c, t=1):
    """Кусок породы: светлый верх слева, тёмный низ справа."""
    for j in range(h):
        k = (j in (0, h - 1)) + (j == 0 and w > 6); p.box(x + k, y + j, w - 2 * k, 1, c[max(0, t - 1) if j < h // 3 else t if j < h * .7 else t + 1]); p.box(x + w - 1 - k, y + j, 1, 1, c[t + 2])


def bar(p, x, y, w, h, c=IRON):
    """Чугунный брус лицом к зрителю."""
    p.box(x, y, w, h, c[2]); p.box(x, y, w, 1, c[0])
    if h > w: p.box(x, y, 1, h, c[1]); p.box(x + w - 1, y, 1, h, c[4])
    p.box(x, y + h - 1, w, 1, c[4])


def bolt(p, x, y): p.box(x, y, 3, 3, GOLD[2]); p.box(x, y, 2, 2, GOLD[0])


def handwheel(p, cx, cy, r):
    p.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=RED[2], width=3); p.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=RED[1], width=2); p.d.arc((cx - r, cy - r, cx + r, cy + r), 150, 300, fill=RED[0])
    for a in range(3): t = a * math.pi / 3 + .3; p.d.line((cx - math.cos(t) * (r - 2), cy - math.sin(t) * (r - 2), cx + math.cos(t) * (r - 2), cy + math.sin(t) * (r - 2)), fill=IRON[1])
    p.box(cx - 1, cy - 1, 3, 3, IRON[0])


def barrel(p, cx, cy, r, n, dx, dy, thin, c, seam=0):
    """Труба или колокол на боку: круги от дальнего к ближнему, свет сверху слева."""
    for i in range(n, -1, -1):
        X, Y, q = cx + i * dx, cy + i * dy, r - i * thin
        for y in range(round(Y - q), round(Y + q) + 1):
            w = math.sqrt(max(0, q * q - (y - Y) ** 2)); v = (y - Y) / q
            for x in range(round(X - w), round(X + w) + 1):
                lit = -(x - X) / q * .35 - v; p.box(x, y, 1, 1, c[min(4, (0 if lit > .85 else 1 if lit > .35 else 2 if lit > -.3 else 3) + (seam > 0 and i % seam == 0))])


def wind_duct():
    """Воздуховод: каменная труба выше человека. По ней ветер мельниц шёл к горнам, теперь по ней ходят люди."""
    p = Pic(108, 96); cx, cy = 52, 42
    barrel(p, cx, cy, 35, 14, .9, -.45, 0, STONE, 7)
    for y in range(cy - 36, cy + 37):                                       # устье: клинья кладки в два тона
        for x in range(cx - 36, cx + 37):
            d = math.hypot(x - cx, y - cy)
            if d > 36: continue
            a = (math.atan2(y - cy, x - cx) / math.pi + 1) * 9; f = a % 1; lit = -(x - cx) / 36 * .5 - (y - cy) / 36 * .8
            if d > 25: t = (0 if lit > .45 else 1 if lit > -.2 else 2) + (rnd(int(a), 4) > .55); p.box(x, y, 1, 1, STONE[4 if d < 26.2 else 3 if f < .07 or d > 35 and lit < 0 else min(3, t)])
            else: p.box(x, y, 1, 1, STONE[4] if (x - cx - 4) ** 2 + (y - cy + 4) ** 2 > 21 ** 2 and f > .12 else INK)
    for x in (5, 79): block(p, x, 84, 20, 24, 10, 1); p.box(x - 1, 58, 22, 4, STONE[0]); p.box(x - 1, 61, 22, 1, STONE[3])
    for i in range(4): p.box(30 - i, 68 + i * 5, 45 + i * 2, 5, STONE[1]); p.box(30 - i, 68 + i * 5, 45 + i * 2, 2, STONE[0]); p.box(30 - i, 72 + i * 5, 45 + i * 2, 1, STONE[3])
    p.box(38, 5, 29, 9, STONE[3]); p.box(37, 4, 29, 9, STONE[1]); p.box(37, 4, 29, 1, STONE[0])
    for x in (40, 49, 58): p.box(x, 6, 5, 5, GOLD[1]); p.box(x, 6, 5, 1, GOLD[0]); p.box(x + 4, 7, 1, 4, GOLD[2])        # клейма трёх мастеров
    return p, ALLBARE


def bellows(k=.15):
    """Мехи: две кожаные гармони в деревянной раме качают воздух в медную трубу. k — насколько сжата левая."""
    p = Pic(134, 84); block(p, 3, 74, 98, 7, 14, 1)
    p.box(16, 62, 100, 6, COPPER[2]); p.box(16, 62, 100, 2, COPPER[0]); p.box(16, 67, 100, 1, COPPER[4])
    tops = []
    for x, q in ((12, k), (58, 1 - k)):
        h = round(15 + 14 * (1 - q)); y = 65 - h; tops.append(y)
        p.box(x - 4, 26, 2, 34, WOOD[3]); p.box(x + 36, 26, 2, 34, WOOD[3])
        for i in range(4):
            a, b = y + round(h * i / 4), y + round(h * (i + 1) / 4)
            for j in range(a, b): e = 2 if j in (a, b - 1) else 0; p.box(x + 2 + e, j, 32 - e * 2, 1, LEATHER[3 if j == b - 1 else 0 if j == a + 1 else 1 if j < (a + b) / 2 else 2]); p.box(x + 28 - e, j, 6, 1, LEATHER[3 if j > a + 1 else 2])
        p.box(x + 17, 14, 3, y - 14, IRON[1]); p.box(x + 19, 14, 1, y - 14, IRON[3])
        p.beam(x, y - 4, 36, 4); p.beam(x, 65, 36, 4); p.box(x + 14, y - 6, 9, 3, IRON[2]); p.box(x + 14, y - 6, 8, 1, IRON[0])
    p.post(51, 10, 60, 5)
    for x in (8, 48, 54, 94): p.post(x, 24, 48, 5)
    for x in (6, 52): p.beam(x, 21, 49, 4)
    a, b = ((q - 39) * .35 for q in tops); limb(p, [(22, 12 + a), (53, 12), (84, 12 + b)], 6, 6); p.box(50, 9, 7, 7, IRON[2]); p.box(50, 9, 6, 1, IRON[0]); p.box(52, 11, 3, 3, GOLD[0])
    tub(p, 120, 42, 74, 8, 8, COPPER, 3)
    for y in (44, 58, 72): tub(p, 120, y, y + 2, 9, 9, GOLD, 3)
    disc(p, 120, 39, 8, 3, COPPER[1]); disc(p, 120, 39, 6, 2, INK); return p, ALLBARE


def furnace(lit):
    """Домна: круглая кирпичная башня в железных обручах. Сверху сыплют руду с рельсов, снизу через арку выпускают металл."""
    p = Pic(104, 146); cx = 52
    drum(p, cx, 22, 124, 22, 31, 8, 7)
    for x, s in ((14, 1), (90, -1)):                                         # медные фурмы от мехов
        for i in range(15): X = x + s * i; p.box(X, 86, 1, 9, COPPER[1]); p.box(X, 86, 1, 2, COPPER[0]); p.box(X, 93, 1, 2, COPPER[3])
        p.box(x + s * 14 - 1, 84, 4, 13, GOLD[1]); p.box(x + s * 14 - 1, 84, 4, 1, GOLD[0]); p.box(x + s * 14 - 1, 96, 4, 1, GOLD[2])
        tub(p, x, 88, 124, 6, 6, COPPER, 2); disc(p, x, 87, 6, 2, COPPER[0]); tub(p, x, 98, 100, 7, 7, GOLD, 2); tub(p, x, 121, 125, 8, 8, IRON, 2)
    for y in (48, 76): w = 23 + (y - 22) / 102 * 9; tub(p, cx, y, y + 3, w, w, IRON, 8); [p.box(round(cx + math.sin(a) * w), y + round(math.cos(a) * 8) - 7, 2, 2, IRON[0]) for a in (-1, -.5, 0, .5, 1)]
    tub(p, cx, 21, 26, 26, 26, STONE, 8); disc(p, cx, 13, 26, 8, STONE[1]); p.d.arc((cx - 26, 5, cx + 26, 21), 150, 300, fill=STONE[0], width=2); disc(p, cx, 13, 21, 6, STONE[3])
    if lit: disc(p, cx, 14, 20, 5, HOT[3]); disc(p, cx, 14, 18, 4, HOT[2]); disc(p, cx - 1, 14, 14, 3, HOT[1]); disc(p, cx - 3, 14, 8, 1, HOT[0])
    else: disc(p, cx, 14, 20, 5, INK); [rock(p, x, y, 7, 5, COAL) for x, y in ((38, 13), (46, 12), (55, 13), (61, 11), (50, 14))]
    for i in range(6): p.box(33 + i // 3, 98 - i, 38, 1, STONE[0 if i < 5 else 2])                                                                  # предгорье с аркой
    brick(p, 34, 102, 36, 26, 3); p.box(32, 98, 40, 5, STONE[1]); p.box(32, 98, 40, 1, STONE[0]); p.box(32, 102, 40, 1, STONE[3]); [p.box(x, 99, 1, 3, STONE[3]) for x in (44, 57)]
    hood(p, cx, 127, 9, 12, HOT[3] if lit else INK)
    if lit:
        for y in range(110, 128): w = 8 if y > 114 else 5; p.box(cx - w + 1, y, w * 2 - 1, 1, HOT[2])
        for y in range(116, 128): p.box(cx - 6 + (y < 119), y, 13 - (y < 119) * 2, 1, HOT[1])
        p.box(cx - 3, 121, 7, 7, HOT[0])
    p.box(cx - 7, 126, 15, 10, IRON[2]); p.box(cx - 7, 126, 2, 10, IRON[0]); p.box(cx + 6, 126, 2, 10, IRON[3]); p.box(cx - 7, 135, 15, 1, IRON[4]); p.box(cx - 4, 126, 9, 9, HOT[1] if lit else COAL[3])
    if lit: p.box(cx - 2, 126, 4, 9, HOT[0])
    else:                                                                    # старая печь лопнула: трещина и осыпь
        way = [(60, 40), (56, 50), (62, 58), (57, 68), (64, 78), (61, 90)]
        for a, b in zip(way, way[1:]): p.d.line(a + b, fill=INK, width=3)
        p.d.line((57, 68, 49, 74), fill=INK, width=2); p.d.line((62, 58, 69, 63), fill=INK, width=2)
        for x, y, w, h in ((70, 120, 10, 6), (80, 123, 9, 6), (66, 126, 11, 6), (76, 128, 10, 6), (87, 128, 7, 5)): rock(p, x, y, w, h, BRICK)
    return p, ALLBARE


def adit():
    """Штольня: вход в рудник в самом склоне, крепь из брёвен, рельсы и фонарь."""
    p = Pic(120, 88)
    for x, y, w, h, s in ((26, 48, 40, 46, 3), (58, 50, 42, 44, 8), (6, 76, 36, 46, 5), (80, 76, 36, 48, 9), (2, 78, 22, 26, 2), (96, 78, 21, 28, 6)): crag(p, x, y, w, h, s, 1, SOOT)
    p.box(42, 26, 37, 52, INK); p.box(43, 71, 35, 7, SOOT[3])
    for i, y in enumerate((36, 44)): p.box(48 + i * 3, y, 25 - i * 6, 2, WOOD[4])                                       # крепь дальше в глубине
    for y in range(72, 86, 5): p.beam(44 - (y - 72) // 4, y, 33 + (y - 72) // 2, 3)
    for x, d in ((52, -1), (67, 1)): [p.box(x + d * (y - 66) // 6, y, 2, 1, IRON[0 if d < 0 else 1]) for y in range(66, 86)]
    limb(p, [(44, 40), (49, 33), (55, 28)], 4, 4); limb(p, [(77, 40), (72, 33), (66, 28)], 4, 4)
    p.post(36, 24, 55, 7); p.post(78, 24, 55, 7); p.beam(34, 13, 53, 6); p.beam(29, 19, 63, 8)
    for x in (31, 87): p.box(x, 21, 2, 2, IRON[0])
    p.box(53, 18, 15, 10, GOLD[2]); p.box(53, 18, 15, 9, GOLD[1]); p.box(53, 18, 15, 1, GOLD[0]); p.d.line((57, 25, 63, 20), fill=INK); p.d.line((57, 20, 63, 25), fill=INK)
    p.box(86, 31, 8, 2, IRON[2]); p.box(91, 33, 1, 3, IRON[1]); p.box(88, 36, 7, 9, IRON[3]); p.box(89, 37, 5, 7, LIT[1]); p.box(90, 38, 3, 4, LIT[0]); p.box(89, 35, 5, 1, IRON[0])
    return p, ALLBARE


def heap(c):
    """Куча: руда или уголь, в ней лопата."""
    p = Pic(84, 56)
    for r in range(5):                                                       # глыбы с гранями, от верхних дальних к нижним ближним
        foot, half, n = 23 + r * 6, 4 + r * 6, 1 + r + (r > 2)
        for i in range(n): w = 15 + int(rnd(i, r, 3) * 7); x = 40 + (0 if n < 2 else round(half * (2 * i / (n - 1) - 1))) + int(rnd(r, i, 2) * 5) - 2; crag(p, x - w // 2, foot + int(rnd(i, r, 4) * 3), w, 12 + int(rnd(r, i, 6) * 5), r * 9 + i, 0, c)
    limb(p, [(65, 4), (59, 16), (53, 28)], 3, 3); p.beam(61, 2, 9, 3); p.box(48, 26, 8, 8, IRON[1]); p.box(48, 26, 8, 1, IRON[0]); p.box(55, 27, 1, 7, IRON[3]); p.box(50, 34, 5, 2, IRON[2])
    return p, ALLBARE


def ore_cart():
    """Вагонетка с рудой: чугунный кузов на четырёх колёсах."""
    p = Pic(56, 46)
    for x, y, w in ((9, 5, 9), (17, 2, 10), (26, 4, 9), (33, 7, 8), (5, 8, 8), (13, 8, 10), (23, 8, 10)): rock(p, x, y, w, 8, ORE)
    for i in range(6): p.box(40 + i, 14 - i, 1, 17, IRON[4])
    for y in range(14, 32): k = (y - 14) // 5; p.box(4 + k, y, 36 - k * 2, 1, IRON[2 if y < 28 else 3])
    p.box(2, 12, 40, 4, IRON[1]); p.box(2, 12, 40, 1, IRON[0]); p.box(2, 15, 40, 1, IRON[4])
    for x in (9, 21, 33): p.box(x, 16, 3, 14, IRON[1]); p.box(x + 2, 16, 1, 14, IRON[4]); p.box(x, 18, 2, 2, GOLD[0]); p.box(x, 26, 2, 2, GOLD[0])
    p.box(6, 31, 34, 3, WOOD[3])
    for x in (13, 32): disc(p, x, 34, 5, 5, IRON[4]); disc(p, x, 34, 4, 4, IRON[1]); p.d.arc((x - 4, 30, x + 4, 38), 160, 300, fill=IRON[0]); disc(p, x, 34, 1, 1, INK)
    return p, ALLBARE


def gutter(q):
    """Поворотный желоб: чугунный лоток на круге и штурвал. q — куда смотрит устье: −1 влево, 1 вправо."""
    p = Pic(52, 44); cx = 25; tub(p, cx, 35, 38, 17, 17, IRON, 6); disc(p, cx, 30, 17, 6, IRON[1]); p.d.arc((cx - 17, 24, cx + 17, 36), 160, 300, fill=IRON[0]); disc(p, cx, 30, 13, 4, SOOT[3])
    for i in range(24): x, y = cx - q * 6 + q * i, 29 + i // 6; p.box(x, y - 5, 1, 10, IRON[0]); p.box(x, y - 4, 1, 8, COAL[3 if i > 1 else 1]); p.box(x, y + 4, 1, 3, IRON[3]); p.box(x, y + 4, 1, 1, IRON[1])
    x = cx + q * 18 - (q < 0) * 3; p.box(x, 27, 4, 13, GOLD[1]); p.box(x, 27, 4, 1, GOLD[0]); p.box(x + 3, 28, 1, 12, GOLD[2]); p.box(x, 30, 4, 6, COAL[3])
    x = cx - q * 12; bar(p, x - 1, 12, 4, 20); handwheel(p, x, 9, 7); return p, ALLBARE


def tap_bell():
    """Колокольчик и ломик у лётки: ими выпускают металл."""
    p = Pic(44, 44); p.stone(11, 31, 18, 8, 1); p.post(18, 6, 28, 5); p.beam(15, 5, 22, 4); limb(p, [(22, 16), (26, 12), (29, 9)], 2, 2); p.box(33, 9, 1, 4, IRON[1]); cast(p, 33, 14, 5, BRASS + WOOD[4:])
    limb(p, [(7, 37), (11, 22), (15, 8)], 2, 2, IRON); return p, ALLBARE


def press():
    """Пресс: чугунная рама и плита вровень с полом. Сам боёк рисуется отдельно, он ходит вверх и вниз."""
    p = Pic(112, 134)
    for i in range(20): x = 24 + i // 4; p.box(x, 119 - i, 52, 1, IRON[1]); p.box(x + 3, 119 - i, 46, 1 if 2 < i < 17 else 0, SOOT[1]); p.box(x + 51, 119 - i, 1, 1, IRON[3])
    p.box(24, 100, 0, 0, INK); p.box(24, 120, 52, 2, IRON[3]); [p.box(34 + i * 9, 104 + i % 2 * 7, 6, 1, SOOT[2]) for i in range(4)]
    for x in (8, 72): block(p, x, 107, 21, 13, 8, 1)
    for x in (13, 77): bar(p, x, 22, 11, 76); p.box(x + 4, 24, 4, 73, SOOT[2]); p.box(x + 4, 24, 1, 73, SOOT[4]); [bolt(p, x + 4, y) for y in (34, 52, 70, 88)]
    for i in range(6): p.box(7 + i // 2, 11 - i, 87, 1, IRON[0 if i else 1])
    p.box(94, 8, 3, 18, IRON[4]); bar(p, 7, 11, 87, 16); p.box(12, 16, 77, 6, SOOT[2]); p.box(12, 16, 77, 1, SOOT[4]); [bolt(p, x, 17) for x in (14, 28, 70, 84)]
    p.box(60, 3, 30, 5, COPPER[1]); p.box(60, 3, 30, 1, COPPER[0]); p.box(60, 7, 30, 1, COPPER[3]); tub(p, 50, 5, 18, 13, 13, COPPER, 4); tub(p, 50, 6, 8, 14, 14, GOLD, 4); tub(p, 50, 17, 19, 14, 14, GOLD, 4)
    return p, ALLBARE


def press_ram():
    """Боёк пресса на толстом штоке."""
    p = Pic(72, 96)
    for i in range(12): p.box(6 + i // 2, 73 - i, 49, 1, IRON[1 if i < 11 else 2])
    for i in range(6): p.box(55 + i, 72 - i * 2, 1, 16, IRON[4])
    p.box(25, 4, 11, 65, PLAT[1]); p.box(26, 4, 3, 65, PLAT[0]); p.box(32, 4, 2, 65, PLAT[2]); p.box(34, 4, 2, 65, PLAT[3]); tub(p, 30, 67, 70, 8, 8, GOLD, 2)
    bar(p, 6, 73, 49, 16); p.box(6, 85, 49, 4, SOOT[3]); p.box(15, 77, 31, 5, IRON[3]); p.box(15, 81, 31, 1, IRON[1]); [bolt(p, x, 77) for x in (9, 49)]
    return p, ALLBARE


def pit_gate(open_):
    """Ворота ямы: решётка на цепях. Сбоку чаша под противовес: ляжет груз, решётка поднимется."""
    p = Pic(146, 104); top, low = (26, 44) if open_ else (38, 90)
    for x in (30, 78): chain(p, (x, 20), (x, top + 2))
    for y in ((40,) if open_ else (42, 62, 82)): p.box(24, y, 76, 3, IRON[3]); p.box(24, y, 76, 1, IRON[1])
    for i in range(9): x = 27 + i * 8; p.box(x, top, 3, low - top, IRON[1]); p.box(x, top, 1, low - top, IRON[0]); p.box(x + 2, top, 1, low - top, IRON[4]); p.box(x + 1, low, 1, 2, IRON[2])
    for x in (6, 98): flank(p, x + 18, 92, 62, 20); brick(p, x, 32, 18, 60, x); p.box(x - 2, 27, 24, 5, STONE[1]); p.box(x - 2, 27, 24, 1, STONE[0]); p.box(x - 2, 31, 24, 1, STONE[3]); p.stone(x - 1, 86, 20, 7, 1)
    for i in range(5): p.box(5 + i // 2, 10 - i, 116, 1, IRON[0 if i else 1])
    bar(p, 5, 11, 116, 15); p.box(9, 23, 108, 1, IRON[3])
    for x in (30, 78): wheel(p, x, 16, 8)
    y = 72 if open_ else 38; bar(p, 119, 13, 14, 5); chain(p, (128, 17), (119, y)); chain(p, (128, 17), (137, y))
    if open_: tub(p, 128, y - 9, y + 4, 8, 8, BRONZE, 2); disc(p, 128, y - 10, 8, 2, BRONZE[0]); p.box(126, y - 14, 5, 4, IRON[1])
    for j in range(7): w = (12, 12, 11, 10, 9, 7, 4)[j]; p.box(128 - w, y + j, w * 2 + 1, 1, GOLD[0 if j < 1 else 1 if j < 4 else 2])
    return p, ALLBARE


ALL = {f.__name__: f for f in (wind_duct, bellows, adit, ore_cart, tap_bell, press, press_ram)}
ALL |= {"furnace_lit": lambda: furnace(1), "furnace_dead": lambda: furnace(0), "ore_heap": lambda: heap(ORE), "coal_heap": lambda: heap(COAL), "gutter_l": lambda: gutter(-1), "gutter_r": lambda: gutter(1),
        "pit_gate": lambda: pit_gate(0), "pit_gate_open": lambda: pit_gate(1)}
if __name__ == "__main__":
    save(ALL, sys.argv[1:])
    (OUT / "press_ram_shadow.png").unlink(missing_ok=True)                   # боёк висит в раме, тени на земле у него нет
    if "bellows" in (sys.argv[1:] or ALL):                                   # шесть кадров: одна гармонь вниз, другая вверх
        strip = Image.new("RGBA", (134 * 6, 84))
        for n in range(6): strip.paste(bellows(.5 + .5 * math.cos(n * math.pi / 3))[0].finish(ALLBARE).im, (n * 134, 0))
        strip.save(OUT / "bellows_work.png", optimize=True)

"""Предметы дальних земель той же рукой, что дома и деревья: каменная птица, берлога, вывернутый корень, повозки обоза, навесы.
python art/buildings/far.py. Размер и точка опоры прежние, меняется только рисунок."""
import math

from PIL import Image

from homes import DARK, INK, OUT, RIGHT, ROOFS, STONE, UP, WOOD, Pic, dim, hx, rnd, shade, slope
from things import LEAF, block

EARTH, CLOTH = hx("7a5a44", "644838", "50392f", "3d2d29", "2b2a24"), hx("d8cdaf", "bfb08f", "a08f73", "7d6d58", "5a4d42")
RED, BLUE, RUST = hx("a4574b", "8a4340", "6d3436", "4d272c"), hx("6f93a0", "567786", "425e6d", "2f4552"), hx("bb7550", "9c5a40", "7b4535", "57312b")
SAND, GLASS = hx("d9b87c", "c39c62", "9a7648"), hx("dff5e6", "9fd4c4", "5d9c98")


def lump(p, cx, cy, rx, ry, c, seed=0, foot=999, rough=.3):
    """Округлая масса: свет слева сверху, тон ложится пятнами в три точки."""
    for y in range(int(cy - ry), min(foot, int(cy + ry) + 1)):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            u, v = (x - cx) / rx, (y - cy) / ry
            if u * u + v * v > 1 or not (0 <= x < p.w and 0 <= y < p.h): continue
            lit = -u * .55 - v * .8 + (rnd(x // 3, y // 2, seed) - .5) * rough
            p.im.putpixel((x, y), c[0 if lit > .55 else 1 if lit > .05 else 2 if lit > -.5 else 3])


def limb(p, pts, a, b, c=WOOD):
    """Корень или ветка: сужается от a к b, сверху свет, снизу тень."""
    n = 40; pts = [pts[0]] + pts + [pts[-1]]; way = []
    for i in range(1, len(pts) - 2):                                        # плавная кривая через точки
        for k in range(n):
            t = k / n; q = [.5 * (2 * pts[i][j] + (pts[i + 1][j] - pts[i - 1][j]) * t + (2 * pts[i - 1][j] - 5 * pts[i][j] + 4 * pts[i + 1][j] - pts[i + 2][j]) * t * t + (3 * pts[i][j] - pts[i - 1][j] - 3 * pts[i + 1][j] + pts[i + 2][j]) * t ** 3) for j in (0, 1)]; way.append(q)
    for tone, dx, dy, k in ((3, 1, 1, 0), (2, 0, 0, 0), (1, -.5, -.5, -1.4), (0, -.8, -.8, -2.6)):
        for i, (x, y) in enumerate(way):
            w = a + (b - a) * i / len(way) + k
            if w > .5 and not (tone == 0 and i // 9 % 3 == 1): p.box(round(x + dx - w / 2), round(y + dy - w / 2), max(1, round(w)), max(1, round(w)), c[tone])


def bird():
    """Каменная птица: мастера успели высечь голову и крыло, хвост остался глыбой. На блоке лежат молоток и зубило."""
    p = Pic(84, 76); foot = 62
    for x in (16, 34, 54): p.box(x, foot - 2, 7, 5, WOOD[2]); p.box(x, foot - 2, 7, 1, WOOD[1]); p.box(x + 1, foot, 4, 2, WOOD[0])
    block(p, 13, foot - 2, 50, 16, 14, 1)
    y = foot - 24                                                           # птица стоит на плите
    block(p, 42, y, 15, 15, 7, 1)                                           # нетронутая глыба вместо хвоста
    for i in range(4): p.box(41 + i * 3, y - 20 + i * 2, 6, 5, STONE[2 - i % 2])
    lump(p, 35, y - 11, 11, 13, STONE, 5, y + 1, .2)
    for r in range(4):                                                      # крыло рядами перьев
        for i in range(5 - r // 2):
            a, b = 32 + i * 4 + r, y - 17 + r * 5; p.box(a, b, 4, 5, STONE[1 + (r + i) % 2]); p.box(a, b, 3, 1, STONE[0]); p.box(a + 1, b + 4, 3, 1, STONE[3]); p.box(a + 3, b + 1, 1, 3, STONE[3])
    lump(p, 29, y - 25, 7, 6.5, STONE, 7, 99, .15); p.box(25, y - 21, 9, 4, STONE[1]); p.box(25, y - 18, 9, 1, STONE[3])
    for i, w in enumerate((5, 7, 6, 3)): p.box(23 - w + 1 + (i > 2), y - 27 + i, w, 1, STONE[0 if i < 1 else 1 if i < 3 else 3])      # клюв крючком
    p.box(17, y - 25, 2, 4, STONE[2]); p.box(26, y - 27, 3, 2, INK); p.box(25, y - 29, 6, 1, STONE[3]); p.box(26, y - 27, 1, 1, STONE[0])
    for x in (30, 36): p.box(x, y - 1, 5, 3, STONE[1]); p.box(x, y + 1, 5, 1, STONE[3]); p.box(x + 1, y - 1, 1, 3, STONE[3]); p.box(x + 3, y - 1, 1, 3, STONE[3])
    p.box(17, foot - 24, 8, 2, WOOD[1]); p.box(24, foot - 26, 3, 5, STONE[2]); p.box(24, foot - 26, 3, 1, STONE[0])      # молоток
    p.stone(5, foot - 6, 9, 7, 1); p.stone(62, foot - 5, 8, 6, 1); p.stone(68, foot - 2, 5, 4, 0)
    return p


def den():
    """Берлога: холм под старым пнём, лаз между корнями выложен камнем, у входа обглоданные кости."""
    p = Pic(88, 66); foot = 61
    lump(p, 44, 60, 40, 45, EARTH, 3, foot, .5)
    for i in range(90):                                                     # мох и трава по склону, гуще сверху
        a = math.pi * rnd(i, 1); r = .62 + rnd(i, 2) * .36; x, y = round(44 + math.cos(a) * 39 * r), round(60 - math.sin(a) * 44 * r)
        if rnd(i, 3) < .35 + math.sin(a) * .5: p.box(x - 3, y, 7, 2, LEAF[2]); p.box(x - 3, y - 1, 5, 2, LEAF[1]); p.box(x - 2, y - 2, 3, 1, LEAF[0])
    for y in range(32, foot):                                               # лаз: свод, внутри чем глубже, тем темнее
        w = 15 * math.sqrt(max(0, 1 - ((foot - y) / 29) ** 2)); p.box(round(45 - w - 2), y, round(w * 2 + 4), 1, EARTH[4]); p.box(round(45 - w), y, round(w * 2), 1, INK)
        if y > 52: p.box(round(45 - w + 3), y, round(w * 2 - 6), 1, EARTH[4])
    for a in range(9):                                                      # камни вокруг лаза
        t = math.pi * (a + .5) / 9; x, y = 45 + math.cos(t) * 18, 59 - math.sin(t) * 28; p.stone(round(x) - 4, round(y) - 3, 8 + a % 2, 7 - a % 2, 1 + (a % 3 == 0))
    for pts, w in (([(39, 14), (30, 24), (24, 38), (19, 50), (10, 60)], 6), ([(51, 14), (59, 24), (66, 40), (69, 50), (78, 60)], 6), ([(43, 14), (41, 24), (36, 32), (37, 41)], 4), ([(48, 14), (52, 24), (53, 34)], 4)): limb(p, pts, w, 2)
    for x in range(36, 55):                                                 # пень
        p.box(x, 5 + (rnd(x // 3, 5) > .5), 1, 13, WOOD[1 if x < 41 else 2 if x < 50 else 3])
        if rnd(x, 8) > .7: p.box(x, 9, 1, 7, WOOD[3])
    p.box(36, 5, 19, 3, WOOD[0]); p.box(38, 4, 15, 2, WOOD[0]); p.box(41, 5, 9, 1, WOOD[1]); p.box(44, 6, 4, 1, WOOD[2]); p.box(52, 1, 2, 5, WOOD[2]); p.box(51, 3, 1, 3, WOOD[1])
    for x, y in ((27, 58), (55, 59)): p.box(x, y, 7, 1, CLOTH[0]); p.box(x - 1, y - 1, 2, 3, CLOTH[0]); p.box(x + 6, y - 1, 2, 3, CLOTH[1])
    return p


def root(k):
    """Вывернутый корень над ямой. k = 1 — яма раскопана и пуста, рядом брошен мешок."""
    p = Pic(64, 48); lump(p, 32, 39, 29, 7, EARTH, 6, 46, .5)
    for y in range(33, 45):
        w = 17 * math.sqrt(max(0, 1 - ((y - 38.5) / 6) ** 2)); p.box(round(32 - w), y, round(w * 2), 1, INK if y < 41 else EARTH[4])
    for pts, w in (([(28, 18), (24, 26), (22, 34), (25, 39)], 4), ([(37, 18), (41, 27), (40, 38)], 4), ([(28, 16), (19, 20), (13, 29), (5, 40)], 6), ([(38, 16), (47, 21), (51, 30), (59, 40)], 6), ([(33, 18), (34, 27), (31, 34)], 3)): limb(p, pts, w, 2)
    for x in range(24, 43):
        top = 4 + int(rnd(x // 3, 9) * 6); p.box(x, top, 1, 20 - top, WOOD[1 if x < 29 else 2 if x < 38 else 3]); p.box(x, top, 1, 1, WOOD[0])
        if rnd(x, 4) > .66: p.box(x, top + 3, 1, 14 - top, WOOD[3])
    for x, y in ((20, 11), (26, 8), (23, 14)): lump(p, x, y, 5, 3.4, LEAF, x)
    for x in (9, 50): p.box(x, 38, 6, 2, LEAF[1]); p.box(x + 1, 37, 3, 1, LEAF[0])
    if k:
        for x, y in ((14, 42), (20, 44), (39, 44)): p.box(x, y, 5, 2, EARTH[0]); p.box(x + 1, y - 1, 3, 1, EARTH[0])
        lump(p, 49, 40, 6, 5, CLOTH[1:], 2); p.box(46, 34, 5, 2, CLOTH[2]); p.box(45, 36, 7, 1, WOOD[2])
    return p


def wheel(p, cx, cy, r=9):
    """Колесо: обод в два тона, шесть спиц, ступица с железом."""
    p.d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=WOOD[3], width=3); p.d.ellipse((cx - r, cy - r, cx + r - 1, cy + r - 1), outline=WOOD[2], width=2); p.d.arc((cx - r, cy - r, cx + r - 1, cy + r - 1), 165, 290, fill=WOOD[0])
    for k in range(6):
        a = math.pi * k / 3 + .26; p.d.line((cx, cy, cx + math.cos(a) * (r - 2), cy + math.sin(a) * (r - 2)), fill=WOOD[2 if k in (3, 4) else 3], width=2)
    p.box(cx - 2, cy - 2, 5, 5, WOOD[1]); p.box(cx - 1, cy - 1, 3, 3, STONE[1]); p.box(cx - 1, cy - 1, 2, 1, STONE[0])


def body(p, x, foot, w=54):
    """Кузов: борт из двух досок с железными скобами, торец в тени."""
    y = foot - 27
    for i in range(6): p.box(x + w + i, y - round(i * 1.9), 1, 15, WOOD[3 if i % 3 else 4])
    p.box(x, y, w, 15, WOOD[2])
    for r in (0, 7):
        p.box(x, y + r, w, 1, WOOD[0 if r == 0 else 1]); p.box(x, y + r + 6, w, 1, WOOD[4])
        for i in range(9): p.box(x + 2 + int(rnd(i, r) * (w - 10)), y + r + 2 + i % 4, 4 + i % 4, 1, WOOD[1 if i % 2 else 3])
    for q in (x, x + 17, x + 35, x + w - 3): p.box(q, y - 3, 3, 19, WOOD[1]); p.box(q, y - 3, 1, 19, WOOD[0]); p.box(q + 2, y - 2, 1, 18, WOOD[3]); p.box(q + 1, y + 3, 1, 1, STONE[0]); p.box(q + 1, y + 11, 1, 1, STONE[0])
    p.box(x + 2, y + 15, w - 2, 3, WOOD[4])
    return y


def canvas(p, x, y, w, h, a=0, b=1):
    """Парусина на дугах: между дугами провисает, к низу темнее, снизу стянута верёвкой."""
    step = w / 3
    for X in range(int(w * a), int(w * b)):
        u = X % step / step; sag = round(math.sin(u * math.pi) * 2); skew = 3
        for z in range(h - sag):
            t = z / h; c = 0 if .1 < t < .42 and u > .12 else 1 if t < .62 else 2 if t < .88 else 3
            if t <= .1: c = 1
            if u < .07: c = 2
            elif u > .8 and c < 3: c += 1
            if rnd(X // 5, z // 3, 4) > .9 and 0 < c < 3: c += 1
            p.box(x + X + skew, y - h + sag + z, 1, 1, CLOTH[c])
        if X % 6 < 3: p.box(x + X + skew, y - 1, 1, 3, ROOFS["straw"][1])
    if b == 1:                                                              # задний проём
        for i in range(8):
            k = math.sin((i + 1) / 9 * math.pi * .5); p.box(x + w + 3 + i, y - h + 1 - round(k * 3) + i, 1, h - 2 - i, CLOTH[2] if i < 2 else INK if i < 6 else CLOTH[3])
        p.box(x + w + 3, y - h - 1, 5, 2, CLOTH[2])


def wagon(w=88, h=66, x=6, foot=58, cover=True, load=False, left=False):
    p = Pic(w, h)
    for q in (x + 13, x + 49): p.d.ellipse((q - 8, foot - 21, q + 8, foot - 5), outline=WOOD[4], width=2)      # дальние колёса
    if left:
        for y in (24, 16): limb(p, [(4, foot - y + 4), (x - 10, foot - y + 1), (x + 2, foot - y)], 3, 3)
    else: limb(p, [(x + 58, foot - 14), (x + 66, foot - 10), (x + 76, foot - 6)], 3, 3); p.box(x + 73, foot - 12, 2, 12, WOOD[1]); p.box(x + 75, foot - 12, 1, 12, WOOD[3])
    if load:
        for q, y, s in ((x + 5, foot - 26, 14), (x + 38, foot - 26, 13), (x + 21, foot - 26, 17)):
            p.box(q, y - s, s, s, WOOD[2]); p.box(q, y - s, s, 2, WOOD[0]); p.box(q, y - s, 2, s, WOOD[1]); p.box(q + s - 2, y - s, 2, s, WOOD[3]); p.box(q + 2, y - s // 2, s - 4, 1, WOOD[3])
            for i in range(s - 4): p.box(q + 2 + i, y - s + 2 + i, 2, 1, WOOD[1])
            for i in range(4): p.box(q + s + i, y - s - i, 1, s, WOOD[3]); p.box(q + i, y - s - i, s, 1, WOOD[1])
        lump(p, x + 33, foot - 30, 7, 7, CLOTH[1:], 3); p.box(x + 30, foot - 39, 6, 3, CLOTH[2]); p.box(x + 29, foot - 37, 8, 1, WOOD[3])
    y = body(p, x, foot)
    if cover: canvas(p, x - 2, y, 57, 25)
    for q in (x + 9, x + 45): wheel(p, q, foot - 8)
    return p


def broken(w, h, x, foot, down):
    """Кузов без половины парусины, осевший вправо на down точек: наклон целыми ступенями."""
    t = Pic(w, h); y = body(t, x, foot, 50)
    for q in (17, 33, 49): t.box(x + q, y - 18, 2, 18, WOOD[1]); t.box(x + q + 1, y - 18, 1, 18, WOOD[3])
    t.box(x + 17, y - 20, 34, 2, WOOD[2]); t.box(x + 17, y - 20, 34, 1, WOOD[0]); canvas(t, x - 3, y, 54, 23, 0, .46)
    for i in range(9): t.box(x + 18 + i, y - 19 + int(rnd(i, 6) * 5), 1, 9 - i + int(rnd(i, 3) * 8), CLOTH[2])
    p = Pic(w, h)
    for q in range(w):
        k = round(max(0, min(1, (q - x) / 56)) * down); p.im.alpha_composite(t.im.crop((q, 0, q + 1, h - k)), (q, k))
    return p


def wreck():
    """Разбитая повозка: осела на угол, колесо отлетело, парусина порвана, торчат голые дуги."""
    p = broken(92, 61, 10, 53, 10)
    wheel(p, 20, 48, 8)
    p.d.ellipse((62, 50, 88, 58), outline=WOOD[3], width=3); p.d.ellipse((62, 49, 88, 57), outline=WOOD[1], width=2)      # колесо плашмя
    for a, b in (((75, 54), (65, 53)), ((75, 54), (85, 54)), ((75, 54), (70, 50)), ((75, 54), (80, 57))): p.d.line((a, b), fill=WOOD[2], width=2)
    p.box(73, 52, 5, 4, STONE[1]); p.box(73, 52, 4, 1, STONE[0])
    p.box(38, 47, 12, 11, WOOD[2]); p.box(38, 47, 12, 1, WOOD[0]); p.box(38, 47, 1, 11, WOOD[1]); p.box(39, 52, 10, 1, WOOD[3]); p.box(49, 47, 1, 11, WOOD[3])
    p.box(4, 56, 12, 2, WOOD[1]); p.box(4, 57, 12, 1, WOOD[3])
    return p


def sunk():
    """Воз старой стоянки: по ступицы ушёл в песок, вокруг застыли стеклянные брызги."""
    p = broken(116, 62, 30, 56, 9); wheel(p, 41, 50, 9)
    p.d.ellipse((76, 44, 94, 62), outline=WOOD[3], width=3); p.d.arc((76, 44, 93, 61), 165, 290, fill=WOOD[0])
    low = lambda x: 52 + round(math.sin(x / 9) * 1.6 + math.sin(x / 23) * 1.4)
    for x in range(116): p.box(x, low(x), 1, 62 - low(x), (0, 0, 0, 0))
    for x in range(26, 98): h = 1 + int(3.5 * math.sin((x - 26) / 72 * math.pi) * (.6 + .4 * rnd(x // 6, 3))); p.box(x, low(x) - h, 1, h + 2, SAND[1]); p.box(x, low(x) - h, 1, 1, SAND[0]); p.box(x, low(x) + 1, 1, 1, SAND[2])
    for x, h, w in ((14, 15, 5), (20, 9, 4), (100, 12, 5), (106, 7, 4), (64, 8, 4)):
        for i in range(h): k = max(1, round(w * (1 - i / h))); p.box(x - k // 2, 53 - i, k, 1, GLASS[2]); p.box(x - k // 2, 53 - i, max(1, k // 2), 1, GLASS[1]); p.box(x - k // 2, 53 - i, 1, 1, GLASS[0] if i % 5 else GLASS[1])
    return p


def awning(p, x, y, w, deep, rise, dye, drop=7, step=9):
    """Полотняный навес: полосы идут вглубь, ткань провисает между жердями, передний край висит фестонами."""
    k = UP + rise / deep; h = round(k * deep); bays = max(2, round(w / 42))
    for X in range(w):
        for j in range(h + 1):
            r = j / k; sag = round(math.sin((X / w * bays % 1) * math.pi) * 2 * (1 - j / h)); c = CLOTH if X // step % 2 else dye
            f = (X % step) / step; u = X / w * bays % 1
            t = 0 if .15 < f < .5 and u < .55 or j >= h - 1 else 2 if u > .86 or f > .88 else 1
            if rnd(X // 4, j // 3, 8) > .93: t = min(2, t + 1)
            p.box(x + X + round(RIGHT * r), y - j + sag, 1, 2, c[t])
        c = CLOTH if X // step % 2 else dye; sag = round(math.sin((X / w * bays % 1) * math.pi) * 2); d = drop - (2 if X % step in (0, step - 1) else 0)
        p.box(x + X, y + 1 + sag, 1, d, c[2]); p.box(x + X, y + 1 + sag, 1, 1, c[3]); p.box(x + X, y + sag + d, 1, 1, c[3])


def pole(p, x, y, h, w=3): p.box(x, y, w, h, WOOD[1]); p.box(x, y, 1, h, WOOD[0]); p.box(x + w - 1, y, 1, h, WOOD[3])


def bench(p, x, y, w, d=5):
    """Лавка: доска с глубиной, передняя кромка, ножки."""
    for i in range(d): p.box(x + i // 2, y - i, w, 1, WOOD[0 if i == 0 else 1])
    for q in range(x + 14, x + w, 19): p.d.line((q, y, q + d // 2, y - d + 1), fill=WOOD[3])
    p.box(x, y + 1, w, 2, WOOD[2]); p.box(x, y + 3, w, 1, WOOD[4])
    for q in range(x + 2, x + w, (w - 8) // 3): p.box(q, y + 3, 3, 6, WOOD[2]); p.box(q + 2, y + 3, 1, 6, WOOD[4])


def stands():
    """Скамьи у кулачного круга: три ряда лесенкой под полосатым навесом, на перилах чей-то плащ."""
    p = Pic(140, 84); foot = 76
    for x in (22, 62, 102, 134): pole(p, x, 24, 34)
    p.box(20, 46, 114, 2, WOOD[2]); p.box(20, 46, 114, 1, WOOD[1])
    for i, (x, y) in enumerate(((20, 47), (14, 57), (8, 67))):
        p.box(x, y + 1, 116, 9, WOOD[4]) if i < 2 else None; bench(p, x, y, 116, 6)
    for x in (9, 48, 87, 122): pole(p, x, 26, 47 if x in (9, 122) else 21)
    awning(p, 6, 24, 120, 26, 4, RED)
    p.box(66, 47, 12, 9, BLUE[1]); p.box(66, 47, 12, 1, BLUE[0]); p.box(70, 48, 1, 8, BLUE[2]); p.box(75, 48, 1, 9, BLUE[2]); p.box(66, 56, 9, 1, BLUE[2])
    return p


def sand_shade():
    """Навес каравана: жерди врыты и растянуты верёвками, внутри ковёр, подушки и кувшин с водой."""
    p = Pic(126, 76); foot = 69
    for x in (35, 104): pole(p, x, 24, 30)
    for i in range(15): p.box(27 + i // 2, 66 - i, 68, 1, RUST[1 if 2 < i < 13 else 3] if i % 5 else RUST[0])      # ковёр
    for i in range(6): q = 36 + i * 10; p.box(q + 3, 57, 4, 4, CLOTH[1]); p.box(q + 4, 56, 2, 6, CLOTH[1]); p.box(q + 4, 58, 2, 2, RED[1])
    lump(p, 41, 51, 7, 5, RED, 1); lump(p, 53, 51, 6, 5, BLUE, 2); lump(p, 84, 52, 5, 6, RUST, 3); p.box(82, 44, 5, 3, RUST[1]); p.box(81, 43, 7, 1, RUST[0])
    for a, b in (((17, 34), (5, 67)), ((107, 34), (118, 67))): p.d.line((a, b), fill=ROOFS["straw"][2]); p.box(b[0] - 1, b[1] - 1, 3, 4, WOOD[1]); p.box(b[0] + 1, b[1] - 1, 1, 4, WOOD[3])
    for x in (18, 60, 102): pole(p, x, 32, foot - 32)
    awning(p, 14, 33, 92, 30, 5, RUST)
    return p


def loft():
    """Парусная мастерская: длинный навес под соломой, на жердях сохнут полотнища, внутри стол для кройки."""
    p = Pic(138, 98); foot = 86
    for x in (18, 53, 88, 122): pole(p, x + 5, 38, 30)
    p.box(16, 46, 108, 24, DARK)
    for i in range(6): p.box(48 + i // 2, 66 - i, 44, 1, WOOD[0 if i == 0 else 1])                              # стол, на нём выкройка
    p.box(48, 67, 44, 2, WOOD[2]); p.box(50, 69, 3, 8, WOOD[2]); p.box(87, 69, 3, 8, WOOD[2]); p.box(55, 61, 26, 4, CLOTH[0]); p.box(57, 63, 22, 1, CLOTH[2]); p.box(83, 62, 4, 2, STONE[0])
    for q, w, h, c in ((17, 15, 27, CLOTH), (33, 11, 23, RED), (95, 12, 26, CLOTH), (108, 11, 21, BLUE)):                 # полотнища складками
        for X in range(w): t = (1, 0, 0, 1, 2)[X % 5]; d = h - (X // 5 % 2) * 2; p.box(q + X, 45, 1, d, c[t]); p.box(q + X, 44 + d, 1, 1, c[3])
    p.beam(8, 43, 118, 3)
    slope(p, 10, foot, 108, 42, 34, 14, "straw")
    for x in (9, 45, 81, 115): pole(p, x, 45, foot - 46, 4); p.stone(x - 2, foot - 4, 8, 6, 0)
    return p


def tent():
    """Палатка водолазов: парусина в полосу, полог откинут, внутри лампа. Рядом бочка пресной воды и моток каната."""
    p = Pic(96, 62); foot = 53; apex, top = 28, 9
    for d in range(52, -1, -1):                                             # правый скат уходит вглубь
        for j in range(foot - top):
            x = apex + d + round(j * .42); y = top + j - round(d * .06); t = 2 if d % 13 in (0, 1) else 1 if j < 9 else 2 if j > 34 else 1; c = BLUE if d // 9 % 3 == 1 else CLOTH
            p.box(x, y, 1, 2, c[t + (rnd(d // 4, j // 4, 3) > .85)])
    for j in range(foot - top):                                             # лицо палатки
        h = round(j * .52); p.box(apex - h, top + j, h * 2 + 1, 1, CLOTH[1]); p.box(apex - h, top + j, 3, 1, CLOTH[0]); p.box(apex + h - 2, top + j, 3, 1, CLOTH[2])
        if j > 12: k = round((j - 12) * .36); p.box(apex - k, top + j, k * 2 + 1, 1, INK); p.box(apex + k - round(k * .5), top + j, round(k * .5) + 3, 1, CLOTH[0 if j % 9 < 6 else 2])
    p.box(apex - 5, foot - 11, 4, 6, hx("e8ab54")[0]); p.box(apex - 4, foot - 10, 2, 3, hx("ffdf94")[0]); p.box(apex - 5, foot - 13, 4, 1, WOOD[2])
    p.beam(apex - 3, top - 2, 58, 3); pole(p, apex - 1, top - 4, 5, 2)
    for a, b in (((apex - 2, top + 2), (3, foot)), ((82, top), (92, foot - 8))): p.d.line((a, b), fill=ROOFS["straw"][2]); p.box(b[0] - 1, b[1] - 1, 2, 4, WOOD[1])
    for X in range(14):                                                     # бочка
        u = (X - 6.5) / 7; t = 1 if X < 5 else 2 if X < 11 else 3; p.box(76 + X, foot - 18 + round(u * u * 1.5), 1, 19 - round(u * u * 3), WOOD[t] if X % 4 else WOOD[3])
        for q in (4, 13): p.box(76 + X, foot - 18 + q, 1, 2, STONE[1 if X < 6 else 3])
    p.box(78, foot - 18, 10, 2, BLUE[0]); p.box(80, foot - 18, 5, 1, CLOTH[0])
    for r in (0, 2, 4): p.box(60 + r // 2, foot - 1 - r, 13 - r, 2, ROOFS["straw"][1 if r % 4 else 0]); p.box(60 + r // 2, foot - r, 13 - r, 1, ROOFS["straw"][3])
    return p


BARE = ("sand_shade", "sunk_wagon", "diver_tent")            # на песке и причале трава не растёт
ALL = {"bird_block": bird, "woods_den": den, "woods_root": None, "wagon": wagon, "wagon_open": lambda: wagon(88, 60, 6, 52, False, True), "wagon_left": lambda: wagon(104, 66, 34, 58, left=True),
       "wagon_wreck": wreck, "sunk_wagon": sunk, "stands": stands, "sand_shade": sand_shade, "sail_loft": loft, "diver_tent": tent}
if __name__ == "__main__":
    for name, make in ALL.items():
        if make: im = make().finish(((0, 999),) if name in BARE else ()).im
        else:
            im = Image.new("RGBA", (128, 48))
            for k in (0, 1): im.alpha_composite(root(k).finish().im, (64 * k, 0))
        im.save(OUT / f"{name}.png", optimize=True)
        if (OUT / f"{name}_shadow.png").exists(): shade(im).save(OUT / f"{name}_shadow.png", optimize=True)
        print(name, im.size)

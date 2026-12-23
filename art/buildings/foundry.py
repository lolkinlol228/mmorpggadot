"""Постройки Литейной из трёхмерных блоков: python art/buildings/foundry.py [имя ...]. Кадры и тени в assets/custom/props.

Закопчённый кирпич, чугун, медь. Всё стоит по ходу работы: воздух, руда, печь, форма, пресс, колокол."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

from blocks import R, Scene, gable, render, roof, rx, ry, rz, shadow, wall
from build import OUT, door, window
from road import rim
from sky import ring
from sunken import bell

R.update(brick=["b57a5e", "935a48", "6f423b", "4c3033", "2e2229"], brick2=["a06a54", "7f4d40", "603a37", "43292e", "2a1f27"], soot=["6c625e", "514848", "3d3639", "2c272d", "1d1a22"], soot2=["7a6f68", "5c5250", "453d3f", "312b31", "201d25"],
         hot=["fff3b0", "ffc84e", "ff8a30", "d9501f", "8e2c1c"], leather=["a8734c", "80533a", "5f3d30", "432c28", "2a1e20"], sand=["c8a77c", "a18160", "7c6049", "5a4538", "3b2e2c"],
         ore=["c07a52", "96543a", "6d3b2f", "4a2a28", "2d1d21"], coal=["55525f", "393744", "272631", "1b1a23", "111016"], plat=["f2f6f4", "c9d4d8", "98a6b0", "687482", "424b5a"], castbell=["d8b070", "a87c4a", "7a563a", "523a30", "332629"])


def brick(s, x0, x1, y0, y1, z0, z1, side=True, ln=9):
    s.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0 - 3, y1 - y0 - 3, z1 - z0), "dark")
    wall(s, x0, x1, y0, z0, z1, "brick", row=4, ln=ln)
    if side: wall(s, y0, y1, x1, z0, z1, "brick", face="x", row=4, ln=ln)


def arch(s, x, y, z, r, mat="granite", fill="dark", tall=0):
    """Кирпичная арка лицом к зрителю."""
    s.box((x, y, z + tall / 2), (2 * r, 2.4, tall + .1), fill); s.frustum((x, y + 1.2, 0), .01, .01, .01, "dark")
    for k in range(7):
        a = math.pi * (k + .5) / 7
        s.box((x + (r + 2) * math.cos(a), y - .8, z + tall + (r + 2) * math.sin(a)), (4.6, 3.4, (r + 2) * math.pi / 7 + 1), mat, ry(-a), lift=k % 2)
        s.box((x + r * .5 * math.cos(a), y, z + tall + r * .5 * math.sin(a)), (r, 2.4, r * math.pi / 7 + 1.5), fill, ry(-a))
    for q in (-1, 1):
        if tall: s.box((x + q * (r + 2), y - .8, z + tall / 2), (4.6, 3.4, tall), mat)


def duct():
    """Воздуховод: каменная труба выше человека. По ней ветер мельниц шёл к горнам, теперь по ней ходят люди."""
    s = Scene(301)
    s.box((0, 14, 3), (76, 34, 6), "granite")
    for i in range(3):
        ring(s, (0, 24 - i * 9, 32), 25 + i * 1.6, 9.4, "granite" if i % 2 else "granite2", 20, 6)
    s.frustum((0, 0, 0), .1, .1, .1, "dark")
    for k in range(10): a = math.pi * 2 * k / 10; s.box((12 * math.cos(a), 26, 32 + 12 * math.sin(a)), (25, 2, 10), "dark", ry(-a))
    ring(s, (0, 1.4, 32), 26, 2.4, "iron", 20, 3)
    for q in (-1, 1): s.box((q * 30, 8, 14), (12, 22, 22), "granite"); s.box((q * 30, 8, 26), (14, 24, 3), "granite2")
    s.box((0, -1, 62), (20, 4, 9), "granite2")
    for x in (-6, 0, 6): s.box((x, -3.4, 62), (3.4, 1.4, 4.6), "brass")                                              # три клейма мастеров
    for i in range(4): s.box((0, -6 - i * 4, 5 - i * 1.4), (34 - i, 5, 2.6), "granite" if i % 2 else "granite2")
    return s


def bellows(k=0.0):
    """Мехи: две кожаные гармони в деревянной раме качают воздух по медной трубе. k — насколько сжаты."""
    s = Scene(303)
    s.box((40, 16, 3), (96, 36, 6), "granite")
    for i, x in enumerate((16, 60)):
        q = k if i == 0 else 1 - k; h = 16 + 16 * (1 - q); n = 4
        for y in (3, 29):
            for d in (-17, 17): s.box((x + d, y, 27), (3.4, 3.4, 44), "wood")
        s.box((x, 16, 8), (32, 24, 4), "plank")
        for j in range(n):
            z = 10 + h * (j + .5) / n; s.box((x, 16, z), (29, 22, h / n + .4), "leather", lift=j % 2); s.box((x, 16, 10 + h * (j + 1) / n - .6), (31, 24, 1.4), "leather", lift=2)
        s.box((x, 16, 11 + h), (32, 25, 3.4), "plank"); s.box((x, 16, 20 + h), (3, 3, 16), "iron")
        s.box((x, 3, 48), (40, 4, 4), "wood"); s.box((x, 29, 48), (40, 4, 4), "wood")
    s.box((38, 16, 52), (84, 5, 5), "wood"); s.frustum((38, 16, 49), 4, 4, 9, "iron", 10)
    for x in (16, 60): s.box((x, 16, 46), (3, 3, 12), "iron")
    s.frustum((88, 16, 6), 7, 7, 24, "copper", 12); s.frustum((88, 16, 16), 8.4, 8.4, 3, "brass", 12); s.frustum((88, 16, 30), 8.4, 8.4, 3, "brass", 12)
    s.box((38, 4, 9), (44, 6, 5), "copper"); s.box((74, 8, 9), (24, 6, 5), "copper")
    return s


def furnace(lit):
    """Домна: круглая кирпичная башня в железных обручах. Сверху сыплют руду с рельсов, снизу через арку выпускают металл."""
    s = Scene(307 + lit); cy = 24; n = 18
    s.frustum((0, cy, 0), 27, 19, 92, "dark", n)
    for i in range(18):
        rad = 30 - i * .52
        for k in range(n): a = 2 * math.pi * (k + (.5 if i % 2 else 0)) / n; s.box((rad * math.cos(a), cy + rad * math.sin(a), i * 5.2 + 2.6), (4 + s.rng.choice([0, 0, .6, 1]), 2 * rad * math.sin(math.pi / n) + .4, 5.2), s.rng.choice(["brick", "brick", "brick2"] if i < 13 else ["soot", "soot2", "brick2"]), rz(a))
    for z, r in ((12, 31.4), (38, 29), (62, 26.6), (84, 24)): s.frustum((0, cy, z), r, r - .2, 3.2, "iron", n)
    s.frustum((0, cy, 93), 25, 27, 4, "granite", n); s.frustum((0, cy, 96.6), 20, 20, 1, "hot" if lit else "coal", n)
    s.box((0, 0, 14), (30, 16, 28), "brick"); s.box((0, 0, 29), (34, 19, 4), "granite")
    arch(s, 0, -8.6, 2, 9, "granite", "hot" if lit else "dark", 9)
    s.box((0, -13, 2), (12, 12, 4), "iron"); s.box((0, -13, 4.2), (6, 12, 1), "hot" if lit else "coal")
    for q in (-1, 1): s.box((q * 29, 10, 20), (12, 9, 9), "copper", ry(-.2 * q)); s.frustum((q * 35, 10, 0), 5, 5, 20, "copper", 10); s.frustum((q * 35, 10, 18), 6.2, 6.2, 3, "brass", 10)
    if not lit:                                                                                                       # старая печь лопнула: трещина и осыпь
        for x, z, a in ((8, 40, .5), (4, 50, -.4), (9, 60, .5), (5, 70, -.3)): s.box((x, -4.6 + z * .06, z), (3, 3, 12), "dark", ry(a))
        for x, y, q in ((16, -10, 8), (24, -6, 6), (10, -16, 5), (30, -12, 4)): s.box((x, y, q / 2), (q * 1.5, q, q), "brick", rz(x))
    return s


def adit():
    """Штольня: вход в рудник в самом склоне, крепь из брёвен, рельсы и фонарь."""
    s = Scene(311)
    for x, y, q, z in ((-34, 22, 26, 0), (34, 22, 26, 0), (-22, 24, 24, 26), (22, 24, 26, 26), (0, 26, 30, 34), (-40, 16, 16, 0), (41, 15, 18, 0)): s.box((x, y, z + q * .45), (q * 1.2, q, q * .9), "soot" if x % 4 else "soot2", rz(.3 * (x % 3 - 1)) @ ry(.1))
    s.box((0, 12, 18), (36, 10, 36), "dark")
    for x in (-20, 20): s.box((x, 4, 19), (6, 6, 38), "wood"); s.box((x * .72, 3, 33), (4, 4, 14), "plank", ry(-.7 * (1 if x > 0 else -1)))
    s.box((0, 3, 40), (54, 7, 6), "wood"); s.box((0, 9, 46), (48, 6, 5), "wood"); s.box((0, -1.4, 40), (13, 2, 7), "brass")
    for x in (-7, 6): s.box((x, 2, 1.4), (2, 26, 2), "iron")
    for y in (-8, 0, 8): s.box((0, y, .6), (24, 4, 1.2), "wood")
    s.box((26, 0, 30), (1.4, 5, 1.4), "iron"); s.frustum((26, -2, 23), 2.6, 2.6, 6, "glow", 8); s.frustum((26, -2, 29), 3.2, 1, 2, "iron", 8)
    return s


def heap(kind):
    """Куча: руда или уголь, в ней лопата."""
    s = Scene(313 + kind); m = ("ore", "coal")[kind]
    for i in range(70):
        a = i * 2.4; q = (i / 70) ** .6; r = 27 * q; z = 19 * (1 - q); k = 5 + s.rng.random() * 5
        s.box((r * math.cos(a), 12 + r * .6 * math.sin(a), z + 1), (k * 1.3, k, k), m, rz(i) @ ry(i * .3), lift=(i % 3) - 1 if i % 3 != 2 else 0)
    s.box((13, 0, 18), (2, 2, 30), "wood", ry(.42)); s.box((6.4, 0, 6), (8, 1.6, 9), "iron", ry(.42)); s.box((19.6, 0, 33), (7, 2, 2), "wood", ry(.42))
    return s


def cart():
    """Вагонетка с рудой."""
    s = Scene(317)
    for x in (-10, 10):
        for y in (0, 12): s.frustum((x, 0, 0), .1, .1, .1, "dark"); rim(s, (x, y - 1, 5), 4.4, 2.4, 8)
    s.box((0, 6, 9), (34, 14, 3), "iron"); s.box((0, 6, 17), (32, 17, 14), "iron"); s.box((0, 6, 24), (35, 20, 2), "soot2"); s.box((0, 6, 25), (28, 13, 1), "ore")
    for x in (-13, 0, 13): s.box((x, -2.8, 17), (2.4, 1.6, 14), "soot2")
    for i in range(9): s.box((-11 + (i % 5) * 5.5, 3 + (i // 5) * 6, 27), (7, 6, 5), "ore", rz(i) @ ry(i * .4), lift=i % 2)
    return s


def barrack():
    """Казарма литейщиков: длинный низкий дом, у стены сушатся фартуки."""
    s = Scene(319); w = 104; dp = 32; top = 28
    brick(s, 0, w, 0, dp, 0, top)
    s.box((w / 2, -1.4, top), (w + 2, 3, 3), "wood"); door(s, 16, -1.4)
    for x in (44, 92): window(s, x, -1.4, 17, 9, 8)
    for i, x in enumerate((60, 70, 80)): s.box((x, -3.4, 14), (7.6, 1.6, 14), "leather", rx(.05), lift=i % 2); s.box((x, -3.4, 22.4), (2, 1.6, 4), "leather")
    s.box((70, -3, 24), (30, 1.4, 1.4), "iron")
    gable(s, w, -2, dp + 2, top, 17, "plank"); roof(s, -5, w + 6, -6, dp + 6, top - 1, 19, mats=("soot", "soot2", "soot", "roof", "soot2"))
    s.box((82, dp * .6, top + 20), (10, 10, 22), "brick"); s.box((82, dp * .6, top + 31), (13, 13, 3), "granite")
    s.box((30, -7, 5), (16, 7, 3), "plank"); s.box((25, -7, 2), (2.4, 6, 5), "wood"); s.box((36, -7, 2), (2.4, 6, 5), "wood")
    return s


def office():
    """Чертёжная Северина: высокий узкий дом с большим окном на цех. Свет в нём горит всегда."""
    s = Scene(323); w = 66; dp = 34; top = 56
    brick(s, 0, w, 0, dp, 0, top)
    s.box((w / 2, -1, 27), (w + 1, 3, 3), "granite"); s.box((w / 2, -1.4, top), (w + 2, 3, 4), "granite")
    door(s, 13, -1.4); window(s, 13, -1.4, 40, 8, 12)
    s.box((43, -1.4, 40), (34, 2.4, 22), "wood"); s.box((43, -2.2, 40), (30, 2.4, 18), "glow")
    for x in (33, 43, 53): s.box((x, -3.2, 40), (1.6, 2, 18), "iron")
    for z in (37, 43): s.box((43, -3.2, z), (30, 2, 1.4), "iron")
    s.box((37, -3.8, 35), (9, 1.4, 6), "soot"); s.box((39, -3.8, 42), (5, 1.4, 6), "soot"); s.box((36, -3.8, 41), (6, 1.2, 1.4), "soot", ry(.5))    # тень человека за столом
    s.box((43, -1.6, 14), (15, 2.4, 9), "dark"); s.box((43, -2.6, 14), (1.4, 2, 9), "iron")
    gable(s, w, -2, dp + 2, top, 20, "plank"); roof(s, -5, w + 6, -6, dp + 6, top - 1, 23, mats=("roof", "soot", "roof", "soot2", "roof"))
    s.box((54, dp * .6, top + 24), (9, 9, 22), "brick"); s.box((54, dp * .6, top + 35), (12, 12, 3), "granite")
    s.box((-12, 4, 11), (15, 10, 2.6), "plank", rx(.5)); s.box((-12, 3, 12.6), (12, 8, .8), "sail", rx(.5)); s.box((-17, 6, 5), (2, 6, 10), "wood"); s.box((-7, 6, 5), (2, 6, 10), "wood")
    return s


def gate(turn):
    """Поворотный желоб: чугунный лоток на оси и штурвал. Два положения."""
    s = Scene(327 + turn); a = .32 if turn else -.32
    s.frustum((0, 4, 0), 15, 14, 3, "iron", 16); s.frustum((0, 4, 3), 11, 11, 1.4, "soot2", 16)
    M = rz(-a) if turn else rz(-a)
    q = 1 if turn else -1
    s.box((q * 7, 1, 6), (22, 9, 3), "iron", rz(-q * .5)); s.box((q * 7, 1, 7.7), (22, 4.4, 1), "coal", rz(-q * .5))
    s.box((q * 16, -4, 7.6), (6, 9, 3), "brass", rz(-q * .5))
    s.box((-q * 11, 8, 12), (3.4, 3.4, 22), "iron"); ring(s, (-q * 11, 5, 22), 6.4, 2, "red", 10, 2.2)
    for k in (0, 1.05, 2.1): s.box((-q * 11, 5, 22), (11, 1.4, 1.4), "iron", ry(k))
    return s


def tap():
    """Ломик и колокольчик у лётки: ими выпускают металл."""
    s = Scene(331)
    s.box((0, 5, 14), (4, 4, 28), "wood"); s.box((6, 5, 27), (16, 3, 3), "wood"); bell(s, 11, 5, 16, 4.4, "brass"); s.box((11, 5, 24), (1.4, 1.4, 5), "iron")
    s.box((-7, 2, 14), (2, 2, 32), "iron", ry(.24)); s.box((-3, 2, 29.6), (5, 2, 2), "iron", ry(-.5)); s.box((0, 5, 2), (12, 10, 4), "granite")
    return s


def press():
    """Пресс: чугунная рама и наковальня вровень с полом. Сам боёк рисуется отдельно, он ходит вверх и вниз."""
    s = Scene(337)
    for x in (-32, 32):
        s.box((x, 16, 5), (16, 18, 10), "granite"); s.box((x, 16, 48), (9, 10, 82), "iron"); s.box((x, 10.4, 48), (4, 2, 80), "soot2")
        for z in (16, 34, 52, 70): s.box((x, 9.6, z), (3, 2, 3), "brass")
    s.box((0, 16, 88), (80, 16, 13), "iron"); s.box((0, 7, 88), (70, 3, 7), "soot2"); s.frustum((0, 15, 94), 12, 12, 12, "copper", 14); s.frustum((0, 15, 106), 13.4, 13.4, 3, "brass", 14)
    s.box((24, 12, 100), (24, 5, 5), "copper"); s.box((0, 0, 1.4), (50, 34, 2.8), "iron"); s.box((0, 0, 3), (42, 27, 1), "soot2")
    return s


def ram():
    """Боёк пресса на толстом штоке."""
    s = Scene(341)
    s.frustum((0, 4, 14), 6, 6, 62, "plat", 12); s.box((0, 4, 8), (48, 26, 14), "iron"); s.box((0, 4, 1), (44, 23, 3), "soot2"); s.box((0, -9.6, 9), (40, 2, 5), "soot2")
    for x in (-19, 19): s.box((x, -9.8, 9), (3.4, 2, 9), "brass")
    return s


def lifter(open_):
    """Ворота ямы: решётка на цепях. Сбоку пустая чаша под противовес; ляжет груз, решётка поднимется."""
    s = Scene(347 + open_)
    for x in (-46, 46): brick(s, x - 7, x + 7, 0, 16, 0, 66); s.box((x, 8, 68), (18, 20, 4), "granite")
    s.box((0, 8, 74), (112, 12, 9), "iron")
    for x in (-24, 24): rim(s, (x, -1, 74), 6, 3, 8)
    z = 48 if open_ else 0
    for i in range(9): s.box((-34 + i * 8.5, 6, z + 26 if not open_ else z + 13), (2.8, 2.8, 52 if not open_ else 26), "iron")
    for q in ((8, 28, 48) if not open_ else (52, 66)): s.box((0, 5, q), (74, 2.4, 3), "iron")
    for x in (-24, 24): s.box((x, 2, (z + 52 + 72) / 2 if not open_ else 71), (2, 2, 22 if not open_ else 6), "soot2")
    zz = 6 if open_ else 40
    s.box((62, 4, (zz + 78) / 2 + 4), (2, 2, 74 - zz), "soot2"); s.box((58, 6, 76), (12, 5, 4), "iron"); s.frustum((62, 4, zz), 9, 12, 7, "brass", 14)
    if open_: s.frustum((62, 4, zz + 6), 9.6, 9.6, 14, "castbell", 14)
    return s


def kiln():
    """Сушильная печь для форм: в арках стоят готовые глиняные формы колоколов."""
    s = Scene(349); w = 92; dp = 34
    brick(s, 0, w, 0, dp, 0, 34)
    for i in range(3):
        x = 16 + i * 30; arch(s, x, -1, 0, 10, "granite", "dark", 12)
        bell(s, x, -4, 2, 7 if i != 1 else 8, "sand")
    s.box((w / 2, dp / 2, 36), (w + 6, dp + 6, 4), "granite")
    for i in range(4): s.box((12 + i * 23, 17, 40), (19, 24, 4), "soot" if i % 2 else "soot2")
    s.box((76, 22, 52), (12, 12, 28), "brick2"); s.box((76, 22, 67), (15, 15, 3), "granite")
    return s


def flawed(open_=0):
    """Треснувший колокол выше человека лежит на боку. Внутри постель, свеча и мелом исписанные стенки."""
    s = Scene(353); n = 20; cx = 0
    for i in range(9):                                                                                               # тело колокола: обручи от устья к макушке
        r = (31, 28.6, 26, 24.4, 23, 21.4, 19.6, 16.6, 11)[i]
        for k in range(n):
            a = 2 * math.pi * (k + .5) / n
            if i < 5 and k == 6: continue                                                                             # трещина
            s.box((r * math.cos(a), 2 + i * 5.6, 28 + r * math.sin(a)), (4, 6, 2 * r * math.sin(math.pi / n) + .8), "castbell" if i not in (1, 6) else "copper", ry(-a), lift=(k + i) % 2 if i in (2, 5) else 0)
    for k in range(10): a = math.pi * 2 * k / 10; s.box((8 * math.cos(a), 34, 28 + 8 * math.sin(a)), (17, 2, 7), "dark", ry(-a))
    s.box((-4, 14, 7), (34, 18, 5), "straw"); s.box((-6, 13, 10), (26, 14, 3), "red"); s.box((-19, 13, 12), (8, 12, 4), "sail")
    s.box((16, 6, 8), (8, 8, 10), "plank"); s.frustum((16, 6, 13), 1.6, 1.6, 5, "white", 8); s.frustum((16, 6, 18), 1.6, .4, 3, "glow", 8)
    for x in (-27, 27): s.box((x, 8, 4), (11, 24, 9), "wood", ry(.5 * (1 if x < 0 else -1)))
    return s


def scrap():
    """Куча неудавшихся колоколов: треснутые, косые, без ушка."""
    s = Scene(359)
    for x, y, r, m in ((-22, 14, 12, "castbell"), (4, 18, 14, "copper"), (27, 12, 10, "castbell"), (-8, 2, 9, "castbell"), (16, 0, 8, "copper")): bell(s, x, y, 0, r, m)
    for x, y, a in ((-34, 2, .4), (38, 2, -.5), (4, -7, .2)): s.box((x, y, 4), (13, 4, 8), "castbell", rz(a) @ rx(.5))
    s.box((-21, 1.6, 9), (2, 2, 12), "dark", ry(.3)); s.box((6, 3.6, 12), (2, 2, 13), "dark", ry(-.3))
    return s


def anvil():
    """Наковальня на дубовой колоде: делит удар на двоих."""
    s = Scene(367)
    s.frustum((0, 6, 0), 13, 12, 12, "wood", 12); s.frustum((0, 6, 9), 13, 13, 2.4, "iron", 12)
    s.box((0, 6, 15), (14, 10, 6), "iron"); s.box((0, 6, 21), (26, 12, 7), "plat"); s.box((-17, 6, 22), (12, 7, 4), "plat", ry(.12)); s.box((15, 6, 21), (6, 11, 5), "iron")
    return s


def shards(s, x, y, z, k, patched=True):
    """Большой колокол, собранный из осколков на платиновых скобах. Нижнего угла не хватает."""
    n = 18; prof = ((31, 0), (28.6, 6), (26, 12), (24, 18), (22.6, 24), (21.6, 30), (20.6, 36), (18.6, 42), (14, 47.5))
    s.frustum((x, y, z), 26 * k, 20 * k, 40 * k, "dark", n)
    for i, (r, h) in enumerate(prof):
        for j in range(n):
            a = 2 * math.pi * (j + .5) / n
            if patched and i < 3 and j in (13, 14) and i + j != 16: continue
            seam = patched and (j * 5 + i * 3) % 13 == 0
            s.box((x + r * k * math.cos(a), y + r * k * math.sin(a), z + (h + 3) * k), (3.4, 2 * r * k * math.sin(math.pi / n) + .7, 6.2 * k), "plat" if seam else "castbell" if (i * 2 + j // 3) % 4 or not patched else "copper", rz(a), lift=1 if patched and (i + j // 3) % 3 == 0 else 0)
    for h, r in ((4, 31), (38, 21.4)): s.frustum((x, y, z + h * k), r * k + 1.6, r * k + 1.4, 2.2, "brass", n)
    s.frustum((x, y, z + 52 * k), 12 * k, 7 * k, 4 * k, "castbell", n); s.box((x, y, z + 60 * k), (12 * k, 5 * k, 9 * k), "brass"); s.box((x, y - 1, z + 60 * k), (5 * k, 5 * k, 4 * k), "dark")


def bench():
    """Лепка: на оси вертится доска-шаблон, она обтачивает глину в форму колокола."""
    s = Scene(373)
    s.frustum((0, 12, 0), 25, 25, 5, "wood", 18); bell(s, 0, 12, 5, 16, "sand"); s.box((0, 12, 36), (3, 3, 34), "iron")
    s.box((15, 10, 24), (3, 3, 38), "plank", ry(-.34)); s.box((9, 11, 45), (22, 3, 3), "wood"); s.box((22, 8, 8), (8, 3, 5), "plank")
    for x, y in ((-30, 0), (-22, -5), (-35, 6)): s.box((x, y, 4), (10, 9, 8), "sand", rz(x))
    s.frustum((30, -3, 0), 6, 7, 9, "wood", 12); s.frustum((30, -3, 8.4), 5.6, 5.6, 1, "water", 12)
    return s


def pigs():
    """Штабель чугунных чушек: запас, который снова пойдёт в печь или под пресс."""
    s = Scene(389)
    for z in range(4):
        for i in range(4 - z // 2): s.box((-12 + i * 8 + z % 2 * 3, 8, 3 + z * 5), (6.6, 26, 4.6), "iron", lift=(i + z) % 2) if z % 2 == 0 else s.box((0, -2 + i * 7, 3 + z * 5), (34, 5.6, 4.6), "iron", lift=(i + z) % 2)
    return s


def shell(k):
    """Недоделанная машина на козлах: котёл уже склёпан, ноги и поршень лежат рядом."""
    s = Scene(383 + k)
    for x in (-15, 15): s.box((x, 12, 6), (4, 26, 12), "wood"); s.box((x, 0, 5), (3, 3, 13), "wood", ry(.4)); s.box((x, 0, 5), (3, 3, 13), "wood", ry(-.4))
    s.frustum((0, 12, 12), 17, 18, 13, "iron", 14); s.frustum((0, 12, 25), 18, 11, 7, "soot2", 14); s.frustum((0, 12, 24), 19, 19, 2.4, "brass", 14)
    s.box((0, -5.6, 19), (13, 3, 11), "soot"); s.box((0, -7, 19), (9, 2, 7), "dark")
    if k: s.frustum((6, 14, 31), 4, 4, 13, "copper", 10); s.box((21, 9, 20), (14, 5, 5), "plat"); s.box((28, 9, 20), (4, 10, 10), "iron")
    for i, x in enumerate((-32, -26, 31)): s.box((x, -3 + i * 2, 2.6), (6, 20, 5), "iron", rz(.3 * (i - 1)))
    s.box((36, 14, 4), (12, 10, 8), "plank"); s.frustum((36, 13, 8), 3.4, 3.4, 3, "brass", 10)
    return s


def great(): s = Scene(371); shards(s, 0, 10, 0, 1.0); return s


def belfry():
    """Звонница на площади Брода: новый колокол, перелитый из осколков. Поставили там, где стоял старый."""
    s = Scene(373)
    for i in range(3): s.box((0, 14, 2 + i * 3), (74 - i * 9, 46 - i * 7, 3.4), "granite" if i % 2 else "granite2")
    for x in (-24, 24):
        for y in (4, 24): s.box((x, y, 40), (6, 6, 62), "wood"); s.box((x, y, 12), (9, 9, 6), "granite2")
        s.box((x, 14, 22), (4, 20, 3), "plank", rx(.7)); s.box((x, 14, 66), (6, 28, 5), "wood")
    s.box((0, 4, 69), (62, 6, 6), "wood"); s.box((0, 24, 69), (62, 6, 6), "wood"); s.box((0, 14, 66), (50, 7, 7), "wood")
    shards(s, 0, 14, 22, .62, False)
    s.box((0, 5, 18), (1.6, 1.6, 12), "rope")
    roof(s, -38, 39, -6, 34, 71, 20, mats=("tile", "tile", "tile", "roof2", "tile")); gable(s, 34, -2, 30, 71, 17, "plank")
    s.frustum((0, 14, 92), 2.4, 2.4, 4, "brass", 10); s.frustum((0, 14, 96), 1, .3, 8, "brass", 8)
    return s


def shard_stone():
    """Памятник: осколки разбитого колокола вмурованы в круг. Каждый видит, что удача теперь ничья."""
    s = Scene(379)
    s.frustum((0, 14, 0), 36, 35, 5, "granite", 20); s.frustum((0, 14, 5), 29, 28, 4, "granite2", 20)
    for i, (r, a, h, w) in enumerate(((20, 3.6, 24, 13), (18, 4.5, 15, 12), (21, 5.5, 20, 14), (19, .3, 30, 14), (17, 1.4, 38, 15), (19, 2.5, 33, 14))):
        x, y = r * math.cos(a), 14 + r * .8 * math.sin(a); t = .22 * (1 if x < 0 else -1)
        s.box((x, y, 8 + h / 2), (w, 4, h), "castbell" if i % 2 else "copper", ry(t)); s.box((x - 1, y - 2.2, 8 + h * .3), (w - 1, 1.2, 2.4), "brass", ry(t)); s.box((x + 2, y - 1, 7 + h), (w * .5, 4, 7), "castbell", ry(t + .7))
    s.frustum((0, 12, 9), 5, 4, 5, "granite", 12); s.frustum((0, 12, 14), 3, .4, 8, "glow", 10)
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"wind_duct": (duct, 108, 96, 46, 78), "bellows": (lambda: bellows(.15), 134, 84, 12, 74), "furnace_lit": (lambda: furnace(1), 104, 146, 44, 126), "furnace_dead": (lambda: furnace(0), 104, 146, 44, 126),
        "adit": (adit, 120, 88, 54, 72), "ore_heap": (lambda: heap(0), 84, 56, 36, 44), "coal_heap": (lambda: heap(1), 84, 56, 36, 44), "ore_cart": (cart, 56, 46, 22, 38), "barrack": (barrack, 134, 90, 12, 78),
        "drawing_house": (office, 112, 122, 26, 106), "gutter_l": (lambda: gate(0), 52, 44, 24, 34), "gutter_r": (lambda: gate(1), 52, 44, 24, 34), "tap_bell": (tap, 44, 44, 18, 38), "press": (press, 112, 134, 46, 112),
        "press_ram": (ram, 72, 96, 30, 84), "pit_gate": (lambda: lifter(0), 146, 104, 60, 92), "pit_gate_open": (lambda: lifter(1), 146, 104, 60, 92), "mold_kiln": (kiln, 122, 98, 10, 86), "flawed_bell": (flawed, 92, 92, 38, 80),
        "bell_scrap": (scrap, 104, 58, 46, 46), "pig_stack": (pigs, 64, 46, 24, 36), "mold_bench": (bench, 92, 74, 42, 62), "machine_shell": (lambda: shell(0), 96, 58, 42, 46), "machine_shell2": (lambda: shell(1), 96, 66, 42, 54), "cast_anvil": (anvil, 52, 40, 24, 34), "shard_bell": (great, 88, 96, 38, 76), "town_belfry": (belfry, 108, 132, 48, 112), "town_shards": (shard_stone, 96, 72, 42, 58)}


def one(name):
    make, w, h, ox, oy = SPEC[name]
    if name == "bellows":                                                                                             # шесть кадров: одна гармонь вниз, другая вверх
        strip = Image.new("RGBA", (w * 6, h))
        for k in range(6): strip.paste(render(bellows(.5 + .5 * math.cos(k * math.pi / 3)), w, h, ox, oy, 0), (k * w, 0))
        strip.save(OUT / "bellows_work.png", optimize=True)
    s = make()
    render(s, w, h, ox, oy, 0).save(OUT / f"{name}.png", optimize=True)
    if name != "press_ram": shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or [*SPEC]
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, names))

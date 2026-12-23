"""Постройки Утонувшего города из трёхмерных блоков: python art/buildings/sunken.py [имя ...]. Кадры и тени в assets/custom/props.

Город старый и тридцать лет стоял в воде: низ стен в тине, черепица местами слетела, медь позеленела."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

from blocks import R, Scene, gable, render, roof, rx, ry, rz, shadow, wall
from build import OUT
from road import rim
import sands  # noqa: F401  (цвета полотна и янтаря)

R.update(lime=["b9c0ab", "98a392", "79867b", "596764", "3c484c"], slate=["7ea39c", "5b827f", "446668", "324d53", "22353e"], slate2=["91b0a2", "6d9088", "517471", "3b585b", "284046"],
         copper=["a8dcbc", "6fb596", "4b8a78", "35655f", "254649"], brass=["ffe49c", "dfb35c", "ac7f3f", "77552f", "483526"], weed=["7fa861", "55834c", "3c6644", "294a3a", "1a3130"],
         rot=["8f8468", "6f654f", "544d3f", "3f3b34", "2a2927"], rust=["c98a5c", "9c6244", "74463a", "523334", "35252b"], pool=["bdeef0", "6fc3cc", "3f93a8", "2c6d88", "1f4d68"])


def weed(s, x, y, z, n=5, tall=9):
    """Плети тины свисают с карниза."""
    for k in range(n):
        q = tall * (0.5 + s.rng.random() * .7)
        s.box((x + k * 2.6 + s.rng.random(), y, z - q / 2), (1.7, 1.2, q), "weed", lift=k % 2)


def slime(s, x0, x1, y, h):
    """Низ стены в тине: неровная кромка бывшей воды."""
    x = x0
    while x < x1:
        q = h * (.55 + s.rng.random() * .6); w = min(s.rng.choice([3, 4, 6]), x1 - x)
        s.box((x + w / 2, y, q / 2), (w, 1.2, q), "weed", lift=1); x += w


def hole(s, x, y, z, w=9, h=11, bars=True):
    """Окно без стекла: внутри темно, ставня держится на одной петле."""
    s.box((x, y, z), (w + 4, 2.6, h + 4), "lime", lift=1); s.box((x, y - .7, z), (w, 2.4, h), "dark")
    if bars: s.box((x, y - 1.4, z), (1.3, 2, h), "rot"); s.box((x, y - 1.4, z + 1), (w, 2, 1.3), "rot")
    s.box((x, y - 2, z - h/2 - 2.6), (w + 6, 4, 1.8), "stone")


def leaf(s, x, y, w=14, h=22, open_=False):
    s.box((x, y, h/2), (w + 5, 3, h + 3), "stone2"); s.box((x, y - 1, h/2), (w, 3, h), "dark")
    if not open_:
        for i in range(4): s.box((x - w/2 + (i + .5) * w/4, y - 1.8, h/2), (w/4 - .3, 2, h - 1), "rot", lift=i % 2)
        for z in (6, h - 5): s.box((x, y - 2.8, z), (w, 1.4, 2), "rust")
    s.box((x, y - 4, 1), (w + 8, 7, 2.4), "stone")


def house(kind):
    """Дом мастера: каменный низ, белёный верх, шиферная крыша. Второй пониже, крыша провалилась."""
    s = Scene(51 + kind); w = (72, 64)[kind]; dp = 34; top = (48, 36)[kind]
    s.box((w/2, dp/2, top/2), (w-3, dp-3, top), "dark")
    wall(s, 0, w, 0, 0, 20, "stone"); wall(s, 0, dp, w, 0, 20, "stone", face="x")
    s.box((w/2, 0, 20 + (top-20)/2), (w, 2, top-20), "lime"); s.box((w, dp/2, 20 + (top-20)/2), (2, dp, top-20), "lime")
    for x in (1.5, w*.36, w*.66, w-1.5): s.box((x, -1.4, 20 + (top-20)/2), (3, 2.6, top-19), "rot")
    for z in (21, top): s.box((w/2, -1.8, z), (w+3, 3.2, 3), "rot"); s.box((w+2, dp/2, z), (3.2, dp+2, 3), "rot")
    slime(s, 0, w, -1.8, 13)
    gable(s, w, -2, dp+2, top, 24, "rot"); roof(s, -5, w+6, -6, dp+6, top-1, 27, miss=(.05, .30)[kind], mats=("slate", "slate", "slate2", "slate", "slate2"))
    for f in (.2, .5, .8): s.box((w*f, dp/2, top + 11), (3, dp+4, 2.6), "rot", rx(0)); 
    if kind == 0:
        s.box((12, dp*.66, top+27), (8, 8, 22), "stone2"); s.box((12, dp*.66, top+38), (11, 11, 3), "stone")
        hole(s, w*.18, -1.4, 35); hole(s, w*.51, -1.4, 35); hole(s, w*.83, -1.4, 35); leaf(s, 16, -1.4); hole(s, 50, -1.2, 12, 12, 9)
        s.box((66, -6, 30), (1.6, 12, 1.6), "rust"); s.box((66, -11, 25), (9, 1.6, 8), "copper")
    else:
        leaf(s, 44, -1.4, open_=True); hole(s, 14, -1.2, 27, 11, 9)
        for x, y, q in ((60, -8, 7), (54, -11, 5), (30, -7, 4)): s.box((x, y, q/2), (q*1.4, q, q), "stone", rz(.4))
    weed(s, 4, -7.5, top - 1, 6); weed(s, w - 22, -7.5, top - 1, 5, 12)
    return s


def store(open_):
    """Счётный склад гильдии: широкие ворота, над ними блок для подъёма. Вода держала створки, и внутри остался воздух."""
    s = Scene(57); w = 100; dp = 38; top = 40
    s.box((w/2, dp/2, top/2), (w-3, dp-3, top), "dark"); wall(s, 0, w, 0, 0, top, "stone", row=6, ln=11); wall(s, 0, dp, w, 0, top, "stone", face="x", row=6, ln=11)
    slime(s, 0, 32, -1.8, 12); slime(s, 70, w, -1.8, 12)
    s.box((w/2, -2, top), (w+4, 4, 4), "stone2"); s.box((w+2, dp/2, top), (4, dp+4, 4), "stone2")
    gable(s, w, -2, dp+2, top+2, 26, "stone2"); roof(s, -5, w+6, -6, dp+6, top+1, 29, miss=.03, mats=("slate", "slate2", "slate", "slate2", "slate2"))
    s.box((51, -.6, 16), (40, 3, 34), "stone2"); s.box((51, -1.4, 15), (34, 3, 30), "dark")
    if open_:
        for x, a in ((30, .9), (72, -.9)): s.box((x, -8, 15), (17, 2, 29), "rot", rz(-a)); s.box((x, -9, 22), (17, 2.4, 2), "rust", rz(-a))
        s.box((58, -1.6, 7), (9, 3, 9), "plank"); s.box((46, -1.6, 5), (8, 3, 7), "plank"); s.box((52, -2, 27), (4, 2, 5), "glow")
    else:
        for i in range(8): s.box((36.2 + i * 4.25, -2.6, 15), (4, 2, 29), "rot", lift=i % 2)
        for z in (7, 23): s.box((51, -3.8, z), (34, 1.4, 2.4), "rust")
        s.box((51, -4.4, 15), (26, 2, 3.4), "plank")
    s.box((51, -10, 50), (4, 22, 4), "rot"); s.box((51, -18, 44), (1.4, 1.4, 12), "rope"); s.box((51, -18, 37), (4, 2, 4), "rust")
    s.box((20, -2.4, 27), (19, 1.6, 12), "copper"); s.box((20, -3.4, 27), (13, 1.6, 1.6), "brass"); s.box((16, -3.4, 30), (1.6, 1.6, 6), "brass"); s.box((24, -3.4, 30), (1.6, 1.6, 6), "brass")   # вывеска: весы
    hole(s, 85, -1.6, 26, 9, 9); weed(s, 4, -7.5, top, 5); weed(s, 80, -7.5, top, 6, 11)
    return s


def tower():
    """Часовая звонница: по ней город вставал и ложился. Балкон с перилами на высоте прежней воды, колокол ещё висит."""
    s = Scene(63); w = 44; dp = 34
    s.box((w/2, dp/2, 60), (w-3, dp-3, 120), "dark"); wall(s, 0, w, 0, 0, 100, "stone", row=6, ln=10); wall(s, 0, dp, w, 0, 100, "stone", face="x", row=6, ln=10)
    slime(s, 0, w, -1.8, 26); leaf(s, 22, -1.6, 15, 24)
    s.box((w/2, -6, 46), (w+14, 16, 3.4), "plank"); s.box((w+5, dp/2, 46), (10, dp+4, 3.4), "plank")
    for x in (-5, 6, 17, 28, 39, 50): s.box((x, -13, 53), (2.2, 2.2, 12), "rot")
    s.box((w/2, -13, 58), (w+16, 2.6, 2.4), "rot"); s.box((w/2, -13, 53), (w+14, 1.6, 1.6), "rot")
    for x in (3, w-3): s.box((x, -5, 39), (3, 13, 3), "rot", rx(-.7))
    s.box((22, -1.8, 58), (14, 3, 20), "stone2"); s.box((22, -2.6, 57), (10, 3, 17), "dark")
    s.box((37, -3, 57), (9, 2, 9), "rust"); rim(s, (37, -4.6, 57), 5, 1.6, 8)                               # на стене висит ворот-рукоять
    s.frustum((22, -2, 80), .1, .1, .1, "dark")
    for k in range(12): a = 2 * math.pi * k / 12; s.box((22 + 11 * math.cos(a), -2, 80 + 11 * math.sin(a)), (6, 2.6, 3.4), "brass", ry(-a + math.pi/2))
    s.box((22, -1.4, 80), (19, 2.4, 19), "lime"); s.box((22, -2.8, 84), (1.8, 1.6, 9), "dark"); s.box((25.4, -2.8, 80), (8, 1.6, 1.8), "dark")
    s.box((w/2, dp/2, 101), (w+7, dp+7, 4), "stone2")
    for x in (3, w-3):
        for y in (3, dp-3): s.box((x, y, 114), (5, 5, 24), "stone")
    s.frustum((w/2, dp/2 - 6, 105), 8.4, 4, 13, "copper", 12); s.frustum((w/2, dp/2 - 6, 118), 4, 2.4, 3, "copper", 10); s.box((w/2, dp/2 - 6, 124), (w, 3, 3), "rot")
    s.box((w/2, dp/2, 127), (w+7, dp+7, 3.4), "stone2")
    for i in range(6):
        q = 1 - i / 6
        s.box((w/2, dp/2, 131 + i * 6), ((w+8) * q, (dp+8) * q, 6.4), "copper" if i % 2 else "slate2")
    s.box((w/2, dp/2, 172), (2, 2, 14), "brass"); weed(s, -3, -14, 45, 5, 12); weed(s, 38, -14, 45, 4, 8)
    return s


def basin(front):
    """Фонтан на площади: восьмигранная чаша, вода в ней стоит всегда. Передний борт отдельно, он закрывает ноги камня."""
    s = Scene(67); n = 16
    if not front: s.frustum((0, 0, 0), 33, 33, 6.6, "pool", 24)
    for k in range(n):
        a = 2 * math.pi * (k + .5) / n; near = math.sin(a) < -.05
        if near != front: continue
        s.box((36 * math.cos(a), 36 * math.sin(a), 5), (6, 14.6, 10), "stone" if k % 2 else "stone2", rz(a)); s.box((36.4 * math.cos(a), 36.4 * math.sin(a), 11), (9, 15.4, 2.6), "lime", rz(a))
        if k % 3 == 1: s.box((39.4 * math.cos(a), 39.4 * math.sin(a), 6), (1.4, 5, 5), "copper", rz(a))
    return s


def sluice():
    """Ворот плотины: сруб над цепями нижнего шлюза, внутри барабан с цепью и большое колесо."""
    s = Scene(71); w = 78; dp = 34
    s.box((w/2, dp/2, 3), (w+8, dp+8, 6), "stone")
    for x in (4, w-4):
        for y in (3, dp-3): s.box((x, y, 30), (5, 5, 50), "wood")
    s.box((w/2, dp-2, 24), (w-4, 3, 34), "plank"); s.box((w/2, 3, 53), (w+2, 5, 5), "wood")
    s.box((40, 14, 24), (60, 9, 9), "wood"); s.box((40, 14, 24), (60, 9, 9), "wood", rx(.785))
    for i in range(7): s.box((44 + i * 4, 14, 24), (2.2, 13.5, 13.5), "iron", rx(.2 * i), lift=i % 2)
    s.box((58, 9, 13), (3, 3, 20), "iron"); rim(s, (24, 2, 25), 18, 3.4, 14, .2)
    for k in range(7): a = k * math.pi * 2 / 7 + .3; s.box((24 + 20 * math.cos(a), -1, 25 + 20 * math.sin(a)), (3, 6, 3), "brass", ry(-a))
    s.box((24, -1.6, 25), (7, 4, 7), "iron"); s.box((24, -3.8, 25), (3.4, 2, 3.4), "dark")
    roof(s, -3, w+4, -5, dp+5, 55, 22, mats=("tile", "tile", "roof2", "tile", "roof2")); gable(s, w, -2, dp+2, 55, 20, "plank")
    s.box((70, -1, 36), (9, 1.4, 12), "sail"); s.box((70, -2, 36), (5, 1.2, 1.4), "red"); s.box((70, -2, 33), (6, 1.2, 1.4), "blue")
    return s


def pump():
    """Воздушный насос водолазов: два меха на качалке, от них шланг уходит к воде. На стойке сохнет шлем."""
    s = Scene(73)
    s.box((0, 8, 2), (56, 22, 4), "plank"); s.box((0, 8, 20), (4, 4, 34), "wood"); s.box((0, 8, 36), (54, 3.4, 3.4), "wood", ry(.12))
    for x, h in ((-19, 16), (19, 10)):
        for i in range(4): s.frustum((x, 8, 4 + i * h/4), 9.4 - (i % 2) * 1.8, 7.6 + (i % 2) * 1.8, h/4, "cloth", 12)
        s.frustum((x, 8, 4 + h), 9.6, 9.6, 2.4, "wood", 12); s.box((x, 8, 4 + (h + 32)/2), (1.8, 1.8, 28 - h), "iron")
    for i in range(7): a = i * .35; s.box((28 + i * 5, 2 - 6 * math.sin(a), 2.4), (6.6, 3, 3), "rust", rz(-math.cos(a) * .4))
    s.box((-40, 8, 12), (3, 3, 24), "wood"); s.frustum((-40, 8, 22), 8.4, 8.4, 3, "brass", 14); s.frustum((-40, 8, 25), 7.2, 7.4, 8, "brass", 14); s.frustum((-40, 8, 33), 7.2, 3, 4, "brass", 14)
    s.box((-40, .6, 29), (7, 2.4, 7), "dark"); s.box((-40, -.2, 29), (7, 1.4, 1), "copper"); s.box((-40, -.2, 29), (1, 1.4, 7), "copper"); s.box((-47.6, 7, 29), (2, 5, 5), "copper"); s.box((-32.4, 7, 29), (2, 5, 5), "copper")
    return s


def tent():
    """Палатка водолазов из парусины, рядом бочка с пресной водой."""
    s = Scene(79)
    for side in (-1, 1):
        for i in range(6): s.box((-26 + i * 10.4, 14 + side * 9, 17), (10.2, 2, 38), "sail" if i % 3 else "blue", rx(side * .52))
    s.box((0, 14, 34), (68, 2.4, 2.4), "wood")
    for x in (-31, 31): s.box((x, 14, 17), (2.4, 2.4, 36), "wood")
    s.box((8, -5, 6), (15, 2, 13), "dark", rx(-.5)); s.box((3, -7, 9), (6, 1.6, 17), "sail", rx(-.5) @ rz(.3))
    s.frustum((43, 4, 0), 6.4, 7.4, 8, "wood", 12); s.frustum((43, 4, 8), 7.4, 6.4, 8, "wood", 12); s.frustum((43, 4, 7), 8, 8, 2, "iron", 12)
    return s


def crane():
    """Портовый кран: поворотный столб, стрела над водой, на крюке ещё висит литой колокол."""
    s = Scene(83)
    s.box((0, 6, 4), (34, 26, 8), "stone"); s.box((0, 6, 11), (24, 18, 6), "stone2"); s.box((0, 6, 50), (7, 7, 78), "wood")
    s.box((25, 6, 80), (74, 5, 5), "wood", ry(-.42)); s.box((13, 6, 58), (38, 3.6, 3.6), "plank", ry(-.95)); s.box((-14, 6, 34), (3, 3, 48), "wood", ry(.55))
    rim(s, (0, -1, 28), 13, 3.4, 12); s.box((57, 6, 78), (1.6, 1.6, 34), "rope"); s.box((26, 6, 96), (64, 1.2, 1.2), "rope", ry(-.10))
    s.box((57, 6, 60), (4, 4, 4), "rust"); bell(s, 57, 6, 34, 13); return s


def bell(s, x, y, z, r, mat="copper"):
    """Литой колокол: губа, стан, плечи, уши."""
    for r0, r1, z0, h in ((1, .96, 0, .16), (.94, .70, .16, .42), (.70, .58, .58, .52), (.58, .44, 1.10, .28), (.44, .14, 1.38, .16)): s.frustum((x, y, z + z0*r), r*r0, r*r1, h*r, mat, 16)
    s.box((x, y, z + r*1.62), (r*.5, r*.22, r*.3), "rust")


def bells():
    """Колокола, которые так и не отгрузили: стоят на катках, на боках тина."""
    s = Scene(87)
    for x, y, r in ((-24, 10, 15), (6, 4, 18), (31, 12, 11)):
        s.box((x, y, 1.6), (r*2.4, 5, 3), "rot"); s.box((x, y + 8, 1.6), (r*2.4, 4, 3), "rot"); bell(s, x, y, 3, r)
        s.box((x - r*.5, y - r*.86, 3 + r*.3), (r*.7, 2, r*.5), "weed")
    s.box((6, -12, 13), (8, 1.4, 6), "brass"); return s


def barge():
    """Затонувшая баржа: корпус лёг на бок, доски борта разошлись, внутри ящики и один колокол."""
    s = Scene(89); M = rx(.20) @ ry(-.05); n = 17
    for i in range(n):
        x = -72 + i * 9; k = abs(i - 8) / 8; w = 21 * (1 - k ** 3 * .8); h = 13 + 8 * k ** 2
        s.box((x, 10 - w, h/2), (9.2, 3, h), "rot", M, lift=i % 2); s.box((x, 10 + w, h/2 + 4), (9.2, 3, h), "plank", M, lift=i % 2); s.box((x, 10, 2), (9.2, w*2, 3), "rot", M, lift=1)
        if i % 3 == 1: s.box((x, 10 - w - 1.6, h/2 + 1), (2.6, 2, h + 4), "rot", M)
    for x in (-44, -8, 30): s.box((x, 10, 14), (3, 40, 3), "rot", M)
    for x, y, q in ((-27, 14, 12), (-15, 6, 10), (48, 10, 11)): s.box((x, y, 3 + q/2), (q, q, q), "plank", M @ rz(.2)); s.box((x, y, 3 + q/2), (q + .8, 2, q + .8), "rust", M @ rz(.2))
    bell(s, 14, 8, 4, 13); s.box((-58, 10, 26), (3.4, 3.4, 44), "rot", ry(-.35)); weed(s, -50, -12, 13, 7, 9); weed(s, 20, -12, 13, 9, 10); return s


def dive(open_):
    """Водолазный колокол: медный купол с иллюминатором и люком. Плавает, когда в нём есть воздух."""
    s = Scene(91)
    s.frustum((0, 10, 0), 24, 23, 6, "iron", 18); s.frustum((0, 10, 6), 22, 21, 18, "copper", 18); s.frustum((0, 10, 24), 22.6, 22.6, 2.4, "brass", 18); s.frustum((0, 10, 26), 21, 13, 11, "copper", 18); s.frustum((0, 10, 37), 13, 4, 4, "copper", 16)
    s.box((0, 10, 44), (4, 9, 7), "iron"); s.box((0, 10, 48), (10, 3, 3), "iron")
    s.box((-11, -10.4, 15), (11, 4, 11), "brass", rz(-.42)); s.box((-11.4, -11.6, 15), (7, 4, 7), "glow", rz(-.42))
    s.box((8, -11, 13), (17, 3, 20), "brass", rz(.3)); s.box((8.4, -12, 13), (13, 3, 16), "dark" if open_ else "copper", rz(.3))
    if open_: s.box((23, -15, 13), (3, 14, 17), "copper", rz(-.35)); s.box((8.6, -12.8, 9), (5, 2.6, 8), "glow", rz(.3))
    else: rim(s, (8.8, -14, 13), 4, 1.4, 8)
    for k in range(9): a = math.pi * (1.1 + k * .1); s.box((22.4 * math.cos(a), 10 + 22.4 * math.sin(a), 21), (2, 2, 2), "brass")
    return s


def locks():
    """Нижний шлюз: две створки в стене мола, на цепях от ворота плотины."""
    s = Scene(93)
    for x in (-42, 42): wall(s, x - 8, x + 8, 0, 0, 44, "stone", row=6, ln=9); s.box((x, 8, 22), (16, 16, 44), "stone2"); s.box((x, 6, 45), (20, 20, 4), "lime")
    for k in (-1, 1):
        for i in range(5): s.box((k * (4 + i * 7), 3 - i * .7, 18), (6.6, 3, 36), "rot", rz(k * .1), lift=i % 2)
        for z in (7, 20, 33): s.box((k * 17, -.4, z), (34, 1.8, 3), "rust", rz(k * .1))
        for i in range(6): s.box((k * (30 - i * 2), -2, 38 + i * 2.6), (3, 1.6, 2), "iron", lift=i % 2)
    slime(s, -34, 34, -3, 14); return s


def stall():
    """Рыночный ряд: столбы и прилавок стоят, полотно сгнило до лоскутов."""
    s = Scene(97)
    for x in (-26, 26): s.box((x, 0, 17), (3, 3, 34), "rot"); s.box((x, 16, 19), (3, 3, 38), "rot")
    s.box((0, 0, 11), (58, 12, 3), "rot"); s.box((0, -5, 5), (56, 2, 10), "rot", lift=1); s.box((0, 0, 34), (56, 2.4, 2.4), "rot", ry(.03)); s.box((0, 16, 38), (56, 2.4, 2.4), "rot")
    for x, l, c in ((-21, 17, "blue"), (-14, 11, "sail"), (6, 18, "blue"), (13, 14, "sail"), (22, 6, "blue")): s.box((x, 16 - l/2, 38 - l * .11), (6.6, l, 1.2), c, rx(.22))
    for x, c in ((-17, "copper"), (-8, "brass"), (3, "lime"), (12, "copper")): s.frustum((x, 0, 12.5), 3.4, 2.4, 5, c, 10)
    weed(s, -24, -1.4, 33, 4, 10); weed(s, 12, -1.4, 33, 3, 7); return s


def kelp():
    """Высокая ламинария: выросла на улице за тридцать лет."""
    s = Scene(101); r = s.rng
    for x, y, h, q in ((-9, 4, 40, .5), (-3, 0, 52, -.4), (4, 5, 46, .3), (9, 1, 34, -.6), (14, 6, 26, .4), (-15, 1, 24, -.5)):
        n = int(h / 5)
        for i in range(n): s.box((x + q * 5 * math.sin(i * .7), y, i * 5 + 2.5), (4.6 - 3 * i/n + (i % 2), 1.4, 5.8), "weed", ry(q * .6 * math.cos(i * .7)), lift=(i + x) % 2)
    return s


# имя: модель, ширина, высота, ноль модели (x, y), тина на камне
SPEC = {"guild_house": (lambda: house(0), 100, 124, 12, 112, .30), "guild_ruin": (lambda: house(1), 92, 104, 12, 90, .38), "guild_store": (lambda: store(0), 128, 124, 12, 106, .26), "guild_store_open": (lambda: store(1), 128, 124, 12, 106, .26),
        "guild_tower": (tower, 82, 206, 18, 186, .20), "basin": (lambda: basin(0), 88, 60, 44, 36, .25), "basin_rim": (lambda: basin(1), 88, 60, 44, 36, .25), "sluice_wheel": (sluice, 104, 104, 12, 92, .05),
        "air_pump": (pump, 116, 56, 52, 46, 0), "diver_tent": (tent, 96, 62, 38, 50, 0), "port_crane": (crane, 104, 124, 34, 110, .15), "cast_bells": (bells, 92, 54, 44, 42, 0), "sunk_barge": (barge, 164, 78, 80, 56, 0),
        "dive_bell": (lambda: dive(0), 66, 74, 30, 58, 0), "dive_bell_open": (lambda: dive(1), 66, 74, 30, 58, 0), "lock_gate": (locks, 116, 66, 56, 56, .3), "drowned_stall": (stall, 74, 60, 34, 46, 0),
        "kelp": (kelp, 48, 66, 24, 60, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    if name not in ("basin_rim",): shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or [*SPEC]
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, names))

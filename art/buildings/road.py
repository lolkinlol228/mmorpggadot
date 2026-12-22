"""Постройки Западного тракта из трёхмерных блоков: python art/buildings/road.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

from blocks import R, Scene, gable, render, roof, rx, ry, rz, shadow, wall
from build import OUT, door, window

R.update(red=["d0605a", "a8424a", "7e333f", "562636", "331b28"], iron=["b4bac0", "868d97", "626875", "454a58", "2b2f3b"], rope=["d8bd8a", "ab8a5c", "7d623f", "574433", "33292a"])


def rim(s, c, r, w=3.0, n=12, ph=0.2, M=None):
    """Тележное колесо: обод, спицы, ступица. M поворачивает его, если отвалилось."""
    import numpy as np
    M = np.eye(3) if M is None else M
    c = np.array(c, float)
    for k in range(n):
        a = ph + 2 * math.pi * k / n
        s.box(c + M @ np.array([math.cos(a) * (r - 1), 0, math.sin(a) * (r - 1)]), (2.4, w, 2 * r * math.sin(math.pi / n) + 0.6), "wood", M @ ry(-a))
    for k in range(3):
        s.box(c, (2 * r - 2, w * 0.5, 1.5), "plank", M @ ry(-(ph + math.pi * k / 3)))
    s.box(c, (3.4, w + 1.6, 3.4), "iron", M)


def inn():
    """Постоялый двор: каменный низ, жилой верх с тремя окнами, вывеска с колесом и навес для лошадей."""
    s = Scene(31); w = 92; dp = 36
    s.box((w/2, dp/2, 27), (w-3, dp-3, 54), "dark")
    wall(s, 0, w, 0, 0, 25, "stone"); wall(s, 0, dp, w, 0, 25, "stone", face="x")
    s.box((w/2, -2.5, 39), (w+3, 2, 25), "plaster"); s.box((w+2, dp/2-1, 39), (2, dp+3, 25), "plaster")
    for x in (0, 23, 46, 69, w): s.box((x, -4, 39), (3.2, 3, 26), "wood")
    for z in (26, 52): s.box((w/2, -4, z), (w+6, 4, 3.4), "wood"); s.box((w+3.5, dp/2-1, z), (3.4, dp+5, 3.4), "wood")
    for x in (11.5, 80.5): s.box((x, -4, 39), (21, 2, 2.4), "wood", ry(.8 if x < 40 else -.8))
    gable(s, w+2, -5, dp+3, 53, 26, "plank"); roof(s, -6, w+8, -9, dp+6, 52, 29, mats=("tile", "tile", "tile", "tile", "roof2"))
    for x, q in ((20, 24), (74, 18)): s.box((x, dp*.66, 74+q/2), (9, 9, q), "stone2"); s.box((x, dp*.66, 75+q), (12, 12, 3), "stone")
    window(s, 34.5, -4, 39, 9, 10); window(s, 57.5, -4, 39, 9, 10); window(s, 80, -1.2, 14, 9, 9)
    door(s, 46, -1.4); s.box((46, -7, 24), (26, 12, 2), "tile", rx(.45))
    window(s, 14, -1.2, 14, 9, 9)
    s.box((66, -10, 36), (2, 12, 2), "wood"); s.box((66, -14, 28), (1.6, 1.6, 13), "iron")             # вывеска: колесо на цепи
    rim(s, (66, -15, 21), 7, 2, 10)
    for x in (104, 128): s.box((x, 2, 13), (3.2, 3.2, 26), "wood")                                     # навес
    for x in (104, 128): s.box((x, 28, 16), (3.2, 3.2, 32), "wood")
    roof(s, 95, 134, -4, 56, 24, 15, mats=("plank", "plank", "plank", "wood", "plank"))
    s.box((116, 24, 5), (26, 7, 7), "plank"); s.box((116, 24, 9), (23, 5, 3), "rope")
    s.box((116, 3, 13), (25, 2, 2), "wood")
    return s


def toll():
    """Будка сборщика: окошко с полкой, полосатый столб."""
    s = Scene(33); w = 30; dp = 24
    s.box((w/2, dp/2, 15), (w-3, dp-3, 30), "dark"); wall(s, 0, w, 0, 0, 10, "stone"); wall(s, 0, dp, w, 0, 10, "stone", face="x")
    for i in range(8): s.box((2+i*3.75, 0, 20), (3.5, 2, 21), "plank", lift=i % 2)
    for i in range(6): s.box((w, 2+i*4, 20), (2, 3.8, 21), "plank", lift=i % 2)
    for x in (0, w): s.box((x, -1, 16), (3, 3, 32), "wood")
    gable(s, w, -2, dp+2, 30, 16, "plank"); roof(s, -5, w+6, -6, dp+6, 29, 18)
    window(s, 15, -1, 19, 12, 9); s.box((15, -5, 12), (19, 7, 2), "wood")
    return s


def bar():
    """Шлагбаум: полосатая жердь поднята, на конце камень-противовес."""
    s = Scene(35)
    for x in (0,): s.box((x, 0, 10), (5, 5, 21), "wood"); s.box((x, 0, 21), (7, 7, 2), "plank")
    a = -0.62
    for i in range(9):
        q = -10 + i * 7.2
        s.box((q * math.cos(a), -3.6, 17 - q * math.sin(a)), (7.4, 3, 3.2), "sail" if i % 2 else "red", ry(a))
    s.box((-13 * math.cos(a), -3.6, 17 + 13 * math.sin(a)), (7, 6, 7), "stone", ry(a))
    return s


def lookout():
    """Дозорная вышка над трактом: четыре ноги, площадка с перилами, навес и лестница."""
    s = Scene(37); w = 34; dp = 26
    for x in (0, w):
        for y in (0, dp): s.box((x, y, 33), (4, 4, 66), "wood")
    for z in (14, 34):
        s.box((w/2, 0, z), (w, 2, 2.4), "wood"); s.box((w, dp/2, z), (2, dp, 2.4), "wood")
    s.box((w/2, -.6, 24), (40, 1.6, 2.2), "plank", ry(.55)); s.box((w/2, -.6, 24), (40, 1.6, 2.2), "plank", ry(-.55))
    for i in range(10): s.box((-3+i*4.4, dp/2, 47), (4.1, dp+9, 3), "plank", lift=i % 2)
    s.box((w/2, -3, 57), (w+8, 2, 2.4), "wood"); s.box((w+3.5, dp/2, 57), (2, dp+6, 2.4), "wood")
    for i in range(6): s.box((-2+i*7.6, -3, 53), (2, 2, 9), "plank")
    roof(s, -7, w+8, -8, dp+8, 68, 16, mats=("plank", "plank", "wood", "plank", "plank"))
    for x in (5, 14): s.box((x, -9, 23), (2, 2, 49), "plank", rx(-.12))
    for i in range(8): s.box((9.5, -11.4+i*.72, 4+i*5.8), (10, 2, 1.6), "wood")
    return s


def crane():
    """Кран каменоломни: столб с укосиной, ворот и глыба на верёвке."""
    s = Scene(39)
    s.box((0, 4, 2), (30, 6, 4), "wood"); s.box((0, 4, 2), (6, 26, 4), "wood")
    s.box((0, 4, 34), (5, 5, 64), "wood")
    s.box((19, 4, 61), (56, 4, 4), "wood", ry(-.16)); s.box((12, 4, 49), (30, 3, 3), "plank", ry(-.85))
    s.box((-9, 4, 14), (3, 3, 26), "wood", ry(.55)); rim(s, (0, -3, 18), 9, 3, 12)
    s.box((43, 4, 47), (1.4, 1.4, 38), "rope"); s.box((-1, 1, 40), (1.4, 1.4, 44), "rope", ry(.02))
    s.box((43, 4, 21), (18, 13, 12), "stone"); s.box((43, 4, 21), (2, 14, 13), "rope")
    return s


def wagon(cover=True, load=False, left=False):
    """Повозка обоза боком: кузов из досок, четыре колеса, дуги с парусиной."""
    s = Scene(41); w = 54; dp = 22
    for x in (9, 45): s.box((x, dp/2, 9), (3, dp+6, 3), "wood")
    for x in (9, 45): rim(s, (x, dp+2, 9), 9)
    s.box((w/2, dp/2, 13), (w, dp, 4), "wood")
    for i, z in enumerate((17, 21.4, 25.8)): s.box((w/2, 0, z), (w+2, 2, 4), "plank", lift=i % 2); s.box((w, dp/2, z), (2, dp, 4), "plank", lift=1 - i % 2); s.box((0, dp/2, z), (2, dp, 4), "plank"); s.box((w/2, dp, z), (w, 2, 4), "plank")
    for x in (2, 18, 36, 52): s.box((x, -1.6, 21), (2.6, 2, 16), "wood")
    if cover:
        n = 9
        for i in range(n):
            a = math.pi * (i + .5) / n
            s.box((w/2, dp/2 - math.cos(a) * (dp/2+1), 27 + math.sin(a) * 19), (w+5, 7.0, 2), "sail", rx(math.pi/2 - a))
        for x in (0, 18, 36, w):
            for i in range(n):
                a = math.pi * (i + .5) / n
                s.box((x, dp/2 - math.cos(a) * (dp/2+2.2), 27 + math.sin(a) * 20.4), (2.2, 7.4, 1.4), "rope", rx(math.pi/2 - a))
        s.box((w-1, dp/2, 34), (1, dp-3, 14), "dark")
    if load:
        for x, y, q in ((12, 8, 12), (27, 12, 14), (42, 8, 11)): s.box((x, y, 28+q/2), (q, q-2, q), "plank", rz(.1)); s.box((x, y, 28+q/2), (q+.8, 2, q+.8), "iron", rz(.1))
        s.frustum((33, 3, 28), 4.5, 4.5, 11, "wood", 10)
    for x in (9, 45): rim(s, (x, -4.4, 9), 9)
    if left:                                                      # запряжена: оглобли идут к лошади слева
        for y in (2, 16): s.box((-16, y, 14), (32, 2, 2.2), "wood", ry(.08))
        return s
    s.box((63, dp/2, 8), (20, 2.4, 2.4), "wood", ry(.32)); s.box((71, dp/2, 5), (2.4, 16, 2.4), "wood")
    return s


def wreck():
    """Разбитая повозка: осела на угол, колесо отлетело, парусина порвана."""
    s = Scene(43); w = 50; dp = 22; M = ry(.24) @ rx(-.05); r = s.rng
    at = lambda x, y, z: tuple(M @ __import__("numpy").array([x - w/2, y, z]) + [w/2, 0, 9])
    s.box(at(w/2, dp/2, 0), (w, dp, 4), "wood", M)
    for i, z in enumerate((4, 8.4, 12.8)):
        l = (w, w-9, w-24)[i]
        s.box(at(l/2, 0, z), (l, 2, 4), "plank", M, lift=i % 2); s.box(at(w/2, dp, z), (w, 2, 4), "plank", M)
        s.box(at(0, dp/2, z), (2, dp, 4), "plank", M)
    for x, h in ((2, 34), (17, 27), (33, 12)): s.box(at(x, 0, h/2), (2, 2, h), "wood", M); s.box(at(x, dp, h/2), (2, 2, h), "wood", M)
    s.box(at(10, 5, 29), (21, 15, 1.4), "sail", M @ rx(.5)); s.box(at(8, -1.6, 20), (13, 1.2, 14), "sail", M @ ry(.1)); s.box(at(20, 15, 27), (12, 11, 1.2), "sail", M @ rx(-.5))
    rim(s, (8, -4, 9), 9); rim(s, (66, 2, 2), 9, 3, 12, .5, rx(math.pi/2 - .12))
    for x, y, a in ((58, -8, .4), (44, -9, -.3), (28, -10, .1), (74, 14, 1.1)): s.box((x, y, 1), (13 + r.random()*5, 3, 1.8), "plank", rz(a))
    s.box((34, -8, 5), (10, 9, 10), "plank", rz(.4)); s.box((34, -8, 5), (10.6, 2, 10.6), "iron", rz(.4))
    return s


def stones():
    """Тёсаные глыбы, приготовленные к вывозу, на катках."""
    s = Scene(45)
    for x in (4, 18, 34, 48): s.box((x, 6, 1.6), (3, 24, 3), "wood")
    for x, y, z, a in ((11, 6, 9, 0), (29, 7, 9, .05), (46, 6, 9, -.04), (20, 7, 21, .08), (38, 6, 21, 0)): s.box((x, y, z), (16.4, 15, 11.6), "stone" if (x + z) % 2 else "stone2", rz(a))
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"inn": (inn, 168, 130, 10, 122, .2), "toll_booth": (toll, 56, 70, 8, 62, .18), "toll_bar": (bar, 70, 64, 14, 56, 0), "lookout": (lookout, 62, 105, 10, 96, .1),
        "quarry_crane": (crane, 84, 87, 20, 78, 0), "wagon": (lambda: wagon(), 88, 66, 6, 58, 0), "wagon_open": (lambda: wagon(False, True), 88, 60, 6, 52, 0),
        "wagon_left": (lambda: wagon(left=True), 104, 66, 34, 58, 0), "wagon_wreck": (wreck, 92, 61, 6, 52, 0), "cut_stones": (stones, 64, 48, 4, 40, .12)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

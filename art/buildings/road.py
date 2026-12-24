"""Постройки Западного тракта из трёхмерных блоков: python art/buildings/road.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor


from blocks import R, Scene, render, ry, shadow
from build import OUT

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


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"toll_bar": (bar, 70, 64, 14, 56, 0),
        "quarry_crane": (crane, 84, 87, 20, 78, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

"""Постройки Перекрёстка из трёхмерных блоков: python art/buildings/crossing.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from blocks import R, Scene, render, rx, ry, shadow
from build import OUT
import road   # noqa: F401  цвета red, iron, rope

R.update(gold=["ffe6a0", "e0ac50", "b47c3a", "7a522e", "442c1c"], teal=["7fb0a8", "568a88", "3f6a70", "2f4c56", "22343e"], wine=["b8685c", "8e4450", "68303e", "482434", "2a1622"])


def awning(s, x, w, y, z, c, dp=15):
    """Полосатый навес: полосы ткани идут от стены к покупателю, по краю фестоны."""
    n = round(w / 5)
    for i in range(n):
        m = c if i % 2 else "sail"
        s.box((x + (i + .5) * w / n, y - dp / 2, z), (w / n + .2, dp + 2, 1.8), m, rx(.5))
        s.box((x + (i + .5) * w / n, y - dp + .4, z - 6.4), (w / n - .6, 1.4, 4 - (i % 2)), m)


def scales():
    """Городские весы на каменном помосте: взвешивают возы и осколки. Слева груз, справа гири."""
    s = Scene(55)
    for i, q in enumerate((0, 5)): s.box((0, 8, 2 + i * 4), (62 - q * 2, 26 - q, 4), "stone" if i else "stone2")
    s.box((0, 8, 12), (12, 10, 8), "stone"); s.box((0, 8, 37), (5, 5, 52), "wood"); s.box((0, 8, 16), (8, 8, 3), "iron")
    s.box((0, 5, 60), (62, 3.4, 4), "wood", ry(-.05)); s.box((0, 3, 60), (9, 3, 9), "gold", ry(.78)); s.box((0, 5, 66), (3, 3, 7), "gold")
    for x, z in ((-28, 61.4), (28, 58.6)):
        for q in (-7, 7): s.box((x + q / 2, 4, z - 16), (1, 1, 33), "iron", ry(-q / 32))
        s.box((x, 4, z - 33), (20, 14, 2.4), "gold"); s.box((x, -3.4, z - 32), (20, 1.4, 3.4), "gold")
    s.box((-29, 4, 34), (11, 9, 9), "plank"); s.box((-29, 4, 34), (11.8, 2, 9.8), "iron")
    for x, q in ((22, 5), (29, 7), (34.5, 4)): s.frustum((x, 4, 27), q * .62, q * .5, q, "iron", 10); s.box((x, 4, 28.4 + q), (1.6, 1.6, 2), "iron")
    return s


def gong():
    """Гонг у входа в круг: бронзовый диск в деревянной раме."""
    s = Scene(61)
    for x in (-13, 13): s.box((x, 0, 16), (3.4, 3.4, 32), "wood"); s.box((x, 0, 1.6), (4, 14, 3), "wood")
    s.box((0, 0, 32), (36, 4, 3.6), "wood")
    for x in (-6, 6): s.box((x, 0, 28), (1, 1, 7), "rope")
    for k, (q, c) in enumerate(((9.6, "gold"), (7, "gold"), (3, "gold"))):
        for i in range(14):
            a = math.tau * (i + .5) / 14
            s.box((math.cos(a) * q / 2, -k * .9, 17 + math.sin(a) * q / 2), (q, 2, 2 * q * math.sin(math.pi / 14) + .4), c, ry(-a), lift=k % 2)
    return s


def table():
    """Столик напёрсточника: складные ноги, зелёное сукно."""
    s = Scene(63)
    for x in (-24, 24): s.box((x, 6, 7), (2.4, 2.4, 15), "wood", ry(.24 if x < 0 else -.24)); s.box((x, 15, 7), (2.4, 2.4, 15), "wood", ry(-.24 if x < 0 else .24))
    s.box((0, 10, 15), (66, 20, 2.6), "wood"); s.box((0, 10, 16.6), (62, 17, 1.4), "teal")
    s.box((0, -.4, 12), (64, 1.6, 5), "wine")
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"city_scales": (scales, 86, 96, 40, 88, .1),
        "gong": (gong, 48, 50, 22, 42, 0), "shell_table": (table, 78, 42, 36, 34, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

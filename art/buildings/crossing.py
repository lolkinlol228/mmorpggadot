"""Постройки Перекрёстка из трёхмерных блоков: python art/buildings/crossing.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from blocks import R, Scene, render, rx, ry, shadow
from build import OUT
import road   # noqa: F401  цвета red, iron, rope

R.update(gold=["ffe6a0", "e0ac50", "b47c3a", "7a522e", "442c1c"], teal=["7fb0a8", "568a88", "3f6a70", "2f4c56", "22343e"], wine=["b8685c", "8e4450", "68303e", "482434", "2a1622"])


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
SPEC = {"gong": (gong, 48, 50, 22, 42, 0), "shell_table": (table, 78, 42, 36, 34, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

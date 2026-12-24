"""Постройки Перекрёстка из трёхмерных блоков: python art/buildings/crossing.py [имя ...]. Кадры и тени в assets/custom/props."""
import sys
from concurrent.futures import ProcessPoolExecutor

from blocks import R, Scene, render, ry, shadow
from build import OUT
import road   # noqa: F401  цвета red, iron, rope

R.update(gold=["ffe6a0", "e0ac50", "b47c3a", "7a522e", "442c1c"], teal=["7fb0a8", "568a88", "3f6a70", "2f4c56", "22343e"], wine=["b8685c", "8e4450", "68303e", "482434", "2a1622"])


def table():
    """Столик напёрсточника: складные ноги, зелёное сукно."""
    s = Scene(63)
    for x in (-24, 24): s.box((x, 6, 7), (2.4, 2.4, 15), "wood", ry(.24 if x < 0 else -.24)); s.box((x, 15, 7), (2.4, 2.4, 15), "wood", ry(-.24 if x < 0 else .24))
    s.box((0, 10, 15), (66, 20, 2.6), "wood"); s.box((0, 10, 16.6), (62, 17, 1.4), "teal")
    s.box((0, -.4, 12), (64, 1.6, 5), "wine")
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"shell_table": (table, 78, 42, 36, 34, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

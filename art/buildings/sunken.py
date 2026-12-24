"""Постройки Утонувшего города из трёхмерных блоков: python art/buildings/sunken.py [имя ...]. Кадры и тени в assets/custom/props.

Город старый и тридцать лет стоял в воде: низ стен в тине, черепица местами слетела, медь позеленела."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor


from blocks import R, Scene, render, ry, rz, shadow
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


def bell(s, x, y, z, r, mat="copper"):
    """Литой колокол: губа, стан, плечи, уши."""
    for r0, r1, z0, h in ((1, .96, 0, .16), (.94, .70, .16, .42), (.70, .58, .58, .52), (.58, .44, 1.10, .28), (.44, .14, 1.38, .16)): s.frustum((x, y, z + z0*r), r*r0, r*r1, h*r, mat, 16)
    s.box((x, y, z + r*1.62), (r*.5, r*.22, r*.3), "rust")


def kelp():
    """Высокая ламинария: выросла на улице за тридцать лет."""
    s = Scene(101); r = s.rng
    for x, y, h, q in ((-9, 4, 40, .5), (-3, 0, 52, -.4), (4, 5, 46, .3), (9, 1, 34, -.6), (14, 6, 26, .4), (-15, 1, 24, -.5)):
        n = int(h / 5)
        for i in range(n): s.box((x + q * 5 * math.sin(i * .7), y, i * 5 + 2.5), (4.6 - 3 * i/n + (i % 2), 1.4, 5.8), "weed", ry(q * .6 * math.cos(i * .7)), lift=(i + x) % 2)
    return s


# имя: модель, ширина, высота, ноль модели (x, y), тина на камне
SPEC = {"basin": (lambda: basin(0), 88, 60, 44, 36, .25), "basin_rim": (lambda: basin(1), 88, 60, 44, 36, .25),
        "kelp": (kelp, 48, 66, 24, 60, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    if name not in ("basin_rim",): shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or [*SPEC]
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, names))

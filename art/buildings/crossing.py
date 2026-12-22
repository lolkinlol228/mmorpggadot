"""Постройки Перекрёстка из трёхмерных блоков: python art/buildings/crossing.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from blocks import R, Scene, gable, render, roof, rx, ry, rz, shadow, wall
from build import OUT, door, window
import road   # noqa: F401  цвета red, iron, rope

R.update(gold=["ffe6a0", "e0ac50", "b47c3a", "7a522e", "442c1c"], teal=["7fb0a8", "568a88", "3f6a70", "2f4c56", "22343e"], wine=["b8685c", "8e4450", "68303e", "482434", "2a1622"])


def awning(s, x, w, y, z, c, dp=15):
    """Полосатый навес: полосы ткани идут от стены к покупателю, по краю фестоны."""
    n = round(w / 5)
    for i in range(n):
        m = c if i % 2 else "sail"
        s.box((x + (i + .5) * w / n, y - dp / 2, z), (w / n + .2, dp + 2, 1.8), m, rx(.5))
        s.box((x + (i + .5) * w / n, y - dp + .4, z - 6.4), (w / n - .6, 1.4, 4 - (i % 2)), m)


def exchange():
    """Меняльный дом: крепкий каменный низ без лишних окон, решётки, над дверью весы, наверху жильё с балконом."""
    s = Scene(51); w = 84; dp = 36
    s.box((w/2, dp/2, 30), (w-3, dp-3, 60), "dark"); wall(s, 0, w, 0, 0, 31, "stone"); wall(s, 0, dp, w, 0, 31, "stone", face="x")
    s.box((w/2, -1.6, 45), (w+2, 2, 26), "plaster"); s.box((w+1.6, dp/2, 45), (2, dp+2, 26), "plaster")
    for x in (0, 28, 56, w): s.box((x, -3, 45), (3.2, 3, 27), "wood")
    for z in (32, 58): s.box((w/2, -3, z), (w+5, 4, 3.4), "wood"); s.box((w+3, dp/2, z), (3.4, dp+4, 3.4), "wood")
    gable(s, w+2, -4, dp+3, 59, 26, "plank"); roof(s, -6, w+8, -8, dp+6, 58, 29)
    s.box((70, dp*.66, 88), (9, 9, 22), "stone2"); s.box((70, dp*.66, 99), (12, 12, 3), "stone")
    window(s, 14, -3, 45, 9, 10); window(s, 42, -3, 45, 9, 11); window(s, 70, -3, 45, 9, 10, False)
    for i in range(9): s.box((26.5 + i * 3.9, -11, 37), (1.6, 1.6, 9), "wood")                         # балкон
    s.box((42, -11, 42), (36, 2, 2), "plank"); s.box((42, -7, 32), (36, 10, 2.4), "plank")
    door(s, 42, -1.6)
    for x in (15, 69):                                                                                 # окна кассы за решёткой
        window(s, x, -1.2, 15, 12, 10)
        for i in range(4): s.box((x - 4.5 + i * 3, -4, 15), (1, 1.2, 12), "iron")
    s.box((42, -5, 27), (20, 1.6, 1.8), "gold"); s.box((42, -5, 28.4), (2, 2, 5), "gold")              # вывеска: весы
    for x in (33, 51): s.box((x, -5, 24.6), (.9, 1, 4), "gold"); s.box((x, -5, 22.4), (7, 3, 1.6), "gold")
    return s


def arcade():
    """Торговый ряд: три лавки под общей крышей, у каждой свой навес и товар."""
    s = Scene(53); w = 108; dp = 26
    s.box((w/2, dp*.7, 19), (w-3, dp*.6, 38), "dark"); wall(s, 0, dp, w, 0, 12, "stone", face="x")
    for i in range(7): s.box((w, 2+i*4, 25), (2, 3.8, 26), "plank", lift=i % 2)
    for x in (0, 36, 72, w): s.box((x, 0, 20), (3.4, 3.4, 40), "wood")
    s.box((w/2, 0, 39), (w+4, 3.6, 3.4), "wood")
    gable(s, w, -2, dp+2, 39, 18, "plank"); roof(s, -5, w+6, -5, dp+5, 38, 20, mats=("tile", "tile", "tile", "tile", "roof2"))
    for x, c in ((2, "wine"), (38, "teal"), (74, "gold")): awning(s, x, 32, 0, 32, c)
    for k in range(3):
        x0 = 2 + k * 36
        for i in range(8): s.box((x0 + 2 + i * 4, -4, 5), (3.8, 9, 10), "plank", lift=i % 2)
        s.box((x0 + 16, -4, 10.6), (33, 11, 1.8), "wood"); s.box((x0 + 16, 9, 21), (30, 2, 1.6), "plank")
    for i, c in enumerate(("teal", "red", "gold", "moss")): s.frustum((7 + i * 7, -4, 11.5), 2.2, 1.4, 5, c, 8); s.box((7 + i * 7, -4, 17.4), (1.2, 1.2, 2), "wood")   # пузырьки
    for i, c in enumerate(("wine", "teal", "sail")): s.box((46 + i * 9, -4, 13.4), (8, 8, 4), c); s.box((46 + i * 9, -4, 16.6), (7.4, 7, 2.6), "red" if i == 2 else "sail")   # ткани
    for i in range(3): s.box((82 + i * 9, -4, 13), (8, 8, 4), "wood"); [s.box((80 + i * 9 + q % 2 * 4, -6 + q // 2 * 4, 16), (3, 3, 2.6), ("red", "gold", "moss")[i]) for q in range(4)]   # лотки
    for i, c in enumerate(("gold", "iron", "gold", "iron", "red")): s.box((80 + i * 6, 8, 24), (3, 2, 5), c)
    return s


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


def stable():
    """Подворье: длинная конюшня на четыре стойла, наверху сеновал."""
    s = Scene(57); w = 120; dp = 32
    s.box((w/2, dp/2 + 3, 20), (w-3, dp-6, 40), "dark"); wall(s, 0, dp, w, 0, 10, "stone", face="x")
    for i in range(8): s.box((w, 2+i*4, 24), (2, 3.8, 28), "plank", lift=i % 2)
    for i in range(30): s.box((2 + i * 4, 0, 34), (3.8, 2, 12), "plank", lift=i % 2)
    for x in (0, 30, 60, 90, w): s.box((x, -1, 20), (4, 4, 40), "wood"); wall(s, max(0, x - 3), min(w, x + 3), -1.4, 0, 7, "stone")
    s.box((w/2, -1.6, 28), (w+4, 3.6, 3.4), "wood"); s.box((w/2, -1.6, 40), (w+4, 3.6, 3), "wood")
    for k in range(4):                                                                                 # створки, над ними темнота стойла и сено
        for i in range(6): s.box((5 + k * 30 + i * 4.1, -1, 8), (3.9, 2, 15), "plank", lift=i % 2)
        s.box((15 + k * 30, -2.4, 13), (24, 1.6, 2), "wood"); s.box((15 + k * 30, -2.4, 4), (24, 1.6, 2), "wood"); s.box((15 + k * 30, 3, 17), (20, 5, 3), "rope")
    gable(s, w, -2, dp+2, 41, 24, "plank"); roof(s, -6, w+7, -7, dp+6, 40, 27, mats=("plank", "plank", "wood", "plank", "plank"))
    s.box((60, -5, 51), (20, 10, 17), "wood"); s.box((60, -10.4, 50), (15, 1.4, 13), "dark"); s.box((60, -11, 46), (14, 2, 6), "rope")   # окно сеновала
    s.box((60, -7, 61), (15, 14, 2), "plank", ry(.62)); s.box((66, -7, 60), (16, 14, 2), "plank", ry(-.62))
    return s


def stands():
    """Скамьи для зрителей у кулачного круга: три ряда, сзади навес от солнца."""
    s = Scene(59); w = 118
    for k in range(3):
        for i in range(10): s.box((6 + i * 11.8, 4 + k * 10, 8 + k * 8), (11.4, 9, 2.4), "plank", lift=i % 2)
        for x in (1, 40, 79, w - 1): s.box((x, 4 + k * 10, 4 + k * 4), (3, 3, 8 + k * 8), "wood")
        s.box((w/2, k * 10, 5 + k * 8), (w, 1.6, 2), "wood")
    for x in (1, 40, 79, w - 1): s.box((x, 31, 24), (3.4, 3.4, 48), "wood"); s.box((x, 12, 27), (2.6, 2.6, 42), "wood")
    n = 12
    for i in range(n): s.box((-1 + (i + .5) * (w + 4) / n, 20, 49), ((w + 4) / n + .2, 28, 1.8), "wine" if i % 2 else "sail", rx(.12))
    for i in range(n): s.box((-1 + (i + .5) * (w + 4) / n, 6, 45), ((w + 4) / n - .6, 1.4, 4), "wine" if i % 2 else "sail")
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
SPEC = {"exchange": (exchange, 116, 142, 10, 134, .12), "arcade": (arcade, 136, 98, 14, 90, 0), "city_scales": (scales, 86, 96, 40, 88, .1), "stable": (stable, 152, 108, 12, 100, .1),
        "stands": (stands, 140, 84, 8, 76, 0), "gong": (gong, 48, 50, 22, 42, 0), "shell_table": (table, 78, 42, 36, 34, 0)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SPEC)
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))

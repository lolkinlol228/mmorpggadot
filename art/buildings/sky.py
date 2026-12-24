"""Постройки Парящих скал из трёхмерных блоков: python art/buildings/sky.py [имя ...]. Кадры и тени в assets/custom/props.

Мельничная гора: побелка, дранка, парусина, железо. После раскола люди поставили подъёмник, ветродуи и канатные спуски."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

from blocks import R, Scene, render, rx, ry, rz, shadow
from build import OUT, door, window
from road import rim
import sunken  # noqa: F401  (латунь, медь, гнильё)

R.update(shingle=["b58f68", "93704f", "70533f", "4f3b33", "33272a"], shingle2=["c4a37c", "a07e5a", "7a5d46", "573f35", "382a2b"], white=["f0e6cc", "d2c3a2", "a89a80", "7c7064", "4e4648"],
         ink=["6f9cb4", "46718e", "31526e", "233a54", "18283c"], granite=["b8b4ae", "95929a", "74727e", "54525f", "3a3845"], granite2=["c6c1b6", "a29ea2", "7e7b86", "5b5966", "3f3d4a"],
         spark=["f2ffff", "a8ecff", "5cb8ec", "3a7cc4", "28508c"], straw=["ecd48c", "c8a85c", "9c7e42", "6e5834", "46382a"])


def ring(s, c, r, w, mat, n=16, thick=3.0, a0=0.0, a1=2 * math.pi):
    """Обод стоймя, лицом к зрителю."""
    for k in range(n):
        a = a0 + (a1 - a0) * (k + .5) / n
        s.box((c[0] + r * math.cos(a), c[1], c[2] + r * math.sin(a)), (thick, w, (a1 - a0) * r / n + 1.0), mat, ry(-a), lift=k % 2)


def fan(ph=0.0):
    """Ветродуй: мельничные лопасти в железном обруче на поворотном круге. Раньше такой гнал воздух в горн, теперь его развернули к соседнему острову."""
    s = Scene(201); c = (0, 8, 38)
    s.frustum((0, 10, 0), 25, 25, 4, "granite", 18); s.frustum((0, 10, 4), 21, 21, 3, "iron", 18)
    for x in (-19, 19): s.box((x, 10, 20), (5, 9, 30), "wood", ry(-.16 * (1 if x > 0 else -1))); s.box((x * .9, 1, 12), (4, 14, 4), "plank", rx(-.7))
    s.box((0, 10, 8), (44, 12, 4), "plank")
    s.box((0, 15, 38), (6, 16, 6), "iron")
    for k in range(5):
        a = k * 2 * math.pi / 5 + .3 + ph; M = ry(-a) @ rx(.35)
        s.box((c[0] + 13 * math.cos(a), 9, c[2] + 13 * math.sin(a)), (22, 1.6, 13), "sail" if k else "red", M); s.box((c[0] + 12 * math.cos(a), 7.6, c[2] + 12 * math.sin(a)), (24, 1.6, 2), "wood", M)
    ring(s, c, 26.5, 13, "iron", 22, 2.4); ring(s, (0, 1.6, 38), 26.5, 2, "brass", 22, 3.4)
    s.box((0, 5, 38), (8, 5, 8), "brass", ry(.78)); s.box((0, 2.4, 38), (4, 2, 4), "iron")
    s.box((30, 4, 13), (3, 3, 24), "iron", ry(.3)); s.box((34, 3, 25), (4, 4, 4), "red")
    return s


def mast():
    """Мачта с громоотводом: железный штырь, от него цепь в землю. За неё держатся, когда дует."""
    s = Scene(213)
    s.frustum((0, 0, 0), 10, 8, 7, "granite", 12); s.frustum((0, 0, 7), 4, 2.6, 70, "wood", 10)
    for z in (14, 34, 54): s.frustum((0, 0, z), 4.6 - z * .02, 4.6 - z * .02, 3.4, "iron", 10)
    s.box((0, 0, 60), (22, 2.4, 2.4), "wood"); s.frustum((0, 0, 77), 1.6, .8, 17, "iron", 8); s.frustum((0, 0, 82), 3, 3, 3, "brass", 10)
    for i in range(14): s.box((5.6 - i * .02, -3, 10 + i * 4.6), (1.8, 1.4, 3), "iron", lift=i % 2)
    for i in range(3): s.box((6 + i * 3, -4 - i * 1.6, 3 - i), (3.4, 2, 1.8), "iron", rz(-.4))
    return s


def vane(kind):
    """Флюгер на каменном столбе: кот, рыба или петух. На столбе зарубки: какой по счёту ветер он ловит, считает sky.gd."""
    s = Scene(217 + kind)
    for i in range(5): q = 14 - i * 1.4; s.box((0, 5, 4 + i * 8), (q, q, 8), "granite" if i % 2 else "granite2", rz(.05 * (i % 3 - 1)))
    s.box((0, 5, 42), (13, 13, 4), "granite"); s.box((0, 5, 51), (2, 2, 16), "iron"); s.box((0, 5, 50), (20, 1.6, 1.6), "iron"); s.box((0, 5, 50), (1.6, 20, 1.6), "iron")
    y, m = 5, "brass"
    if kind == 0:                                                                         # кот выгнул спину
        for x, z, a, b in ((-5, 64, 7, 6), (0, 66, 8, 7), (5, 65, 7, 7), (-10, 68, 7, 7)): s.box((x, y, z), (a, 2.4, b), m)
        for x in (-7, -3, 4, 7): s.box((x, y, 60), (1.8, 2.4, 5), m)
        for x in (-12.4, -8): s.box((x, y, 72.6), (2, 2.2, 3), m, ry(.2))
        for x, z, a in ((9, 70, -.5), (11, 74, .1), (9.6, 78, .7)): s.box((x, y, z), (2, 2.2, 5.6), m, ry(a))
    elif kind == 1:                                                                       # рыба с раздвоенным хвостом
        for x, a, b in ((-9, 5, 5), (-5, 5, 9), (0, 6, 11), (5, 5, 8), (9, 4, 4)): s.box((x, y, 66), (a, 2.4, b), m)
        s.box((13, y, 69), (8, 2.2, 2.6), m, ry(-.7)); s.box((13, y, 63), (8, 2.2, 2.6), m, ry(.7)); s.box((0, y, 72.6), (7, 2.2, 3), m, ry(.2)); s.box((-7, y - 1.6, 67), (1.6, 1, 1.6), "dark")
    else:                                                                                 # петух: грудь, гребень, хвост серпами
        for x, z, a, b in ((-4, 65, 8, 8), (2, 65, 8, 6), (-7, 70, 5, 8), (-8, 75, 5, 5)): s.box((x, y, z), (a, 2.4, b), m)
        s.box((-12, y, 74.4), (4, 2, 1.8), m); s.box((-8, y, 78.6), (5, 2, 2.4), "red"); s.box((-10, y, 71), (1.8, 2, 2.6), "red")
        for z, a in ((69, -.2), (72, -.7), (75, -1.1)): s.box((8, y, z), (10, 2.2, 2.4), m, ry(a))
        s.box((-1, y, 60), (1.8, 2.2, 4), m)
    return s


def valves():
    """Воздушный узел: три медные трубы из земли, на каждой вентиль и медный зверь с флюгера. Гонят ветер к верхнему острову."""
    s = Scene(223)
    s.box((0, 14, 4), (96, 26, 8), "granite"); s.box((0, 15, 9), (90, 20, 3), "granite2")
    for i, x in enumerate((-32, 0, 32)):
        s.frustum((x, 16, 10), 9, 9, 4, "brass", 14); s.frustum((x, 16, 14), 7.4, 7.4, 26, "copper", 14); s.frustum((x, 16, 26), 8.6, 8.6, 3, "brass", 14); s.frustum((x, 16, 40), 7.4, 12, 12, "copper", 14); s.frustum((x, 16, 52), 12.6, 12.6, 2.4, "brass", 14); s.frustum((x, 16, 53.4), 10, 10, 1.4, "dark", 14)
        s.box((x, 5, 22), (3, 10, 3), "iron"); ring(s, (x, 1, 22), 7, 2.2, "red", 12, 2.4)
        for a in (0, 1.05, 2.1): s.box((x, 1, 22), (13, 1.6, 1.6), "iron", ry(a))
        s.box((x, 1.4, 38), (11, 2, 9), "wood")
        if i == 0:
            s.box((x + .6, 0, 37), (6, 1.4, 3), "brass"); s.box((x - 3, 0, 39), (3, 1.4, 3), "brass"); s.box((x - 3.6, 0, 41), (1, 1.4, 1.6), "brass"); s.box((x + 4, 0, 40), (1.2, 1.4, 4), "brass")
        elif i == 1:
            s.box((x - 1, 0, 38), (6, 1.4, 4), "brass"); s.box((x + 3.4, 0, 39.4), (3, 1.4, 1.4), "brass", ry(-.6)); s.box((x + 3.4, 0, 36.6), (3, 1.4, 1.4), "brass", ry(.6))
        else:
            s.box((x, 0, 37), (5, 1.4, 4), "brass"); s.box((x - 2.4, 0, 40), (2.4, 1.4, 3), "brass"); s.box((x - 2.4, 0, 42), (2.4, 1.4, 1.2), "red"); s.box((x + 3, 0, 40), (1.4, 1.4, 4), "brass", ry(.4))
    s.box((0, 25, 18), (80, 5, 5), "copper")
    return s


def slide():
    """Канатный спуск: столб с роликом, канат уходит за край, на крюке ремень."""
    s = Scene(227)
    s.box((0, 6, 3), (18, 16, 6), "granite"); s.box((0, 6, 30), (6, 6, 56), "wood"); s.box((8, 6, 20), (4, 4, 36), "plank", ry(-.42)); s.box((0, 2, 54), (26, 4, 4), "wood")
    rim(s, (0, -1, 50), 7, 2.4, 10); s.box((-9, 0, 44), (1.6, 1.6, 16), "rope"); ring(s, (-9, 0, 31), 5, 2, "red", 10, 2.0)
    for i in range(3): s.frustum((12, 0, i * 3), 6.6, 6.6, 2.6, "rope", 12)
    return s


def nest():
    """Гнездо грифона: брёвна с моста, тряпьё, кости и чей-то сундучок."""
    s = Scene(237); r = s.rng
    for i in range(40):
        a = i * 2.4; q = 21 + r.random() * 6; s.box((q * math.cos(a), 12 + q * .8 * math.sin(a), 3 + (i % 4) * 2.6), (20 + r.random() * 9, 2.6, 2.6), ("wood", "plank", "rot", "straw")[i % 4], rz(a + 1.4 + r.random() * .5) @ ry(r.random() * .3 - .15))
    s.frustum((0, 12, 1), 17, 17, 4, "straw", 14); s.box((-5, 10, 9), (15, 10, 8), "wood"); s.box((-5, 10, 14), (16, 11, 3), "plank"); s.box((-5, 4.6, 10), (3, 1.4, 4), "brass")
    for x, y in ((9, 13), (13, 8)): s.frustum((x, y, 5), 4.4, 2.6, 8, "white", 12)
    s.box((-20, -4, 8), (12, 1.6, 8), "red", rz(.4) @ rx(.6))
    return s


def tower():
    """Дом третьего мастера: круглая башня с медным куполом и трубой к звёздам. По карнизу висят пробные колокольчики."""
    s = Scene(239); cy = 20; n = 16
    s.frustum((0, cy, 0), 20, 18, 58, "dark", n)
    for i in range(10):
        rad = 21.5 - i * .24
        for k in range(n): a = 2 * math.pi * (k + (.5 if i % 2 else 0)) / n; s.box((rad * math.cos(a), cy + rad * math.sin(a), i * 5.8 + 2.9), (4 + s.rng.choice([0, 0, .8, 1.2]), 2 * rad * math.sin(math.pi / n) + .5, 5.8), s.rng.choice(["granite", "granite2", "white"]), rz(a))
    s.frustum((0, cy, 58), 23, 23, 3.4, "wood", n)
    s.frustum((0, cy, 61), 21, 20, 6, "copper", n); s.frustum((0, cy, 67), 20, 15, 8, "copper", n); s.frustum((0, cy, 75), 15, 7, 6, "copper", n); s.frustum((0, cy, 81), 7, 1, 4, "brass", 12)
    M = ry(-.62); s.box((17, cy - 13, 79), (34, 8, 8), "brass", M); s.box((32, cy - 13, 90), (6, 10, 10), "copper", M); s.box((4, cy - 13, 69.6), (6, 6, 6), "iron", M)
    door(s, -2, cy - 22); window(s, -2, cy - 20.6, 42, 8, 10); window(s, 12, cy - 16.6, 28, 6, 8)
    for x, z in ((-19, 51), (-12, 49), (9, 49), (17, 51)):
        y = cy - math.sqrt(max(0, 23 ** 2 - x * x)); s.box((x, y, z + 4), (1, 1, 5), "rope"); s.frustum((x, y, z - 3), 3, 1.6, 5, "brass", 10)
    s.box((-31, 8, 9), (16, 12, 3), "plank"); s.box((-31, 8, 4), (12, 8, 8), "wood"); s.frustum((-34, 8, 10.6), 3.4, 2, 5, "brass", 10); s.frustum((-27, 7, 10.6), 2.6, 1.4, 4, "copper", 10)
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"wind_fan": (fan, 84, 88, 36, 76, 0),
        "storm_mast": (mast, 40, 112, 18, 100, .05), "vane_cat": (lambda: vane(0), 44, 104, 20, 92, .14), "vane_fish": (lambda: vane(1), 44, 104, 20, 92, .14), "vane_cock": (lambda: vane(2), 44, 104, 20, 92, .14),
        "wind_valves": (valves, 118, 88, 52, 74, .05), "rope_slide": (slide, 50, 78, 22, 64, 0),
        "griffin_nest": (nest, 78, 58, 34, 38, 0), "sky_tower": (tower, 104, 130, 44, 112, .08)}


def one(name):
    make, w, h, ox, oy, moss = SPEC[name]
    if name == "wind_fan":                                                                # десять кадров полного оборота
        strip = Image.new("RGBA", (w * 10, h))
        for k in range(10): strip.paste(render(fan(k * math.pi / 5), w, h, ox, oy, moss), (k * w, 0))
        strip.save(OUT / "wind_fan_spin.png", optimize=True)
    s = make()
    render(s, w, h, ox, oy, moss).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or [*SPEC]
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, names))

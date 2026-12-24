"""Постройки Парящих скал из трёхмерных блоков: python art/buildings/sky.py [имя ...]. Кадры и тени в assets/custom/props.

Мельничная гора: побелка, дранка, парусина, железо. После раскола люди поставили подъёмник, ветродуи и канатные спуски."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

from PIL import Image

from blocks import R, Scene, render, rx, ry, rz, shadow
from build import OUT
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


# имя: модель, ширина, высота, ноль модели (x, y), мох
SPEC = {"wind_fan": (fan, 84, 88, 36, 76, 0),
        "rope_slide": (slide, 50, 78, 22, 64, 0),
        "griffin_nest": (nest, 78, 58, 34, 38, 0)}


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

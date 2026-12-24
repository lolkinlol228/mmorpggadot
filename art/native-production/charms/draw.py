"""Обереги на шею, шесть подарков от соседей: свисток, конская бляха, фляжка, поплавок, карабин, восковые затычки.
Всё нарисовано сразу в 32 на 32. Свет, контур и цельное тело общие с материалами (art/native-production/works/draw.py).
Запуск: python art/native-production/charms/draw.py"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/native-production/works"))
from draw import Art, C, ITEMS   # noqa: E402

# свет, основной, тень, глубокая тень, контур
C.update({k: [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in v.split()] for k, v in {
    "brass": "ffe9a4 e0ac4e a87434 6e4629 33221f", "horse": "ffdf9c d8984a a0632f 6b3f27 33201f", "red": "d8604e a83a3c 78293a 521f32 2a1622",
    "strap": "b87c4c 8a5636 623b2c 452a26 251a1e", "sand": "f2dcaa d2ae72 a07c50 6e5440 33272a", "glass": "f2fbf4 bcd8d4 86aab2 587886 26333f",
    "water": "a4ecf8 48b4e4 2a78c0 21508c 1a2a4c", "clay2": "f0a070 cc6844 943f38 62293a 2c1a26", "sea": "d4fbe0 74d6ae 3a9e8c 24686c 16343c",
    "hemp": "f0d8a2 c8a066 916c46 614733 2e2325", "tar": "9a745c 6a4a40 4a3434 33262a 1a161e", "iron2": "dfe8ec 98a6b4 647184 424b5e 1e2230",
    "wool": "a8b8ea 6c80bc 4a588e 343c66 1c2038", "wax": "fff0a8 f4c850 d0943a 966030 42281f", "flax": "f4ecd8 cabda4 948672 665a52 2c272c"}.items()})


def curve(*pts, closed=False):
    """Плавная линия через точки: список соседних пикселей без ступенек-уголков."""
    q = [pts[-1], *pts, pts[0], pts[1]] if closed else [pts[0], *pts, pts[-1]]
    out = []
    for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
        for t in np.linspace(0, 1, 60):
            v = [0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t
                        + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)]
            p = (int(np.floor(v[0] + 0.5)), int(np.floor(v[1] + 0.5)))
            if not out or out[-1] != p:
                out.append(p)
    i = 1
    while i < len(out) - 1:
        a, c = out[i - 1], out[i + 1]
        if abs(a[0] - c[0]) == 1 and abs(a[1] - c[1]) == 1:
            out.pop(i)
        else:
            i += 1
    return out


class Charm(Art):
    def put(self, mat, tone, pts):
        for x, y in pts:
            if 0 <= x < 32 and 0 <= y < 32:
                self.a[y, x], self.ink[y, x] = (*C[mat][tone], 255), C[mat][4]

    def cord(self, mat, path, twist=(0, 0, 1), under=1, thick=True):
        """Шнур: верхняя нитка светлая с витками, нижняя в тени."""
        if thick:
            self.put(mat, under + 1, [(x + 1, y) for x, y in path] + [(x, y + 1) for x, y in path])
        for i, p in enumerate(path):
            self.put(mat, twist[i % len(twist)], [p])

    def ball(self, mat, cx, cy, rx, ry, cuts=(0.86, 0.42, 0.06), mask=None):
        """Округлое тело: четыре тона от света слева сверху."""
        y, x = np.mgrid[:32, :32]
        u, v = (x - cx) / rx, (y - cy) / ry
        m = u * u + v * v <= 1 if mask is None else mask
        s = -0.5 * u - 0.62 * v + 0.6 * np.sqrt(np.clip(1 - u * u - v * v, 0, 1))
        t = np.select([s > cuts[0], s > cuts[1], s > cuts[2]], [0, 1, 2], 3)
        for k in range(4):
            self.lay(m & (t == k), mat, k)
        return m


def charm_watch():
    """Свисток стражи: плоский мундштук, прорезь, круглый барабан; края вытерты до блеска, сбоку вмятина."""
    p = Charm(32, 32)
    p.cord("red", curve((23, 11), (27, 8), (25, 4), (16, 2), (8, 4), (6, 8), (12, 11), (21, 11)), twist=(0, 1, 1))
    p.ball("brass", 20, 21, 8.4, 8.4, cuts=(0.8, 0.36, -0.1))
    p.f("brass", 1, (3, 14), (20, 14), (20, 18), (13, 21), (3, 19))
    p.f("brass", 2, (3, 18), (12, 18), (13, 21), (3, 19))
    p.l("brass", 0, (3, 14), (11, 14))
    p.l("brass", 3, (6, 15), (6, 19))
    p.f("brass", 4, (12, 13), (16, 13), (15, 15), (13, 17), (12, 17))  # прорезь со скосом
    p.l("brass", 0, (17, 13), (16, 16))
    p.on("brass", 3, *curve((14, 21), (16, 26), (21, 27), (25, 24), (26, 20)))   # валик барабана
    p.on("brass", 0, *curve((18, 15), (22, 15), (25, 18)))
    p.on("brass", 3, (20, 20), (21, 20), (19, 21), (19, 22), (20, 21))  # вмятина
    p.on("brass", 2, (21, 21), (20, 22), (18, 22))
    p.on("brass", 0, (21, 22), (20, 23), (22, 21), (8, 16), (9, 16), (16, 27), (17, 28))
    p.put("brass", 1, [(21, 11), (22, 11), (23, 11), (24, 12), (24, 13)])   # ушко
    p.put("brass", 0, [(20, 12), (21, 11), (20, 13)])
    return p.rim()


def charm_savva():
    """Конская бляха: литой круг с ушком под ремешок, подкова прорезана насквозь, видна тёмная кожа."""
    p = Charm(32, 32)
    path = curve((14, 9), (8, 8), (6, 5), (11, 2), (20, 2), (25, 5), (23, 8), (17, 9))
    p.put("strap", 2, [(x + d, y + e) for x, y in path for d, e in ((1, 0), (0, 1), (1, 1))])
    p.put("strap", 1, path)
    p.put("strap", 0, path[8:-14:3])
    p.f("horse", 1, (13, 7), (19, 7), (19, 11), (13, 11), cut=True)    # ушко
    p.l("horse", 0, (13, 7), (18, 7))
    p.l("horse", 4, (15, 9), (17, 9))
    p.ball("horse", 16, 20, 10.3, 10.3, cuts=(0.7, 0.24, -0.15))
    p.on("horse", 3, *curve((8, 24), (12, 28), (17, 29), (22, 27), (25, 22), (25, 17)))   # валик по краю
    p.on("horse", 0, *curve((7, 22), (7, 17), (11, 12), (16, 11), (20, 12)))
    p.on("horse", 2, *curve((9, 22), (9, 18), (12, 14), (16, 13), (20, 14), (23, 18)))
    for y, row in enumerate(("...#####...", ".#########.", "####...####", "###.....###", "##.......##", "##.......##", "##.......##", "###.....###", ".##.....##.", ".###...###."), 15):
        p.on("horse", 4, *[(11 + i, y) for i, c in enumerate(row) if c == "#"])
    p.on("horse", 0, (22, 19), (22, 20), (22, 21), (21, 23), (12, 25), (13, 25), (14, 25), (18, 25), (19, 25), (20, 25), (15, 17), (16, 17), (14, 18))
    return p.rim()


def charm_zahra():
    """Фляжка: пробка, плечи оплетены пёстрой ниткой, на дне последний глоток воды."""
    p = Charm(32, 32)
    p.cord("sand", curve((12, 12), (7, 9), (6, 5), (15, 2), (24, 5), (24, 9), (19, 12)), twist=(0, 1))
    p.f("wood", 1, (13, 5), (18, 5), (18, 10), (13, 10))
    p.l("wood", 0, (13, 5), (17, 5))
    p.l("wood", 2, (18, 6), (18, 9))
    m = p.mask([("e", [7, 13, 24, 29]), ("p", [(13, 9), (18, 9), (18, 12), (22, 16), (9, 16), (13, 12)])])
    y, x = np.mgrid[:32, :32]
    p.lay(m, "glass", 1)
    p.lay(m & (x > 20), "glass", 2)
    p.lay(m & (y > 25), "water", 1)
    p.lay(m & (y == 26), "water", 0)
    p.lay(m & (y > 27) & (x > 12), "water", 2)
    p.lay(m & (y == 9), "glass", 0)
    band = m & (y > 9) & (y < 19)
    p.lay(band, "clay2", 1)
    p.lay(band & ((y == 10) | (y == 12) | (y == 18)), "sand", 1)
    p.lay(band & ((y == 10) | (y == 12)) & (x < 16), "sand", 0)
    zig = np.abs((x + 1) % 6 - 3)
    p.lay(band & (y > 12) & (y == 14 + zig), "sand", 0)
    p.lay(band & (x > 21), "clay2", 2)
    p.put("clay2", 1, [(25, 19), (25, 20), (26, 21)])                  # хвостик нитки
    p.on("glass", 0, (10, 20), (9, 21), (9, 22), (10, 21), (9, 23))
    p.on("glass", 3, (8, 19), (22, 19), (21, 19))
    return p.rim()


def charm_fekla():
    """Стеклянный поплавок в верёвочной сетке, внутри застрявший пузырёк."""
    p = Charm(32, 32)
    p.cord("tar", curve((15, 9), (9, 8), (6, 6), (6, 4), (10, 2), (21, 2), (25, 4), (25, 6), (22, 8), (17, 9)), twist=(0, 0, 1))
    m = p.ball("sea", 16, 19.5, 10.2, 10.2, cuts=(0.93, 0.42, 0.0))
    for c in (curve((14, 9), (8, 16), (13, 24), (16, 30)), curve((18, 9), (24, 16), (19, 24), (16, 30)),
              curve((15, 10), (17, 16), (24, 22), (26, 23)), curve((17, 10), (15, 16), (8, 22), (6, 23))):
        q = [v for v in c if m[v[1], v[0]]]
        p.on("sea", 2, *[(a + 1, b + 1) for a, b in q if m[b + 1, a + 1] and a + b > 30])
        p.put("hemp", 1, q)
        p.put("hemp", 2, [v for v in q if v[0] + v[1] > 43])
    p.on("sea", 0, (15, 20), (15, 19), (16, 19), (17, 19), (11, 13), (12, 12), (11, 14), (10, 15))   # пузырёк и блик
    p.on("sea", 3, (18, 20), (18, 21), (17, 22), (16, 22), (15, 21))
    p.on("sea", 1, (16, 20), (17, 20), (16, 21), (17, 21))
    p.f("tar", 1, (14, 8), (18, 8), (18, 10), (14, 10), cut=True)
    p.l("tar", 0, (14, 8), (17, 8))
    return p.rim()


def charm_yana():
    """Карабин с висячего моста: стальная скоба с защёлкой справа, на ней обрывок верёвки с узлом."""
    p = Charm(32, 32)
    p.cord("wool", curve((15, 8), (10, 7), (8, 5), (11, 2), (20, 2), (23, 5), (21, 7), (17, 8)), twist=(0, 1))
    ring = curve((11, 7), (20, 7), (25, 10), (25, 15), (20, 19), (11, 19), (6, 15), (6, 10), closed=True)
    for tone, steps in ((3, ((2, 1), (1, 2))), (2, ((1, 0), (0, 1), (1, 1))), (1, ((0, 0),))):
        p.put("iron2", tone, [(x + d, y + e) for x, y in ring for d, e in steps])
    p.put("iron2", 0, [q for q in ring if q[0] + q[1] < 26])
    p.l("iron2", 0, (25, 11), (25, 15))                                # защёлка светлее, по концам щель и ось
    p.on("iron2", 4, (24, 9), (25, 9), (26, 9), (27, 9), (24, 16), (25, 16), (25, 17), (26, 17))
    def rope(*pts):
        path = curve(*pts)
        body = [(x + d, y + e) for x, y in path for d, e in ((0, 0), (1, 0), (0, 1), (1, 1))]
        m = np.zeros((32, 32), bool)
        for x, y in body:
            m[y, x] = True
        p.lay(m, "hemp", 2, cut=True)
        for i, v in enumerate(path):
            p.put("hemp", (0, 1, 1, 3)[i % 4], [v])
            p.put("hemp", (1, 1, 2, 3)[i % 4], [(v[0] + 1, v[1])])
    rope((20, 19), (18, 23), (13, 26), (8, 27), (5, 25))               # нижний конец уходит влево и загибается
    rope((11, 19), (11, 16), (15, 14), (19, 15), (20, 19))             # петля на скобе
    rope((11, 19), (13, 23), (18, 26), (22, 28))
    m = p.lay(p.mask([("p", [(13, 23), (15, 21), (18, 22), (19, 25), (17, 27), (14, 26)])]), "hemp", 1, cut=True)   # узел
    y, x = np.mgrid[:32, :32]
    p.lay(m & (x + y > 42), "hemp", 2)
    p.lay(m & (x + y < 38), "hemp", 0)
    p.put("hemp", 3, [(14, 25), (15, 24), (16, 24), (17, 23)])
    p.put("hemp", 1, [(24, 28), (6, 24)])   # растрёпанные концы
    return p.rim()


def charm_til():
    """Две восковые затычки: мягкие капли, примятые большим пальцем, на одной льняной нитке."""
    p = Charm(32, 32)
    p.cord("flax", curve((15, 9), (10, 8), (8, 5), (11, 2), (20, 2), (23, 5), (21, 8), (17, 9)), twist=(0, 0, 1))
    p.cord("flax", curve((15, 10), (12, 13), (11, 16)), twist=(0, 1))
    p.cord("flax", curve((17, 10), (20, 12), (21, 14)), twist=(0, 1))
    p.f("flax", 0, (15, 9), (17, 9), (17, 11), (15, 11))
    p.put("flax", 2, [(17, 11), (16, 11), (17, 10)])
    y, x = np.mgrid[:32, :32]
    for bx, by, tx, ty in ((9, 24, 12, 16), (23, 22, 20.5, 14)):
        m = np.zeros((32, 32), bool)
        for k in np.linspace(0, 1, 40):                                # капля: широкий низ плавно сходится к тупому кончику
            r = 5.7 - 4.4 * k
            m |= (x - bx - (tx - bx) * k) ** 2 + (y - by - (ty - by) * k) ** 2 <= r * r
        p.ball("wax", bx, by - 1, 6.5, 8, cuts=(0.76, 0.26, -0.12), mask=m)
        q = lambda *v: [(int(bx) + a, int(by) + b) for a, b in v]
        p.on("wax", 1, *q(*[(a, b) for a in range(-2, 4) for b in range(-2, 4)]))
        p.on("wax", 3, *q((-1, -3), (0, -3), (1, -3), (2, -3), (-2, -2), (-3, -1), (-3, 0), (-3, 1)))   # вмятина от пальца
        for row in (0, 3):                                           # следы кожи дугами
            p.on("wax", 2, *q((-1, row), (0, row - 1), (1, row - 1), (2, row)))
        p.on("wax", 0, *q((3, 1), (3, 2), (3, 0)))
    return p.rim()


ICONS = [charm_watch, charm_savva, charm_zahra, charm_fekla, charm_yana, charm_til]
if __name__ == "__main__":
    for draw in ICONS:
        Image.fromarray(draw().a).save(ITEMS / f"{draw.__name__}.png")

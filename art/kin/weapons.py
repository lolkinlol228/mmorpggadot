"""Оружие и щит в натуральный размер под любым углом. Рукоять в точке хвата."""
import math

import hero
from hero import anchors, hand, in_front
from layer import Layer, polar
from poses import DOWN, REST, SIDE, UP

REACH = {"sword": 15, "abyss_blade": 16, "acid_blade": 15, "axe": 14, "dagger": 9, "shadow_fang": 10, "hammer": 14, "bell_hammer": 14,
         "mountain_hammer": 15, "wand": 9, "dawn_scepter": 11, "staff": 14, "soul_lantern": 14, "choir_fork": 14, "bow": 0, "moon_bow": 0}
HEAVY = ("axe", "hammer", "bell_hammer", "mountain_hammer")
POLE = ("staff", "soul_lantern", "choir_fork")
RODS = ("wand", "dawn_scepter")
BOWS = ("bow", "moon_bow")
CAST = {SIDE: [-75, -118, -60, -38, -46, -80], DOWN: [-92, -98, -86, -78, -82, -90], UP: [-88, -82, -94, -102, -98, -90]}


def aiming(col):
    """Лук натягивают: обычный выстрел и выстрел в небо."""
    return 30 <= col < 36 or 66 <= col < 72


def angle(kind, p, row, col):
    if col >= 66:                                                      # в умениях угол всегда из позы
        return p["ang"]
    if kind in HEAVY and (col < 18 or 36 <= col < 40):
        return {SIDE: -146, DOWN: -100, UP: -80}[row] + (p["ang"] - REST[row][2]) // 2
    if kind in POLE:
        if 30 <= col < 36:
            return CAST[row][col - 30]
        return {SIDE: -62, DOWN: -92, UP: -88}[row] if col < 18 or col >= 36 else p["ang"]
    if kind in RODS and col < 18:
        return {SIDE: -40, DOWN: -115, UP: -65}[row]
    if col < 18:                                                       # низкие расы держат клинок выше земли
        return p["ang"] + hero.B["tilt"] * (1 if row == DOWN else -1)
    return p["ang"]


def carried(kind, p, row, col):
    """Впереди ли оружие тела. Сбоку древко в покое уходит за голову, чтобы не закрывать лицо."""
    if kind in BOWS:
        return row == DOWN or row == SIDE and aiming(col) or row == UP and col < 18
    if row == SIDE and (col < 18 or 36 <= col < 40) and kind in HEAVY:
        return False
    return in_front(p, row, True)


def bar(at, ang, a, b, w, w2=None):
    w2 = w if w2 is None else w2
    return "p", [polar(at, ang, a, -w), polar(at, ang, b, -w2), polar(at, ang, b, w2), polar(at, ang, a, w)]


def blade(d, h, g, kind):
    metal = {"abyss_blade": "violet", "shadow_fang": "violet", "acid_blade": "acid"}.get(kind, "steel")
    n = REACH[kind]
    d.part("leather", bar(h, g, -3, 1, 0.6))
    d.part(metal, ("p", [polar(h, g, 2, -1), polar(h, g, n - 2, -1), polar(h, g, n, 0), polar(h, g, n - 2, 1), polar(h, g, 2, 1)]))
    if kind == "acid_blade":
        d.dots("ghost", 0, polar(h, g, 6), polar(h, g, 10))
    if kind == "abyss_blade":
        d.dots("ghost", 1, polar(h, g, 5), polar(h, g, 8), polar(h, g, 11))
    d.part("trim", bar(h, g, 1, 2, 1.6 if n < 12 else 2.6))


def heavy(d, h, g, kind):
    n = REACH[kind]
    d.part("wood", bar(h, g, -4, n - 1, 0.6))
    if kind == "axe":
        d.part("steel", ("p", [polar(h, g, n - 6, 0), polar(h, g, n - 7, 5), polar(h, g, n - 3, 6), polar(h, g, n + 1, 5), polar(h, g, n - 1, 0)]))
        d.dots("trim", 1, polar(h, g, n - 4, 1), polar(h, g, n - 3, 1))
        d.part("steel", bar(h, g, n - 5, n - 2, 1.4), line=False)
        return
    metal = {"hammer": "iron", "bell_hammer": "gold", "mountain_hammer": "stone"}[kind]
    w = 5 if kind == "mountain_hammer" else 4
    d.part(metal, bar(h, g, n - 5, n + 1, w, w + (1 if kind == "bell_hammer" else 0)))
    d.part("trim", bar(h, g, n - 3, n - 2, w - 1), line=False, tone=1)
    if kind == "mountain_hammer":
        d.dots("ghost", 1, polar(h, g, n - 1, 2), polar(h, g, n - 1, -2))


def rod(d, h, g, kind):
    n = REACH[kind]
    d.part("gold" if kind == "dawn_scepter" else "wood", bar(h, g, -9 if kind in POLE else -2, n - 2, 0.5))
    x, y = polar(h, g, n)

    def ball(r):
        return "e", [x - r, y - r, x + r, y + r]

    if kind == "staff":
        d.part("trim", bar(h, g, n - 4, n - 3, 1.5), line=False, tone=1)
        d.part("ghost", ball(2))
    elif kind == "wand":
        d.part("trim", ball(1))
        d.dots("ghost", 0, (x, y))
    elif kind == "dawn_scepter":
        d.part("gold", ball(2.6))
        d.part("fire", ball(1), line=False)
    elif kind == "choir_fork":                                          # камертон: два зубца, между ними стоит нота света
        for s in (-1, 1):
            d.part("steel", ("l", [polar(h, g, n - 5), polar(h, g, n - 3, 3 * s), polar(h, g, n + 4, 3 * s)], 1))
        d.part("gold", ("r", [polar(h, g, n - 5)[0] - 1, polar(h, g, n - 5)[1] - 1, polar(h, g, n - 5)[0] + 1, polar(h, g, n - 5)[1] + 1]))
        d.dots("ghost", 0, (x, y), polar(h, g, n + 1), polar(h, g, n - 1))
    else:
        d.part("iron", ("r", [x - 2, y - 2, x + 2, y + 3]))
        d.part("ghost", ("r", [x - 1, y - 1, x + 1, y + 2]), line=False)


def bow(d, h, at, p, kind, row, col):
    """Лук в дальней руке, тетива тянется к руке стрелка."""
    shoot = aiming(col)
    g = p["ang"] if shoot else {SIDE: 20, DOWN: 60, UP: -60}[row]
    flat = 0.55 if shoot and row != SIDE else 1.0                        # к зрителю и от него лук короче
    bend = [polar(at, g, a, b * flat) for a, b in ((-3, -9), (0, -5), (1, 0), (0, 5), (-3, 9))]
    d.part("moon" if kind == "moon_bow" else "wood", ("l", bend, 2))
    d.dots("trim", 1, polar(at, g, 1, -1), polar(at, g, 1, 0), polar(at, g, 1, 1))
    pull = p.get("draw", 0)
    s = Layer("weapon")
    knot = h if pull > 1 else polar(at, g, -3)
    s.part("linen", ("l", [bend[0], knot], 1), ("l", [knot, bend[-1]], 1), line=False, tone=1)
    if pull:
        s.part("wood", ("l", [h, polar(h, g, pull + 6)], 1), line=False, tone=1)
        s.dots("steel", 0, polar(h, g, pull + 6), polar(h, g, pull + 5))
    m = (s.a[..., 3] > 0) & (d.a[..., 3] == 0)
    d.a[m] = s.a[m]


def trail(d, p, h, n):
    a0, a1 = p["trail"]
    x, y, _, _ = anchors(p)
    if a0 == a1:                                                       # укол: полоса вдоль клинка
        d.part("trail", bar(h, a1, n - 9, n + 1, 1.8, 0.4), line=False, tone=1)
        return
    c = ((x + h[0]) / 2, (y + 3 + h[1]) / 2)
    tip = polar(h, a1, n)
    r = math.hypot(tip[0] - c[0], tip[1] - c[1])
    end = math.degrees(math.atan2(tip[1] - c[1], tip[0] - c[0]))
    outer, inner, mid = [], [], []
    for i in range(15):
        k = i / 14
        a = math.radians(end - (a1 - a0) * 0.85 * (1 - k))
        ro = r * (0.9 + 0.1 * k)
        for to, rr in ((outer, ro), (inner, ro - 1 - 6.5 * k), (mid, ro - 0.5 - 2.5 * k)):
            to.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr * 0.92))
    d.part("trail", ("p", outer + inner[::-1]), line=False, tone=2)
    d.part("trail", ("p", outer[5:] + mid[:4:-1]), line=False, tone=0)


def weapon(kind, p, row, col):
    d = Layer("weapon")
    _, h = hand(p, row, True)
    if kind in BOWS:
        bow(d, h, hand(p, row, False)[1], p, kind, row, col)
        return d
    g = angle(kind, p, row, col)
    if p["trail"] and kind not in POLE + RODS:
        trail(d, p, h, REACH[kind])
    (heavy if kind in HEAVY else rod if kind in POLE + RODS else blade)(d, h, g, kind)
    return d


def shield(p, row):
    d = Layer("offhand")
    _, (x, y) = hand(p, row, False)
    y -= 1
    if row == SIDE:
        d.part("wood", ("e", [x - 3, y - 5, x + 4, y + 5]))
        d.part("iron", ("e", [x - 1, y - 2, x + 2, y + 2]))
        d.dots("trim", 1, (x, y - 4), (x + 1, y - 4), (x, y + 4), (x + 1, y + 4))
        return d
    d.part("wood", ("e", [x - 4, y - 5, x + 4, y + 5]))
    if row == DOWN:
        d.part("iron", ("e", [x - 2, y - 2, x + 2, y + 2]))
        d.dots("trim", 1, (x, y - 4), (x - 3, y), (x + 3, y), (x, y + 4))
    else:
        d.dots("wood", 2, *[(x, y + i) for i in range(-4, 5)])
    return d

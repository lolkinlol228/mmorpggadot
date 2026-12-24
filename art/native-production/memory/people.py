"""Люди из воспоминаний реликвий: взрослые на общей кукле жителей (art/kin), дети своим рисунком, а не уменьшенные взрослые.
Клетка 64x64, ступни на строке 45. Кадры каждого в ряд, порядок рядов в ROWS (его же читает scripts/memory_fx.gd)."""
import math
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/kin"))
import folk   # noqa: E402
import hero   # noqa: E402
from doll import Doll   # noqa: E402
from layer import Layer, polar   # noqa: E402
from poses import DOWN, SIDE, UP, gait   # noqa: E402

GRIN, OPEN, FLAT, PUFF, TONGUE = "grin", "open", "flat", "puff", "tongue"


def mouth(k, kind):
    """Рот крупнее обычного: в памяти лицо должно читаться сразу."""
    x, y, d = k.hx, k.hy, Layer()
    if k.row == SIDE:
        if kind == OPEN:
            d.dots("dark", 4, (x + 4, y - 4), (x + 5, y - 4), (x + 4, y - 3), (x + 5, y - 3))
        elif kind == GRIN:
            d.dots("dark", 4, (x + 5, y - 3), (x + 4, y - 3), (x + 3, y - 4))
        elif kind == PUFF:
            d.part("skin", ("e", [x + 3, y - 6, x + 8, y - 2]))
            d.dots("dark", 4, (x + 8, y - 4))
    elif kind == GRIN:
        d.dots("dark", 4, (x - 3, y - 4), (x - 2, y - 3), (x - 1, y - 3), (x, y - 3), (x + 1, y - 3), (x + 2, y - 4))
    elif kind == OPEN:
        d.part("dark", ("r", [x - 2, y - 4, x + 1, y - 3]), line=False, tone=2)
    elif kind == PUFF:
        d.part("skin", ("e", [x - 8, y - 7, x - 3, y - 2]), ("e", [x + 2, y - 7, x + 7, y - 2]))
        d.dots("dark", 4, (x - 1, y - 3), (x, y - 3))
    elif kind == TONGUE:
        d.dots("dark", 4, *[(i, y - 4) for i in range(x - 3, x + 3)])
        d.part("white", ("r", [x - 1, y - 3, x, y]), tone=0)
    return k.put(d)


def apron(k, role="leather", low=42):
    x, y = k.x, k.y
    d = Layer()
    if k.row == SIDE:
        d.part(role, ("p", [(x + 1, y), (x + 4, y), (x + 5, low), (x - 1, low)]))
    else:
        d.part(role, ("p", [(x - 3, y), (x + 2, y), (x + 4, low), (x - 5, low)]))
    return k.put(d)


def man(row, race="human", sex="m", hair="short", beard="", body="", wear=None, hat=None, boots=True, face=None, back=None, front=None, sleeve=None, cloak=False, low=False, **p):
    """back и front - что рисуется в дальней и ближней руке: функция (кукла, рука) -> слой."""
    k = Doll(race, row, sex, **p)
    if cloak:
        d = Layer()
        x, y = k.x, k.y
        d.part("violet", ("p", [(x - 6, y - 2), (x + 5, y - 2), (x + 9, 43), (x - 10, 43)] if row != SIDE else [(x - 5, y - 2), (x + 1, y - 2), (x, 43), (x - 10, 43)]))
        k.put(d)
    if not boots:
        hero.B = dict(hero.B, foot="skin")
    k.legs(boots)
    if row == SIDE:
        if back:
            k.put(back(k, k.hand(False)))
        k.arm(False, body, sleeve).fist(False).torso(body)
    elif row == UP:
        k.arm(False, body, sleeve).fist(False).arm(True, body, sleeve).fist(True).torso(body)
    else:
        k.torso(body)
    if wear:
        wear(k)
    if sex == "f" and hair in ("long", "straight", "bob"):
        k.put(hero.locks(k.p, row, hair))
    k.head(hair, beard, ears=race in ("orc", "goblin", "elf"), scarf=row != UP)
    if face:
        mouth(k, face)
    if hat:
        hat(k)
    if row == UP:
        return k
    if row == DOWN:
        k.arm(False, body, sleeve).fist(False)
        if back:
            k.put(back(k, k.hand(False)))
    if front:
        k.put(front(k, k.hand()))
    k.arm(True, body, sleeve).fist(True)
    return k


def kneel(k, by=5):
    """Встал на колено: корпус ниже, позади видна стопа."""
    a = np.zeros_like(k.a)
    a[by:] = k.a[:-by]
    a[46:] = 0
    d = Layer()
    d.part("dark", ("p", [(24, 42), (30, 41), (31, 45), (23, 45)]))
    d.part("boot", ("r", [21, 42, 23, 45]))
    d.part("dark", ("p", [(31, 40), (37, 40), (38, 45), (33, 45)]))
    m = a[..., 3] > 0
    d.a[m] = a[m]
    k.a = d.a
    return k


def walk(i, **kw):
    g = gait(SIDE, i, kw.pop("run", False))
    g.pop("head"), g.pop("front")
    g.update({a: kw.pop(a) for a in ("main", "off") if a in kw})
    return man(SIDE, **g, **kw)


# ---------- шляпы
def net(k):
    """Шляпа пасечника с сеткой."""
    x, y, d = k.hx, k.hy, Layer()
    d.part("linen", ("p", [(x - 7, y - 9), (x + 7, y - 9), (x + 8, y + 1), (x - 7, y + 1)]), tone=1)
    for i in range(-6, 8):
        for j in range(-8, 1):
            if (i + j) % 2:
                d.a[y + j, x + i] = k.a[y + j, x + i] if k.a[y + j, x + i, 3] else d.a[y + j, x + i]
    d.part("gold", ("p", [(x - 5, y - 10), (x - 4, y - 15), (x + 4, y - 15), (x + 5, y - 10)]))
    d.part("gold", ("p", [(x - 11, y - 8), (x - 6, y - 10), (x + 6, y - 10), (x + 11, y - 8)]))
    k.put(d)


def kerchief(k):
    x, y, d = k.hx, k.hy, Layer()
    d.part("linen", ("p", [(x - 7, y - 3), (x - 7, y - 11), (x - 3, y - 14), (x + 3, y - 14), (x + 6, y - 11), (x + 6, y - 9), (x + 1, y - 10), (x - 2, y - 7), (x - 3, y)] if k.row == SIDE else
                             [(x - 7, y - 1), (x - 7, y - 11), (x - 3, y - 14), (x + 2, y - 14), (x + 6, y - 11), (x + 6, y - 1), (x + 5, y - 8), (x + 1, y - 11), (x - 2, y - 11), (x - 6, y - 8)]))
    k.put(d)


def cap(role):
    def f(k):
        x, y, d = k.hx, k.hy, Layer()
        d.part(role, ("p", [(x - 7, y - 9), (x - 6, y - 13), (x - 2, y - 15), (x + 3, y - 15), (x + 6, y - 12), (x + 6, y - 9)]))
        if k.row == SIDE:
            d.part(role, ("r", [x + 5, y - 9, x + 9, y - 9]))
        k.put(d)
    return f


def skirt(k):
    x, y, d = k.x, k.y, Layer()
    d.part("cloth", ("p", [(x - 4, y + 5), (x + 3, y + 5), (x + 6, 43), (x - 7, 43)]))
    d.part("linen", ("p", [(x, y + 6), (x + 4, y + 6), (x + 5, 41), (x, 41)] if k.row == SIDE else [(x - 3, y + 6), (x + 2, y + 6), (x + 3, 41), (x - 4, 41)]))
    k.put(d)


def shirt(k):
    """Ночная рубаха: выбежал в чём спал."""
    x, y, d = k.x, k.y, Layer()
    d.part("linen", ("p", [(x - 5, y - 1), (x + 4, y - 1), (x + 5, 42), (x - 6, 42)]))
    k.put(d)


def habit(k):
    x, y, d = k.x, k.y, Layer()
    d.part("slate", ("p", [(x - 6, y - 1), (x + 5, y - 1), (x + 7, 44), (x - 8, 44)]))
    d.part("linen", ("r", [x - 1, y, x, 42]), line=False)
    k.put(d)


# ---------- что держат
def thing(*parts):
    """parts: (материал, фигуры от руки)."""
    def f(k, h):
        d = Layer()
        for role, shapes, *more in parts:
            d.part(role, *[(s[0], [(h[0] + a, h[1] + b) for a, b in s[1]], *s[2:]) for s in shapes], **(more[0] if more else {}))
        return d
    return f


def spear(k, h):
    o, d = k.hand(False), Layer()
    a = 4 if h[0] < o[0] else 8
    d.part("wood", ("l", [polar(h, a, -13), polar(h, a, 17)], 1))
    d.part("wood", ("l", [polar(h, a, 14, -3), polar(h, a, 14, 3)], 1))
    d.part("white", ("p", [polar(h, a, 17, -2), polar(h, a, 24), polar(h, a, 17, 2)]))
    return d


BRONZE = thing(("gold", [("p", [(-1, -7), (3, -8), (4, -4), (6, -1), (-3, -1)])]))
FISH = thing(("white", [("p", [(1, -1), (4, -3), (8, -2), (10, 0), (8, 1), (4, 2)]), ("p", [(0, -3), (2, 0), (0, 2)])]))
ROCK = thing(("stone", [("p", [(-2, 0), (-1, -5), (3, -7), (8, -6), (10, -2), (9, 2), (1, 3)])]))
SPARK = thing(("fire", [("p", [(4, -4), (6, -1), (4, 2), (2, -1)])], dict(tone=0)))
BELL = thing(("gold", [("p", [(1, -5), (4, -5), (6, 0), (-1, 0)])], dict(tone=0)))
BATON = thing(("white", [("l", [(0, 0), (6, -6)], 1)]))
RAG = thing(("white", [("p", [(0, -3), (4, -4), (5, 1), (1, 2)])]))
COIN = thing(("white", [("p", [(-1, 1), (2, 1), (2, 4), (-1, 4)])], dict(tone=0)))
SACKCLOTH = thing(("linen", [("p", [(-3, -4), (4, -6), (8, -2), (7, 4), (-1, 5)])]))
SMALL = thing(("white", [("p", [(1, -3), (4, -3), (4, 0), (1, 0)])], dict(tone=0)))


def boot(turn):
    pts = {0: [(-1, -1), (3, -1), (3, 5), (6, 6), (6, 8), (-1, 8)], 1: [(0, 1), (0, -3), (6, -3), (8, -6), (10, -6), (10, 1)], 2: [(0, 2), (-2, -3), (4, -6), (4, -9), (7, -9), (8, -3)]}[turn]
    return thing(("boot", [("p", pts)]))


# ---------- дети
def kid(row=SIDE, hair="mop", top="linen", pants="slate", feet=((0, 0), (0, 0)), main=(3, 6), off=(4, 5), lean=0, dy=0, face=FLAT, shut=False, gown=0, ears=False, front=None, back=None, chest=None):
    """Рост 22 против 30 у взрослого: короткие ноги, узкие плечи, голова девять точек."""
    d = Layer()
    x, y = 32 + lean, 35 + dy
    side = row == SIDE
    for i, (fx, fy) in enumerate(feet[::-1] if side else feet):
        bx = 31 if side else (29 if i == 0 else 33)
        d.part(pants, ("p", [(bx + lean // 2, 39 + dy), (bx + lean // 2 + 1, 39 + dy), (bx + fx + 1, 43 + fy), (bx + fx, 43 + fy)]))
        d.part("skin", ("r", [bx + fx, 44 + fy, bx + fx + 1 + side, 45 + fy]))
    s = [(x - 1, y + 1), (x, y + 1)] if side else [(x - 4, y + 1), (x + 3, y + 1)]
    h = [(s[0][0] + main[0], s[0][1] + main[1]), (s[1][0] + off[0], s[1][1] + off[1])]
    if side:
        if back:
            d.a = np.where((back(None, h[1]).a[..., 3:] > 0), back(None, h[1]).a, d.a)
        d.part(top, ("l", [s[1], h[1]], 2))
        d.part("skin", ("r", [h[1][0], h[1][1], h[1][0] + 1, h[1][1] + 1]))
    d.part(top, ("p", [(x - 3, y), (x + 2, y), (x + 3, 40 + dy), (x - 4, 40 + dy)]))
    if gown:                                                           # отцовский фартук до пола и дальше
        d.part("leather", ("p", [(x - 2, y + 1), (x + 2, y + 1), (x + 5, 45), (x + 3 + gown, 45), (x - 3, 45)] if side else [(x - 3, y + 1), (x + 2, y + 1), (x + 6, 45), (x + 5 + gown, 46), (x - 6 - gown, 46), (x - 7, 45)]))
        d.dots("linen", 0, (x - 2, y), (x + 1, y))
    if chest:
        d.part("white", ("p", [(x - 1, y + 2), (x + 1, y + 2), (x + 2, y + 5), (x, y + 6), (x - 1, y + 4)]), tone=0)
    if side:
        d.part("skin", ("e", [x - 4, y - 10, x + 5, y - 1]), ("r", [x + 5, y - 5, x + 6, y - 4]))
        d.dots("dark", 4, *([(x + 3, y - 5), (x + 2, y - 5)] if shut else [(x + 3, y - 6), (x + 3, y - 5)]))
        if face == OPEN:
            d.part("dark", ("r", [x + 3, y - 3, x + 4, y - 2]), line=False, tone=2)
        else:
            d.dots("dark", 4, (x + 4, y - 2), *([(x + 3, y - 3)] if face == GRIN else []))
    else:
        d.part("skin", ("e", [x - 5, y - 10, x + 4, y - 1]))
        d.dots("dark", 4, *([(x - 3, y - 5), (x - 2, y - 5), (x + 1, y - 5), (x + 2, y - 5)] if shut else [(x - 3, y - 6), (x - 3, y - 5), (x + 2, y - 6), (x + 2, y - 5)]))
        if face == OPEN:
            d.part("dark", ("r", [x - 2, y - 3, x + 1, y - 2]), line=False, tone=2)
        elif face == GRIN:
            d.dots("dark", 4, (x - 3, y - 4), (x - 2, y - 3), (x - 1, y - 3), (x, y - 3), (x + 1, y - 3), (x + 2, y - 4))
        else:
            d.dots("dark", 4, (x - 1, y - 3), (x, y - 3))
    if ears:
        d.part("skin", ("p", [(x - 1, y - 4), (x - 1, y - 6), (x - 6, y - 8)]) if side else ("p", [(x + 4, y - 6), (x + 4, y - 4), (x + 8, y - 8)]))
        if not side:
            d.part("skin", ("p", [(x - 5, y - 6), (x - 5, y - 4), (x - 9, y - 8)]))
    if side:
        d.part("hair", ("p", [(x - 5, y - 4), (x - 5, y - 9), (x - 2, y - 12), (x + 3, y - 12), (x + 6, y - 9), (x + 5, y - 8), (x + 1, y - 9), (x - 1, y - 6), (x - 2, y - 4)]))
        if hair == "mop":
            d.dots("hair", 1, (x - 6, y - 10), (x, y - 13), (x + 4, y - 13))
        else:                                                          # две косички
            d.part("hair", ("l", [(x - 5, y - 5), (x - 8, y - 1)], 2))
            d.dots("white", 0, (x - 8, y - 1))
    else:
        d.part("hair", ("p", [(x - 6, y - 6), (x - 6, y - 9), (x - 3, y - 12), (x + 2, y - 12), (x + 5, y - 9), (x + 5, y - 6), (x + 3, y - 8), (x, y - 9), (x - 3, y - 8)]))
        if hair != "mop":
            for m in (-1, 1):
                bx = x + 6 if m > 0 else x - 7
                d.part("hair", ("l", [(bx, y - 6), (bx + m * 2, y - 1)], 2))
                d.dots("white", 0, (bx + m * 2, y - 1))
        else:
            d.dots("hair", 1, (x - 7, y - 10), (x, y - 13), (x + 4, y - 12))
    if not side:
        if back:
            m = back(None, h[1]).a
            d.a = np.where(m[..., 3:] > 0, m, d.a)
        d.part(top, ("l", [s[1], h[1]], 2))
        d.part("skin", ("r", [h[1][0], h[1][1] - 1, h[1][0] + 1, h[1][1]]))
    if front:
        m = front(None, h[0]).a
        d.a = np.where(m[..., 3:] > 0, m, d.a)
    d.part(top, ("l", [s[0], h[0]], 2))
    d.part("skin", ("r", [h[0][0], h[0][1], h[0][0] + 1, h[0][1] + 1]))
    return d


def toddle(i, **kw):
    a = i / 8 * math.tau
    f = [(round(math.cos(a + s) * 3), -round(max(0, -math.sin(a + s)) * 2)) for s in (0, math.pi)]
    return kid(feet=f, dy=-1 if abs(math.cos(a)) < 0.6 else 0, **kw)


LADLE = thing(("iron", [("l", [(1, 0), (5, 1)], 1)]), ("iron", [("p", [(5, 0), (12, 0), (11, 5), (6, 5)])]), ("white", [("l", [(6, 0), (11, 0)], 1)], dict(line=False, tone=0)))
CRAY = thing(("cloth", [("p", [(0, -2), (2, -6), (5, -8), (7, -6), (5, -2), (3, 1)])], dict(tone=0)), ("cloth", [("l", [(4, -8), (2, -11)], 2), ("l", [(6, -7), (8, -10)], 2)], dict(tone=0)), ("cloth", [("l", [(5, -3), (8, -2)], 1), ("l", [(3, 0), (6, 1)], 1)], dict(line=False, tone=1)))


def rows():
    lad = lambda dx=0, dy=0, **k: man(SIDE, hair="short", front=spear, **{**dict(main=(-1 + dx, 6 + dy), off=(7 + dx, 5 + dy), feet=((3, 0), (-3, 0))), **k})
    bee = lambda row=SIDE, **k: man(row, hair="", beard="full", hat=net, body="jerkin", **k)
    gran = dict(sex="f", hair="", wear=skirt, hat=kerchief, sleeve="linen")
    fit = lambda **k: kneel(man(SIDE, hair="", beard="moustache", hat=cap("cloth"), body="jerkin", **k))
    smith = dict(hair="crop", beard="full", wear=apron, sleeve="linen")
    poor = dict(hair="long", beard="stubble", body="robe")
    ring = lambda **k: man(SIDE, hair="", hat=lambda q: q.put(hero.hat(q.p, SIDE, "hood")), body="robe", **k)
    mum = dict(race="orc", sex="f", hair="tail", wear=skirt)
    papa = dict(hair="crop", beard="full", sleeve="linen")
    glass = dict(hair="spiky", body="jerkin")
    coach = dict(hair="", beard="full", hat=cap("leather"), sleeve="linen")
    guard = dict(hair="short", beard="stubble", body="armor")
    boy = dict(ears=True, top="moss", chest=True)
    girl = dict(hair="braids", top="linen", pants="cloth")
    sing = dict(hair="slick", wear=habit, sleeve="slate")
    return {
        "boy": [toddle(i, front=SMALL, main=(5, 3)) for i in range(8)],
        "lad": [lad(), lad(1, 1), lad(shut=True), lad(1, 1, shut=True), lad(-5, -2, shut=True, lean=-1), lad(3, -1, shut=True, lean=3, feet=((8, 0), (-5, 0))), lad(2, 0, shut=True, lean=2, feet=((7, 0), (-5, 0))), lad(1, 0, lean=2, feet=((7, 0), (-5, 0)), face=OPEN)],
        "bee": [bee(main=(6, -7), off=(8, -6), front=BRONZE), bee(main=(7, -8), off=(8, -8)), bee(), bee(DOWN, main=(-9, -6), off=(7, 6)), bee(DOWN, main=(-6, -9), off=(7, 6))],
        "gran": [walk(i, **gran) for i in range(8)] + [man(DOWN, main=(-4, -1), off=(3, -1), face=OPEN, **gran)],
        "fitter": [fit(main=(8, 2), off=(6, 6), front=FISH), fit(main=(9, 1), off=(9, 6), front=FISH, lean=1), fit(main=(8, 6), off=(9, 7), lean=1), fit(main=(6, 3), off=(9, 6))],
        "reader": [man(UP, wear=apron, hair="crop", sleeve="linen", main=(x, y), off=(-7, 7)) for x, y in ((8, -6), (10, -3), (11, 0), (11, 3))] + [man(DOWN, main=(-10, -2), off=(6, 7), face=GRIN, wear=apron, hair="crop", sleeve="linen"), man(DOWN, main=(-6, 3), off=(6, 7), face=GRIN, wear=apron, hair="crop", sleeve="linen")],
        "poor": [kneel(man(SIDE, main=(7, 6), off=(5, 7), lean=2, **poor)), kneel(man(SIDE, main=(4, 7), off=(8, 6), lean=2, **poor)), kneel(man(SIDE, main=(6, 1), off=(7, 2), front=SMALL, **poor)), man(SIDE, main=(6, -2), off=(7, 0), front=SMALL, **poor),
                 man(DOWN, main=(-10, 1), off=(9, 1), **poor), man(DOWN, main=(-10, 0), off=(9, 0), shut=True, bob=-1, **poor), man(SIDE, main=(8, 4), off=(3, 6), lean=1, **poor), man(SIDE, main=(2, 7), off=(3, 6), **poor)],
        "smith": [walk(i, main=(4, 4), off=(6, 5), front=ROCK, **smith) for i in range(8)] + [man(SIDE, main=(8, 0), off=(3, 6), front=SPARK, **smith), man(SIDE, main=(-3, -4), off=(3, 6), face=GRIN, **smith), man(SIDE, main=(9, 1), off=(3, 6), lean=1, face=GRIN, **smith), man(SIDE, face=GRIN, **smith)],
        "ringer": [ring(main=(5, 3), off=(7, 5), back=BELL), ring(main=(8, 4), off=(7, 5), back=BELL), ring(main=(4, 3), off=(7, 1), back=BELL), ring(main=(4, 3), off=(7, 1), back=BELL, gaze=-2), ring(main=(7, -7), off=(4, 7)), ring()],
        "mum": [kneel(man(SIDE, main=(8, 1), off=(9, 2), **mum)), kneel(man(SIDE, main=(6, 5), off=(7, 5), **mum)), man(DOWN, main=(-4, -1), off=(3, -1), face=OPEN, **mum), man(SIDE, **mum)],
        "imp": [kid(**{**boy, "chest": False}), kid(**boy)] + [toddle(i, **boy) for i in range(0, 8, 2)] + [kid(main=(8, 0), off=(8, 1), lean=3, feet=((-4, -1), (-5, 0)), **boy),
                kid(DOWN, main=(-4, -7), off=(5, -6), front=CRAY, face=OPEN, shut=True, feet=((-1, -1), (1, 0)), **boy), kid(DOWN, main=(-5, -6), off=(5, -3), front=CRAY, face=OPEN, shut=True, feet=((0, 0), (1, -1)), **boy)],
        "papa": [man(SIDE, wear=apron, **papa), kneel(man(SIDE, main=(7, 2), off=(8, 3), **papa)), kneel(man(SIDE, main=(4, 5), off=(6, 5), face=GRIN, **papa)), man(SIDE, main=(3, 4), off=(5, 4), face=GRIN, **papa)],
        "girl": [toddle(i, main=(4, 3), off=(4, 3), back=LADLE, **girl) for i in range(8)] + [kid(DOWN, main=(-4, 4), off=(4, 4), gown=2, face=GRIN, **girl), kid(DOWN, main=(-6, -1), off=(6, -1), gown=4, face=OPEN, lean=1, **girl), kid(DOWN, main=(-6, -4), off=(6, -4), gown=3, face=GRIN, shut=True, **girl)],
        "regent": [man(SIDE, main=(8, 4), off=(5, 5), front=BATON, beard="goatee", **sing), man(SIDE, main=(7, -3), off=(5, 5), front=BATON, beard="goatee", face=OPEN, **sing), man(SIDE, main=(8, -5), off=(9, -3), front=BATON, beard="goatee", **sing)],
        "singer": [man(DOWN, main=(-3, 5), off=(2, 5), face=OPEN, **sing), man(DOWN, main=(-3, 0), off=(6, 6), shut=True, gaze=1, **sing), man(DOWN, main=(-3, 1), off=(6, 7), shut=True, bob=1, **sing), man(DOWN, main=(-3, 5), off=(2, 5), **sing)],
        "glass": [man(SIDE, main=(8, 0), off=(3, 6), front=RAG, **glass), man(SIDE, main=(8, 4), off=(3, 6), front=RAG, **glass), man(SIDE, main=(5, -5), off=(6, -5), face=PUFF, **glass), man(SIDE, main=(3, -6), off=(4, -7), face=OPEN, lean=1, **glass), man(SIDE, main=(2, 4), off=(4, 4), lean=-1, face=GRIN, shut=True, **glass)]
                + [walk(i, **glass) for i in range(8)],
        "twin": [man(DOWN, **glass), man(DOWN, main=(-11, -5), off=(10, -5), face=PUFF, **glass), man(DOWN, main=(-9, -7), off=(8, -7), face=OPEN, shut=True, **glass), man(DOWN, main=(-3, 4), off=(3, 4), face=GRIN, shut=True, **glass), man(DOWN, face=GRIN, **glass), man(DOWN, main=(-11, -5), off=(10, -5), face=TONGUE, **glass)],
        "coach": [man(DOWN, main=(-4, 0), off=(-1, 1), **coach), man(DOWN, main=(-3, -2), off=(0, -1), shut=True, **coach), man(DOWN, main=(-5, 8), off=(7, 5), **coach), man(DOWN, main=(-9, -7), off=(8, -7), face=OPEN, **coach), man(DOWN, main=(-6, 8), off=(5, 8), face=GRIN, **coach), man(DOWN, main=(-2, 1), off=(6, 7), front=COIN, face=GRIN, cloak=True, **coach)],
        "watch": [kneel(man(SIDE, boots=False, main=(6, 5), off=(8, 6), front=boot(0), lean=1, **guard)), kneel(man(SIDE, boots=False, main=(5, 2), off=(8, 3), front=boot(2), **guard)), man(SIDE, boots=False, main=(4, 6), off=(5, 6), front=boot(0), **guard), man(SIDE, boots=False, main=(3, -5), off=(3, 7), **guard)]
                + [walk(i, boots=False, **guard) for i in range(8)],
        "folkman": [walk(i, run=True, boots=False, hair="spiky", wear=shirt, sleeve="linen", face=OPEN) for i in range(8)],
        "folkwoman": [walk(i, run=True, main=(4, 3), off=(6, 3), front=SACKCLOTH, **gran) for i in range(8)],
    }


def bake(name, k):
    race, skin, hair = {"mum": ("orc", "olive", "black"), "imp": ("orc", "olive", "black"), "bee": ("human", "light", "white"), "gran": ("human", "light", "white"), "coach": ("human", "light", "white"), "girl": ("human", "light", "blond"),
                        "glass": ("human", "light", "brown"), "twin": ("human", "light", "brown")}.get(name, ("human", "light", "brown"))
    return folk.color(k.a, race, skin, hair, "brown")

"""Человек: тело, лицо, причёски и одежда слоями. Размеры берутся от точки между плечами и от головы."""
import math

from layer import Layer
from poses import DOWN, SIDE, UP

FOOT, C = 45, 32


def anchors(p):
    x, y = C + p["lean"], 31 + p["bob"]
    return x, y, x + p["head"][0] - (1 if p["lean"] > 1 else 0), y + p["head"][1]


SHOULDER = {DOWN: ((-6, 1), (5, 1)), UP: ((5, 1), (-6, 1)), SIDE: ((-1, 1), (1, 1))}


def hand(p, row, main):
    x, y, _, _ = anchors(p)
    sx, sy = SHOULDER[row][0 if main else 1]
    hx, hy = p["main" if main else "off"]
    d = math.hypot(hx - sx, hy - sy)
    if d > 9.5:                                                        # рука не длиннее себя
        hx, hy = sx + (hx - sx) * 9.5 / d, sy + (hy - sy) * 9.5 / d
    return (x + sx, y + sy), (round(x + hx), round(y + hy))


def in_front(p, row, main):
    if main:
        return p["front"]
    return row == DOWN or row == UP and p["off"][1] > 3


# ---------- ноги
def legs(p, row, slot, sex):
    """slot '' - штаны и босая стопа, 'feet' - сапоги поверх."""
    d = Layer(slot)
    hip = 39 + min(1, max(0, p["bob"]))
    for i in ((1, 0) if row == SIDE else (0, 1)):                      # дальняя нога раньше ближней
        fx, fy = p["feet"][i]
        if row == SIDE:
            hx, x = C + p["lean"] // 2 - 1, C - 1 + fx
            y = FOOT + fy
            top = [(hx - 2, hip), (hx + 1, hip), (x + 1, y - 2), (x - 2, y - 2)]
            shoe = ("p", [(x - 2, y - 3), (x + 1, y - 3), (x + 1, y - 1), (x + 3, y - 1), (x + 3, y), (x - 2, y)])
            rim = range(x - 2, x + 2)
        else:
            hx = C - 5 if i == 0 else C + 1
            x, y = hx + fx, FOOT + fy
            top = [(hx, hip), (hx + 3, hip), (x + 3, y - 2), (x, y - 2)]
            shoe = ("r", [x, y - 3, x + 3, y])
            rim = range(x, x + 4)
        if slot:
            d.part("boot", shoe)
            d.dots("trim", 1, *[(k, y - 3) for k in rim])
        else:
            d.part("dark", ("p", top))
            d.part("skin", shoe)
    return d


# ---------- корпус
def torso(p, row, outfit, sex):
    d = Layer("body")
    x, y, _, _ = anchors(p)
    hem = 41 + max(-2, min(1, p["bob"]))
    w = 4 if row == SIDE else 5
    slim = 1 if sex == "f" else 0
    L, R = x - w, x + w - 1

    def box(a, b):
        return "p", [(L + slim, a), (R - slim, a), (R - slim, b), (L + slim, b)]

    def hips(b, s):
        return "p", [(L + slim, y + 6), (R - slim, y + 6), (R + s, b), (L - s, b)]

    if outfit == "robe":
        d.part("violet", hips(44, 1 + slim))
        d.part("violet", box(y - 1, y + 7))
        if row != UP:
            mid = x + (2 if row == SIDE else 0)
            d.part("linen", ("r", [mid - 1, y, mid, 43]), line=False)
        d.dots("trim", 1, *[(i, 44) for i in range(L - 1 - slim, R + 2 + slim)])
        d.part("leather", ("r", [L + slim, y + 6, R - slim, y + 6]), line=False)
        d.dots("trim", 0, (x, y + 6))
    elif outfit == "jerkin":
        d.part("linen", hips(hem, slim))
        d.part("leather", box(y - 1, y + 8))
        if row == DOWN:
            d.dots("linen", 1, (x, y), (x - 1, y), (x, y + 1), (x, y + 3), (x, y + 5))
            d.dots("leather", 2, (x - 1, y + 2), (x - 1, y + 4))
        d.part("trim", ("r", [L + slim, y + 6, R - slim, y + 6]), line=False, tone=1)
        d.dots("leather", 3, *[(i, y + 7) for i in range(L + slim, R - slim + 1)])
    elif outfit == "armor":
        d.part("slate", hips(hem, slim))
        d.part("steel", box(y - 1, y + 5), ("r", [L + 1, y + 5, R - 1, y + 6]))
        if row == DOWN:
            d.dots("steel", 2, *[(x, y + i) for i in range(1, 6)])
            d.dots("steel", 0, (x - 3, y + 1), (x - 2, y + 1))
        if row == UP:
            d.dots("steel", 2, *[(i, y + 3) for i in range(L + 1, R)])
        d.part("leather", ("r", [L + slim, y + 7, R - slim, y + 7]), line=False)
        d.dots("trim", 1, (x - 1, y + 7), (x, y + 7))
        d.dots("trim", 1, *[(i, y + 5) for i in range(L + 1, R)])
    else:
        d.part("slate", hips(hem, slim))
        d.part("slate", box(y - 1, y + 7))
        d.part("leather", ("r", [L + slim, y + 6, R - slim, y + 6]), line=False)
        if row != UP:
            d.dots("gold", 1, (x + (2 if row == SIDE else 0), y + 6))
    return d


def scarf(p, row):
    """Красный платок людей."""
    d = Layer()
    x, y, _, _ = anchors(p)
    if row == DOWN:
        d.part("cloth", ("p", [(x - 6, y - 2), (x + 5, y - 2), (x + 3, y + 1), (x - 3, y)]))
    elif row == UP:
        d.part("cloth", ("r", [x - 5, y - 2, x + 4, y - 1]))
        t = -p["lag"]
        d.part("cloth", ("p", [(x - 2, y - 1), (x + 1, y - 1), (x + 1, y + 4 + t), (x - 1, y + 5 + t)]))
    else:
        t, back = p["lag"] * 2, x - 8 - max(0, p["lean"])
        d.part("cloth", ("p", [(x - 4, y - 2), (x - 4, y), (back, y + 3 - t), (back, y + 1 - t)]))
        d.part("cloth", ("p", [(x - 4, y - 2), (x + 4, y - 2), (x + 3, y), (x - 3, y)]))
    return d


def arm(p, row, main, outfit, sex):
    d = Layer("body")
    s, h = hand(p, row, main)
    if sex == "f" and row != SIDE:
        s = (s[0] + (1 if s[0] < C + p["lean"] else -1), s[1])
    vx, vy = h[0] - s[0], h[1] - s[1]
    n = max(1.0, math.hypot(vx, vy))
    cuff = (s[0] + vx * (1 - 2.0 / n), s[1] + vy * (1 - 2.0 / n)) if n > 3 else h
    role = {"robe": "violet", "jerkin": "linen", "armor": "slate", "": "slate"}[outfit]
    nx, ny = -vy / n, vx / n
    q = 1.45 if outfit == "robe" else 1.1
    d.part(role, ("p", [(s[0] + nx, s[1] + ny), (s[0] - nx, s[1] - ny), (cuff[0] - nx * q, cuff[1] - ny * q), (cuff[0] + nx * q, cuff[1] + ny * q)]),
           ("r", [s[0] - 1, s[1] - 1, s[0] + 1, s[1] + 1]))
    if outfit == "armor":
        d.part("steel", ("r", [s[0] - 2, s[1] - 2, s[0] + 1 + (row == SIDE), s[1] + 1]))
    if outfit in ("armor", "jerkin") and n > 5:
        m = (cuff[0] - vx / n, cuff[1] - vy / n)
        d.part("leather", ("p", [(m[0] + nx, m[1] + ny), (m[0] - nx, m[1] - ny), (cuff[0] - nx, cuff[1] - ny), (cuff[0] + nx, cuff[1] + ny)]), line=False)
    return d


def fist(p, row, main):
    d = Layer()
    _, h = hand(p, row, main)
    d.part("skin", ("r", [h[0] - 1, h[1] - 1, h[0] + 1, h[1] + 1]))
    return d


# ---------- голова: 12 на 12 от (x-6, y-12)
def head(p, row):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == SIDE:
        d.part("skin", ("e", [x - 5, y - 12, x + 6, y - 1]), ("r", [x + 5, y - 6, x + 6, y - 4]))
        d.dots("skin", 2, (x + 4, y - 3), (x + 5, y - 3))
        d.part("skin", ("r", [x - 1, y - 6, x, y - 4]), tone=2, line=False)
        d.dots("skin", 0, (x - 1, y - 6))
    else:
        d.part("skin", ("e", [x - 6, y - 12, x + 5, y - 1]))
        if row == DOWN:
            d.dots("skin", 2, (x, y - 3), (x - 1, y - 3))
    return d


def eyes(p, row, sex):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    for ex in ((x + 3,) if row == SIDE else (x - 3, x + 2)):
        out = 1 if row == SIDE or ex > x else -1
        if p["shut"]:
            d.dots("dark", 3, (ex, y - 5), (ex + out, y - 5))
            continue
        d.dots("dark", 4, (ex, y - 6))
        d.dots("iris", 1, (ex, y - 5))
        if sex == "f":
            d.dots("dark", 4, (ex + out, y - 6))
    return d


def marks(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    side = row == SIDE
    if kind == "scar":
        k = x + 4 if side else x + 3
        d.dots("blush", 2, (k, y - 7), (k, y - 4), (k, y - 3))
    elif kind == "freckles":
        d.dots("blush", 1, *([(x + 2, y - 4), (x + 4, y - 4), (x + 3, y - 3)] if side
                             else [(x - 4, y - 4), (x - 2, y - 4), (x + 1, y - 4), (x + 3, y - 4)]))
    elif kind == "warpaint":
        d.dots("cloth", 1, *([(x + 2, y - 4), (x + 3, y - 4), (x + 4, y - 4)] if side
                             else [(x - 4, y - 4), (x - 3, y - 4), (x + 2, y - 4), (x + 3, y - 4)]))
    return d


def beard(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    side = row == SIDE
    if kind == "stubble":
        xs = range(x, x + 6, 2) if side else range(x - 4, x + 5, 2)
        d.dots("hair", 2, *[(i, y - 2) for i in xs], *[(i + 1, y - 1) for i in xs if i < x + 3 and i > x - 4])
    elif kind == "moustache":
        a, b = (x + 2, x + 6) if side else (x - 3, x + 2)
        d.part("hair", ("r", [a, y - 3, b, y - 3]), line=False, tone=1)
        d.dots("hair", 2, (a, y - 2), *([] if side else [(b, y - 2)]))
    elif kind == "goatee":
        d.part("hair", ("p", [(x + 2, y - 2), (x + 5, y - 2), (x + 4, y + 1)] if side else [(x - 2, y - 2), (x + 1, y - 2), (x, y + 1), (x - 1, y + 1)]))
    elif kind == "full":
        d.part("hair", ("p", [(x - 1, y - 5), (x + 1, y - 3), (x + 6, y - 3), (x + 6, y), (x + 3, y + 3), (x, y)] if side
                        else [(x - 6, y - 5), (x - 4, y - 3), (x + 3, y - 3), (x + 5, y - 5), (x + 5, y - 1), (x + 1, y + 3), (x - 2, y + 3), (x - 6, y - 1)]))
        d.dots("hair", 3, *([(x + 4, y - 2), (x + 5, y - 2)] if side else [(x - 1, y - 2), (x, y - 2)]))
    return d


LONG = {"bob": 1, "straight": 5, "long": 8}


def locks(p, row, kind):
    """Пряди: за телом спереди, поверх спины сзади. Отстают от тела на кадр."""
    d = Layer()
    _, _, x, y = anchors(p)
    t, top, n = -p["lag"], y - 6, LONG.get(kind, 0)
    if row == DOWN:
        if n:
            d.part("hair", ("p", [(x - 7, top), (x + 6, top), (x + 7, y + n + t), (x + 3, y + n + 1 + t), (x - 4, y + n + 1 + t), (x - 8, y + n + t)]))
        if kind == "tail":
            d.part("hair", ("p", [(x + 4, y - 9), (x + 9, y - 6), (x + 9, y + 2 + t), (x + 7, y + 4 + t), (x + 6, y - 3)]))
    elif row == UP:
        if n:
            d.part("hair", ("p", [(x - 6, top), (x + 5, top), (x + 6, y + n + t), (x + 2, y + n + 1 + t), (x - 3, y + n + 1 + t), (x - 7, y + n + t)]))
            d.dots("hair", 2, *[(x - 2, y + i) for i in range(-4, n)], *[(x + 2, y + i) for i in range(-3, n)])
        if kind == "tail":
            d.part("hair", ("p", [(x - 2, y - 9), (x + 1, y - 9), (x + 3, y + 2 + t), (x, y + 7 + t), (x - 2, y + 2 + t)]))
        if kind == "braid":
            for i in range(4):
                k = t if i > 1 else 0
                d.part("hair", ("e", [x - 2, y - 3 + i * 3 + k, x + 1, y + i * 3 + k]))
            d.dots("trim", 1, (x - 1, y + 9 + t), (x, y + 9 + t))
    else:
        s = -max(0, p["lean"])
        if n:
            d.part("hair", ("p", [(x - 6, top), (x - 1, top), (x - 2, y + n + t), (x - 6 + s, y + n + 1 + t), (x - 8 + s, y + n - 1 + t)]))
        if kind == "tail":
            d.part("hair", ("p", [(x - 5, y - 10), (x - 9, y - 9), (x - 11 + s, y - 1 + t * 2), (x - 9 + s, y + 3 + t * 2), (x - 7, y - 3)]))
        if kind == "braid":
            for i in range(4):
                bx, by = x - 8 - i // 2 + s * i // 3, y - 5 + i * 3 + t * i // 2
                d.part("hair", ("e", [bx, by, bx + 3, by + 3]))
    return d


def hair(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    flat = kind in ("crop", "slick")
    h = 13 if flat else 14
    if row == DOWN:
        fringe = {"slick": [(x + 4, y - 10), (x, y - 11), (x - 4, y - 10)], "crop": [(x + 4, y - 9), (x, y - 10), (x - 4, y - 9)],
                  "straight": [(x + 4, y - 7), (x, y - 8), (x - 4, y - 7)], "bob": [(x + 4, y - 7), (x, y - 8), (x - 4, y - 7)]
                  }.get(kind, [(x + 4, y - 10), (x, y - 11), (x - 1, y - 9), (x - 4, y - 10)])
        low = y - 8 if flat else y - 1 if kind in LONG else y - 5
        d.part("hair", ("p", [(x - 7, low), (x - 7, y - 11), (x - 4, y - h), (x + 2, y - h - (kind == "short")), (x + 6, y - 11), (x + 6, low), (x + 5, low)] + fringe + [(x - 6, low)]))
        d.dots("hair", 0, (x - 3, y - 12), (x - 2, y - 12), (x - 4, y - 11), (x + 1, y - 12), (x + 2, y - 12))
    elif row == UP:
        low = y - 5 if kind == "crop" else y if kind in LONG else y - 2
        d.part("hair", ("e", [x - 6, y - 13, x + 5, y - 3] if kind == "crop" else [x - 7, y - 14, x + 6, y - 1]), ("r", [x - 5, y - 7, x + 4, low]))
        d.dots("hair", 0, (x - 3, y - 12), (x - 2, y - 12), (x - 4, y - 11), (x + 1, y - 12))
        d.dots("hair", 2, (x - 1, y - 5), (x - 1, y - 4), (x + 2, y - 6), (x - 4, y - 5))
    else:
        low = {"crop": y - 6, "slick": y - 5}.get(kind, y if kind in LONG else y - 4)
        front = {"slick": y - 11, "crop": y - 10, "bob": y - 8, "straight": y - 8}.get(kind, y - 10)
        d.part("hair", ("p", [(x - 6, low), (x - 6, y - 10), (x - 3, y - h), (x + 3, y - h), (x + 7, y - 11), (x + 7, front), (x + 3, front - 1), (x + 2, y - 9), (x + 1, y - 7), (x - 2, y - 7), (x - 2, low)]))
        d.dots("hair", 0, (x - 3, y - 11), (x - 2, y - 12), (x - 1, y - 12), (x + 2, y - 12))
    if kind == "spiky":
        for sx, sy in ((-6, -13), (-3, -16), (1, -17), (5, -15)):
            d.part("hair", ("p", [(x + sx - 1, y - 11), (x + sx - (2 if row == SIDE else 0), y + sy), (x + sx + 2, y - 11)]))
        d.part("hair", ("r", [x - 5, y - 12, x + 4, y - 10]), line=False)
    if kind == "bun":
        k = x - 5 if row == SIDE else x - 1
        d.part("hair", ("e", [k - 2, y - 18, k + 3, y - 13]))
        d.dots("trim", 1, (k, y - 13), (k + 1, y - 13))
    if kind == "braid" and row == DOWN:
        for i in range(3):
            d.part("hair", ("e", [x + 4, y - 3 + i * 3, x + 7, y + i * 3]))
        d.dots("trim", 1, (x + 5, y + 6), (x + 6, y + 6))
    return d


def hat(p, row, kind):
    d = Layer("head")
    _, _, x, y = anchors(p)
    if kind == "helm":
        d.part("steel", ("p", [(x - 7, y - 7), (x - 7, y - 11), (x - 4, y - 14), (x + 3, y - 14), (x + 6, y - 11), (x + 6, y - 7)]))
        if row == DOWN:
            d.part("steel", ("r", [x - 1, y - 7, x, y - 5]), ("r", [x - 7, y - 7, x - 6, y - 3]), ("r", [x + 5, y - 7, x + 6, y - 3]))
            d.dots("trim", 0, *[(x - 1, y - i) for i in range(10, 15)])
        elif row == UP:
            d.part("steel", ("p", [(x - 7, y - 7), (x + 6, y - 7), (x + 5, y - 2), (x - 6, y - 2)]))
            d.dots("steel", 2, *[(i, y - 4) for i in range(x - 5, x + 5)])
        else:
            d.part("steel", ("p", [(x - 7, y - 7), (x, y - 7), (x + 1, y - 3), (x - 2, y - 2), (x - 6, y - 3)]))
        d.part("trim", ("r", [x - 7, y - 8, x + 6, y - 8]), line=False, tone=1)
    elif kind == "hood":
        if row == DOWN:
            d.part("moss", ("p", [(x - 7, y), (x - 8, y - 9), (x - 4, y - 14), (x - 1, y - 15), (x + 3, y - 14), (x + 7, y - 9), (x + 6, y),
                                  (x + 4, y - 2), (x + 5, y - 7), (x + 2, y - 10), (x - 3, y - 10), (x - 6, y - 7), (x - 5, y - 2)]))
            d.dots("trim", 1, *[(i, y - 10) for i in range(x - 3, x + 3)])
        elif row == UP:
            d.part("moss", ("p", [(x - 7, y + 1), (x - 8, y - 9), (x - 4, y - 14), (x - 1, y - 15), (x + 3, y - 14), (x + 7, y - 9), (x + 6, y + 1), (x, y + 3)]))
            d.dots("moss", 2, *[(x, y + i) for i in range(-10, 2)])
        else:
            d.part("moss", ("p", [(x - 6, y), (x - 9, y - 6), (x - 7, y - 11), (x - 2, y - 15), (x + 4, y - 13), (x + 7, y - 9), (x + 3, y - 9), (x + 1, y - 6), (x + 2, y)]))
            d.dots("trim", 1, *[(i, y - 9) for i in range(x + 3, x + 7)])
    elif kind == "dawn_crown":
        d.part("gold", ("p", [(x - 7, y - 9), (x - 7, y - 14), (x - 4, y - 12), (x - 1, y - 16), (x + 3, y - 12), (x + 6, y - 14), (x + 6, y - 9)]))
        d.dots("fire", 0, (x - 1, y - 11), (x, y - 11), (x - 1, y - 10))
        d.dots("fire", 1, (x - 5, y - 10), (x + 4, y - 10), (x, y - 10))
    return d

"""Герой: тело, лицо, причёски и одежда слоями. Раса задаёт рост и черты, см. races.py. Размеры берутся от точки между плечами и от головы."""
import math

import races
from layer import Layer
from poses import DOWN, SIDE, UP

FOOT, C = 45, 32
RACE, B = "human", races.BUILDS["human"]


def use(race):
    global RACE, B
    RACE, B = race, races.BUILDS[race]


def anchors(p):
    x, y = C + p["lean"], B["y"] + p["bob"]
    return x, y, x + p["head"][0] - (1 if p["lean"] > 1 else 0), y + p["head"][1] - 1       # голова чуть выше плеч, чтобы был виден подбородок


SHOULDER = {DOWN: ((-6, 1), (5, 1)), UP: ((5, 1), (-6, 1)), SIDE: ((-1, 1), (1, 1))}


def hand(p, row, main):
    x, y, _, _ = anchors(p)
    sx, sy = SHOULDER[row][0 if main else 1]
    hx, hy = p["main" if main else "off"]
    if row != SIDE:                                                    # широкие плечи разводят руки
        wide = B["w"] if sx > 0 else -B["w"]
        sx, hx = sx + wide, hx + wide
    hy = hy * B["arm"]
    reach = 9.5 * B["arm"]
    d = math.hypot(hx - sx, hy - sy)
    if d > reach:                                                        # рука не длиннее себя
        hx, hy = sx + (hx - sx) * reach / d, sy + (hy - sy) * reach / d
    return (x + sx, y + sy), (round(x + hx), round(y + hy))


def in_front(p, row, main):
    if main:
        return p["front"]
    return row == DOWN or row == UP and p["off"][1] > 3


# ---------- ноги
def legs(p, row, slot, sex):
    """slot '' - штаны и босая стопа, 'feet' - сапоги поверх."""
    d = Layer(slot)
    hip = B["hem"] - 2 + min(1, max(0, p["bob"]))
    for i in ((1, 0) if row == SIDE else (0, 1)):                      # дальняя нога раньше ближней
        fx, fy = p["feet"][i]
        if row == SIDE:
            hx, x = C + p["lean"] // 2 - 1, C - 1 + fx
            y = FOOT + fy
            a, f = {3: (1, 1), 4: (2, 1), 5: (2, 2)}[B["leg"]]         # пятка и подъём
            top = [(hx - a, hip), (hx + f, hip), (x + f, y - 2), (x - a, y - 2)]
            shoe = ("p", [(x - a, y - 3), (x + f, y - 3), (x + f, y - 1), (x + f + 2, y - 1), (x + f + 2, y), (x - a, y)])
            rim = range(x - a, x + f + 1)
        else:
            n = B["leg"] - 1
            hx = C - 2 - n - B["gap"] if i == 0 else C + 1 + B["gap"]
            x, y = hx + fx, FOOT + fy
            top = [(hx, hip), (hx + n, hip), (x + n, y - 2), (x, y - 2)]
            shoe = ("r", [x, y - 3, x + n, y])
            rim = range(x, x + n + 1)
        if slot:
            d.part("boot", shoe)
            d.dots("trim", 1, *[(k, y - 3) for k in rim])
        else:
            d.part(B["pants"], ("p", top), shoe)
            foot = ("p", [(x - a, y - 1), (x + f + 2, y - 1), (x + f + 2, y), (x - a, y)]) if row == SIDE else ("r", [x, y - 1, x + n, y])
            d.part(B["foot"], foot, line=False)
    return d


# ---------- корпус
def torso(p, row, outfit, sex):
    d = Layer("body")
    x, y, _, _ = anchors(p)
    k = B["waist"]
    hem = B["hem"] + max(-2, min(1, p["bob"]))
    w = 4 + B["w"] // 2 if row == SIDE else 5 + B["w"]
    slim = 1 if sex == "f" else 0
    L, R = x - w, x + w - 1

    cut = 1 if row != SIDE and RACE not in ("dwarf", "orc") else 0     # талия уже плеч

    def box(a, b):
        return "p", [(L + slim, a), (R - slim, a), (R - slim, a + 3), (R - slim - cut, b), (L + slim + cut, b), (L + slim, a + 3)]

    def hips(b, s):
        return "p", [(L + slim + cut, y + k), (R - slim - cut, y + k), (R + s - cut, b), (L - s + cut, b)]

    if outfit == "robe":
        d.part("violet", hips(44, 1 + slim))
        d.part("violet", box(y - 1, y + k + 1))
        if row != UP:
            mid = x + (2 if row == SIDE else 0)
            d.part("linen", ("r", [mid - 1, y, mid, 43]), line=False)
        d.dots("trim", 1, *[(i, 44) for i in range(L - 1 - slim, R + 2 + slim)])
        d.part("leather", ("r", [L + slim + cut, y + k, R - slim - cut, y + k]), line=False)
        d.dots("trim", 0, (x, y + k))
    elif outfit == "jerkin":
        d.part("linen", hips(hem, slim))
        d.part("leather", box(y - 1, y + k + 2))
        if row == DOWN:
            d.dots("linen", 1, (x, y), (x - 1, y), (x, y + 1), (x, y + 3), (x, y + 5))
            d.dots("leather", 2, (x - 1, y + 2), (x - 1, y + 4))
        d.part("trim", ("r", [L + slim + cut, y + k, R - slim - cut, y + k]), line=False, tone=1)
        d.dots("leather", 3, *[(i, y + k + 1) for i in range(L + slim + cut, R - slim - cut + 1)])
    elif outfit == "armor":
        d.part("slate", hips(hem, slim))
        d.part("steel", box(y - 1, y + k - 1), ("r", [L + 1, y + k - 1, R - 1, y + k]))
        if row == DOWN:
            d.dots("steel", 2, *[(x, y + i) for i in range(1, k)])
            d.dots("steel", 0, (x - 3, y + 1), (x - 2, y + 1))
        if row == UP:
            d.dots("steel", 2, *[(i, y + 3) for i in range(L + 1, R)])
        d.part("leather", ("r", [L + slim + cut, y + k + 1, R - slim - cut, y + k + 1]), line=False)
        d.dots("trim", 1, (x - 1, y + k + 1), (x, y + k + 1))
        d.dots("trim", 1, *[(i, y + k - 1) for i in range(L + 1, R)])
    else:
        naked = B["shirt"] == "skin"
        d.part("leather" if naked else B["shirt"], hips(hem, slim))
        d.part(B["shirt"], box(y - 1, y + k + 1))
        if naked and sex == "f":                                       # орк: повязка или ремень через плечо
            d.part("leather", ("r", [L + slim, y + 1, R - slim, y + 4]), line=False)
        elif naked and row != SIDE:
            s = 1 if row == DOWN else -1
            d.dots("leather", 1, *[(x + s * (i - 4), y + i) for i in range(1, k)], *[(x + s * (i - 5), y + i) for i in range(1, k)])
        if RACE == "elf" and row == DOWN:
            d.part("linen", ("r", [x - 1, y, x, hem]), line=False)
        if RACE == "undead":                                           # рваный подол и рёбра
            d.dots("dark", 3, *[(i, hem) for i in range(L, R + 1, 3)])
            if row == DOWN:
                d.dots("bone", 1, *[(x + i, y + j) for j in (3, 5) for i in (-2, -1, 0, 1)])
        if RACE == "felin" and row == DOWN:
            d.dots("linen", 1, (x, y + 4), (x - 1, y + 4))
        d.part("cloth" if RACE == "felin" else "leather", ("r", [L + slim + cut, y + k, R - slim - cut, y + k]), line=False, **({"tone": 2} if naked else {}))
        if row != UP:
            d.dots("gold", 1, (x + (2 if row == SIDE else 0), y + k))
    return d


def scarf(p, row):
    """Красный платок людей. У других рас на шее своё."""
    d = Layer()
    x, y, _, _ = anchors(p)
    if RACE != "human":
        races.collar(d, RACE, row, x, y, p)
        return d
    if row == DOWN:
        d.part("cloth", ("p", [(x - 6, y - 1), (x + 5, y - 1), (x + 3, y + 2), (x - 3, y + 1)]))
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
    role = {"robe": "violet", "jerkin": "linen", "armor": "slate", "": B["sleeve"]}[outfit]
    nx, ny = -vy / n, vx / n
    thick = max(1.0, B["limb"] - 0.1)
    nx, ny = nx * thick, ny * thick
    q = (B["limb"] + (0.35 if outfit == "robe" else 0)) / thick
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
    big = int(B["limb"] > 1.5)
    d.part("skin", ("r", [h[0] - 1 - big, h[1] - 1, h[0] + 1, h[1] + 1 + big]))
    return d


# ---------- голова: 12 на 12 от (x-6, y-12)
def head(p, row):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == SIDE:
        jaw = {"orc": ("p", [(x - 3, y - 6), (x + 6, y - 6), (x + 7, y - 2), (x + 5, y), (x - 1, y)]),
               "felin": ("r", [x + 4, y - 5, x + 7, y - 2])}.get(RACE, ("r", [x + 5, y - 6, x + 6, y - 4]))
        d.part("skin", ("e", [x - 5, y - 12, x + 6, y - 1]), jaw)
        if RACE not in ("orc", "felin", "undead", "goblin"):
            d.dots(*(("blush", 2) if RACE == "elf" else ("skin", 3)), (x + 5, y - 3), (x + 4, y - 3))
        d.part("skin", ("r", [x - 1, y - 6, x, y - 4]), tone=2, line=False)
        d.dots("skin", 0, (x - 1, y - 6))
    else:
        jaw = [("p", [(x - 6, y - 7), (x + 5, y - 7), (x + 5, y - 2), (x + 3, y), (x - 4, y), (x - 6, y - 2)])] if RACE == "orc" else []
        if RACE in ("human", "elf", "undead"):                         # лицо сужается к подбородку
            n = int(RACE == "elf")
            d.part("skin", ("e", [x - 6 + n, y - 12, x + 5 - n, y - 3]),
                   ("p", [(x - 6 + n, y - 7), (x + 5 - n, y - 7), (x + 4 - n, y - 3), (x + 1, y - 1), (x - 2, y - 1), (x - 5 + n, y - 3)]))
        else:
            d.part("skin", ("e", [x - 6, y - 12, x + 5, y - 1]), *jaw)
        if row == DOWN and RACE != "felin":
            if RACE != "elf":
                d.dots("skin", 2, (x, y - 5))
            if RACE not in ("orc", "undead", "goblin"):
                d.dots(*(("blush", 2) if RACE == "elf" else ("skin", 3)), (x - 1, y - 3), (x, y - 3))
    races.muzzle(d, RACE, row, x, y)
    return d


def ears(p, row, sex):
    d = Layer()
    _, _, x, y = anchors(p)
    races.ears(d, RACE, row, x, y, sex)
    return d


def tail(p, row, col):
    d = Layer()
    races.tail(d, row, anchors(p)[0], B["hem"] - 3 + min(1, p["bob"]), col)
    return d


def eyes(p, row, sex):
    """Взгляд: бровь к переносице ниже, тяжёлое веко, зрачок к носу и белок снаружи."""
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    brow = ("skin", 3) if RACE in ("orc", "goblin") else ("hair", 2 if RACE == "felin" else 3)
    for ex, out in (((x + 4, -1),) if row == SIDE else ((x - 3, -1), (x + 2, 1))):      # ex - край у носа
        if RACE == "undead":                                           # огонёк в провале глазницы
            d.dots("dark", 2, (ex, y - 7), (ex + out, y - 7), (ex + out * 2, y - 6), (ex + out, y - 5), (ex, y - 5), (ex + out, y - 8))
            d.dots("dark" if p["shut"] else "iris", 2, (ex, y - 6), (ex + out, y - 6))
            continue
        thick = RACE in ("orc", "dwarf")
        if RACE == "elf":                                              # большие ясные глаза, тонкая бровь дугой
            d.dots("hair", 2, (ex, y - 9), (ex + out, y - 9))
            d.dots("dark", 4, (ex, y - 7), (ex + out, y - 7), (ex + out * 2, y - 8 if sex == "f" else y - 7))
            if not p["shut"]:
                d.dots("iris", 1, (ex, y - 6), (ex, y - 5), (ex + out, y - 5))
                d.dots("white", 0, (ex + out, y - 6))
            continue
        d.dots(*brow, (ex, y - 8), (ex + out, y - 8 - (not thick)), *([(ex + out * 2, y - 9)] if sex == "m" or thick else []))
        if not thick:
            d.dots("skin", 2, (ex + out, y - 8))
        d.dots("dark", 4, (ex, y - 7), (ex + out, y - 7), *([(ex + out * 2, y - 7)] if sex == "f" else []))
        if p["shut"]:
            continue
        big = RACE in ("goblin", "felin")
        d.dots("iris" if big else "white", 1 if big else 0, (ex + out, y - 6))
        d.dots("dark" if big else "iris", 4 if big else 1, (ex, y - 6))
        if sex == "f" and big:                              # глаза крупнее
            d.dots("iris", 1, (ex, y - 5), (ex + out, y - 5))
    return d


def marks(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    side = row == SIDE
    if kind == "scar":
        k = x + 3
        d.dots("blush", 2, (k, y - 9), (k, y - 5), (k, y - 4), (k - 1, y - 3))
    elif kind == "freckles":
        d.dots("blush", 1, *([(x + 2, y - 4), (x + 4, y - 4), (x + 3, y - 3)] if side
                             else [(x - 4, y - 4), (x - 2, y - 4), (x + 1, y - 4), (x + 3, y - 4)]))
    elif kind == "warpaint":
        d.dots("cloth", 1, *([(x + 2, y - 4), (x + 3, y - 4), (x + 4, y - 4)] if side
                             else [(x - 4, y - 4), (x - 3, y - 4), (x + 2, y - 4), (x + 3, y - 4)]))
    else:
        races.marks(d, kind, row, x, y)
    return d


def beard(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    if row == UP:
        return d
    side = row == SIDE
    if kind == "braided" or RACE == "dwarf" and kind == "full":
        races.beard(d, kind, row, x, y, p["lag"])
    elif kind == "stubble":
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
                bx, by = x - 6 + s * i // 3, y - 4 + i * 3 + t * i // 2
                d.part("hair", ("r", [bx, by, bx + 1, by + 2]))
                d.dots("hair", 3, (bx + 1, by + 2))
    return d


def hair(p, row, kind):
    d = Layer()
    _, _, x, y = anchors(p)
    if races.hair(d, kind, row, x, y, p["lag"]):
        return d
    flat = kind in ("crop", "slick")
    h = 13 if flat else 14
    if row == DOWN:
        fringe = {"slick": [(x + 4, y - 10), (x, y - 11), (x - 4, y - 10)], "crop": [(x + 4, y - 11), (x, y - 11), (x - 4, y - 11)],
                  "straight": [(x + 5, y - 9), (x + 1, y - 11), (x - 1, y - 11), (x - 5, y - 9)], "bob": [(x + 5, y - 10), (x + 1, y - 10), (x - 5, y - 10)]
                  }.get(kind, [(x + 5, y - 10), (x + 2, y - 12), (x, y - 12), (x - 2, y - 11), (x - 5, y - 11), (x - 6, y - 9)])
        low = y - 8 if flat else y - 1 if kind in LONG else y - 5
        d.part("hair", ("p", [(x - 7, low), (x - 7, y - 11), (x - 4, y - h), (x + 2, y - h), (x + 6, y - 11), (x + 6, low), (x + 5, low)] + fringe + [(x - 6, low)]))
        d.dots("hair", 0, (x - 3, y - 12), (x - 2, y - 12), (x - 4, y - 11), (x - 5, y - 10), (x + 2, y - 12), (x + 3, y - 12), (x + 4, y - 11))
        d.dots("hair", 2, (x, y - 13), (x, y - 12), (x - 1, y - 12))
        if kind in ("short", "spiky", "braid", "tail", "bun"):         # вихры вместо гладкой шапки
            d.part("hair", ("p", [(x - 6, y - 11), (x - 8, y - 13), (x - 3, y - 13)]), ("p", [(x - 1, y - 13), (x + 1, y - 15), (x + 4, y - 13)]), line=False, tone=1)
            d.dots("hair", 3, (x - 9, y - 13), (x - 8, y - 14), (x - 7, y - 14), (x, y - 15), (x + 1, y - 16), (x + 2, y - 15))
    elif row == UP:
        low = y - 5 if kind == "crop" else y if kind in LONG else y - 2
        d.part("hair", ("e", [x - 6, y - 13, x + 5, y - 3] if kind == "crop" else [x - 7, y - 14, x + 6, y - 1]), ("r", [x - 5, y - 7, x + 4, low]))
        d.dots("hair", 0, (x - 4, y - 11), (x - 3, y - 12), (x - 2, y - 12), (x - 5, y - 10), (x + 2, y - 11), (x + 3, y - 10))
        d.dots("hair", 2, (x, y - 13), (x, y - 12), (x + 1, y - 11), (x + 1, y - 10), (x - 2, y - 9), (x - 2, y - 8), (x - 3, y - 7), (x - 3, y - 6),
               (x + 3, y - 7), (x + 3, y - 6), (x + 2, y - 5), (x, y - 6), (x, y - 5), (x, y - 4))
        if kind not in LONG and kind != "crop":                        # рваный край на шее
            d.dots("hair", 3, *[(x + i, low) for i in (-4, -1, 2)], (x - 5, low), (x + 4, low))
    else:
        low = {"crop": y - 6, "slick": y - 5}.get(kind, y if kind in LONG else y - 4)
        front = {"slick": y - 11, "crop": y - 10, "bob": y - 10, "straight": y - 10}.get(kind, y - 10)
        d.part("hair", ("p", [(x - 6, low), (x - 6, y - 10), (x - 3, y - h), (x + 3, y - h), (x + 7, y - 11), (x + 7, front), (x + 4, front), (x + 1, y - 10), (x, y - 7), (x - 1, y - 6), (x - 2, low)]))
        d.dots("hair", 0, (x - 3, y - 11), (x - 2, y - 12), (x - 1, y - 12), (x + 3, y - 12), (x - 4, y - 10))
        d.dots("hair", 2, (x + 1, y - 12), (x, y - 11), (x - 1, y - 10), (x - 2, y - 9), (x - 3, y - 8), (x - 4, y - 7), (x - 4, y - 6))
        if kind in ("short", "tail", "braid", "bun"):
            d.dots("hair", 3, (x - 8, y - 11), (x - 8, y - 6))
            d.dots("hair", 1, (x - 7, y - 11), (x - 7, y - 6))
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
        d.part("steel", ("p", [(x - 7, y - 9), (x - 7, y - 11), (x - 4, y - 14), (x + 3, y - 14), (x + 6, y - 11), (x + 6, y - 9)]))
        if row == DOWN:
            d.part("steel", ("r", [x - 1, y - 9, x, y - 6]), ("r", [x - 7, y - 7, x - 6, y - 3]), ("r", [x + 5, y - 7, x + 6, y - 3]))
            d.dots("trim", 0, *[(x - 1, y - i) for i in range(10, 15)])
        elif row == UP:
            d.part("steel", ("p", [(x - 7, y - 7), (x + 6, y - 7), (x + 5, y - 2), (x - 6, y - 2)]))
            d.dots("steel", 2, *[(i, y - 4) for i in range(x - 5, x + 5)])
        else:
            d.part("steel", ("p", [(x - 7, y - 7), (x, y - 7), (x + 1, y - 3), (x - 2, y - 2), (x - 6, y - 3)]))
        d.part("trim", ("r", [x - 7, y - 9, x + 6, y - 9]), line=False, tone=1)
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
    elif kind == "mirror_visor":                                       # глухой шлем, вместо лица пластина зеркала в золотой раме
        d.part("steel", ("p", [(x - 7, y - 7), (x - 7, y - 11), (x - 4, y - 14), (x + 3, y - 14), (x + 6, y - 11), (x + 6, y - 7)]))
        if row == DOWN:
            d.part("gold", ("p", [(x - 7, y - 9), (x - 1, y - 11), (x, y - 11), (x + 6, y - 9), (x + 6, y - 4), (x + 1, y), (x - 2, y), (x - 7, y - 4)]))
            d.part("ghost", ("p", [(x - 5, y - 8), (x - 1, y - 9), (x, y - 9), (x + 4, y - 8), (x + 4, y - 5), (x, y - 2), (x - 1, y - 2), (x - 5, y - 5)]), line=False, tone=1)
            d.dots("white", 0, (x - 4, y - 6), (x - 3, y - 7), (x - 2, y - 8), (x - 3, y - 6), (x - 2, y - 7))
            d.dots("ghost", 2, (x + 3, y - 5), (x + 2, y - 4), (x + 1, y - 3), (x + 3, y - 6))
        elif row == UP:
            d.part("steel", ("p", [(x - 7, y - 8), (x + 6, y - 8), (x + 5, y - 2), (x - 6, y - 2)]))
            d.part("gold", ("r", [x - 7, y - 8, x + 6, y - 8]), line=False, tone=1)
        else:
            d.part("steel", ("p", [(x - 7, y - 8), (x, y - 8), (x, y - 3), (x - 2, y - 2), (x - 6, y - 3)]))
            d.part("gold", ("p", [(x + 1, y - 10), (x + 7, y - 10), (x + 8, y - 6), (x + 5, y - 1), (x + 1, y - 2)]))
            d.part("ghost", ("p", [(x + 3, y - 8), (x + 6, y - 8), (x + 6, y - 5), (x + 4, y - 3), (x + 3, y - 3)]), line=False, tone=1)
            d.dots("white", 0, (x + 5, y - 7), (x + 4, y - 6))
    elif kind == "dawn_crown":
        d.part("gold", ("p", [(x - 7, y - 10), (x - 7, y - 15), (x - 4, y - 13), (x - 1, y - 17), (x + 3, y - 13), (x + 6, y - 15), (x + 6, y - 10)]))
        d.dots("fire", 0, (x - 1, y - 12), (x, y - 12), (x - 1, y - 11))
        d.dots("fire", 1, (x - 5, y - 11), (x + 4, y - 11), (x, y - 11))
    return d

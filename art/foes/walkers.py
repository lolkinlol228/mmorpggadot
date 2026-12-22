"""Те, кто на двух ногах, и каменные: скелеты склепа, Звонарь, Панцирник, Голем и Колокольный Страж."""
import math

from kit import BLACK, GLOW, HOT, WHITE, feet

SOUL = (126, 232, 220)


def gait(p, reach, lift):
    """Сдвиги двух ног."""
    if p["walk"] is None:
        return (0, 0), (0, 0)
    a = p["walk"] * math.tau
    return tuple((-math.cos(a + o) * reach, -max(0.0, math.sin(a + o)) * lift) for o in (0, math.pi))


def bob(p):
    return -abs(math.sin(p["walk"] * math.tau)) if p["walk"] is not None else -p["breath"]


# ---------- скелеты: 32 на 38, подошва на строке 34
def bones(d, p, role):
    G, k = 34, p["fall"]
    if k >= 0.7:                                                       # рассыпался горкой
        s = min(1, (k - 0.6) * 2.5)
        cloth = {"warrior": "rag", "archer": "green", "necromancer": "violet"}[role]
        d.part(cloth, ("p", [(6, G), (9, G - 6 + 2 * s), (16, G - 8 + 3 * s), (24, G - 5 + s), (27, G)]))
        d.part("bone", ("l", [(5, G - 1), (12, G - 2)], 1), ("l", [(20, G - 2), (28, G - 1)], 1), ("l", [(15, G - 4), (22, G - 6 + 2 * s)], 1))
        d.dots("bone", *[(15 + i * 2, G - 4 + j) for i in range(4) for j in range(2)], tone=0)
        skull(d, dict(p, blink=True), 10, G - 5, None)
        return
    lean = -p["hit"] * 3 + p["coil"] * 2 + p["hurt"] * 2
    x, y = 17 + lean * 0.6, 21 + bob(p) + p["coil"] + p["hit"] + k * 8
    (ax, ay), (bx, by) = gait(p, 4, 3)
    if p["coil"] or p["hit"]:
        ax, bx = -3 * max(p["coil"] * 0.6, p["hit"]), 3 * max(p["coil"] * 0.6, p["hit"])
    robe = role == "necromancer"
    if not robe:
        for dx, dy, tone in ((bx, by, 1), (ax, ay, 0)):
            hip = (17 + lean * 0.3 + (1 if tone else -1), y + 8)
            foot = (17 + (2 if tone else -2) + dx, G + dy)
            knee = ((hip[0] + foot[0]) / 2 - 1, (hip[1] + foot[1]) / 2)
            d.part("bone", ("l", [hip, knee, (foot[0], foot[1] - 1)], 1), ("r", [foot[0] - 2, foot[1], foot[0] + 1, foot[1]]), tone=tone)
    # дальняя рука и то, что в ней
    far = (x + 5, y + 7)
    if role == "warrior":
        sx, sy = (x + 6 - 4 * p["coil"], y + 5 - p["coil"])
        d.part("bone", ("l", [(x + 3, y + 2), (sx, sy)], 1))
        d.part("wood", ("e", [sx - 3, sy - 4, sx + 5, sy + 5]), lit=1, dark=2)
        d.part("iron", ("e", [sx, sy - 1, sx + 2, sy + 2]), tone=0)
    # тело
    if robe:
        w = 6 + abs(ax) * 0.2
        d.part("violet", ("p", [(x - 3, y), (x + 4, y), (x + 5, y + 8), (18 + w + bx * 0.3, G), (16 - w + ax * 0.3, G), (x - 4, y + 8)]), lit=1, dark=2)
        d.dots("violet", *[(x + 1 + i * 0.3, y + 5 + i) for i in range(8)], *[(x - 3 - i * 0.3, y + 7 + i) for i in range(6)], tone=2)
        d.dots("trim", *[(16 - w + 1 + i, G) for i in range(int(2 * w))], tone=1, over=True)
        d.part("leather", ("r", [x - 3, y + 7, x + 4, y + 8]), line=False)
        d.dots("bone", (x - 2, y + 9), (x, y + 10), (x + 2, y + 9), tone=0)
    else:
        d.part("dark", ("r", [x - 3, y, x + 3, y + 6]))
        for j in (1, 3, 5):
            d.dots("bone", *[(x - 3 + i, y + j) for i in range(7) if i != 4], tone=0 if j < 4 else 1)
        d.dots("bone", *[(x + 1, y + j) for j in range(7)], tone=1)
        d.part("rag" if role == "warrior" else "green", ("p", [(x - 4, y + 7), (x + 4, y + 7), (x + 4, y + 11), (x + 2, y + 10), (x, y + 12), (x - 2, y + 10), (x - 4, y + 11)]))
        if role == "archer":
            d.part("leather", ("l", [(x - 3, y), (x + 4, y + 6)], 1), line=False)
            d.part("wood", ("p", [(x + 4, y - 3), (x + 7, y - 4), (x + 8, y + 5), (x + 5, y + 6)]))
            d.dots("bone", (x + 4, y - 5), (x + 6, y - 6), (x + 7, y - 5), tone=0)
        else:
            d.part("iron", ("e", [x - 5, y - 2, x - 1, y + 2]))
    hx, hy = x - 1 + lean * 0.4, y - 5 + p["hurt"] - k * 1.5
    if robe:
        d.part("violet", ("p", [(hx - 5, hy + 4), (hx - 6, hy - 3), (hx - 2, hy - 8), (hx + 3, hy - 8), (hx + 8, hy - 2), (hx + 8, hy + 5), (hx + 4, hy + 8), (hx - 3, hy + 7)]), lit=1, dark=2)
    skull(d, p, hx, hy, role)
    if role == "warrior":
        d.part("iron", ("p", [(hx - 6, hy - 2), (hx - 5, hy - 6), (hx - 1, hy - 8), (hx + 3, hy - 7), (hx + 6, hy - 3), (hx + 6, hy + 1), (hx + 3, hy - 2)]))
        d.dots("rust", *[(hx - 5 + i, hy - 3) for i in range(9)], tone=1)
        d.part("cloth", ("p", [(hx, hy - 9), (hx + 5, hy - 11), (hx + 8, hy - 7), (hx + 4, hy - 8)]))
    elif role == "archer":
        d.part("green", ("p", [(hx - 6, hy - 2), (hx - 4, hy - 7), (hx + 1, hy - 9), (hx + 6, hy - 6), (hx + 8, hy + 3), (hx + 5, hy + 7), (hx + 4, hy - 1), (hx, hy - 4)]), lit=1, dark=2)
    else:
        d.part("violet", ("p", [(hx - 6, hy - 1), (hx - 5, hy - 7), (hx, hy - 9), (hx + 6, hy - 6), (hx + 8, hy + 3), (hx + 6, hy + 7), (hx + 4, hy - 1), (hx, hy - 4)]), lit=1, dark=2)
        d.dots("trim", *[(hx - 5 + i, hy - 3 - min(i, 4) * 0.4) for i in range(7)], tone=1)
    {"warrior": sword, "archer": bow, "necromancer": staff}[role](d, p, x, y)


def skull(d, p, x, y, role):
    d.part("bone", ("e", [x - 5, y - 6, x + 5, y + 3]), ("r", [x - 4, y + 2, x + 2, y + 5]), lit=2, dark=1)
    d.dots(BLACK, *[(x + a, y + b) for a in (-4, -3, 0, 1) for b in (-1, 0)], (x - 2, y + 2))
    if not p["blink"]:
        c = {"necromancer": (196, 142, 240), "archer": (170, 224, 120)}.get(role, HOT)
        d.dots(c, (x - 4, y), (x, y))
    d.dots("bone", (x - 3, y + 4), (x - 1, y + 4), (x + 1, y + 4), tone=2)
    if p["hit"] > 0.4 or p["hurt"] == 1:
        d.part("bone", ("r", [x - 4, y + 6, x + 1, y + 7]), tone=1)
        d.dots(BLACK, *[(x - 3 + i, y + 5) for i in range(5)])


def limb(d, a, b, role="bone"):
    d.part(role, ("l", [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 1), b], 1), ("r", [b[0] - 1, b[1] - 1, b[0], b[1]]), tone=0)


def blade(d, h, ang, n, role="steel"):
    c, s = math.cos(ang), math.sin(ang)
    d.part(role, ("l", [(h[0] + c * 2, h[1] + s * 2), (h[0] + c * n, h[1] + s * n)], 2), tone=0)
    d.dots(role, *[(h[0] + c * i - s, h[1] + s * i + c) for i in range(3, int(n))], tone=2, over=True)
    d.part("gold", ("l", [(h[0] + c * 1.5 - s * 2.4, h[1] + s * 1.5 + c * 2.4), (h[0] + c * 1.5 + s * 2.4, h[1] + s * 1.5 - c * 2.4)], 1), tone=1)


def sword(d, p, x, y):
    if p["coil"]:
        h, a = (x + 1 + 2 * p["coil"], y - 5 - 4 * p["coil"]), math.radians(-120 + 50 * p["coil"])
    elif p["hit"]:
        h, a = [((x - 7, y + 2), 178), ((x - 7, y + 5), 160), ((x - 6, y + 7), 142), ((x - 5, y + 7), 150)][p["i"] - 4]
        a = math.radians(a)
    else:
        h, a = (x - 5, y + 7), math.radians(152)
    limb(d, (x - 3, y + 1), h)
    blade(d, h, a, 7 if p["hit"] and p["i"] == 4 else 10)


def bow(d, p, x, y):
    act = p["coil"] > 0 or p["hit"] > 0.3
    h = (7, 18) if act else (x - 6, y + 7)
    pull = 0 if p["hit"] else p["coil"]
    limb(d, (x - 3, y + 1), h)
    d.part("wood", ("l", [(h[0] + 3, h[1] - 9), (h[0] + 0.5, h[1] - 6), (h[0] - 0.5, h[1]), (h[0] + 0.5, h[1] + 6), (h[0] + 3, h[1] + 9)], 1), tone=0)
    s = h[0] + 4 + pull * 5
    d.dots("linen", *[(h[0] + 4 + (s - h[0] - 4) * (1 - abs(j) / 8), h[1] + j) for j in range(-8, 9)], tone=0)
    if pull:
        d.dots("wood", *[(i, h[1]) for i in range(3, int(s))], tone=0)
        d.dots("steel", (2, h[1]), (3, h[1] - 1), (3, h[1] + 1), (3, h[1]), tone=0)
    limb(d, (x + 3, y + 2), (s + 1, h[1]) if act else (x + 4, y + 8))


def staff(d, p, x, y):
    act = p["coil"] or p["hit"] > 0.3
    h = (8 + (1 - p["hit"]) * act, y + 4) if act else (x - 6, y + 6)
    top = (5.5 if p["hit"] > 0.3 else 8 - p["coil"] * 1.5, 9 if act else y - 11)
    d.part("wood", ("l", [top, h, (h[0] + (h[0] - top[0]) * 0.8, 34)], 1), tone=0)
    d.part("violet", ("l", [(x - 3, y + 2), (h[0] + 1, h[1])], 3), dark=1)
    d.dots("bone", (h[0], h[1]), (h[0] - 1, h[1]), (h[0], h[1] + 1), tone=0)
    c = (196, 142, 240)
    r = 1 + p["coil"] * 1.6 + (p["i"] == 4 and p["hit"] > 0) * 2
    for i in range(12):
        t = i / 12 * math.tau
        if act and i % 2 == 0:
            d.dots(c, (top[0] + math.cos(t) * (r + 3), top[1] + math.sin(t) * (r + 3)))
    d.part("moon", ("e", [top[0] - r, top[1] - r, top[0] + r, top[1] + r]), tone=0)
    d.dots(c, *[(top[0] + a, top[1] + b) for a, b in ((-r, 0), (r, 0), (0, r), (0, -r))])


warrior = lambda d, p: bones(d, p, "warrior")
archer = lambda d, p: bones(d, p, "archer")
necromancer = lambda d, p: bones(d, p, "necromancer")


# ---------- колокол для Звонаря и Стража
def bell(d, x, y, r, tilt=0.0):
    c, s = math.cos(tilt), math.sin(tilt)
    q = lambda a, b: (x + a * c - b * s, y + a * s + b * c)
    d.part("brass", ("p", [q(-0.45 * r, 0), q(0.45 * r, 0), q(0.65 * r, r), q(1.1 * r, 1.8 * r), q(-1.1 * r, 1.8 * r), q(-0.65 * r, r)]), lit=1 + (r > 5), dark=1 + (r > 4))
    d.dots("brass", *[q(i * 0.5, 1.45 * r) for i in range(int(-1.8 * r), int(1.8 * r) + 1)], tone=2, over=True)
    e = q(-math.sin(tilt) * r * 0.8, 2.1 * r)
    d.part("iron", ("e", [e[0] - r * 0.25, e[1] - r * 0.25, e[0] + r * 0.25, e[1] + r * 0.25]), tone=1)


def rings(d, x, y, i, step=4, sides=(-1, 1)):
    """Дуги звона."""
    for k in range(2):
        r = 4 + ((i + k * 2) % 4) * step
        for s in sides:
            d.dots("brass", *[(x + s * math.cos(t / 10) * r, y + math.sin(t / 10) * r) for t in range(-6, 7)], tone=0)


def ringer(d, p):
    G, k = 34, p["fall"]
    ring = p["special"] == "ring"
    sway = math.sin(p["i"] / 8 * math.tau) if ring else 0
    x, y = 19 + p["coil"] * 2 - p["hit"] * 2 + p["hurt"] * 2, 17 + bob(p) + p["coil"] + p["hit"] + k * 10
    (ax, ay), (bx, by) = gait(p, 4, 2)
    for dx, dy in ((bx, by), (ax, ay)):
        d.part("boot", ("r", [16 + dx + (3 if dx is bx else 0), G - 2 + dy, 20 + dx + (3 if dx is bx else 0), G + dy]))
    # согнутая спина под рясой, на спине малый колокол
    w = 8 + k * 4
    d.part("robe", ("p", [(x - 5, y), (x + 4, y - 3), (x + 9, y + 4), (x + 8, G - 2), (x - w, G - 1 - (k < 0.5)), (x - 6, y + 7)]), lit=2, dark=3)
    d.dots("robe2", *[(x + 2 + i * 0.2, y + 6 + i) for i in range(int(G - y - 8))], *[(x - 3 - i * 0.2, y + 9 + i) for i in range(int(max(0, G - y - 11)))], tone=1, over=True)
    d.part("leather", ("l", [(x - 6, y + 9), (x + 8, y + 8)], 2), line=False)
    d.dots("gold", (x - 2, y + 9), (x - 1, y + 9), tone=0)
    if k < 0.6:
        bell(d, x + 8, y - 1, 3, 0.35 + sway * 0.4)
    # капюшон
    hx, hy = x - 4, y - 3 + p["hurt"] - k
    d.part("robe", ("p", [(hx - 6, hy + 3), (hx - 5, hy - 5), (hx, hy - 9), (hx + 6, hy - 7), (hx + 9, hy), (hx + 7, hy + 7), (hx, hy + 8), (hx - 4, hy + 7)]), lit=2, dark=2)
    d.part("dark", ("p", [(hx - 5, hy + 2), (hx - 4, hy - 3), (hx, hy - 4), (hx + 3, hy), (hx + 2, hy + 5), (hx - 3, hy + 5)]), line=False, tone=2)
    d.dots("trim", (hx - 5, hy - 4), (hx - 4, hy - 5), (hx - 2, hy - 6), (hx, hy - 6), (hx + 2, hy - 5), (hx + 4, hy - 2), (hx + 5, hy), (hx + 4, hy + 4), tone=1)
    if not p["blink"] and k < 0.7 and p["hurt"] < 1:
        d.dots(GLOW, (hx - 3, hy), (hx, hy), (hx - 3, hy + 1), (hx, hy + 1))
    d.part("linen", ("p", [(hx - 4, hy + 4), (hx + 1, hy + 4), (hx - 1, hy + 10), (hx - 3, hy + 8)]), tone=1)
    # ручной колокол
    if ring:
        h, t = (x - 11, y + 1 + abs(sway)), sway * 0.8
    elif p["coil"]:
        h, t = (x - 13, y - 1 - 9 * p["coil"]), 0.5 * p["coil"]
    elif p["hit"]:
        h, t = [((x - 11, y + 1), 0.9), ((x - 11, y + 5), 0.5), ((x - 10, y + 6), -0.4), ((x - 9, y + 6), 0.2)][p["i"] - 4]
    else:
        h, t = (x - 9, y + 6), (0 if p["walk"] is None else 0.3 * math.sin(p["walk"] * math.tau))
    if k >= 0.6:
        h, t = (6, G - 7), 0.6
    d.part("robe", ("l", [(x - 4, y + 4), (h[0] + 1, h[1])], 4), dark=1)
    d.part("linen", ("r", [h[0] - 1, h[1] - 1, h[0] + 1, h[1] + 1]), tone=1)
    bell(d, h[0], h[1] + 2, 4, t)
    if ring or p["i"] in (4, 5) and p["hit"]:
        rings(d, h[0], h[1] + 6, p["i"], 3, (-1,))


# ---------- Панцирник: каменный зверь, мягкий изнутри
def shell(d, p):
    G, k = 28, p["fall"]
    opened = p["special"] == "ring"
    gap = [1, 2, 4, 4, 4, 3, 2, 1][p["i"]] if opened else 0
    x, y = 1 + p["coil"] - p["hit"] + p["hurt"], 2 + bob(p) + p["coil"] * 1.5 + k * 3
    f = feet(p, 3, 2)
    for i in (3, 2, 1, 0):
        lx = (11, 31, 15, 27)[i] + x * 0.5 + f[i][0] + (0 if not k else (-3 if i in (0, 2) else 3) * k)
        ly = G + f[i][1]
        d.part("rock2" if i < 2 else "iron", ("p", [(lx - 3, 20 + y), (lx + 3, 20 + y), (lx + 3, ly), (lx - 4, ly), (lx - 4, ly - 2)]), dark=2)
    if opened:
        d.part("soft", ("e", [9 + x, 7 + y, 36 + x, 23 + y]), lit=2, dark=2)
        d.dots(WHITE, *[(16 + x + i * 5, 10 + y + (i % 2) * 2) for i in range(4)])
        d.dots("soft", *[(14 + x + i * 4 + j, 14 + y + j) for i in range(5) for j in range(2)], tone=2)
    # три пластины внахлёст, сзади вперёд
    for (a, b, c, e, lift) in ((24, 7, 38, 23, 1.0), (15, 4, 31, 22, 1.4), (7, 6, 22, 23, 1.0)):
        u = gap * lift
        d.part("rock", ("p", [(a + x, e + y - u - (e - b) * 0.45 * (gap > 2)), (a + x, b + 7 + y - u), (a + 3 + x, b + 2 + y - u), (a + 8 + x, b + y - u), (c - 3 + x, b + 4 + y - u), (c + x, b + 10 + y - u),
                               (c + x, e + y - u - (e - b) * 0.45 * (gap > 2))]), lit=2, dark=3)
        d.part("rock2", ("p", [(a + 7 + x, b + y - u), (a + 9 + x, max(1, b - 4 + y - u)), (a + 12 + x, b + 1 + y - u)]))
        d.dots("rock2", (a + 5 + x, b + 7 + y - u), (a + 6 + x, b + 8 + y - u), (a + 6 + x, b + 9 + y - u), (a + 7 + x, b + 10 + y - u), tone=2, over=True)
    d.dots("moss", (18 + x, 8 + y - gap * 1.4), (19 + x, 7 + y - gap * 1.4), (20 + x, 7 + y - gap * 1.4), (28 + x, 11 + y - gap), (29 + x, 11 + y - gap), (10 + x, 12 + y - gap), tone=1, over=True)
    # голова за лобовой плитой
    hx, hy = 7 + x + p["coil"] * 3 - p["hit"], 17 + y + p["hit"] - p["hurt"] * 2 + k
    d.part("rock2", ("p", [(hx - 5, hy + 4), (hx - 6, hy), (hx - 3, hy - 5), (hx + 3, hy - 6), (hx + 6, hy), (hx + 4, hy + 5)]), lit=2, dark=2)
    d.part("rock", ("p", [(hx - 6, hy - 1), (hx - 4, hy - 6), (hx, hy - 9), (hx + 3, hy - 5), (hx + 2, hy - 1)]), lit=1, dark=1)
    if p["blink"] or k > 0.6 or p["hurt"] == 1:
        d.dots(BLACK, (hx - 3, hy + 1), (hx - 2, hy + 1), (hx + 1, hy + 1))
    else:
        d.dots(BLACK, (hx - 4, hy), (hx - 3, hy), (hx - 2, hy), (hx - 2, hy + 1), (hx + 1, hy), (hx + 2, hy))
        d.dots(SOUL if opened else GLOW, (hx - 3, hy + 1), (hx + 1, hy + 1))
    d.dots(BLACK, *[(hx - 4 + i, hy + 3) for i in range(6)])
    if p["hit"] > 0.4:
        d.dots(BLACK, *[(hx - 3 + i, hy + 4) for i in range(4)])
        d.dots(WHITE, (hx - 4, hy + 4), (hx + 1, hy + 4))


# ---------- Каменный Голем, лицом к зрителю
def golem(d, p):
    G, k = 54, p["fall"]
    c = 28.5 + p["hurt"] * 1.5
    up = p["coil"]
    slam = p["hit"] if p["hit"] else 0
    y = 18 + bob(p) * 1.5 + slam * 7 - up * 2 + k * 12
    (ax, ay), (bx, by) = gait(p, 0, 4)
    for s, dy in ((-1, ay), (1, by)):
        lx = c + s * (8 + k * 5)
        d.part("rock2", ("p", [(lx - 5, min(y + 20, G - 4)), (lx + 5, min(y + 20, G - 4)), (lx + 6, G + dy - 3), (lx + 6, G + dy), (lx - 6, G + dy), (lx - 6, G + dy - 3)]), lit=2, dark=2)
        d.dots("rock2", (lx - 2, G + dy - 3), (lx - 1, G + dy - 4), (lx + 2, G + dy - 2), tone=2)
    heat = 1.0 if up > 0.5 or slam > 0.4 else 0.35 + 0.2 * p["breath"]
    # тело: плечи шире пояса
    d.part("rock", ("p", [(c - 16, y + 2), (c - 10, y - 4), (c + 10, y - 4), (c + 16, y + 2), (c + 13, y + 14), (c + 8, y + 23), (c - 8, y + 23), (c - 13, y + 14)]), lit=3, dark=4)
    for a, b in (((-12, 6), (-7, 8)), ((-7, 8), (-9, 15)), ((12, 4), (7, 9)), ((7, 9), (10, 16)), ((-4, 18), (-1, 22)), ((4, 17), (6, 21))):
        d.part("rock", ("l", [(c + a[0], y + a[1]), (c + b[0], y + b[1])], 1), line=False, tone=2)
    core = y + 10
    d.part("iron", ("p", [(c - 5, core), (c, core - 6), (c + 5, core), (c, core + 6)]), tone=2)
    glow = "fire" if k < 0.6 else "iron"
    d.part(glow, ("p", [(c - 3, core), (c, core - 4), (c + 3, core), (c, core + 4)]), line=False, tone=0 if heat > 0.9 else 1)
    if k < 0.6:
        d.dots(WHITE if heat > 0.9 else GLOW, (c, core), (c, core - 1), (c - 1, core))
        for s in (-1, 1):
            d.dots(HOT if heat > 0.5 else (170, 74, 48), (c + s * 6, core - 3), (c + s * 7, core - 4), (c + s * 8, core - 4), (c + s * 6, core + 3), (c + s * 7, core + 5))
    d.part("moss", ("p", [(c + 5, y - 4), (c + 13, y - 1), (c + 11, y + 2), (c + 7, y)]), line=False)
    # голова между плеч
    hy = y - 5 + p["hurt"] + slam
    d.part("rock", ("p", [(c - 6, hy + 4), (c - 7, hy - 3), (c - 4, hy - 8), (c + 3, hy - 9), (c + 7, hy - 4), (c + 6, hy + 4), (c, hy + 6)]), lit=2, dark=2)
    d.part("rock2", ("p", [(c - 7, hy - 3), (c - 1, hy - 1), (c + 1, hy - 1), (c + 7, hy - 3), (c + 6, hy - 5), (c - 6, hy - 5)]), line=False, tone=1)
    d.dots(BLACK, *[(c + s * (3 + i), hy + j) for s in (-1, 1) for i in (-1, 0, 1) for j in (0, 1)])
    if not p["blink"] and k < 0.6 and p["hurt"] < 1:
        d.dots(GLOW if heat > 0.9 else HOT, *[(c + s * (3 + i), hy + (i == 0 or 1)) for s in (-1, 1) for i in (0, 1)])
    d.dots("rock", *[(c - 2 + i, hy + 4) for i in range(5)], tone=2)
    d.dots("moss", (c + 2, hy - 9), (c + 3, hy - 8), (c + 4, hy - 7), (c + 3, hy - 9), tone=1)
    # руки: валуны
    for s in (-1, 1):
        sh = (c + s * 16, y + 4)
        swing = 0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * s * 3
        if up:                                                         # поднимает левый кулак, у дальних приёмов оба
            f = (c + s * (20 - 4 * up), y - 1 - 9 * up) if s < 0 else (c + 21, y + 17 - 5 * up)
        elif slam:
            f = (c - 17 + 2 * slam, 47 - 10 * (1 - slam)) if s < 0 else (c + 20, 45 - 6 * (1 - slam))
        else:
            f = (c + s * 21, y + 22 + swing)
        if k:
            f = (c + s * 21, min(48, f[1]))
        m = ((sh[0] + f[0]) / 2 + s * 2, (sh[1] + f[1]) / 2)
        d.part("rock2", ("l", [sh, m, f], 7), lit=1, dark=2)
        d.part("rock", ("p", [(sh[0] - 7, sh[1] + 3), (sh[0] - 6, sh[1] - 5), (sh[0], sh[1] - 8), (sh[0] + 6, sh[1] - 5), (sh[0] + 7, sh[1] + 3), (sh[0], sh[1] + 6)]), lit=2, dark=2)
        d.part("rock", ("p", [(f[0] - 7, f[1] + 1), (f[0] - 6, f[1] - 5), (f[0] - 1, f[1] - 7), (f[0] + 5, f[1] - 5), (f[0] + 7, f[1]), (f[0] + 5, f[1] + 6), (f[0] - 5, f[1] + 6)]), lit=2, dark=3)
        d.dots("rock", (f[0] - 3, f[1] + 2), (f[0] - 3, f[1] + 3), (f[0], f[1] + 2), (f[0], f[1] + 3), (f[0] + 3, f[1] + 2), (f[0] + 3, f[1] + 3), tone=2)
        if s < 0:
            d.dots("moss", (sh[0] - 3, sh[1] - 6), (sh[0] - 2, sh[1] - 7), (sh[0] - 1, sh[1] - 6), (sh[0], sh[1] - 7), (sh[0] - 4, sh[1] - 5), tone=1)
    if slam > 0.6:                                                     # брызги камня под кулаком
        for i, (a, b) in enumerate(((-26, 3), (-24, 7), (-8, 5), (-6, 2), (-28, 1))):
            d.dots("rock", (c + a, G - b), (c + a + 1, G - b), (c + a, G - b + 1), tone=i % 2)


# ---------- Колокольный Страж: доспех, шлем-колокол и молот-язык
def warden(d, p):
    G, k = 60, p["fall"]
    ring, opened = p["special"] == "ring", p["special"] == "open"
    sway = math.sin(p["i"] / 8 * math.tau) if ring else (0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * 0.3)
    slump = [4, 7, 8, 8, 7, 6, 4, 2][p["i"]] if opened else 0
    x = 33 + p["coil"] * 3 - p["hit"] * 3 + p["hurt"] * 2
    y = 24 + bob(p) * 1.5 + p["coil"] + p["hit"] * 5 + slump * 0.7 + k * 12
    (ax, ay), (bx, by) = gait(p, 5, 4)
    stride = max(p["hit"], p["coil"] * 0.5) * 4
    if ring:
        rings(d, 52, 44, p["i"], 3)
    bell(d, 53 + p["hurt"], min(y + 13, G - 13), 6, sway * 0.35)       # большой колокол на цепи сзади
    d.part("iron", ("l", [(x + 11, y + 6), (53 + p["hurt"], min(y + 12, G - 14))], 1), tone=0)
    for i, (dx, dy) in enumerate(((bx + stride, by), (ax - stride, ay))):
        lx = 38 - i * 11 + dx + (4 - 8 * i) * k
        top = min(y + 20, G - 6)
        d.part("mail", ("p", [(35 - i * 6, top), (43 - i * 8, top), (lx + 4, G + dy - 3), (lx + 4, G + dy), (lx - 6, G + dy), (lx - 5, G + dy - 4)]), lit=2, dark=3)
        d.part("brass", ("r", [lx - 5, G + dy - 7, lx + 4, G + dy - 6]), line=False, tone=1)
    # корпус
    d.part("mail", ("p", [(x - 12, y + 2), (x - 6, y - 4), (x + 9, y - 4), (x + 14, y + 4), (x + 12, y + 16), (x + 9, y + 24), (x - 9, y + 24), (x - 11, y + 14)]), lit=3, dark=4)
    d.part("cloth", ("p", [(x - 8, y + 20), (x + 2, y + 20), (x + 1, min(G - 2, y + 33)), (x - 3, min(G - 2, y + 30)), (x - 6, min(G - 2, y + 33))]), dark=2)
    d.dots("gold", (x - 3, y + 25), (x - 4, y + 26), (x - 2, y + 26), (x - 3, y + 27), tone=1, over=True)
    d.part("brass", ("r", [x - 10, y + 18, x + 10, y + 20]), dark=1)
    if opened:                                                         # панцирь раскрыт: горит сердцевина
        g = [2, 4, 6, 6, 6, 5, 3, 1][p["i"]]
        d.part("soft", ("e", [x - 3 - g, y + 1, x - 1 + g, y + 16]), lit=2, dark=2, tone=0 if 2 <= p["i"] <= 4 else None)
        d.dots(WHITE, (x - 2, y + 6), (x - 2, y + 8), (x - 3, y + 7), (x - 1, y + 7), (x - 2, y + 7))
        for s in (-1, 1):
            d.part("brass", ("p", [(x - 2 + s * (g + 1), y - 1), (x - 2 + s * (g + 4), y + 1), (x - 2 + s * (g + 4), y + 15), (x - 2 + s * (g + 1), y + 17)]), tone=1)
    else:
        d.part("brass", ("p", [(x - 9, y + 1), (x - 2, y + 4), (x + 6, y + 1), (x + 6, y + 3), (x - 2, y + 7), (x - 9, y + 3)]), line=False)
        d.dots("mail", *[(x - 2, y + i) for i in range(8, 18)], tone=2)
        d.dots("brass", (x - 8, y + 10), (x + 5, y + 10), (x - 7, y + 15), (x + 5, y + 15), tone=0)
    # дальнее плечо
    d.part("mail", ("p", [(x + 3, y + 4), (x + 4, y - 6), (x + 11, y - 11), (x + 17, y - 7), (x + 19, y + 1), (x + 16, y + 7), (x + 9, y + 6)]), lit=2, dark=3)
    d.part("iron", ("p", [(x + 10, y - 10), (x + 14, y - 16), (x + 15, y - 8)]), tone=1)
    d.part("brass", ("l", [(x + 5, y + 3), (x + 11, y + 3), (x + 18, y - 1)], 1), line=False, tone=1)
    # шлем-колокол с прорезью
    hx, hy = x - 6, y - 12 + p["hurt"] * 2 + p["hit"] * 2 + slump * 0.4 + k * 2
    d.part("brass", ("p", [(hx - 4, hy - 4), (hx + 4, hy - 4), (hx + 8, hy), (hx + 9, hy + 7), (hx + 11, hy + 12), (hx - 9, hy + 12), (hx - 8, hy + 7), (hx - 8, hy)]), lit=3, dark=3)
    d.part("brass", ("r", [hx - 1, hy - 7, hx + 1, hy - 5]))
    d.part("brass", ("r", [hx - 9, hy + 10, hx + 9, hy + 11]), line=False, tone=2)
    d.part("dark", ("r", [hx - 7, hy + 3, hx + 3, hy + 5]), line=False, tone=2)
    d.part("dark", ("r", [hx - 3, hy + 5, hx - 2, hy + 9]), line=False, tone=2)
    if not p["blink"] and k < 0.6 and p["hurt"] < 1:
        d.dots(SOUL if opened or ring else HOT, (hx - 6, hy + 4), (hx - 5, hy + 4), (hx, hy + 4), (hx + 1, hy + 4))
    # молот: язык колокола на древке
    if p["coil"]:
        h, e = (x - 14, y + 8 - 7 * p["coil"]), (x - 20, y - 2 - 13 * p["coil"])
    elif p["hit"]:
        h, e = [((x - 14, y + 4), (8, 40)), ((x - 13, y + 12), (9, 53)), ((x - 13, y + 13), (9, 53)), ((x - 13, y + 14), (10, 50))][p["i"] - 4]
    else:
        h, e = (x - 14, y + 15), (12 + sway * 2, 50)
    if opened:
        h, e = (x - 14, y + 17), (10, 53)
    if k:
        h, e = (x - 14, min(G - 6, y + 14)), (9, 53)
    e = (max(8, e[0]), max(8, e[1]))
    away = (h[0] + (h[0] - e[0]) * 0.5, h[1] + (h[1] - e[1]) * 0.5)
    d.part("wood", ("l", [e, h, away], 2), tone=0)
    d.part("iron", ("e", [e[0] - 7, e[1] - 6, e[0] + 7, e[1] + 6]), lit=3, dark=3)
    d.part("brass", ("l", [(e[0] - 1, e[1] - 6), (e[0] + 1, e[1] + 6)], 2), line=False, tone=1)
    d.part("mail", ("l", [(x - 9, y + 4), ((x - 9 + h[0]) / 2 - 2, (y + 4 + h[1]) / 2 + 1), h], 6), lit=1, dark=2)
    d.part("iron", ("e", [h[0] - 4, h[1] - 3, h[0] + 3, h[1] + 4]), lit=1, dark=1)
    d.part("mail", ("p", [(x - 18, y + 9), (x - 20, y + 2), (x - 16, y - 2), (x - 9, y - 3), (x - 4, y + 2), (x - 5, y + 9), (x - 11, y + 11)]), lit=2, dark=3)
    d.part("mail", ("l", [(x - 18, y + 4), (x - 11, y + 5), (x - 5, y + 4)], 1), line=False, tone=2)
    d.part("brass", ("l", [(x - 18, y + 8), (x - 11, y + 10), (x - 6, y + 8)], 1), line=False, tone=1)
    d.dots("brass", (x - 12, y + 1), (x - 11, y + 1), tone=0)
    if p["hit"] and p["i"] in (5, 6):
        for i, (a, b) in enumerate(((1, 3), (3, 8), (17, 4), (19, 9), (21, 2))):
            d.dots("rock", (a, G - b), (a + 1, G - b), (a, G - b - 1), tone=i % 2)

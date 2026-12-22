"""Расы: рост, плечи, одежда под бронёй и всё, чем голова одной расы отличается от другой.

y - высота плеч, w - прибавка к ширине, waist - от плеч до пояса, hem - край рубахи, arm - длина рук,
limb - толщина рук, leg - толщина ноги, gap - шире ли стойка, tilt - насколько поднято оружие в покое."""
from poses import DOWN, SIDE, UP

BUILDS = {
    "human": dict(y=30, w=-1, waist=6, hem=39, arm=1.0, limb=1.0, leg=3, gap=0, tilt=0, pants="dark", shirt="slate", sleeve="slate", foot="leather"),
    "elf": dict(y=28, w=-1, waist=6, hem=37, arm=1.0, limb=1.0, leg=3, gap=0, tilt=0, pants="linen", shirt="moss", sleeve="moss", foot="leather"),
    "dwarf": dict(y=34, w=2, waist=5, hem=42, arm=0.9, limb=1.6, leg=4, gap=1, tilt=16, pants="leather", shirt="cloth", sleeve="linen", foot="wood"),
    "orc": dict(y=29, w=2, waist=7, hem=40, arm=1.1, limb=1.7, leg=5, gap=0, tilt=0, pants="leather", shirt="skin", sleeve="skin", foot="skin"),
    "undead": dict(y=30, w=-1, waist=6, hem=40, arm=1.0, limb=0.9, leg=3, gap=0, tilt=0, pants="dark", shirt="violet", sleeve="dark", foot="skin"),
    "felin": dict(y=30, w=-1, waist=6, hem=39, arm=1.0, limb=1.0, leg=3, gap=0, tilt=0, pants="dark", shirt="leather", sleeve="skin", foot="skin"),
    "goblin": dict(y=35, w=-1, waist=4, hem=42, arm=0.8, limb=1.0, leg=3, gap=0, tilt=22, pants="wood", shirt="moss", sleeve="skin", foot="skin"),
}


# ---------- шея: у каждой расы своя вещь
def collar(d, race, row, x, y, p):
    side, lag = row == SIDE, p["lag"]
    if race == "elf":                                                  # ворот плаща с листом
        if row == DOWN:
            d.part("moss", ("p", [(x - 6, y - 1), (x + 5, y - 1), (x + 5, y + 2), (x, y + 1), (x - 1, y + 1), (x - 6, y + 2)]))
            d.dots("gold", 0, (x - 1, y + 1), (x, y + 2))
        elif row == UP:
            d.part("moss", ("p", [(x - 5, y - 2), (x + 4, y - 2), (x + 5, y + 11 - lag), (x - 6, y + 11 - lag)]))
            d.dots("moss", 2, *[(x + k, y + i) for k in (-3, 0, 3) for i in range(3, 11)])
        else:
            b = x - 5 - max(0, p["lean"])                              # плащ ровно падает вдоль спины
            d.part("moss", ("p", [(x - 4, y - 1), (x - 2, y), (x - 3, y + 10 - lag), (b, y + 10 - lag)]))
            d.part("moss", ("p", [(x - 4, y - 2), (x + 4, y - 2), (x + 3, y), (x - 3, y)]))
            d.dots("gold", 0, (x + 3, y))
    elif race == "orc":                                                # шкура на плече
        if side:
            d.part("fur", ("p", [(x - 5, y - 1), (x + 3, y - 1), (x + 3, y + 1), (x, y + 3), (x - 5, y + 3)]))
            d.dots("fur", 0, (x - 3, y), (x, y))
        else:
            d.part("fur", ("p", [(x - 8, y), (x - 5, y - 1), (x + 4, y - 1), (x + 7, y), (x + 6, y + 3), (x + 3, y + 1), (x, y + 3), (x - 1, y + 3), (x - 4, y + 1), (x - 7, y + 3)]))
            d.dots("bone", 1, *([(x - 3, y + 1), (x + 2, y + 1)] if row == DOWN else []))
    elif race == "undead":                                             # рваный ворот
        w = 5 if side else 6
        d.part("violet", ("p", [(x - w, y - 1), (x + w - 1, y - 1), (x + w - 1, y + 2), (x + 2, y + 1), (x, y + 3), (x - 3, y + 1), (x - w, y + 3)]))
    elif race == "felin":                                              # шейный платок узлом вперёд
        if row == UP:
            d.part("cloth", ("r", [x - 5, y - 2, x + 4, y - 1]))
        else:
            k = 2 if side else 0
            d.part("cloth", ("p", [(x - 5 + k // 2, y - 1), (x + 4, y - 1), (x + 1 + k, y + 3), (x - 1 + k, y + 3)]))
            d.dots("gold", 1, (x + k, y))
    elif race == "goblin":                                             # очки мастера на шее
        d.part("leather", ("r", [x - 5, y - 2, x + 4, y - 1]))
        if row != UP:
            for k in ((2,) if side else (-3, 1)):
                d.part("iron", ("r", [x + k, y - 1, x + k + 1, y]))
                d.dots("ghost", 1, (x + k, y - 1), (x + k + 1, y))
    elif race == "dwarf":                                              # меховой воротник
        w = 6 if side else 8
        d.part("fur", ("p", [(x - w, y - 1), (x - w + 2, y - 2), (x + w - 3, y - 2), (x + w - 1, y - 1), (x + w - 1, y + 1), (x - w, y + 1)]))
        d.dots("fur", 0, *[(i, y) for i in range(x - w + 1, x + w - 1, 3)])


# ---------- уши и клыки: ложатся поверх волос и шлема
def ears(d, race, row, x, y, sex):
    side = row == SIDE

    def both(role, pts, inner=()):
        for s in (-1, 1):
            d.part(role, ("p", [(x + a if s > 0 else x - 1 - a, y + b) for a, b in pts]))
            if row == DOWN:
                d.dots("blush", 1, *[(x + a if s > 0 else x - 1 - a, y + b) for a, b in inner])

    if race == "elf":
        if side:
            d.part("skin", ("p", [(x - 1, y - 5), (x - 1, y - 7), (x - 5, y - 10), (x - 6, y - 10), (x - 3, y - 5)]))
            d.dots("blush", 1, (x - 2, y - 6))
        else:
            both("skin", [(6, -7), (6, -5), (7, -5), (10, -10), (9, -10)], [(7, -6), (8, -8)])
    elif race == "goblin":
        if side:
            d.part("skin", ("p", [(x, y - 2), (x, y - 6), (x - 6, y - 9), (x - 11, y - 9), (x - 6, y - 4)]))
            d.dots("blush", 1, (x - 2, y - 5), (x - 3, y - 6), (x - 5, y - 7))
            d.dots("skin", 3, (x + 2, y - 2), (x + 3, y - 2), (x + 4, y - 2))
            d.dots("bone", 0, (x + 3, y - 2))
        else:
            both("skin", [(6, -7), (6, -3), (9, -3), (15, -9), (10, -8)], [(8, -5), (9, -6), (10, -6)])
        if row == DOWN:                                                # кривая ухмылка
            d.dots("skin", 3, *[(x + i, y - 2) for i in range(-3, 2)], (x + 2, y - 3))
            d.dots("bone", 0, (x - 2, y - 2), (x + 1, y - 2))
    elif race == "orc":
        if side:
            d.part("skin", ("p", [(x - 1, y - 3), (x - 1, y - 6), (x - 5, y - 8), (x - 3, y - 4)]))
            d.dots("bone", 0, (x + 4, y - 3), (x + 4, y - 4))
        else:
            both("skin", [(6, -7), (6, -4), (9, -8)])
        if row == DOWN:
            d.dots("skin", 3, *[(x + i, y - 2) for i in range(-2, 2)])
            d.dots("bone", 0, *[(x + i, y - j) for i in (-3, 2) for j in ((2, 3) if sex == "f" else (2, 3, 4))])
    elif race == "felin":
        if side:
            d.part("skin", ("p", [(x - 3, y - 11), (x - 2, y - 18), (x + 3, y - 12)]))
            d.dots("blush", 1, (x - 1, y - 14), (x, y - 13), (x - 1, y - 13))
            d.dots("hair", 1, (x - 2, y - 17), (x - 2, y - 18), (x - 1, y - 16))
        else:
            both("skin", [(1, -12), (6, -18), (7, -10)], [(5, -14), (5, -13), (4, -13)])
            d.dots("hair", 1, *[(x + a, y + b) for a, b in ((6, -18), (6, -17), (5, -17), (-7, -18), (-7, -17), (-6, -17))])


def muzzle(d, race, row, x, y):
    """Черты самой головы, под бородой и волосами."""
    if row == UP:
        return
    side = row == SIDE
    if race == "felin":
        d.part("linen", ("r", [x + 3, y - 4, x + 7, y - 2] if side else [x - 2, y - 4, x + 1, y - 2]), line=False, tone=0)
        d.dots("blush", 2, *([(x + 7, y - 4)] if side else [(x - 1, y - 4), (x, y - 4)]))
        d.dots("skin", 3, *([(x + 6, y - 2), (x + 5, y - 2)] if side else [(x - 2, y - 2), (x + 1, y - 2)]))
    elif race == "undead":                                             # впалые щёки и сжатые зубы
        d.dots("skin", 2, *([(x + 1, y - 3), (x + 2, y - 2)] if side else [(x - 5, y - 3), (x - 4, y - 2), (x + 4, y - 3), (x + 3, y - 2)]))
        d.dots("skin", 3, *([(x + 4, y - 2), (x + 5, y - 2)] if side else [(x - 2, y - 2), (x, y - 2), (x + 1, y - 2)]))


def tail(d, row, x, hip, col):
    """Кошачий хвост живёт отдельно от шага: качается и отстаёт."""
    s = [0, 1, 1, 0, 0, -1, -1, 0][col % 8]
    lift = 2 if 10 <= col < 18 else 0
    if row == SIDE:
        pts = [(x - 4, hip), (x - 8, hip + 1 - lift), (x - 11, hip - 2 - lift + s), (x - 11 - s, hip - 7 - lift)]
    else:
        k = 1 if row == DOWN else -1
        pts = [(x + k * 3, hip + 1), (x + k * 8, hip + 1), (x + k * 11, hip - 2), (x + k * (10 + s), hip - 7)]
    d.part("skin", ("l", pts, 2))
    a, b = pts[-1], pts[-2]
    d.part("hair", ("l", [a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)], 2), line=False)


# ---------- причёски, бороды и метки, которых нет у людей
def hair(d, kind, row, x, y, lag):
    side, t = row == SIDE, -lag
    if kind == "mohawk":
        if side:
            d.part("hair", ("p", [(x + 6, y - 10), (x + 5, y - 15), (x + 1, y - 18), (x - 4, y - 17), (x - 8, y - 12), (x - 8, y - 5 + t),
                                  (x - 5, y - 7), (x - 4, y - 11), (x, y - 12)]))
        elif row == DOWN:
            d.part("hair", ("p", [(x - 2, y - 10), (x - 3, y - 14), (x - 2, y - 16), (x - 1, y - 15), (x, y - 17), (x + 2, y - 14), (x + 1, y - 10)]))
        else:
            d.part("hair", ("p", [(x - 2, y - 17), (x + 1, y - 17), (x + 2, y - 8), (x + 1, y - 2 + t), (x - 2, y - 2 + t), (x - 3, y - 8)]))
        d.dots("hair", 0, (x - 1, y - 15), (x, y - 16), (x - 1, y - 13))
    elif kind == "topknot":
        if row == UP:                                                  # виски выбриты, хвост падает набок
            d.part("hair", ("e", [x - 4, y - 13, x + 3, y - 7]))
        else:
            d.part("hair", ("p", [(x - 4, y - 11), (x - 3, y - 13), (x + 2, y - 13), (x + 3, y - 11)]))
        k, s = (x - 2, -1) if side else (x - 1, 1)
        a = k - 1 if side else k + 2
        d.part("hair", ("p", [(a, y - 16), (a + s * 3, y - 15), (a + s * 5, y - 11), (a + s * 5, y - 6 + t), (a + s * 3, y - 9 + t), (a, y - 13)]))
        d.part("hair", ("e", [k - 1, y - 17, k + 2, y - 13]))
        d.dots("cloth", 1, *[(i, y - 13) for i in range(k - 1, k + 3)])
    elif kind == "tufts":
        d.part("hair", ("p", [(x - 4, y - 10), (x - 7, y - 13), (x - 3, y - 13), (x - 3, y - 15), (x, y - 14), (x + 4, y - 17), (x + 3, y - 13), (x + 6, y - 12), (x + 3, y - 10)]))
        if row == UP:
            d.part("hair", ("p", [(x - 3, y - 10), (x + 2, y - 10), (x, y - 5)]))
    elif kind == "wisps":
        d.part("hair", ("p", [(x - 6, y - 8), (x - 5, y - 12), (x - 1, y - 14), (x + 3, y - 13), (x, y - 12), (x - 3, y - 10)]), ("l", [(x - 7, y - 8), (x - 7, y - 2 + t)], 1))
        if not side:
            d.part("hair", ("l", [(x + 6, y - 9), (x + 6, y - 4 + t)], 1), ("l", [(x + 3, y - 13), (x + 5, y - 10)], 1))
        if row == UP:
            d.part("hair", ("l", [(x - 2, y - 11), (x - 2, y - 4)], 1), ("l", [(x + 2, y - 10), (x + 2, y - 2 + t)], 1))
    else:
        return False
    return True


def beard(d, kind, row, x, y, lag):
    """Дварфья борода: вдвое больше людской, с усами."""
    if row == UP:
        return
    side, t = row == SIDE, -lag
    if kind == "braided":
        d.part("hair", ("p", [(x - 1, y - 5), (x + 1, y - 3), (x + 6, y - 3), (x + 6, y + 1), (x, y + 2)] if side
                        else [(x - 7, y - 6), (x - 4, y - 3), (x + 3, y - 3), (x + 6, y - 6), (x + 6, y), (x + 3, y + 2), (x - 4, y + 2), (x - 7, y)]))
        for k in ((3,) if side else (-4, 2)):
            d.part("hair", ("r", [x + k - 1, y, x + k + 1, y + 6 + t]))
            d.dots("hair", 3, (x + k - 1, y + 1), (x + k, y + 2), (x + k + 1, y + 3))
            d.dots("gold", 1, (x + k, y + 5 + t), (x + k + 1, y + 5 + t))
    else:
        d.part("hair", ("p", [(x - 2, y - 6), (x + 1, y - 3), (x + 6, y - 3), (x + 7, y + 1), (x + 5, y + 6 + t), (x + 2, y + 7 + t), (x - 1, y + 2)] if side
                        else [(x - 7, y - 6), (x - 4, y - 3), (x + 3, y - 3), (x + 6, y - 6), (x + 6, y + 1), (x + 3, y + 6 + t), (x, y + 8 + t),
                              (x - 1, y + 8 + t), (x - 4, y + 6 + t), (x - 7, y + 1)]))
        d.dots("hair", 2, *([(x + 2, y + 2), (x + 4, y + 4)] if side else [(x - 4, y + 1), (x + 3, y + 1), (x - 2, y + 4), (x + 1, y + 4)]))
    a, b = (x + 2, x + 7) if side else (x - 4, x + 3)
    d.part("hair", ("r", [a, y - 3, b, y - 2]), tone=0)
    d.dots("hair", 3, *([(x + 5, y - 1)] if side else [(x - 1, y - 1), (x, y - 1)]))


# роль, тон, точки сбоку, точки спереди
MARKS = {
    "leafmark": ("moss", 1, [(3, -8), (4, -9), (2, -4)], [(-1, -8), (0, -9), (-4, -4), (3, -4), (-5, -5), (4, -5)]),
    "soot": ("dark", 1, [(1, -4), (2, -3), (4, -8), (3, -8)], [(-5, -4), (-4, -3), (2, -8), (3, -8), (4, -7)]),
    "runes": ("ghost", 1, [(1, -8), (2, -9), (3, -8), (2, -7), (1, -4)], [(-4, -8), (-4, -9), (-3, -9), (3, -8), (3, -9), (2, -9), (-1, -8), (0, -8)]),
    "tribal": ("dark", 2, [(2, -8), (3, -8), (1, -4), (2, -3), (1, -5)],
               [(-5, -5), (-5, -4), (-4, -3), (4, -5), (4, -4), (3, -3), (-1, -9), (0, -9), (-1, -8), (0, -8)]),
    "stitches": ("dark", 2, [(2, -9), (3, -8), (4, -9), (4, -8)], [(1, -10), (2, -9), (3, -8), (3, -10), (1, -8), (4, -9)]),
    "bones": ("bone", 0, [(1, -4), (2, -3), (3, -9), (4, -9)], [(-5, -4), (-4, -3), (4, -4), (3, -3), (-2, -9), (1, -9), (-1, -10), (0, -10)]),
    "stripes": ("hair", 2, [(0, -10), (2, -10), (0, -4), (1, -4), (0, -7)],
                [(-3, -10), (-1, -9), (0, -9), (2, -10), (-6, -5), (-5, -5), (4, -5), (5, -5), (-6, -7), (5, -7)]),
    "whiskers": ("linen", 0, [(2, -3), (1, -4), (2, -1), (1, -1)], [(-6, -4), (-5, -3), (-7, -2), (-5, -2), (5, -4), (4, -3), (6, -2), (4, -2)]),
}


def marks(d, kind, row, x, y):
    if row == UP:
        return
    if kind == "earrings":
        for k in ((x - 5,) if row == SIDE else (x - 11, x + 10)):
            d.part("gold", ("r", [k, y - 4, k, y - 2]), tone=0)
    elif kind in MARKS:
        role, tone, side, front = MARKS[kind]
        d.dots(role, tone, *[(x + a, y + b) for a, b in (side if row == SIDE else front)])

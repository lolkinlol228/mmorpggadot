"""Жители Гнилых топей: пиявка, её яйцо, болотник и Болотная Матка. Свет, контур и палитра общие (kit.py), все смотрят влево.

    python art/foes/bog.py      # пишет листы в assets/custom/actors
"""
import math
from pathlib import Path

from kit import ATTACK, BLACK, FALL, GLOW, IDLE, NEW, P, R, WALK, WHITE, feet, mix, px, ramp, sheet

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
R.update({k: ramp(v, 190) for k, v in {
    "leech": "c8586a 8a2f48 5c2038 2a1220", "leechlow": "e09a84 b4685c 7c4244 3a1c28", "gum": "f0a0a0 c86070 8c3a50 3a1424",
    "silt": "8c7a56 63553e 443a30 221d1c", "silt2": "6c5e46 4c4234 352d28 1e1a1a", "twig": "a88a62 74593e 4e3a2e 261c1a", "weed": "a8c060 6f8f3e 48642e 22301c",
    "toad": "94a860 667c42 465a34 1f2a1e", "toad2": "7a8e50 54693a 3a4c2e 1c261c", "pink": "f4b8a8 d0847c 9c585c 4a2832", "egg": "e8f4c8 b4cc90 7c9a68 34462e"}.items()})
DARKEYE, YOLK = (30, 34, 26), (74, 60, 58)


# ---------- пиявка, 38 на 26
def leech(d, p):
    k, row = p["fall"], p["row"]
    G = 23
    swell = (p["coil"] if row == 2 else 0) - (0.6 * p["hit"] if row == 2 else 0)
    n = 7
    reach = p["hit"] * (4 if row == 0 else 2) - p["coil"] * 3
    seg = []
    for i in range(n):                                                 # i = 0 хвост, последняя - голова
        u = i / (n - 1)
        x = 34 - u * 23 - reach * u + p["hurt"] * 2
        r = 1.3 + math.sin(min(1, u * 1.1) * math.pi * 0.6) * 4.7
        hump = 0
        if p["walk"] is not None:                                      # идёт гусеницей: горб бежит вперёд
            hump = max(0, math.sin((p["walk"] - u * 0.8) * math.tau)) * 4
            x += math.cos((p["walk"] - u * 0.8) * math.tau) * 1.3
        rear = u ** 2 * (5 + 4 * p["coil"] * (row != 2) - 3 * p["hit"] * (row == 0)) * (1 - k)
        r += swell * (3.2 - abs(u - 0.45) * 3) + (0.4 if p["breath"] and 1 < i < 5 else 0)
        r *= 1 - 0.35 * k
        seg.append((x, G - r - hump - rear, r))
    d.part("leech", *[("e", [x - r - 0.6, y - r, x + r + 0.6, y + r]) for x, y, r in seg],
           *[("l", [(a[0], a[1]), (b[0], b[1])], max(2, int(min(a[2], b[2]) * 1.7))) for a, b in zip(seg, seg[1:])], lit=1, dark=3)
    for j, (x, y, r) in enumerate(seg):
        d.dots("leechlow", *[(x + v, y + r - 1) for v in range(-int(r * 0.7), int(r * 0.7) + 1)], tone=1, over=True)
        if 0 < j < n - 1:                                              # складки кожи, а не панцирь: коротко и только сверху
            d.dots("leech", *[(x - r * 0.5 + abs(v) * 0.35, y - 1 + v) for v in range(-int(r * 0.7), int(r * 0.5))], tone=2, over=True)
        if r > 3.4:                                                    # мокрый блеск
            d.dots(WHITE, (x - 1, y - r + 2), over=True)
            d.dots("gum", (x, y - r + 2), (x + 1, y - r + 2), tone=0, over=True)
    x, y, r = seg[-1]
    wide = 1 if p["hit"] > 0.4 or p["coil"] > 0.5 else 0
    if k < 0.9:                                                        # круглый рот с кольцом зубов
        d.part("gum", ("e", [x - r - 2, y - 3 - wide, x - r + 4, y + 3 + wide]), lit=1, dark=1)
        d.part("gum", ("e", [x - r - 1, y - 1.6 - wide, x - r + 2, y + 1.6 + wide]), line=False, tone=2)
        d.dots((40, 12, 24), *[(x - r + dx, y + dy) for dx in (0, 1) for dy in range(-1 - wide, 2 + wide)])
        d.dots(WHITE, (x - r - 1, y - 1 - wide), (x - r + 2, y - 1 - wide), (x - r - 1, y + 1 + wide), (x - r + 2, y + 1 + wide))
    if not p["blink"] and k < 0.6:
        d.dots(BLACK, (x + 1, y - r + 2), (x + 3, y - r + 3))
        d.dots(GLOW, (x, y - r + 2), (x + 2, y - r + 3))
    if swell > 0.5:                                                    # налилась кровью: светлые растяжки
        for x, y, r in seg[1:5]:
            d.dots("gum", (x, y - r + 2), (x + 1, y - r + 3), (x + 1, y - r + 4), tone=0)


# ---------- яйцо пиявки, 38 на 26: внутри шевелится тень
def egg(d, p):
    k = p["fall"]
    beat = 1 if p["i"] % 2 else 0
    x, h = 19 + (p["i"] % 3 - 1) * (1 if p["walk"] is not None or p["coil"] else 0), 16 - k * 9 + beat * (k == 0)
    d.part("weed", ("e", [x - 11, 19, x + 11, 25]), dark=1)
    d.part("egg", ("e", [x - 7 - k * 3, 23 - h, x + 7 + k * 3, 23]), lit=2, dark=2)
    if k < 0.5:
        d.part("leech", ("l", [(x - 2, 17 - beat), (x + 2, 14), (x + 2, 11 + beat), (x - 1, 11)], 3), line=False, tone=1)
        d.dots(BLACK, (x - 2, 11))
        d.dots(WHITE, (x - 4, 11), (x - 4, 12), (x - 3, 10))
    else:
        d.dots("leech", (x - 4, 21), (x, 20), (x + 3, 22), (x + 5, 21), tone=1)


# ---------- болотник, 44 на 48
def bogman(d, p):
    k, row = p["fall"], p["row"]
    G = 45
    sink = (p["coil"] * 15 if row == 2 else 0) + k * 24
    if row == 2 and p["hit"]:
        sink = 12 * (1 - p["hit"])
    f = feet(p, 4, 3)
    lean = -p["hit"] * 4 + p["coil"] * 2 + p["hurt"] * 2
    y = round(sink + p["coil"] * (row != 2) * 1 - p["breath"])
    cx = 24 + lean
    q = lambda pts: [(a + lean, min(G, b + y)) for a, b in pts]
    arm = p["coil"] * 13 - p["hit"] * 5 if row != 2 else p["hit"] * 6
    # дальняя рука
    d.part("silt2", ("l", q([(17, 21), (12, 29), (10, 36 - arm * (row == 1) * 0.9)]), 5))
    # ноги-кочки
    if sink < 12:
        for i, (x0, name) in enumerate(((19, "silt2"), (28, "silt"))):
            dx, dy = f[1 - i]
            d.part(name, ("p", [(x0 - 3 + lean * 0.4, 35 + y), (x0 + 4 + lean * 0.4, 35 + y), (x0 + 4 + dx, G + dy), (x0 - 5 + dx, G + dy)]), dark=2)
    # туловище горбом
    d.part("silt", ("p", q([(16, 40), (12, 30), (13, 20), (19, 12), (27, 9), (34, 14), (37, 24), (35, 34), (32, 41)])), lit=2, dark=3)
    for x, yy in ((30, 18), (33, 26), (27, 30), (31, 34), (22, 35)):   # комья и ряска на спине
        if yy + y < G - 2:
            d.dots("silt", (x + lean, yy + y), (x + 1 + lean, yy + y), tone=2, over=True)
    for x, yy, w in ((25, 9, 5), (31, 12, 4), (34, 20, 2)):
        d.part("weed", ("e", [x - w + lean, yy - 2 + y, x + w + lean, yy + 2 + y]), dark=1)
    # ветки вместо рогов
    if k < 0.75:
        for a, b, c in (((22, 12), (22, 5), (26, 1)), ((22, 6), (19, 3), (18, 0)), ((29, 11), (32, 5), (31, 1)), ((32, 6), (36, 3), (38, 3))):
            d.part("twig", ("l", q([a, b, c]), 1), tone=0)
        d.dots("weed", *q([(26, 1), (18, 1), (38, 3), (37, 2)]), tone=0)
    # голова впереди и ниже плеч
    hx_, hy = 15 + lean, 20 + y
    if hy < G - 3:
        d.part("silt", ("e", [hx_ - 6, hy - 6, hx_ + 6, min(G, hy + 5)]), lit=2, dark=1)
        d.part("silt2", ("p", [(hx_ - 7, hy - 3), (hx_ + 3, hy - 5), (hx_ + 3, hy - 3), (hx_ - 6, hy - 1)]), line=False, tone=2)
        beard = min(12, G - hy - 2)
        if beard > 3:
            open_ = 2 if p["hit"] > 0.4 or p["coil"] > 0.6 else 0
            d.part("weed", ("p", [(hx_ - 6, hy + 2 + open_), (hx_ + 5, hy + 2 + open_), (hx_ + 4, hy + beard * 0.6), (hx_ + 1, hy + beard * 0.7), (hx_ - 1, hy + beard), (hx_ - 3, hy + beard * 0.7), (hx_ - 5, hy + beard * 0.8)]), dark=1)
            if open_:
                d.dots((26, 20, 20), *[(hx_ + v, hy + 2 + w) for v in range(-4, 3) for w in (0, 1)])
        if not p["blink"] and k < 0.7:
            for e in (-4, 0):
                d.dots(GLOW, (hx_ + e, hy - 1), (hx_ + e + 1, hy - 1))
                d.dots((244, 150, 62), (hx_ + e, hy), (hx_ + e + 1, hy))
    # ближняя рука с кулаком-кочкой
    if k < 0.75:
        sh = (31 + lean, 22 + y)
        if row == 0 and p["hit"] > 0.3:
            fist = (9 + lean, 34 + y * 0.4)
            elbow = (22 + lean, 30 + y)
        elif row == 1 and p["hit"] > 0.3:
            fist = (11 + lean, 22 + y)
            elbow = (22 + lean, 24 + y)
        else:
            fist = (30 + lean - arm * 0.3 + (f[0][0] if p["walk"] is not None else 0), 38 + y - arm * 2)
            elbow = (35 + lean, 31 + y - arm * 1.2)
        fy = min(G - 3, fist[1])
        d.part("silt", ("l", [sh, elbow, (fist[0], fy)], 5), dark=2)
        d.part("silt", ("e", [fist[0] - 5, fy - 4, fist[0] + 5, min(G, fy + 5)]), lit=2, dark=2)
        d.dots("weed", (fist[0] - 2, fy - 3), (fist[0] - 1, fy - 3), (fist[0] + 2, fy - 2), tone=0)
        if row == 1 and p["coil"] > 0.6:                               # ком трясины над головой
            d.part("weed", ("e", [fist[0] - 6, fy - 12, fist[0] + 6, fy - 3]), lit=2, dark=2)
    if sink > 3 and k == 0:                                             # уходит в ил
        d.part("silt2", ("e", [cx - 15, G - 5, cx + 15, G + 1]), dark=1)
        d.dots("weed", (cx - 9, G - 3), (cx + 2, G - 2), (cx + 9, G - 3), tone=0)
    elif k > 0.6:
        d.part("weed", ("e", [cx - 16, G - 5, cx + 14, G]), dark=1)
        d.part("twig", ("l", [(cx - 6, G - 5), (cx - 2, G - 11), (cx + 3, G - 13)], 1), tone=0)


# ---------- Болотная Матка, 112 на 80
EGGS = ((57, 17, 9), (75, 15, 10), (91, 23, 9), (67, 9, 7), (84, 11, 7), (101, 34, 7))


def mother(d, p):
    k, row, i = p["fall"], p["row"], p["i"]
    G = 76
    roar = p["special"]
    puff = p["coil"] * 6 - p["hit"] * 3 if row == 3 else (3 if roar else 0)
    jump = -p["hit"] * 9 if row == 1 and p["back"] == 0 else 0
    crouch = p["coil"] * (5 if row == 1 else 2)
    y = round(crouch + jump - p["breath"] + k * 14 + p["hurt"] * 2)
    x = round(-p["hit"] * 4 * (row != 3) + p["coil"] * 2 + p["hurt"] * 3)
    f = feet(p, 5, 4)
    step = [px(v[1]) for v in f]
    mouth = {0: 0.4 * p["coil"] + p["hit"], 1: 0.3 * p["hit"], 2: 0.6 * p["coil"] + p["hit"], 3: 0.5 * p["hit"]}[row]
    mouth = 1 if roar else min(1, mouth)
    # хвост пиявки
    d.part("toad2", ("p", [(92 + x, 48 + y), (103 + x, 44 + y), (110, 54 + y * 0.6), (109, 64 + y * 0.4), (100 + x, 68 + y * 0.4), (88 + x, 66 + y * 0.5)]), dark=2)
    for v in (98, 103):
        d.dots("toad2", *[(v + x, 51 + y * 0.8 + w) for w in range(12)], tone=2, over=True)
    # дальняя передняя лапа
    d.part("toad2", ("p", [(30 + x, 56 + y), (40 + x, 56 + y), (36 + f[2][0], G - 2 + step[2]), (18 + f[2][0], G - 2 + step[2]), (22 + f[2][0], G - 6 + step[2])]), dark=2)
    # яйца за спиной, потом спина, потом передние яйца
    for a, (ex, ey, er) in enumerate(EGGS):
        if k > 0.55:
            continue
        wob = 1 if (i + a) % 3 == 0 else 0
        cx_, cy_, er = ex + x * 0.8, ey + y + 6 - puff * 0.6 - wob * 0.6, er + wob * 0.5
        d.part("egg", ("e", [cx_ - er, cy_ - er, cx_ + er, cy_ + er]), lit=2, dark=2)
        d.part("leech", ("l", [(cx_ - er * 0.35, cy_ + 2), (cx_ + er * 0.2, cy_ - 1), (cx_ - er * 0.1, cy_ - er * 0.4)], 2), line=False, tone=2)
        d.dots(WHITE, (cx_ - er * 0.5, cy_ - er * 0.5), (cx_ - er * 0.5 + 1, cy_ - er * 0.5), (cx_ - er * 0.5, cy_ - er * 0.5 + 1))
    # тело
    top = 26 + y - puff
    body = [(44 + x, 34 + y), (54 + x, top + 2), (70 + x, top - 2), (88 + x, top + 3), (101 + x + puff * 0.4, 42 + y), (103 + x + puff * 0.4, 58 + y * 0.6), (94 + x, 70 + y * 0.3), (66 + x, 73), (38 + x, 70), (30 + x, 56 + y)]
    d.part("toad", ("p", body), lit=3, dark=4)
    for bx, by, br in ((62, 38, 3), (74, 34, 2), (84, 42, 3), (92, 52, 2), (70, 48, 2), (80, 56, 3), (95, 42, 2)):
        d.part("toad", ("e", [bx - br + x, by - br * 0.8 + y * 0.8, bx + br + x, by + br * 0.8 + y * 0.8]), line=False, lit=1, dark=1)
        d.dots("toad", *[(bx + v + x, by + br * 0.8 + 1 + y * 0.8) for v in range(-1, br)], tone=2, over=True)
    # розовое брюхо складками
    belly = [(34 + x, 52 + y), (50 + x, 54 + y), (62 + x + puff, 60 + y * 0.6), (66 + x + puff, 70), (40 + x, 71), (30 + x, 62 + y * 0.5)]
    d.part("pink", ("p", belly), lit=2, dark=2, line=False)
    for v in range(3):
        yy = 58 + v * 4 + y * 0.5
        d.dots("pink", *[(a + x, yy + (a - 36) * 0.06) for a in range(37 + v, 56 + v * 3)], tone=2, over=True)
    # голова: широкая пасть и глаза навыкате
    hy = y - (4 if roar else 0) + (2 if p["blink"] else 0) * 0
    head = [(8 + x, 44 + hy), (12 + x, 36 + hy), (24 + x, 30 + hy), (42 + x, 29 + hy), (54 + x, 36 + hy), (56 + x, 48 + hy), (46 + x, 54 + hy), (14 + x, 52 + hy)]
    gape = px(mouth * 11)
    d.part("pink", ("p", [(12 + x, 47 + hy + gape * 0.5), (52 + x, 47 + hy), (52 + x, 54 + hy + gape * 0.7), (38 + x, 59 + hy + gape), (16 + x, 57 + hy + gape)]), lit=1, dark=2)
    if gape > 2:
        d.part("gum", ("p", [(12 + x, 45 + hy), (50 + x, 46 + hy), (46 + x, 52 + hy + gape * 0.6), (17 + x, 53 + hy + gape * 0.8)]), tone=2)
        d.part("gum", ("p", [(18 + x, 50 + hy + gape * 0.3), (42 + x, 50 + hy + gape * 0.3), (38 + x, 52 + hy + gape * 0.6), (20 + x, 53 + hy + gape * 0.7)]), line=False, tone=0)
    d.part("toad", ("p", head), lit=2, dark=2)
    d.dots(BLACK, *[(a + x, 48 + hy + round(math.sin((a - 11) / 42 * math.pi) * 2) - (a > 46)) for a in range(11, 54)])
    if gape > 2:
        for a in range(14, 50, 5):
            d.dots(WHITE, (a + x, 50 + hy), (a + 1 + x, 50 + hy), (a + x, 51 + hy))
    d.dots("toad", (17 + x, 40 + hy), (18 + x, 40 + hy), (13 + x, 41 + hy), tone=2)
    for ex, big in ((21, 6), (43, 7)):                                 # дальний и ближний глаз
        ey = 27 + hy
        d.part("toad", ("e", [ex - big + x, ey - big, ex + big + x, ey + big]), lit=2, dark=1)
        if p["blink"] or k > 0.6 or p["hurt"] == 1:
            d.dots(BLACK, *[(ex + v + x, ey) for v in range(-big + 2, big - 1)])
        else:
            d.part("gold", ("e", [ex - big + 2 + x, ey - big + 3, ex + big - 2 + x, ey + big - 2]), lit=1, dark=1)
            d.dots(BLACK, *[(ex + v + x - 1, ey + w) for v in range(-2, 3) for w in (0, 1)])
            d.dots(BLACK, *[(ex + v + x, ey - big + 2) for v in range(-big + 2, big - 1)])
            d.dots(WHITE, (ex - 2 + x, ey - 1))
    if row == 0 and p["hit"] > 0.6:                                    # язык
        d.part("gum", ("l", [(16 + x, 52 + hy + gape * 0.4), (6, 55 + hy), (2, 58 + hy)], 4), lit=1)
    if row == 2 and p["coil"] > 0.7:
        d.part("weed", ("e", [18 + x, 47 + hy, 34 + x, 58 + hy]), lit=2)
    # задняя и ближняя передняя лапы
    if k < 0.9:
        d.part("toad", ("p", [(78 + x, 52 + y * 0.8), (92 + x, 50 + y * 0.8), (98 + x, 60 + y * 0.5), (92 + f[1][0], G + step[1]), (66 + f[1][0], G + step[1]), (68 + f[1][0], G - 4 + step[1]), (80 + x * 0.5, G - 7)]), lit=2, dark=2)
        fx = f[0][0] - (6 if row == 1 and p["hit"] else 0)
        d.part("toad", ("p", [(46 + x, 54 + y), (58 + x, 54 + y), (56 + fx, G - 6 + step[0]), (54 + fx, G + step[0]), (30 + fx, G + step[0]), (32 + fx, G - 4 + step[0]), (44 + fx, G - 8 + step[0])]), lit=2, dark=2)
        for base, s in ((32 + fx, step[0]), (68 + f[1][0], step[1])):
            for v in range(3):
                d.dots("toad", (base + 3 + v * 5, G - 1 + s), (base + 3 + v * 5, G - 2 + s), tone=3)
                d.dots("bone", (base - 1 + v * 5, G - 1 + s), (base - 1 + v * 5, G + s), tone=0)
    for a, b, w in ((60, 30, 7), (90, 34, 5), (48, 31, 3)):            # ряска свисает со спины
        if k < 0.55:
            d.part("weed", ("p", [(a - w + x, b + y), (a + w + x, b + y), (a + w - 1 + x, b + 3 + y), (a + 1 + x, b + 3 + y), (a + x, b + 7 + y), (a - 2 + x, b + 3 + y), (a - w + 1 + x, b + 3 + y)]), dark=1)


def boss_rows():
    hit = [dict(q) for q in ATTACK]
    rows = [IDLE, WALK] + [[dict(q, row=r) for q in hit] for r in range(4)]
    rows.append([P(hurt=1.0), P(hurt=0.5, i=1)] + FALL)
    rows.append([P(special="roar" if 0 < v < 5 else None, i=v, breath=v % 2) for v in range(6)])
    return rows


if __name__ == "__main__":
    for name, draw, w, h, rows in (("leech", leech, 38, 26, NEW), ("leech_egg", egg, 38, 26, NEW), ("bogman", bogman, 44, 48, NEW), ("boss_bog_mother", mother, 112, 80, boss_rows())):
        sheet(draw, w, h, rows).save(OUT / (name + ".png"))

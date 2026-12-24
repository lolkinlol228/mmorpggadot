"""Последние предметы снаружи той же рукой, что дома: ветродуй, гнездо грифона, зеркала песков, гонг, шлагбаум, купель.
python art/buildings/edge.py [имя…]. Размер кадра и подошва прежние; wind_fan_spin — десять кадров полного оборота."""
import math
import sys

from PIL import Image

from far import CLOTH, RED, limb, lump
from far import GLASS as TEAL
from gear import ALLBARE, disc, tub
from hearth import IRON
from homes import INK, OUT, ROOFS, STONE, WOOD, Pic, hx, rnd
from lands import GOLD, LIT, WEED, save
from works import COPPER

STRAW, POOL = ROOFS["straw"], hx("a4d4dc", "6fb4c4", "4a8ca4", "356a84")


def hoop(p, cx, cy, rx, ry, w, c):
    """Обруч лицом к зрителю: свет слева сверху, у внутреннего края тень."""
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            d = math.hypot((x - cx) / rx, (y - cy) / ry); k = math.hypot((x - cx) / (rx - w), (y - cy) / (ry - w))
            if d <= 1.01 and k > 1: lit = -(x - cx) / rx * .55 - (y - cy) / ry * .8; p.box(x, y, 1, 1, c[2 if k < 1 + 1.2 / rx else 0 if lit > .4 else 1 if lit > -.45 else 2])


def wind_fan(ph=0.0):
    """Ветродуй: мельничные лопасти в железном обруче. Раньше такой гнал воздух в горн, теперь его развернули к соседнему острову."""
    p = Pic(84, 88); cx, cy = 39, 34; tub(p, cx, 77, 82, 26, 27, STONE, 7); disc(p, cx, 70, 26, 7, STONE[0]); disc(p, cx, 70, 22, 5, STONE[2])
    limb(p, [(66, 78), (69, 64), (72, 52)], 3, 3, IRON); disc(p, 72, 50, 3, 3, RED[1]); p.box(70, 48, 3, 1, RED[0])
    for i in range(10, 0, -1): disc(p, cx + i, cy - i // 3, 31, 31, IRON[3 if i % 5 else 4])                          # труба уходит вглубь
    disc(p, cx, cy, 30, 30, INK)
    for q in (-1, 1): limb(p, [(cx + q * 24, 73), (cx + q * 13, 52), (cx, cy)], 5, 4)
    for k in range(5):                                                       # парусина на рейке, одна лопасть красная
        a = k * math.tau / 5 + .3 + ph; u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a)); c = RED if k == 0 else CLOTH; at = lambda r, s: (cx + u[0] * r + v[0] * s, cy + u[1] * r + v[1] * s)
        p.d.polygon([at(6, 0), at(26, 0), at(24, 12), at(9, 8)], fill=c[1]); p.d.polygon([at(8, 6), at(25, 8), at(24, 12), at(9, 8)], fill=c[2])
        for r in (13, 19): p.d.line(at(r, 1) + at(r + 1, 9), fill=c[2])
        p.d.line(at(4, 0) + at(27, 0), fill=WOOD[1], width=3); p.d.line(at(4, -1) + at(27, -1), fill=WOOD[0])
    hoop(p, cx, cy, 32, 32, 4, GOLD)
    for k in range(8): a = k * math.tau / 8 + .39; p.box(round(cx + math.cos(a) * 30), round(cy + math.sin(a) * 30), 2, 2, WOOD[3])
    disc(p, cx, cy, 5, 5, GOLD[2]); disc(p, cx, cy, 4, 4, GOLD[1]); p.box(cx - 3, cy - 3, 4, 2, GOLD[0]); p.box(cx - 1, cy - 1, 3, 3, IRON[3]); p.beam(20, 74, 38, 4)
    return p, ALLBARE


def griffin_nest():
    """Гнездо грифона: ветки и доски с моста, тряпьё, кости и чей-то сундучок."""
    p = Pic(78, 58); cx, cy = 37, 24
    twig = lambda a, r, w, i: limb(p, [(cx + math.cos(a + d) * (29 + r) * k, cy + math.sin(a + d) * (12 + r * .5) * k + w) for d, k in ((-.33, 1.05), (0, 1), (.33, 1.08))], 3, 2, (WOOD, STRAW, WOOD[1:])[i % 3])
    for i in range(16): twig(math.pi + math.pi * (i + .5) / 16, rnd(i, 1) * 5 - 2, i % 3 * 3 - 2, i)
    disc(p, cx, cy + 3, 26, 11, WOOD[4]); disc(p, cx, cy + 5, 23, 8, STRAW[2])
    for i in range(26): a, r = rnd(i, 2) * math.tau, rnd(i, 3) ** .5; p.box(round(cx + math.cos(a) * 20 * r) - 2, round(cy + 5 + math.sin(a) * 6 * r), 5, 1, STRAW[i % 2])
    p.box(22, 15, 18, 12, WOOD[1]); p.box(22, 11, 18, 6, WOOD[2]); p.box(22, 11, 18, 2, WOOD[0]); p.box(22, 17, 18, 1, WOOD[4]); p.box(39, 13, 1, 14, WOOD[3]); [p.box(x, 11, 2, 16, IRON[2]) for x in (25, 35)]; p.box(29, 16, 4, 5, GOLD[1]); p.box(29, 16, 3, 1, GOLD[0]); p.box(30, 18, 1, 2, INK)
    for x, y in ((45, 21), (52, 25)): limb(p, [(x, y), (x + 5, y - 1), (x + 10, y - 3)], 2, 2, CLOTH); p.box(x - 1, y - 1, 3, 3, CLOTH[0]); p.box(x + 9, y - 5, 3, 3, CLOTH[0])
    for i in range(22): twig(math.pi * (i + .5) / 22, rnd(i, 5) * 5 - 2, 3 + i % 4 * 3, i + 1)
    p.d.polygon([(8, 27), (19, 31), (17, 40), (13, 37), (10, 41), (5, 35)], fill=RED[1]); p.d.line((8, 27, 19, 31), fill=RED[0]); p.d.line((12, 31, 11, 38), fill=RED[2]); return p, ALLBARE


def mirror(s):
    """Зеркало солнечной печи: лист стекла в медной раме на поворотной станине. s — куда повёрнуто."""
    p = Pic(60, 64); cx, cy, rx = 30, 29, 21 if s > 0 else 16
    for i in range(8): p.box(11 + i // 2, 55 - i, 37, 1, WOOD[1 if i < 7 else 2])
    p.beam(10, 56, 38, 4); p.stone(23, 48, 15, 8, 1)
    for x in (8, 48): p.post(x, 25, 32, 4)
    for x in (8, 48 - (21 - rx) * (s < 0)): p.box(x - 1 + (21 - rx if x == 8 else 0) * 0, 26, 6 + (21 - rx), 5, GOLD[1]); p.box(x - 1, 26, 6 + (21 - rx), 1, GOLD[0]); p.box(x - 1, 30, 6 + (21 - rx), 1, GOLD[2])
    disc(p, cx + 2, cy + 1, rx, 23, GOLD[2]); disc(p, cx, cy, rx - 2, 21, TEAL[1])
    for y in range(cy - 21, cy + 22):                                       # край стекла глубже, наискось блик
        w = (rx - 3) * math.sqrt(max(0, 1 - ((y - cy) / 20.5) ** 2))
        for x in range(round(cx - w), round(cx + w) + 1): v = (x - cx) + (y - cy) * .8; e = math.hypot((x - cx - 2) / (rx - 4), (y - cy - 2) / 19); p.box(x, y, 1, 1, TEAL[2] if e > 1 else (LIT[0] if s < 0 else TEAL[0]) if -4 < v < 1 or 3 < v < 5 else TEAL[1])
    hoop(p, cx, cy, rx, 23, 3, GOLD)
    for a in range(8): t = a * math.tau / 8 + .39; p.box(round(cx + math.cos(t) * (rx - 1)) - 1, round(cy + math.sin(t) * 22) - 1, 2, 2, WOOD[2])
    return p, ALLBARE


def gong():
    """Гонг у входа в круг: бронзовый диск в деревянной раме."""
    p = Pic(48, 50)
    for x in (8, 35): p.post(x, 10, 33, 4); p.box(x - 3, 42, 10, 4, WOOD[2]); p.box(x - 3, 42, 10, 1, WOOD[0]); p.box(x - 3, 45, 10, 1, WOOD[4])
    p.beam(3, 7, 41, 4); [p.box(x, 11, 1, 6, CLOTH[2]) for x in (17, 30)]
    disc(p, 24, 26, 11, 11, GOLD[2]); disc(p, 23, 25, 10, 10, GOLD[1]); p.d.arc((13, 15, 33, 35), 160, 300, fill=GOLD[0], width=2); p.d.ellipse((17, 19, 30, 32), outline=GOLD[2]); disc(p, 23, 25, 3, 3, GOLD[0]); p.box(23, 26, 4, 3, GOLD[2])
    limb(p, [(43, 40), (43, 28), (42, 18)], 2, 2); lump(p, 42, 17, 3, 3, RED, 1, 99, 0); return p, ALLBARE


def toll_bar():
    """Шлагбаум: полосатая жердь поднята, на конце камень-противовес."""
    p = Pic(70, 64); p.post(11, 33, 26, 6); p.box(9, 31, 10, 3, WOOD[0]); p.box(9, 33, 10, 1, WOOD[3]); p.stone(8, 54, 12, 7, 1)
    for i in range(56): c = RED if i // 7 % 2 == 0 else CLOTH; x, y = 3 + i, 49 - round(i * .68); p.box(x, y, 1, 5, c[1]); p.box(x, y, 1, 1, c[0]); p.box(x, y + 4, 1, 1, c[2])
    p.stone(0, 46, 10, 10, 1); p.box(12, 39, 4, 4, IRON[2]); p.box(12, 39, 3, 1, IRON[0]); return p, ()


def rope_slide():
    """Канатный спуск: столб с роликом, канат уходит за край, на крюке ременная петля."""
    p = Pic(50, 78); p.stone(8, 57, 21, 11, 1); limb(p, [(20, 24), (27, 42), (34, 62)], 4, 4); p.post(16, 3, 56, 6); p.beam(6, 8, 27, 4); p.box(17, 1, 4, 3, WOOD[0])
    disc(p, 19, 17, 6, 6, IRON[4]); disc(p, 19, 17, 5, 5, IRON[1]); p.d.arc((14, 12, 24, 22), 160, 300, fill=IRON[0]); disc(p, 19, 17, 2, 2, IRON[3])
    p.box(9, 12, 1, 15, STRAW[1]); p.d.ellipse((4, 26, 14, 37), outline=RED[2], width=3); p.d.ellipse((4, 26, 14, 37), outline=RED[1], width=2); p.d.arc((4, 26, 14, 37), 160, 300, fill=RED[0])
    for i in range(4): tub(p, 34, 66 - i * 3, 67 - i * 3, 7, 7, STRAW, 2); p.box(28, 67 - i * 3, 13, 1, STRAW[3])
    disc(p, 34, 54, 7, 2, STRAW[0]); disc(p, 34, 54, 3, 1, STRAW[3]); return p, ()


def basin(front):
    """Фонтан на площади: каменная чаша, вода в ней стоит всегда. Передний борт отдельно, он закрывает ноги камня."""
    p = Pic(88, 60); cx, cy, rx, ry = 44, 26, 42, 22
    if not front:
        tub(p, cx, cy + ry - 6, cy + ry + 3, 37, 37, POOL[1:], 18); disc(p, cx, cy + 3, 36, 18, POOL[1]); p.d.arc((cx - 36, cy - 15, cx + 36, cy + 21), 180, 360, fill=POOL[2], width=3)
        for x, y, w in ((24, 26, 11), (46, 21, 14), (38, 35, 12), (60, 30, 9)): p.box(x, y, w, 1, POOL[0])
    for x in range(cx - rx, cx + rx + 1):
        u = (x - cx) / (rx + .5); a = math.sqrt(1 - u * u); i = (x - cx) / (rx - 7); b = math.sqrt(max(0, 1 - i * i)) * (ry - 5); k = int((math.asin(u) + 1.6) * 3.6); f = (math.asin(u) + 1.6) * 3.6 % 1
        lo, hi = round(cy + b), round(cy + a * ry); t = (rnd(k, 5) > .55) + (u > .4)
        if front:
            for y in range(lo, hi + 1): p.box(x, y, 1, 1, STONE[3 if f < .07 else 0 if y < lo + 2 else min(2, t)])
            for y in range(hi + 1, hi + 10): z = y - hi; p.box(x, y, 1, 1, STONE[4 if z == 1 or f < .08 else min(3, 1 + t + (z > 6))])
            if k in (2, 8) and .35 < f < .65: p.box(x, hi + 4, 1, 4, COPPER[1]); p.box(x, hi + 4, 1, 1, COPPER[0])                 # водомёты
        else:
            lo, hi = round(cy - a * ry), round(cy - b)
            for y in range(lo, hi + 1): p.box(x, y, 1, 1, STONE[3 if f < .07 else 0 if y < lo + 2 else min(2, t)])
            for y in range(hi + 1, min(hi + 5, cy + 1)): p.box(x, y, 1, 1, STONE[3])
    if front: lump(p, 15, 42, 6, 3, WEED, 2); lump(p, 71, 45, 7, 3, WEED, 4)
    return p, ALLBARE


ALL = {f.__name__: f for f in (wind_fan, griffin_nest, gong, toll_bar, rope_slide)}
ALL |= {"sun_mirror_l": lambda: mirror(1), "sun_mirror_r": lambda: mirror(-1), "basin": lambda: basin(0), "basin_rim": lambda: basin(1)}
if __name__ == "__main__":
    save(ALL, sys.argv[1:]); (OUT / "basin_rim_shadow.png").unlink(missing_ok=True)      # тень даёт сама чаша
    if "wind_fan" in (sys.argv[1:] or ALL):
        strip = Image.new("RGBA", (840, 88))
        for n in range(10): strip.paste(wind_fan(n * math.pi / 5)[0].finish(ALLBARE).im, (n * 84, 0))
        strip.save(OUT / "wind_fan_spin.png", optimize=True)

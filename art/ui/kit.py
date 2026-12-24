"""Рамки, кнопки, полоски и значки меню: дерево, железо, пергамент. Рисуется попиксельно, 1:1.
Запуск из корня проекта: python art/ui/kit.py. Поля девятин записаны в scripts/ui_kit.gd (MARGINS)."""
import random
from pathlib import Path
from PIL import Image

OUT_DIR = Path("assets/custom/ui")
INK = (22, 16, 20)
WOOD = [(48, 31, 25), (74, 48, 34), (101, 67, 44), (129, 89, 56), (164, 118, 73)]
IRON = [(45, 46, 56), (77, 80, 92), (112, 117, 128), (156, 161, 168), (199, 203, 205)]
BRASS = [(92, 60, 30), (148, 101, 44), (203, 151, 70), (241, 205, 124)]
BODY = [(27, 25, 34), (33, 31, 41), (39, 36, 48)]
WELL = [(17, 15, 21), (23, 21, 29), (52, 48, 62)]
PAPER = [(121, 90, 56), (178, 145, 97), (209, 180, 129), (226, 202, 154), (240, 222, 180)]


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), tuple(c) + (255,) if len(c) == 3 else tuple(c))


def box(im, x, y, w, h, c):
    for j in range(y, y + h):
        for i in range(x, x + w):
            put(im, i, j, c)


def streaks(rng, length, rows):
    """Волокна: [строка][место] = сдвиг тона. Повторяются без шва по длине."""
    g = [[0] * length for _ in range(rows)]
    for r in range(rows):
        for _ in range(max(1, length // 14)):
            at, n = rng.randrange(length), rng.randrange(4, 11)
            for i in range(n):
                g[r][(at + i) % length] = -1
    return g


def wood_frame(im, border, rng, corner):
    """Рама из четырёх досок. Свет сверху слева."""
    w, h = im.size
    gx, gy = streaks(rng, w - corner * 2, border), streaks(rng, h - corner * 2, border)
    top = [None, 4, 3, 3, 2, 1, 1][:border]
    low = [1, 2, 3, 2, 2, 1, None][-border:]
    for d in range(border):
        for x in range(w):
            k = gx[d][(x - corner) % len(gx[0])]
            for y, tone in ((d, top[d]), (h - border + d, low[d])):
                if d < min(x, w - 1 - x) + 1 or y > h // 2:
                    put(im, x, y, INK if tone is None else WOOD[max(0, tone + (k if 0 < d < border - 1 else 0))])
        for y in range(d + 1, h - d - 1):
            k = gy[d][(y - corner) % len(gy[0])]
            put(im, d, y, INK if top[d] is None else WOOD[max(0, top[d] - (d > 1) + k * (d > 1))])
            put(im, w - 1 - d, y, INK if d == 0 else WOOD[max(0, [0, 1, 2, 2, 1, 2, 2][d] + k * (d > 1))])


def bracket(im, x, y, fx, fy, n=11, t=6):
    """Железный уголок с двумя заклёпками."""
    for j in range(n):
        for i in range(n):
            if i >= t and j >= t or i + j > n + t - 3:
                continue
            edge = i in (0, n - 1) or j in (0, n - 1) or (i == t - 1 and j >= t - 1) or (j == t - 1 and i >= t - 1)
            lit = (i == 1 if fx > 0 else i == t - 2) or (j == 1 if fy > 0 else j == t - 2)
            c = INK if edge else (IRON[3] if lit else IRON[2] if (i * 3 + j * 5) % 7 else IRON[1])
            put(im, x + i * fx, y + j * fy, c)
    for i, j in ((2, 2), (n - 4, 2), (2, n - 4)):
        px, py = x + i * fx - (fx < 0), y + j * fy - (fy < 0)
        put(im, px, py, IRON[4]); put(im, px + 1, py, IRON[3])
        put(im, px, py + 1, IRON[1]); put(im, px + 1, py + 1, IRON[0])


def body(im, x, y, w, h, tones=BODY, rng=None):
    box(im, x, y, w, h, tones[1])
    rng = rng or random.Random(3)
    for _ in range(w * h // 46):
        a, b = rng.randrange(w), rng.randrange(h)
        put(im, x + a, y + b, tones[2]); put(im, x + (a + 1) % w, y + b, tones[2])


def panel():
    im, rng = new(64, 64), random.Random(11)
    body(im, 7, 7, 50, 50, rng=rng)
    wood_frame(im, 6, rng, 12)
    for d in range(6, 58):
        for x, y, c in ((d, 6, INK), (6, d, INK), (d, 57, INK), (57, d, INK)):
            put(im, x, y, c)
    for d in range(7, 57):
        put(im, d, 7, BODY[0]); put(im, 7, d, BODY[0]); put(im, d, 56, BODY[2]); put(im, 56, d, BODY[2])
    for x, y in ((0, 0), (63, 0), (0, 63), (63, 63)):
        put(im, x, y, (0, 0, 0, 0))
    bracket(im, 0, 0, 1, 1); bracket(im, 63, 0, -1, 1); bracket(im, 0, 63, 1, -1); bracket(im, 63, 63, -1, -1)
    return im


def small():
    """Тонкая рама без железа: мелкие таблички на экране."""
    im, rng = new(40, 40), random.Random(5)
    body(im, 5, 5, 30, 30, rng=rng)
    wood_frame(im, 4, rng, 8)
    for d in range(4, 36):
        for x, y in ((d, 4), (4, d), (d, 35), (35, d)):
            put(im, x, y, INK)
    for x, y in ((1, 1), (37, 1), (1, 37), (37, 37)):
        put(im, x, y, BRASS[3]); put(im, x + 1, y, BRASS[2]); put(im, x, y + 1, BRASS[2]); put(im, x + 1, y + 1, BRASS[0])
    for x, y in ((0, 0), (39, 0), (0, 39), (39, 39)):
        put(im, x, y, (0, 0, 0, 0))
    return im


def title():
    """Латунная табличка заголовка."""
    im = new(40, 22)
    box(im, 0, 1, 40, 20, INK); box(im, 1, 0, 38, 22, INK)
    box(im, 1, 1, 38, 20, BRASS[1]); box(im, 1, 1, 38, 1, BRASS[3]); box(im, 1, 20, 38, 1, BRASS[0])
    box(im, 3, 3, 34, 16, INK); box(im, 4, 4, 32, 14, (58, 34, 34)); box(im, 4, 4, 32, 1, (42, 24, 26))
    for x in (1, 37):
        for y in (1, 19):
            put(im, x, y, BRASS[3]); put(im, x + 1, y + 1, BRASS[0])
    return im


def plank(tones, light, down=False, grain=True, rim=None):
    im, rng = new(32, 20), random.Random(8)
    box(im, 1, 0, 30, 20, INK); box(im, 0, 1, 32, 18, INK)
    g = streaks(rng, 22, 16)
    for y in range(1, 19):
        for x in range(1, 31):
            k = g[y - 2][(x - 5) % 22] if grain and 3 < y < 17 else 0
            put(im, x, y, tones[1] if k == 0 else tuple((a + b * 2) // 3 for a, b in zip(tones[0], tones[1])))
    if down:
        box(im, 1, 1, 30, 2, tones[0]); box(im, 1, 18, 30, 1, tones[1])
    else:
        box(im, 1, 1, 30, 1, light); box(im, 1, 17, 30, 2, tones[0])
    if rim:
        for x in range(1, 31):
            put(im, x, 1, rim); put(im, x, 18, rim)
        for y in range(1, 19):
            put(im, 1, y, rim); put(im, 30, y, rim)
    for x, y in ((1, 1), (30, 1), (1, 18), (30, 18)):
        put(im, x, y, INK)
    return im


def tab(on):
    im, rng = new(32, 24), random.Random(4)
    box(im, 1, 0, 30, 24, INK); box(im, 0, 1, 32, 23, INK)
    if on:
        box(im, 1, 1, 30, 23, WOOD[3]); box(im, 1, 1, 30, 1, WOOD[4])
        box(im, 3, 3, 26, 21, INK); body(im, 4, 4, 24, 20)
        box(im, 4, 4, 24, 1, BRASS[2])
    else:
        g = streaks(rng, 22, 24)
        for y in range(1, 24):
            for x in range(1, 31):
                put(im, x, y, WOOD[1 + (0 if y < 20 else -1)] if g[y][(x - 5) % 22] == 0 else WOOD[0])
        box(im, 1, 1, 30, 1, WOOD[2])
    return im


def slot(hover):
    im = new(16, 16)
    box(im, 0, 0, 16, 16, INK)
    box(im, 1, 1, 14, 14, BRASS[2] if hover else (62, 55, 62))
    box(im, 1, 1, 14, 1, BRASS[3] if hover else (40, 36, 43)); box(im, 1, 1, 1, 14, BRASS[3] if hover else (40, 36, 43))
    box(im, 2, 2, 12, 12, (12, 10, 15)); box(im, 3, 3, 11, 11, (36, 31, 40) if hover else WELL[1])
    for x, y in ((0, 0), (15, 0), (0, 15), (15, 15)):
        put(im, x, y, (0, 0, 0, 0))
    return im


def well(edge=WELL[2], fill=WELL[1]):
    """Утопленное поле внутри окна."""
    im = new(16, 16)
    box(im, 0, 0, 16, 16, edge); box(im, 0, 0, 16, 1, WELL[0]); box(im, 0, 0, 1, 16, WELL[0])
    box(im, 1, 1, 14, 14, WELL[0]); box(im, 2, 2, 13, 13, fill)
    return im


def card(chosen, hover=False):
    im = new(16, 16)
    rim = BRASS[2] if chosen else WOOD[3] if hover else (66, 58, 66)
    box(im, 0, 1, 16, 14, INK); box(im, 1, 0, 14, 16, INK); box(im, 1, 1, 14, 14, rim)
    box(im, 2, 2, 12, 12, (56, 43, 36) if chosen else (46, 42, 54) if hover else (40, 37, 48))
    box(im, 2, 2, 12, 1, (74, 57, 43) if chosen else (51, 47, 60))
    return im


def paper():
    im, rng = new(48, 48), random.Random(21)
    for y in range(48):
        for x in range(48):
            e = min(x, y, 47 - x, 47 - y)
            put(im, x, y, INK if e == 0 else PAPER[0] if e == 1 else PAPER[1] if e == 2 else PAPER[2] if e == 3 else PAPER[3])
    for _ in range(26):
        x, y = rng.randrange(8, 38), rng.randrange(8, 39)
        box(im, x, y, rng.randrange(1, 4), 1, (231, 208, 161) if rng.random() < 0.5 else (220, 195, 146))    # чуть заметно: поверх лежит текст
    for x, y in ((0, 0), (1, 0), (0, 1), (47, 0), (46, 0), (47, 1), (0, 47), (1, 47), (0, 46), (47, 47), (46, 47), (47, 46)):
        put(im, x, y, (0, 0, 0, 0))
    for x, y in ((1, 1), (46, 1), (1, 46), (46, 46)):
        put(im, x, y, INK)
    return im


def tooltip():
    im = new(16, 16)
    box(im, 0, 1, 16, 14, INK); box(im, 1, 0, 14, 16, INK); box(im, 1, 1, 14, 14, BRASS[1]); box(im, 2, 2, 12, 12, INK)
    box(im, 3, 3, 10, 10, (25, 22, 30))
    for x, y in ((1, 1), (14, 1), (1, 14), (14, 14)):
        put(im, x, y, BRASS[3])
    return im


def bar_frame():
    im = new(16, 10)
    box(im, 1, 0, 14, 10, INK); box(im, 0, 1, 16, 8, INK); box(im, 1, 1, 14, 8, WOOD[2]); box(im, 1, 1, 14, 1, WOOD[3])
    box(im, 2, 2, 12, 6, INK); box(im, 2, 2, 12, 6, (38, 30, 37)); box(im, 2, 2, 12, 1, (24, 18, 24))
    return im


def bar_fill():
    """Серая заготовка: цвет полоски задаёт игра."""
    im = new(4, 6)
    for y, v in enumerate((255, 214, 196, 182, 160, 128)):
        box(im, 0, y, 4, 1, (v, v, v))
    return im


def key():
    im = new(9, 10)
    box(im, 1, 0, 7, 10, INK); box(im, 0, 1, 9, 8, INK)
    box(im, 1, 1, 7, 8, (150, 134, 112)); box(im, 1, 1, 7, 6, (222, 209, 182)); box(im, 1, 1, 7, 1, (246, 238, 216))
    return im


def face():
    """Рамка портрета."""
    im, rng = new(48, 48), random.Random(2)
    wood_frame(im, 5, rng, 10)
    for d in range(5, 43):
        for x, y in ((d, 5), (5, d), (d, 42), (42, d)):
            put(im, x, y, BRASS[2] if y == 5 or x == 5 else BRASS[1])
    for d in range(4, 44):
        for x, y in ((d, 4), (4, d), (d, 43), (43, d)):
            put(im, x, y, INK)
    for x, y in ((0, 0), (47, 0), (0, 47), (47, 47)):
        put(im, x, y, (0, 0, 0, 0))
    bracket(im, 0, 0, 1, 1, 10, 5); bracket(im, 47, 0, -1, 1, 10, 5)
    return im


def close():
    im = new(18, 18)
    box(im, 1, 0, 16, 18, INK); box(im, 0, 1, 18, 16, INK)
    box(im, 1, 1, 16, 16, (134, 48, 44)); box(im, 1, 1, 16, 1, (186, 82, 66)); box(im, 1, 15, 16, 2, (88, 30, 34))
    for i in range(8):
        for x in (5 + i, 12 - i):
            put(im, x, 5 + i, (70, 22, 28)); put(im, x + 1, 5 + i, (70, 22, 28))
    for i in range(8):
        for x in (5 + i, 12 - i):
            put(im, x, 4 + i, (250, 226, 196))
    return im


# ---------- значки меню 16×16: тёмный край дорисовывается сам ----------

def edge(im):
    out = im.copy()
    for y in range(16):
        for x in range(16):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + a < 16 and 0 <= y + b < 16 and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                put(out, x, y, INK)
    return out


def rows(art, pal):
    im = new(16, 16)
    for y, line in enumerate(art):
        for x, ch in enumerate(line):
            if ch in pal:
                put(im, x, y, pal[ch])
    return edge(im)


STEEL = {"w": (226, 232, 232), "s": (164, 174, 184), "d": (104, 112, 128), "k": INK, "g": BRASS[2], "G": BRASS[3], "r": (186, 62, 54), "R": (226, 104, 82)}
LEATHER = {"l": (190, 122, 74), "b": (147, 86, 54), "d": (103, 58, 42), "k": INK, "g": BRASS[2], "G": BRASS[3]}

ICONS = {
    "hero": (["", "......RRRr......", ".....RRrrrr.....", "....wwssssdd....", "...wwsssssddd...", "...wssssssddd...", "...gGGGGGGggg...",
              "...skkksskkkd...", "...skkksskkkd...", "...wsssssssdd...", "...wsskssksdd...", "...wsskssksdd...", "....sskssksd....", ".....sssssd....."], STEEL),
    "bag": (["", "......dddd......", ".....d....d.....", "....llllllbb....", "...llllllbbbd...", "...lllllbbbbd...", "...bbbbbbbbbd...", "...kkkkGgkkkk...",
             "...lbbbGgbbbd...", ".b.llbbkkbbbd.d.", ".b.kkkkkkkkkk.d.", ".b.llbbbbbbbd.d.", ".b.lbbbbbbbdd.d.", "...bbbbbbbddd..."], LEATHER),
    "book": (["", "...rrrrrrrrr....", "..rRRRRRRRRrr...", "..rRrrrrrrrrr...", "..rRrrwwwwrrr...", "..rRrwwwwwwrr...", "..rRrwkwwkwrr...", "..rRrwwwwwwrr...",
              "..rRrrwkkwrrr...", "..rRrrwwwwrrr...", "..rRrrrrrrrrr...", "..rrrrrrrrrrr...", "..rwwwwwwwwww...", "...rrrrrrrrrr..."], STEEL),
    "chat": (["", "", "...wwwwwwwwww...", "..wwwwwwwwwwws..", "..wwwwwwwwwwws..", "..wwkkwkkwkkws..", "..wwkkwkkwkkws..", "..wwwwwwwwwwws..", "..wwwwwwwwwsss..",
              "...ssswwsssss...", ".....wws........", ".....ws.........", ".....s.........."], STEEL),
    "trade": (["", "", ".........G......", ".........GG.....", "..GGGGGGGGGG....", "..gggggggggGG...", "..ggggggggggg...", ".........gg.....", "......s..g......", ".....ss.........",
               "....swwwwwwwww..", "...sssssssssss..", "....dssssssssd..", ".....ds.........", "......d........."], STEEL),
    "dash": (["", "........bbbb....", ".......lllbb....", "..ww...lllbb....", ".......lllbb....", ".......lllbb....", ".www...lllbbd...", ".......llllbbd..", "......lllllbbbb.",
              "..ww..llllllbbb.", "......gggggggdd.", "......dddddddd..", "......ddd..dd..."], {**LEATHER, "w": (214, 236, 240)}),
    "acts": (["", "...G............", "...bRRRR........", "...bRRRRRrrr....", "...bRRRRRrrrrr..", "...bRRGGRrrrr...", "...bRRGGRrrr....", "...bRRRRRrrrr...", "...bRRRRRrrrrr..",
              "...b....rrrr....", "...b............", "...b............", "...d............", "...d............"], {**STEEL, **{"b": (147, 86, 54), "d": (103, 58, 42)}}),
    "parry": (["", "..............G.", "...ssssssss..GG.", "..swrrrrRRds....", "..swrrrrRRdsGGG.", "..swrrrrRRds....", "..swGGGGGGds.GG.", "..swGGGGGGds..G.", "..swrrrrRRds....",
               "..swrrrrRRds....", "...swrrrRds.....", "....swrRds......", ".....swds.......", "......ss........"], STEEL),
}


def star():
    im = new(16, 16)
    for cx, cy, r in ((7, 8, 6), (13, 3, 2)):
        for y in range(16):
            for x in range(16):
                a, b = abs(x - cx), abs(y - cy)
                if a * b <= r // 2 and a + b <= r:
                    put(im, x, y, (255, 246, 206) if a + b < r // 3 else BRASS[3] if x <= cx or y < cy else BRASS[2])
    return edge(im)


def chart():
    im = new(16, 16)
    for x in range(1, 15):
        up = 1 if 5 <= x <= 9 else 0
        for y in range(3 - up, 14 - up):
            put(im, x, y, PAPER[2] if x in (5, 10) else PAPER[3 + (x < 5)])
    for x, y in ((3, 11), (4, 9), (6, 8), (7, 6), (8, 5)):
        put(im, x, y, (112, 74, 50))
    for x, y in ((10, 4), (12, 4), (11, 5), (10, 6), (12, 6)):
        put(im, x, y, (190, 52, 46))
    box(im, 10, 10, 3, 2, (88, 132, 150))
    return edge(im)


def gear():
    im = new(16, 16)
    for y in range(16):
        for x in range(16):
            a, b = x - 7.5, y - 7.5
            r = (a * a + b * b) ** 0.5
            tooth = min(abs(a), abs(b)) < 1.6 or abs(abs(a) - abs(b)) < 1.2
            if 2.2 < r < (7.4 if tooth else 4.9):
                put(im, x, y, IRON[4] if a + b < -4 else IRON[3] if a + b < 3 else IRON[2])
    return edge(im)


ORDER = ["bag", "hero", "skills", "book", "map", "trade", "chat", "menu", "dash", "parry", "acts"]


def icons():
    made = {k: rows(*v) for k, v in ICONS.items()}
    made.update(skills=star(), map=chart(), menu=gear())
    sheet = new(16 * len(ORDER), 16)
    for i, k in enumerate(ORDER):
        sheet.paste(made[k], (i * 16, 0))
    return sheet


def mark(on):
    """Галочка настроек 11×11."""
    im = new(11, 11)
    box(im, 0, 0, 11, 11, INK); box(im, 1, 1, 9, 9, BRASS[2] if on else IRON[1]); box(im, 2, 2, 7, 7, (24, 21, 29))
    if on:
        for x, y in ((3, 5), (4, 6), (5, 5), (6, 4), (7, 3), (3, 6), (4, 7), (5, 6), (6, 5), (7, 4)):
            put(im, x, y, BRASS[3])
    return im


def knob():
    """Ручка ползунка 9×13."""
    im = new(9, 13)
    box(im, 1, 0, 7, 13, INK); box(im, 0, 1, 9, 11, INK)
    box(im, 1, 1, 7, 11, BRASS[2]); box(im, 1, 1, 7, 1, BRASS[3]); box(im, 1, 1, 1, 10, BRASS[3]); box(im, 1, 11, 7, 1, BRASS[1])
    box(im, 4, 4, 1, 5, BRASS[1])
    return im


def arrow():
    im = new(9, 6)
    for i in range(4):
        box(im, 1 + i, 1 + i, 7 - i * 2, 1, BRASS[3])
    return im


def main():
    ember = [(150, 86, 36), (190, 118, 48)]
    made = {
        "panel": panel(), "small": small(), "title": title(), "paper": paper(), "tooltip": tooltip(), "face": face(), "close": close(), "key": key(),
        "button": plank(WOOD[1:3], WOOD[3]), "button_hover": plank(WOOD[2:4], WOOD[4], rim=BRASS[2]), "button_pressed": plank(WOOD[0:2], WOOD[1], down=True, rim=BRASS[1]),
        "button_off": plank([(44, 40, 47), (54, 49, 57)], (66, 60, 69)),
        "main": plank(ember, (232, 170, 84)), "main_hover": plank([(180, 108, 44), (218, 146, 62)], (255, 214, 130), rim=BRASS[3]),
        "tab": tab(False), "tab_on": tab(True), "slot": slot(False), "slot_hover": slot(True), "well": well(), "chat": well(WOOD[2], (24, 21, 29)),
        "card": card(False), "card_hover": card(False, True), "card_on": card(True), "bar_frame": bar_frame(), "bar_fill": bar_fill(), "icons": icons(),
        "check": mark(False), "check_on": mark(True), "knob": knob(), "arrow": arrow(),
    }
    for name, im in made.items():
        im.save(OUT_DIR / (name + ".png"))
    return made


if __name__ == "__main__":
    main()

"""Дома Пепельного Брода, нарисованы пикселями прямо спереди: python art/buildings/homes.py. Кадры и тени в assets/custom/props.
Одно пятно — один материал, свет слева сверху, основание на 4 точки выше нижнего края."""
from PIL import Image, ImageDraw

from loom import C, OUT, shade


def hx(*a): return [tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for v in a]


# крыша: свет кромки, два тона плитки, шов
ROOFS = {"red": hx("c07a5e", "a05b45", "8c4c3e", "5c332f"), "slate": hx("717c82", "5d6068", "49545c", "34343e"), "straw": hx("cbb377", "ab9156", "95794a", "6a5236"), "moss": hx("7c8a6c", "5f6e54", "515f4a", "364036")}
WALLS = {"clay": hx("cdbd99", "b8a684", "948467"), "stone": hx("8d8b90", "75737a", "57555f"), "wood": hx("8d6b48", "745539", "573f2c")}
WOOD, GLASS, STONE = hx("a17b50", "79573b", "5a4230", "3c2f26"), hx("ffe9a0", "f0bd58", "b87c3a"), hx("a7a396", "82818a", "62616b", "494752")
DARK, INK = hx("222b2b", "2b2a24")


class Pic:
    def __init__(s, w, h):
        s.im = Image.new("RGBA", (w, h)); s.d = ImageDraw.Draw(s.im); s.w, s.h = w, h

    def box(s, x, y, w, h, c): s.d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)

    def beam(s, x, y, w, h):
        s.box(x, y, w, h, WOOD[1])
        if w > h: s.box(x, y, w, 1, WOOD[0]); s.box(x, y + h - 1, w, 1, WOOD[2])
        else: s.box(x, y, 1, h, WOOD[0]); s.box(x + w - 1, y, 1, h, WOOD[2])

    def roof(s, x, y, w, h, pal, lean=9):
        c = ROOFS[pal]; s.d.polygon([(x + lean, y), (x + w - 1 - lean, y), (x + w - 1, y + h - 1), (x, y + h - 1)], fill=c[3])
        if pal == "straw":                                                  # солома: ровные ряды, снизу бахрома
            for r in range(h // 7):
                yy = y + r * 7; k = round(lean * (1 - (yy - y) / h)); s.box(x + k, yy, w - 2 * k, 6, c[1]); s.box(x + k, yy, w - 2 * k, 1, c[0])
                for q in range(x + k + 3 + r % 2 * 4, x + w - k - 3, 8): s.box(q, yy + 3, 2, 3, c[2])
        rows = 0 if pal == "straw" else h // 7
        for r in range(rows):
            yy = y + r * 7; a = x + round(lean * (1 - yy / 1e9 - (yy - y) / h)); b = x + w - 1 - (a - x); i = r * 5; q = a - (r % 2) * 6
            while q < b - 1:
                e = q + 11 + (i * 7 % 3); e = b if e > b - 6 else e; l = max(q, a)
                s.box(l, yy, e - l, 6, c[1 + (i * 5 + r) % 2]); s.box(l, yy, e - l, 1, c[0]); q = e + 1; i += 1
        s.box(x + lean - 1, y - 2, w - 2 * lean + 2, 3, c[1]); s.box(x + lean - 1, y - 2, w - 2 * lean + 2, 1, c[0])
        s.box(x, y + h - 1, w, 2, c[3])

    def wall(s, x, y, w, h, kind):
        c = WALLS[kind]; s.box(x, y, w, h, c[1])
        if kind == "stone":
            for r, yy in enumerate(range(y, y + h, 6)):
                s.box(x, min(yy + 5, y + h - 1), w, 1, c[2])
                for q in range(x + 5 + r % 2 * 6, x + w - 2, 12): s.box(q, yy, 1, min(5, y + h - yy), c[2]); s.box(q + 1, yy, min(5, x + w - q - 1), 1, c[0])
        elif kind == "wood":
            for q in range(x + 7, x + w, 8): s.box(q, y, 1, h, c[2]); s.box(q + 1, y, 1, h, c[0])
        else:
            s.box(x, y + h - 9, w, 1, c[2])
        s.box(x, y, w, 4, c[2])                                             # тень под крышей
        if kind != "stone":                                                 # каменный цоколь и сруб
            s.box(x, y + h - 7, w, 7, STONE[2]); s.box(x, y + h - 7, w, 1, STONE[1])
            for q in range(x + 9, x + w, 13): s.box(q, y + h - 6, 1, 6, STONE[3])
            for q in (x, x + w - 4): s.beam(q, y, 4, h - 7)

    def door(s, x, y, w=13, h=19):
        s.box(x - 2, y - h - 2, w + 4, h + 2, WOOD[3]); s.box(x - 2, y - h - 2, w + 4, 2, WOOD[0]); s.box(x, y - h, w, h, WOOD[1])
        for q in range(x + 4, x + w, 4): s.box(q, y - h, 1, h, WOOD[2])
        s.box(x + w - 3, y - h // 2, 1, 2, GLASS[1]); s.box(x - 3, y, w + 6, 3, STONE[1]); s.box(x - 3, y, w + 6, 1, STONE[0])

    def window(s, x, y, w=13, h=11):
        s.box(x - 2, y - 2, w + 4, h + 4, WOOD[2]); s.box(x - 2, y - 2, w + 4, 1, WOOD[0]); s.box(x, y, w, h, GLASS[1]); s.box(x, y, w, 3, GLASS[0])
        s.box(x + w // 2, y, 1, h, WOOD[2]); s.box(x, y + h // 2, w, 1, WOOD[2]); s.beam(x - 3, y + h + 1, w + 6, 2)

    def pipe(s, x, y, w, h):
        s.box(x, y, w, h, STONE[2]); s.box(x, y, 3, h, STONE[1]); s.box(x + w - 2, y, 2, h, STONE[3])
        for q in range(y + 8, y + h, 6): s.box(x, q, w, 1, STONE[3])
        s.box(x - 1, y, w + 2, 3, STONE[1]); s.box(x - 1, y, w + 2, 1, STONE[0])

    def sign(s, x, y, what):                                                # доска на кронштейне
        s.beam(x, y, 15, 2); s.box(x + 3, y + 2, 1, 2, INK); s.box(x + 11, y + 2, 1, 2, INK); s.box(x + 1, y + 4, 13, 11, WOOD[3]); s.box(x + 2, y + 5, 11, 9, WALLS["clay"][0])
        a = {"bread": ["..ooooo..", ".oOoOoOo.", "ooooooooo", "ooooooooo", ".ooooooo."], "saw": ["dd.......", "ddsssssss", "ddsssssss", "dd.s.s.s."], "shield": [".rrrrrrr.", ".rrryrrr.", ".rryyyrr.", ".rrryrrr.", "..rrrrr..", "...rrr..."],
             "drop": ["....b....", "...bbb...", "..bbbbb..", "..bBbbb..", "...bbb..."], "shoe": ["..ss.ss..", ".ss...ss.", ".ss...ss.", ".ss...ss.", "..sssss.."]}[what]
        c = dict(zip("oOdsrybB", hx("b87c3a", "e0ac5c", "5a4230", "62707c", "a8413c", "e0ac4c", "5c7c90", "9fc0cc")))
        for j, row in enumerate(a):
            for i, k in enumerate(row):
                if k != ".": s.im.putpixel((x + 3 + i, y + 7 + j), c[k])


def home(w, tall, roof, pal, wall, door, windows, sign=None, pipe=None):
    """w — ширина стены, tall — её высота, roof — высота крыши; door и окна — отступ от левого угла."""
    top = 14; p = Pic(w + 16, top + roof + tall + 4); y = top + roof; foot = y + tall
    if pipe is not None: p.pipe(8 + pipe, 0, 12, top + 12)
    p.wall(8, y, w, tall, wall)
    for q in windows: p.window(8 + q, y + (9 if tall < 40 else 10))
    for q in (door if isinstance(door, list) else [door]): p.door(8 + q, foot - 1)
    p.roof(1, top, w + 14, roof, pal)
    if sign: p.sign(8 + sign[1], y + 3, sign[0])
    return p


def bakery():
    p = home(84, 36, 35, "straw", "clay", 10, [32], None, 58); y = 49         # окно-прилавок с хлебом
    p.box(62, y + 9, 26, 14, DARK); p.box(60, y + 7, 30, 2, WOOD[0]); p.beam(59, y + 23, 32, 3)
    for i in range(3): p.box(64 + i * 8, y + 19, 7, 4, hx("b87c3a")[0]); p.box(65 + i * 8, y + 18, 5, 2, hx("e0ac5c")[0])
    p.sign(40, y - 12, "bread")
    return p


def carpenter():
    p = Pic(124, 80); q = home(66, 34, 28, "moss", "wood", 8, [47], ("saw", 26)); p.im.paste(q.im, (0, 0), q.im)
    p.box(84, 40, 34, 34, DARK)                                             # навес с досками
    for i in range(4): p.beam(86, 68 - i * 5, 30, 4)
    for i in range(3): p.beam(90 + i * 8, 40, 4, 14)
    for x in (82, 116): p.beam(x, 38, 4, 38)
    p.roof(78, 28, 45, 14, "moss", 4)
    return p


def barracks():
    p = home(124, 40, 35, "slate", "stone", [22, 90], [48, 68], None, 8); p.sign(62, 40, "shield"); return p


def stable():
    p = Pic(132, 82); y = 40; p.box(8, y, 116, 38, DARK)
    for i in range(3):
        x = 12 + i * 38; p.box(x, y + 26, 34, 12, WALLS["wood"][1]); p.beam(x, y + 24, 34, 3); p.beam(x, y + 31, 34, 2)
        p.box(x + 5, y + 20, 24, 4, ROOFS["straw"][1]); p.box(x + 5, y + 20, 24, 1, ROOFS["straw"][0])
    for i in range(4): p.beam(8 + i * 38, y, 4, 38)
    p.beam(8, y, 118, 3); p.roof(1, 6, 130, 35, "straw"); p.sign(59, y + 1, "shoe"); return p


def dummy():
    p = Pic(22, 34); p.beam(9, 18, 4, 13); p.beam(2, 12, 18, 3); c = ROOFS["straw"]
    p.box(6, 9, 10, 13, c[1]); p.box(6, 9, 10, 1, c[0]); p.box(6, 15, 10, 2, WOOD[2]); p.box(14, 10, 2, 12, c[2]); p.box(7, 1, 8, 8, c[1]); p.box(7, 1, 8, 1, c[0]); p.box(13, 2, 2, 7, c[2]); p.box(7, 8, 8, 1, WOOD[2])
    return p


ALL = {"dummy": dummy, "home_red": lambda: home(74, 36, 35, "red", "clay", 10, [38], None, 52), "home_straw": lambda: home(66, 32, 35, "straw", "wood", 42, [14], None, 10),
       "home_slate": lambda: home(80, 38, 35, "slate", "stone", 34, [10, 57], None, 60), "home_moss": lambda: home(70, 34, 35, "moss", "clay", 46, [14], None, 14),
       "home_wash": lambda: home(74, 34, 28, "slate", "clay", 10, [48], ("drop", 26), 50), "bakery": bakery, "carpenter": carpenter, "barracks": barracks, "town_stable": stable}

if __name__ == "__main__":
    import json
    for name, make in ALL.items():
        im = make().im; im.save(OUT / f"{name}.png", optimize=True); shade(im).save(OUT / f"{name}_shadow.png", optimize=True); print(name, im.size)

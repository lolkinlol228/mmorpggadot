"""Дома Пепельного Брода пикселями, в том же повороте, что кузница и трактир (blocks.py): фасад прямо, глубина уходит вправо и вверх.
python art/buildings/homes.py — кадры и тени в assets/custom/props.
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


RIGHT, UP = 0.28, 0.55                                                     # шаг глубины на экране, как A и B в blocks.py
MX = 6


def dim(c, k): return tuple(round(v * k) for v in c[:3]) + (255,)


def tile(pal, along, course, j, tall=7):
    """Цвет черепицы: along — вдоль ряда, course — номер ряда, j — строка ряда снизу."""
    c = ROOFS[pal]
    if pal == "straw": return c[0] if j == 0 and int(along) % 5 else c[2] if (int(along) + course * 4) % 9 == 0 and j < 5 else c[1]
    q = (along + (course % 2) * 6 + course * 3 % 4) % 12
    if j == tall - 1 or q < 1: return c[3]
    n = int((along + (course % 2) * 6 + course * 3 % 4) // 12)
    return c[0] if j == 0 else c[2] if (n * 5 + course * 3) % 4 == 0 else c[1]


def side(p, x, foot, tall, deep, kind, low=None, peak=0):
    """Боковая стена в тени; peak — высота щипца, если конёк идёт вдоль фасада."""
    for px in range(round(RIGHT * deep) + 1):
        d = px / RIGHT; top = tall + peak * (1 - abs(2 * d / deep - 1)); y0 = foot - UP * d
        for z in range(round(top)):
            m = WALLS[low if low and z < 30 else kind]; stone = z < 7 or (low or kind) == "stone" and (not low or z < 30)
            c = dim(STONE[2] if z < 7 else m[2], 0.72)
            if stone and z % 6 == 5: c = dim(STONE[3], 0.8)
            if not (low or kind) == "stone" or low and z >= 30:
                if z >= 7 and (px < 2 or px > round(RIGHT * deep) - 2 or abs(z - tall) < 2 or low and 29 < z < 34): c = WOOD[2] if px < 2 else WOOD[3]
            if 0 <= x + px < p.w and 0 <= round(y0) - z < p.h: p.im.putpixel((x + px, round(y0) - z), c)


def slope(p, x, foot, w, tall, deep, rise, pal, over=4, eave=5):
    """Передний скат: конёк вдоль фасада."""
    half = deep / 2; k = UP + rise / half; base = foot - tall
    for y in range(int(base - k * half), int(base + k * eave) + 1):
        r = (base - y) / k
        if not -eave <= r <= half: continue
        row = int(base + k * eave) - y
        for X in range(-over, w + over):
            sx = x + X + round(RIGHT * r)
            c = tile(pal, X + over, row // 7, row % 7)
            if row == 0: c = ROOFS[pal][3]
            if X >= w + over - 2: c = ROOFS[pal][3] if X == w + over - 1 else ROOFS[pal][2]
            if 0 <= sx < p.w and 0 <= y < p.h: p.im.putpixel((sx, y), c)
    top = round(base - k * half); a = x - over + round(RIGHT * half)          # конёк
    p.box(a, top - 1, w + over * 2, 3, ROOFS[pal][1]); p.box(a, top - 1, w + over * 2, 1, ROOFS[pal][0]); p.box(a, top + 1, w + over * 2, 1, ROOFS[pal][3])
    for i in range(round(RIGHT * (half + eave)) + 1):                        # край заднего ската
        r = i / RIGHT; y = top + round((rise / half - UP) * r)
        p.box(a + w + over * 2 - 2 + i, y, 1, 5, ROOFS[pal][3] if i else ROOFS[pal][2])


def chimney(p, x, y, h, w=10):
    """Труба: лицо, тёмный бок, светлый верх. y — низ."""
    p.box(x, y - h, w, h, STONE[1]); p.box(x, y - h, 1, h, STONE[0]); p.box(x + w, y - h - 2, 4, h, STONE[3])
    for q in range(y - h + 9, y, 6): p.box(x, q, w, 1, STONE[2])
    p.box(x - 1, y - h, w + 2, 4, STONE[1]); p.box(x - 1, y - h, w + 2, 1, STONE[0]); p.box(x - 1, y - h + 3, w + 2, 1, STONE[3])
    p.box(x + 1, y - h - 3, w + 2, 3, STONE[0]); p.box(x + 3, y - h - 2, w - 2, 1, DARK); p.box(x + w + 1, y - h - 1, 3, 4, STONE[2])


SPOTS = {}                                                                  # дверь и труба от места дома: их знают town_plan.py и buildings.gd


def house(name, w, tall, pal, wall, door, windows, pipe=None, sign=None, low=None, upper=(), deep=44, rise=20):
    """Конёк вдоль фасада. low — материал первого этажа, если этажей два."""
    head = round((UP + rise / (deep / 2)) * deep / 2) + 4
    p = Pic(MX + w + round(RIGHT * deep) + 12, head + tall + 22); foot = p.h - 4; y = foot - tall
    side(p, MX + w, foot, tall, deep, wall, low, rise)
    p.wall(MX, y, w, tall, wall)
    if low:
        p.wall(MX, foot - 30, w, 30, low); p.beam(MX - 2, foot - 33, w + 3, 5); p.box(MX, foot - 28, w, 3, WALLS[low][2])
        for q in (MX, MX + w // 2 - 2, MX + w - 4): p.beam(q, y + 3, 4, tall - 36)
        for a, b in ((MX + 4, 1), (MX + w - 6, -1)):
            for i in range(12): p.box(a + i * b, foot - 34 - i, 2, 2, WOOD[1])
        for q in upper: p.window(MX + q, y + 12, 11, 9)
    for q in windows: p.window(MX + q, foot - tall + 13 if not low else foot - 20, 12 if not low else 11, 10 if not low else 9)
    for q in door: p.door(MX + q, foot - 1)
    slope(p, MX, foot, w, tall, deep, rise, pal)
    c = p.w / 2; SPOTS[name] = {"door": round(MX + door[0] + 6 - c) if door else 0, "w": w}
    if pipe is not None:
        r = deep * 0.30; py = round(foot - tall - (UP + rise / (deep / 2)) * r); chimney(p, MX + pipe, py, 30); SPOTS[name]["smoke"] = [round(MX + pipe + 6 - c), py - 32 - foot]
    if sign: p.sign(MX + sign[1], foot - tall + 9, sign[0])
    return p


def gable(name, w, tall, pal, wall, door, windows, sign=None, deep=46):
    """Дом торцом к улице: щипец с балками, конёк уходит в глубину."""
    dx, dy = round(RIGHT * deep), round(UP * deep); peak = round(w * 0.52); ov = 5
    p = Pic(MX + w + dx + 12, peak + dy + tall + 12); foot = p.h - 4; y = foot - tall; cx = MX + w / 2; c = ROOFS[pal]; m = WALLS[wall]
    side(p, MX + w, foot, tall, deep, wall)
    drop = (peak + 2) / (w / 2 + 0.5)
    edge = lambda x: y - peak - 2 + abs(x - cx) * drop                       # верх ската над фасадом
    for d10 in range(deep * 4, -1, -1):                                     # скаты из глубины к улице
        d = d10 / 4
        for x in range(int(cx - w / 2 - ov), int(cx + w / 2 + ov) + 1):
            left = x <= cx; run = abs(x - cx); row = int((w / 2 + ov - run) // 5); j = int((w / 2 + ov - run) % 5)
            t = tile(pal, d * 0.62, row, j, 5); t = t if left else dim(t, 0.74)
            sx, sy = x + round(RIGHT * d), round(edge(x) - UP * d)
            for yy in (sy, sy + 1):
                if 0 <= sx < p.w and 0 <= yy < p.h: p.im.putpixel((sx, yy), t)
    for i in range(deep * 2):                                               # светлый конёк
        d = i / 2; p.box(round(cx + RIGHT * d) - 1, round(y - peak - 3 - UP * d), 3, 2, c[0])
    for x in range(MX, MX + w):                                             # щипец
        e = round(edge(x)) + 3; p.box(x, e, 1, max(1, y - e + 1), m[1]); p.box(x, e, 1, 3, m[2])
    p.wall(MX, y, w, tall, wall); p.beam(MX, y - 1, w, 4); p.beam(round(cx) - 2, y - peak + 8, 4, peak - 8)
    if w > 46: p.window(round(cx) - 5, y - 14, 10, 7)
    for x in range(int(cx - w / 2 - ov), int(cx + w / 2 + ov) + 1):         # ветровая доска
        e = round(edge(x)); p.box(x, e, 1, 4, WOOD[1]); p.box(x, e, 1, 1, WOOD[0]); p.box(x, e + 4, 1, 1, WOOD[3])
    for q in windows: p.window(MX + q, y + 10, 12, 10)
    p.door(MX + door, foot - 1)
    if sign: p.sign(MX + sign[1], y + 3, sign[0])
    SPOTS[name] = {"door": round(MX + door + 6 - p.w / 2), "w": w}
    return p


def bakery():
    p = house("bakery", 84, 36, "straw", "clay", [8], [28], 60); y = p.h - 40                       # окно-прилавок с хлебом
    p.box(MX + 50, y + 12, 28, 13, DARK); p.box(MX + 48, y + 10, 32, 2, WOOD[0]); p.beam(MX + 47, y + 24, 34, 4)
    for i in range(3): p.box(MX + 53 + i * 8, y + 20, 7, 4, hx("b87c3a")[0]); p.box(MX + 54 + i * 8, y + 19, 5, 2, hx("e0ac5c")[0])
    p.sign(MX + 30, y - 10, "bread"); return p


def carpenter():
    p = house("carpenter", 104, 34, "moss", "wood", [8], [46], None, ("saw", 26)); foot = p.h - 4      # правая треть — открытый навес с досками
    p.box(MX + 68, foot - 26, 34, 25, DARK)
    for i in range(4): p.beam(MX + 70, foot - 6 - i * 5, 30, 4)
    for x in (66, 100): p.beam(MX + x, foot - 27, 4, 27)
    return p


def barracks():
    p = house("barracks", 116, 42, "slate", "stone", [16, 88], [42, 62], 14, None, None, (), 52, 22); p.sign(MX + 50, 30, "shield"); return p


def stable():
    p = house("town_stable", 112, 38, "straw", "wood", [], [], None, None, None, (), 46, 18); foot = p.h - 4; y = foot - 30; p.box(MX, y, 112, 30, DARK)
    for i in range(3):
        x = MX + 3 + i * 37; p.box(x, y + 19, 34, 11, WALLS["wood"][1]); p.beam(x, y + 17, 34, 3); p.beam(x, y + 24, 34, 2)
        p.box(x + 5, y + 13, 24, 4, ROOFS["straw"][1]); p.box(x + 5, y + 13, 24, 1, ROOFS["straw"][0])
    for i in range(4): p.beam(MX + min(i * 37, 108), y, 4, 30)
    p.beam(MX, y - 1, 112, 3); p.sign(MX + 48, y + 1, "shoe"); return p


def dummy():
    p = Pic(22, 34); p.beam(9, 18, 4, 13); p.beam(2, 12, 18, 3); c = ROOFS["straw"]
    p.box(6, 9, 10, 13, c[1]); p.box(6, 9, 10, 1, c[0]); p.box(6, 15, 10, 2, WOOD[2]); p.box(14, 10, 2, 12, c[2]); p.box(7, 1, 8, 8, c[1]); p.box(7, 1, 8, 1, c[0]); p.box(13, 2, 2, 7, c[2]); p.box(7, 8, 8, 1, WOOD[2])
    return p


_h = lambda n, *a, **k: (lambda: house(n, *a, **k))
_g = lambda n, *a, **k: (lambda: gable(n, *a, **k))
ALL = {"dummy": dummy, "home_red": _h("home_red", 70, 34, "red", "clay", [8], [38], 48), "home_straw": _h("home_straw", 64, 32, "straw", "wood", [42], [14], 8),
       "home_slate": _h("home_slate", 78, 36, "slate", "stone", [33], [10, 56], 58), "home_moss": _h("home_moss", 66, 33, "moss", "clay", [44], [14], 10),
       "home_wash": _h("home_wash", 70, 33, "slate", "clay", [8], [46], 48, ("drop", 25)), "bakery": bakery, "carpenter": carpenter, "barracks": barracks, "town_stable": stable,
       "gable_red": _g("gable_red", 50, 34, "red", "clay", 6, [30]), "gable_slate": _g("gable_slate", 54, 35, "slate", "stone", 34, [10]), "gable_moss": _g("gable_moss", 46, 32, "moss", "wood", 26, [7]), "gable_straw": _g("gable_straw", 44, 30, "straw", "clay", 6, [25]),
       "tall_red": _h("tall_red", 64, 60, "red", "clay", [8], [28, 46], 46, None, "stone", (9, 42)), "tall_slate": _h("tall_slate", 64, 60, "slate", "clay", [43], [7, 24], 8, None, "clay", (9, 42)), "shed": _h("shed", 32, 24, "moss", "wood", [10], [], None, None, None, (), 26, 11)}

if __name__ == "__main__":
    import json
    for name, make in ALL.items():
        im = make().im; im.save(OUT / f"{name}.png", optimize=True); shade(im).save(OUT / f"{name}_shadow.png", optimize=True); print(name, im.size)
    (OUT / "../town_homes.json").write_text(json.dumps(SPOTS, separators=(",", ":")))

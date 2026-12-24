"""Дома Пепельного Брода пикселями, в том же повороте и той же рисовке, что старые кузница и трактир: фасад прямо, глубина вправо и вверх,
неровная плитка, грубый камень, толстый брус, тёмный край, трава у подошвы. python art/buildings/homes.py — кадры и тени в assets/custom/props.
Одно пятно — один материал, свет слева сверху, основание на 4 точки выше нижнего края."""
import math

from PIL import Image, ImageDraw

from loom import OUT, loom, shade


def hx(*a): return [tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for v in a]


# от света к тени; тона взяты из старых построек, деревьев и земли
ROOFS = {"red": hx("b0705a", "935443", "7c4639", "5a332e", "33231f"), "slate": hx("717c82", "62616b", "414f57", "34343e", "222b2b"),
         "straw": hx("b39d62", "95814c", "7d6a3f", "5c4b31", "33291f"), "moss": hx("73806a", "566650", "445346", "33403a", "222b2b")}
WALLS = {"clay": hx("bfb08f", "a08f73", "85755f", "655747", "453c2a"), "stone": hx("a7a396", "82818a", "62616b", "494752", "34343e"), "wood": hx("8a6644", "6f5038", "5a4230", "453526", "2b2a24")}
WOOD, GLASS, STONE = hx("a17b50", "79573b", "624b36", "453c2a", "2b2a24"), hx("ffdf94", "e8ab54", "a8713a"), WALLS["stone"]
DARK, INK = hx("222b2b", "2b2a24")
GRASS = hx("33513a", "40603f", "4f7046")


def rnd(*a):
    """Ровный случай 0..1 от целых чисел: рисунок не меняется от запуска к запуску."""
    h = 2166136261
    for v in a: h = ((h ^ (int(v) & 0xffff)) * 16777619) & 0xffffffff
    h ^= h >> 15; h = h * 2246822519 & 0xffffffff; h ^= h >> 13
    return (h & 0xffff) / 65536


class Pic:
    def __init__(s, w, h):
        s.im = Image.new("RGBA", (w, h)); s.d = ImageDraw.Draw(s.im); s.w, s.h = w, h

    def box(s, x, y, w, h, c):
        if w > 0 and h > 0: s.d.rectangle((x, y, x + w - 1, y + h - 1), fill=c)

    def beam(s, x, y, w, h):
        s.box(x, y, w, h, WOOD[1])
        if w > h: s.box(x, y, w, 1, WOOD[0]); s.box(x, y + h - 1, w, 1, WOOD[2])
        else: s.box(x, y, 1, h, WOOD[0]); s.box(x + w - 1, y, 1, h, WOOD[2])

    def stone(s, x, y, w, h, tone=1):
        """Валун: скруглён, свет сверху слева, снизу справа тень."""
        c = STONE
        for j in range(h):
            k = (2 if h > 6 else 1) if j in (0, h - 1) else 1 if h > 6 and j in (1, h - 2) else 0
            s.box(x + k, y + j, w - 2 * k, 1, c[max(0, tone - 1)] if j < max(1, h // 4) else c[tone] if j < h * .68 else c[tone + 1]); s.box(x + w - 1 - k, y + j, 1, 1, c[tone + 2])
        s.box(x + 1, y + h - 1, w - 2, 1, c[min(4, tone + 2)])

    def rubble(s, x, y, w, h, seed=0, dark=0):
        """Кладка из дикого камня: ряды неровные, швы тёмные."""
        s.box(x, y, w, h, STONE[3 + (dark > 0)]); yy, r = y, 0
        while yy < y + h:
            hh = min(5 + int(rnd(seed, r) * 3), y + h - yy); hh = hh if y + h - yy - hh > 2 else y + h - yy; q = x - int(rnd(seed, r, 9) * 6)
            while q < x + w:
                ww = 6 + int(rnd(seed, r, q) * 7); a, b = max(q, x), min(q + ww - 1, x + w); t = 1 + int(rnd(q, r, seed + 3) * 1.7) + dark
                if b - a > 1:
                    s.box(a, yy, b - a, hh - 1, STONE[min(3, t)])
                    if hh > 3: s.box(a, yy, max(1, (b - a) * 2 // 3), 1, STONE[max(0, t - 1)]); s.box(a + 1, yy + hh - 2, b - a - 1, 1, STONE[min(4, t + 1)])
                    if rnd(q, r, 5) > .5: s.box(b - 1, yy, 1, 1, STONE[3 + (dark > 0)])
                q += ww
            yy += hh; r += 1

    def wall(s, x, y, w, h, kind):
        c = WALLS[kind]
        if kind == "stone": s.rubble(x, y, w, h, x + w)
        elif kind == "wood":
            s.box(x, y, w, h, c[1]); q, i = x, 0
            while q < x + w:
                ww = 6 + int(rnd(w, i) * 4); s.box(q, y, min(ww, x + w - q), h, c[1 + (rnd(i, w, 2) > .6)]); s.box(q, y, 1, h, c[3])
                if q + 1 < x + w: s.box(q + 1, y, 1, h - int(rnd(i, w, 4) * h * .5), c[0])
                q += ww; i += 1
        else:                                                               # обмазка: крупные пятна, местами отвалилась
            s.box(x, y, w, h, c[1])
            for i in range(w // 9):
                a, b = x + int(rnd(w, i, 1) * (w - 10)), y + 5 + int(rnd(w, i, 2) * max(1, h - 16)); k = 5 + int(rnd(w, i, 3) * 8); t = 0 if rnd(w, i, 7) > .45 else 2
                s.box(a, b, k, 3, c[t]); s.box(a + 1, b - 1, k - 2, 5, c[t])
        s.box(x, y, w, 5, c[3]); s.box(x, y, w, 2, c[4])                    # тень под крышей
        for q in range(x, x + w, 5): s.box(q, y + 5, 3 if rnd(q, h) > .5 else 0, 1, c[3]) if rnd(q, h) > .5 else None
        if kind != "stone":
            s.rubble(x, y + h - 7, w, 7, w + 1)
            for q in (x, x + w - 5): s.post(q, y + 1, h - 5); s.stone(q - 1, y + h - 6, 8, 7)

    def post(s, x, y, h, w=5):
        s.box(x, y, w, h, WOOD[1]); s.box(x, y, 1, h, WOOD[0]); s.box(x + w - 2, y, 1, h, WOOD[2]); s.box(x + w - 1, y, 1, h, WOOD[3])
        for i in range(h // 9): s.box(x + 1 + int(rnd(x, i) * 2), y + 4 + i * 9 + int(rnd(x, i, 1) * 3), 1, 3, WOOD[2])

    def door(s, x, y, w=13, h=20):
        s.box(x - 3, y - h - 3, w + 6, h + 3, WOOD[3]); s.beam(x - 4, y - h - 4, w + 8, 4); s.box(x - 3, y - h, 2, h, WOOD[1]); s.box(x + w + 1, y - h, 2, h, WOOD[2])
        for i, q in enumerate(range(x, x + w, 4)): s.box(q, y - h, min(4, x + w - q), h, WOOD[1 + i % 2]); s.box(q, y - h, 1, h, WOOD[3])
        s.box(x, y - h, w, 2, WOOD[4]); s.box(x, y - h + 5, w, 1, WOOD[3]); s.box(x, y - 6, w, 1, WOOD[3])
        s.box(x + w - 3, y - h // 2, 2, 2, STONE[0]); s.stone(x - 4, y - 1, w + 8, 4, 0)

    def window(s, x, y, w=11, h=10):
        s.box(x - 2, y - 2, w + 4, h + 4, WOOD[3]); s.box(x - 2, y - 2, w + 4, 2, WOOD[1]); s.box(x - 2, y - 2, 1, h + 4, WOOD[1]); s.box(x, y, w, h, GLASS[1]); s.box(x, y, w, 2, GLASS[2])
        s.box(x + 1, y + 3, w // 2 - 1, 2, GLASS[0]); s.box(x + w // 2 + 1, y + h // 2 + 1, w // 2 - 1, 2, GLASS[0])
        s.box(x + w // 2, y, 1, h, WOOD[3]); s.box(x, y + h // 2, w, 1, WOOD[3]); s.beam(x - 3, y + h + 1, w + 6, 3)

    def finish(s, bare=()):
        """Тёмный край вокруг всего и трава у подошвы; bare — где трава вытоптана."""
        a = s.im.getchannel("A").copy(); q = a.load(); px = s.im.load()
        for y in range(s.h):
            for x in range(s.w):
                if q[x, y]: continue
                if any(0 <= x + i < s.w and 0 <= y + j < s.h and q[x + i, y + j] for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))): px[x, y] = DARK
        foot = s.h - 4
        for x in range(2, s.w - 2):
            low = next((y for y in range(s.h - 1, 0, -1) if q[x, y]), 0)
            if low < s.h * .55 or any(b <= x <= e for b, e in bare) or rnd(x // 3, s.w, 11) < .45: continue
            t = 1 + int(rnd(x, s.w) * 4)
            for i in range(t): px[x, min(s.h - 1, low + 1) - i] = GRASS[2 if i == t - 1 and t > 2 else 1 if x % 2 else 0]
        return s

    def sign(s, x, y, what):                                                # доска на кронштейне
        s.beam(x, y, 15, 2); s.box(x + 3, y + 2, 1, 2, INK); s.box(x + 11, y + 2, 1, 2, INK); s.box(x + 1, y + 4, 13, 11, WOOD[3]); s.box(x + 2, y + 5, 11, 9, WALLS["clay"][0])
        a = {"bread": ["..ooooo..", ".oOoOoOo.", "ooooooooo", "ooooooooo", ".ooooooo."], "saw": ["dd.......", "ddsssssss", "ddsssssss", "dd.s.s.s."], "shield": [".rrrrrrr.", ".rrryrrr.", ".rryyyrr.", ".rrryrrr.", "..rrrrr..", "...rrr..."],
             "drop": ["....b....", "...bbb...", "..bbbbb..", "..bBbbb..", "...bbb..."], "mug": ["..oooo...", "..ooooyy.", "..yyyy.y.", "..yyyy.y.", "..yyyyyy.", "..yyyy..."], "hammer": [".sssssss.", ".sssssss.", "....d....", "....d....", "....d...."], "shoe": ["..ss.ss..", ".ss...ss.", ".ss...ss.", ".ss...ss.", "..sssss.."]}[what]
        c = dict(zip("oOdsrybB", hx("b87c3a", "e0ac5c", "5a4230", "62707c", "a8413c", "e0ac4c", "5c7c90", "9fc0cc")))
        for j, row in enumerate(a):
            for i, k in enumerate(row):
                if k != ".": s.im.putpixel((x + 3 + i, y + 7 + j), c[k])


RIGHT, UP = 0.28, 0.55                                                     # шаг глубины на экране, как A и B в blocks.py
MX = 6


def dim(c, k): return tuple(round(v * k) for v in c[:3]) + (255,)


def tile(pal, u, v, seed=0):
    """Цвет крыши: u — вдоль ряда, v — вниз от конька. Плитки разной ширины, нижний край рваный, верхний ряд лежит на нижнем."""
    c = ROOFS[pal]; step = 9 if pal == "straw" else 7; r, j = int(v // step), int(v % step)

    def find(r):
        if pal == "straw": return int(u // 3), int(u % 3), 3
        q = u + r * 5; k = int(q // 11); b = lambda k: 11 * k + int(rnd(seed, r, k) * 7) - 3
        k += -1 if q < b(k) else 1 if q >= b(k + 1) else 0
        return k, int(q - b(k)), b(k + 1) - b(k)
    k, x, w = find(r - 1); hang = int(rnd(seed, r - 1, k, 3) * 3)
    if r > 0 and j < hang: r, j = r - 1, j + step
    else: k, x, w = find(r); hang = int(rnd(seed, r, k, 3) * 3)
    last = step + hang - 1; far = rnd(seed, r, k, 1)
    if pal == "straw": return c[3] if j == last else c[0] if far > .72 and j > 2 else c[2] if far < .3 or j < 2 else c[1]
    t = 1 if rnd(seed, r // 2, k // 2, 8) * .5 + far * .5 > .46 else 2
    if j == last: return c[3 if far > .25 else 4]
    if x == 0: return c[3]
    if j <= (hang < 1) or x >= w - 1 and j > 2: return c[min(3, t + 1)]
    return c[0] if j == last - 1 and t == 1 and x < w * .6 or far > .93 and j > 2 and x < w - 2 else c[t]


def side(p, x, foot, tall, deep, kind, low=None, peak=0):
    """Боковая стена в тени; peak — высота щипца, если конёк идёт вдоль фасада."""
    for px in range(round(RIGHT * deep) + 1):
        d = px / RIGHT; top = tall + peak * (1 - abs(2 * d / deep - 1)); y0 = foot - UP * d
        for z in range(round(top)):
            m = low if low and z < 30 else kind; r = z // 6
            if m == "stone" or z < 8: c = STONE[4] if z % 6 == 5 or (px + r * 3) % 6 == 0 else STONE[3] if rnd(r, (px + r * 3) // 6, x) > .35 else dim(STONE[2], .85)
            else: c = WOOD[3] if px < 3 or abs(z - tall) < 2 or low and 29 < z < 34 else dim(WALLS[m][3], .92 if m == "clay" else .8)
            if top - z < 5: c = dim(c, .7)
            if 0 <= x + px < p.w and 0 <= round(y0) - z < p.h: p.im.putpixel((x + px, round(y0) - z), c)


def slope(p, x, foot, w, tall, deep, rise, pal, over=4, eave=5):
    """Передний скат: конёк вдоль фасада, края неровные."""
    half = deep / 2; k = UP + rise / half; base = foot - tall; top = round(base - k * half); low = int(base + k * eave); seed = w + deep; c = ROOFS[pal]
    for y in range(top, low + 3):
        for X in range(-over, w + over):
            r = (base - min(y, low)) / k; edge = int(rnd(seed, (y - top) // 7, X < 0) * 3) if X < 3 or X > w - 3 else 0
            if X < -over + edge or X >= w + over - edge or y > low + int(rnd(seed, X // 8, 77) * 3) - 1: continue
            sx = x + X + round(RIGHT * r); v = tile(pal, X + over + 40, y - top, seed)
            if y >= low + int(rnd(seed, X // 8, 77) * 3) - 1: v = c[4]
            elif X >= w + over - 3: v = c[3]
            if 0 <= sx < p.w and 0 <= y < p.h: p.im.putpixel((sx, y), v)
    a = x - over + round(RIGHT * half); q = a                                # конёк из отдельных плашек
    while q < a + w + over * 2:
        l = min(7 + int(rnd(seed, q) * 5), a + w + over * 2 - q); up = int(rnd(seed, q, 2) * 2); p.box(q, top - 2 - up, l, 4, c[1 + (rnd(seed, q, 3) > .5)]); p.box(q, top - 2 - up, l - 1, 1, c[0]); p.box(q, top + 1, l, 1, c[3]); p.box(q + l - 1, top - 1, 1, 2, c[3]); q += l
    for i in range(round(RIGHT * (half + eave)) + 1):                        # край заднего ската
        y = top + round((rise / half - UP) * i / RIGHT); p.box(a + w + over * 2 - 2 + i, y, 1, 6, c[4] if i % 5 == 4 else c[3])


def chimney(p, x, y, h, w=11):
    """Труба из дикого камня: лицо, тёмный бок, широкий венец. y — низ."""
    p.rubble(x, y - h, w, h, x); p.box(x + w, y - h, 3, h - 1, STONE[3])
    for q in range(y - h + 6, y, 6): p.box(x + w, q, 3, 1, STONE[4])
    p.stone(x - 2, y - h - 2, w + 6, 6); p.box(x + 1, y - h - 2, w, 2, DARK)
    p.box(x - 1, y - 1, w + 4, 2, DARK)


SPOTS = {"forge": {"door": 0, "w": 76, "smoke": [26, -85]}, "tavern": {"door": 0, "w": 80, "smoke": [28, -85]}, "house": {"door": -13, "w": 72, "smoke": [24, -85]}}   # эти три нарисованы раньше
#                                                                # дверь и труба от места дома: их знают town_plan.py и buildings.gd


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
            left = x <= cx; run = abs(x - cx)
            t = tile(pal, d * (.62 if left else .8) + 30, run * (1.1 if left else 1.35), w + left); t = t if left else dim(t, .78)
            sx, sy = x + round(RIGHT * d), round(edge(x) - UP * d)
            for yy in (sy, sy + 1):
                if 0 <= sx < p.w and 0 <= yy < p.h: p.im.putpixel((sx, yy), t)
    for i in range(deep * 2):                                               # светлый конёк
        d = i / 2; p.box(round(cx + RIGHT * d) - 2, round(y - peak - 3 - UP * d), 4, 3, c[1 + (int(d) // 7) % 2]); p.box(round(cx + RIGHT * d) - 2, round(y - peak - 3 - UP * d), 2, 1, c[0])
    for x in range(MX, MX + w):                                             # щипец
        e = round(edge(x)) + 3; p.box(x, e, 1, max(1, y - e + 1), m[2 if wall == "stone" else 1]); p.box(x, e, 1, 5, m[3])
    p.wall(MX, y, w, tall, wall); p.beam(MX, y - 1, w, 4); p.beam(round(cx) - 2, y - peak + 8, 4, peak - 8)
    if w > 46: p.window(round(cx) - 5, y - 14, 10, 7)
    for x in range(int(cx - w / 2 - ov), int(cx + w / 2 + ov) + 1):         # ветровая доска
        e = round(edge(x)); p.box(x, e, 1, 5, WOOD[1 + (x > cx)]); p.box(x, e, 1, 1, WOOD[0 if x <= cx else 1]); p.box(x, e + 5, 1, 2, WOOD[4])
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


def cottage():
    p = house("house_b", 64, 33, "red", "clay", [9], [37], 44); y = p.h - 4 - 9                           # ящик с цветами под окном
    p.beam(MX + 34, y, 18, 4); p.box(MX + 35, y - 2, 16, 2, hx("5f8a4a")[0])
    for q, c in ((36, "e0ac4c"), (41, "c07a5e"), (46, "e0ac4c")): p.box(MX + q, y - 3, 2, 2, hx(c)[0])
    return p


def loom_shed():
    """Станок под навесом на четырёх столбах."""
    tall, deep, foot = 48, 40, 100; p = Pic(112, foot + 4)
    for x in (12, 62):                                                     # задние столбы видны под крышей
        q = MX + x + round(RIGHT * deep); p.box(q, foot - round(UP * deep) - 34, 4, 34, WOOD[2]); p.box(q, foot - round(UP * deep) - 34, 1, 34, WOOD[1])
    p.box(MX + 6, foot - tall, 80, 6, DARK); slope(p, MX + 6, foot, 76, tall, deep, 16, "slate")
    for x in (8, 78): p.beam(MX + x, foot - tall + 6, 4, tall - 6); p.box(MX + x - 1, foot - 3, 6, 4, STONE[1]); p.box(MX + x - 1, foot - 3, 6, 1, STONE[0])
    p.beam(MX + 6, foot - tall + 5, 77, 4)
    im = loom(); p.im.alpha_composite(im, (4, foot + 1 - im.getbbox()[3])); return p


def watermill():
    """Восемь кадров подряд: колесо стоит в реке справа от дома, впереди него опора оси."""
    out = Image.new("RGBA", (124 * 8, 130)); cx, cy, r = 97, 103, 21
    for f in range(8):
        b = house("watermill", 64, 60, "moss", "wood", [8], [40], 8, None, "stone", (9, 42)).finish(); foot = b.h - 4
        p = Pic(124, 130); p.im.alpha_composite(b.im, (0, 130 - b.h)); foot = 126
        for q in (26, 35): p.box(MX + q, foot - 9, 8, 9, WALLS["clay"][1]); p.box(MX + q, foot - 9, 8, 1, WALLS["clay"][0]); p.box(MX + q + 6, foot - 8, 2, 8, WALLS["clay"][2]); p.box(MX + q + 2, foot - 11, 4, 2, WALLS["clay"][2])     # мешки
        w = Pic(124, 130); at = lambda a, d: (round(cx + math.cos(a) * d), round(cy + math.sin(a) * d)); turn = f * math.pi / 32
        for k in range(16):                                                # лопасти, нижние мокрые
            a = turn + k * math.pi / 8; w.d.line((at(a, r - 3), at(a, r + 4)), fill=WOOD[4] if math.sin(a) > .5 else WOOD[3] if k % 2 else WOOD[2], width=4)
        for k in range(8): w.d.line(((cx, cy), at(turn + k * math.pi / 4, r)), fill=WOOD[2 + (k > 3)], width=3)
        for rr, c, ww in ((r + 1, 3, 5), (r, 2, 3), (r, 1, 1)): w.d.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), outline=WOOD[c], width=ww)
        w.d.arc((cx - r, cy - r, cx + r, cy + r), 170, 290, fill=WOOD[0]); w.post(cx - 3, cy, foot - cy + 1, 6); w.stone(cx - 4, cy - 4, 9, 9)
        w.finish([(0, 124)]); p.im.alpha_composite(w.im)
        out.alpha_composite(p.im, (124 * f, 0))
    SPOTS.pop("watermill"); p.im = out; return p


def fence_side():
    """Звено забора, уходящее вглубь: ближний столб того же вида, что у fence.png, и жерди с торца. Дальний столб — у соседнего звена."""
    p = Pic(12, 40); c = hx("a17b50", "79573b", "624b36", "453c2a")
    for y in (6, 13): p.box(5, y, 2, 18, c[1]); p.box(5, y, 1, 18, c[0]); p.box(5, y + 9, 2, 1, c[3])
    p.box(4, 22, 4, 15, c[2]); p.box(4, 22, 4, 1, c[0]); p.box(4, 23, 1, 13, c[1]); p.box(7, 23, 1, 14, c[3]); p.box(5, 27, 2, 1, c[3])
    return p


def apple():
    """Яблоня: тот же дуб, только с плодами."""
    p = Pic(40, 60); p.im = Image.open(OUT / "oak.png").convert("RGBA"); p.d = ImageDraw.Draw(p.im); q = p.im.load()
    for i in range(60):
        x, y = 5 + int(rnd(i, 1) * 30), 8 + int(rnd(i, 2) * 26)
        if i % 5 == 0 and q[x, y][3] and q[x + 1, y + 1][3]: p.box(x, y, 2, 2, hx("a8463a")[0]); p.box(x, y, 1, 1, hx("d07a58")[0])
    return p


def dummy():
    p = Pic(22, 34); p.beam(9, 18, 4, 13); p.beam(2, 12, 18, 3); c = ROOFS["straw"]
    p.box(6, 9, 10, 13, c[1]); p.box(6, 9, 10, 1, c[0]); p.box(6, 15, 10, 2, WOOD[2]); p.box(14, 10, 2, 12, c[2]); p.box(7, 1, 8, 8, c[1]); p.box(7, 1, 8, 1, c[0]); p.box(13, 2, 2, 7, c[2]); p.box(7, 8, 8, 1, WOOD[2])
    return p


_h = lambda n, *a, **k: (lambda: house(n, *a, **k))
_g = lambda n, *a, **k: (lambda: gable(n, *a, **k))
ALL = {"dummy": dummy, "fence_side": fence_side, "apple": apple, "house_b": cottage, "loom": loom_shed, "watermill_anim": watermill,
       "house_c": _h("house_c", 60, 60, "moss", "clay", [19], [40], 8, None, "stone", (9, 38)), "home_red": _h("home_red", 70, 34, "red", "clay", [8], [38], 48), "home_straw": _h("home_straw", 64, 32, "straw", "wood", [42], [14], 8),
       "home_slate": _h("home_slate", 78, 36, "slate", "stone", [33], [10, 56], 58), "home_moss": _h("home_moss", 66, 33, "moss", "clay", [44], [14], 10),
       "home_wash": _h("home_wash", 70, 33, "slate", "clay", [8], [46], 48, ("drop", 25)), "bakery": bakery, "carpenter": carpenter, "barracks": barracks, "town_stable": stable,
       "gable_red": _g("gable_red", 50, 34, "red", "clay", 6, [30]), "gable_slate": _g("gable_slate", 54, 35, "slate", "stone", 34, [10]), "gable_moss": _g("gable_moss", 46, 32, "moss", "wood", 26, [7]), "gable_straw": _g("gable_straw", 44, 30, "straw", "clay", 6, [25]),
       "tall_red": _h("tall_red", 64, 60, "red", "clay", [8], [28, 46], 46, None, "stone", (9, 42)), "tall_slate": _h("tall_slate", 64, 60, "slate", "clay", [43], [7, 24], 8, None, "clay", (9, 42)), "shed": _h("shed", 32, 24, "moss", "wood", [10], [], None, None, None, (), 26, 11)}

if __name__ == "__main__":
    import json
    for name, make in ALL.items():
        im = make(); im = im.im if name in ("watermill_anim", "apple") else im.finish().im; im.save(OUT / f"{name}.png", optimize=True); shade(im.crop((0, 0, 124, im.height)) if name == "watermill_anim" else im).save(OUT / f"{name.replace('_anim', '')}_shadow.png", optimize=True); print(name, im.size)
    (OUT / "../town_homes.json").write_text(json.dumps(SPOTS, separators=(",", ":")))

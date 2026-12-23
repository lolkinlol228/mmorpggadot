"""Земля Литейной. Всё стоит по ходу работы, от севера к югу металл течёт сам.

Верхняя площадка: из штольни руду везут по рельсам и ссыпают в три печи сверху, рядом мехи.
Литейный двор: печи выпускают металл в общий жёлоб, он идёт прямо в яму, где льют колокол. По дороге заслонки
отводят его в малые формы: детали машин, противовес, чушки. Запад: глина, лепка и сушка форм, оттуда форму несут в яму.
Восток: детали с литейного двора едут по ленте под прессы, за стеной из них собирают машины.

Те же точки повторяет scripts/foundry.gd."""
import numpy as np
from scipy import ndimage as nd

from atlas import hx, noise
from sunken import BRASS, bricks, pal, pick

EDGE, FACE = 400, 48                                # кромка верхней площадки и высота подпорной стены
PIT = (420, 1000, 1100, 1320)                       # яма под печами: большой колокол льют в земле, так он остывает ровно
DEEP = 44
RAMP = 1010                                         # спуск в яму
WALL = (886, 910)                                   # огнеупорная стена между литейным двором и ямой
SHOP, FORGE = 330, 1190                             # перегородки: формовочная на западе, кузня на востоке
WEST, EAST = (610, 690), (642, 738)                 # проёмы: здесь несут малые формы, здесь уходят детали
ASSEMBLY = (1440, 1530)                             # из кузни на сборку
STAIRS = (150, 1480)
RAIL = 322
CARTS = (500, 760, 1020)                            # печи: к верху каждой от рельсов идёт тупик
JOIN = (760, 606)
G = [(760, 644), (950, 672), (760, 728), (580, 764), (760, 822)]           # заслонки: три на главном жёлобе, по одной на отводах
PARTS, PIGS, WEIGHT, CORNER, DRAIN = (1112, 690), (1050, 790), (432, 806), (590, 846), (900, 852)
LIP = (760, 986)                                    # край ямы: здесь жёлоб раздаёт металл на три русла
LANES = (600, 760, 920)
RUNS = [((500, 520), (500, 580)), ((500, 580), JOIN), ((1020, 520), (1020, 580)), ((1020, 580), JOIN), ((760, 520), G[0]),
        (G[0], G[2]), (G[0], G[1]), (G[1], PARTS), (G[1], PIGS), (G[2], G[4]), (G[2], G[3]), (G[3], WEIGHT), (G[3], CORNER), (G[4], LIP), (G[4], DRAIN),
        (LIP, (600, 986)), (LIP, (920, 986)), ((600, 986), (600, 1004)), ((920, 986), (920, 1004)), (LIP, (760, 1004))]
BELT = 690                                          # лента через кузню
CLAY_PIT = (212, 1236, 92, 56)                      # здесь копают глину для форм

BRICK = pal("241c22", "3b2a2c", "513735", "68463d", "80594a", "9c735b")
ROCK = pal("1b1a22", "2b2a34", "3e3c46", "55525a", "6d6a6c", "87827e")
SOOT = pal("1f1c22", "2d282c", "3b3435", "4b423f", "5f5349")
FIREB = pal("2a2228", "44343a", "574043", "6a4e4c", "7e6158")
SAND = pal("4b3b34", "6d5543", "866a50", "9f8060", "b79a75")
IRON = pal("16171e", "262932", "3a3f4a", "555b66", "7a818a", "a9aeb2")
CLAY = pal("3a2b2a", "533c35", "684a3d", "7d5b48", "957058")
RUST = pal("4a2c25", "6f3f2c", "935636")
COAL = pal("121116", "1e1c24", "2e2c36")


def mask(h, w, x0, y0, x1, y1):
    m = np.zeros((h, w), bool)
    m[max(0, y0):y1, max(0, x0):x1] = True
    return m


def make(g):
    X, Y = g.X, g.Y
    g.cut(Y < EDGE, FACE, [], 3)
    x0, y0, x1, y1 = PIT
    u, v = np.abs(X - (x0 + x1) / 2) - (x1 - x0) / 2 + 60, np.abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2 + 60
    pit = np.hypot(u.clip(0, None), v.clip(0, None)) < 60
    g.cut(~pit, DEEP, [[(RAMP, 930), (RAMP, 1100)]], 5, low=True)
    a, b = WALL
    wall = (Y >= a) & (Y < b) & (X > SHOP) & ~((X > ASSEMBLY[0]) & (X < ASSEMBLY[1]))
    low = (Y > EDGE + FACE - 4) & (Y < b)
    wall |= low & (np.abs(X - SHOP) < 8) & ~((Y > WEST[0]) & (Y < WEST[1]))
    wall |= low & (np.abs(X - FORGE) < 8) & ~((Y > EAST[0]) & (Y < EAST[1]))
    hill = (Y < 52 + (noise(np.random.default_rng(8), g.h, g.w, 60) - 0.5) * 26) | (X < 30) | (X > g.w - 30) | (Y > g.h - 22)
    hill |= (Y > y0) & (X > SHOP - 8) & (X < x0 - 6) | (Y > y0) & (X > x1 + 6) & (X < x1 + 34)
    g.spec["_wall"], g.spec["_hill"], g.spec["_pit"] = wall, hill, pit
    g.solid |= wall | hill


def way(h, w, a, b):
    """Расстояние до отрезка и доля пути вдоль него."""
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = (((X - a[0]) * dx + (Y - a[1]) * dy) / (dx * dx + dy * dy)).clip(0, 1)
    return np.hypot(X - a[0] - t * dx, Y - a[1] - t * dy), t


def _tiles(out, m, p, ch, cw, seed, base=2, wide=0.4):
    h, w = m.shape
    ids, seam, lit = bricks(h, w, ch, cw, seed, wide)
    tone = np.random.default_rng(seed + 1).choice([-1, 0, 0, 0, 1], ids.max() + 1)[ids] + base
    out[m] = pick(p, tone)[m]
    out[m & lit] = pick(p, tone + 1)[m & lit]
    out[m & seam] = p[0]
    return ids


def _soil(out, m, rng):
    """Верхняя площадка: утоптанный шлак, рыжая рудная крошка, угольная пыль ближе к печам."""
    h, w = m.shape
    f = noise(rng, h, w, 58) * 0.55 + noise(rng, h, w, 17) * 0.3 + noise(rng, h, w, 5) * 0.15
    out[m] = pick(SOOT, 1 + (f > 0.44) + (f > 0.60))[m]
    Y, X = np.mgrid[0:h, 0:w]
    ore = m & (np.hypot((X - 1150) / 230, (Y - 210) / 110) + (noise(rng, h, w, 20) - 0.5) * 0.7 < 1)
    out[ore] = (out * 0.45 + pick(RUST, (f * 3.2).astype(int)) * 0.55)[ore]
    grit = m & (rng.random((h, w)) > 0.988)
    out[grit] = SOOT[4]
    out[np.roll(grit, 1, 0) & m] = SOOT[0]


def _rail(out, m, pts, rng):
    h, w = m.shape
    for a, b in zip(pts, pts[1:]):
        d, t = way(h, w, a, b)
        flat = abs(b[0] - a[0]) > abs(b[1] - a[1])
        Y, X = np.mgrid[0:h, 0:w]
        run, off = (X, Y - a[1]) if flat else (Y, X - a[0])
        tie = m & (d < 12) & (run % 13 < 5)
        out[tie] = pick(pal("35271f", "4c3728", "604632"), (run // 13 % 3))[tie]
        out[tie & (run % 13 == 0)] *= 1.25
        out[np.roll(tie, 1, 0) & m & ~tie] *= 0.72
        for k in (-7, 6):
            r = m & (d < 12) & (off >= k) & (off < k + 2)
            out[r] = IRON[4]
            out[m & (d < 12) & (off == k + 2)] = IRON[0]


def _gutters(out, m, rng):
    """Песчаные гряды, в них чугунные желоба. Песок держит жар и не даёт расплаву уйти в пол."""
    h, w = m.shape
    n = (noise(rng, h, w, 9) - 0.5) * 7
    bed, chan, lip = (np.zeros((h, w), bool) for _ in range(3))
    for a, b in RUNS:
        d, _ = way(h, w, a, b)
        bed |= d + n < 19
        chan |= d < 5.5
        lip |= d < 8.5
    for x, y in G:
        d = np.hypot(np.mgrid[0:h, 0:w][1] - x, (np.mgrid[0:h, 0:w][0] - y) * 1.2)
        bed |= d + n < 27
    bed &= m
    Y, X = np.mgrid[0:h, 0:w]
    tone = 2 + (noise(rng, h, w, 7) > 0.62) - ((X + Y * 2) % 9 < 1)
    out[bed] = pick(SAND, tone)[bed]
    rim = bed & ~nd.binary_erosion(bed, iterations=2)
    out[rim] = SAND[1]
    out[m & ~bed & np.roll(bed, 2, 0)] *= 0.62
    lip &= m
    chan &= m
    out[lip] = IRON[3]
    out[lip & ~np.roll(lip, 1, 0)] = IRON[5]
    out[lip & ~np.roll(lip, -1, 0)] = IRON[1]
    out[chan] = pick(IRON, 1 + (noise(rng, h, w, 5) > 0.7))[chan]
    out[chan & ~np.roll(chan, 1, 0)] = IRON[0]
    crust = chan & (noise(rng, h, w, 4) > 0.74)                                         # остатки прошлой плавки
    out[crust] = RUST[1]


def _pool(out, m, cx, cy, rx, ry, kind, rng):
    """Формы и сливы в конце желобов."""
    h, w = m.shape
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    if kind == "pig":
        hole = m & (np.abs(X - cx) < rx) & (np.abs(Y - cy) < ry)
        bed = m & (np.abs(X - cx) < rx + 8) & (np.abs(Y - cy) < ry + 6) & ~hole
        out[bed] = pick(SAND, 2 + (noise(rng, h, w, 5) > 0.6))[bed]
        out[hole] = SAND[0] * 0.5
        out[bed & np.roll(hole, 1, 0)] = SAND[4]
        return
    if kind in ("weight", "corner", "part"):
        box = m & (np.abs(X - cx) < rx + 9) & (np.abs(Y - cy) < ry + 8)
        out[m & ~box & np.roll(box, 3, 0)] *= 0.6
        out[box] = pal("5a4030")[0]
        out[box & ((Y - cy + ry + 8) % 6 < 1)] = pal("3a2820")[0]
        out[box & (np.abs(Y - cy) > ry + 5)] = pal("7d5b40")[0]
        sand = m & (np.abs(X - cx) < rx + 4) & (np.abs(Y - cy) < ry + 3)
        out[sand] = pick(SAND, 1 + (noise(rng, h, w, 5) > 0.5))[sand]
        if kind == "weight":
            hole = np.hypot((X - cx) / rx, (Y - cy) / ry) < 0.82
        elif kind == "part":                                                               # пластина с двумя ушками
            hole = (np.abs(X - cx) < 7) & (np.abs(Y - cy) < 11) | (np.abs(X - cx) < 3) & (np.abs(Y - cy) < 14)
        else:                                                                             # угол: клин с одним прямым краем
            hole = (X > cx - rx * 0.7) & (Y < cy + ry * 0.7) & (X - cx < (Y - cy) * 1.4 + rx * 0.35)
        hole &= sand
        out[hole] = SAND[0] * 0.55
        out[hole & ~np.roll(hole, 2, 0)] = SAND[0] * 0.3
        out[sand & ~hole & np.roll(hole, 1, 0)] = SAND[4]
        return
    d = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(rng, h, w, 12) - 0.5) * (0.4 if kind != "quench" else 0.05)
    hole = m & (d < 1)
    ring = m & (d < 1.22) & ~hole
    out[ring] = pick(FIREB if kind == "quench" else SOOT, 3 + (noise(rng, h, w, 4) > 0.5))[ring]
    out[ring & ~np.roll(ring | hole, 1, 0)] = FIREB[4]
    if kind == "quench":
        out[hole] = pick(pal("1c2c36", "28424e", "3b5e6a"), 1 + (noise(rng, h, w, 7) > 0.6))[hole]
        out[hole & ~np.roll(hole, 3, 0)] = pal("101a22")[0]
    else:
        out[hole] = pick(COAL, 1 + (noise(rng, h, w, 6) > 0.55))[hole]
        out[hole & (noise(rng, h, w, 4) > 0.80)] = RUST[1]


def _plates(out, m, rng):
    """Кузнечный цех: пол из чугунных плит, иначе прессы его раскрошат."""
    h, w = m.shape
    Y, X = np.mgrid[0:h, 0:w]
    ids = _tiles(out, m, IRON, 32, 44, 91, 2, 0.1)
    out[m & ((Y % 32 == 4) | (Y % 32 == 27)) & ((X + ids * 7) % 11 < 2)] = IRON[4]
    out[m & ((Y % 32 == 5) | (Y % 32 == 28)) & ((X + ids * 7) % 11 < 2)] = IRON[0]
    worn = m & (noise(rng, h, w, 46) * 0.7 + noise(rng, h, w, 9) * 0.3 > 0.60)
    out[worn] = (out * 0.72 + RUST[0] * 0.34)[worn]


def _pit(out, m, rng):
    """Дно ямы: битая глина кругами, их оставил шаблон, которым точили форму. Три русла прорезаны для большой отливки."""
    h, w = m.shape
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    r = np.hypot(X - 760, (Y - 1180) * 1.5)
    n = noise(rng, h, w, 30) * 0.6 + noise(rng, h, w, 7) * 0.4
    out[m] = pick(CLAY, 1 + (n > 0.42) + (n > 0.66))[m]
    ring = m & ((r + n * 9) % 38 < 2)
    out[ring] = CLAY[0]
    out[np.roll(ring, 2, 0) & m] *= 1.13
    for x, y in ((500, 1280), (680, 1070), (1030, 1290), (850, 1090), (470, 1120)):
        c = m & (np.hypot((X - x) / 46, (Y - y) / 20) + (noise(rng, h, w, 12) - 0.5) * 0.6 < 1)
        out[c] = (out * 0.5 + SOOT[1] * 0.5)[c]
    for x in LANES:
        d = np.abs(X - x)
        lane = m & (Y < 1300)
        out[lane & (d < 18)] = pick(SAND, 1 + (noise(rng, h, w, 6) > 0.6))[lane & (d < 18)]
        t = lane & (d < 14)
        out[t] = pick(FIREB, 1 + ((Y // 13 + (X - x > 0)) % 2))[t]
        out[t & ((Y % 13 < 1) | (d < 0.6))] = FIREB[0]
        out[t & (X - x < -12)] = FIREB[0]
        out[t & (X - x > 12)] = FIREB[4]
    seat = m & (r < 58)                                                                  # каменное кольцо, на которое сядет колокол
    a = np.arctan2((Y - 1180) * 1.5, X - 760)
    out[seat & (r > 42)] = pick(ROCK, 3 + ((a / 0.39).astype(int) % 2))[seat & (r > 42)]
    out[seat & ((np.abs(r - 57) < 1.2) | (np.abs(r - 43) < 1.2) | (r > 42) & ((a / 0.39) % 1 < 0.08))] = ROCK[1]


def _face(out, solid, wall, hill, free, rng):
    """Кирпич подпорной стены: чем ниже, тем больше копоти; сверху каменный карниз."""
    h, w = solid.shape
    down, up = np.zeros((h, w), np.int32), np.zeros((h, w), np.int32)
    s = solid & ~hill
    for y in range(1, h):
        down[y] = np.where(s[y], down[y - 1] + 1, 0)
    for y in range(h - 2, -1, -1):
        up[y] = np.where(s[y], up[y + 1] + 1, 0)
    _tiles(out, s, BRICK, 6, 13, 201, 3, 0.2)
    sooty = s & (noise(rng, h, w, 34) * 0.6 + noise(rng, h, w, 9) * 0.4 + (18 - up) * 0.012 > 0.55)
    out[sooty] = (out * 0.62 + SOOT[0] * 0.38)[sooty]
    cid, cs, _ = bricks(h, w, 400, 27, 203)
    cap = s & (down <= 9)
    out[cap] = pick(ROCK, 3 + cid % 2)[cap]
    out[cap & cs] = ROCK[1]
    out[s & (down <= 1)] = ROCK[5]
    out[s & ((down == 10) | (down == 11))] = BRICK[0]
    edge = s & ~nd.binary_erosion(solid)
    out[edge & (down > 1)] = BRICK[0]
    foot = free & np.roll(s, 6, 0)
    out[foot] *= 0.6
    out[free & np.roll(s, (12, 5), (0, 1)) & ~foot] *= 0.82
    n = noise(rng, h, w, 24) * 0.55 + noise(rng, h, w, 9) * 0.3 + noise(rng, h, w, 4) * 0.15     # склон: дикий камень
    slope = n - np.roll(n, (4, 3), (0, 1))
    out[hill] = pick(ROCK, 1 + (n > 0.46) + (slope > 0.05) - (slope < -0.08))[hill]
    out[hill & nd.binary_dilation(free, iterations=2)] = ROCK[0]
    out[free & np.roll(hill, 7, 0)] *= 0.62


def _scatter(out, m, spots, rng):
    """Окалина, угли и щебень у рабочих мест."""
    for x, y, r, p, n in spots:
        for _ in range(n):
            a, q = rng.random() * 6.283, r * rng.random() ** 0.6
            u, v, s = int(x + np.cos(a) * q), int(y + np.sin(a) * q * 0.6), int(rng.integers(2, 5))
            if 2 < v < m.shape[0] - 6 and 2 < u < m.shape[1] - 7 and m[v, u]:
                out[v:v + s - 1, u:u + s] = p[1]
                out[v, u:u + s - 1] = p[2]
                out[v + s - 1, u:u + s] *= 0.55


COPPER = pal("24443f", "3a6b60", "4f8f7d", "79b89b", "a9d6b8")


def _pipe(out, pts):
    """Воздух от мехов к печам: медная труба по подпорной стене, к каждой печи своё колено."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        flat = y0 == y1
        a, b = sorted((x0, x1) if flat else (y0, y1))
        for k, t in enumerate((0, 3, 4, 3, 2, 2, 1, 0)):
            if flat:
                out[y0 - 4 + k, a - 3:b + 4] = COPPER[t]
            else:
                out[a - 3:b + 4, x0 - 4 + k] = COPPER[t]
        for q in range(a + 16, b - 6, 46):                                                  # хомуты
            if flat:
                out[y0 - 5:y0 + 5, q:q + 4] = BRASS[1]
                out[y0 - 5:y0 - 2, q:q + 4] = BRASS[2]
            else:
                out[q:q + 4, x0 - 5:x0 + 5] = BRASS[1]
                out[q:q + 2, x0 - 5:x0 + 5] = BRASS[2]


def paint(img, solid, ramps, z, spec):
    wall, hill, pit = spec.pop("_wall"), spec.pop("_hill"), spec.pop("_pit")
    h, w = solid.shape
    rng = np.random.default_rng(557)
    out = img.astype(np.float32).copy()
    free = ~solid & ~ramps
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    top, low = free & (Y < EDGE + 20), free & (Y >= EDGE + 20) & (Y < WALL[1])
    shop = free & (Y >= EDGE + 20) & (X < SHOP)
    forge = low & (X > FORGE)
    hall = low & ~forge & ~shop
    deep = free & pit & (Y >= PIT[1])
    build = free & (Y >= WALL[1]) & (X > PIT[2] + 20)
    path = free & (Y >= WALL[1]) & ~shop & ~deep & ~build                                  # дорога вдоль ямы: из формовочной к спуску и на сборку
    _soil(out, top, rng)
    lay = top & (np.hypot((X - 290) / 190, (Y - 190) / 100) + (noise(rng, h, w, 15) - 0.5) * 0.3 < 1)
    lay |= top & (np.hypot((X - 1290) / 96, (Y - 356) / 40) + (noise(rng, h, w, 15) - 0.5) * 0.3 < 1)
    _tiles(out, lay, ROCK, 13, 21, 41, 3)
    curb = top & (Y > EDGE - 26)
    _tiles(out, curb, ROCK, 13, 30, 43, 3)
    _rail(out, top, [(1150, RAIL), (CARTS[0], RAIL)], rng)
    _rail(out, top, [(1150, 84), (1150, RAIL)], rng)
    for x in CARTS:
        _rail(out, top, [(x, RAIL), (x, EDGE - 6)], rng)
    _tiles(out, hall | path, FIREB, 9, 17, 51, 2)
    soot = (hall | path) & (noise(rng, h, w, 60) * 0.6 + noise(rng, h, w, 14) * 0.4 + (520 - Y) * 0.0006 > 0.56)
    out[soot] = (out * 0.66 + SOOT[0] * 0.34)[soot]
    _plates(out, forge | build, rng)
    n = noise(rng, h, w, 40) * 0.6 + noise(rng, h, w, 9) * 0.4
    out[shop] = pick(CLAY, 1 + (n > 0.45) + (n > 0.64))[shop]
    road = [(150, 448), (150, 760), (212, 1000), (212, 1180)]                                # глину и брак возят по одной колее
    track = shop & (np.minimum.reduce([way(h, w, a, b)[0] for a, b in zip(road, road[1:])]) < 17 + n * 9)
    side = shop & (np.minimum(way(h, w, (150, 650), (330, 650))[0], way(h, w, (205, 956), (330, 956))[0]) < 15 + n * 9)
    out[track | side] = pick(SOOT, 2 + (n > 0.5))[track | side]
    cx, cy, rx, ry = CLAY_PIT
    d = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(rng, h, w, 16) - 0.5) * 0.3
    for k, r in enumerate((1.0, 0.72, 0.42)):                                               # раскоп ступенями, по нему ходят
        s = shop & (d < r)
        out[s] = pick(CLAY, 3 - k + (noise(rng, h, w, 6) > 0.6))[s]
        out[s & ~np.roll(s, 3, 0)] = CLAY[0]
        out[s & ~np.roll(s, -1, 0)] = CLAY[4]
    _gutters(out, hall | path | solid & (np.abs(X - JOIN[0]) < 16) & (Y >= WALL[0]) & (Y < WALL[1]), rng)
    for k in range(6):                                                                        # чушки: гребёнка канавок в песке
        _pool(out, hall, PIGS[0] + 14, PIGS[1] - 14 + k * 9, 34, 2.6, "pig", rng)
    for k in range(3):
        _pool(out, hall, PARTS[0] - 6 + k * 24, PARTS[1], 9, 15, "part", rng)
    _pool(out, hall, *WEIGHT, 32, 19, "weight", rng)
    _pool(out, hall, *CORNER, 24, 17, "corner", rng)
    _pool(out, hall, *DRAIN, 40, 17, "slag", rng)
    _pit(out, deep, rng)
    _scatter(out, top, [(1030, 170, 60, COAL, 150), (1230, 190, 70, RUST, 150), (500, 350, 50, COAL, 40), (760, 350, 50, COAL, 40), (1020, 350, 50, COAL, 40)], rng)
    _scatter(out, hall, [(500, 520, 80, COAL, 60), (760, 530, 70, COAL, 40), (1020, 520, 80, COAL, 60), (900, 852, 60, SOOT[1:], 50)], rng)
    _scatter(out, shop, [(200, 1100, 100, CLAY[1:], 80), (230, 540, 70, SOOT[1:], 50)], rng)
    _scatter(out, build, [(1360, 1120, 170, IRON[2:], 90)], rng)
    _face(out, solid, wall, hill, free | ramps, rng)
    _pipe(out, [(404, 190), (404, 424), (CARTS[2] - 38, 424)])
    for x in CARTS:
        _pipe(out, [(x - 38, 424), (x - 38, 490)])
    return out.clip(0, 255).astype(np.uint8)

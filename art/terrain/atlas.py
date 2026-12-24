"""Большие локации: к старой земле пристроены новые части, край между ними перемешан.

Раскладка — assets/custom/world/atlas.json (её же читает игра, scripts/atlas.gd).
Старые части берутся из base/, новые собираются здесь из той же травы, дорог и воды."""
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
WORLD = HERE.parents[1] / "assets" / "custom" / "world"
ATLAS = json.loads((WORLD / "atlas.json").read_text(encoding="utf8"))
RECTS = {k: v["rect"] for k, v in ATLAS["parts"].items()}
HOME = {k: v["in"] for k, v in ATLAS["parts"].items()}
NEW = [k for k, v in ATLAS["parts"].items() if "old" not in v]
BAND = 76          # полоса у общей границы, где земли перемешаны
SEAMS_WIDE = 5300
SEAMS_TALL = 5100
SKIP = 42          # у края старых земель нарисовано затемнение: его обходим


def load(rid):
    return np.array(Image.open(HERE / "base" / (rid + ".png")).convert("RGB"))


def mirror(i, n):
    i = np.abs(i) % (2 * n - 2)
    return np.where(i >= n, 2 * n - 2 - i, i)


def noise(rng, h, w, cell):
    g = rng.random((h // cell + 3, w // cell + 3)).astype(np.float32)
    y, x = np.arange(h) / cell, np.arange(w) / cell
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = (y - yi)[:, None].astype(np.float32), (x - xi)[None].astype(np.float32)
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx) * (1 - fy) + (g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx) * fy


def tiled(crop, h, w):
    return crop[mirror(np.arange(h), crop.shape[0])][:, mirror(np.arange(w), crop.shape[1])].astype(np.float32)


def dist(h, w, pts):
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.full((h, w), 1e9, np.float32)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        t = (((X - x0) * dx + (Y - y0) * dy) / max(1.0, dx * dx + dy * dy)).clip(0, 1)
        d = np.minimum(d, np.hypot(X - x0 - t * dx, Y - y0 - t * dy))
    return d


def bend(road, times=3):
    """Скругляет повороты, концы остаются на месте."""
    pts = [np.array(p, np.float32) for p in road]
    for _ in range(times):
        out = [pts[0]]
        for p, q in zip(pts, pts[1:]):
            out += [p * 0.75 + q * 0.25, p * 0.25 + q * 0.75]
        pts = out + [pts[-1]]
    return [(float(x), float(y)) for x, y in pts]


def pave(img, roads, rng, color, half, alien):
    """Все дороги одной землёй: у развилки они плавно сливаются в общую площадку."""
    h, w = img.shape[:2]
    base = np.array(color, np.float32)
    each = [dist(h, w, bend(r)) for r in roads]
    K = 9.0
    low = np.minimum.reduce(each)
    d = low - K * np.log(sum(np.exp(-(e - low) / K) for e in each))          # плавное объединение
    d += (noise(rng, h, w, 26) - 0.5) * 9 + (noise(rng, h, w, 7) - 0.5) * 5
    grain, soft = noise(rng, h, w, 5), noise(rng, h, w, 34)
    tone = 0.97 + (soft > 0.56) * 0.06 - (soft < 0.36) * 0.06
    tone = tone + (d < half * 0.45) * 0.05 - (d > half - 4) * 0.10
    tone = tone + (grain > 0.80) * 0.07 - (grain < 0.18) * 0.07              # комки и вмятины
    m = d < half
    img[m] = (base * tone[..., None])[m]
    rim = (d >= half) & (d < half + 2)
    img[rim] = img[rim] * 0.94
    tongue = (d < half) & (d > half - 5) & (noise(rng, h, w, 6) > 0.60)       # трава заходит на край
    gy, gx = np.gradient(low)
    Y, X = np.mgrid[0:h, 0:w]
    sy, sx = np.rint(Y + gy * 13).astype(int).clip(0, h - 1), np.rint(X + gx * 13).astype(int).clip(0, w - 1)
    tongue &= ~alien[sy, sx] & (d[sy, sx] > half + 2)
    img[tongue] = img[sy, sx][tongue] * 0.94
    ys, xs = np.nonzero(d < half - 5)
    for i in rng.integers(0, max(1, len(ys)), len(ys) // 420):               # камешки
        y, x = ys[i], xs[i]
        if y + 2 < h and x + 3 < w:
            img[y:y + 2, x:x + 3] = base * 1.28
            img[y + 1, x:x + 3] = base * 0.72


def wipe(img, roads, width, stay, alien):
    """Убирает прежнюю дорогу: на её место переносится трава рядом."""
    h, w = img.shape[:2]
    d = np.minimum.reduce([dist(h, w, r) for r in roads])
    hole = d < width
    Y, X = np.mgrid[0:h, 0:w]
    left = hole & ~stay
    gy, gx = np.gradient(d)
    n = np.maximum(np.hypot(gy, gx), 1e-3)
    gy, gx = gy / n, gx / n                                      # от оси дороги наружу
    for far in (0, 8, 18, 30, 44, 60):                           # отражение через обочину: оттенок тот же, что рядом
        step = 2 * (width - d) + 2 + far
        sy, sx = np.rint(Y + gy * step).astype(int), np.rint(X + gx * step).astype(int)
        ok = left & (sy >= 0) & (sy < h) & (sx >= 0) & (sx < w)
        sy, sx = sy.clip(0, h - 1), sx.clip(0, w - 1)
        src = img[sy, sx]
        ok &= (d[sy, sx] >= width) & ~alien[sy, sx] & (src[..., 2] < src[..., 1] + 12) & (src[..., 1] >= src[..., 0] * 0.98)
        img[ok] = src[ok]
        left &= ~ok


def quilt(crop, h, w, rng, cell=110):
    """Лоскуты из куска земли со случайным сдвигом: узор не повторяется и не отражается."""
    crop = crop.astype(np.float32)
    ch, cw = crop.shape[:2]
    Y, X = np.mgrid[0:h, 0:w]
    wy = Y + (noise(rng, h, w, 38) - 0.5) * 90 + (noise(rng, h, w, 9) - 0.5) * 22 + 60
    wx = X + (noise(rng, h, w, 38) - 0.5) * 90 + (noise(rng, h, w, 9) - 0.5) * 22 + 60
    gy, gx = (wy // cell).astype(int).clip(0), (wx // cell).astype(int).clip(0)
    oy, ox = rng.integers(0, ch, (h // cell + 4, w // cell + 4)), rng.integers(0, cw, (h // cell + 4, w // cell + 4))
    return crop[mirror(Y + oy[gy, gx], ch), mirror(X + ox[gy, gx], cw)]


def synth(rid, spec):
    """Новая земля: трава соседа в своём оттенке, вода, дороги."""
    w, h = RECTS[rid][2:]
    rng = np.random.default_rng(spec["seed"] + 900)
    src, (x0, y0, x1, y1) = spec.get("from", ("meadow", (840, 860, 1024, 1060)))
    img = quilt(load(src)[y0:y1, x0:x1], h, w, rng)
    img *= 0.91 + noise(rng, h, w, 190)[..., None] * 0.18
    far = ((np.arange(w)[None, :] + (noise(rng, h, w, 80) - 0.5) * 320) / 460).clip(0, 1)[..., None]      # оттенок набирается постепенно
    img *= 1 + (np.array(spec["tint"], np.float32) - 1) * (1.0 if spec.get("alone") else far)      # alone: рядом нет старой земли, оттенок сразу весь
    if spec.get("sand"):                                        # пустыня: травы нет вовсе, рисует её sand.py
        img = np.broadcast_to(hx("ba955d"), img.shape) * (0.95 + noise(rng, h, w, 60)[..., None] * 0.1)
    if spec.get("snow"):
        top = tiled(load("highlands")[0:170, 40:860], 170, w)
        img[:170] = np.where((np.mgrid[0:170, 0:w][0] + (noise(rng, 170, w, 20) - 0.5) * 60 < 140)[..., None], top, img[:170])
    river = load("forest")[300:560, 226:270]
    pond = load("meadow")[780:880, 1090:1240]
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    for path, half in spec.get("rivers", []):
        d = dist(h, w, path) + (noise(rng, h, w, 34) - 0.5) * 12
        img[d < half] = tiled(river, h, w)[d < half]
    land = img.copy()
    for cx, cy, rx, ry, *rag in spec.get("lakes", []):
        f = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(rng, h, w, 60) - 0.5) * (rag[0] if rag else 0.4)
        img[f < 1] = tiled(pond, h, w)[f < 1]
    for cx, cy, rx, ry in spec.get("islands", []):                  # острова: земля посреди воды
        f = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(rng, h, w, 24) - 0.5) * 0.3
        img[f < 1] = land[f < 1]
    return img.clip(0, 255).astype(np.uint8)


def bridges(img, rows, rng):
    for x, y, bw, bh in rows:
        planks = np.where((np.arange(bw) % 7 == 0)[None, :, None], np.array([52, 38, 30]), np.array([122, 90, 60]))
        img[y:y + bh, x:x + bw] = planks * (0.92 + noise(rng, bh, bw, 5)[..., None] * 0.16)
        for e in (y, y + bh - 3):
            img[e:e + 3, x:x + bw] = [66, 48, 36]


ROAD = {"meadow": 17, "forest": 16, "highlands": 24, "burnt": 17, "lake": 15, "grove": 13, "swamp": 14, "tract": 20, "cross": 20, "sands": 16, "sunken": 1, "sky": 1, "foundry": 1}


def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


OLD_BURNT = [[(200, 0), (200, 200), (215, 330), (330, 385), (560, 390), (860, 380), (950, 372)], [(560, 390), (590, 300), (620, 120)],
             [(560, 390), (470, 480), (450, 640)], [(860, 380), (850, 500), (880, 640)]]


def lay_roads(home, img, land):
    """Дороги кладутся поверх уже сшитой локации, старые и новые вместе: ни на стыке, ни на развилке нет ступенек."""
    fresh = not (HERE / "base" / (home + ".png")).exists()       # локация целиком новая: старых дорог нет
    base = None if fresh else load(home).astype(np.float32)
    old = [] if fresh else [r for r in land["roads"] if r not in land["new_roads"]]
    seen = [hx(land["road"])] if fresh else []
    for road in old:
        for (x0, y0), (x1, y1) in zip(road, road[1:]):
            for t in np.linspace(0.1, 0.9, 12):
                x, y = int(x0 + (x1 - x0) * t), int(y0 + (y1 - y0) * t)
                if 3 < x < base.shape[1] - 3 and 3 < y < base.shape[0] - 3:
                    c = np.median(base[y - 3:y + 4, x - 3:x + 4].reshape(-1, 3), 0)
                    if c[0] > c[2] * 1.15 and c[0] > c[1]:       # только земля: не мост и не плиты
                        seen.append(c)
    rng = np.random.default_rng(5)
    out = img.astype(np.float32)
    Y, X = np.mgrid[0:out.shape[0], 0:out.shape[1]]
    keep = np.zeros(out.shape[:2], bool)                         # площади и мосты остаются поверх дороги
    for x, y, w, h in land.get("decks", []):
        keep[y:y + h, x:x + w] = True
    for x, y, rx, ry in land.get("plazas", []):
        keep |= np.hypot((X - x) / rx, (Y - y) / ry) < 1
    blue = (out[..., 2] > out[..., 0] + 24) & (out[..., 2] > out[..., 1] + 6)
    alien = keep.copy()                                          # камень, доски и вода с каймой: их не берём вместо травы
    for dy in range(-6, 7, 3):
        for dx in range(-6, 7, 3):
            alien |= np.roll(blue | keep, (dy, dx), (0, 1))
    was = out[keep].copy()
    if home == "burnt":                                          # кривые тропы и круглая площадь уходят под золу: улицы кладёт finish.py
        gone = np.minimum.reduce([dist(*out.shape[:2], r) for r in OLD_BURNT]) < 30
        gone |= np.hypot((X - 1001) / 168, (Y - 371) / 148) + (noise(rng, *out.shape[:2], 20) - 0.5) * 0.1 < 1
        out[gone] = quilt(base[40:235, 640:830], *out.shape[:2], rng)[gone]
        pave(out, land["new_roads"], rng, np.median(seen, 0), ROAD[home], alien)
    else:
        if old:
            wipe(out, old, ROAD[home] + 9, blue | keep, alien)
        pave(out, land["roads"], rng, np.median(seen, 0), ROAD[home], alien)
    out[keep] = was
    bridges(out, land.get("bridges", []), rng)
    return out.clip(0, 255).astype(np.uint8)


def shared(rid):
    """Общие стороны: [сторона, от, до] в мировых координатах."""
    x, y, w, h = RECTS[rid]
    out = []
    for other, (a, b, c, d) in RECTS.items():
        if other == rid or HOME[other] != HOME[rid]:
            continue
        if a + c == x or x + w == a:
            lo, hi = max(y, b), min(y + h, b + d)
            if hi > lo:
                out.append(("left" if a + c == x else "right", lo, hi))
        if b + d == y or y + h == b:
            lo, hi = max(x, a), min(x + w, a + c)
            if hi > lo:
                out.append(("top" if b + d == y else "bottom", lo, hi))
    return out


CRAGS = {"meadow": ((1325, 540, 1600, 890), (1130, 560, 1310, 700)), "forest": ((1465, 800, 1800, 1300), (1440, 640, 1640, 800))}


def bare(rid, img):
    """Старые скалы на исходном рисунке зарастают травой: новые стоят иначе, и старые торчали бы из-под них."""
    if rid == "burnt":                                           # рисунок темнел к правому краю — на стыке с садом был виден шов
        calm = np.concatenate([img[60:170], img[590:640]]).astype(np.float32).mean((0, 2))
        calm = np.convolve(np.pad(calm, 12, "edge"), np.ones(25) / 25, "valid")
        k = np.ones(img.shape[1], np.float32)
        k[1060:] = (calm[900:1060].mean() / calm[1060:]).clip(1, 2.2)
        return (img * k[None, :, None]).clip(0, 255).astype(np.uint8)
    if rid not in CRAGS:
        return img
    (x0, y0, x1, y1), (a, b, c, d) = CRAGS[rid]
    part = img[y0:y1, x0:x1].astype(np.float32)
    m = part[..., 1] < part[..., 0] * 1.1
    near = sum(np.roll(m, (j, i), (0, 1)).astype(int) for j in range(-3, 4) for i in range(-3, 4))
    core = near > 24                                             # камень сплошной, а не цветок или камешек
    for _ in range(3):
        core = core | np.roll(core, 4, 0) | np.roll(core, -4, 0) | np.roll(core, 4, 1) | np.roll(core, -4, 1)
    grass = quilt(img[b:d, a:c], y1 - y0, x1 - x0, np.random.default_rng(77))
    part[core] = grass[core]
    out = img.copy()
    out[y0:y1, x0:x1] = part.astype(np.uint8)
    return ponds(out) if rid == "meadow" else out


BOG = (225, 80, 825, 485)                                       # тот же прямоугольник: "redrawn" в layouts.py и BOG в new_lands.gd


def ponds(img):
    """Слизневая топь: вместо квадратных и подковообразных луж озерца, как их оставляет стоячая вода."""
    x0, y0, x1, y1 = BOG
    rng = np.random.default_rng(88)
    wet = tiled(img[780:880, 1090:1240], y1 - y0, x1 - x0)
    part = quilt(img[560:700, 860:1100], y1 - y0, x1 - x0, rng).astype(np.uint8)
    Y, X = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    for cx, cy, rx, ry in [(330, 215, 92, 42), (470, 300, 58, 36), (350, 385, 78, 36), (670, 290, 108, 60), (560, 165, 50, 24), (750, 180, 38, 20), (590, 430, 84, 30)]:
        f = np.hypot((X - cx) / rx, (Y - cy) / ry) + (noise(rng, y1 - y0, x1 - x0, 44) - 0.5) * 0.45
        part[f < 1] = wet[f < 1]
    out = img.copy()
    out[y0:y1, x0:x1] = part
    return out


def joined(specs, only=()):
    """Локации целиком, края частей перемешаны: id -> картинка."""
    W, H = ATLAS["size"]
    canvas = np.zeros((H, W, 3), np.uint8)
    owner = np.full((H, W), -1, np.int8)
    ids = [k for k in RECTS if not only or HOME[k] in only]        # чужие земли на швы этой не влияют
    for i, rid in enumerate(ids):
        x, y, w, h = RECTS[rid]
        if rid in NEW:
            img = synth(rid, specs[rid])
        else:
            img = bare(rid, load(rid))
        canvas[y:y + h, x:x + w] = img[:h, :w]
        owner[y:y + h, x:x + w] = i
    rng = np.random.default_rng(404)
    was, tall = SEAMS_WIDE, SEAMS_TALL                                             # ширина мира, при которой сшивали старые земли: стыки остаются теми же
    wx = ((noise(rng, tall, was, 58) - 0.5) * 96 + (noise(rng, tall, was, 13) - 0.5) * 30).astype(np.int32)
    wy = ((noise(rng, tall, was, 58) - 0.5) * 96 + (noise(rng, tall, was, 13) - 0.5) * 30).astype(np.int32)
    wx, wy = (np.pad(v, ((0, max(0, H - tall)), (0, max(0, W - was)))) for v in (wx, wy))
    sides = {rid: shared(rid) for rid in ids}
    out = {}
    for i, rid in enumerate(ids):
        x, y, w, h = RECTS[rid]
        img = canvas[y:y + h, x:x + w].copy()
        Y, X = np.mgrid[y:y + h, x:x + w]
        near = np.zeros((h, w), bool)
        for side, lo, hi in sides[rid]:
            d = {"left": X - x, "right": x + w - 1 - X, "top": Y - y, "bottom": y + h - 1 - Y}[side]
            along = Y if side in ("left", "right") else X
            near |= (d < BAND) & (along >= lo - 20) & (along < hi + 20)
        ys, xs = Y[near], X[near]
        k = 0.4 if HOME[rid] == "burnt" else 1.0            # у квартала двор стоит у самого края
        own = owner[(ys + (wy[ys, xs] * k).astype(int)).clip(0, H - 1), (xs + (wx[ys, xs] * k).astype(int)).clip(0, W - 1)]
        own = np.where(own < 0, i, own)
        col = img[near]
        for j, other in enumerate(ids):
            m = own == j
            if not m.any():
                continue
            a, b, c, d = RECTS[other]
            skip = 4 if other == "burnt" else SKIP
            px, py = xs[m].astype(int), ys[m].astype(int)
            for side, lo, hi in sides[other]:
                if side in ("left", "right"):
                    e = px - a if side == "left" else a + c - 1 - px
                    fix = (e < skip) & (py >= lo - 20) & (py < hi + 20)
                    e = np.where(fix, 2 * skip - e, e)
                    px = a + e if side == "left" else a + c - 1 - e
                else:
                    e = py - b if side == "top" else b + d - 1 - py
                    fix = (e < skip) & (px >= lo - 20) & (px < hi + 20)
                    e = np.where(fix, 2 * skip - e, e)
                    py = b + e if side == "top" else b + d - 1 - e
            col[m] = canvas[py.clip(b, b + d - 1), px.clip(a, a + c - 1)]
        img[near] = col
        out[rid] = img
    whole = {}
    for home in dict.fromkeys(HOME[k] for k in ids):
        parts = [k for k in ids if HOME[k] == home]
        x0, y0 = min(RECTS[k][0] for k in parts), min(RECTS[k][1] for k in parts)
        x1, y1 = max(RECTS[k][0] + RECTS[k][2] for k in parts), max(RECTS[k][1] + RECTS[k][3] for k in parts)
        img = np.zeros((y1 - y0, x1 - x0, 3), np.uint8)
        for k in parts:
            x, y, w, h = RECTS[k]
            img[y - y0:y - y0 + h, x - x0:x - x0 + w] = out[k]
        whole[home] = img
    return whole


def water_mask(lands, only=()):
    """Маска воды всей карты: старая, разложенная по новым местам, и вода новых земель.
    lands: id -> вода локации; only — пересобраны не все локации, остальная маска берётся готовой."""
    W, H = ATLAS["size"]
    path = HERE / "base" / "water_mask.png"
    old = np.array(Image.open(path).convert("L"))
    out = np.zeros((H, W), np.uint8)
    if only:
        made = np.array(Image.open(WORLD / "water_mask.png").convert("L"))
        out[:made.shape[0], :made.shape[1]] = made[:H, :W]
    for part, spec in ATLAS["parts"].items():
        x, y, w, h = spec["rect"]
        if only and spec["in"] not in only:
            continue
        if spec["in"] == "town":                                 # река проходит через обе половины города
            import town_plan
            town = town_plan.water() & ~town_plan.crossing((town_plan.SIZE[1], town_plan.SIZE[0]), True)
            town_plan.save_banks(town_plan.water())
            out[y:y + h, x:x + w] = town[:h, x - town_plan.O:x - town_plan.O + w] * 255
            continue
        if "old" in spec:
            a, b = spec["old"]
            got = old[b:b + h, a:a + w]
            out[y:y + got.shape[0], x:x + got.shape[1]] = got
            if part == "meadow" and part in lands:               # озерца топи нарисованы заново (ponds)
                a, b, c, d = BOG
                out[y + b:y + d, x + a:x + c] = lands[part][b:d, a:c] * 255
        elif spec["in"] in lands:
            ox, oy = x - RECTS[spec["in"]][0], y - RECTS[spec["in"]][1]
            out[y:y + h, x:x + w] = lands[spec["in"]][oy:oy + h, ox:ox + w] * 255
    return out


def corner(home):
    """Левый верхний угол локации в мире."""
    parts = [RECTS[k] for k in RECTS if HOME[k] == home]
    return min(r[0] for r in parts), min(r[1] for r in parts)

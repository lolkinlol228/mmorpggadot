"""Последний проход по земле: один стиль для всех локаций.

Правило одно: материалы не режутся линией, а перетекают друг в друга несколькими тонами (melt), контуры скруглены,
камень одинаковый на площадях и улицах (cobbles), тень у скал мягкая. Вызывается из terrain.py для каждой локации.
Меняет только цвета: стены, подъёмы и очертания воды для игры остаются прежними."""
import json

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

import farm
import paint
import town_plan
from forms import finish_forms
from atlas import hx, noise

WATER = [hx(c) for c in ("5f8b81", "457883", "37677c", "2d5770", "274b64", "23415a")]   # от берега к глубине
DEPTH = (0, 5, 14, 30, 56, 96)                                                         # глубина каждого тона
DEPTH_STEP = 2            # единиц маски на пиксель глубины: их читает shaders/water.gdshader
BANKS = {"sand": ("6b634a", "86795a", "978a68"), "mud": ("403d32", "524a3b", "5f5544"), "cold": ("505a5c", "656e70", "798181")}   # мокрый, основа, свет
STYLE = {"forest": "mud", "grove": "mud", "swamp": "mud", "highlands": "cold"}
STONE = [hx(c) for c in ("57524f", "645f5b", "6f6963", "7c756d")]      # шов, тень, камень, свет: тёплый, швы неглубокие
# площади [cx, cy, rx, ry] и поля [x, y, w, h], нарисованные на старой земле
PLAZAS = {"sands": [(420, 330, 214, 150)], "arena": [(400, 330, 229, 201)], "burnt": [(1001, 371, 158, 136)], "meadow": [(1330, 251, 103, 88)]}
FIELDS = {"cross": [(116, 716, 254, 100)], "town": [(38, 788, 254, 152), (38, 1000, 254, 152), (2190, 560, 150, 184)], "meadow": [(170, 610, 250, 180)], "tract": [(1690, 690, 254, 152)]}
for _b in json.loads(town_plan.YARDS.read_text())["beds"]:            # грядки во дворах: town_yards.py
    farm.BEDS["town", len(FIELDS["town"])] = [(0, 0, _b[2], _b[3], _b[4])]
    FIELDS["town"].append((_b[0] - town_plan.O, _b[1] - town_plan.O, _b[2], _b[3]))
LEVELS = 6                # тонов в переходе


def blur(img, mask, sigma):
    """Размытие только по своим пикселям: чужой цвет не подмешивается. Заполняет и соседние дыры."""
    w = nd.gaussian_filter(mask.astype(np.float32), sigma, truncate=3)
    out = np.stack([nd.gaussian_filter(img[..., c] * mask, sigma, truncate=3) for c in range(3)], -1)
    return out / np.maximum(w, 1e-5)[..., None], w > 2e-3


def soft(x, lo, hi):
    t = ((x - lo) / (hi - lo)).clip(0, 1)
    return t * t * (3 - 2 * t)


def melt(mask, rng, sigma=3.2, rough=0.16):
    """Доля материала 0..1 ступенями: край скруглён и волнист, без зубцов и одиночных точек."""
    h, w = mask.shape
    m = nd.gaussian_filter(mask.astype(np.float32), sigma) + (noise(rng, h, w, 13) - 0.5) * rough * 2
    return np.rint(soft(m, 0.22, 0.78) * LEVELS) / LEVELS


def lay(img, color, share, ok):
    k = (share * ok)[..., None]
    img[:] = img * (1 - k) + color * k


def stamp(img, ok, rng, count, where, glyph):
    """Мелкий рисунок много раз: glyph — [(dx, dy, множитель цвета)]."""
    h, w = ok.shape
    y, x = rng.integers(6, h - 4, count), rng.integers(4, w - 6, count)
    keep = ok[y, x] & (rng.random(count) < where[y, x])
    y, x = y[keep], x[keep]
    for dx, dy, k in glyph:
        yy, xx = y + dy, x + dx
        fit = ok[yy, xx]
        img[yy[fit], xx[fit]] = (img[yy[fit], xx[fit]] * np.array(k, np.float32)).clip(0, 255)


TUFTS = [["..l....", ".ll..l.", ".ml.ll.", "..mlml.", ".dmmmd.", "..ddd.."],
         [".l...l..", ".ll.ll..", "..mlm.l.", "..mmmll.", ".dmmmm..", "..dddd.."],
         ["...l...", ".l.ll..", ".lmlm.l", "..mmmml", ".dmmmm.", "..ddd.."]]


def tuft(img, ok, x, y, shape, tone):
    """Кустик травы целиком: тёмный низ, светлые кончики. Одиночных точек на земле нет."""
    h, w = len(shape), len(shape[0])
    if not (h <= y < ok.shape[0] - 1 and w <= x < ok.shape[1] - w and ok[y - h:y + 1, x - 1:x + w].all()):
        return
    for j, row in enumerate(shape):
        for i, k in enumerate(row):
            if k != ".":
                img[y - h + 1 + j, x + i] = (tone * {"l": 1.24, "m": 1.06, "d": 0.80}[k]).clip(0, 255)


def grass(img, g, rng, lush):
    """Ровная трава с плавными тёплыми и холодными полянами и редкие кустики, собранные в куртины."""
    h, w = g.shape
    near, _ = blur(img, g, 9)
    wide, _ = blur(img, g, 44)
    base = near * 0.35 + wide * 0.65
    n = noise(rng, h, w, 170) * 0.6 + noise(rng, h, w, 60) * 0.4
    lo, hi = np.quantile(n[g], (0.03, 0.97))
    step = np.rint(((n - lo) / (hi - lo)).clip(0, 1) * 12) / 12 - 0.5
    base *= 1 + (step * lush)[..., None] * np.array([0.30, 0.19, 0.0], np.float32)
    img[g] = base[g]
    inner = nd.binary_erosion(g, iterations=4)
    patch = noise(rng, h, w, 46) * 0.7 + noise(rng, h, w, 18) * 0.3
    for y in range(12, h - 4, 9):
        for x in range(10, w - 12, 12):
            xx, yy = x + int(rng.integers(-4, 5)), y + int(rng.integers(-3, 4))
            v = patch[min(yy, h - 1), min(xx, w - 1)]
            if rng.random() < max(0.0, (v - 0.56) * 4.5) * lush + 0.012:
                tuft(img, inner, xx, yy, TUFTS[int(rng.integers(3))], base[yy, xx])


def trails(img, ground, soil, rng):
    """Голая земля: спокойная внутри, к траве сходит на нет."""
    turf, _ = blur(img, ground, 6)
    dirt, near = blur(img, soil, 5)
    h, w = soil.shape
    worn = 0.95 + np.rint(noise(rng, h, w, 26) * 5) / 5 * 0.11
    img[soil] = (dirt * worn[..., None] * 0.82 + img * 0.18)[soil]
    share = melt(soil, rng, 3.6)
    zone = near & (ground | soil)
    out = zone & ground                                          # чужой тон заходит за границу с обеих сторон
    lay(img, dirt * 0.97, share, out & (share > 0))
    back = zone & soil & (share < 1)
    lay(img, turf, 1 - share, back)


def cobbles(h, w, rng, size=(17, 12)):
    """Окатанный булыжник: камни разной формы, светлее слева сверху, шов без чёрного."""
    cw, ch = size
    gy, gx = np.mgrid[-1:h // ch + 2, -1:w // cw + 2]
    px = (gx + 0.5 + (gy % 2) * 0.5 + (rng.random(gx.shape) - 0.5) * 0.5) * cw
    py = (gy + 0.5 + (rng.random(gx.shape) - 0.5) * 0.45) * ch
    pts = np.stack([px.ravel(), py.ravel() * cw / ch], 1)
    Y, X = np.mgrid[0:h, 0:w]
    d, i = cKDTree(pts).query(np.stack([X.ravel(), Y.ravel() * cw / ch], 1), k=2)
    gap = (d[:, 1] - d[:, 0]).reshape(h, w)
    lit = -((X.ravel() - pts[i[:, 0], 0]) * 0.6 + (Y.ravel() * cw / ch - pts[i[:, 0], 1]) * 0.8).reshape(h, w) / cw
    tone = 2 + (lit > 0.24) - (lit < -0.28) * 1
    tone = np.where(gap < 1.9, 0, tone)
    out = np.array(STONE, np.float32)[tone]
    own = 0.95 + rng.integers(0, 4, len(pts))[i[:, 0]].reshape(h, w) * 0.032
    out *= np.where(tone == 0, 1, own)[..., None]
    return out, tone == 0


def setts(h, w, rng):
    """Уличная плита: тёсаные бруски рядами вразбежку, светлее дворового булыжника."""
    tone, own = np.full((h, w), 2), np.ones((h, w), np.float32)
    for r, y in enumerate(range(0, h, 10)):
        x = -int(rng.integers(0, 18))
        while x < w:
            n = int(rng.integers(13, 22)); a, b = max(0, x), max(0, min(w, x + n)); d = int(rng.integers(0, 2))
            own[y:y + 10, a:b] = 1.02 + rng.integers(0, 5) * 0.035
            tone[y:y + 1 + d, a:min(b, x + n - 1)] = 3; tone[y + 9:y + 10, a:b] = 0; tone[y + 8:y + 9, a:b] = 1; tone[y:y + 10, max(0, b - 1):b] = 0
            if x >= 0: tone[y, x:x + 1] = 0                             # скол угла
            x += n
    out = np.array(STONE, np.float32)[np.minimum(tone, len(STONE) - 1)]
    return out * np.where(tone == 0, 1.06, own)[..., None], tone == 0


def paving(img, mask, ground, rng, tint=1.0):
    """Площади и улицы: булыжник, в швах трава, к краю камни тонут в земле."""
    h, w = mask.shape
    mask = nd.binary_fill_holes(nd.binary_closing(mask, iterations=4))
    mask = nd.gaussian_filter(mask.astype(np.float32), 5) > 0.45
    return slabs(img, mask, ground, rng, tint)


def slabs(img, mask, ground, rng, tint=1.0, lay_of=None):
    """Мостовая по готовой форме: булыжник, по краю ровный бордюр."""
    h, w = mask.shape
    if not mask.any():
        return mask
    turf, near = blur(img, ground, 8)
    stone, seam = (lay_of or cobbles)(h, w, rng)
    inner = nd.distance_transform_edt(mask)
    worn = np.rint((noise(rng, h, w, 48) - 0.5) * 8) / 8
    stone *= (tint * (1 + worn * 0.18))[..., None]
    moss = seam & near & (noise(rng, h, w, 30) * 0.8 + 0.5 * np.exp(-inner / 9) > 0.62)
    stone[moss] = (stone * 0.35 + turf * 0.65)[moss]
    img[mask] = stone[mask]
    edge = mask & (inner <= 4)                                   # бордюр: светлые бруски вдоль края, шов внутрь
    Y, X = np.mgrid[0:h, 0:w]
    gy, gx = np.gradient(nd.gaussian_filter(inner, 2))
    along = np.where(np.abs(gx) > np.abs(gy), Y, X)
    bar = np.where(along % 11 == 0, 0.80, 1.0) * np.where(inner <= 1, 0.84, np.where(inner > 3, 0.86, 1.06))
    img[edge] = (np.array(STONE[3], np.float32) * tint * bar[..., None])[edge]
    fall = nd.distance_transform_edt(~mask)                      # трава у бордюра чуть темнее
    lay(img, img * 0.80, np.rint((1 - soft(fall, 0.5, 5)) * 3) / 3, ground & ~mask)
    return mask


def bank(img, water, free, rng, pal):
    """Берег: земля полого сходит к воде и темнеет у кромки."""
    h, w = water.shape
    wet, base, lit = [np.array(hx(c), np.float32) for c in pal]
    d = nd.distance_transform_edt(~water) + (noise(rng, h, w, 15) - 0.5) * 3
    wide = 4 + noise(rng, h, w, 40) * 8
    sand = base + (lit - base) * (np.rint(noise(rng, h, w, 18) * 4) / 4)[..., None]
    sand = sand + (wet - sand) * (np.rint((1 - soft(d, 0.5, 4.5)) * 4) / 4)[..., None]
    share = np.rint((1 - soft(d, wide * 0.45, wide * 1.25)) * LEVELS) / LEVELS
    lay(img, sand, share, free & (share > 0))


def sea(img, water, depth, rng, cold, dim):
    """Вода: у берега светлая, дальше плавно темнеет; рябь короткими штрихами."""
    h, w = water.shape
    k, far = (depth / 12).clip(0, 1), (depth / 45).clip(0, 1)
    d = depth + far * (noise(rng, h, w, 70) - 0.5) * 50 + k * (noise(rng, h, w, 22) - 0.5) * 11
    t = np.rint(np.interp(d, DEPTH, np.arange(len(DEPTH))) * 4) / 4      # между соседними тонами ещё три
    pal = np.array(WATER, np.float32) * (np.array([0.94, 0.97, 1.04]) if cold else 1.0)
    col = np.stack([np.interp(t, np.arange(len(pal)), pal[:, c]) for c in range(3)], -1)
    img[water] = col[water] * dim
    weed = soft(noise(rng, h, w, 20) * 0.75 + noise(rng, h, w, 8) * 0.25, 0.58, 0.72) * soft(depth, 2, 8) * (1 - soft(depth, 16, 30))
    weed = np.rint(weed * 4) / 4
    img[water] *= (1 - weed[..., None] * np.array([0.14, 0.06, 0.12], np.float32))[water]
    calm = ((noise(rng, h, w, 50) - 0.40) * 3).clip(0.03, 0.8)
    pad = water & (depth > 4)
    for size, share in ((4, 0.4), (7, 0.35), (11, 0.25)):
        stamp(img, pad, rng, int(h * w / 170 * share), calm, [(i, 0, (1.11, 1.08, 1.06)) for i in range(min(size, 5))])


def calm(img, mask, keep):
    """Камень скал и ступеней: тот же рисунок, но без чёрных щелей и белых бликов."""
    mid, _ = blur(img, mask, 6)
    out = mid + (img - mid) * keep
    low = 50.0                                                   # самое тёмное поднимаем к общему тону швов
    lum = out.mean(-1, keepdims=True)
    out = np.where(lum < low, out + (low - lum) * 0.55, out)
    img[mask] = out[mask]


def shade(img, solid, free):
    """Мягкая тень под скалой вместо сетки тёмных точек."""
    s = np.zeros(solid.shape, np.float32)
    s[7:, 3:] = solid[:-7, :-3]
    s = nd.gaussian_filter(s, 5)
    k = 1 - np.rint(soft(s, 0.05, 0.9) * 8) / 8 * 0.32
    img[free] *= k[..., None][free]


def whole(water):
    """Без точек суши в пару пикселей посреди воды: острова остаются."""
    land = nd.binary_fill_holes(water) & ~water
    return water | (land & ~nd.binary_opening(land, iterations=6))


def ellipse(shape, e, grow=0):
    Y, X = np.mgrid[0:shape[0], 0:shape[1]]
    return np.hypot((X - e[0]) / (e[2] + grow), (Y - e[1]) / (e[3] + grow)) < 1


def finish(rid, img, water, protect, solid=None):
    """img — готовая земля локации, water — маска воды, protect — камень, доски, ступени, solid — из них скалы."""
    out = img.astype(np.float32).copy()
    rng = np.random.default_rng(sum(map(ord, rid)) * 31)
    style = STYLE.get(rid, "sand")
    water = town_plan.water() if rid == "town" else whole(water)      # река целиком: мосты лягут поверх
    solid = np.zeros_like(water) if solid is None else solid
    plaza = np.zeros_like(water)
    for e in PLAZAS.get(rid, []):
        plaza |= ellipse(water.shape, e, 4)
    if rid in town_plan.STREETS:
        plaza |= town_plan.rounded(town_plan.STREETS[rid], water.shape, 4)
    plaza &= ~solid
    r, g, b = out[..., 0], out[..., 1], out[..., 2]
    glyph = plaza & (b > r + 14) & (b > 100)                      # знак на плитах Круга остаётся
    if rid == "town":
        paved, dirt = town_plan.masks(water.shape)
        stone = (np.abs(r - g) < 12) & (b > g) & (b < g + 22) & (r > 48)
        plaza |= nd.binary_opening(nd.binary_closing(stone, iterations=3), iterations=4)
    free = ~water & ~(protect & ~plaza)
    soil = free & ~plaza & (r > g * 1.07) & (r > b * 1.22)
    soil = nd.binary_opening(nd.binary_closing(soil, iterations=2), iterations=3) & free & ~plaza
    boxes = np.zeros_like(water)
    if rid == "town":                                             # прежние улицы и тропы уходят под траву
        boxes |= nd.binary_dilation(plaza | soil, iterations=9)
        plaza = np.zeros_like(water)
        free = ~water
    for x, y, w, h in FIELDS.get(rid, []):                        # старое поле с каймой убирается под траву
        boxes[max(0, y - 16):y + h + 16, max(0, x - 16):x + w + 16] = True
    boxes &= free
    soil &= ~boxes
    lawn = free & ~soil & ~plaza & (g > r * 1.03) & (g > b)
    lawn = nd.binary_closing(lawn, iterations=1) & free & ~soil & ~plaza
    if boxes.any():
        lawn &= ~boxes
        turf, near = blur(out, lawn, 14)
        out[boxes] = np.where(near[..., None], turf, out[lawn].mean(0))[boxes]
        lawn |= boxes
    if lawn.mean() > 0.04:                                        # старые цветы и травинки в пару точек уходят под траву
        spot = free & ~soil & ~plaza & ~lawn
        ids, count = nd.label(spot, np.ones((3, 3)))
        tiny = (np.bincount(ids.ravel(), minlength=count + 1) < 26)[ids] & spot & nd.binary_dilation(lawn, iterations=2)
        turf, near = blur(out, lawn, 5)
        out[tiny & near] = turf[tiny & near]
        lawn |= tiny & near
    rest = free & ~soil & ~plaza & ~lawn                          # зола, щебень, камень пещеры
    snow = rest & (out.min(-1) > 120)
    ash = nd.binary_opening(rest & ~snow, iterations=1)
    line = rest & ~ash & (out.max(-1) < 60) & nd.binary_dilation(soil, iterations=5)     # остатки чёрного контура у троп
    if line.any() and (ash | lawn).any():
        fill, near = blur(out, ash | lawn, 4)
        line &= near
        out[line] = fill[line]
        ash |= line
    if ash.any():
        flat, _ = blur(out, ash, 6.0 if style == "cold" else 4.0)
        out[ash] = (flat * 0.78 + out * 0.22)[ash]
    if lawn.mean() > 0.04:
        grass(out, lawn, rng, {"grove": 1.1, "highlands": 0.7, "burnt": 0.6}.get(rid, 1.0))
        if ash.mean() > 0.04:                                     # трава и зола или щебень тоже без границы
            gray, near = blur(out, ash, 4)
            share = melt(ash, rng, 4.5)
            green, by = blur(out, lawn, 4)
            lay(out, gray, share, lawn & near)
            lay(out, green, 1 - share, ash & by)
    if snow.any():                                                # снег ложится мягкими пятнами
        snow = nd.binary_closing(snow, iterations=2) & (lawn | ash | snow)
        white, near = blur(out, snow & (out.min(-1) > 120), 14)
        under, _ = blur(out, lawn | ash, 5)
        share = melt(snow, rng, 1.8, 0.1)
        out[snow] = under[snow]
        lay(out, white, share * 0.8, near & (lawn | ash | snow))
    ground = lawn | ash | snow
    if rid == "town":
        soil = dirt & ~water
        Y = np.arange(out.shape[0])[:, None, None]
        clay = np.array([112, 88, 64]) + (np.array([84, 78, 80]) - np.array([112, 88, 64])) * soft(Y, town_plan.ASH_FROM, 1390)
        out[soil] = np.broadcast_to(clay, out.shape)[soil]
        ground &= ~soil
    if soil.any():
        trails(out, ground, soil, rng)
    street = np.zeros_like(water)
    if rid == "burnt":                                            # остатки мостовой на улицах квартала
        near = nd.distance_transform_edt(nd.distance_transform_edt(~soil) < 26) > 26     # пробелы между кусками одной улицы
        pale = nd.gaussian_filter(img.mean(-1).astype(np.float32), 2) > 64
        street = nd.gaussian_filter(nd.binary_opening(near & ~soil & pale, iterations=4).astype(np.float32), 2.5) > 0.42
        street &= ground | soil
    paint.ground(out, rid, lawn & ~soil, soil, ash & ~soil, snow & ~soil, np.random.default_rng(sum(map(ord, rid)) * 17))
    if street.any():
        stone = cobbles(*street.shape, rng, (13, 9))[0] * 0.80
        out[street] = stone[street]
        out[street & ~np.roll(street, 1, 0)] *= 0.70
    for i, box in enumerate(FIELDS.get(rid, [])):
        farm.field(out, (rid, i), box, rng, melt, lay)
    if rid == "town":
        slabs(out, paved, ground & ~paved, rng, 0.9)
        x, y, w, h = town_plan.STONE_BRIDGE; road = town_plan.streets(water.shape)[0] & paved
        road[y - town_plan.O:y - town_plan.O + h, x - town_plan.O:x - town_plan.O + w] = True
        slabs(out, road, paved & ~road, rng, 1.06, setts)
        x, y, w, h = town_plan.STONE_BRIDGE
        deck = out[y - town_plan.O:y - town_plan.O + h, x - town_plan.O:x - town_plan.O + w].clip(0, 255).astype(np.uint8)
    if plaza.any():
        mark = glyph.copy()
        paving(out, plaza, ground | soil, rng, 0.86 if rid == "burnt" else 1.0)
        if mark.any():
            line = np.rint(nd.gaussian_filter(mark.astype(np.float32), 1.4) * 5) / 5
            lay(out, np.array(hx("8d82ad"), np.float32), (line * 0.95).clip(0, 0.8), plaza)
    if water.any():
        depth = nd.distance_transform_edt(water)
        bank(out, water, free & ~plaza & ~(paved if rid == "town" else plaza), rng, BANKS[style])
        sea(out, water, depth, rng, style == "cold", {"grove": 0.78, "swamp": 0.56, "forest": 0.88, "highlands": 0.92}.get(rid, 1.0))
    if solid.any():
        shade(out, solid, ~solid & ~water)
    hard = protect & ~plaza
    if hard.any():
        calm(out, hard, 0.72)
    out = out.clip(0, 255).astype(np.uint8)
    return town_plan.crossings(out, town_plan.water(), deck) if rid == "town" else finish_forms(rid, out)        # город целиком по плану town_plan.py


def mask(water):
    """Маска воды для игры: 0 — суша, от 140 — вода, дальше глубина. Порог игры (половина) прежний."""
    water = whole(water)
    d = nd.distance_transform_edt(water)
    return np.where(water, 140 + np.minimum(d * DEPTH_STEP, 115), 0).astype(np.uint8)

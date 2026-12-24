"""План Пепельного Брода: река, два моста, прямые мощёные улицы. Мировые координаты.
Город вырос у брода, по обе стороны реки, и обнесён общей стеной. Все улицы внутри стен — камень одной кладки: главные шире,
переулки уже, каждая ведёт от ворот, моста или площади к другой улице. На улицах (PAVED, BLOBS) ничего не стоит. Земля начинается только за воротами.
Дома и предметы стоят в scripts/town_plan.gd, отсюда их читает и этот файл: от каждой двери к улице идёт мощёная дорожка."""
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from atlas import bend, noise

ROOT = Path(__file__).resolve().parents[2]
O = 10                              # левый верхний угол города в мире
SIZE = (2400, 1410)
# середина реки и полуширина
RIVER = [(1590, -20, 50), (1628, 150, 54), (1596, 300, 50), (1536, 430, 48), (1528, 520, 46), (1560, 640, 54), (1552, 780, 56), (1566, 900, 66), (1580, 1003, 74), (1562, 1110, 62), (1590, 1240, 56), (1640, 1440, 58)]
STONE_BRIDGE = (1484, 974, 192, 60) # каменный мост на месте старого брода: x, y, ширина, высота настила с перилами
BRIDGE = (1466, 498, 126, 44)       # деревянный мост: x, y, ширина, высота
PIERS = [(1590, 748, 46, 18), (1602, 860, 40, 18), (1470, 838, 50, 18)]
# мощёные улицы: точки и ширина
PAVED = [([(880, 262), (880, 870)], 42), ([(880, 1050), (880, 1146)], 36),                                    # Северная: ворота — площадь — Заднетынная
         ([(322, 970), (800, 970)], 42), ([(1040, 1004), (1490, 1004)], 44),                                  # Западная; Мостовая: от торга к каменному мосту
         ([(522, 520), (1480, 520)], 34), ([(522, 520), (522, 970)], 28),                                     # Верхняя; Плотницкая
         ([(522, 785), (880, 785)], 34), ([(718, 785), (718, 970)], 28), ([(1228, 520), (1228, 1004)], 28),   # Кузнечная; Ткацкий; Косая
         ([(1424, 520), (1400, 600), (1400, 790), (1430, 880), (1430, 1004)], 28), ([(1420, 847), (1480, 847)], 20),     # Набережная и сход к причалу
         ([(1344, 1004), (1344, 1192)], 34), ([(1344, 1146), (570, 1146), (510, 1228), (370, 1228)], 26),     # к южным воротам; Заднетынная до конюшни
         ([(1670, 1004), (2150, 1004)], 44), ([(1586, 520), (2110, 520)], 34),                                # за рекой: Мостовая, Верхняя
         ([(1746, 520), (1746, 1004)], 28), ([(1746, 690), (2110, 690)], 28), ([(2110, 520), (2110, 1004)], 28),     # Рыбацкая, Средняя, Застенный
         ([(1890, 1004), (1890, 1220), (1700, 1220)], 26), ([(1746, 758), (1626, 758)], 20), ([(1746, 869), (1632, 869)], 20)]
BLOBS = [[(776, 900), (826, 850), (1010, 850), (1060, 900), (1060, 1030), (1010, 1080), (826, 1080), (776, 1030)],     # площадь
         [(1030, 894), (1196, 894), (1196, 1020), (1030, 1020)], [(1040, 1010), (1140, 1010), (1140, 1112), (1040, 1112)],     # торг
         [(596, 740), (736, 740), (736, 800), (596, 800)], [(600, 922), (706, 922), (706, 980), (600, 980)]]     # кузница, станок
# за воротами дорога земляная
DIRT = [([(0, 976), (180, 970), (324, 970)], 28), ([(880, -10), (880, 275)], 28), ([(2140, 1004), (2300, 1012), (2430, 1010)], 28),
        ([(147, 768), (150, 778), (178, 796), (175, 880), (174, 966)], 13),                                   # к дому Пахома, между грядками
        ([(1344, 1180), (1352, 1290), (1353, 1440)], 28), ([(1346, 1238), (1200, 1236), (1060, 1240), (960, 1246)], 14),     # к Сгоревшему кварталу, к пруду
        ([(2196, 1004), (2174, 900), (2174, 610)], 16)]                                                       # к заречному полю
WORK = [(352, 654, 156, 60), (1184, 404, 158, 80)]                                                            # двор плотника, двор стражи
STREETS = {"cross": [(486, 360, 308, 214),                                              # площадь с весами
                     (300, 446, 200, 44), (780, 446, 200, 44), (618, 214, 44, 160), (618, 560, 44, 170)]}   # улицы к четырём дорогам
ASH_FROM = 1230                     # ниже южная дорога сереет: впереди Сгоревший квартал
POND = (1043, 1304, 124, 50)        # старица: здесь река шла раньше
# ширина дома и дверь от его середины; новые дома считает art/buildings/homes.py
HOMES = {k: (v["w"], v["door"]) for k, v in json.loads((ROOT / "assets/custom/town_homes.json").read_text()).items() if k not in ("forge", "house")}


YARDS = ROOT / "assets/custom/world/town_yards.json"


def rounded(rects, shape, sigma):
    """Прямоугольники сливаются в одну дорогу, углы скругляются и снаружи, и внутри."""
    pad = 24
    m = np.zeros((shape[0] + pad * 2, shape[1] + pad * 2), np.float32)
    for x, y, w, h in rects:
        m[max(0, y + pad):y + h + pad, max(0, x + pad):x + w + pad] = 1
    return nd.gaussian_filter(m, sigma)[pad:-pad, pad:-pad] > 0.5


def _draw(shape, lines, blobs=(), discs=()):
    im = Image.new("L", (shape[1], shape[0]))
    d = ImageDraw.Draw(im)
    for pts, wide in lines:
        pts = [(float(p[0]) - O, float(p[1]) - O) for p in bend(pts)]
        d.line(pts, fill=255, width=wide)
        for x, y in pts:
            d.ellipse((x - wide / 2, y - wide / 2, x + wide / 2, y + wide / 2), fill=255)
    for b in blobs:
        d.polygon([(float(x) - O, float(y) - O) for x, y in bend(b + [b[0]], 2)], fill=255)
    for x, y, rx, ry in discs:
        d.ellipse((x - O - rx, y - O - ry, x - O + rx, y - O + ry), fill=255)
    return np.array(im) > 0


def soften(m, sigma, wobble, seed):
    """Край дороги неровный: где шире, где уже."""
    n = noise(np.random.default_rng(seed), *m.shape, 26) - 0.5
    return nd.gaussian_filter(m.astype(np.float32), sigma) > 0.5 + n * wobble


def homes():
    """Дома из scripts/town_plan.gd: вид, x, y."""
    text = (ROOT / "scripts/town_plan.gd").read_text(encoding="utf8")
    return [(k, int(x), int(y)) for k, x, y in re.findall(r'\["(\w+)", (-?\d+), (-?\d+)\]', text) if k in HOMES]


def streets(shape):
    """Улицы без дворов: на них ничего не должно стоять."""
    sharp = lambda lines, blobs: nd.gaussian_filter(_draw(shape, lines, blobs).astype(np.float32), 3) > 0.5
    return sharp(PAVED, BLOBS), soften(_draw(shape, DIRT), 4, 0.45, 72)


def trails(paved, dirt):
    """От каждой двери: вытоптанный двор и тропа к ближней улице."""
    shape = paved.shape
    road = paved | dirt
    near = nd.distance_transform_edt(~road, return_distances=False, return_indices=True)
    extra = json.loads(YARDS.read_text()) if YARDS.exists() else {"trails": []}
    yards, paths, doors = [(x + w / 2, y + h / 2, w * 0.56, h * 0.6) for x, y, w, h in WORK], [], []
    for k, x, y in homes():                                       # от двери прямая дорожка к ближней улице
        w, door = HOMES[k]
        a = (x + door, y + 8)
        j, i = (int(v) for v in near[:, min(a[1] - O + 14, shape[0] - 1), a[0] - O])
        if 12 < np.hypot(i + O - a[0], j + O - a[1]) < 110:
            end = (i + O, j + O)
            doors.append(([a, end] if min(abs(end[0] - a[0]), abs(end[1] - a[1])) < 12 else [a, (a[0], end[1]), end] if end[1] > a[1] + 12 else [a, (a[0], a[1] + 10), (end[0], a[1] + 10), end], 16))
        else: doors.append(([a, (a[0], a[1] + 6)], 20))
    return yards, [([tuple(p) for p in t], 9) for t in extra["trails"]], doors


# всё внутри стен до самой воды замощено; земля остаётся только под зеленью и на дворе стражи
INSIDE = [[(330, 468), (560, 468), (560, 268), (1640, 268), (1640, 1180), (766, 1180), (766, 1246), (330, 1246)], [(1560, 268), (2146, 268), (2146, 1260), (1560, 1260)]]
YARD = (1186, 420, 154, 66)         # чучела стоят на утоптанной земле
GREEN = {"oak": (17, 11), "apple": (17, 11), "birch": (17, 11), "pine": (15, 10), "pine_big": (18, 11), "pine_small": (13, 9), "herb": (9, 7)}     # клумба под деревом: полуширина, полувысота


def greens(shape):
    """Огороды, ягодники, клумбы под деревьями: ровные участки с бордюром посреди мостовой."""
    im = Image.new("L", (shape[1], shape[0])); d = ImageDraw.Draw(im)
    box = lambda x, y, w, h: d.rounded_rectangle((x - O, y - O, x - O + w, y - O + h), 5, fill=255)
    for x, y, w, h in [(594, 288, 192, 106), (960, 288, 192, 106), (400, 522, 134, 46), (338, 494, 62, 42)]: box(x, y, w, h)     # общие огороды у северной стены, сад
    if YARDS.exists():
        for x, y, w, h, crop in json.loads(YARDS.read_text()).get("beds", []): box(x - 5, y - 3, w + 10, h + 8) if crop == "bare" else box(x - 9, y - 8, w + 18, h + 18)
    text = (ROOT / "scripts/town_plan.gd").read_text(encoding="utf8")
    trees = re.findall(r'\["(\w+)", (-?\d+), (-?\d+)\]', text) + (json.loads(YARDS.read_text()).get("props", []) if YARDS.exists() else [])
    for k, x, y in trees:
        if k in GREEN: a, b = GREEN[k]; box(int(x) - a, int(y) - b, a * 2, b * 2 + 3)
    return nd.binary_closing(np.pad(np.array(im) > 0, 12), iterations=8)[12:-12, 12:-12]


def masks(shape):
    paved, dirt = streets(shape)
    im = Image.new("L", (shape[1], shape[0])); d = ImageDraw.Draw(im)
    for p in INSIDE: d.polygon([(x - O, y - O) for x, y in p], fill=255)
    x, y, w, h = YARD
    d.rounded_rectangle((x - O, y - O, x - O + w, y - O + h), 8, fill=0)
    inside = np.array(im) > 0
    dirt |= soften(_draw(shape, trails(paved, dirt)[1]), 3, 0.5, 73)
    dirt[y - O:y - O + h, x - O:x - O + w] = True
    x, y, w, h = STONE_BRIDGE
    paved |= inside & ~greens(shape)
    paved[y - O:y - O + h, x - O:x - O + w] = True                 # настил моста — та же мостовая
    return paved, dirt & ~paved & ~greens(shape)


def water():
    """Река и старица."""
    h, w = SIZE[1], SIZE[0]
    y = np.arange(h) + O
    c = [nd.gaussian_filter1d(np.interp(np.arange(-60, h + 80), [p[1] for p in RIVER], [p[i] for p in RIVER]), 26)[60 + O:60 + O + h] for i in (0, 2)]
    n = noise(np.random.default_rng(74), h, w, 40) - 0.5
    X = np.arange(w)[None] + O
    Y = y[:, None]
    pond = np.hypot((X - POND[0]) / POND[2], (Y - POND[1]) / POND[3]) + n * 0.12 < 1
    return (np.abs(X - c[0][:, None]) + n * 12 < c[1][:, None]) | pond


def crossing(shape, look=False):
    """Где по воде ходят: мосты и причалы; look — всё, что закрывает воду от глаз: с перилами и лицом моста."""
    m = np.zeros(shape, bool)
    x, y, w, h = STONE_BRIDGE
    for x, y, w, h in [(x, y - 16, w, h + 46) if look else (x, y + 4, w, h - 10), BRIDGE] + PIERS:
        m[y - O:y - O + h, x - O:x - O + w] = True
    return m


def save_banks(mask):
    """Вода, в которую не войти: полосы [x, y, ширина, высота] для scripts/town_plan.gd."""
    shut = nd.binary_erosion(mask, iterations=3) & ~crossing(mask.shape)
    out, step = [], 8
    for y in range(0, mask.shape[0], step):
        row = np.concatenate([[False], shut[y:y + step].mean(0) > 0.5, [False]])
        cut = np.flatnonzero(row[1:] != row[:-1])
        out += [[int(a) + O, y + O, int(b - a), step] for a, b in zip(cut[::2], cut[1::2]) if b - a > 3]
    (ROOT / "assets/custom/world/town_river.json").write_text(json.dumps(out, separators=(",", ":")))


def planks(img, x, y, w, h, along):
    """Настил: доски поперёк хода, по краям брус; под настилом тень на воде."""
    x, y = x - O, y - O
    img[y + h:y + h + 7, x + 3:x + w] = (img[y + h:y + h + 7, x + 3:x + w] * 0.6).astype(np.uint8)
    rng = np.random.default_rng(x)
    for q in range(0, w if along else h, 7):
        tone = np.array([(98, 75, 54), (108, 82, 59), (88, 68, 51), (102, 80, 62)][rng.integers(4)])
        a = img[y:y + h, x + q:min(x + q + 7, x + w)] if along else img[y + q:min(y + q + 7, y + h), x:x + w]
        a[:] = tone
        b = a if along else a.transpose(1, 0, 2)                    # доска стоймя: щель, светлая кромка, волокна и сучки
        b[:, 0] = (52, 40, 32); b[:, 1:2] = tone + 13
        for _ in range(b.shape[0] // 9):
            t = rng.integers(b.shape[0]); b[t:t + rng.integers(2, 7), min(3 + rng.integers(3), b.shape[1] - 1)] = tone - 14
        if rng.random() < .3: b[:, 1:] = (b[:, 1:] * .88).astype(np.uint8)
    for e in (y, y + h - 4):
        img[e:e + 4, x:x + w] = (84, 63, 45); img[e, x:x + w] = (128, 98, 68); img[e + 3, x:x + w] = (60, 44, 34)
    for q in range(4, w, 24):                                     # сваи
        for e in ([y - 5, y + h - 9] if along else [y + h - 4]):
            img[e:e + 12, x + q:x + q + 5] = (82, 62, 45); img[e:e + 12, x + q] = (128, 98, 68); img[e:e + 2, x + q:x + q + 5] = (128, 98, 68); img[e + 11, x + q:x + q + 5] = (52, 40, 32)


MASON = [(167, 163, 150), (130, 129, 138), (98, 97, 107), (73, 71, 82), (52, 52, 62)]     # тот же камень, что у домов и стены


def masonry(img, x, y, w, h, rng, tone=1):
    """Кладка: ряды по 6, камни разной длины, верхняя кромка светлее."""
    img[y:y + h, x:x + w] = MASON[4]
    for r, yy in enumerate(range(y, y + h, 6)):
        hh, q = min(5, y + h - yy), x - int(rng.integers(0, 8))
        while q < x + w:
            ww = int(rng.integers(9, 15)); a, b = max(q, x), min(q + ww - 1, x + w); t = tone + int(rng.integers(0, 2))
            if b - a > 1:
                img[yy:yy + hh, a:b] = MASON[t]; img[yy, a:b] = MASON[t - 1]
                if hh > 3: img[yy + hh - 1, a + 1:b] = MASON[t + 1]
            q += ww


def stone_bridge(img, mask, deck):
    """Каменный мост на двух опорах: мощёный настил, перила, снизу три арки и тень на воде."""
    x, y, w, h = (v - O * (i < 2) for i, v in enumerate(STONE_BRIDGE))
    rng = np.random.default_rng(77)
    img[y:y + h, x:x + w] = deck
    img[y + 6:y + 10, x:x + w] = (img[y + 6:y + 10, x:x + w] * 0.72).astype(np.uint8)      # тень дальних перил
    wet = np.flatnonzero(mask[y + h + 14]); a, b = int(wet[0]) - 6, int(wet[-1]) + 7       # лицо моста — только над водой
    face, top = 30, y + h
    shade = img[top + face:top + face + 9, a:b]; shade[mask[top + face:top + face + 9, a:b]] = (shade[mask[top + face:top + face + 9, a:b]] * 0.62).astype(np.uint8)
    masonry(img, a, top, b - a, face, rng)
    piers = 3; span = (b - a - 12) / piers
    for k in range(piers):
        cx, half = a + 6 + span * (k + 0.5), span / 2 - 7
        for yy in range(top + 5, top + face):
            t = min(1.0, (yy - top - 5) / 17); r = half * np.sqrt(1 - (1 - t) ** 2)
            l, e = int(cx - r), int(cx + r)
            if e - l < 3: continue
            img[yy, l - 3:e + 3] = MASON[1]; img[yy, l:e] = (24, 40, 56) if yy < top + 19 else (30, 58, 78)      # клинчатая кромка, под сводом темно
        for q in range(int(cx - half) + 6, int(cx + half) - 6, 11): img[top + 24:top + 25, q:q + 5] = (69, 120, 131)
        for m in range(9):                                       # швы между клиньями свода
            f = np.pi * (m + 0.5) / 9; sx, sy = int(cx + (half + 1.5) * np.cos(f)), int(top + 22 - 18 * np.sin(f)); img[sy:sy + 2, sx:sx + 1] = MASON[3]
    for k in range(1, piers):                                    # быки режут течение
        px = int(a + 6 + span * k)
        for r in range(face - 6):
            ww = 7 if r > 5 else 3 + r // 2
            img[top + 8 + r, px - ww:px + ww] = MASON[1 if r % 6 else 3]; img[top + 8 + r, px + 1:px + ww] = MASON[2 if r % 6 else 4]
        img[top + face + 2:top + face + 4, px - 9:px + 9] = (150, 180, 178)
    for yy in (y - 6, y + h - 6):                                # перила между столбами: плита поверху, под ней ряд камня
        masonry(img, x + 12, yy + 5, w - 24, 5, rng, 2)
        img[yy:yy + 5, x + 12:x + w - 12] = MASON[1]; img[yy, x + 12:x + w - 12] = MASON[0]; img[yy + 4, x + 12:x + w - 12] = MASON[3]
        for q in range(x + 26, x + w - 20, 17): img[yy + 1:yy + 4, q] = MASON[2]
        for q in (x, x + w - 16):                                # столб: тёмный край, лицо в два камня, широкая светлая шапка
            img[yy - 9:yy + 17, q:q + 16] = MASON[4]
            img[yy + 2:yy + 8, q + 2:q + 14] = MASON[2]; img[yy + 9:yy + 15, q + 2:q + 8] = MASON[2]; img[yy + 9:yy + 15, q + 9:q + 14] = MASON[1]
            img[yy + 2:yy + 15, q + 13] = MASON[3]; img[yy + 2, q + 2:q + 14] = MASON[3]
            img[yy - 8:yy + 1, q + 1:q + 15] = MASON[1]; img[yy - 8, q + 1:q + 15] = MASON[0]; img[yy - 8:yy, q + 1] = MASON[0]; img[yy - 1:yy + 1, q + 1:q + 15] = MASON[3]
            img[yy - 5:yy - 3, q + 5:q + 9] = MASON[0]


def crossings(img, mask, deck):
    """Мосты и причалы поверх воды."""
    for p in PIERS:
        planks(img, *p, False)
    planks(img, *BRIDGE, True)
    stone_bridge(img, mask, deck)
    return img


def check():
    """Ни один дом не стоит на улице, в воде или на соседе."""
    shape = (SIZE[1], SIZE[0])
    paved, dirt = streets(shape)
    wet, all_, bad = water(), homes(), 0
    boxes = []
    for k, x, y in all_:
        w = HOMES[k][0]
        b = (x - w // 2, y - 30, w, 30)
        s = np.s_[b[1] - O:b[1] - O + 30, b[0] - O:b[0] - O + w]
        why = [n for n, m in (("улица", paved | dirt), ("вода", wet)) if m[s].mean() > 0.04]
        why += [f"сосед {o[0]} {o[1]}" for o in boxes if b[0] < o[1][0] + o[1][2] + 4 and o[1][0] < b[0] + w + 4 and b[1] < o[1][1] + 34 and o[1][1] < b[1] + 34]
        boxes.append(((k, x, y), b))
        if why:
            bad += 1
            print("BAD", k, x, y, why)
    text = (ROOT / "scripts/town_plan.gd").read_text(encoding="utf8")
    for k, x, y in re.findall(r'\["(\w+)", (-?\d+), (-?\d+)\]', text):    # на улицах не стоит ничего
        x, y = int(x), int(y)
        if k in HOMES or not (10 < x < 2400 and 20 < y < 1400): continue
        if k != "boat" and wet[y - O, x - O]: bad += 1; print("BAD в воде", k, x, y)
        if paved[y - 6 - O:y - O, x - 6 - O:x + 6 - O].any() and k not in ("board", "chest", "well", "bench", "stall", "sacks", "cart", "crate", "anvil", "forge", "boat"):
            bad += 1; print("BAD на улице", k, x, y)
    for pts, _ in trails(paved, dirt)[1] + trails(paved, dirt)[2] + DIRT + PAVED:           # забор не перегораживает ни улицу, ни тропу к двери
        for x, y in bend(pts):
            for fx, fy in re.findall(r'"fence_long", (\d+), (\d+)', text):
                if abs(x - int(fx)) < 23 and -7 < y - int(fy) < 5:
                    bad += 1
                    print("BAD забор", fx, fy, "на тропе", pts[0])
                    break
    print(len(all_), "домов, плохо стоят:", bad)
    return bad


if __name__ == "__main__":
    raise SystemExit(check())

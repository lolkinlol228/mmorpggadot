"""План Пепельного Брода: река, брод и мост, кривые улицы, утоптанные дворы. Мировые координаты.
Город вырос у брода: старая часть за стеной на западном берегу, за рекой — посад погорельцев.
Дома и предметы стоят в scripts/town_plan.gd, отсюда их читает и этот файл: у каждой двери вытоптан двор и тропа к улице."""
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
FORD = (976, 1030)                  # полоса брода по высоте
BRIDGE = (1466, 478, 126, 44)       # деревянный мост: x, y, ширина, высота
PIERS = [(1590, 748, 46, 18), (1602, 860, 40, 18), (1470, 838, 50, 18)]
# мощёные улицы: точки и ширина
PAVED = [([(880, 262), (888, 350), (870, 440), (864, 530), (876, 640), (904, 740), (884, 860)], 46),          # Северная: ворота — площадь
         ([(322, 970), (420, 960), (520, 986), (620, 970), (720, 988), (800, 960)], 40),                      # Западная
         ([(1000, 984), (1110, 1016), (1246, 1008), (1370, 1018), (1500, 1002)], 44),                         # к броду
         ([(864, 526), (780, 536), (690, 518), (596, 540)], 34),                                              # Верхняя, запад
         ([(864, 526), (980, 506), (1100, 530), (1220, 514), (1350, 530), (1474, 500)], 36),                  # Верхняя, восток — мост
         ([(604, 776), (690, 786), (780, 772), (898, 780)], 34), ([(716, 784), (700, 870), (722, 980)], 28),  # кузница
         ([(1230, 516), (1262, 620), (1216, 730), (1236, 830), (1176, 930), (1150, 1010)], 28),               # Косая
         ([(884, 1040), (880, 1140)], 34), ([(1660, 1003), (1770, 1018), (1890, 996), (2010, 1014)], 40)]
BLOBS = [[(764, 880), (846, 834), (1000, 846), (1050, 920), (1034, 1040), (960, 1084), (846, 1070), (770, 1012)],     # площадь
         [(1020, 900), (1100, 890), (1190, 910), (1216, 960), (1190, 1020), (1040, 1030)], [(1048, 1026), (1130, 1026), (1136, 1112), (1050, 1112)],     # торг
         [(590, 742), (716, 748), (740, 800), (600, 806)], [(600, 924), (706, 924), (706, 980), (596, 980)]]     # кузница, станок
# немощёные: дороги, переулки, набережная, дворы работ
DIRT = [([(0, 976), (180, 970), (324, 970)], 28), ([(880, -10), (884, 120), (880, 275)], 28), ([(1996, 1012), (2160, 1000), (2300, 1016), (2430, 1010)], 26),
        ([(147, 768), (150, 778), (178, 796), (175, 880), (174, 966)], 13),                                   # к дому Пахома, между грядками
        ([(1344, 1010), (1366, 1090), (1344, 1184), (1352, 1290), (1353, 1440)], 28),                         # к Сгоревшему кварталу
        ([(1332, 1240), (1200, 1236), (1060, 1240), (960, 1246)], 14),                                        # к пруду
        ([(600, 540), (552, 630), (518, 730), (540, 850), (516, 980)], 30),                                   # Плотницкая
        ([(884, 1134), (760, 1138), (640, 1140), (556, 1158), (470, 1228), (380, 1230)], 22), ([(884, 1134), (1010, 1150), (1180, 1142), (1350, 1148)], 20),     # Заднетынная
        ([(1474, 506), (1402, 590), (1376, 690), (1408, 800), (1436, 900), (1446, 1000), (1410, 1090), (1356, 1144)], 26),     # Набережная
        ([(886, 660), (1000, 668), (1060, 662)], 16), ([(1220, 742), (1130, 752), (1070, 746)], 16),
        ([(1586, 500), (1690, 524), (1800, 502), (1930, 530), (2030, 560)], 26), ([(1700, 524), (1752, 640), (1712, 780), (1768, 1010)], 24),     # посад: Мостовая, Рыбацкая
        ([(1746, 650), (1890, 668), (2030, 690), (2106, 820), (2070, 1008)], 20), ([(1890, 1000), (1902, 1110), (1820, 1210), (1700, 1216)], 18),
        ([(1716, 770), (1630, 758)], 16), ([(1730, 880), (1640, 870)], 16), ([(1424, 850), (1476, 847)], 16)]
WORK = [(352, 654, 168, 60), (1184, 404, 158, 96), (1614, 776, 60, 66)]                                       # двор плотника, двор стражи, сети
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
    return soften(_draw(shape, PAVED, BLOBS), 4, 0.25, 71), soften(_draw(shape, DIRT), 4, 0.45, 72)


def trails(paved, dirt):
    """От каждой двери: вытоптанный двор и тропа к ближней улице."""
    shape = paved.shape
    road = paved | dirt
    near = nd.distance_transform_edt(~road, return_distances=False, return_indices=True)
    extra = json.loads(YARDS.read_text()) if YARDS.exists() else {"trails": []}
    yards, paths = [(x + w / 2, y + h / 2, w * 0.56, h * 0.6) for x, y, w, h in WORK], []
    for k, x, y in homes():                                       # вытоптано у двери, оттуда тропа к ближней улице
        w, door = HOMES[k]
        yards.append((x + door * 0.5, y + 5, w * 0.5 + 8, 13))
        a = (x + door, y + 8)
        j, i = (int(v) for v in near[:, min(a[1] - O + 14, shape[0] - 1), a[0] - O])
        if 12 < np.hypot(i + O - a[0], j + O - a[1]) < 110:
            paths.append(([a, (a[0] + (i + O - a[0]) * 0.4, a[1] + (j + O - a[1]) * 0.65), (i + O, j + O)], 12))
    return yards, paths + [([tuple(p) for p in t], 9) for t in extra["trails"]]


def masks(shape):
    paved, dirt = streets(shape)
    yards, paths = trails(paved, dirt)
    dirt |= soften(_draw(shape, paths, (), yards), 3, 0.5, 73)
    return paved, dirt & ~paved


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


def crossing(shape):
    """Где по воде ходят: брод, мост, причалы."""
    m = np.zeros(shape, bool)
    m[FORD[0] - O:FORD[1] - O, 1440 - O:1730 - O] = True
    for x, y, w, h in [BRIDGE] + PIERS:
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


def crossings(img, mask):
    """Брод: мелкая светлая вода и плоские камни, по которым переходят. Поверх — мост и причалы."""
    y0, y1 = FORD[0] - O, FORD[1] - O
    band = np.zeros(mask.shape, bool)
    band[y0:y1] = mask[y0:y1]
    band[:, :1400] = False
    f = img.astype(np.float32)
    shallow = np.array([104, 132, 128]) * (0.94 + noise(np.random.default_rng(75), *mask.shape, 18)[..., None] * 0.12)
    near = np.rint((1 - np.clip(nd.distance_transform_edt(~band) / 14, 0, 1)) * 4)[..., None] / 4 * mask[..., None]
    f = f * (1 - near) + shallow * near
    img[:] = f.clip(0, 255).astype(np.uint8)
    rng = np.random.default_rng(76)
    xs = np.flatnonzero(band[(y0 + y1) // 2])
    for r in range(4):
        x = xs[0] - 10 + (r % 2) * 12
        while x < xs[-1] + 4:
            w, h, yy = int(rng.integers(17, 27)), int(rng.integers(8, 11)), y0 + 3 + r * 13 + int(rng.integers(-1, 2))
            for j in range(h + 3):
                cut = 3 if j in (0, h - 1) else 1 if j in (1, h - 2) else 0
                if j < h:
                    c = (178, 176, 166) if j == 0 else (150, 148, 144) if j < h * 0.6 else (124, 122, 126)
                    img[yy + j, x + cut:x + w - cut] = c
                else:
                    img[yy + j, x + 2:x + w - 2] = (70, 92, 100) if j < h + 2 else (150, 180, 178)
            x += w + int(rng.integers(3, 8))
    for p in PIERS:
        planks(img, *p, False)
    planks(img, *BRIDGE, True)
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
    for pts, _ in trails(paved, dirt)[1] + DIRT + PAVED:           # забор не перегораживает ни улицу, ни тропу к двери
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

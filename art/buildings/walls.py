"""Крепостная стена Пепельного Брода: python art/buildings/walls.py. Вид строго спереди-сверху, чтобы бока шли по карте прямо.
Куски — в assets/custom/props: стена поперёк (north, south), вдоль (west, east), башня и ворота."""
import math
import random
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

import blocks as b
from mine import Pic

b.A = 0.0
b.R["red"] = ["c4574a", "a8413c", "8a3236", "64262e", "3e1a24"]
b.R["gold"] = ["f7d27a", "e0ac4c", "b9813a", "7f562e", "4a3226"]
b.D = np.array([0.0, 1.0, -b.B])
OUT = Path(__file__).resolve().parents[2] / "assets" / "custom" / "props"
SHADE = (8, 10, 20, 95)                 # плотность тени у боковой стены
H = 26                     # высота прохода над землёй
DEEP = 20                  # толщина стены в глубину
R = b.rz


def stone(s):
    return s.rng.choice(["stone", "stone", "stone2"])


def merlon(s, x, y, w, d, z):
    s.box((x, y, z + 4), (w, d, 8), stone(s))
    s.box((x, y, z + 8.6), (w + 1.4, d + 1.4, 1.8), "stone")


def floor(s, x0, x1, y0, y1, z):
    """Плиты прохода: ряды со сдвигом швов."""
    r = s.rng
    y = y0
    odd = 0
    while y < y1 - 0.5:
        d = min(8, y1 - y)
        x = x0 - (5 if odd else 0)
        while x < x1:
            l = r.choice([8, 10, 12])
            a, e = max(x, x0), min(x + l, x1)
            if e - a > 1:
                s.box(((a + e) / 2, y + d / 2, z - 1 + r.choice([0, 0, 0.5])), (e - a - 0.3, d - 0.3, 2), "stone", lift=r.choice([-1, -1, 0]))
            x += l
        y += d
        odd ^= 1


def across(w, seed, h=H, deep=DEEP):
    """Стена поперёк экрана: видны лицо, проход и оба ряда зубцов."""
    s = b.Scene(seed)
    s.box((w / 2, deep / 2 + 1, h / 2), (w, deep - 2, h - 1), "dark")
    s.box((w / 2, -1, 2.5), (w, 3, 5), "stone", lift=1)
    b.wall(s, 0, w, 0, 0, h - 4, "stone", row=5.5, ln=9)
    s.box((w / 2, -1.2, h - 2.4), (w, 3.4, 2.6), "stone2")
    floor(s, 0, w, 2, deep, h + 1)
    n = round(w / 13)
    for i in range(n):
        x = (i + 0.5) * w / n
        merlon(s, x, 1, 7.4, 4, h)
        merlon(s, x, deep - 1, 7.4, 4, h)
    m = round(w / 62)
    for i in range(1, m + 1):                                   # контрфорсы держат стену
        x = i * w / (m + 1)
        for k in range(round(h / 5) - 1):
            s.box((x, -3 + k * 0.6, 3 + k * 5), (8 - k * 0.6, 6 - k * 1.1, 5), stone(s))
    return s


def along(length, seed):
    """Стена вдоль экрана, попиксельно: тёмный ровный проход, по краям парапет с ясными зубцами, на южном торце кладка."""
    w, h = 26, side(length)
    p, r = Pic(w, h), random.Random(seed)
    lit, top, mid, low, gap = [b.hx(c) for c in ("a3a1a8", "85848f", "62616b", "494752", "34343e")]
    moss = [b.hx(c) for c in ("6f8a4c", "50693f")]
    end = h - 4 - H                                             # отсюда вниз — лицо торца
    p.box(1, 6, w - 2, end - 6, low)
    y, odd = 8, 0
    while y < end:                                              # плиты прохода: крупные, шов тонкий
        n = r.randint(11, 16)
        p.box(8, y, 10, 1, gap)
        if odd:
            p.box(13, y, 1, n, gap)
        if r.random() < 0.35:
            p.box(9, y + 2, r.randint(2, 4), 1, mid)
        y, odd = y + n, odd ^ 1
    p.box(7, 6, 2, end - 6, gap)                                # тень левого парапета
    for x in (1, 19):
        p.box(x, 6, 6, end - 6, mid)
        p.box(x, 6, 1, end - 6, top)
        p.box(x + 5, 6, 1, end - 6, gap)
        for y in range(9, end, 9):
            p.box(x + 1, y + (x > 9) * 4, 4, 1, low)
    for y in range(end - 14, 0, -16):                           # зубец: светлый верх, тёмное лицо, тень под ним
        for x in (0, 18):
            p.box(x, y, 8, 7, top); p.box(x, y, 8, 1, lit); p.box(x, y, 1, 7, lit); p.box(x + 7, y + 1, 1, 6, mid)
            p.box(x, y + 7, 8, 4, low); p.box(x, y + 7, 8, 1, mid); p.box(x + 4, y + 8, 1, 3, gap)
            p.box(x, y + 11, 8, 1, gap)
            if r.random() < 0.3:                                # мох шапкой на камне
                k = r.randint(3, 5)
                p.box(x + r.choice([0, 8 - k]), y, k, 2, moss[0]); p.box(x + 1, y + 2, 2, 2, moss[1])
    for _ in range(length // 45):
        y = r.randint(12, max(13, end - 10))
        p.box(r.choice([9, 14]), y, 3, 2, moss[1]); p.dot(11, y - 1, moss[0])
    p.box(1, end, w - 2, H + 3, low); p.box(1, end, w - 2, 2, top)
    y, odd = end + 3, 0
    while y < h - 2:                                            # кладка торца
        for x in range(1 - odd * 4, w - 1, 9):
            p.box(max(1, x), y, min(8, w - 1 - x, x + 8 - max(1, x) if x < 1 else 8), 4, r.choice([mid, mid, top]))
        y, odd = y + 5, odd ^ 1
    p.box(0, h - 1, w, 1, gap)
    img = p.ring()
    dark = Image.new("RGBA", (w + 40, h))
    d = np.zeros((h, w + 40, 4), np.uint8)
    d[12:h - 3, w - 2:w + 12] = SHADE
    for y in range(end - 14, 12, -16):
        d[y:y + 11, w + 12:w + 17] = d[14, w]
    return img, Image.fromarray(d)


def bastion():
    """Низкая открытая башня у боковых проходов: за ней видно, кто идёт в ворота."""
    s = b.Scene(23)
    r = s.rng
    cy, n, top = 18, 18, 30
    s.frustum((0, cy, 0), 16, 15, top, "dark", n)
    for i in range(5):
        q = 18.5 - min(i, 3) * 0.6
        for k in range(n):
            a = 2 * math.pi * (k + (0.5 if i % 2 else 0)) / n
            s.box((q * math.cos(a), cy + q * math.sin(a), i * 5.8 + 2.9), (4 + r.choice([0, 0, 0.6, 1.2]), 2 * q * math.sin(math.pi / n) + 0.5, 5.8), stone(s), R(a))
    s.frustum((0, cy, top - 1), 20, 20, 3.5, "stone2", n)
    s.frustum((0, cy, top + 2), 17, 17, 1, "stone", n)
    for k in range(10):
        a = 2 * math.pi * (k + 0.5) / 10
        s.box((18 * math.cos(a), cy + 18 * math.sin(a), top + 6), (4, 7, 8), stone(s), R(a))
    s.box((0, cy, top + 14), (2, 2, 26), "wood")                # флажок
    s.box((6.5, cy, top + 23), (11, 1, 8), "red")
    s.box((6, cy - 1, top + 23), (3, 1, 3), "gold")
    return s


def tower(seed=17, flag=False):
    """Круглая башня: каменный ствол, бойница, площадка с зубцами и шатёр под черепицей."""
    s = b.Scene(seed)
    r = s.rng
    cy, n, top = 18, 18, 52
    s.frustum((0, cy, 0), 16, 15, top, "dark", n)
    for i in range(9):
        q = 18.5 - min(i, 3) * 0.7
        for k in range(n):
            a = 2 * math.pi * (k + (0.5 if i % 2 else 0)) / n
            s.box((q * math.cos(a), cy + q * math.sin(a), i * 5.8 + 2.9), (4 + r.choice([0, 0, 0.6, 1.2]), 2 * q * math.sin(math.pi / n) + 0.5, 5.8), stone(s), R(a))
    for k in range(12):                                         # выносной пояс на консолях
        a = 2 * math.pi * (k + 0.5) / 12
        s.box((18.5 * math.cos(a), cy + 18.5 * math.sin(a), top - 1), (4, 3, 5), "stone", R(a), lift=1)
    s.frustum((0, cy, top + 1), 21, 21, 4, "stone2", n)
    for k in range(10):
        a = 2 * math.pi * (k + 0.5) / 10
        s.box((19 * math.cos(a), cy + 19 * math.sin(a), top + 9), (4, 7, 9), stone(s), R(a))
    s.frustum((0, cy, top + 4), 14, 14, 13, "dark", n)
    for k in range(8):
        a = 2 * math.pi * (k + 0.5) / 8
        s.box((14 * math.cos(a), cy + 14 * math.sin(a), top + 13), (2.4, 2.6, 16), "wood", R(a))
    for i in range(6):                                          # шатёр
        q = 19 - i * 3.4
        m = 16 if i < 3 else 10
        for k in range(m):
            a = 2 * math.pi * (k + (0.5 if i % 2 else 0)) / m
            s.box((q * math.cos(a), cy + q * math.sin(a), top + 21 + i * 4.6), (6.8, 2 * q * math.sin(math.pi / m) + 0.9, 1.8), r.choice(["tile", "tile", "tile", "roof2"]), R(a) @ b.ry(0.92))
    s.frustum((0, cy, top + 19), 18, 1, 27, "dark", n)
    s.frustum((0, cy, top + 45), 1.6, 0.5, 8, "wood", 8)
    if flag:                                                    # знамя города
        s.box((0, cy - 20, 44), (14, 2, 2), "wood")
        s.box((0, cy - 20, 32), (11, 1.4, 22), "red")
        for x in (-4, 4):
            s.box((x, cy - 20, 20), (3, 1.4, 4), "red")
        s.box((0, cy - 21, 33), (5, 1, 5), "gold", b.ry(math.pi / 4))
    else:
        s.box((0, cy - 18.6, 31), (7, 3, 15), "stone", lift=-1)
        s.box((0, cy - 19.6, 31), (3, 3, 11), "dark")
    return s


def gate():
    """Арка между башнями: под ней проходит дорога, сверху щит города и поднятая решётка."""
    s = b.Scene(31)
    r = s.rng
    w, top = 72, 62
    half, spring = 25, 30
    for sx in (-1, 1):
        x0, x1 = sorted((sx * half, sx * w / 2))
        s.box(((x0 + x1) / 2, 10, top / 2), (x1 - x0, 16, top), "dark")
        b.wall(s, x0, x1, 0, 0, top, "stone", row=5.8, ln=8)
        b.wall(s, 0, 19, sx * half, 0, spring, "stone", face="x", row=5.8, ln=8)
    for i in range(-half, half, 2):                             # тело над аркой
        z = spring + 18 * math.sqrt(max(0, 1 - ((i + 1) / half) ** 2)) + 1
        s.box((i + 1, 10, (z + top) / 2), (2, 18, top - z), "stone", lift=1)
    for z in range(48, top, 6):
        b.wall(s, -half, half, 0, max(z, 49), min(z + 6, top), "stone", row=6, ln=8)
    m = 11
    for k in range(m):                                          # клинчатые камни арки
        a = math.pi * (k + 0.5) / m
        s.box(((half + 2.5) * math.cos(a), -1.5, spring + 20.5 * math.sin(a)), (6.5, 5, 6.4), "stone2" if k % 2 else "stone", b.ry(-a), lift=-1 if k == m // 2 else 0)
    for x in range(-18, 19, 6):                                 # решётка поднята
        z = spring + 18 * math.sqrt(1 - (x / half) ** 2)
        s.box((x, 6, z - 2), (1.6, 1.6, 9), "roof")
    s.box((0, -1.6, top - 1), (w + 2, 4, 3), "stone2")
    floor(s, -w / 2, w / 2, 2, 20, top + 1)
    for i in range(6):
        x = -w / 2 + (i + 0.5) * w / 6
        merlon(s, x, 1, 7.6, 4, top)
        merlon(s, x, 19, 7.6, 4, top)
    return s


# имя: модель, ширина, высота, ноль модели (x, y), мох
LOW = 15                    # южная стена ниже: за ней видны дома и двор


def side(length):
    return length + H + 18


SPEC = {"town_wall_n0": (lambda: across(224, 6), 224, 54, 0, 49, 0.24), "town_wall_nw": (lambda: across(268, 3), 268, 54, 0, 49, 0.2), "town_wall_ne": (lambda: across(606, 8), 606, 54, 0, 49, 0.2),
        "town_wall_sw": (lambda: across(424, 5, LOW, 14), 424, 40, 0, 35, 0.24), "town_wall_s": (lambda: across(544, 7, LOW, 14), 544, 40, 0, 35, 0.24), "town_wall_se": (lambda: across(116, 12, LOW, 14), 116, 40, 0, 35, 0.24),
        "town_wall_w1": (458, 4), "town_wall_w2": (230, 9), "town_wall_w3": (198, 14), "town_wall_e1": (70, 6),
        "town_wall_far_n": (lambda: across(478, 21), 478, 54, 0, 49, 0.2), "town_wall_far_s": (lambda: across(478, 25, LOW, 14), 478, 40, 0, 35, 0.24), "town_wall_far_e1": (684, 11), "town_wall_far_e2": (208, 13),     # за рекой
        "tower": (tower, 48, 118, 24, 114, 0.2), "town_tower_flag": (lambda: tower(29, True), 48, 118, 24, 114, 0.14),
        "town_bastion": (bastion, 48, 84, 24, 80, 0.24), "town_gate": (gate, 78, 90, 39, 86, 0.2)}


def make(name):
    if len(SPEC[name]) == 2:
        return along(*SPEC[name])
    build, w, h, ox, oy, moss = SPEC[name]
    s = build()
    return b.render(s, w, h, ox, oy, moss), b.shadow(s, w + 60, h, ox, oy)


if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    with ProcessPoolExecutor(6) as pool:
        for name, (img, dark) in zip(SPEC, pool.map(make, SPEC)):
            img.save(out / f"{name}.png", optimize=True)
            dark.save(out / f"{name}_shadow.png", optimize=True)

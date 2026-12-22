"""Каменные перегородки шахты, вход в шахту, горелые ели и стог: python art/buildings/mine.py. Размеры прежние, их ждёт игра."""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PROPS, WORLD = ROOT / "assets/custom/props", ROOT / "assets/custom/world"
INK = (24, 20, 28)
ROCK = [(38, 35, 46), (54, 50, 62), (72, 68, 80), (94, 89, 100), (122, 116, 124)]
WOOD = [(48, 32, 30), (78, 52, 40), (112, 76, 50), (146, 104, 66)]
SIZES = [(28, 510), (28, 170), (28, 366), (28, 314), (28, 200), (28, 480)]
FACE = 28                                                   # высота переднего откоса


class Pic:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    def dot(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*c, 255)

    def box(self, x, y, w, h, c):
        self.a[max(0, int(y)):int(y + h), max(0, int(x)):int(x + w)] = (*c, 255)

    def line(self, x0, y0, x1, y1, c, wide=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n):
            t = i / max(1, n - 1)
            for k in range(wide):
                self.dot(round(x0 + (x1 - x0) * t) + k, round(y0 + (y1 - y0) * t), c)

    def rock(self, x, y, w, h, rng, dark=0, pal=ROCK):
        """Глыба со срезанными углами: сверху-слева свет, снизу-справа тень, по краю щель."""
        cut = [rng.randint(1, max(1, min(w, h) // 3)) for _ in range(4)]
        for j in range(h):
            for i in range(w):
                u, v = w - 1 - i, h - 1 - j
                if i + j < cut[0] or u + j < cut[1] or i + v < cut[2] or u + v < cut[3]:
                    continue
                edge = min(i, j, i + j - cut[0], u + j - cut[1])
                low = min(u, v, u + v - cut[3], i + v - cut[2])
                lit = i * 0.5 + j < (w * 0.5 + h) * 0.42
                t = 3 if lit else 2
                if min(edge, low) == 0:
                    t = 4 if lit and low > 0 else 1
                self.dot(x + i, y + j, pal[max(0, t - dark)])
        if w > 8 and h > 7 and rng.random() < 0.5:           # трещина
            cx, cy = x + w // 2, y + h // 2
            self.line(cx, cy, cx + rng.randint(1, 3), cy + 3, pal[max(0, 1 - dark)])

    def ring(self):
        s = self.a[..., 3] > 0
        near = np.zeros_like(s)
        near[1:] |= s[:-1]; near[:-1] |= s[1:]; near[:, 1:] |= s[:, :-1]; near[:, :-1] |= s[:, 1:]
        self.a[near & ~s] = (*INK, 255)
        return Image.fromarray(self.a)


def wall(i):
    """Перегородка сверху: гребень из крупных глыб, справа крутой тёмный бок; на южном торце откос с крепью."""
    w, h = SIZES[i]
    rng = random.Random(70 + i)
    p = Pic(w, h)
    top = h - FACE
    y = 1
    while y < top:                                            # тёмная подложка с неровными краями
        n = rng.randint(4, 8)
        l, r = rng.choice([2, 2, 3]), rng.choice([2, 2, 3])
        p.box(l, y, w - l - r, min(n, top - y), ROCK[0])
        y += n
    y = 1
    while y < top - 3:                                        # глыбы рядами: широкая, две в ряд
        n = min(rng.randint(8, 14), top - y)
        if n < 6:
            p.rock(3, y, 18, n, rng)
            break
        kind = rng.random()
        if kind < 0.35:
            p.rock(2 + rng.randint(0, 1), y, 18 + rng.randint(0, 1), n, rng)
        else:
            a = rng.randint(8, 12)
            p.rock(2, y + rng.randint(0, 1), a, n, rng)
            p.rock(3 + a, y - rng.randint(0, 1), 18 - a, n, rng, 0 if kind < 0.7 else 1)
        p.rock(21, y + rng.randint(-1, 2), 5, n - 1, rng, 2)  # бок в тени
        if rng.random() < 0.13:                               # кристалл или жилка руды
            cx, cy = rng.randint(6, 15), y + n // 2
            for dx, dy, c in ((0, -2, (190, 236, 240)), (0, -1, (120, 200, 216)), (0, 0, (74, 142, 176)), (1, -1, (74, 142, 176)), (1, 0, (44, 92, 128)), (-1, 0, (120, 200, 216))):
                p.dot(cx + dx, cy + dy, c)
        y += n
    p.box(2, top, w - 4, FACE - 1, ROCK[0])                    # торец
    y = top
    while y < h - 2:
        n = min(rng.randint(6, 8), h - 1 - y)
        a = rng.randint(7, 14)
        p.rock(2, y, a, n, rng, 1)
        p.rock(3 + a, y, w - 5 - a, n, rng, 1)
        y += n
    for x in (3, w - 8):                                      # крепь
        p.box(x, top + 3, 5, FACE - 4, WOOD[1]); p.box(x, top + 3, 1, FACE - 4, WOOD[3]); p.box(x + 1, top + 3, 2, FACE - 4, WOOD[2])
        p.box(x, h - 4, 5, 3, WOOD[0])
        for k in (9, 17):
            p.dot(x + 2, top + k, WOOD[1]); p.dot(x + 2, top + k + 1, WOOD[1])
    p.box(1, top, w - 2, 5, WOOD[2]); p.box(1, top, w - 2, 1, WOOD[3]); p.box(1, top + 4, w - 2, 1, WOOD[0])
    for x in (5, w - 6):
        p.dot(x, top + 2, (176, 170, 176))
    return p.ring()


def gate(open_):
    """Вход: груда валунов, брёвна крепи, фонарь; закрытый — залит водой."""
    p = Pic(44, 34)
    rng = random.Random(5)
    pal = [(44, 46, 50), (64, 68, 68), (90, 95, 90), (118, 122, 112), (148, 150, 136)]
    p.box(5, 10, 34, 22, pal[0]); p.box(10, 4, 24, 8, pal[0])
    for x, y, w, h in ((9, 3, 12, 8), (21, 1, 13, 9), (3, 9, 10, 9), (32, 8, 9, 10), (1, 17, 11, 9), (33, 17, 10, 9), (1, 25, 12, 8), (32, 25, 11, 8), (13, 7, 9, 5), (23, 7, 9, 5)):
        p.rock(x, y, w, h, rng, 0, pal)
    for x, y, n in ((10, 3, 6), (24, 1, 7), (4, 9, 5), (35, 8, 4)):      # мох сверху
        for k in range(n):
            p.dot(x + 1 + k, y + 1, (104, 138, 66))
            if k % 3:
                p.dot(x + 1 + k, y + 2, (70, 102, 56))
    p.box(14, 13, 16, 20, (12, 12, 18)); p.box(16, 16, 12, 6, (22, 21, 28))
    if open_:
        for y in range(24, 33, 3):                            # шпалы и рельсы
            p.box(16, y, 12, 1, WOOD[1])
        p.line(18, 23, 17, 32, (150, 148, 156)); p.line(25, 23, 26, 32, (150, 148, 156))
        p.box(20, 14, 3, 1, WOOD[2]); p.box(20, 15, 3, 3, (255, 206, 104)); p.dot(21, 16, (255, 246, 190))
    else:
        p.box(14, 19, 16, 14, (38, 82, 112)); p.box(14, 19, 16, 1, (150, 206, 216)); p.box(17, 23, 5, 1, (78, 138, 164)); p.box(23, 27, 5, 1, (78, 138, 164))
    for x in (12, 29):
        p.box(x, 11, 3, 22, WOOD[1]); p.box(x, 11, 1, 22, WOOD[3]); p.box(x + 1, 11, 1, 22, WOOD[2])
    p.box(9, 9, 26, 4, WOOD[2]); p.box(9, 9, 26, 1, WOOD[3]); p.box(9, 12, 26, 1, WOOD[0])
    for x in (13, 30):
        p.dot(x, 10, (190, 184, 186))
    return p.ring()


def burnt(w, h, seed):
    """Горелая ель: толстый обугленный ствол, обломанные сучья вниз, внизу тлеет."""
    p = Pic(w, h)
    rng = random.Random(seed)
    dark, mid, lit = (34, 28, 34), (56, 46, 50), (94, 82, 82)
    cx, foot, tip = w // 2, h - 4, 3
    for y in range(tip, foot + 1):
        t = (y - tip) / (foot - tip)
        half = 0.4 + t * 2.4 + (max(0, t - 0.9) * 16)
        x0, x1 = round(cx - half), round(cx + half)
        for x in range(x0, x1 + 1):
            p.dot(x, y, lit if x == x0 and t > 0.12 and y % 7 else dark if x >= x1 - (half > 1.6) else mid)
    y, side = tip + 6, 1
    while y < foot - 8:
        t = (y - tip) / (foot - tip)
        n = int(4 + t * 9 + rng.randint(-2, 2))
        drop = rng.randint(1, 3)
        p.line(cx + side, y, cx + side * n, y + drop, mid)
        p.line(cx + side, y + 1, cx + side * (n * 2 // 3), y + 1 + drop * 2 // 3, dark)
        for k in (0.5, 0.9):                                  # мелкие веточки
            bx, by = cx + side * round(n * k), y + round(drop * k)
            p.line(bx, by, bx + side * 2, by + 3, dark)
        side = -side
        y += rng.randint(3, 5)
    for x, dy in ((0, 9), (1, 12), (-1, 5), (0, 17)):          # угольки в трещинах
        p.dot(cx + x, foot - dy, (236, 116, 48)); p.dot(cx + x, foot - dy - 1, (156, 56, 40))
    return p.ring()


def hay():
    """Тюк-рулон на боку: светлый торец завитком, верёвки поперёк."""
    p = Pic(26, 22)
    c = [(104, 70, 38), (150, 106, 48), (196, 148, 64), (228, 188, 92), (250, 222, 136)]
    for y in range(3, 19):
        for x in range(3, 23):
            v = (y - 3) / 15
            if (x < 10 and ((x - 9) / 6.4) ** 2 + ((y - 10.5) / 7.8) ** 2 > 1) or (x > 19 and ((x - 18) / 4.6) ** 2 + ((y - 10.5) / 7.8) ** 2 > 1):
                continue
            t = 4 if v < 0.12 else 3 if v < 0.36 else 2 if v < 0.70 else 1 if v < 0.92 else 0
            if (x * 7 + y * 3) % 11 == 0:
                t = max(0, t - 1)
            if (x * 5 + y * 11) % 17 == 0:
                t = min(4, t + 1)
            p.dot(x, y, c[t])
    for y in range(3, 19):                                    # торец
        for x in range(3, 16):
            d = math.hypot((x - 9) / 6.2, (y - 10.5) / 7.6)
            if d <= 1:
                p.dot(x, y, c[1] if d > 0.88 else c[4] if d > 0.66 else c[2] if d > 0.46 else c[3] if d > 0.2 else c[1])
    for x in (18, 21):
        for y in range(3, 19):
            if p.a[y, x, 3]:
                p.dot(x, y, (120, 74, 48))
    return p.ring()


def main():
    for i in range(6):
        wall(i).save(PROPS / f"mine_wall{i}.png", optimize=True)
    g = Image.new("RGBA", (88, 34))
    g.paste(gate(False), (0, 0)); g.paste(gate(True), (44, 0))
    g.save(WORLD / "mine_gate.png", optimize=True)
    burnt(34, 58, 3).save(PROPS / "pine_burnt.png", optimize=True)
    burnt(34, 46, 8).save(PROPS / "pine_burnt2.png", optimize=True)
    hay().save(PROPS / "haybale.png", optimize=True)


if __name__ == "__main__":
    main()

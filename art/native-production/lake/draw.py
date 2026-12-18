"""Краб и водяная змея Тихого озера: листы в раскладке книги врагов (scripts/sheet_pose.gd).

6 рядов по 8 ячеек, взгляд влево: покой 4, шаг 8, три атаки по 6 (3 замах, 1 удар, 2 возврат),
урон 1 + падение 4. Рисуем прямо на пиксельной сетке: каждая часть — набор клеток своего материала,
свет слева сверху, тёмная обводка по внешнему краю.

    python art/native-production/lake/draw.py            # увеличенный лист в TEMP для проверки
    python art/native-production/lake/draw.py --install  # записать assets/custom/actors/crab.png и water_snake.png
"""
import math
import os
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
OUT = (37, 35, 42, 255)


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# материал: тона от света к тени
MATS = {
    "shell": [hx("9ec0d2"), hx("6f93ad"), hx("50708c"), hx("3a536b")],
    "claw": [hx("b6cfdc"), hx("7ea1b8"), hx("587a93"), hx("405a70")],
    "tip": [hx("3e3f4c"), hx("2f303b"), hx("2f303b"), hx("2f303b")],
    "leg": [hx("7c97aa"), hx("5c7689"), hx("465c6e"), hx("364757")],
    "barn": [hx("e6dcc2"), hx("c3b796"), hx("a3967a"), hx("857a63")],
    "eye": [hx("1d1c22")] * 4,
    "glint": [hx("ffffff")] * 4,
    "skin": [hx("8fd0b4"), hx("5fae95"), hx("3f8a78"), hx("2d6660")],
    "belly": [hx("eef0cf"), hx("d5d8ac"), hx("b5ba8a"), hx("969c70")],
    "fin": [hx("9be3e0"), hx("63bfc4"), hx("3f97a3"), hx("2d6f7e")],
    "mouth": [hx("b2475a")] * 4,
    "water": [hx("d9f2ff"), hx("9ed4f0"), hx("6fb0d8"), hx("6fb0d8")],
    "ink": [OUT] * 4,
}


class Cell:
    """Одна ячейка: части кладутся по порядку, поздняя закрывает раннюю."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.mat = {}          # (x, y) -> материал
        self.tone = {}         # (x, y) -> 0..3

    def put(self, x, y, mat, tone):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.mat[(x, y)] = mat
            self.tone[(x, y)] = max(0, min(3, tone))

    def blob(self, cx, cy, rx, ry, mat, light=True, flat=0, ring=False):
        """Эллипс; тон по положению внутри: светлее слева сверху. ring — своя тёмная обводка поверх соседей."""
        if ring:
            for y in range(int(cy - ry) - 2, int(cy + ry) + 3):
                for x in range(int(cx - rx) - 2, int(cx + rx) + 3):
                    u, v = (x + 0.5 - cx) / (rx + 1.0), (y + 0.5 - cy) / (ry + 1.0)
                    if u * u + v * v <= 1.0:
                        self.put(x, y, "ink", 0)
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                u, v = (x + 0.5 - cx) / max(0.5, rx), (y + 0.5 - cy) / max(0.5, ry)
                d = u * u + v * v
                if d > 1.0:
                    continue
                k = (u * 0.55 + v * 0.85) if light else 0.0
                t = 1 + flat if k < -0.35 else (1 if k < 0.2 else (2 if k < 0.62 else 3))
                if light and u < -0.15 and v < -0.35 and d < 0.7:
                    t = 0
                self.put(x, y, mat, t)

    def line(self, x0, y0, x1, y1, mat, tone=1, width=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
            for dx in range(width):
                for dy in range(width):
                    self.put(int(round(x)) + dx - width // 2, int(round(y)) + dy - width // 2, mat, tone)

    def dot(self, x, y, mat, tone=0):
        self.put(int(round(x)), int(round(y)), mat, tone)

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        px = img.load()
        for (x, y), m in self.mat.items():
            px[x, y] = MATS[m][self.tone[(x, y)]]
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if px[x, y][3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    q = (x + dx, y + dy)
                    if 0 <= q[0] < self.w and 0 <= q[1] < self.h and px[q][3] and self.mat.get(q) != "water":
                        add.append((x, y))
                        break
        for p in add:
            px[p] = OUT
        return img


# ---------------- краб 36×26 ----------------

def crab(pose):
    """pose: bob (тело вниз), lift (большая клешня вверх), reach (клешня вперёд), open (зев клешни 0..2),
    step (фаза ног), shift (тело вбок), guard (клешня перед мордой), flip (перевернулся), pale (урон)."""
    c = Cell(36, 26)
    bob, step, shift = pose.get("bob", 0), pose.get("step", 0.0), pose.get("shift", 0)
    flip = pose.get("flip", 0.0)
    cx, cy = 19 + shift, 14 + bob
    ground = 23
    # ноги: по три с каждой стороны, колено выше панциря, концы на земле
    for side in (-1, 1):
        for i in range(3):
            ph = math.sin(step * math.tau + i * 2.1 + (0 if side < 0 else 1.6))
            root = (cx + side * (3 + i * 2.5), cy + 2)
            knee = (cx + side * (9 + i * 2.2), cy - 2 + i - (1 if ph > 0.3 else 0))
            foot = (cx + side * (12 + i * 1.6) + ph * 1.0, ground - (1 if ph > 0.5 else 0))
            c.line(*root, *knee, "leg", 1 if side < 0 else 2)
            c.line(*knee, *foot, "leg", 2 if side < 0 else 3)
            c.dot(*knee, "leg", 0 if side < 0 else 1)
    # малая клешня справа
    sx, sy = cx + 8, cy + 1
    c.blob(sx + 2, sy - 1, 2.6, 2.0, "claw", ring=True)
    c.dot(sx + 4, sy - 2, "tip")
    # панцирь
    c.blob(cx, cy, 9.5, 5.8, "shell", ring=True)
    for x in range(int(cx - 7), int(cx + 8)):                           # передняя кромка с зубчиками
        c.put(x, int(cy + 4), "shell", 3)
        if x % 3 == 0:
            c.put(x, int(cy + 5), "shell", 3)
    for bx, by in ((cx + 4, cy - 3), (cx + 6, cy - 1), (cx + 2, cy - 4)):   # ракушки
        c.dot(bx, by, "barn", 0)
        c.dot(bx + 1, by, "barn", 2)
        c.dot(bx, by + 1, "barn", 3)
    # глаза на стебельках
    for ex in (cx - 4, cx):
        c.line(ex, cy - 4, ex, cy - 7, "ink", 0, 2)
        c.line(ex, cy - 4, ex, cy - 6, "leg", 1)
        c.blob(ex, cy - 8, 1.3, 1.3, "eye", light=False)
        c.dot(ex - 1, cy - 9, "glint")
    # большая клешня — к герою (влево)
    lift, reach, opn = pose.get("lift", 0), pose.get("reach", 0), pose.get("open", 1)
    if pose.get("guard"):
        ax, ay = cx - 7, cy - 1 - lift
        c.blob(ax, ay, 4.6, 6.0, "claw", ring=True)
        c.line(ax - 2, ay - 5, ax - 2, ay + 4, "tip", 0)
        c.dot(ax - 2, ay - 3, "claw", 0)
        c.dot(ax - 1, ay - 4, "claw", 0)
    else:
        ax, ay = cx - 12 - reach, cy - lift
        c.line(cx - 7, cy + 2, ax + 3, ay + 2, "ink", 0, 3)
        c.line(cx - 7, cy + 2, ax + 3, ay + 2, "claw", 2, 1)
        c.blob(ax, ay, 4.2, 3.4, "claw", ring=True)
        # пальцы: верхний и нижний, зев зависит от open
        for k in range(3):
            c.dot(ax - 4 - k, ay - 1 - opn * (k + 1) / 3, "ink")
            c.dot(ax - 4 - k, ay + 1 + opn * (k + 1) / 3, "ink")
        c.line(ax - 3, ay - 1, ax - 6, ay - 1 - opn, "claw", 0)
        c.dot(ax - 7, ay - 1 - opn, "tip")
        c.line(ax - 3, ay + 1, ax - 6, ay + 1 + opn, "claw", 2)
        c.dot(ax - 7, ay + 1 + opn, "tip")
        c.dot(ax - 1, ay - 2, "claw", 0)
    img = c.image()
    if flip > 0.5:                                                      # перевернулся: ноги кверху
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
        img = img.transform(img.size, Image.AFFINE, (1, 0, 0, 0, 1, 4))
    elif flip > 0:
        img = img.rotate(-12, resample=Image.NEAREST, center=(18, 22))
    if pose.get("pale"):
        _pale(img)
    return img


def _pale(img):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, r + 60), min(255, g + 60), min(255, b + 60), a)


def crab_rows():
    idle = [dict(bob=b, open=o) for b, o in ((0, 1), (0, 1), (1, 0), (1, 1))]
    walk = [dict(step=i / 8, bob=(1 if i % 4 in (1, 2) else 0), shift=(1 if i % 4 < 2 else 0), open=1) for i in range(8)]
    pinch = [dict(lift=2, reach=-1, open=2), dict(lift=4, reach=-2, open=2), dict(lift=5, reach=-2, open=2, bob=1),
             dict(lift=0, reach=4, open=0), dict(lift=0, reach=2, open=0), dict(lift=1, reach=0, open=1)]
    side = [dict(shift=2, bob=1, open=2), dict(shift=3, bob=1, open=2, lift=2), dict(shift=3, bob=1, open=2, lift=3),
            dict(shift=-3, reach=4, open=0, step=0.5), dict(shift=-2, reach=2, open=0), dict(shift=0, open=1)]
    guard = [dict(guard=1, lift=1), dict(guard=1, lift=2, bob=1), dict(guard=1, lift=3, bob=1),
             dict(guard=1, lift=3, bob=1), dict(guard=1, lift=2, bob=1), dict(guard=1, lift=1)]
    hurt = [dict(pale=1, bob=1, open=2, reach=-2), dict(bob=1, lift=-1, open=2), dict(bob=2, open=1, flip=0.3),
            dict(flip=1.0, step=0.2), dict(flip=1.0, step=0.4)]
    return [idle, walk, pinch, side, guard, hurt]


# ---------------- водяная змея 40×24 ----------------

def snake(pose):
    """pose: phase (волна тела), amp (размах), head (подъём головы), reach (голова вперёд), coil (сжаться),
    open (пасть), jet (струя 0..1), slack (лежит), pale (урон), tongue."""
    c = Cell(40, 24)
    ph, amp = pose.get("phase", 0.0), pose.get("amp", 2.0)
    head, reach, coil, slack = pose.get("head", 3), pose.get("reach", 0), pose.get("coil", 0), pose.get("slack", 0)
    n = 15
    pts = []
    length = 27 - coil * 6
    for i in range(n):
        s = i / (n - 1)
        x = 11 - reach + s * length + (coil * 3 * math.sin(s * math.pi * 2) if coil else 0)
        lift = head * max(0.0, 1 - s * 3.2) * (1 - slack)
        y = 19 - lift + math.sin(s * math.tau * 1.3 + ph * math.tau) * amp * min(1.0, s * 3) + slack * 1.5
        pts.append((x, y))
    # хвост → голова, чтобы голова легла сверху
    for i in reversed(range(n)):
        s = i / (n - 1)
        x, y = pts[i]
        r = 3.1 - s * 2.3 if i > 1 else 3.0
        c.blob(x, y, r + 0.4, r, "skin")
        if r > 1.2:
            for bx in range(int(x - r + 1), int(x + r)):                  # светлое брюхо по низу
                c.put(bx, int(y + r - 0.5), "belly", 1 if bx % 3 else 2)
        if 2 <= i <= 11 and i % 2 == 0:                                   # плавник вдоль спины
            c.dot(x, y - r - 0.6, "fin", 1)
            c.dot(x + 1, y - r - 1.2, "fin", 0)
    hx_, hy = pts[0]
    c.blob(hx_ - 1, hy - 0.5, 4.2, 2.9, "skin")
    c.dot(hx_ - 2, hy - 2, "eye")
    c.dot(hx_ - 2, hy - 3, "fin", 0)
    opn = pose.get("open", 0)
    if opn:
        for k in range(opn + 1):
            c.line(hx_ - 5, hy + k - 0.5, hx_ - 2, hy + 0.5, "mouth", 0)
        c.line(hx_ - 5, hy - 1, hx_ - 2, hy - 1, "skin", 1)
    else:
        c.dot(hx_ - 5, hy + 0.5, "skin", 3)
    if pose.get("tongue") and not opn:
        c.line(hx_ - 6, hy + 0.5, hx_ - 8, hy + 0.5, "mouth", 0)
        c.dot(hx_ - 9, hy, "mouth")
        c.dot(hx_ - 9, hy + 1, "mouth")
    jet = pose.get("jet", 0)
    if jet:
        for k in range(int(4 + jet * 4)):
            x = hx_ - 7 - k * 2
            if x < 0:
                break
            c.put(int(x), int(hy + (k % 2)), "water", 0 if k % 3 else 1)
            c.put(int(x) - 1, int(hy + 1 - (k % 2)), "water", 1)
    img = c.image()
    if pose.get("pale"):
        _pale(img)
    return img


def snake_rows():
    idle = [dict(phase=i / 4, amp=1.2, head=3 + (i % 2), tongue=(i == 2)) for i in range(4)]
    walk = [dict(phase=i / 8, amp=2.4, head=2) for i in range(8)]
    bite = [dict(coil=0.4, head=5, open=1, amp=1.5), dict(coil=0.7, head=6, open=1, amp=1.5), dict(coil=1.0, head=7, open=2, amp=1.5),
            dict(reach=7, head=2, open=2, amp=0.6), dict(reach=4, head=2, open=1, amp=1.0), dict(head=3, amp=1.4)]
    lunge = [dict(coil=0.6, head=4, amp=2.6), dict(coil=0.9, head=5, amp=2.8), dict(coil=1.2, head=5, open=1, amp=3.0),
             dict(reach=9, head=1, open=2, amp=0.3), dict(reach=6, head=1, open=1, amp=0.6), dict(reach=2, head=2, amp=1.2)]
    spit = [dict(head=6, amp=1.2), dict(head=8, amp=1.2, open=1), dict(head=9, amp=1.2, open=2),
            dict(head=6, open=2, jet=1.0, amp=1.2), dict(head=6, open=1, jet=0.5, amp=1.2), dict(head=4, amp=1.2)]
    hurt = [dict(pale=1, head=5, amp=3.0, open=1), dict(head=3, amp=2.0, open=1), dict(head=1, amp=1.2, slack=0.4),
            dict(head=0, amp=0.6, slack=1.0), dict(head=0, amp=0.4, slack=1.0)]
    return [idle, walk, bite, lunge, spit, hurt]


def sheet(rows, draw, w, h):
    img = Image.new("RGBA", (w * 8, h * 6), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        for i, pose in enumerate(row):
            img.alpha_composite(draw(pose), (i * w, r * h))
    return img


def main():
    crab_sheet = sheet(crab_rows(), crab, 36, 26)
    snake_sheet = sheet(snake_rows(), snake, 40, 24)
    if "--install" in sys.argv:
        crab_sheet.save(ROOT / "assets/custom/actors/crab.png")
        snake_sheet.save(ROOT / "assets/custom/actors/water_snake.png")
    review = Image.new("RGBA", (max(crab_sheet.width, snake_sheet.width), crab_sheet.height + snake_sheet.height + 4), (70, 96, 84, 255))
    review.alpha_composite(crab_sheet, (0, 0))
    review.alpha_composite(snake_sheet, (0, crab_sheet.height + 4))
    out = Path(tempfile.gettempdir()) / "lake-review.png"
    review.resize((review.width * 4, review.height * 4), Image.NEAREST).save(out)
    print(out)


if __name__ == "__main__":
    main()

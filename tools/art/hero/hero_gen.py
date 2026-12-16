"""Новый герой «Осколков Удачи» — серьёзный стиль, рисуется с нуля по скелету (без листов Codex).

Пропорции взрослого: голова ≈ 1/5 роста, широкие плечи, длинные ноги. Приглушённая палитра:
кожаный дублет поверх льняной рубахи, ремень с пряжкой, штаны, высокие сапоги.
Тело собирается из суставов: бедро → колено → лодыжка → носок, плечо → локоть → кисть.
Углы суставов в кадре — из цикла шага/бега (по Slynyrd: касание, просадка, проход, подъём),
высота таза — из того, насколько опорная нога дотягивается до земли: тело само проседает
и пружинит, ступни не скользят и не висят. Части — капсулы со светотенью (свет сверху-слева),
общий контур; где ближняя часть перекрывает дальнюю — тёмная разделительная линия.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

from PIL import Image

CELL = 64
GROUND = 59          # нижний ряд подошвы
CX = 32

# ── палитра: свет, основа, тень, контур ──────────────────────────────────────────────────────────
MAT = {
    "skin":    ["dfb291", "bb876a", "8c5c49", "3a201a"],
    "linen":   ["c4baa2", "978d76", "6b6353", "2a251e"],
    "leather": ["86684b", "5e4631", "3f2e20", "1a120c"],
    "pants":   ["5f5c56", "44423d", "2e2d2a", "131211"],
    "boots":   ["634632", "453022", "2c1e15", "110a06"],
    "belt":    ["4c3b2d", "33271d", "221a13", "0e0a07"],
    "hair":    ["5e4534", "402e22", "2b1e16", "110b07"],
    "metal":   ["d8d3c2", "a29d8c", "6e6a5e", "2a2924"],
    "eye":     ["e8e2d4", "1d1612", "1d1612", "0d0a08"],
}
LIGHT = (-0.55, -0.83)   # откуда свет (вверх-влево)
LIT_EDGE = ("skin", "hair", "linen", "leather")


def hexc(h: str) -> tuple:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


@dataclass
class Canvas:
    """Пиксели: материал, тон 0..2, глубина и часть — для линий между частями."""
    mat: dict = field(default_factory=dict)     # (x,y) -> (material, tone, depth, part)

    def put(self, x: int, y: int, material: str, tone: int, depth: float, part: str) -> None:
        if not (0 <= x < CELL and 0 <= y < CELL):
            return
        cur = self.mat.get((x, y))
        if cur is None or depth >= cur[2]:
            self.mat[(x, y)] = (material, tone, depth, part)

    def render(self) -> Image.Image:
        img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
        px = img.load()
        tones = {}
        for (x, y), (m, t, d, p) in self.mat.items():
            tone = t
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = self.mat.get((x + dx, y + dy))
                if n and n[3] != p and n[2] > d + 0.5 and _sep(p, n[3]):
                    tone = 3 if (t >= 1 or n[3].split(":")[0] in ("arm", "leg")) else 2
                    break
            tones[(x, y)] = tone
        for (x, y), (m, t, d, p) in self.mat.items():
            px[x, y] = hexc(MAT[m][tones[(x, y)]])
        for y in range(CELL):
            for x in range(CELL):
                if (x, y) in self.mat:
                    continue
                best = None
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    n = self.mat.get((x + dx, y + dy))
                    if n and (best is None or n[2] > best[0][2]):
                        best = (n, dx, dy)
                if best is None:
                    continue
                n, dx, dy = best
                lit = (dx > 0 or dy > 0) and n[0] in LIT_EDGE
                px[x, y] = hexc(MAT[n[0]][2 if lit and n[1] == 0 else 3])
        return img


def _sep(a: str, b: str) -> bool:
    """Нужна ли линия между частями (у лица и волос, у пояса и дублета — нет)."""
    soft = {frozenset(("head", "hair")), frozenset(("torso", "belt")), frozenset(("head", "face")),
            frozenset(("hair", "face")), frozenset(("torso", "neck")), frozenset(("head", "neck")),
            frozenset(("torso", "collar")), frozenset(("neck", "collar")), frozenset(("torso", "skirt")),
            frozenset(("belt", "skirt"))}
    return frozenset((a.split(":")[0], b.split(":")[0])) not in soft


def shade_tone(vx: float, vy: float, bias: float = 0.0) -> int:
    s = -(vx * LIGHT[0] + vy * LIGHT[1]) + bias
    if s > 0.42:
        return 0
    if s < -0.3:
        return 2
    return 1


def capsule(cv: Canvas, a, b, r0: float, r1: float, material: str, depth: float, part: str,
            dark: int = 0, bias: float = 0.0) -> None:
    """Капсула от a к b с радиусами r0→r1; dark=1 — дальняя часть (на тон темнее)."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    L2 = dx * dx + dy * dy or 1e-6
    r = max(r0, r1)
    for y in range(int(min(ay, by) - r - 1), int(max(ay, by) + r + 2)):
        for x in range(int(min(ax, bx) - r - 1), int(max(ax, bx) + r + 2)):
            px, py = x + 0.5, y + 0.5
            t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / L2))
            cx, cy = ax + dx * t, ay + dy * t
            rad = r0 + (r1 - r0) * t
            ox, oy = px - cx, py - cy
            if math.hypot(ox, oy) <= rad:
                tone = shade_tone(ox / max(rad, 0.5), oy / max(rad, 0.5), bias)
                cv.put(x, y, material, min(2, tone + dark), depth, part)


def ellipse(cv: Canvas, c, rx: float, ry: float, material: str, depth: float, part: str,
            dark: int = 0, clip=None, bias: float = 0.0) -> None:
    for y in range(int(c[1] - ry - 1), int(c[1] + ry + 2)):
        for x in range(int(c[0] - rx - 1), int(c[0] + rx + 2)):
            ox, oy = (x + 0.5 - c[0]) / rx, (y + 0.5 - c[1]) / ry
            if ox * ox + oy * oy <= 1.0 and (clip is None or clip(x, y)):
                cv.put(x, y, material, min(2, shade_tone(ox, oy, bias) + dark), depth, part)


def hair(cv: Canvas, c, rx: float, ry: float, depth: float, clip, view: str) -> None:
    """Короткая стрижка прядями: блик полосой, тёмные просветы между прядями."""
    for y in range(int(c[1] - ry - 1), int(c[1] + ry + 2)):
        for x in range(int(c[0] - rx - 1), int(c[0] + rx + 2)):
            ox, oy = (x + 0.5 - c[0]) / rx, (y + 0.5 - c[1]) / ry
            if ox * ox + oy * oy > 1.0 or not clip(x, y):
                continue
            s = -(ox * LIGHT[0] + min(oy, 0.4) * LIGHT[1])
            tone = 1
            if 0.35 < s < 0.9 and oy < -0.2:
                tone = 0
            elif s < -0.15 or oy > 0.5:
                tone = 2
            lane = (x - int(c[0]) + (y // 3 if view != "back" else 0)) % 3
            if oy > -0.2 and lane == 0:
                tone = min(2, tone + 1)
            cv.put(x, y, "hair", tone, depth, "hair")


# ── движение ─────────────────────────────────────────────────────────────────────────────────────
THIGH, SHIN = 9.4, 8.8
UPPER, FORE = 7.4, 6.6


@dataclass
class Leg:
    swing: float      # угол бедра от вертикали, + вперёд (рад)
    bend: float       # сгиб колена (рад)
    toe: float        # наклон стопы (+ носок вниз)


@dataclass
class Arm:
    swing: float
    bend: float


def leg_cycle(p: float, run: bool) -> Leg:
    """Фаза ноги p∈[0,1): 0 — касание пяткой впереди, конец опоры — толчок носком сзади."""
    amp = math.radians(32 if run else 22)
    sw = amp * math.cos(2 * math.pi * p)
    stance_end = 0.38 if run else 0.5
    if p < stance_end:
        q = p / stance_end
        bend = math.radians((24 if run else 10) * math.sin(math.pi * min(1.0, q * 1.6)))
        toe = 0.0 if q < 0.8 else math.radians(25 * (q - 0.8) / 0.2)
    else:
        q = (p - stance_end) / (1 - stance_end)
        bend = math.radians((88 if run else 48) * math.sin(math.pi * q))
        toe = math.radians(30 * (1 - q))
        if run:
            sw = math.radians(-32 + 70 * q - 4 * math.sin(math.pi * q))
    return Leg(sw, bend, toe)


def leg_points(hip, leg: Leg, facing: int):
    kx = hip[0] + facing * THIGH * math.sin(leg.swing)
    ky = hip[1] + THIGH * math.cos(leg.swing)
    sa = leg.swing - leg.bend
    return (kx, ky), (kx + facing * SHIN * math.sin(sa), ky + SHIN * math.cos(sa))


def reach(leg: Leg) -> float:
    return THIGH * math.cos(leg.swing) + SHIN * math.cos(leg.swing - leg.bend)


# ── части тела ───────────────────────────────────────────────────────────────────────────────────
def draw_leg_side(cv, hip, leg: Leg, facing, depth, dark, tag):
    knee, ank = leg_points(hip, leg, facing)
    capsule(cv, hip, knee, 2.7, 2.2, "pants", depth, tag, dark)
    top = (knee[0] + (ank[0] - knee[0]) * 0.3, knee[1] + (ank[1] - knee[1]) * 0.3)
    capsule(cv, knee, top, 2.2, 2.0, "pants", depth, tag, dark)
    capsule(cv, top, ank, 2.4, 2.0, "boots", depth + 0.01, tag, dark)        # высокое голенище
    fa = -(leg.swing - leg.bend) * 0.85 + leg.toe * 0.6        # стопа поворачивается вместе с голенью
    tx = ank[0] + facing * 4.4 * math.cos(fa)
    ty = ank[1] + 4.4 * math.sin(fa)
    capsule(cv, (ank[0] - facing * 0.8, ank[1] + 0.6), (tx, ty + 0.6), 1.8, 1.3, "boots", depth + 0.02, tag, dark)


def draw_leg_front(cv, hip, leg: Leg, toward: int, depth, tag, side_x: float):
    """Спереди/сзади: нога укорачивается при сгибе, выход вперёд сдвигает ступню к зрителю."""
    fwd = THIGH * math.sin(leg.swing) + SHIN * math.sin(leg.swing - leg.bend)
    ky = hip[1] + THIGH * math.cos(leg.swing) + toward * 0.3 * THIGH * math.sin(leg.swing)
    ay = ky + SHIN * math.cos(leg.swing - leg.bend) + toward * 0.3 * SHIN * math.sin(leg.swing - leg.bend)
    knee = (hip[0] + side_x * 0.15, ky)
    ank = (hip[0] + side_x * 0.3, ay)
    capsule(cv, hip, knee, 2.8, 2.3, "pants", depth, tag)
    top = (knee[0], knee[1] + (ank[1] - knee[1]) * 0.3)
    capsule(cv, knee, top, 2.3, 2.3, "pants", depth, tag)
    capsule(cv, top, (ank[0], ank[1] - 0.6), 2.5, 2.2, "boots", depth + 0.01, tag)
    near = toward * fwd > 0.8
    sole = ank[1] + 2.0
    ellipse(cv, (ank[0], ank[1] + 1.0), 2.7 if near else 2.5, 1.7, "boots", depth + 0.02 + (0.3 if near else 0), tag,
            clip=lambda x, y: y + 0.5 < sole)


def draw_arm_side(cv, sh, arm: Arm, facing, depth, dark, tag):
    ex = sh[0] + facing * UPPER * math.sin(arm.swing)
    ey = sh[1] + UPPER * math.cos(arm.swing)
    a2 = arm.swing + arm.bend
    hx = ex + facing * FORE * math.sin(a2)
    hy = ey + FORE * math.cos(a2)
    lift = 0.0 if dark else 0.3
    capsule(cv, sh, (ex, ey), 2.3, 1.9, "linen", depth, tag, dark, bias=lift)
    capsule(cv, (ex, ey), (hx, hy), 1.9, 1.6, "linen", depth, tag, dark, bias=lift)
    ellipse(cv, (hx, hy + 0.8), 1.6, 1.7, "skin", depth + 0.01, tag, dark)
    return (hx, hy + 0.8)


def draw_arm_front(cv, sh, arm: Arm, toward, side, depth, tag):
    reachy = UPPER * math.cos(arm.swing) + FORE * math.cos(arm.swing + arm.bend)
    fwd = UPPER * math.sin(arm.swing) + FORE * math.sin(arm.swing + arm.bend)
    hand = (sh[0] + side * 1.0, sh[1] + reachy + toward * 0.3 * fwd)
    elbow = (sh[0] + side * 1.1, sh[1] + (hand[1] - sh[1]) * 0.5)
    d = depth + (0.6 if toward * fwd > 1.0 else 0)
    capsule(cv, sh, elbow, 2.3, 1.9, "linen", d, tag)
    capsule(cv, elbow, hand, 1.9, 1.6, "linen", d, tag)
    ellipse(cv, (hand[0], hand[1] + 0.9), 1.7, 1.7, "skin", d + 0.01, tag)
    return (hand[0], hand[1] + 0.9)


def draw_torso(cv, top, hip, w_sh, w_waist, w_hip, depth, view, facing=1):
    """Дублет: плечи шире, талия уже; пояс с пряжкой; полы дублета ниже пояса."""
    rows = int(round(hip[1] - top[1]))
    belt_y = hip[1] - 3
    for i in range(rows + 1):
        y = top[1] + i
        f = i / max(1, rows)
        if f < 0.6:
            w = w_sh + (w_waist - w_sh) * (f / 0.6)
        else:
            w = w_waist + (w_hip - w_waist) * ((f - 0.6) / 0.4)
        half = w / 2
        cx = top[0] + (hip[0] - top[0]) * f
        for x in range(int(math.floor(cx - half)), int(math.ceil(cx + half))):
            ox = (x + 0.5 - cx) / max(half, 0.5)
            oy = -0.6 + f * 0.9
            if view == "side":
                ox = ox * 0.8 + 0.15 * facing
            tone = shade_tone(ox, oy)
            m, part = "leather", "torso"
            if abs(y - belt_y) < 1.0:
                m, part = "belt", "belt"
                tone = 0 if ox < -0.5 else 1
                if view == "front" and -1.0 <= (x + 0.5 - cx) <= 1.0:
                    m, tone = "metal", (0 if x + 0.5 - cx < 0 else 1)
            elif view == "front" and f < 0.55 and abs(x + 0.5 - cx) < 0.6:
                tone = 2                                              # шнуровка по центру дублета
            elif view == "front" and f < 0.18 and abs(x + 0.5 - cx) < 2.2 - f * 6:
                m, part = "linen", "collar"                           # ворот рубахи
                tone = 1
            cv.put(x, int(y), m, tone, depth, part)
    # полы дублета: ниже пояса прикрывают верх бёдер; спереди разрез по центру
    for j in range(1, 4):
        y = int(hip[1]) + j - 1
        half = w_hip / 2 + j * 0.35
        for x in range(int(math.floor(hip[0] - half)), int(math.ceil(hip[0] + half))):
            rel = x + 0.5 - hip[0]
            if view == "front" and abs(rel) < 0.8 + j * 0.4:
                continue
            if view == "side" and j == 3 and abs(rel) < 1.5:
                continue
            ox = rel / half
            cv.put(x, y, "leather", min(2, shade_tone(ox, 0.3) + (1 if j == 3 else 0)), depth + 0.4, "skirt")


def draw_head(cv, c, view, facing, depth):
    hx, hy = c
    rx, ry = 3.7, 4.4
    if view == "front":
        ellipse(cv, (hx, hy), rx, ry, "skin", depth, "head", bias=0.1,
                clip=lambda x, y: not ((y + 0.5 - hy) / ry > 0.6 and abs(x + 0.5 - hx) / rx > 0.62))
        for sx in (-1, 1):
            ellipse(cv, (hx + sx * 3.9, hy + 0.6), 0.9, 1.4, "skin", depth - 0.05, "head", dark=1 if sx > 0 else 0)
        ey = int(hy + 0.4)
        for ex in (int(hx - 2), int(hx + 1)):
            cv.put(ex, ey, "eye", 1, depth + 0.3, "face")
            cv.put(ex, ey - 1, "hair", 2, depth + 0.3, "face")           # бровь
            cv.put(ex + (1 if ex < hx else -1) * 0, ey - 1, "hair", 2, depth + 0.3, "face")
        cv.put(int(hx - 3), ey - 1, "hair", 2, depth + 0.3, "face")
        cv.put(int(hx + 2), ey - 1, "hair", 2, depth + 0.3, "face")
        cv.put(int(hx), int(hy + 1.8), "skin", 2, depth + 0.3, "face")      # тень носа
        cv.put(int(hx - 1), int(hy + 3.0), "skin", 2, depth + 0.3, "face")  # рот
        cv.put(int(hx), int(hy + 3.0), "skin", 2, depth + 0.3, "face")
        cv.put(int(hx + 2), int(hy + 2.2), "skin", 2, depth + 0.3, "face")  # тень скулы справа

        def cap(x, y):
            rel = (x + 0.5 - hx) / rx
            low = hy - 1.6 + (0.9 if rel < -0.1 else 0.0) * (1 - abs(rel + 0.5))   # чёлка набок
            return y + 0.5 < low or (abs(rel) > 0.82 and y + 0.5 < hy + 0.6)
        hair(cv, (hx, hy - 0.5), rx + 0.6, ry + 0.4, depth + 0.5, cap, "front")
    elif view == "back":
        ellipse(cv, (hx, hy), rx, ry, "skin", depth, "head")
        for sx in (-1, 1):
            ellipse(cv, (hx + sx * 3.9, hy + 0.6), 0.9, 1.4, "skin", depth - 0.05, "head", dark=1)
        nape = [0.0, 0.6, 0.2, -0.4, 0.5, 0.8, 0.0, -0.3]
        hair(cv, (hx, hy - 0.3), rx + 0.6, ry + 0.5, depth + 0.5,
             lambda x, y: y + 0.5 < hy + 2.4 + nape[x % 8], "back")
    else:
        f = facing
        ellipse(cv, (hx, hy), rx - 0.2, ry, "skin", depth, "head", bias=0.1,
                clip=lambda x, y: not ((y + 0.5 - hy) / ry > 0.55 and (x + 0.5 - hx) * f < -0.8))
        cv.put(int(hx + f * 3.9), int(hy + 1.0), "skin", 1, depth + 0.1, "face")      # нос
        cv.put(int(hx + f * 3.9), int(hy + 1.9), "skin", 2, depth + 0.1, "face")
        ex = int(hx + f * 2.2)
        cv.put(ex, int(hy + 0.4), "eye", 1, depth + 0.3, "face")
        cv.put(ex, int(hy - 0.6), "hair", 2, depth + 0.3, "face")
        cv.put(ex + f, int(hy - 0.6), "hair", 2, depth + 0.3, "face")
        cv.put(int(hx + f * 2.6), int(hy + 3.0), "skin", 2, depth + 0.3, "face")

        def cap(x, y):
            rel = (x + 0.5 - hx) * f
            if rel > 1.2:
                return y + 0.5 < hy - 1.6
            return y + 0.5 < hy - 0.6 or (rel < -0.3 and y + 0.5 < hy + 2.6)
        hair(cv, (hx - f * 0.4, hy - 0.4), rx + 0.5, ry + 0.5, depth + 0.5, cap, "side")
        ellipse(cv, (hx - f * 0.6, hy + 0.8), 1.0, 1.5, "skin", depth + 0.6, "head", dark=1)    # ухо


# ── кадр ────────────────────────────────────────────────────────────────────────────────────────
def frame(view: str, kind: str, f: int, n: int, facing: int = 1) -> Image.Image:
    """view: front/back/side; kind: idle/walk/run; f — номер кадра из n."""
    cv = Canvas()
    run = kind == "run"
    if kind == "idle":
        near = far = Leg(0.0, 0.06, 0.0)
        breathe = [0, 0, 1, 1][f % 4]
        stance = [near]
    else:
        p = f / n
        near, far = leg_cycle(p, run), leg_cycle((p + 0.5) % 1.0, run)
        breathe = 0
        se = 0.38 if run else 0.5
        stance = [l for l, ph in ((near, p), (far, (p + 0.5) % 1)) if ph < se]
    ankle_ground = GROUND - 2.0
    hip_y = ankle_ground - max(reach(l) for l in (stance or [near, far]))
    if run and not stance:
        hip_y -= 1.0
    hip_y = round(hip_y)
    lean = 1.5 if run and view == "side" else 0.0
    top_y = hip_y - 14 + breathe
    sh_y = top_y + 1.2
    head_y = top_y - 4.6
    arm_amp = math.radians(38 if run else 20)
    if kind == "idle":
        a_near = Arm(math.radians(-3), math.radians(10 + breathe * 3))
        a_far = Arm(math.radians(3), math.radians(10 + breathe * 3))
    else:
        c = math.cos(2 * math.pi * f / n)
        a_near = Arm(-arm_amp * c, math.radians(75 if run else 16))
        a_far = Arm(arm_amp * c, math.radians(75 if run else 16))
    if view == "side":
        fz = facing
        hip = (CX, hip_y)
        top = (CX + fz * lean, top_y)
        sh = (top[0], sh_y + 1)
        draw_arm_side(cv, (sh[0] - fz * 0.8, sh[1]), a_far, fz, 1.0, 1, "arm:far")
        draw_leg_side(cv, (hip[0] - fz * 0.8, hip[1]), far, fz, 2.0, 1, "leg:far")
        draw_torso(cv, top, hip, 9.5, 8.0, 8.5, 4.0, "side", fz)
        draw_leg_side(cv, (hip[0] + fz * 0.8, hip[1]), near, fz, 5.0, 0, "leg:near")
        capsule(cv, (top[0] + fz * 0.4, top[1] - 1.8), (top[0] + fz * 0.2, top[1] + 0.5), 1.6, 1.6, "skin", 3.9, "neck")
        draw_head(cv, (top[0] + fz * 0.8, head_y), "side", fz, 7.0)
        draw_arm_side(cv, sh, a_near, fz, 8.0, 0, "arm:near")
    else:
        toward = 1 if view == "front" else -1
        hip = (CX, hip_y)
        top = (CX, top_y)
        for x, lg, sd in ((CX - 2.6, near, -1), (CX + 2.6, far, 1)):
            draw_leg_front(cv, (x, hip_y - 0.5), lg, toward, 2.0, "leg:%d" % sd, sd)
        draw_torso(cv, top, hip, 13.0, 9.0, 10.0, 4.0, view)
        capsule(cv, (CX, top[1] - 1.8), (CX, top[1] + 0.5), 1.7, 1.7, "skin", 3.9, "neck")
        for sd, arm in ((-1, a_near if toward > 0 else a_far), (1, a_far if toward > 0 else a_near)):
            ellipse(cv, (CX + sd * 6.0, sh_y + 0.6), 2.4, 2.0, "leather", 5.2, "arm:%d" % sd)   # наплечье
            draw_arm_front(cv, (CX + sd * 6.6, sh_y + 1.2), arm, toward, sd, 5.0, "arm:%d" % sd)
        draw_head(cv, (CX, head_y), view, 1, 7.0)
    return cv.render()

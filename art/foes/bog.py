"""Пиявка, её яйцо и болотник: лепка одним телом (sculpt.py), смотрят влево. Матка - в toad.py.

    python art/foes/bog.py      # пишет листы в assets/custom/actors
"""
import math
from pathlib import Path

import numpy as np

from kit import NEW, px, sheet
from sculpt import Body, hexes, noise

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
MATS = {
    "leech": hexes("d46a74 9c3a50 6c2440 461a34 2c1428 170c18"),
    "belly": hexes("eab094 c07c6c 8c5056 5e3444 3a2032 1a0e1a"),
    "gum": hexes("f4b0a4 d87a7c a84c5c 74304a 481e36 1f0f1e"),
    "hole": hexes("4a1830 3a1228 2c0e20 200a18 160812 100610"),
    "egg": hexes("eef0ac c2cf78 8fa657 638048 41593f 1a2723"),
    "silt": hexes("a08c5e 76663f 564a34 3e362c 2a2526 171518"),
    "wet": hexes("7c7048 5a5038 42392d 302a26 211e20 131214"),
    "weed": hexes("a8bc58 7a9642 52723a 3a5636 263e30 121d1a"),
    "wood": hexes("b49a72 86694a 624a38 46342c 2e2324 171216")}
INK, WHITE, GOLD, EMBER = (18, 16, 22), (250, 240, 220), (255, 214, 110), (226, 112, 40)


def pen(d, b):
    def put(c, *pts, need=None):
        for x, y in pts:
            x, y = px(x), px(y)
            if 0 <= x < b.w and 0 <= y < b.h and (need is None or b.names[y, x] in need):
                d.a[y, x] = (*c, 255)
    return put


# ---------- пиявка, 38 на 26
def leech(d, p):
    k, row = p["fall"], p["row"]
    b = Body(38, 26, 24, 19, yaw=24, pitch=16)
    b.base = 2.5
    swell = (p["coil"] - 0.5 * p["hit"]) if row == 2 else 0.0
    rear = 1 + p["coil"] * 0.5 * (row != 2) - p["hit"] * 0.7 - k * 1.1
    reach = p["hit"] * (2.0 if row == 0 else 1) - p["coil"] * 2.5
    b.shift = 2.5 * p["hurt"]
    b.squash = 1 - 0.35 * k
    pts, rs = [], []
    for n in range(9):
        u = n / 8                                                     # 0 хвост, 1 рот
        wave = 0 if p["walk"] is None else math.sin((p["walk"] - u * 0.9) * math.tau)
        y = 3.2 + max(0, u - 0.55) * 17 * max(0, rear) + max(0, wave) * 2.6 * math.sin(u * math.pi)
        x = 15 - u * 27 - reach * u + (max(0, u - 0.7) * 6 * max(0, rear))
        z = math.sin(u * 5.2) * 3 * (1 - u * 0.5) + (wave * 0.6)
        r = 1.0 + 4.0 * math.sin(min(1, u * 1.15 + 0.06) * math.pi * 0.62) + swell * 2.6 * math.sin(u * math.pi)
        pts.append((x, max(r * 0.8, y), z))
        rs.append(r)
    b.limb(pts, rs, "leech", 1.4)
    hx, hy, hz = pts[-1]
    open_ = 1 + 0.35 * (p["coil"] + p["hit"]) * (row != 2)
    b.ell((hx - 2.6, hy + 0.2, hz + 0.6), (2.6, 4.0 * open_, 4.2 * open_), "gum", 1.2)
    b.carve((hx - 5.6, hy, hz + 1.0), (3.6, 2.5 * open_, 2.7 * open_), "hole")

    def tint(name, q, n, w):
        name = name.copy()
        name[(name == "leech") & (n[:, 1] < -0.12)] = "belly"
        return name

    d.a[:] = b.shade(MATS, tint)
    put = pen(d, b)
    for n in range(1, 8):                                             # кольца тела
        x, y, _ = b.spot((pts[n][0], pts[n][1], pts[n][2]))
        r = rs[n]
        for v in np.arange(-r + 1, r - 0.5, 1.0):
            sx, sy = px(x + 0.8 * math.cos(v / r * 1.4)), px(y + v)
            if 0 <= sx < 38 and 0 <= sy < 26 and b.names[sy, sx] == "leech":
                c = d.a[sy, sx, :3].tolist()
                i = next((m for m in range(5) if list(MATS["leech"][m]) == c), 3)
                put(MATS["leech"][min(4, i + 1)], (sx, sy))
        if n % 2 and k < 0.7:                                          # мокрый блеск
            put(WHITE, (x - 1, y - r * 0.6), need=("leech",))
    x, y, _ = b.spot((hx - 4.6, hy, hz + 1))
    if k < 0.7:                                                       # зубы кольцом
        for u, v in ((-1, -2), (1, -2), (-2, 0), (2, 0), (-1, 2), (1, 2)):
            put(WHITE, (x + u * (1 if abs(u) > 1 else open_), y + v * open_ * 0.9), need=("hole", "gum"))


# ---------- яйцо
def egg(d, p):
    k = p["fall"]
    b = Body(38, 26, 24, 19, yaw=0, pitch=18)
    b.base = 3
    beat = 0.5 if p["i"] % 2 else 0.0
    lean = (p["i"] % 3 - 1) * (0.8 if p["walk"] is not None or p["coil"] else 0)
    tall = 1 - 0.65 * k
    b.ell((0, 0.6, 0), (11, 2.2, 6), "weed", 1)
    for a in range(5):
        x = -9 + a * 4.4
        b.limb([(x, 0, 3), (x - 1 + lean * 0.4, 4.5 + a % 2 * 2, 4)], [1.4, 0.7], "weed", 1.5)
    b.ell((lean, 1 + 8 * tall, 0), (7 + k * 2, (8.4 + beat) * tall, 7), "egg", 2)
    if k > 0.4:
        b.carve((lean, 6, 1), (5, 5, 5), "gum")
    d.a[:] = b.shade(MATS, None, {"egg": 0.08})
    put = pen(d, b)
    if k < 0.4:
        x, y, _ = b.spot((lean, 8, 0))
        curl = [(-2, 3), (-1, 4), (0, 4), (1, 3), (2, 2), (2, 1), (2, 0), (1, -1), (0, -2), (-1, -2)]
        put(MATS["leech"][2], *[(x + u, y + v - beat) for u, v in curl], need=("egg",))
        put(MATS["leech"][1], *[(x + u + 1, y + v - beat) for u, v in curl[1:7]], need=("egg",))
        put(INK, (x - 1, y - 2 - beat))
        put(WHITE, (x - 4, y - 3), (x - 4, y - 2), (x - 3, y - 4))


# ---------- болотник, 44 на 48: оплывший холм ила, руки до земли, лицо в глубине под ряской
def bogman(d, p):
    k, row = p["fall"], p["row"]
    b = Body(44, 48, 45, 24, yaw=48, pitch=14)
    b.base, b.scale = 3, 0.84
    sink = p["coil"] if row == 2 else 0.0
    if row == 2 and p["hit"]:
        sink = 0.75 * (1 - p["hit"])
    b.squash = 1 - 0.55 * k - 0.05 * p["hurt"] + 0.015 * p["breath"]
    down = sink * 24
    lean = p["hit"] * 5 * (row != 2) - p["coil"] * 3 * (row != 2) - p["hurt"] * 3
    walk = p["walk"]
    leg = [0.0] * 2 if walk is None else [walk * math.tau, (walk + 0.5) * math.tau]
    dx = [0.0 if walk is None else -math.cos(a) * 4 for a in leg]
    dy = [0.0 if walk is None else max(0.0, math.sin(a)) * 3.5 for a in leg]
    roll = 0 if walk is None else math.sin(walk * math.tau) * 1.2
    at = lambda x, y, z: (x - lean * y / 30, y - down, z + roll * y / 30)

    b.ell(at(3, 19, 0), (8, 9.5, 8.5), "silt")
    b.ell(at(4, 30, 0), (10.5, 8, 14), "silt", 5)                    # горб
    b.ell(at(-8, 28, 0), (7, 6.5, 6.5), "silt", 3)                       # голова растёт прямо из горба
    b.ell(at(-12.5, 31.5, 0), (3.6, 2.0, 6.8), "silt", 1.6)              # тяжёлое надбровье
    for n, z in ((0, 1), (1, -1)):
        foot = (0 + dx[n], 2 + dy[n] - down, z * 8.5)
        b.limb([at(3, 13, z * 6), foot], [5.2, 4.6], "wet", 2.5)
        b.ell((foot[0] - 2.5, foot[1], foot[2]), (5, 2.6, 4.5), "wet", 2.5)
    b.carve(at(-16, 28, 0), (4.4, 2.8, 5.2), "wet")
    # руки: правая ближняя бьёт и бросает
    for z in (1, -1):
        near = z == 1
        swing = -dx[0] * 0.8 if near else -dx[1] * 0.8
        hand = [-5 + swing, 7, z * 20.0]
        elbow = [4 + swing * 0.4, 18, z * 21.0]
        if row == 0 and near or row == 1:
            c, h = p["coil"], p["hit"]
            top = (2, 43, 15 * z) if row == 0 else (0, 42, 9 * z)
            end = (-18, 7, 9 * z) if row == 0 else (-19, 22, 9 * z)
            hand = [a + (t - a) * c for a, t in zip(hand, top)] if c else [a + (t - a) * h for a, t in zip(hand, end)]
            elbow = [a + (t - a) * max(c, h * 0.7) for a, t in zip(elbow, (5, 33, 17 * z) if c else (-6, 18, 15 * z))]
        if row == 2 and p["hit"]:
            hand = [-12, 20 + 10 * p["hit"], z * 12.0]
            elbow = [-1, 22, z * 17.0]
        hand, elbow = at(*hand), at(*elbow)
        b.limb([at(4, 31, z * 13), elbow], [6.4, 3.8], "silt", 3)
        b.limb([elbow, hand], [3.8, 4.6], "silt", 2)
        b.ell(hand, (5.4, 5.2, 5.4), "wet", 2)
        for a in (-1, 0, 1):
            b.limb([hand, (hand[0] - 4.5, hand[1] - 3.2, hand[2] + a * 3.2)], [1.7, 1.0], "wood", 1.6)      # пальцы-корни
    if row == 1 and p["coil"] > 0.6:
        b.ell(at(-1, 45, 0), (8, 5, 8), "weed", 2)
    # борода из ряски плетями
    puff = 1 if p["hit"] > 0.4 or p["coil"] > 0.6 else 0
    for n, (z, ln) in enumerate(((-5, 8), (-2.5, 12), (0, 15), (2.5, 12), (5, 8))):
        sway = math.sin((p["i"] + n) * 1.3) * 0.7
        b.limb([at(-13, 25 - puff, z), at(-14 + sway, 24.5 - ln * 0.6 - puff, z), at(-13 + sway, 24.5 - ln - puff, z)], [2.0, 1.7, 0.7], "weed", 1.6)
    # коряги из горба
    if k < 0.8:
        for pts in ([(3, 35, 5), (3, 42, 9), (1, 49, 9)], [(3, 42, 9), (3, 45, 15)], [(3, 35, -6), (3, 42, -10), (1, 48, -9)], [(3, 42, -10), (3, 44, -16)]):
            b.limb([at(*v) for v in pts], [1.5, 1.1, 0.7][:len(pts)], "wood", 1.5)

    def tint(name, q, n, w):
        name = name.copy()
        mud = name == "silt"
        name[mud & (noise(w + np.array([lean, down, 0]), 3.0) < -0.42)] = "wet"
        name[mud & (n[:, 1] > 0.5) & (w[:, 1] + down > 24) & (noise(w + np.array([lean, down, 0]), 8.0) > -0.25)] = "weed"
        return name

    if sink > 0.05:                                                   # тело ниже земли не видно
        full = b.dist
        b.dist = lambda q, who=False: (lambda r: (np.maximum(r[0], -q[..., 1]), r[1]))(full(q, True)) if who else np.maximum(full(q), -q[..., 1])
    a = b.shade(MATS, tint)
    d.a[:] = a
    put = pen(d, b)
    if k < 0.65 and not p["blink"] and sink < 0.7:                      # огоньки в глубине глазниц
        for z in (-2.6, 2.4):
            x, y, _ = b.spot(at(-13.6, 28.2, z))
            put(INK, (x - 1, y), (x + 2, y), (x, y - 1), (x + 1, y - 1))
            put(GOLD, (x, y), (x + 1, y))
            put(EMBER, (x, y + 1), (x + 1, y + 1))
    if sink > 0.1:                                                    # круги ила у ног
        for r, c in ((15, MATS["wet"][3]), (12, MATS["weed"][3])):
            for t in range(60):
                x, y = 23 + math.cos(t / 60 * math.tau) * r, 42 + math.sin(t / 60 * math.tau) * r * 0.24
                if math.sin(t / 60 * math.tau) > -0.1 or d.a[min(47, px(y)), min(43, px(x)), 3] == 0:
                    put(c, (x, y))


if __name__ == "__main__":
    for name, draw, w, h in (("leech", leech, 38, 26), ("leech_egg", egg, 38, 26), ("bogman", bogman, 44, 48)):
        sheet(draw, w, h, NEW).save(OUT / (name + ".png"))

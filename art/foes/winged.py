"""Обитатели Парящих скал: грифон, каменная птица и Буревестник. Лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/winged.py      # пишет листы в assets/custom/actors
"""
import math
from concurrent.futures import ProcessPoolExecutor

import numpy as np

from bandit import OUT, mix
from bog import pen
from kit import NEW, sheet
from sculpt import Body, hexes, noise
from toad import boss_rows

MATS = {
    "fur": hexes("f2b878 d08a4e a6643a 7b472f 573128 28181c"),
    "fur2": hexes("ffd8a4 e6ae72 bd8150 8e5b3c 653e30 2c1c1e"),
    "down": hexes("f4efe0 d3ccc0 a9a4a2 7d7a82 5a5865 282734"),
    "quill": hexes("c9ccd2 9ca2b0 737a8e 525870 3b4056 1c1e2e"),
    "tip": hexes("7c8298 5b6078 434860 32364c 252839 12141f"),
    "beak": hexes("ffe08c eab24c bc7e34 86552c 5c3a26 2a1b18"),
    "claw": hexes("d8cfb8 a69a86 75695f 504649 383138 191620"),
    "slab": hexes("cbc7bc a5a29e 807e84 5f5d69 454452 20202c"),
    "slab2": hexes("b6b6b4 8f9096 6d6e7a 50515f 3b3b4a 1b1b28"),
    "moss": hexes("a8bc72 7d975a 597549 41583f 2f4236 182420"),
    "core": hexes("f4ffff b0f0ff 66c8f4 3a90d4 2a62a4 183058"),
    "storm": hexes("6c86b8 48619a 324678 243359 1a2444 0a1026"),
    "storm2": hexes("52699e 374d80 283a64 1d2a4c 151e3a 080d20"),
    "belly": hexes("aebfd8 8298bc 5f749c 45577c 313f60 141c38"),
    "edge": hexes("ffffff d4f4ff 94d4f8 5c9ce0 3e6cb4 1c2f64"),
    "crest": hexes("e8d8a0 bfa262 8c7248 5e4c3c 41363a 17151f")}
INK, WHITE, SPARK, HOT = (18, 20, 32), (250, 252, 246), (150, 226, 255), (232, 252, 255)


def wing(b, side, root, span, lift, sweep, mats, count=7, long=1.0, fat=1.0, chord=1.0):
    """Крыло единым полотном: плечо, кисть и ряд маховых перьев. lift - взмах вверх в градусах, sweep - назад, span 0 сложено."""
    cover, quill, tip = mats
    a, s = math.radians(lift), math.radians(sweep)
    L = 15 * long * (0.45 + 0.55 * span)
    out = np.array([math.sin(s), math.sin(a), side * math.cos(a) * math.cos(s)])
    r = np.array(root, float)
    bend = r + out * L * 0.85 + np.array([-3.0 * span, 3.4 * span, 0]) * long
    a2 = a * 0.72 + 0.10
    out2 = np.array([math.sin(s) * 1.1 + 0.18, math.sin(a2), side * math.cos(a2) * math.cos(s)])
    hand = bend + out2 * L * 1.0
    b.limb([r, bend, hand], [3.6 * fat, 3.0 * fat, 1.7 * fat], cover, 2.4)
    back = np.array([0.50, -0.80 + 0.15 * math.sin(a), 0.0])                                 # перья свисают назад и вниз: полотно видно и сбоку
    for i in range(count):
        t = i / (count - 1)
        at = r + (bend - r) * min(1, t * 2) if t < 0.5 else bend + (hand - bend) * (t * 2 - 1)
        fan_ = back * (1 - t * 0.45) + out2 * (t * 0.62)
        fan_ /= np.linalg.norm(fan_)
        n = (9.5 + 6.5 * t) * long * chord * (0.62 + 0.38 * span)
        end = at + fan_ * n
        b.limb([at + fan_ * 1.5, at + fan_ * n * 0.62], [2.5 * fat, 2.2 * fat], cover if t < 0.22 else quill, 1.3)
        b.limb([at + fan_ * n * 0.62, end], [2.2 * fat, 0.7], tip if t > 0.42 else quill, 1.4)
    return hand + out2 * 13 * long * chord


def folded(b, side, x, y, z, long, mats, fat=1.0):
    """Сложенное крыло лежит вдоль бока, концы перьев скрещены у хвоста."""
    cover, quill, tip = mats
    b.ell((x, y, side * z), (6.5 * long, 5.0 * fat, 2.6), cover, 2.0, 14)
    for i in range(4):
        b.limb([(x + 1, y - 1.5 - i * 1.3, side * (z + 0.8)), (x + (11 + i * -1.4) * long, y + 1.2 - i * 2.1, side * (z - 1.0))], [2.4, 1.1], quill if i % 2 else tip, 1.2)


def airborne(p):
    return p["walk"] is not None


# ---------- грифон, 88 на 80: рыжая кошка с крыльями и клювом
def griffin(d, p):
    row, c, h, k, w = p["row"], p["coil"], p["hit"], p["fall"], p["walk"]
    b = Body(88, 80, 77, 46, yaw=33, pitch=20)
    b.base = 2
    fly = w is not None
    beat = math.sin(w * math.tau) if fly else 0.0
    up = 9 + 2.4 * beat if fly else 0.0
    span, lift = 0.0, 0.0
    tilt = 0.0
    if fly:
        span, lift = 1.0, 14 + 34 * -beat
    elif row == 0 and max(c, h) > 0:                                                    # когти: привстал и ударил лапой
        tilt, span, lift = 7 * c - 2 * h, 0.55 * max(c, h), 48
    elif row == 1:                                                                      # взмах: крылья за спину, потом вперёд
        span, lift, tilt = max(c, h), 54 * c + 2 * h, 6 * c + 2 * h
    elif row == 2:                                                                      # пике: припал, крылья вверх
        span, lift, tilt = max(c, h), 50 * c + 24 * h, -4 * c - 3 * h
        up = 3 * c + 6 * h
    if p["hurt"]:
        span, lift = 0.5 * p["hurt"], 40
    b.lift = up * (1 - k)
    b.squash = 1 - 0.52 * k
    b.shift = 3 * p["hurt"] + (3 * c - 7 * h if row in (0, 2) else 2 * c - 2 * h) + 3 * k
    y0 = lambda x: tilt * (-x / 14)
    P = lambda x, y, z: (x, y + y0(x), z)
    b.ell(P(3, 16.5, 0), (12.5, 6.6, 6.4), "fur", 2.6)
    b.ell(P(-8, 18.5, 0), (7.0, 7.8, 6.8), "down", 3.0)
    b.ell(P(12, 16.4, 0), (6.6, 7.4, 6.6), "fur", 2.6)
    step = lambda o: ((-math.cos((p["i"] / 4 + o) * math.tau) * 0.0), 0.0)
    for side in (-1, 1):                                                                # лапы: спереди птичьи, сзади кошачьи
        hz, fz = side * 4.6, side * 4.8
        if fly:
            b.limb([P(12, 13, hz), P(17, 9, hz), P(22, 8.5, hz)], [3.6, 2.5, 2.0], "fur", 1.6)
            b.limb([P(-9, 13, fz), P(-10, 8, fz), P(-6, 5.6, fz)], [3.0, 1.9, 1.7], "beak", 1.4)
        else:
            b.limb([P(12, 14, hz), (15.5, 8, hz), (12.5, 2.4, hz)], [4.2, 2.7, 2.2], "fur", 1.8)
            b.ell((10.6, 1.8, hz), (3.4, 1.9, 2.4), "fur2", 1.0)
            fx, fy = -9.5, 2.0
            if row == 0 and side == 1:
                fx, fy = mix((fx, fy), (-15, 25), c)[0], mix((fx, fy), (-15, 25), c)[1]
                if h:
                    fx, fy = mix((fx, fy), (-23, 9), h)
            elif row == 2:
                fx -= 5 * h
                fy += 4 * h
            b.limb([P(-8, 14, fz), P(-8.5 + (fx + 9.5) * 0.4, 8 + (fy - 2) * 0.55, fz), (fx, fy + 0.8, fz)], [3.4, 2.1, 1.9], "beak", 1.4)
            for t in (-1, 0, 1):
                b.limb([(fx - 0.5, fy, fz + t * 1.2), (fx - 4.0, fy - 1.0 + (1.6 if fy > 8 else 0), fz + t * 2.4)], [1.2, 0.6], "claw", 0.5)
    sway = math.sin(p["i"] * 1.2) * 1.8
    tail = [P(17, 18, 0), P(23, 15 + sway * 0.5, 1), P(27, 20 + sway, 2), P(28.5, 26 + sway, 1)]
    b.limb(tail, [2.2, 1.6, 1.3, 1.2], "fur", 1.0)
    b.ell(P(28.6, 28 + sway, 1), (2.6, 3.6, 2.6), "tip", 0.8)
    dip = 3.5 * (row == 2) * max(c, h) - (2 if row == 1 else 0) * c + p["breath"] * 0.5
    hx, hy = -15.5 - 2 * h, 31 - dip - 8 * k
    b.limb([P(-8, 21, 0), P(-12, 26, 0), P(hx + 1, hy - 1, 0)], [6.4, 5.4, 4.8], "down", 2.6)
    for i in range(5):                                                                  # воротник из перьев
        b.limb([P(-8 - i * 1.0, 24 - i * 2.6, 4.6), P(-9 - i * 0.6, 19.5 - i * 2.4, 6.2)], [1.9, 0.9], "down", 0.7)
    b.ell(P(hx, hy, 0), (5.6, 5.0, 4.9), "down", 1.4)
    gape = 1.8 * (h if row == 0 else c if row == 1 else h if row == 2 else 0) + (1.4 if p["hurt"] == 1 else 0)
    b.limb([P(hx - 4, hy + 0.6, 0), P(hx - 8.4, hy + 0.2, 0), P(hx - 10.2, hy - 3.4, 0)], [2.7, 2.1, 0.8], "beak", 0.8)
    b.limb([P(hx - 3.6, hy - 2.6, 0), P(hx - 7.4, hy - 3.0 - gape, 0)], [1.6, 0.8], "beak", 0.4)
    for side in (-1, 1):                                                                # кисточки ушей
        b.limb([P(hx + 1.6, hy + 3.4, side * 3.2), P(hx + 4.6, hy + 9.0, side * 4.4)], [1.9, 0.6], "quill", 0.6)
    set_ = ("down", "quill", "tip")
    if span < 0.12:
        for side in (-1, 1):
            folded(b, side, 0, 21.5, 6.2, 1.25, set_)
    else:
        for side in (-1, 1):
            wing(b, side, P(-4, 22, side * 4.2), span, lift, 16 + (22 * c - 34 * h if row == 1 else 24 * h if row == 2 else 0), set_, 7, 1.12, 1.0)
    d.a[:] = b.shade(MATS, tabby, {"quill": 0.02})
    put = pen(d, b)
    u, v, _ = b.spot(P(hx - 2.6, hy + 1.2, 4.2))
    if p["blink"] or k > 0.5 or p["hurt"] == 1:
        put(INK, (u - 1, v), (u, v), (u + 1, v))
    else:
        put(INK, (u - 1, v - 1), (u, v - 1), (u + 1, v - 2), (u - 1, v), (u + 1, v), (u, v + 1))
        put((255, 206, 84), (u, v))
    u, v, _ = b.spot(P(hx - 7.4, hy + 1.2, 1.8))
    put(MATS["beak"][4], (u, v))


def tabby(name, q, n, w):
    """Полосы на шкуре и светлый живот."""
    name = name.copy()
    fur = name == "fur"
    name[fur & (w[..., 1] < 12.5) & (n[..., 1] < 0.2) & (w[..., 0] > -4) & (w[..., 0] < 10)] = "fur2"
    name[(name == "down") & (np.sin(w[..., 1] * 1.1 + w[..., 0] * 0.5) > 0.86) & (w[..., 0] > -14)] = "quill"
    return name


# ---------- каменная птица, 60 на 54: плоские камни, между ними синий свет
def stone(d, p):
    row, c, h, k, w = p["row"], p["coil"], p["hit"], p["fall"], p["walk"]
    b = Body(60, 54, 51, 33, yaw=36, pitch=17)
    b.base = 2
    hop = abs(math.sin(w * math.tau)) if w is not None else 0.0
    b.lift = 3.4 * hop
    b.shift = 2.5 * p["hurt"] + (3 * c - 7 * h if row == 0 else 0)
    shut = max(c, h) if row == 2 else 0.0                                               # складывается в столб
    lean = (-3 * c + 6 * h) if row == 0 else 0.0
    up = max(c, h) if row == 1 else 0.0
    loose = k
    wob = lambda n: math.sin(p["i"] * 1.3 + n * 2.1) * (0.5 if w is None else 1.2) * (1 - shut)
    fallen = lambda x, y, z, n: (x + loose * (9 * math.sin(n * 2.4) - 1), y * (1 - loose) + 2.2 * loose, z + loose * 8 * math.cos(n * 2.4))
    gap = 1.0 + 0.6 * p["breath"] + 0.9 * up
    y = 2.0
    for side in (-1, 1):
        lift = (max(0, math.sin((w + (0.5 if side > 0 else 0)) * math.tau)) * 3 if w is not None else 0)
        b.slab(fallen(-1.5 * (1 - shut), 1.8 + lift, side * 3.8 * (1 - shut * 0.4), side + 3), (3.8, 1.6, 2.7), "slab2", 0.4, 10 * side)
        b.limb([fallen(0, 3, side * 3.2, 1), fallen(0.6, 7.5, side * 2.6, 2)], [1.4, 1.3], "core", 0.3)
    stack = [(1.6, 9.6, 9.4, 1.9, 7.0, 6), (0.2, 16.0, 10.4, 1.9, 7.8, -9), (-1.8, 22.4, 7.8, 1.8, 6.0, 9)]
    for n, (x, yy, a, t, e, turn) in enumerate(stack):
        x2 = x * (1 - shut) - lean * n * 0.42
        yy = yy + gap * n * 0.5 - shut * n * 1.0
        a2, e2 = a + (7.6 - a) * shut, e + (6.6 - e) * shut
        b.slab(fallen(x2 + wob(n) * 0.4, yy, wob(n + 4) * 0.4, n), (a2, t, e2), "slab" if n % 2 else "slab2", 0.5, turn * (1 - shut) + wob(n) * 2, lean * 0.9)
        if n and loose < 0.4:
            b.ell((x2 + lean * 0.2, yy - 3.3, 0), (a2 * 0.84, 2.3, e2 * 0.86), "core", 0.3)
    hx, hy = (-6.6 * (1 - shut) - lean * 2.0), 30.4 + gap * 1.6 - shut * 4.2 - lean * 0.5
    if loose < 0.3:
        b.ell((hx * 0.8 - 0.6, hy - 3.8, 0), (4.4, 2.4, 3.8), "core", 0.3)
    b.slab(fallen(hx, hy, 0, 7), (5.4, 3.1, 4.4), "slab", 0.6, wob(6) * 4, lean * 1.4)
    b.slab(fallen(hx + 2.0, hy + 3.4 - shut, 0, 8), (4.2, 1.1, 3.4), "slab2", 0.4, 14, 0)
    if shut < 0.75:
        b.shard(fallen(hx - 3.6, hy - 0.2, 0, 9), fallen(hx - 11.5, hy - 2.0 - lean * 0.6, 0, 9), 2.6, "slab2", 0.3, 0.8, 0.15)
    for side in (-1, 1):                                                                # крылья из трёх плит
        for n in range(3):
            r = n / 2
            z = side * (7.6 + (3.0 + 4.6 * up) * n * (1 - shut))
            yy = 20.5 - n * 3.6 * (1 - up) + n * 6.0 * up + 2 * hop * n
            b.slab(fallen(1.6 + n * 2.4 * (1 - shut), yy, z * (1 - shut * 0.35), n + 11 * side), (5.2 - n * 0.7, 1.3 + 0.9 * (1 - up), 2.6 + up), "slab" if n % 2 == 0 else "slab2", 0.4, 12 * side, -28 * (1 - up) * (1 - shut))
        if up > 0.3:
            b.limb([(1.5, 21, side * 6), (4, 30, side * 16)], [1.3, 1.0], "core", 0.3)
    b.slab(fallen(11.5 * (1 - shut * 0.5), 11.5, 0, 5), (4.6 * (1 - shut * 0.5), 1.2, 4.2), "slab2", 0.4, 0, -22)
    d.a[:] = b.shade(MATS, lichen, {"slab2": 0.03})
    put = pen(d, b)
    glow = (names := b.names) == "core"
    lit = 0 if max(c, h) > 0.6 or p["breath"] else 1
    if k > 0.6:
        d.a[glow] = (*MATS["core"][4], 255)
    else:
        near = glow & (np.roll(glow, 1, 1) | np.roll(glow, -1, 1))
        d.a[near] = (*MATS["core"][1 + lit], 255)
    if k < 0.6 and shut < 0.75:
        u, v, _ = b.spot((hx - 3.4, hy + 0.6, 4.2))
        put(INK, (u - 1, v - 1), (u, v - 1), (u + 1, v - 1), (u - 1, v), (u + 1, v), (u, v + 1))
        put(SPARK if not p["blink"] else INK, (u, v))


def lichen(name, q, n, w):
    name = name.copy()
    top = np.isin(name, ("slab", "slab2")) & (n[..., 1] > 0.7)
    name[top & (noise(w * 1.1, 4.0) > 0.42)] = "moss"
    return name


# ---------- Буревестник, 196 на 150: тёмно-синяя птица, по краям крыльев молнии, хохолок короной
W, H = 196, 150


def storm(d, p):
    row, c, h, k, w = p["row"], p["coil"], p["hit"], p["fall"], p["walk"]
    roar = 1.0 if p["special"] else 0.0
    b = Body(W, H, 143, 100, yaw=36, pitch=21)
    b.base = 3
    t = w * math.tau if w is not None else (p["i"] % 8) / 8 * math.tau if not (c or h or k or p["hurt"]) else 0.0
    beat = math.sin(t)
    if w is None and not (c or h or k or p["hurt"] or roar):
        beat = (0.7, 0.1, -0.7, -0.1)[p["i"] % 4]
    span, lift, sweep, up, tilt = 1.0, 22 - 26 * beat, 6, 15 + 3.0 * beat, 0.0
    legs = 0.0
    if row == 0 and max(c, h):                                                         # когти вперёд
        lift, up, tilt, legs = 46 * c + 30 * h, 19 * c + 9 * h, 9 * c + 3 * h, max(c * 0.6, h)
    elif row == 1 and max(c, h):                                                       # пике: крылья сложены назад
        lift, sweep, up, tilt = 40 * c + 14 * h, 10 + 48 * h, 22 * c + 7 * h, 3 * c - 7 * h
    elif row == 2 and max(c, h):                                                       # хлопок ветром
        lift, sweep, up, tilt = 58 * c - 12 * h, 22 * c - 30 * h, 17 + 3 * c, 8 * c + 3 * h
    elif row == 3 and max(c, h):                                                       # зовёт молнию: раскрылась вверх
        lift, sweep, up, tilt = 34 * c + 50 * h, 4, 16 + 6 * c, 10 * max(c, h)
    if roar:
        lift, tilt, up = 46 + 6 * math.sin(p["i"] * 2), 11, 18
    if p["hurt"]:
        lift, tilt = 50, 6 * p["hurt"]
    b.lift = up * (1 - k)
    b.squash = 1 - 0.46 * k
    lift = lift * (1 - k) - 8 * k
    b.shift = 4 * p["hurt"] + (5 * c - 12 * h if row in (0, 1) else 0)
    P = lambda x, y, z: (x, y + tilt * (-x / 16), z)
    b.ell(P(3, 30, 0), (17, 10.5, 10.5), "storm", 3.4)
    b.ell(P(-9, 33, 0), (11.5, 12.0, 10.8), "belly", 4.0)
    b.ell(P(-3, 37, 0), (12, 8.5, 10.6), "storm", 3.0)
    for i, z in enumerate((-9, -4.5, 0, 4.5, 9)):                                       # хвост веером, крайние перья длиннее
        n = 36 + abs(i - 2) * 4
        s = math.sin(p["i"] * 0.8 + i) * 1.0
        b.limb([P(16, 29, z * 0.4), P(26, 26 + s * 0.5, z * 0.9), P(n, 23 + s, z * 1.5)], [4.4, 3.7, 1.6], "storm2" if i % 2 else "storm", 1.6)
        b.limb([P(n - 3, 23.4 + s, z * 1.45), P(n + 4.5, 22.4 + s, z * 1.7)], [1.8, 0.7], "edge", 0.6)
    for side in (-1, 1):
        z = side * 5.4
        if legs:
            knee, foot = P(-10 - 5 * legs, 20, z), P(-19 - 9 * legs, 17 - 7 * h, z * 1.4)
        else:
            knee, foot = P(-1, 17, z), P(4, 10.5, z * 1.1)
        b.limb([P(0, 24, z), knee], [5.0, 3.0], "storm2", 2.0)
        b.limb([knee, foot], [2.2, 1.9], "crest", 0.8)
        for q in (-1, 0, 1):
            tip = (foot[0] - (6 if legs else 3.4), foot[1] - (2.6 if legs else 4.0), foot[2] + q * 3.4)
            b.limb([foot, tip], [1.8, 0.7], "claw", 0.6)
        b.limb([foot, (foot[0] + 3.6, foot[1] - 2.6, foot[2])], [1.5, 0.6], "claw", 0.5)
    dip = 6 * h if row == 1 else -3 * c if row == 3 else 0
    hx, hy = -23 - (5 * h if row in (0, 1) else 0) + 3 * c, 50 - dip - 10 * k + 0.8 * p["breath"]
    b.limb([P(-9, 39, 0), P(-17, 45, 0), P(hx + 2, hy - 1, 0)], [9.6, 7.8, 6.8], "storm", 3.4)
    for i in range(6):                                                                  # светлая манишка перьями
        b.limb([P(-17 + i * 0.6, 43 - i * 3.0, 4.6), P(-18.5 + i * 1.6, 37.5 - i * 3.0, 6.4)], [2.6, 1.1], "belly", 1.0)
    b.ell(P(hx, hy, 0), (8.6, 5.8, 6.2), "storm", 1.8)
    for side in (-1, 1):                                                                # нависшая бровь
        b.limb([P(hx - 6.4, hy + 2.6, side * 3.4), P(hx + 1.6, hy + 4.8, side * 5.4)], [1.7, 1.5], "storm2", 0.5)
    gape = 3.2 * max(h if row in (0, 1, 3) else 0, c if row == 2 else 0, roar, 0.7 * p["hurt"])
    b.limb([P(hx - 5.6, hy + 0.8, 0), P(hx - 13.4, hy + 0.2, 0), P(hx - 16.6, hy - 5.0, 0)], [3.1, 2.3, 0.7], "crest", 1.0)
    b.limb([P(hx - 5.0, hy - 3.4, 0), P(hx - 11.2, hy - 4.0 - gape, 0)], [1.8, 0.8], "crest", 0.5)
    crown = 1.0 + 0.35 * max(c if row == 3 else 0, roar)
    for i, (x, q) in enumerate(((-2.0, 5), (0.8, 8), (3.6, 8), (6.0, 5))):            # хохолок короной
        s = math.sin(p["i"] * 1.1 + i) * 0.8
        for side in (-1, 1):
            b.limb([P(hx + x, hy + 4.6, side * 1.8), P(hx + x + 9.0 + i * 1.5, hy + 4 + q * crown + s, side * (2.6 + i * 0.5))], [2.3, 0.7], "edge" if i % 2 else "storm", 0.8)
    set_ = ("storm", "storm2", "storm2")
    tips = []
    for side in (-1, 1):
        root = P(-5, 40, side * 7)
        tips.append(wing(b, side, root, span * (1 - 0.35 * k), lift, sweep, set_, 11, 2.3, 1.35, 1.02))
    d.a[:] = b.shade(MATS, thunder(max(c if row in (2, 3) else 0, h if row == 3 else 0, roar)), {"storm2": 0.02})
    put = pen(d, b)
    u, v, _ = b.spot(P(hx - 3.6, hy + 1.8, 5.8))
    if k > 0.5 or p["hurt"] == 1 or p["blink"]:
        put(INK, *[(u + i, v) for i in range(-2, 3)])
    else:
        put(INK, *[(u + i, v - 2 + (i > 0) - (i > 1)) for i in range(-2, 3)], (u - 2, v), (u - 2, v - 1), (u + 2, v), (u - 1, v + 1), (u, v + 1), (u + 1, v + 1))
        put(HOT, (u - 1, v), (u, v), (u - 1, v - 1), (u, v - 1))
        put(SPARK, (u + 1, v))
    if k < 0.8:                                                                         # молнии бегут по концам маховых перьев
        rnd = np.random.default_rng(int(p["i"]) * 13 + row * 5 + int(c * 7))
        far = np.isin(b.names, ("edge",))
        ys, xs = np.nonzero(far)
        for _ in range(3 + round(5 * max(c, h, roar))):
            if len(ys) == 0:
                break
            i = int(rnd.integers(0, len(ys)))
            x, y = float(xs[i]), float(ys[i])
            for j in range(6):
                q = [(x, y), (x + 1, y)] if j % 2 else [(x, y), (x, y + 1)]
                for a_, b_ in q:
                    a_, b_ = int(a_), int(b_)
                    if 0 <= a_ < W and 0 <= b_ < H:
                        d.a[b_, a_] = (*(HOT if j < 3 else SPARK), 255)
                x += rnd.choice((-1, 1, 2, -2))
                y += rnd.choice((-1, 1, 1))


def thunder(power):
    """Край крыла белый от молний, грудь светится перед ударом."""
    def tint(name, q, n, w):
        name = name.copy()
        far = np.abs(w[..., 2]) + np.maximum(w[..., 0], 0) * 0.45
        wide = np.isin(name, ("storm2",)) & (np.abs(w[..., 2]) > 14)
        name[wide & (far + noise(w * 0.9, 2.0) * 4 > 49)] = "edge"
        row = np.isin(name, ("storm", "storm2")) & (np.abs(w[..., 2]) > 12) & (np.abs(w[..., 2]) < 36) & (np.sin(np.abs(w[..., 2]) * 0.75 + w[..., 0] * 0.35) > 0.90)
        name[row] = "belly"
        r = np.linalg.norm((w - np.array([-14, 34, 0])) / np.array([8, 9, 9]), axis=-1)
        if power > 0.3:
            name[np.isin(name, ("belly", "storm")) & (r < 0.5 + 0.7 * power) & (w[..., 0] < -8)] = "edge"
        return name
    return tint


JOBS = {"griffin": (griffin, 88, 80, NEW), "stone_bird": (stone, 60, 54, NEW), "boss_stormbird": (storm, W, H, boss_rows())}


def part(job):
    name, r = job
    draw, w, h, rows = JOBS[name]
    return name, r, np.array(sheet(draw, w, h, [rows[r]]))


if __name__ == "__main__":
    import sys
    from PIL import Image
    names = sys.argv[1:] or list(JOBS)
    done = {n: {} for n in names}
    with ProcessPoolExecutor(8) as pool:                                                # ряды считаются порознь
        for name, r, a in pool.map(part, [(n, r) for n in names for r in range(len(JOBS[n][3]))]):
            done[name][r] = a
    for n in names:
        Image.fromarray(np.vstack([done[n][r] for r in sorted(done[n])])).save(OUT / (n + ".png"))

"""Постройки Стеклянных песков из трёхмерных блоков: python art/buildings/sands.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from blocks import R, Scene, render, rx, ry, rz, shadow, wall
from build import OUT, door
from road import rim

R.update(clay=["ecd3a0", "cda873", "a98255", "7c5b40", "4d382d"], clay2=["dcbd88", "bd9663", "96714b", "6e5039", "46332a"], glass=["f2f8dc", "b9dcbc", "82b39c", "4f857a", "2d5552"],
         amber=["ffe2a0", "e8b060", "b97c42", "7e5030", "482f24"], sun=["fffbe0", "f6e6a6", "cfe0c4", "8fb8ac", "4d7a78"], cloth=["d98a5c", "b4633f", "8a4634", "5f302b", "3a2020"],
         blue=["8fb6c0", "5f8f9f", "44707f", "31535f", "223a45"], bush=["a7a878", "82875c", "636c4a", "48523c", "2e372d"], bark=["b09a80", "86705a", "655242", "4a3b32", "2f2623"])


def cut(s):
    """Всё, что ниже земли, не видно: вмёрзшее в стекло."""
    s.P = [(np.vstack([N, [0, 0, -1]]), np.append(d, 0.0), m, l) for N, d, m, l in s.P]
    return s


def block(s, x0, x1, y0, y1, z0, z1, mat="clay"):
    """Глинобитная стена: крупные гладкие куски, у низа темнее от песка."""
    r = s.rng
    s.box(((x0+x1)/2, (y0+y1)/2, (z0+z1)/2), (x1-x0-2, y1-y0-2, z1-z0), "clay2")
    z = z0
    while z < z1 - .5:
        hh = min(9, z1 - z); x = x0 - r.random() * 10
        while x < x1:
            n = r.choice([13, 17, 22]); a, b = max(x, x0), min(x + n, x1); x += n
            if b - a > 1: s.box(((a+b)/2, y0 + 1, z + hh/2), (b-a+.2, 2 + r.choice([0, .3, .6]), hh + .2), mat if r.random() < .82 else "clay2")
        y = y0
        while y < y1:
            n = r.choice([11, 15, 19]); b = min(y + n, y1); s.box((x1 - 1, (y+b)/2, z + hh/2), (2 + r.choice([0, .3, .6]), b-y+.2, hh + .2), mat if r.random() < .82 else "clay2"); y = b
        z += hh


def parapet(s, x0, x1, y0, y1, z):
    s.box(((x0+x1)/2, (y0+y1)/2, z), (x1-x0, y1-y0, 2), "clay2")
    for y in (y0 + 1.5, y1 - 1.5): s.box(((x0+x1)/2, y, z + 3), (x1-x0, 3, 6), "clay")
    for x in (x0 + 1.5, x1 - 1.5): s.box((x, (y0+y1)/2, z + 3), (3, y1-y0, 6), "clay")
    for x in (x0 + 2, x1 - 2): s.box((x, y0 + 2, z + 7), (5, 5, 4), "clay")


def pane(s, x, y, z, w=8, h=9):
    """Окошко с цветным стеклом в глубокой нише: толстые стены держат прохладу."""
    s.box((x, y, z), (w + 4, 2.4, h + 4), "clay2", lift=1); s.box((x, y - .6, z), (w, 2.4, h), "glass")
    s.box((x - w/4, y - 1, z - h/4), (w/2, 2.2, h/2), "amber"); s.box((x, y - 1.4, z), (1, 2.2, h), "wood"); s.box((x, y - 1.4, z), (w, 2.2, 1), "wood")


def cloth(s, x0, x1, y0, y1, z, mats=("cloth", "sail"), sag=3.0, tilt=0.0, n=9):
    """Полотняный навес: полосы провисают между жердями."""
    for i in range(n):
        for j in range(5):
            u, v = (i + .5) / n, (j + .5) / 5
            q = sag * math.sin(math.pi * u) * (0.55 + .45 * math.sin(math.pi * v))
            s.box((x0 + (x1-x0) * u, y0 + (y1-y0) * v, z - q + tilt * v), ((x1-x0)/n + .4, (y1-y0)/5 + .6, 1.4), mats[(i // 1) % 2])
    for i in range(n): s.box((x0 + (x1-x0) * (i + .5) / n, y0, z - sag * math.sin(math.pi * (i+.5)/n) - 2.6), ((x1-x0)/n - .5, 1.2, 4.6 - i % 2), mats[i % 2])


def dune_house():
    """Дом стекловара: толстые глиняные стены, плоская крыша, где спят ночью, лестница и цветные окошки."""
    s = Scene(71); w = 64; dp = 34
    block(s, 0, w, 0, dp, 0, 36); parapet(s, -1, w + 1, -1, dp + 1, 36)
    for i in range(6): s.box((6 + i * 10.4, -3, 32), (2.6, 7, 2.6), "bark")                    # концы потолочных жердей
    block(s, 6, 34, 10, dp - 2, 38, 58); parapet(s, 5, 35, 9, dp - 1, 58); pane(s, 20, 9.4, 48, 7, 8)
    door(s, 16, -.6); pane(s, 48, -.4, 19)
    cloth(s, 4, 30, -13, 0, 27, sag=1.4, tilt=3, n=5)
    for x in (5, 29): s.box((x, -12.5, 13), (1.8, 1.8, 26), "bark")
    for z in range(3, 44, 6): s.box((58, -5 + z * .1, z), (9, 1.4, 1.6), "bark")
    for x in (53.6, 62.4): s.box((x, -3, 22), (1.8, 1.8, 46), "bark", rx(-.1))
    s.box((44, 16, 42), (12, 14, 3), "blue"); s.box((44, 11, 44), (10, 4, 3), "sail")          # постель на крыше
    return s


def glassworks():
    """Стекольня: купольная печь с горящим устьем, труба, под навесом готовые листы и выдувальные трубки."""
    s = Scene(73); cy = 24
    n = 18
    for i, (r0, z) in enumerate(((27, 0), (27, 8), (25.5, 16), (22.5, 24), (18, 31), (11.5, 36.5))):
        s.frustum((0, cy, z), r0, (27, 25.5, 22.5, 18, 11.5, 5)[i], (8, 8, 8, 7, 5.5, 3)[i], "clay" if i % 2 else "clay2", n)
    s.frustum((8, cy + 10, 26), 6.5, 5, 44, "clay", 10); s.frustum((8, cy + 10, 69), 6.6, 6.6, 3, "clay2", 10)
    s.box((0, -4, 9), (22, 5, 19), "stone"); s.box((0, -5.6, 9), (14, 4, 13), "dark"); s.box((0, -7, 6), (12, 3, 6), "glow"); s.box((0, -6.6, 11), (8, 3, 4), "glow", lift=1)
    s.box((0, -9, 1.4), (28, 8, 3), "stone")
    x0, x1 = 30, 78
    for x in (x0 + 2, x1): s.box((x, -6, 14), (2.6, 2.6, 28), "bark"); s.box((x, 28, 17), (2.6, 2.6, 34), "bark")
    cloth(s, x0, x1 + 2, -9, 30, 28, ("blue", "sail"), 2.4, 6, 9)
    s.box((54, 10, 8), (40, 13, 2.4), "plank")
    for x in (37, 71): s.box((x, 10, 4), (2.4, 10, 8), "wood")
    for x, z, m in ((42, 13, "glass"), (49, 12, "amber"), (56, 14, "glass"), (64, 12, "blue")): s.frustum((x, 9, 9.4), 3, 1.6, z - 7, m, 8)
    for i in range(5): s.box((40 + i * 2.2, -3, 9), (1.4, 14, 17), "glass", ry(.12))          # листы стекла на ребре
    s.box((46, -5, 1), (18, 4, 2.4), "wood")
    for i in range(3): s.box((66 + i * 3, -4, 14), (1.1, 1.1, 30), "iron", ry(.10 * i - .1))
    return s


def shade():
    """Навес каравана: под ним пережидают полдень. Жерди врыты и растянуты верёвками, внутри скамья и ковёр."""
    s = Scene(75); w = 84; dp = 34
    s.box((w/2, dp/2, .6), (w - 22, dp - 10, 1.2), "cloth"); s.box((w/2, dp/2, 1.3), (w - 32, dp - 18, 1), "amber")
    for x in (2, w/2, w - 2):
        s.box((x, 0, 15), (2.8, 2.8, 30), "bark"); s.box((x, dp, 18), (2.8, 2.8, 36), "bark")
    cloth(s, -3, w/2, -3, dp + 3, 31, ("cloth", "sail"), 3.2, 6, 8); cloth(s, w/2, w + 3, -3, dp + 3, 31, ("cloth", "sail"), 3.2, 6, 8)
    for x, q in ((-9, .45), (w + 9, -.45)): s.box((x, 0, 13), (.9, .9, 30), "rope", ry(q)); s.box((x + (-6 if x < 0 else 6), 0, 1.5), (3, 3, 4), "bark")
    s.box((22, dp - 8, 5), (26, 7, 2.4), "plank"); [s.box((x, dp - 8, 2), (2.4, 6, 4), "wood") for x in (12, 32)]
    return s


def dew_trap():
    """Рососборник: наклонные листы стекла на раме, ночью по ним стекает роса, внизу каменное корыто."""
    s = Scene(77)
    for x in (0, 24, 48, 72): s.box((x, 14, 14), (2.6, 2.6, 28), "bark"); s.box((x, 4, 12), (2, 2, 27), "bark", rx(-.5))
    for i in range(3):
        c = (12 + i * 24, 4, 20)
        s.box(c, (21, 1.4, 27), "glass", rx(-.72)); s.box((c[0], c[1] - 1.2, c[2] - .6), (22.6, 1, 28.6), "bark", rx(-.72)) if False else None
        for a in (-10.6, 10.6): s.box((c[0] + a, c[1] - .5, c[2]), (1.6, 2.4, 28), "wood", rx(-.72))
        s.box((c[0] - 4, c[1] - .9, c[2] + 2), (3, 1.4, 20), "sun", rx(-.72)); s.box((c[0] + 3, c[1] - .9, c[2] - 3), (1.4, 1.4, 14), "sun", rx(-.72))
    wall(s, -3, 76, -13, 0, 8, "stone", row=4, ln=9); s.box((36.5, -7, 4), (79, 10, 8), "stone2")
    s.box((36.5, -7.5, 8.2), (72, 6.4, .8), "water"); s.box((26, -7.5, 8.7), (20, 1, .4), "water", lift=-1); s.box((36.5, -12.6, 8), (80, 2, 2), "stone"); s.box((36.5, -2, 8), (80, 2, 2), "stone")
    return s


def way_pole():
    """Веха: дорогу заносит, поэтому вдоль неё стоят жерди с флажками."""
    s = Scene(79)
    s.box((0, 0, 21), (2.4, 2.4, 42), "bark")
    for i in range(5): s.box((2.6 + i * 2.8, -.3, 37 - i * .7), (3, 1, 8.4 - i * 1.4), "cloth", lift=i % 2)
    for x, y, q in ((-4, -2, 5), (3, -4, 4.4), (5, 2, 4), (-3, 3, 4)): s.box((x, y, q/2 - .4), (q * 1.3, q, q), "clay2", rz(x))
    return s


def disc(s, c, M, r, th, mat, lift=0, n=22):
    """Ровный круг без швов: призма, повёрнутая как рама."""
    N = [M @ np.array([math.cos(math.tau * k / n), 0, math.sin(math.tau * k / n)]) for k in range(n)] + [M[:, 1], -M[:, 1]]
    s.add(N, [r + q @ c for q in N[:n]] + [th / 2 + q @ c for q in N[n:]], mat, lift)


def mirror(side):
    """Зеркало солнечной печи: лист стекла в медной раме на поворотной станине."""
    s = Scene(81)
    s.box((0, 0, 1.6), (34, 16, 3.2), "wood"); s.box((0, 0, 4), (12, 12, 4), "stone")
    for x in (-19, 19): s.box((x, 2, 17), (3, 4, 32), "wood")
    M = rz(side * .5) @ rx(-.32)
    c = np.array([0, 0, 27.0])
    n = 20
    for k in range(n):
        a = math.tau * (k + .5) / n
        s.box(c + M @ np.array([math.cos(a) * 18.6, 0, math.sin(a) * 18.6]), (3, 4.4, 2 * 18.6 * math.sin(math.pi/n) + .8), "amber", M @ ry(-a))
    disc(s, c, M, 17.6, 1.6, "glass"); disc(s, c + M @ np.array([1.5, -.3, -1.5]), M, 13.6, 1.6, "glass", 1); disc(s, c + M @ np.array([-1, -.6, 1]), M, 10.5, 1.6, "glass")
    for a, l in ((-5, 20), (0, 25)): s.box(c + M @ np.array([a, -1.7, a * .6]), (2.6 if a else 1.2, .8, l), "sun", M @ ry(.7))
    s.box((-19, 0, 27), (5, 5, 5), "amber"); s.box((19, 0, 27), (5, 5, 5), "amber")
    return s


def crucible():
    """Тигель: каменная чаша, куда зеркала собирали солнце. В ней навсегда застыло последнее стекло."""
    s = Scene(83)
    s.frustum((0, 12, 0), 20, 17, 7, "stone2", 16); s.frustum((0, 12, 7), 17, 20, 8, "stone", 16)
    s.frustum((0, 12, 14.4), 16, 16, 1.2, "glass", 16); s.frustum((-3, 10, 15.4), 8, 7, .8, "sun", 10)
    for x, z in ((6, 7), (2, 12), (-8, 5)): s.frustum((x, 13, 15), 2.6, .4, z, "glass", 5)
    return s


def panes():
    """Нарезанное стекло: листы на деревянных козлах и ящик с соломой."""
    s = Scene(85)
    s.box((20, 6, 2), (44, 13, 3.4), "wood")
    for x in (0, 40): s.box((x, 6, 11), (2.6, 12, 22), "wood")
    for i in range(8): s.box((5 + i * 4.2, 6, 12), (1.6, 15, 18 - (i % 3) * 2), "glass", ry(.16), lift=i % 2)
    s.box((20, -.8, 21), (43, 1.6, 2), "wood")
    return s


def shaft():
    """Верблюжий воз, вмёрзший в стекло: борт торчит углом, колесо и дуга над тентом."""
    s = Scene(87); M = ry(.30) @ rx(.10); c = np.array([0, 10, 5.0])
    at = lambda x, y, z: c + M @ np.array([x, y, z], float)
    s.box(at(0, 0, 0), (62, 26, 4), "plank", M)
    for i in range(7): s.box(at(-27 + i * 9, -13, 7), (8.4, 2, 12), "plank", M, i % 2); s.box(at(-27 + i * 9, 13, 7), (8.4, 2, 12), "wood", M)
    for x in (-24, -6, 12):
        for k in range(7):
            a = math.pi * (k + .5) / 7
            s.box(at(x, math.cos(a) * 13, 12 + math.sin(a) * 15), (1.8, 1.8, 7), "bark", M @ rx(a))
    for k in range(4):
        a = math.pi * (k + .5) / 7
        s.box(at(-15, -math.cos(a) * 13.6, 12 + math.sin(a) * 15.6), (19, 1.2, 6.8), "sail", M @ rx(-a + math.pi) if False else M @ rx(math.pi - a), k % 2)
    rim(s, at(-20, -17, 2), 11, 3, 12, .3, M); rim(s, at(20, -17, 2), 11, 3, 12, .3, M)
    for x, z, q in ((-40, 13, .5), (-35, 8, -.4), (38, 10, .5), (44, 7, -.3), (4, 7, .3)): s.frustum((x, -8, 0), 3.4, .4, z, "glass", 5)
    return cut(s)


def limb(s, p, a, b, n, th):
    """Кривая ветка саксаула: короткие звенья, на концах пучки серо-зелёных прутьев."""
    r = s.rng
    for _ in range(3):
        a += r.uniform(-.34, .34); b += r.uniform(-.2, .2); L = 4.2 + n
        d = np.array([math.sin(a), b * .5, math.cos(a)]); q = p + d * L
        s.box((p + q) / 2, (th, th, L + 1.4), "bark", ry(a)); p = q
    if n:
        for k in (-1, 1): limb(s, p, a + k * r.uniform(.35, .75), b + r.uniform(-.8, .8), n - 1, max(1.3, th * .68))
    else:
        for _ in range(15):
            q = a + r.uniform(-1.5, 1.5); L = r.uniform(5, 10)
            s.box(p + np.array([math.sin(q), r.uniform(-.4, .4), math.cos(q)]) * L * .5, (1.3, 1.3, L), "bush", ry(q), r.choice([0, 0, 1]))


def saxaul():
    s = Scene(94)
    limb(s, np.array([0, 4, 0.]), -.35, 0, 2, 4.2); limb(s, np.array([1, 5, 0.]), .55, .2, 1, 3.2)
    return s


def spikes():
    """Стеклянные брызги: в этом месте звон ударил в песок и застыл."""
    s = Scene(91)
    for x, y, q, z, r in ((0, 4, .05, 30, 5), (-9, 2, -.42, 21, 4.2), (9, 3, .46, 23, 4.2), (-4, -4, -.2, 14, 3.6), (5, -5, .3, 12, 3.2), (15, 0, .8, 10, 2.8), (-15, 1, -.8, 9, 2.6)):
        M = ry(q); i = len(s.P); s.frustum((0, 0, 0), r, .3, z, "glass", 5)
        N, d, m, l = s.P[i]; N = N @ M.T; s.P[i] = (N, d + N @ np.array([x, y, 0.]), m, l)
    return cut(s)


def arch(state):
    """Проём в стене мастера: 0 — заготовка, забитая камнем; 1 — дверь; 2 — открытая дверь, внутри лампа и чертёжный стол."""
    s = Scene(97)
    for x in (-15, 15):
        for i in range(4): s.box((x, 0, 4 + i * 7), (6, 3.4, 6.8), "clay" if i % 2 else "clay2")
    for k in range(7):
        a = math.pi * (k + .5) / 7
        s.box((math.cos(a) * 15, 0, 28 + math.sin(a) * 15), (6, 3.6, 7), "clay" if k % 2 else "clay2", ry(-a))
    fill = ["clay2", "wood", "dark"][state]
    s.box((0, 2.4, 14), (24, 2, 28), fill)
    for k in range(6): a = math.pi * (k + .5) / 6; s.box((math.cos(a) * 6, 2.4, 28 + math.sin(a) * 6), (12, 2, 7.2), fill, ry(-a))
    if state == 0:
        for x, z, w in ((-6, 5, 11), (6, 6, 11), (0, 14, 13), (-8, 21, 8), (6, 22, 10), (-1, 30, 12)): s.box((x, 1.2, z), (w, 2, 7), "clay2", lift=1 if w > 11 else 0)
    if state == 1:
        for i in range(5): s.box((-9.6 + i * 4.8, 1, 17), (4.4, 2, 34 - abs(i - 2) * 3), "plank", lift=i % 2)
        for z in (9, 25): s.box((0, -.4, z), (22, 1.4, 2.4), "amber")
        s.box((0, -.6, 20), (6, 1.6, 6), "glass", ry(.78)); s.box((7, -1, 15), (2, 2, 4), "amber")
    if state == 2:
        s.box((0, 1.4, 4), (24, 1, 7), "clay2"); s.box((-3, .6, 9), (14, 2, 2), "plank"); s.box((-3, .4, 11), (10, 1.6, 2.4), "sail"); s.box((-8, .8, 4), (1.6, 1, 9), "wood"); s.box((3, .8, 4), (1.6, 1, 9), "wood")
        s.box((6, .6, 27), (5, 2, 6), "glow"); s.box((6, .6, 31.4), (7, 2, 2), "amber"); s.box((-13, -5, 16), (3, 11, 31), "plank")
    return s


# имя: модель, ширина, высота, ноль модели (x, y)
SPEC = {"dune_house": (dune_house, 96, 104, 10, 94), "glassworks": (glassworks, 132, 104, 34, 92), "sand_shade": (shade, 126, 76, 20, 68), "dew_trap": (dew_trap, 98, 60, 10, 48),
        "way_pole": (way_pole, 34, 52, 10, 46), "sun_mirror_l": (lambda: mirror(1), 60, 64, 30, 56), "sun_mirror_r": (lambda: mirror(-1), 60, 64, 30, 56), "crucible": (crucible, 56, 50, 28, 44),
        "glass_panes": (panes, 60, 38, 8, 32), "sunk_wagon": (shaft, 116, 62, 58, 52), "saxaul": (saxaul, 100, 62, 56, 57), "glass_spikes": (spikes, 54, 44, 27, 38)}


def one(name):
    if name.startswith("sand_arch"):
        k = int(name[-1])
        render(arch(k), 44, 56, 20, 51).save(OUT / f"sand_arch{k}.png", optimize=True)
        return
    make, w, h, ox, oy = SPEC[name]
    s = make()
    render(s, w, h, ox, oy).save(OUT / f"{name}.png", optimize=True)
    shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    names = sys.argv[1:] or [*SPEC, "sand_arch0", "sand_arch1", "sand_arch2"]
    with ProcessPoolExecutor(6) as pool:
        list(pool.map(one, names))
    if len(names) > 3:
        sheet = Image.new("RGBA", (132, 56))
        for k in range(3): sheet.paste(Image.open(OUT / f"sand_arch{k}.png"), (44 * k, 0))
        sheet.save(OUT / "sand_arch.png", optimize=True)
        for k in range(3): (OUT / f"sand_arch{k}.png").unlink()

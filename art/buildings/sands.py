"""Постройки Стеклянных песков из трёхмерных блоков: python art/buildings/sands.py [имя ...]. Кадры и тени в assets/custom/props."""
import math
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from blocks import R, Scene, render, rx, ry, rz, shadow, wall
from build import OUT

R.update(clay=["ecd3a0", "cda873", "a98255", "7c5b40", "4d382d"], clay2=["dcbd88", "bd9663", "96714b", "6e5039", "46332a"], glass=["f2f8dc", "b9dcbc", "82b39c", "4f857a", "2d5552"],
         amber=["ffe2a0", "e8b060", "b97c42", "7e5030", "482f24"], sun=["fffbe0", "f6e6a6", "cfe0c4", "8fb8ac", "4d7a78"], cloth=["d98a5c", "b4633f", "8a4634", "5f302b", "3a2020"],
         blue=["8fb6c0", "5f8f9f", "44707f", "31535f", "223a45"], bush=["a7a878", "82875c", "636c4a", "48523c", "2e372d"], bark=["b09a80", "86705a", "655242", "4a3b32", "2f2623"])


def cut(s):
    """Всё, что ниже земли, не видно: вмёрзшее в стекло."""
    s.P = [(np.vstack([N, [0, 0, -1]]), np.append(d, 0.0), m, l) for N, d, m, l in s.P]
    return s


def cloth(s, x0, x1, y0, y1, z, mats=("cloth", "sail"), sag=3.0, tilt=0.0, n=9):
    """Полотняный навес: полосы провисают между жердями."""
    for i in range(n):
        for j in range(5):
            u, v = (i + .5) / n, (j + .5) / 5
            q = sag * math.sin(math.pi * u) * (0.55 + .45 * math.sin(math.pi * v))
            s.box((x0 + (x1-x0) * u, y0 + (y1-y0) * v, z - q + tilt * v), ((x1-x0)/n + .4, (y1-y0)/5 + .6, 1.4), mats[(i // 1) % 2])
    for i in range(n): s.box((x0 + (x1-x0) * (i + .5) / n, y0, z - sag * math.sin(math.pi * (i+.5)/n) - 2.6), ((x1-x0)/n - .5, 1.2, 4.6 - i % 2), mats[i % 2])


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


def panes():
    """Нарезанное стекло: листы на деревянных козлах и ящик с соломой."""
    s = Scene(85)
    s.box((20, 6, 2), (44, 13, 3.4), "wood")
    for x in (0, 40): s.box((x, 6, 11), (2.6, 12, 22), "wood")
    for i in range(8): s.box((5 + i * 4.2, 6, 12), (1.6, 15, 18 - (i % 3) * 2), "glass", ry(.16), lift=i % 2)
    s.box((20, -.8, 21), (43, 1.6, 2), "wood")
    return s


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
SPEC = {"way_pole": (way_pole, 34, 52, 10, 46), "sun_mirror_l": (lambda: mirror(1), 60, 64, 30, 56), "sun_mirror_r": (lambda: mirror(-1), 60, 64, 30, 56), "glass_panes": (panes, 60, 38, 8, 32), "saxaul": (saxaul, 100, 62, 56, 57), "glass_spikes": (spikes, 54, 44, 27, 38)}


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

"""Поля: отдельные грядки с разными посевами, между ними травяные дорожки. Рисуется в последнем проходе земли (finish.py)."""
import numpy as np
from scipy import ndimage as nd

from atlas import noise

EARTH = np.array([88, 68, 50], np.float32)
# грядка: [x, y, w, h, посев] внутри поля; полоса под лён — внизу, где стоят его кусты
BEDS = {("town", 0): [(0, 0, 118, 92, "wheat"), (130, 0, 124, 92, "cabbage"), (0, 104, 254, 48, "bare")],
        ("town", 1): [(0, 0, 124, 92, "pumpkin"), (136, 0, 118, 92, "wheat"), (0, 104, 254, 48, "bare")],
        ("town", 2): [(0, 0, 80, 72, "cabbage"), (92, 0, 80, 72, "sprout")], ("town", 3): [(0, 0, 80, 72, "pumpkin"), (92, 0, 80, 72, "cabbage")],    # огороды за домами
        ("town", 4): [(0, 0, 150, 110, "cabbage"), (0, 124, 150, 60, "pumpkin")], ("town", 5): [(0, 0, 96, 50, "sprout")], ("town", 6): [(0, 0, 90, 56, "cabbage")],    # поле посада, грядки во дворах
        ("cross", 0): [(0, 0, 118, 60, "cabbage"), (136, 0, 118, 60, "pumpkin"), (0, 72, 254, 28, "sprout")],
        ("tract", 0): [(0, 0, 112, 92, "wheat"), (142, 0, 112, 92, "wheat"), (0, 104, 254, 48, "cabbage")],
        ("meadow", 0): [(0, 0, 140, 116, "wheat"), (152, 0, 98, 52, "sprout"), (152, 64, 98, 52, "cabbage"), (0, 128, 250, 52, "bare")]}
C = {"d": (45, 58, 40), "g": (74, 98, 58), "m": (96, 122, 70), "l": (128, 150, 88), "y": (156, 170, 108),
     "o": (150, 90, 48), "O": (182, 114, 58), "r": (112, 66, 42), "s": (58, 45, 35), "b": (108, 84, 48), "w": (176, 148, 84), "W": (200, 174, 106)}
CABBAGE = ["....ggg....", "..ggmmlgg..", ".gmmlylmmg.", "gmmlyyylmmg", "gmglylylgmg", "gmmmlllmmmd", ".ggmmmmmgds", "..dggggddss", "...dddssss."]
PUMPKIN = [".mm...g.....", "mlmg.gg.....", ".mgoOOoOo...", "..oOOOoOOor.", ".goOOooOoor.", "mmoOoooooorr", "mlmrooooorrs", ".g..rrrrrss.", "....ssssss.."]
SPROUT = ["l...l", ".m.m.", "lmgml", ".gdg.", ".sss."]
SHAPES = {"cabbage": (CABBAGE, 16, 14), "pumpkin": (PUMPKIN, 19, 15), "sprout": (SPROUT, 11, 11)}


def put(img, shape, x, y, light, flip):
    h, w = img.shape[:2]
    for j, row in enumerate(shape):
        for i, k in enumerate(row[::-1] if flip else row):
            xx, yy = x + i - len(row) // 2, y + j - len(shape) + 1
            if k != "." and 0 <= xx < w and 0 <= yy < h:
                img[yy, xx] = np.array(C[k], np.float32) * light


def wheat(img, inner, rng):
    """Под хлебом тёплая тень: сами колосья — стоячие кустики, их ставит scripts/wheat.gd."""
    img[inner] = np.array([92, 74, 47]) * (0.96 + noise(rng, *inner.shape, 26) * 0.10)[..., None][inner]


def field(img, name, box, rng, melt, lay):
    x0, y0 = box[:2]
    h, w = img.shape[:2]
    Y, X = np.mgrid[0:h, 0:w].astype(np.float32)
    for bx, by, bw, bh, crop in BEDS[name]:
        cx, cy = x0 + bx + bw / 2, y0 + by + bh / 2
        u, v = np.abs(X - cx) - bw / 2 + 12, np.abs(Y - cy) - bh / 2 + 12                # прямоугольник с круглыми углами
        out = np.hypot(u.clip(0), v.clip(0)) + np.minimum(np.maximum(u, v), 0) - 12 + (noise(rng, h, w, 22) - 0.5) * 5
        bed = out < 0
        wave = np.cos((Y + (noise(rng, h, w, 60) - 0.5) * 8) / 14 * 2 * np.pi)           # борозды едва заметны
        tone = 1 + np.rint(wave * 2) / 2 * 0.05 + np.rint((noise(rng, h, w, 18) - 0.5) * 6) / 6 * 0.14
        share = melt(bed, rng, 2.6, 0.08)
        lay(img, EARTH * tone[..., None], share, share > 0)
        if crop == "bare":
            continue
        inner = out < -5
        if crop == "wheat":
            wheat(img, inner, rng)
            continue
        shape, dx, dy = SHAPES[crop]
        for row, y in enumerate(range(int(y0 + by + 14), int(y0 + by + bh - 2), dy)):
            for x in range(int(x0 + bx + 11 + (row % 2) * dx // 2), int(x0 + bx + bw - 7), dx):
                if rng.random() > 0.07:
                    put(img, shape, x + int(rng.integers(-1, 2)), y + int(rng.integers(-1, 2)), 0.92 + rng.random() * 0.14, rng.random() < 0.5)

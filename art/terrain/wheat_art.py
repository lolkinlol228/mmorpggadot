"""Колосья: кусок ряда 20 x 22, шесть видов в ряд. python art/terrain/wheat_art.py"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "custom" / "props" / "wheat.png"
TONES = [(68, 54, 38), (104, 80, 46), (142, 110, 60), (178, 142, 78), (206, 172, 102)]   # тень, стебель, тёмный бок, колос, свет
EAR = ["..4.", ".443", ".433", "4433", "4332", "4332", ".322", ".32."]
W, H, N = 20, 22, 6


def ear(img, x, y, lean):
    for j, row in enumerate(EAR):
        for i, k in enumerate(row):
            xx, yy = x + i + (lean if j < 3 else 0), y + j
            if k != "." and 0 <= xx < W and 0 <= yy < H:
                img[yy, xx] = TONES[int(k)] + (255,)


if __name__ == "__main__":
    rng = np.random.default_rng(5)
    sheet = np.zeros((H, W * N, 4), np.uint8)
    for n in range(N):
        img = np.zeros((H, W, 4), np.uint8)
        img[11:21, 1:W - 1] = TONES[1] + (255,)                     # сплошная масса стеблей: дырок и ряби нет
        img[16:21, 1:W - 1] = TONES[0] + (255,)
        for x in range(2, W - 1, 4):
            img[12:19, x] = TONES[2] + (255,)
        for back in (True, False):
            for x in range(-1 if back else 1, W - 3, 4):
                ear(img, x + (0 if back else 0), int(rng.integers(0, 3)) + (1 if back else 5), int(rng.integers(-1, 2)))
        sheet[:, n * W:(n + 1) * W] = img
    Image.fromarray(sheet).save(OUT, optimize=True)

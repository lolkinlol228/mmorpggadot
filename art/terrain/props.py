"""Рисует высокую траву (4 кадра 16×24): python art/terrain/props.py"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "custom" / "props"


def c(s):
    return [int(s[i:i + 2], 16) for i in (0, 2, 4)] + [255]


def grass():
    rng = np.random.default_rng(6)
    sheet = np.zeros((24, 64, 4), np.uint8)
    tones = [c("27402c"), c("3d6238"), c("5c8843"), c("86ad55")]
    for f in range(4):
        blades = sorted(((int(rng.integers(1, 15)), int(rng.integers(11, 22)), int(rng.integers(-3, 4)), k) for k in (0, 0, 0, 1, 1, 1, 1, 2, 2, 2)), key=lambda b: b[3])
        for x, tall, lean, tone in blades:
            for i in range(tall):
                xx = x + round(lean * (i / tall) ** 2)
                yy = 22 - i
                if 0 <= xx < 16:
                    sheet[yy, f * 16 + xx] = tones[min(3, tone + (i > tall * 0.7))]
                    if i < tall * 0.45 and xx + 1 < 16:
                        sheet[yy, f * 16 + xx + 1] = tones[max(0, tone - 1)]
    Image.fromarray(sheet).save(OUT / "tall_grass.png")


grass()

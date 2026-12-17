"""Рисует высокую траву (4 кадра 16×24) и валун (28×26): python art/terrain/props.py"""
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


def boulder():
    h, w = 26, 28
    Y, X = np.mgrid[0:h, 0:w]
    ang = np.arctan2(Y - 13, X - 14)
    r = np.hypot((X - 14) / 12.6, (Y - 13) / 11.6) + np.sin(ang * 5 + 1) * 0.035 + np.sin(ang * 3) * 0.04
    body = r < 1
    light = -(X - 14) / 13 * 0.55 - (Y - 13) / 12
    tones = np.array([c("25252a"), c("46474d"), c("62646a"), c("80837f"), c("a6a798")])
    t = np.digitize(light + np.sin(X * 0.9 + Y * 0.6) * 0.12, [-0.55, -0.1, 0.35, 0.8])
    img = np.zeros((h, w, 4), np.uint8)
    img[body] = tones[t.clip(1, 4)][body]
    edge = body & ~(np.roll(body, 1, 0) & np.roll(body, -1, 0) & np.roll(body, 1, 1) & np.roll(body, -1, 1))
    img[edge] = tones[0]
    for x, y in [(9, 8), (10, 9), (11, 9), (12, 10), (12, 11), (17, 14), (18, 15), (19, 15), (19, 16), (20, 17), (8, 17), (9, 18), (10, 18)]:
        img[y, x] = tones[0]                       # трещины
        img[y + 1, x] = tones[3]
    for x, y in [(13, 3), (14, 3), (15, 4), (16, 3), (12, 4), (17, 4), (14, 4), (11, 4)]:
        img[y, x] = c("5c8843")                    # мох сверху
    Image.fromarray(img).save(OUT / "boulder.png")


grass()
boulder()

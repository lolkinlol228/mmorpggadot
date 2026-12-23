"""Земля Изнанки: python art/terrain/eve.py. Сгоревший квартал за час до третьего удара, каким его помнят соседи.

Есть только то, что кто-то запомнил: улицы, дворы у дверей и площадь с колодцем. Дальше пусто.
Дома и улицы стоят там же, где в настоящем квартале. Те же точки повторяет scripts/eve.gd."""
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import noise
from sunken import bricks, pal, pick

OUT = Path(__file__).resolve().parents[2] / "assets/custom/world/regions/eve.png"
W, H = 900, 640
HOUSES = [(210, 210), (400, 175), (605, 210), (200, 480), (455, 525), (640, 500)]
ROADS = [[(80, 90), (80, 160), (95, 290), (210, 345), (440, 350), (740, 340), (790, 336)], [(440, 350), (470, 260), (500, 110)], [(440, 350), (350, 440), (330, 590)], [(740, 340), (730, 460), (745, 580)]]
PATHS = [[(204, 218), (206, 345)], [(394, 183), (420, 350)], [(599, 218), (560, 345)], [(194, 488), (260, 500), (342, 470)], [(449, 533), (400, 555), (335, 548)], [(634, 508), (690, 520), (732, 500)]]
WELL = (510, 305)


def far(X, Y, a, b):
    """Расстояние до отрезка."""
    dx, dy = b[0] - a[0], b[1] - a[1]; t = np.clip(((X - a[0]) * dx + (Y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
    return np.hypot(X - a[0] - dx * t, Y - a[1] - dy * t)


def near(X, Y, lines):
    return np.minimum.reduce([far(X, Y, a, b) for line in lines for a, b in zip(line, line[1:])])


def cobble(h, w, cell, seed):
    """Круглый булыжник: номер ближайшего камня, шов и свет сверху слева."""
    rng = np.random.default_rng(seed); Y, X = np.mgrid[0:h, 0:w].astype(np.float32); gy, gx = (Y // cell).astype(int), (X // cell).astype(int)
    P = np.random.default_rng(seed).random((h // cell + 3, w // cell + 3, 2)) * .7 + .15; best = np.full((h, w), 1e9); two = best.copy(); idx = np.zeros((h, w), int); vx, vy = best.copy(), best.copy()
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            cy, cx = gy + j + 1, gx + i + 1; p = P[cy.clip(0, P.shape[0] - 1), cx.clip(0, P.shape[1] - 1)]; ax, ay = (gx + i + p[..., 0]) * cell, (gy + j + p[..., 1]) * cell
            d = np.hypot(X - ax, (Y - ay) * 1.25); m = d < best; two = np.where(m, best, np.minimum(two, d)); vx, vy = np.where(m, X - ax, vx), np.where(m, Y - ay, vy); idx = np.where(m, cy * 997 + cx, idx); best = np.where(m, d, best)
    return idx, two - best < 1.5, (vx + vy) < -cell * .22


def main():
    rng = np.random.default_rng(12); Y, X = np.mgrid[0:H, 0:W].astype(np.float32)
    n = (noise(rng, H, W, 30) - .5) * 26 + (noise(rng, H, W, 9) - .5) * 12
    road = near(X, Y, ROADS); path = near(X, Y, PATHS); well = np.hypot((X - WELL[0]) / 1.55, Y - WELL[1] - 22) - 58
    yard = np.minimum.reduce([np.hypot((X - x) / 1.35, Y - y + 6) - 60 for x, y in HOUSES])
    land = np.minimum.reduce([road - 48, yard, well - 18, path - 24]) + n                                      # меньше нуля — это помнят
    VOID, GRASS, DIRT = pal("0f0c17", "141020", "1a152a"), pal("3a4630", "4b5a36", "5f6d3e", "747f49", "8b9358"), pal("5a4636", "735a43", "8a6d50", "9f8160")
    STONE = pal("55483f", "7a6957", "917e69", "a8947b", "bda98d")
    out = pick(VOID, (noise(rng, H, W, 40) * 3).astype(int))
    tuft = noise(rng, H, W, 5); g = 1 + (noise(rng, H, W, 22) * 2.6).astype(int) + (tuft > .74) - (tuft < .24); grass = pick(GRASS, g)
    bloom = np.random.default_rng(4).random((H, W)) > .9975; grass[bloom] = pal("d8b45c")[0]; grass[np.roll(bloom, 3, 1) & (tuft > .5)] = pal("c98a72")[0]
    k, seam, lit = cobble(H, W, 11, 7); tone = np.random.default_rng(2).integers(0, 3, k.max() + 1)[k]; stone = pick(STONE, 2 + (tone > 1) - (tone < 1) + lit - seam * 2)
    dirt = pick(DIRT, 1 + (noise(rng, H, W, 12) * 2).astype(int) + (tuft > .8) - (tuft < .15))
    ground = np.where((path + n * .25 < 9)[..., None], dirt, grass); m = np.minimum(road - 24, well) + n * .3
    ground = np.where((m < 0)[..., None], stone, np.where((m < 4)[..., None], ground * .72, ground))
    for x, y in HOUSES:                                                                                        # грядка под окном и плита у порога
        bed = (np.abs(X - x - 22) < 19) & (np.abs(Y - y - 5) < 5); row = (X.astype(int) % 5 < 2) & (Y.astype(int) % 4 < 2); ground = np.where(bed[..., None], np.where(row[..., None], pal("7f9a55")[0], pal("4a382c")[0]), ground)
    fade = np.clip(-land / 26, 0, 1); grain = np.random.default_rng(9).random((H // 2 + 1, W // 2 + 1)).repeat(2, 0).repeat(2, 1)[:H, :W]      # края рассыпаются зерном: там помнят хуже
    kept = (land < 0) & (grain < fade * 1.5 + .12); shade = np.where(fade < .35, .62, np.where(fade < .7, .82, 1.0)); out = np.where(kept[..., None], ground * shade[..., None] + (1 - shade[..., None]) * np.array([26, 14, 44]), out)
    crumbs = (land >= 0) & (land < 34) & (grain > .972 + land / 1500); out = np.where(crumbs[..., None], ground * .5 + np.array([18, 10, 34]), out)                              # крошки улицы в пустоте
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(OUT, optimize=True)


if __name__ == "__main__":
    main()

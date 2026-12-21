"""Образец героя: крупная голова, тёмный контур, сочные цвета. Рисуется сразу в размере игры. python art/direction/chibi/draw.py"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

W, H = 40, 44
INK = (26, 18, 30)
R = {"skin": ["ffd9a0", "f6b078", "d97f58"], "steel": ["f2efdc", "b9c0bf", "77858c"], "grip": ["c98a4a", "8f5a34", "5c3826"],
     "wood": ["e0b070", "b27c48", "7c5234"], "gold": ["ffdf7a", "eba53c", "b0662c"], "boot": ["a86b40", "7a4930", "4e2f28"],
     "wine": ["f0506e", "b83260", "742350"], "leaf": ["b6d456", "6ea244", "38703e"], "sky": ["8fd8e6", "4a9cc4", "2f6394"],
     "mint": ["c2ead2", "7ebfae", "4a8785"], "straw": ["ffe08a", "e6ab4c", "a96f36"], "coal": ["7c6a86", "51425f", "332840"],
     "rust": ["f59a4a", "cf6231", "873a2c"], "white": ["ffffff", "dfe2e6", "a4aab8"]}
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


class Doll:
    def __init__(self):
        self.a = np.zeros((H, W, 4), np.uint8)

    def part(self, draw, ramp, line=True, split=(0.42, 0.78)):
        m = Image.new("1", (W, H))
        draw(ImageDraw.Draw(m))
        m = np.array(m)
        if line:
            self.a[nd.binary_dilation(m) & ~m] = INK + (255,)
        y, x = np.nonzero(m)
        t = ((x - x.min()) / max(1, np.ptp(x)) * 0.45 + (y - y.min()) / max(1, np.ptp(y)) * 0.55)
        for yy, xx, k in zip(y, x, np.digitize(t, split)):
            self.a[yy, xx] = hx(R[ramp][k]) + (255,)

    def dots(self, points, color):
        for x, y in points:
            self.a[y, x] = hx(color) + (255,)


def hero(coat, hair, hat, trim):
    d = Doll()
    d.part(lambda q: q.polygon([(2, 15), (4, 15), (13, 28), (10, 30)], 1), "steel", split=(0.30, 0.62))          # меч за плечом
    d.part(lambda q: q.line([(9, 32), (14, 28)], 1, 2), "gold")
    d.part(lambda q: q.rectangle([14, 37, 17, 39], 1), "boot")
    d.part(lambda q: q.rectangle([21, 37, 24, 39], 1), "boot")
    d.part(lambda q: q.polygon([(14, 28), (24, 28), (26, 36), (12, 36)], 1), coat)                                   # кафтан
    d.dots([(x, 32) for x in range(13, 26)], R["grip"][1])
    d.dots([(19, 32), (20, 32)], R["gold"][0])
    d.dots([(x, 36) for x in range(12, 27)], R[trim][1])
    d.part(lambda q: q.ellipse([11, 27, 16, 33], 1), coat)
    d.part(lambda q: q.ellipse([12, 30, 15, 33], 1), "skin")
    d.part(lambda q: q.ellipse([10, 13, 28, 28], 1), "skin", split=(0.60, 0.88))                                     # голова
    d.part(lambda q: (q.pieslice([9, 11, 29, 27], 180, 360, 1), q.rectangle([9, 19, 11, 25], 1), q.rectangle([27, 19, 29, 24], 1)), hair)
    d.dots([(13, 20), (14, 20), (17, 20), (18, 20), (24, 20)], R[hair][1])
    d.dots([(12, 20), (16, 20), (22, 20), (23, 20), (26, 20), (12, 21), (26, 21)], R[hair][2])
    for x in (16, 23):                                                                                                # глаза 2 на 4 с бликом
        d.dots([(x, 21), (x + 1, 21)], "3a2434")
        d.dots([(x, 22), (x + 1, 22), (x + 1, 23), (x, 24), (x + 1, 24)], "2f7f78")
        d.dots([(x, 23)], "e8fff0")
    d.dots([(14, 25), (15, 25), (25, 25), (26, 25)], "ef8a66")
    d.dots([(20, 26), (21, 26)], "a04a44")
    if hat == "wizard":
        d.part(lambda q: q.polygon([(12, 14), (14, 7), (12, 5), (8, 7), (9, 3), (14, 1), (20, 4), (25, 10), (27, 14)], 1), coat)
        d.part(lambda q: q.ellipse([6, 7, 8, 9], 1), "mint")
        d.part(lambda q: q.ellipse([5, 12, 33, 18], 1), trim, split=(0.45, 0.75))
        d.part(lambda q: q.polygon([(24, 9), (30, 6), (29, 12)], 1), "leaf")
        d.dots([(26, 9), (27, 9), (26, 10), (27, 10)], R["gold"][0])
    elif hat == "helm":
        d.part(lambda q: q.polygon([(17, 6), (12, 1), (21, 0), (27, 4), (22, 7)], 1), coat)
        d.part(lambda q: q.pieslice([8, 5, 30, 30], 180, 360, 1), "steel")
        d.part(lambda q: q.rectangle([8, 17, 30, 18], 1), "gold")
        d.part(lambda q: q.rectangle([19, 18, 20, 22], 1), "steel", line=False)
    elif hat == "hood":
        d.part(lambda q: q.polygon([(8, 25), (7, 16), (11, 8), (17, 5), (13, 1), (22, 4), (29, 10), (31, 17), (30, 25), (28, 25), (27, 18), (22, 15), (15, 15), (11, 18), (10, 25)], 1), coat)
        d.dots([(12, 17), (14, 16), (16, 16), (18, 16), (20, 16), (22, 16), (24, 17), (26, 18)], R[trim][0])
        d.part(lambda q: q.polygon([(25, 9), (33, 3), (30, 11)], 1), "rust")
    else:
        d.part(lambda q: q.polygon([(9, 19), (8, 13), (6, 10), (11, 10), (12, 5), (16, 8), (21, 4), (22, 8), (28, 8), (27, 12), (31, 15), (29, 20), (26, 17), (22, 19), (20, 16), (16, 19), (14, 17)], 1), hair)
    d.part(lambda q: q.ellipse([24, 27, 35, 40], 1), trim)                                                            # щит
    d.part(lambda q: q.ellipse([26, 29, 33, 38], 1), "wood")
    d.dots([(27, 33), (28, 33), (31, 33), (32, 33), (29, 30), (29, 37)], R["wood"][2])
    d.part(lambda q: q.ellipse([28, 32, 31, 35], 1), "steel")
    return Image.fromarray(d.a)


if __name__ == "__main__":
    here = Path(__file__).parent
    looks = [("wine", "mint", "wizard", "gold"), ("sky", "straw", "helm", "gold"), ("leaf", "rust", "hood", "gold"), ("rust", "coal", "none", "sky")]
    sheet = Image.new("RGBA", (W * 4, H))
    for i, look in enumerate(looks):
        sheet.paste(hero(*look), (i * W, 0))
    sheet.save(here / "heroes.png")

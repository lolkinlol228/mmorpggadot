"""Предметы Гнилых топей: огонёк, три сундука усадьбы, доска и настил гати, еда для Матки, значки вещей.
Свет, контур и палитра общие с врагами и героями (art/foes/kit.py)."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "art/foes"))
from kit import INK, Pic, R, ramp   # noqa: E402

PROPS, ITEMS = ROOT / "assets/custom/props", ROOT / "assets/custom/redesign/items"
R.update({k: ramp(v, 200) for k, v in {
    "wet": "9a7e5c 6e5642 4a3a33 261f21", "rot": "7d8264 575c4a 3c4038 23262a", "weed": "a8c060 6f8f3e 48642e 22301c", "gilt": "f4d488 cf9c4c 8f6234 4a3020",
    "red": "d07060 a04440 6c2c34 3a1a24", "pearl": "f0a0a0 b03a50 701f38 34101f", "bogiron": "b89a7a 7a5a4c 4f3a3a 2a2026", "paper": "f0dcb0 d4b484 a07c58 4a3428",
    "glow": "f0ffd0 b8ec90 5cb078 1f4a40", "berry": "e87a8c b83a5a 7a2444 38142a", "cap": "e8a070 c0603c 803a30 3c1e20", "scale": "c8dce0 8aa6b0 587482 2a3a48",
    "shard": "ffe0a0 d8a050 946034 40281c", "murk": "8aa87a 56785a 36524a 1a2a2c"}.items()})
R["glow"] = ramp("f4ffd8 b8ec90 5cb078 1f4a40", 240)
WHITE, DARK = (246, 244, 226), (24, 20, 28)


def save(folder, name, frames):
    w, h = frames[0].w, frames[0].h
    out = np.zeros((h, w * len(frames), 4), np.uint8)
    for i, f in enumerate(frames):
        out[:, i * w:(i + 1) * w] = f.a
    Image.fromarray(out).save(folder / f"{name}.png")


def light(i):
    """Блуждающий огонёк 16 на 22, восемь кадров: язык пламени качается, внутри светлое ядро."""
    p = Pic(16, 22)
    s = math.sin(i * math.tau / 8)
    p.part("glow", ("p", [(8 + s * 2, 3), (11, 9), (12, 13), (10, 17), (6, 17), (4, 13), (5, 9)]), ("e", [4, 9, 12, 18]), lit=2, dark=1)
    p.dots(WHITE, *[(x, y) for x in (7, 8) for y in range(12, 16)], (8 + s, 10), (9, 13), (6, 14))
    if i % 4 < 2:
        p.dots("glow", (3, 6 - i % 2), (13, 8 + i % 2), tone=0)
    return p


def chest(kind, opened):
    """Сундук 32 на 28, низ на y=25. 0 нарядный, 1 простой, 2 гнилой."""
    p = Pic(32, 28)
    body, band = (("red", "gilt"), ("wood", "iron"), ("rot", "rust"))[kind]
    skew = 2 if kind == 2 else 0
    if opened:
        p.part(body, ("p", [(6, 9), (8, 3), (24, 3), (26, 9)]), lit=1, dark=2)
        p.part(band, ("p", [(6, 9), (8, 5), (10, 5), (9, 9)]), ("p", [(23, 9), (22, 5), (24, 5), (26, 9)]), line=False)
        p.part("dark", ("r", [6, 9, 26, 14]), tone=2)
        if kind == 2:
            p.dots("gold", *[(x, 13 - (x * 3) % 3) for x in range(9, 24)], *[(x, 14) for x in range(8, 25)], tone=0)
    else:
        p.part(body, ("p", [(5, 14), (6, 9 + skew), (10, 6 + skew), (22, 6), (26, 9), (27, 14)]), lit=2, dark=1)
        for a in (9, 21):
            p.part(band, ("p", [(a, 14), (a, 8 + skew * (a < 15)), (a + 2, 7 + skew * (a < 15)), (a + 2, 14)]), line=False)
    p.part(body, ("r", [6, 14, 26, 25]), lit=1, dark=2)
    p.dots(body, *[(x, 19) for x in range(7, 26)], tone=2)
    for a in (9, 21):
        p.part(band, ("r", [a, 14, a + 2, 25]), line=False)
    if kind == 0:
        p.dots("gilt", *[(x, 14) for x in range(6, 27)], *[(x, 25) for x in range(6, 27)], tone=0)
        p.part("gilt", ("e", [13, 13, 19, 20]))
        p.dots(DARK, (16, 16), (16, 17), (16, 18))
        if not opened:
            p.dots(WHITE, (12, 8), (13, 7), (24, 16), (8, 21))
    elif kind == 1:
        p.part("iron", ("r", [14, 14, 18, 18]))
        p.dots(DARK, (16, 16), (16, 17))
    else:
        p.dots(DARK, (13, 17), (14, 17), (14, 18), (18, 22), (19, 22), (19, 23), (7, 24), (8, 24))
        p.part("weed", ("p", [(5, 12), (13, 10 if not opened else 14), (12, 16), (9, 15), (8, 19), (6, 15)]))
        p.dots("weed", (22, 24), (23, 23), (24, 24), (25, 22), (6, 24), tone=0)
    return p


def plank():
    """Доска на земле, 30 на 14."""
    p = Pic(30, 14)
    p.part("wet", ("p", [(2, 8), (25, 2), (27, 6), (4, 12)]), lit=1, dark=1)
    p.dots("wet", *[(5 + k, 9 - k * 0.27) for k in range(0, 19, 1) if k % 7 != 3], tone=2, over=True)
    p.dots(DARK, (5, 9), (24, 4))
    return p


def board(n, tall):
    """Одна доска настила: стоячая 10 на 28 или лежачая 28 на 10."""
    p = Pic(12, 30) if tall else Pic(30, 12)
    a, b = (0, 1, -1)[n], (1, -1, 0)[n]
    if tall:
        p.part("wet", ("p", [(3, 3 + a), (8, 2 + a), (8, 26 + b), (3, 27 + b)]), lit=1, dark=1)
        p.dots("wet", *[(5 + (y > 14), y) for y in range(6, 24) if y % 6], tone=2, over=True)
        p.dots(DARK, (5, 6), (6, 23))
    else:
        p.part("wet", ("p", [(3 + a, 3), (26 + b, 2), (27 + b, 7), (2 + a, 8)]), lit=1, dark=1)
        p.dots("wet", *[(x, 5 + (x > 14)) for x in range(6, 25) if x % 6], tone=2, over=True)
        p.dots(DARK, (5, 5), (23, 5))
    return p


def food(kind, w=20):
    """Еда: 0 рыба, 1 ягоды, 2 гриб."""
    p = Pic(w, w)
    if kind == 0:
        p.part("scale", ("p", [(14, 9), (18, 5), (18, 14)]))
        p.part("scale", ("e", [1, 5, 15, 14]), lit=2, dark=2)
        p.dots("scale", (8, 8), (10, 10), (11, 8), (8, 11), tone=2)
        p.dots(DARK, (4, 8))
        p.dots(WHITE, (4, 7))
    elif kind == 1:
        p.part("weed", ("p", [(4, 6), (10, 1), (16, 5), (10, 7)]))
        for x, y in ((6, 9), (13, 9), (10, 14)):
            p.part("berry", ("e", [x - 3, y - 3, x + 3, y + 3]), dark=2)
            p.dots(WHITE, (x - 1, y - 2))
    else:
        p.part("linen", ("p", [(7, 10), (12, 10), (13, 18), (6, 18)]))
        p.part("cap", ("p", [(1, 11), (3, 6), (8, 2), (12, 2), (17, 6), (18, 11)]), lit=2, dark=1)
        p.dots(WHITE, (6, 6), (7, 6), (12, 5), (13, 8), (14, 8), (9, 8))
    return p


# ---------- значки вещей, 32 на 32
def pearl():
    p = Pic(32, 32)
    p.part("pearl", ("e", [5, 6, 26, 27]), lit=3, dark=4)
    p.dots(WHITE, (10, 11), (11, 10), (12, 10), (10, 12), (11, 11))
    p.dots("pearl", *[(20 + math.cos(a / 5) * 4, 20 + math.sin(a / 5) * 4) for a in range(0, 9)], tone=0)
    p.part("pearl", ("p", [(15, 27), (17, 27), (16, 31)]), line=False, tone=1)
    return p


def lamp():
    p = Pic(32, 32)
    p.part("wood", ("l", [(8, 6), (15, 3), (24, 6)], 2))
    p.part("wood", ("l", [(8, 6), (7, 27)], 1), ("l", [(24, 6), (25, 27)], 1), ("p", [(5, 26), (27, 26), (24, 30), (8, 30)]))
    p.part("glow", ("p", [(17, 7), (21, 14), (22, 19), (19, 24), (13, 24), (10, 19), (11, 14)]), lit=3, dark=2)
    p.dots(WHITE, *[(x, y) for x in (15, 16, 17) for y in range(17, 22)], (16, 15), (16, 14))
    p.dots("glow", (4, 12), (28, 10), (3, 20), (29, 18), tone=0)
    return p


def shard():
    """Кривой осколок: кусок колокола с трещиной, на нём болотная слизь."""
    p = Pic(32, 32)
    p.part("shard", ("p", [(9, 5), (15, 3), (20, 9), (27, 13), (24, 22), (16, 29), (11, 24), (5, 20), (7, 12)]), lit=3, dark=3)
    p.dots(DARK, (15, 5), (14, 7), (15, 9), (17, 11), (16, 13), (14, 15), (15, 17), (18, 19), (17, 21))
    p.dots("shard", (16, 5), (15, 7), (16, 9), (18, 11), (17, 13), (15, 15), (16, 17), tone=0)
    p.part("weed", ("p", [(5, 20), (10, 19), (14, 22), (15, 27), (13, 27), (12, 24), (9, 26), (8, 23)]))
    p.dots(WHITE, (10, 8), (11, 7), (10, 9), (23, 14))
    return p


def ore():
    p = Pic(32, 32)
    p.part("bogiron", ("p", [(4, 20), (8, 11), (15, 7), (23, 9), (28, 16), (27, 24), (19, 28), (9, 27)]), lit=3, dark=3)
    for pts in ([(8, 17), (13, 13), (15, 17), (10, 20)], [(18, 11), (23, 13), (21, 17)], [(16, 21), (22, 20), (22, 24), (17, 25)]):
        p.part("rust", ("p", pts))
        p.dots("gilt", pts[0], (pts[0][0] + 1, pts[0][1]), tone=0)
    p.dots("weed", (7, 24), (8, 25), (9, 26), (6, 22), (25, 11), (26, 12), tone=0)
    return p


def boots():
    """Сапоги Дозорного: высокие, с железным носком и ряской по голенищу."""
    p = Pic(32, 32)
    for x, y in ((3, 0), (12, 3)):
        p.part("leather", ("p", [(x, y + 5), (x + 8, y + 4), (x + 8, y + 16), (x + 10, y + 19), (x + 15, y + 20), (x + 17, y + 23), (x + 17, y + 26), (x - 1, y + 26), (x, y + 18)]), lit=2, dark=2)
        p.part("bogiron", ("p", [(x + 11, y + 20), (x + 15, y + 20), (x + 17, y + 23), (x + 17, y + 26), (x + 11, y + 26)]), lit=2)
        p.part("weed", ("p", [(x - 1, y + 3), (x + 9, y + 2), (x + 9, y + 6), (x + 6, y + 9), (x + 4, y + 6), (x + 2, y + 8), (x - 1, y + 6)]), lit=1)
        p.part("gilt", ("r", [x, y + 13, x + 8, y + 14]), line=False)
        p.dots(DARK, *[(v, y + 27) for v in range(x - 1, x + 18)])
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(7, 5), (27, 5), (25, 27), (6, 27)]), lit=1, dark=2)
    p.part("paper", ("r", [5, 3, 27, 7]), lit=1)
    p.part("paper", ("r", [4, 25, 26, 29]), lit=1)
    p.dots("paper", (26, 5), (25, 5), (25, 27), (24, 27), tone=2)
    for x in (10, 16):
        p.dots("weed", *[(x + v, y) for v in range(3) for y in (11, 12)], tone=1)
        p.dots("leather", *[(x + v, y) for v in range(3) for y in range(13, 19)], *[(x + v, y) for v in range(5) for y in (19, 20)], tone=1)
        p.dots("leather", *[(x + v, 21) for v in range(5)], tone=2)
    return p


def bog_map():
    p = Pic(32, 32)
    p.part("paper", ("p", [(3, 6), (11, 8), (19, 5), (28, 7), (29, 25), (20, 26), (12, 24), (4, 26)]), lit=1, dark=1)
    p.dots("paper", *[(11, y) for y in range(9, 24)], *[(20, y) for y in range(7, 25)], tone=2)
    for box in ([6, 10, 15, 15], [16, 17, 26, 22]):
        p.part("murk", ("e", box))
        p.dots("murk", (box[0] + 3, box[1] + 2), (box[0] + 4, box[1] + 2), (box[0] + 6, box[1] + 3), tone=0)
    for x, y in ((18, 13), (23, 14), (8, 21)):
        p.dots("weed", (x, y), (x, y - 1), (x, y - 2), (x - 1, y - 1), (x + 1, y - 2), tone=2)
    p.dots("cloth", (22, 10), (24, 10), (23, 11), (22, 12), (24, 12), tone=1)
    return p


if __name__ == "__main__":
    save(PROPS, "bog_light", [light(i) for i in range(8)])
    save(PROPS, "bog_chest", [chest(k, o) for k in range(3) for o in (0, 1)])
    save(PROPS, "bog_plank", [plank()])
    save(PROPS, "bog_gat_tall", [board(n, True) for n in range(3)])
    save(PROPS, "bog_gat_wide", [board(n, False) for n in range(3)])
    save(PROPS, "bog_food", [food(k) for k in range(3)])
    for name, draw in (("blood_pearl", pearl), ("bog_lantern", lamp), ("crooked_shard", shard), ("bog_iron", ore), ("bog_boots", boots), ("recipe_bog_boots", recipe), ("map_swamp", bog_map)):
        save(ITEMS, name, [draw()])

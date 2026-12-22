"""Предметы Западного тракта: пять улик у повозки и значки вещей. python art/native-production/road/draw.py"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, ITEMS, PROPS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"wine": "b8685c 86404a 5a2a38 2a141e", "furs": "d0b890 9c8060 665040 2c2220", "wax": "e88a6a b84a3c 7a2c34 361822",
                                       "coin": "ffe6a0 e0ac50 9a6c34 442c1c", "straw": "e0c890 b09058 74593a 33261e", "hill": "b0a24e 837a38 565a30 26301f", "way": "d8b080 a87c50 74543a 32241c"}.items()})


def clue(k):
    """Улики на земле, 26 на 18: колея, сломанная стрела, доска с клеймом, монета, сапог."""
    p = Pic(26, 18)
    if k == 0:
        for y in (5, 12):
            p.dots((62, 46, 32), *[(x, y + (x // 7) % 2) for x in range(1, 25)], *[(x, y + 1 + (x // 7) % 2) for x in range(1, 25)])
            p.dots((128, 98, 64), *[(x, y - 1 + (x // 7) % 2) for x in range(1, 25, 3)])
            p.dots((36, 27, 22), *[(x, y + (x // 7) % 2) for x in range(2, 25, 4)])
    elif k == 1:
        p.part("way", ("l", [(3, 13), (11, 9)], 1), ("l", [(14, 11), (22, 6)], 1))
        p.part("wax", ("p", [(20, 4), (25, 2), (24, 7), (21, 9)]))
        p.part("iron", ("p", [(1, 13), (4, 11), (5, 15)]))
    elif k == 2:
        p.part("way", ("p", [(3, 5), (21, 3), (23, 13), (4, 15)]), lit=1, dark=1)
        p.dots(DARK, *[(13 + round(math.cos(a * math.tau / 14) * 3.6), 9 + round(math.sin(a * math.tau / 14) * 3.6)) for a in range(14)], (13, 8), (13, 9), (13, 10), (12, 9), (14, 9))
    elif k == 3:
        p.part("coin", ("e", [8, 5, 17, 13]), lit=1, dark=1)
        p.dots("coin", (12, 8), (13, 9), (12, 10), tone=2)
        p.dots(WHITE, (10, 7), (11, 6))
    else:
        p.part("leather", ("p", [(8, 2), (15, 1), (15, 9), (22, 11), (23, 15), (8, 15)]), lit=1, dark=1)
        p.part("wax", ("r", [9, 5, 13, 9]), line=False)
        p.dots(DARK, *[(x, 16) for x in range(8, 24)])
    return p


def seal():
    """Печать обоза: сургуч с колесом на обрывке верёвки."""
    p = Pic(32, 32)
    p.part("straw", ("l", [(6, 3), (14, 9)], 3), ("l", [(26, 3), (18, 9)], 3))
    p.part("wax", ("p", [(16, 6), (22, 7), (27, 12), (28, 18), (25, 25), (19, 28), (12, 28), (6, 24), (4, 17), (6, 11), (11, 7)]), lit=2, dark=3)
    ring = [(16 + math.cos(a * math.tau / 28) * 7, 17 + math.sin(a * math.tau / 28) * 7) for a in range(28)]
    p.dots("wax", *ring, *[(x, 17) for x in range(10, 23)], *[(16, y) for y in range(11, 24)], tone=2)
    p.dots("wax", *[(x, y + 1) for x, y in ring[14:27]], tone=0)
    p.dots(WHITE, (9, 11), (10, 10), (11, 9))
    return p


def feather():
    """Алое оперение: пучок стрел с красными перьями."""
    p = Pic(32, 32)
    for a, b in ((9, 4), (17, 1), (25, 5)):
        p.part("way", ("l", [(16, 30), (a, b + 8)], 2))
        s = (a - 17) / 8
        p.part("wax", ("p", [(a - 3, b + 1), (a, b), (a + 3, b + 1), (a + 3 - s * 2, b + 11), (a - s * 2, b + 13), (a - 3 - s * 2, b + 11)]), lit=1, dark=1)
        p.dots("wax", *[(a - s * 0.2 * k, b + k) for k in range(2, 12)], tone=2)
    p.part("leather", ("p", [(12, 20), (20, 20), (19, 25), (13, 25)]))
    p.dots("coin", (14, 22), (16, 22), (18, 22), tone=0)
    return p


def pierced():
    """Монета Атамана: золотая, с дырой от стрелы."""
    p = Pic(32, 32)
    p.part("coin", ("e", [3, 4, 28, 28]), lit=3, dark=3)
    p.dots("coin", *[(15.5 + math.cos(a * math.tau / 44) * 9.4, 16 + math.sin(a * math.tau / 44) * 9.4) for a in range(44)], tone=2)
    p.dots("coin", (10, 13), (11, 12), (12, 12), (13, 13), (18, 13), (19, 12), (20, 12), (21, 13), *[(x, 22 - abs(x - 16) // 3) for x in range(10, 22)], *[(x, 23 - abs(x - 16) // 3) for x in range(11, 21)], tone=2)
    p.dots(DARK, *[(x, y) for x in range(14, 19) for y in range(14, 19) if abs(x - 16) + abs(y - 16) < 4], (19, 19), (20, 20), (12, 14))
    p.dots(WHITE, (8, 9), (9, 8), (10, 7), (7, 11))
    return p


def cloak():
    """Плащ Атамана: винное сукно, меховой воротник, золотая пряжка."""
    p = Pic(32, 32)
    p.part("wine", ("p", [(9, 8), (23, 8), (28, 27), (24, 30), (20, 27), (16, 30), (12, 27), (8, 30), (4, 27)]), lit=2, dark=2)
    for a, b in ((12, 9), (20, 23), (16, 16)):
        p.dots("wine", *[(a + (b - 16) * k / 30, 12 + k) for k in range(15)], tone=2)
    p.part("furs", ("p", [(6, 8), (9, 3), (16, 6), (23, 3), (26, 8), (22, 12), (16, 10), (10, 12)]), lit=2, dark=1)
    p.dots("furs", (9, 6), (12, 9), (20, 9), (23, 6), (25, 9), (8, 10), tone=2)
    p.part("coin", ("e", [14, 8, 18, 12]))
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(7, 5), (27, 5), (25, 27), (6, 27)]), lit=1, dark=2)
    p.part("paper", ("r", [5, 3, 27, 7]), lit=1)
    p.part("paper", ("r", [4, 25, 26, 29]), lit=1)
    p.dots("paper", (26, 5), (25, 5), (25, 27), (24, 27), tone=2)
    p.part("wine", ("p", [(12, 12), (20, 12), (23, 23), (9, 23)]), line=False, lit=1)
    p.part("furs", ("r", [11, 10, 21, 12]), line=False)
    p.dots("coin", (16, 12), (16, 13), tone=0)
    return p


def road_map():
    p = Pic(32, 32)
    p.part("paper", ("p", [(3, 6), (11, 8), (19, 5), (28, 7), (29, 25), (20, 26), (12, 24), (4, 26)]), lit=1, dark=1)
    p.dots("paper", *[(11, y) for y in range(9, 24)], *[(20, y) for y in range(7, 25)], tone=2)
    p.part("hill", ("p", [(5, 13), (8, 9), (11, 12), (14, 9), (17, 13)]), line=False)
    p.dots("way", *[(x, 17 + round(math.sin(x / 4) * 1.4)) for x in range(5, 28)], *[(x, 18 + round(math.sin(x / 4) * 1.4)) for x in range(5, 28)], tone=1)
    p.dots("murk", *[(22 + (y > 15), y) for y in range(9, 25)], tone=1)
    p.dots("cloth", (6, 20), (8, 20), (7, 21), (6, 22), (8, 22), tone=1)
    return p


if __name__ == "__main__":
    save(PROPS, "road_clues", [clue(k) for k in range(5)])
    for name, draw in (("caravan_seal", seal), ("red_fletching", feather), ("ataman_coin", pierced), ("ataman_cloak", cloak), ("recipe_ataman_cloak", recipe), ("map_tract", road_map)):
        save(ITEMS, name, [draw()])

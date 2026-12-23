"""Вещи Утонувшего города: находки, камертон, рецепт, карта, пузыри, труба и ворота. python art/native-production/road/sunken.py"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, ITEMS, PROPS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"copper": "b4e4c4 6cb092 3c7466 1c3438", "coin": "ffe6a0 e0ac50 9a6c34 442c1c", "air": "f2ffff b4e8f4 6cb4d4 2c5c80", "wax": "fff8e0 ecd8a8 b89c74 4c3c34",
                                       "fire": "fff4c0 ffc860 e07838 70342c", "jell": "ffe4f0 e8b0d0 a078b8 443468", "sea": "a8dcd8 5c9ca8 34647c 182c44", "steel": "e8f0f0 a8b8c0 62707e 20283a",
                                       "wall": "b3b3a0 82897e 565c62 2b2c33", "rust": "c98a5c 94603e 623c34 2c1e20"}.items()})


def watch():
    """Часы утопца: крышка в зелени, стрелки стоят, стекло треснуло."""
    p = Pic(32, 32)
    p.part("coin", ("e", [13, 1, 19, 7]), lit=1)
    p.dots(DARK, (15, 4), (16, 4), (17, 4), (16, 3), (16, 5))
    p.part("copper", ("e", [5, 6, 27, 28]), lit=3, dark=3)
    p.part("wax", ("e", [8, 9, 24, 25]), lit=1, dark=2)
    p.dots(DARK, *[(16, y) for y in range(12, 18)], *[(16 + k, 17 + k * 0.5) for k in range(5)], (16, 10), (16, 24), (9, 17), (23, 17))
    p.dots("air", *[(10 + k, 22 - k) for k in range(5)], (15, 19), (14, 22), (15, 23), tone=1)
    return p


def lamp():
    """Огонёк медузы: капля света в комке студня."""
    p = Pic(32, 32)
    for x, y in ((9, 27), (14, 30), (19, 28), (24, 26)):
        p.part("jell", ("l", [(x, 18), (x - 1, 23), (x, y)], 2), line=True)
    p.part("jell", ("e", [4, 3, 28, 23]), lit=3, dark=3)
    p.part("fire", ("e", [10, 7, 22, 19]), lit=3, dark=2, line=False)
    p.dots(WHITE, (14, 11), (15, 11), (14, 12), (15, 12), (16, 11), (8, 8), (9, 7), (10, 6), (8, 9))
    return p


def candle():
    """Свеча хора: огарок с пламенем, которое не гаснет."""
    p = Pic(32, 32)
    p.part("coin", ("e", [5, 23, 27, 30]), lit=1, dark=2)
    p.part("wax", ("p", [(11, 13), (21, 13), (22, 26), (10, 26)]), lit=2, dark=2)
    p.part("wax", ("p", [(9, 20), (12, 14), (13, 24)]), line=False, lit=1)
    p.dots(DARK, (16, 12), (16, 11))
    p.part("fire", ("p", [(16, 1), (20, 7), (18, 11), (14, 11), (12, 7)]), lit=2, dark=1)
    p.dots(WHITE, (16, 7), (16, 8), (15, 8), (16, 9))
    return p


def fork():
    """Камертон Хора: посох с двумя зубцами, между ними стоит нота света."""
    p = Pic(32, 32)
    p.part("sea", ("l", [(3, 29), (14, 18)], 3), lit=1)
    p.part("steel", ("l", [(14, 18), (12, 11), (20, 3)], 3), lit=1, dark=1)
    p.part("steel", ("l", [(14, 18), (21, 20), (29, 12)], 3), lit=1, dark=1)
    p.part("coin", ("e", [11, 15, 17, 21]))
    p.part("air", ("e", [18, 9, 23, 14]), line=False, lit=2)
    p.dots(WHITE, (20, 11), (21, 11), (25, 7), (26, 6), (16, 12), (5, 25))
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(7, 5), (27, 5), (25, 27), (6, 27)]), lit=1, dark=2)
    p.part("paper", ("r", [5, 3, 27, 7]), lit=1)
    p.part("paper", ("r", [4, 25, 26, 29]), lit=1)
    p.dots("paper", (26, 5), (25, 5), (25, 27), (24, 27), tone=2)
    p.part("steel", ("l", [(12, 10), (12, 16), (20, 16), (20, 10)], 2), ("l", [(16, 16), (16, 23)], 2), line=False)
    p.dots(WHITE, (12, 11), (20, 11))
    return p


def city_map():
    p = Pic(32, 32)
    p.part("paper", ("p", [(3, 6), (11, 8), (19, 5), (28, 7), (29, 25), (20, 26), (12, 24), (4, 26)]), lit=1, dark=1)
    p.part("sea", ("p", [(5, 17), (12, 16), (20, 18), (27, 16), (27, 23), (20, 24), (12, 22), (6, 23)]), line=False)
    p.dots("paper", *[(11, y) for y in range(9, 16)], *[(20, y) for y in range(7, 17)], tone=2)
    for y in (12, 16):
        p.dots("wall", *[(x, y) for x in range(6, 27)], tone=2)
    p.part("wall", ("r", [13, 8, 15, 14]), line=False)
    p.part("copper", ("p", [(12, 8), (14, 5), (16, 8)]), line=False)
    p.dots("air", *[(x, 20 + (x // 3) % 2) for x in range(7, 26)], tone=0)
    return p


def air():
    """Значок воздуха: три пузыря."""
    p = Pic(16, 16)
    for box in ([2, 6, 10, 14], [9, 2, 14, 7], [3, 1, 6, 4]):
        p.part("air", ("e", box), lit=1, dark=1)
    p.dots(WHITE, (4, 9), (5, 8), (10, 4))
    return p


def bubble(size):
    """Пузырёк: тонкое кольцо и блик, внутри прозрачно."""
    p = Pic(8, 8)
    r = (1.0, 1.7, 2.4, 3.2)[size]
    for y in range(8):
        for x in range(8):
            d = math.hypot(x - 3.6, y - 3.6)
            if abs(d - r) < 0.55:
                p.dots("air", (x, y), tone=0 if x + y < 7 else 1)
    if size > 1:
        p.dots(WHITE, (3, 2))
    return p


def big():
    """Пузырь в руках: ободок, отсвет снизу и два блика."""
    p = Pic(32, 32)
    for y in range(32):
        for x in range(32):
            d = math.hypot(x - 15.5, y - 15.5)
            if 12.4 < d < 13.6:
                p.dots("air", (x, y), tone=0 if x + y < 30 else 1)
            elif d <= 12.4:
                p.dots((190, 240, 250, 74 if d < 9.5 or x + y < 30 else 120), (x, y))
    p.dots(WHITE, *[(8 + k, 11 - k) for k in range(4)], *[(8 + k, 12 - k) for k in range(5)], (20, 24), (21, 23), (22, 22))
    return p


def pipe():
    """Старая труба мехов: медный раструб торчит из мостовой."""
    p = Pic(20, 16)
    p.part("wall", ("e", [2, 9, 17, 14]), lit=1, dark=2)
    p.part("copper", ("r", [6, 5, 13, 11]), lit=2, dark=2)
    p.part("copper", ("e", [4, 2, 15, 7]), lit=1, dark=1)
    p.dots(DARK, *[(x, 4) for x in range(7, 13)], *[(x, 5) for x in range(6, 14)])
    return p


def gate(opened):
    """Ворота Певческого дома с ребра: каменные косяки сверху и снизу, между ними решётка."""
    p = Pic(28, 112)
    for y in (4, 92):
        p.part("wall", ("r", [3, y + 6, 24, y + 17]), lit=1, dark=2)
        p.part("wall", ("r", [1, y, 26, y + 6]), lit=2, dark=1)
    if opened:
        p.part("rust", ("r", [8, 23, 19, 28]), lit=1, dark=1)                      # решётку подняли в верхний косяк
        p.dots("rust", (10, 30), (13, 31), (16, 30), (10, 29), (13, 30), (13, 29), (16, 29), tone=1)
        return p
    for x in (8, 13, 18):
        p.part("rust", ("r", [x, 22, x + 1, 92]), lit=1, dark=1)
    for y in range(28, 90, 12):
        p.part("rust", ("r", [6, y, 21, y + 2]), lit=1, dark=1)
        p.dots("coin", (9, y + 1), (14, y + 1), (19, y + 1), tone=1)
    p.part("coin", ("p", [(9, 54), (18, 54), (18, 63), (9, 63)]))                    # замок-нота
    p.dots(DARK, (13, 57), (14, 57), (13, 58), (14, 58), (14, 59), (14, 60))
    return p


def note():
    """Красная нота над сбившимся певцом."""
    p = Pic(16, 16)
    p.part("fire", ("l", [(9, 11), (9, 2)], 2), tone=2)
    p.part("fire", ("p", [(9, 2), (14, 4), (14, 7), (10, 5)]), tone=2)
    p.part("fire", ("e", [3, 8, 10, 14]), lit=1, dark=1, tone=2)
    return p


def floor_candle(kind):
    """Свеча на полу дома: два кадра пламени и погасшая с дымком."""
    p = Pic(16, 16)
    p.part("wax", ("r", [6, 8, 9, 14]), lit=1, dark=1)
    if kind == 2:
        p.dots(DARK, (7, 6), (7, 7))
        p.dots("steel", (8, 4), (7, 3), (8, 1), tone=1)
        return p
    p.part("fire", ("p", [(7 + kind, 1), (9, 5), (8, 7), (7, 7), (6, 5)]), lit=1)
    p.dots(WHITE, (7, 5), (8, 5))
    return p


if __name__ == "__main__":
    save(PROPS, "choir_signs", [note(), floor_candle(0), floor_candle(1), floor_candle(2)])
    save(PROPS, "sunken_air", [air()])
    save(PROPS, "bubbles", [bubble(k) for k in range(4)])
    save(PROPS, "bubble_big", [big()])
    save(PROPS, "vent_pipe", [pipe()])
    save(PROPS, "choir_gate", [gate(False), gate(True)])
    for name, draw in (("drowned_watch", watch), ("jelly_lamp", lamp), ("choir_candle", candle), ("choir_fork", fork), ("recipe_choir_fork", recipe), ("map_sunken", city_map)):
        save(ITEMS, name, [draw()])

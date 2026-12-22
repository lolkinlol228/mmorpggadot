"""Вещи Стеклянных песков: находки, забрало, рецепт и карта. python art/native-production/road/sands.py"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, ITEMS, PROPS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"ice": "f0fff8 a4ded0 4c9c9c 163c4a", "deep": "9ad8cc 4a9a9a 2a6470 12303c", "amber": "f4c880 d09048 885028 34201a",
                                       "coin": "ffe6a0 e0ac50 9a6c34 442c1c", "sand": "f4dca8 dcb880 a88258 4c362c", "steel": "e8f0f0 a8b8c0 62707e 20283a"}.items()})


def sting():
    """Стеклянное жало: янтарный сустав, прозрачный пузырь с ядом, игла."""
    p = Pic(32, 32)
    p.part("amber", ("p", [(20, 25), (24, 20), (30, 24), (27, 30), (22, 30)]), lit=1, dark=2)
    p.part("ice", ("e", [10, 10, 25, 25]), lit=3, dark=3)
    p.part("ice", ("p", [(11, 18), (17, 11), (9, 7), (2, 2), (6, 10)]), lit=1, dark=2)
    p.part("amber", ("p", [(14, 18), (22, 17), (21, 22), (17, 23)]), line=False)
    p.dots(WHITE, (14, 13), (15, 12), (16, 12), (13, 14), (6, 6), (7, 7))
    return p


def blank():
    """Гладкая грань: овал лица без глаз и рта, по краю сколы."""
    p = Pic(32, 32)
    p.part("ice", ("p", [(11, 3), (20, 2), (26, 8), (27, 18), (22, 27), (15, 30), (8, 25), (5, 16), (6, 8)]), lit=3, dark=3)
    p.dots("ice", *[(6 + k, 17 - k * 0.5) for k in range(20)], *[(16 + k * 0.3, 16 + k) for k in range(12)], tone=2)
    p.dots("ice", *[(6 + k, 18 - k * 0.5) for k in range(20)], tone=0)
    p.dots(WHITE, *[(10 + k, 11 - k) for k in range(5)], *[(10 + k, 13 - k) for k in range(7)], (21, 22), (20, 23))
    return p


def shard():
    """Осколок Зеркального: клин зеркала с обломком золотой рамы, в нём чужой глаз света."""
    p = Pic(32, 32)
    p.part("deep", ("p", [(8, 6), (25, 3), (21, 17), (13, 30)]), lit=2, dark=3)
    p.dots("ice", *[(12 + k * 0.4, 9 + k) for k in range(18)], *[(13 + k * 0.4, 9 + k) for k in range(16)], tone=0)
    p.part("coin", ("p", [(5, 4), (25, 0), (28, 3), (26, 7), (9, 10), (5, 8)]), lit=2, dark=2)
    p.dots("coin", (10, 5), (15, 4), (20, 3), (12, 7), (17, 6), (22, 5), tone=2)
    p.dots(WHITE, (18, 10), (19, 10), (18, 11), (19, 11), (20, 9), (17, 12))
    return p


def visor():
    """Зеркальное забрало: шлем, вместо лица цельное зеркало."""
    p = Pic(32, 32)
    p.part("steel", ("p", [(8, 12), (11, 5), (17, 3), (23, 6), (26, 13), (26, 26), (21, 29), (9, 28), (6, 22)]), lit=2, dark=3)
    p.part("coin", ("p", [(5, 11), (18, 9), (20, 13), (19, 24), (12, 28), (5, 23)]), lit=1, dark=1)
    p.part("ice", ("p", [(7, 13), (17, 11), (18, 14), (17, 22), (12, 26), (7, 22)]), lit=1, dark=2)
    p.dots(WHITE, *[(8 + k, 19 - k) for k in range(7)], *[(9 + k, 20 - k) for k in range(5)], (15, 22))
    p.part("coin", ("p", [(15, 4), (18, 0), (20, 4)]), lit=1)
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(7, 5), (27, 5), (25, 27), (6, 27)]), lit=1, dark=2)
    p.part("paper", ("r", [5, 3, 27, 7]), lit=1)
    p.part("paper", ("r", [4, 25, 26, 29]), lit=1)
    p.dots("paper", (26, 5), (25, 5), (25, 27), (24, 27), tone=2)
    p.part("coin", ("e", [10, 9, 22, 23]), line=False)
    p.part("ice", ("e", [12, 11, 20, 21]), line=False)
    p.dots(WHITE, (14, 15), (15, 14), (16, 13))
    return p


def sands_map():
    p = Pic(32, 32)
    p.part("paper", ("p", [(3, 6), (11, 8), (19, 5), (28, 7), (29, 25), (20, 26), (12, 24), (4, 26)]), lit=1, dark=1)
    p.dots("paper", *[(11, y) for y in range(9, 24)], *[(20, y) for y in range(7, 25)], tone=2)
    for a, b in ((5, 13), (13, 20), (22, 12)):                          # дюны
        p.dots("sand", *[(a + k, b - round(math.sin(k / 6 * math.pi) * 2)) for k in range(7)], tone=2)
    p.part("ice", ("p", [(21, 17), (25, 16), (26, 20), (22, 22)]), line=False)
    p.part("coin", ("e", [6, 17, 10, 22]), line=False)
    p.dots(DARK, *[(x, 15 + (x // 4) % 2) for x in range(6, 27, 2)])
    return p


def heat():
    """Значок жара: солнце над каплей."""
    p = Pic(16, 16)
    p.part("coin", ("e", [4, 4, 11, 11]), lit=2, dark=1)
    p.dots("coin", (8, 1), (7, 1), (1, 7), (1, 8), (14, 7), (14, 8), (7, 14), (8, 14), (3, 3), (12, 3), (3, 12), (12, 12), tone=0)
    p.dots((224, 84, 52), (6, 8), (7, 9), (8, 9), (9, 8))
    return p


if __name__ == "__main__":
    save(PROPS, "sands_heat", [heat()])
    for name, draw in (("glass_sting", sting), ("blank_face", blank), ("mirror_shard", shard), ("mirror_visor", visor), ("recipe_mirror_visor", recipe), ("map_sands", sands_map)):
        save(ITEMS, name, [draw()])

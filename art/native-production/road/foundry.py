"""Вещи Литейной: находки, фартук, рецепт и карта. python art/native-production/road/foundry.py"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, ITEMS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"iron": "c4ccd4 848e9c 525a6a 262c3a", "hot": "fff6c0 ffcc58 f07a28 8c2c1c", "wood": "c09060 8c6240 5c4230 2e2018", "brass": "ffe6a0 e0ac50 9a6c34 442c1c", "copper": "b4e4cc 6cb098 407c70 1c3c3c",
                                       "red": "f07c5c c04840 7c2c34 341820", "chalk": "ffffff e8e4d8 b4ac9c 545060", "cloth": "8ca0c0 566c94 344468 181e34", "leather": "dca068 a87044 70482e 34201c", "paper": "f4e4bc d0b684 98784c 48341f",
                                       "brick": "b87860 84503f 5a3632 2c1c20", "slate": "6c7488 464c60 2e3244 181a28"}.items()})


def founder_ladle():
    """Ковш с остатком расплава, черен обмотан кожей."""
    p = Pic(32, 32)
    p.part("wood", ("l", [(13, 17), (28, 3)], 3), lit=1, dark=1)
    p.part("leather", ("l", [(22, 8), (26, 4)], 4), dark=1)
    p.part("iron", ("p", [(3, 16), (17, 16), (16, 25), (12, 29), (7, 29), (3, 24)]), lit=2, dark=2)
    p.part("hot", ("e", [3, 13, 17, 19]), lit=2, dark=1)
    p.part("iron", ("p", [(2, 15), (5, 17), (1, 20)]), lit=1)
    p.part("hot", ("l", [(2, 19), (2, 25)], 2), line=False)
    p.dots(WHITE, (8, 15), (9, 15), (12, 16))
    return p


def machine_valve():
    """Медный вентиль с красным колесом: из носика ещё идёт пар."""
    p = Pic(32, 32)
    p.part("copper", ("r", [12, 13, 20, 29]), lit=2, dark=2)
    p.part("copper", ("p", [(18, 17), (28, 17), (28, 23), (18, 23)]), lit=1, dark=1)
    p.part("brass", ("r", [10, 26, 22, 30]), lit=1, dark=1)
    p.part("brass", ("r", [26, 15, 30, 25]), lit=1, dark=1)
    p.part("red", ("e", [6, 2, 26, 13]), lit=2, dark=2)
    p.part("slate", ("e", [10, 5, 22, 10]), line=False)
    p.part("red", ("l", [(8, 7), (24, 7)], 2), line=False)
    p.part("red", ("l", [(16, 4), (16, 11)], 2), line=False)
    p.part("brass", ("e", [14, 5, 19, 10]), lit=1)
    return p


def severin_chalk():
    """Огрызок мела в медном держателе и клочок чертежа с колоколом."""
    p = Pic(32, 32)
    p.part("cloth", ("p", [(3, 8), (22, 4), (26, 25), (6, 29)]), lit=2, dark=2)
    p.dots("chalk", (12, 12), (13, 11), (14, 11), (15, 12), (11, 14), (16, 14), (11, 16), (17, 16), (10, 18), (18, 18), (9, 20), (10, 20), (11, 20), (12, 20), (13, 20), (14, 20), (15, 20), (16, 20), (17, 20), (18, 20), (14, 22), tone=1)
    p.part("chalk", ("p", [(17, 28), (19, 22), (25, 24), (22, 29)]), lit=1, dark=1)
    p.part("brass", ("l", [(23, 23), (28, 11)], 5), lit=2, dark=1)
    p.dots(WHITE, (18, 26), (19, 25))
    return p


def master_apron():
    """Фартук мастера: толстая кожа, медные заклёпки, по кромке тлеет жар."""
    p = Pic(32, 32)
    p.part("wood", ("l", [(10, 8), (13, 2), (19, 2), (22, 8)], 2), dark=1)
    p.part("leather", ("p", [(10, 6), (22, 6), (23, 13), (28, 15), (27, 29), (5, 29), (4, 15), (9, 13)]), lit=2, dark=2)
    p.part("wood", ("r", [4, 15, 28, 17]), dark=1)
    p.part("brass", ("r", [14, 14, 18, 18]), lit=1)
    p.part("leather", ("p", [(10, 20), (22, 20), (21, 26), (11, 26)]), lit=1, dark=1)
    p.part("hot", ("l", [(5, 29), (27, 29)], 2), line=False)
    p.dots("hot", (8, 27), (13, 28), (19, 27), (24, 28), (6, 25), (26, 25), tone=1)
    p.dots("brass", (11, 8), (21, 8), (11, 21), (21, 21), tone=0)
    p.dots(WHITE, (12, 9), (13, 9))
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(5, 5), (26, 4), (27, 26), (6, 28)]), lit=2, dark=2)
    p.part("wood", ("r", [3, 3, 28, 6]), dark=1)
    p.part("wood", ("r", [4, 26, 29, 29]), dark=1)
    p.part("leather", ("p", [(13, 9), (20, 9), (21, 14), (23, 15), (22, 23), (11, 23), (10, 15), (12, 14)]), lit=1, dark=1)
    p.part("hot", ("l", [(11, 23), (22, 23)], 1), line=False)
    p.dots("paper", (8, 10), (9, 10), (8, 13), (8, 16), (25, 11), (25, 14), tone=2)
    return p


def foundry_map():
    """Карта: три печи, жёлоб и яма с колоколом."""
    p = Pic(32, 32)
    p.part("paper", ("p", [(2, 5), (11, 3), (21, 6), (30, 4), (30, 27), (21, 29), (11, 26), (2, 28)]), lit=2, dark=2)
    for x in (6, 14, 22):
        p.part("brick", ("p", [(x + 1, 7), (x + 4, 7), (x + 5, 13), (x, 13)]), lit=1)
    p.part("hot", ("l", [(8, 14), (16, 17), (24, 14)], 2), line=False)
    p.part("hot", ("l", [(16, 15), (16, 20)], 2), line=False)
    p.part("slate", ("e", [8, 19, 24, 27]), line=False)
    p.part("brass", ("p", [(15, 19), (17, 19), (20, 25), (12, 25)]), lit=1)
    return p


if __name__ == "__main__":
    for name, draw in (("founder_ladle", founder_ladle), ("machine_valve", machine_valve), ("severin_chalk", severin_chalk), ("master_apron", master_apron), ("recipe_master_apron", recipe), ("map_foundry", foundry_map)):
        save(ITEMS, name, [draw()])

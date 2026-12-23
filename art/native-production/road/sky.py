"""Вещи Парящих скал: находки, перо, рецепт, карта, осколок камня и воздушные рисунки. python art/native-production/road/sky.py"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "bog"))
from draw import DARK, ITEMS, PROPS, WHITE, Pic, R, ramp, save   # noqa: E402

R.update({k: ramp(v, 200) for k, v in {"gold": "ffe6a0 e0ac50 9a6c34 442c1c", "quill": "e4e8ec a4acbc 646c84 282c40", "down": "fff8ea dcd2c2 9c948e 484450", "slab": "c8c6bc 94949a 62626e 2c2c38",
                                       "core": "f4ffff a0ecff 4cb0ec 1c4884", "storm": "7c98d0 48649c 2c4274 121c3c", "paper": "f4e4bc d0b684 98784c 48341f", "red": "f07c5c c04840 7c2c34 341820", "wood": "c09060 8c6240 5c4230 2e2018", "sail": "fff6e0 e4d4b0 b09c7c 584a44", "rope": "e4cc94 b08c58 745838 34261c",
                                       "sky": "c4e4f4 80b4d4 4c7ca8 203c60", "grass": "a4bc64 6c8c48 446038 1c2c20"}.items()})


def feather(p, x0, y0, x1, y1, w, name, tip):
    """Перо от пера к кончику: опахало с прорезями и светлый стержень."""
    a, b = np.array([x0, y0], float), np.array([x1, y1], float)
    d = (b - a) / np.linalg.norm(b - a)
    n = np.array([-d[1], d[0]])
    at = lambda k, s: tuple(a + (b - a) * k + n * s)
    p.part(name, ("p", [at(.18, 0), at(.34, w), at(.72, w * .9), at(1, 0), at(.74, -w * .7), at(.36, -w * .8)]), lit=2, dark=2)
    p.part(tip, ("p", [at(.72, w * .8), at(1, 0), at(.74, -w * .6)]), line=False, lit=1)
    p.dots(DARK, at(.5, w * .8), at(.5, w * .6), at(.62, -w * .6), at(.42, -w * .6))
    p.part("down", ("l", [at(0, 0), at(.9, 0)], 1), line=False)
    return p


def griffin_quill():
    """Маховое перо грифона с рыжей прядью и биркой почтаря."""
    p = feather(Pic(32, 32), 5, 28, 28, 3, 5, "quill", "storm")
    p.part("red", ("l", [(6, 24), (10, 27)], 3), lit=1)
    p.part("gold", ("e", [10, 24, 16, 30]), lit=1)
    p.dots(DARK, (13, 27))
    return p


def stone_heart():
    """Голубой огонёк между двумя плитами: на нём держалась каменная птица."""
    p = Pic(32, 32)
    p.part("core", ("e", [8, 9, 24, 23]), lit=3, dark=2)
    p.dots(WHITE, (13, 13), (14, 13), (13, 14), (15, 12))
    p.part("slab", ("p", [(4, 8), (9, 3), (24, 4), (28, 9), (22, 12), (9, 12)]), lit=2, dark=2)
    p.part("slab", ("p", [(3, 23), (10, 20), (24, 20), (29, 24), (23, 29), (8, 29)]), lit=2, dark=2)
    p.dots(DARK, (15, 6), (16, 7), (17, 7), (12, 25), (13, 26), (14, 26))
    return p


def storm_crest():
    """Три пера короны Буревестника, сцеплены молнией."""
    p = Pic(32, 32)
    for x1, y1 in ((5, 5), (27, 5)):
        feather(p, 16, 29, x1, y1, 4, "storm", "core")
    feather(p, 16, 30, 16, 1, 5, "storm", "core")
    p.part("gold", ("p", [(12, 23), (20, 23), (19, 29), (13, 29)]), lit=1, dark=1)
    p.dots(WHITE, (9, 12), (10, 13), (22, 12), (23, 11), (16, 6))
    return p


def storm_feather():
    """Перо Буревестника на цепочке: оправлено в золото, по краю бежит молния."""
    p = Pic(32, 32)
    p.part("gold", ("l", [(4, 2), (7, 9), (16, 12), (25, 9), (28, 2)], 1))
    p.part("gold", ("e", [12, 9, 20, 16]), lit=1, dark=1)
    feather(p, 16, 11, 16, 31, 6, "storm", "core")
    p.part("core", ("e", [14, 11, 18, 15]), line=False)
    p.dots(WHITE, (12, 19), (13, 20), (12, 21), (13, 22), (20, 24), (19, 25), (20, 26))
    return p


def recipe():
    p = Pic(32, 32)
    p.part("paper", ("p", [(5, 5), (26, 4), (27, 26), (6, 28)]), lit=2, dark=2)
    p.part("rope", ("r", [3, 3, 28, 6]), dark=1)
    p.part("rope", ("r", [4, 26, 29, 29]), dark=1)
    feather(p, 12, 25, 21, 8, 4, "storm", "core")
    p.dots("paper", *[(x, 10) for x in range(8, 13)], *[(x, 13) for x in range(8, 12)], *[(x, 22) for x in range(20, 25)], tone=2)
    return p


def sky_map():
    """Карта: острова в облаках и пунктир полёта."""
    p = Pic(32, 32)
    p.part("paper", ("p", [(2, 5), (11, 3), (21, 6), (30, 4), (30, 27), (21, 29), (11, 26), (2, 28)]), lit=2, dark=2)
    p.part("sky", ("p", [(5, 8), (27, 8), (27, 25), (5, 25)]), line=False)
    for x, y, w in ((6, 19, 8), (18, 20, 8), (12, 11, 9)):
        p.part("slab", ("p", [(x + 1, y + 2), (x + w - 1, y + 2), (x + w / 2, y + 6)]), line=False)
        p.part("grass", ("e", [x, y, x + w, y + 3]), line=False)
    p.dots("red", (12, 18), (13, 17), (14, 16), (21, 18), (20, 17), (19, 16), tone=1)
    return p


def chunk():
    """Осколок путевого камня с куском знака, стоит в траве."""
    p = Pic(24, 24)
    p.part("slab", ("p", [(4, 21), (6, 10), (12, 4), (17, 8), (20, 21)]), lit=2, dark=3)
    p.part("core", ("l", [(9, 16), (12, 10), (15, 15)], 2), line=False)
    p.dots(WHITE, (12, 10), (12, 11))
    p.part("grass", ("p", [(2, 22), (5, 18), (8, 22), (12, 20), (16, 22), (19, 18), (22, 22)]), dark=1)
    return p


def rope_post():
    """Нижний столбик канатной переправы: подпорка, обмотка и железное кольцо."""
    p = Pic(24, 58)
    p.part("wood", ("l", [(13, 34), (21, 55)], 3), dark=1)
    p.part("wood", ("p", [(9, 5), (14, 5), (15, 56), (8, 56)]), lit=2, dark=2)
    p.part("rope", ("r", [8, 8, 15, 13]), lit=1, dark=1)
    p.part("slab", ("p", [(3, 57), (6, 51), (17, 51), (21, 57)]), lit=2, dark=1)
    p.dots(DARK, (10, 22), (12, 30), (10, 41))
    return p


def air():
    """Шесть клеток по 24: парус, ремень, силуэт падающего, перо в земле, гнездо молний в двух кадрах."""
    p = Pic(144, 24)
    p.part("sail", ("p", [(1, 13), (4, 5), (12, 1), (20, 5), (23, 13), (17, 11), (12, 12), (7, 11)]), lit=2, dark=1)
    p.part("red", ("p", [(9, 2), (15, 2), (15, 11), (9, 11)]), line=False)
    for a, b in (((3, 13), (10, 22)), ((21, 13), (14, 22)), ((12, 12), (12, 22))):
        p.part("rope", ("l", [a, b], 1), line=False)
    p.part("slab", ("e", [31, 4, 41, 13]), lit=1)
    p.dots(DARK, (35, 8), (36, 8), (36, 9), (37, 9))
    p.part("rope", ("l", [(36, 13), (32, 21), (40, 21), (36, 13)], 1), line=False)
    p.part("storm", ("e", [57, 3, 63, 9]), lit=1)
    p.part("storm", ("l", [(60, 9), (60, 15)], 5), lit=1)
    for a, b in (((60, 10), (52, 6)), ((60, 10), (68, 5)), ((59, 15), (54, 21)), ((61, 15), (67, 20))):
        p.part("storm", ("l", [a, b], 3))
    feather(p, 86, 1, 82, 23, 4, "storm", "core")
    for k in range(2):
        x = 96 + 24 * k
        rng = np.random.default_rng(5 + k)
        for i in range(7):
            a = i * .9 + k * .45
            q = [(x + 12, 12)]
            for r in (4, 7, 11):
                q.append((x + 12 + np.cos(a + rng.uniform(-.4, .4)) * r, 12 + np.sin(a + rng.uniform(-.4, .4)) * r))
            p.part("core", ("l", q, 1), line=False, tone=i % 2 + 1)
        p.part("core", ("e", [x + 7, 7, x + 17, 17]), lit=3, dark=1)
        p.dots(WHITE, *[(x + 10 + i, 10 + j) for i in range(4) for j in range(4)])
    return p


if __name__ == "__main__":
    for name, draw in (("griffin_quill", griffin_quill), ("stone_heart", stone_heart), ("storm_crest", storm_crest), ("storm_feather", storm_feather), ("recipe_storm_feather", recipe), ("map_sky", sky_map)):
        save(ITEMS, name, [draw()])
    save(PROPS, "sky_chunk", [chunk()])
    save(PROPS, "sky_air", [air()])
    save(PROPS, "rope_post", [rope_post()])

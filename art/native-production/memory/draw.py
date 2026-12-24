"""Картинки воспоминаний (45 уровень): python art/native-production/memory/draw.py
memory_folk.png - люди (people.py), memory_things.png - вещи и мелкие звери (things.py), клетки 64x64, ступни на строке 45.
memory_floor.png - рваное пятно памяти на земле, memory_motes.png - знаки прежних хозяев 9x9, memory_marks.png - метки в подсказке 11x11.
Собирает всё scripts/memory_fx.gd. Цвет людей и вещей в игре меняет шейдер, важна только светлота."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import people   # noqa: E402
import things   # noqa: E402

OUT = HERE.parents[2] / "assets/custom/vfx"


def grid(rows, cell=64):
    w = max(len(r) for r in rows)
    out = np.zeros((len(rows) * cell, w * cell, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, a in enumerate(row):
            out[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell] = a
    return out


def save(name, a):
    Image.fromarray(a).save(OUT / f"memory_{name}.png", optimize=True)


# ---------- пятно на земле: в середине сплошное, к краю редеет точками 4x4
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16


def floor(seed, w=144, h=56):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w]
    a = np.arctan2((y - h / 2) / h, (x - w / 2) / w)
    edge = 0.86 + sum(rng.uniform(0.03, 0.08) * np.sin(a * k + rng.uniform(0, 6)) for k in (2, 3, 5, 7, 11))
    r = np.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2)) / edge
    keep = (1.0 - r) * 2.6 > np.tile(BAYER, (h // 4, w // 4)) + 0.02
    out = np.zeros((h, w, 4), np.uint8)
    out[keep] = (40, 40, 44, 255)
    for _ in range(26):                                                # крошки и трещинки, чтобы пол не был пустым
        px, py = int(rng.uniform(w * 0.2, w * 0.8)), int(rng.uniform(h * 0.25, h * 0.8))
        for i in range(rng.integers(2, 6)):
            if keep[py, px + i]:
                out[py + (i > 2), px + i] = (90, 90, 94, 255)
    return out


# ---------- знаки 9x9 и метки 11x11 точками
MOTES = {
    "acid_blade": ["....w....", "....l....", "...lwl...", "..lwlll..", "..wllml..", "..lllml..", "...mmm...", ".........", "........."],
    "moon_bow": ["...l.l...", "...w.w...", ".l.w.w.l.", ".w.....w.", "...lll...", "..lwwll..", "..lllll..", "...m.m...", "........."],
    "tusk_axe": ["..ll.ll..", ".lwl.lwl.", ".lwl.lwl.", ".lwl.lwl.", ".lll.lll.", "..l...l..", ".........", "..m...m..", "........."],
    "weaver_cloak": ["....m....", "l...m...l", ".l..m..l.", "..lwwwl..", ".mwwlwwm.", "l..www..l", "..l...l..", ".l.....l.", "........."],
    "hive_amulet": ["..ww.ww..", ".wllwllw.", "..wl.lw..", "..mlml...", ".lmlmlml.", "..lmlml..", "...lml...", ".........", "........."],
    "winter_plate": ["l..l.l..l", "w..w.w..w", ".l.l.l.l.", ".........", "..lllll..", ".lwwwwll.", ".lwllllm.", "..lllmm..", "........."],
    "silent_dagger": [".........", "...l.l...", "l..lwl..l", "lw.lll.wl", "lwwlllwwl", "lllllllll", "l.l.l.l.l", "....m....", "........."],
    "storm_feather": [".......ww", ".....wwl.", "....wwll.", "...wwllm.", "..wwllm..", "..wllm...", "..llm....", ".m.......", "m........"],
    "deep_shield": ["ww...ww..", "w.l.l.w..", "lwl.lwl..", ".lll.....", "..ll.....", "...lll...", "....lwl..", ".....llm.", "......m.."],
    "dawn_scepter": [".ww...ww.", ".wwl.lww.", "..wlllw..", "...lll...", "...lll...", "..lllll..", ".lwl.lwl.", ".ll...ll.", "........."],
    "soul_lantern": ["wwwwwwwww", "wlllllllw", "wlmmmlmlw", "wlllllllw", "wlmlmmmlw", "wlllllllw", "wwwwwwwww", ".........", "........."],
    "shadow_fang": ["....w....", "...w.w...", "....w....", "..lwwwl..", ".lwllllm.", ".lwlllmm.", ".lllllmm.", "..llmmm..", "...mmm..."],
    "mountain_hammer": ["....w....", "....w....", "..l.w.l..", "...lwl...", "wwwwwwwww", "...lwl...", "..l.w.l..", "....w....", "....w...."],
    "bell_hammer": ["....w....", "...wll...", "..wllml..", "..wlmll..", "..wllml..", ".wlllmll.", "wwwwwwwww", "....l....", "........."],
    "backwater_charm": ["...w..w..", "..ww..ww.", "..wl..lw.", "..wllllw.", "...llll..", "....ll...", "....ll...", "...lll...", "...m....."],
    "master_apron": ["w........", ".w.......", "..l......", "...llllll", "...wwwwww", "...lllllm", "...llllmm", "....lmmm.", "........."],
    "choir_fork": ["...wwwww.", "...wllll.", "...w...w.", "...w...w.", "...w...w.", ".www.www.", "wlll.llw.", ".ll..ll..", "........."],
    "mirror_visor": ["..wwwww..", ".wlllllw.", ".wlwlllw.", ".wwllllw.", ".wlllllw.", ".wlllwlw.", ".wllwllw.", "..wwwww..", "...lll..."],
    "ataman_cloak": ["..wwwww..", ".wlllllm.", "wllmmmllm", "wlm...wlm", "wlm...wlm", "wllwwwllm", ".wlllllm.", "..mmmmm..", "........."],
    "bog_boots": [".w.......", ".w.w.w...", "...w.w.w.", ".www...w.", ".wwwwww..", ".lwwwww..", ".lllwww..", "..lllll..", "...lll..."],
    "spare_minute": ["wwwwwwwww", ".l.....l.", ".lwwwwwl.", "..lwwwl..", "...lwl...", "..l.w.l..", ".l..w..l.", ".lwwwwwl.", "wwwwwwwww"],
}
MARKS = {
    "seen": [                # следы босых ног уходят: большие пальцы внутрь
        "......ww.kk", "......kkl.l", "......lwwwk", "...ww.lwwwl", "l.lkk.klwwk", "kwwwl.kkwlk", "lwwwl..lwlk", "kwwlk..lllk", "kwlkk..kkk.", "klwl.......", "klll......."],
    "keep": [                # узелок из парусины, перевязан
        "..kk...kk..", ".kwwk.kllk.", ".kwwlkllmk.", "..kkwllmk..", "...kRrRk...", "..kwwllmk..", ".kwwwlwlmk.", "kwwwwllwlmk", "kwlwwwlllmk", "kllwlllmmmk", ".kkkkkkkkk."],
    "clean": [               # клещи держат вещь в огне
        "..kk...kk..", "..kik.ksk..", "...kiksk...", "...kisik...", "..kik.ksk..", "..kik.ksk..", ".kkkiwskkk.", "kokkywykkok", "koykyyykyok", "kooyywyyook", ".kkoooookk."],
}
C = {"k": (26, 24, 34), "w": (244, 238, 218), "l": (190, 178, 158), "m": (128, 114, 106), "r": (214, 150, 118), "R": (178, 98, 78), "d": (112, 56, 58),
     "i": (178, 184, 194), "s": (104, 110, 126), "y": (255, 208, 110), "o": (226, 110, 48)}


def dots(rows, n, tone=None):
    a = np.zeros((n, n, 4), np.uint8)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row[:n]):
            if ch != ".":
                a[y, x] = (*(tone or C)[ch], 255)
    return a


def main():
    f, t = people.rows(), things.rows()
    save("folk", grid([[people.bake(n, k) for k in row] for n, row in f.items()]))
    save("things", grid([[k.a for k in row] for row in t.values()]))
    save("floor", np.concatenate([floor(3), floor(8), floor(21)]))
    grey = {"w": (255, 255, 255), "l": (190, 190, 190), "m": (120, 120, 120)}
    save("motes", np.concatenate([dots(m, 9, grey) for m in MOTES.values()], 1))
    save("marks", np.concatenate([dots(m, 11) for m in MARKS.values()], 1))
    print("const FOLK := %s" % str(list(f)).replace("'", '"'))
    print("const THINGS := %s" % str(list(t)).replace("'", '"'))


if __name__ == "__main__":
    main()

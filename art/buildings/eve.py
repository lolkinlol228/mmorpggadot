"""Вещи Изнанки: python art/buildings/eve.py [имя ...].

Стол у колодца: накануне удара каждый дом выносил по одной вещи под звон, на удачу. Дверь — от дома мастера Северина."""
import sys

from PIL import Image, ImageDraw

from blocks import Scene, render, ry, rz, shadow
from build import OUT
import foundry  # noqa: F401
from blocks import R

R.update(cloth=["d9cba6", "bfae88", "9c8b6b", "74664f", "4c4237"], red=["b5604e", "934a40", "6f3835", "4b2a2c", "2f1d22"])


def table():
    """Длинный стол из козел и досок, скатерть с красной каймой. Места хватает на пять вещей."""
    s = Scene(431)
    for x in (-42, 42):
        for q in (-1, 1): s.box((x, 11 + q * 6, 8), (3.4, 3.4, 18), "wood")
        s.box((x, 11, 6), (3, 14, 2.6), "plank")
    s.box((0, 11, 17), (100, 21, 3), "plank"); s.box((0, 11, 19), (92, 21.6, 1.2), "cloth"); s.box((0, .2, 15), (92, 1, 7), "cloth"); s.box((0, -.2, 12.4), (92, 1.2, 2), "red")
    for x in range(-40, 44, 16): s.box((x, -.6, 9.8), (3, 1, 3), "red")
    return s


def door(light):
    """Дверь в косяке: дома вокруг давно нет. light — под ней и в щелях горит свет."""
    s = Scene(433)
    s.box((0, 5, 1.4), (34, 13, 3), "granite"); s.box((-13, 5, 24), (4.4, 6, 46), "wood"); s.box((13, 5, 24), (4.4, 6, 46), "wood"); s.box((0, 5, 48), (34, 7, 5), "wood"); s.box((0, 4, 52), (38, 10, 2.4), "plank")
    s.box((0, 7.4, 24.4), (21.6, 1.6, 43), "glow" if light else "dark")
    for i in range(4): s.box((-7.8 + i * 5.2, 5, 25.4), (4.6 if light else 5, 2.6, 39 if light else 42), "plank" if i % 2 else "wood")
    for z in (12, 38): s.box((-1, 3.2, z), (18, 1.2, 2.4), "iron")
    s.box((6.4, 2.6, 24), (2.4, 2, 2.4), "brass"); s.frustum((0, 1.4, 43.4), 2.6, 1.2, 3.4, "brass", 10)
    return s


SPEC = {"eve_table": (table, 124, 44, 54, 32), "eve_door": (lambda: door(True), 54, 70, 22, 62), "eve_door_dark": (lambda: door(False), 54, 70, 22, 62)}
INK = "#2b1d1c"


def things():
    """Пять вещей с соседских порогов, 18×18: подкова, ключ, рыба, сноп, подсолнух, и мелок с колокольчиком для шестого дома."""
    strip = Image.new("RGBA", (18 * 6, 18)); d = ImageDraw.Draw(strip)
    def put(k, rows, pal, x0=0, y0=0):
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c != ".": strip.putpixel((k * 18 + x + x0, y + y0), tuple(int(pal[c][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    iron, gold = {"o": INK, "a": "#c7ccd1", "b": "#8a929c", "c": "#5b616e"}, {"o": INK, "a": "#ffe08a", "b": "#d69f3c", "c": "#8e5f2a"}
    put(0, ["..oooooooo..", ".oaabbbbbco.", "oabboooobbco", "oabo....obco", "oaco....ocbo", "oabo....obco", "oaco....ocbo", "oabbo..obbco", ".oabo..obco.", ".oaao..obbo.", "..oo....oo.."], iron, 3, 3)
    put(1, ["..oooo......", ".oaabbo.....", "oabooboo....", "oabo.obo....", "oabooboo....", ".oabbbbo....", "..oooabbo...", "....ooabbo..", ".....ooabboo", "......oabbbo", ".......obobo", "........o.o."], gold, 3, 3)
    put(2, ["....ooooo.....", "..ooaaabboo.oo", ".oaaabbbbbooco", "oawabbbbbbbbco", "oaaabbbbbbcbo.", ".occcbbbccooco", "..ooccccoo.oo.", "....oooo......"], {"o": INK, "a": "#b9dce4", "b": "#6fa3b8", "c": "#41708c", "w": "#1c1620"}, 2, 5)
    put(3, ["..o.oo.o....", ".oaoaaoao.o.", "oabaabbaboao", "oabbabbabbao", ".oabbbbbbbo.", "..oabbbbbo..", "...orrrro...", "...oabbco...", "..oabbbcco..", "..oabbbcco..", ".oabbbbbcco.", ".ooooooooo.."], {**gold, "r": "#a8503f"}, 3, 3)
    put(4, ["...ooooo...", "..oaaoaao..", ".oaabbbaao.", "oaabcccbaao", "oabcccccbao", "oaabcccbaao", ".oaabbbaao.", "..oaagaao..", "...oogoo...", ".oo.ogo....", "oggoogo....", ".ogggo.....", "..oogo.....", "...ogo....."], {"o": INK, "a": "#ffd257", "b": "#d08e2e", "c": "#5a3a24", "g": "#6f9a4a"}, 4, 2)
    put(5, [".....oo.....", "....obbo....", "...oabbo....", "...oabbco...", "..oabbbco...", "..oabbbco...", ".oabbbbbco..", ".oaabbbbco..", "oooooooooo..", "....occo....", ".....oo....."], gold, 3, 3)
    strip.save(OUT / "eve_things.png", optimize=True)


def one(name):
    if name == "things": things(); return
    make, w, h, ox, oy = SPEC[name]; s = make(); render(s, w, h, ox, oy, 0).save(OUT / f"{name}.png", optimize=True); shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as pool: list(pool.map(one, sys.argv[1:] or [*SPEC, "things"]))

"""Колокольчики гильдии, комната звонаря под колодцем и пустая звонница: python art/buildings/ringer.py [имя ...].

Столбики с колокольчиками стоят там, где у гильдии была работа. В комнате жил звонарь: перед ударом ему нельзя было ни с кем говорить."""
import math
import sys

from PIL import Image

from blocks import R, Scene, gable, render, roof, rx, ry, rz, shadow
from build import OUT
import foundry  # noqa: F401  — палитра литейщиков
from sunken import bell

R.update(verd=["9fc4a6", "6fa08c", "4a7770", "335354", "22363c"], paper=["f0e4c0", "d8c79c", "b09c74", "7e6c54", "4c4038"], wool=["a0584e", "7d4240", "5c3338", "42282f", "2c1e26"])


def post(swing=0.0):
    """Столбик с кронштейном: медный колокольчик позеленел, под ним дощечка для знака. swing — наклон при ударе."""
    s = Scene(401)
    s.box((-7, 6, 2), (12, 10, 4), "stone"); s.box((-7, 6, 19), (4.4, 4.4, 34), "wood"); s.box((-7, 6, 37), (6.4, 6.4, 2.6), "plank")
    s.box((1, 6, 34), (18, 3.4, 3.4), "wood"); s.box((-2.4, 6, 29), (2.6, 2.6, 11), "wood", ry(-.8))
    s.box((-7, 2.4, 14), (10, 1.6, 9), "plank")
    for r0, r1, h, z in ((5.8, 5.4, 1.8, 20), (5.0, 4.2, 3, 21.8), (4.2, 3.6, 3.4, 24.8), (3.6, 1.8, 2.4, 28.2)):                      # колокол качается: низ уходит дальше верха
        s.frustum((7 + math.sin(swing) * (31 - z), 6, z), r0, r1, h, "brass" if z == 20 else "verd", 14)
    s.box((7, 6, 31), (2, 2, 3), "iron"); s.frustum((7 + math.sin(swing) * 14, 6, 18.4), 1.5, 1.5, 2, "iron", 8)
    return s


def tongue():
    """Язык Колокола Удачи: кованый, с человека ростом. Подвешен на цепях к козлам, чтобы не ржавел на полу."""
    s = Scene(409)
    for x in (-26, 26):
        for q in (-1, 1): s.box((x, 12 + q * 9, 26), (4, 4, 54), "wood", rx(q * .3))
        s.box((x, 12, 16), (3.4, 17, 3), "plank")
    s.box((0, 12, 52), (64, 6, 6), "wood")
    for i in range(3): s.box((0, 12, 48 - i * 3), (4 if i % 2 else 2, 2 if i % 2 else 4, 2.6), "iron")
    s.frustum((0, 12, 22), 3.4, 2.4, 20, "iron", 12); s.frustum((0, 12, 38), 4.6, 4.6, 3, "brass", 12)
    s.frustum((0, 12, 6), 5, 9, 9, "iron", 14); s.frustum((0, 12, 15), 9, 4, 8, "iron", 14); s.frustum((0, 12, 13.4), 9.6, 9.6, 2.4, "brass", 14)
    return s


def bed():
    """Койка для подростка: короткая. Одеяло подоткнуто, под койкой сундучок."""
    s = Scene(411)
    for x in (-19, 19):
        for y in (1, 23): s.box((x, y, 7), (3.4, 3.4, 15 if x < 0 else 11), "wood")
    s.box((0, 12, 7), (38, 24, 3.4), "plank"); s.box((-19, 12, 13), (2.6, 24, 7), "plank")
    s.box((1, 12, 10.4), (34, 21, 4), "sail"); s.box((6, 12, 12.4), (25, 22.6, 3.4), "wool"); s.box((-12, 12, 13.4), (8, 15, 3.6), "sail")
    return s


def desk():
    """Стол у стены: дневник, огарок, кружка. На краю стопка исписанных листов."""
    s = Scene(413)
    for x in (-17, 17):
        for y in (2, 18): s.box((x, y, 8), (3, 3, 16), "wood")
    s.box((0, 10, 17), (40, 21, 3), "plank"); s.box((0, 1, 13), (30, 1.6, 4), "wood")
    for q in (-1, 1): s.box((-2 + q * 4.2, 9, 19.6 + .3), (8, 11, 1.4), "paper", ry(q * .12))
    s.box((-2, 9, 19), (18, 12.4, 1), "leather")
    for i in range(3): s.box((13, 12, 19.4 + i * 1.2), (8, 10, 1), "paper", rz(i * .2))
    s.frustum((-14, 14, 18.6), 3, 3, 1.4, "brass", 10); s.frustum((-14, 14, 20), 1.6, 1.4, 5, "sail", 8); s.frustum((-14, 14, 25), 1.4, .3, 3.4, "glow", 8)
    s.box((0, -9, 6), (13, 11, 2.6), "plank")
    for x in (-5, 5):
        for y in (-13, -5): s.box((x, y, 3), (2, 2, 6), "wood")
    return s


def plates():
    """Полка у стены: семь бронзовых голосов, такие же, как в долине. По ним звонарь учил порядок."""
    s = Scene(417)
    for x in (-46, 46): s.box((x, 6, 20), (4, 6, 40), "wood")
    s.box((0, 6, 38), (96, 6, 4), "wood"); s.box((0, 5, 4), (96, 9, 4), "plank")
    for i in range(7): x = -39 + i * 13; s.box((x, 6, 33), (1.4, 1.4, 7), "rope"); bell(s, x, 6, 22 - i % 2, 4.6 + (i % 3) * .4, "verd" if i % 3 else "castbell")
    return s


def ladder():
    """Лестница в шахту колодца. Рядом ведро на верёвке: в нём звонарю спускали еду."""
    s = Scene(419)
    for x in (-8, 8): s.box((x, 10, 34), (3, 3, 74), "wood", rx(-.1))
    for i in range(9): s.box((0, 13.4 - i * .8, 5 + i * 8), (17, 2.4, 2.4), "plank")
    s.box((22, 6, 44), (1.4, 1.4, 60), "rope"); s.frustum((22, 6, 5), 5, 6.4, 9, "plank", 12); s.frustum((22, 6, 11), 6.6, 6.7, 1.8, "iron", 12); s.box((22, 6, 16), (10, 1.4, 1.4), "iron")
    return s


def frame():
    """Звонница без колокола: под балкой висит один язык. Кто звонил, унёс звон с собой."""
    s = Scene(373)
    for i in range(3): s.box((0, 14, 2 + i * 3), (74 - i * 9, 46 - i * 7, 3.4), "granite" if i % 2 else "granite2")
    for x in (-24, 24):
        for y in (4, 24): s.box((x, y, 40), (6, 6, 62), "wood"); s.box((x, y, 12), (9, 9, 6), "granite2")
        s.box((x, 14, 22), (4, 20, 3), "plank", rx(.7)); s.box((x, 14, 66), (6, 28, 5), "wood")
    s.box((0, 4, 69), (62, 6, 6), "wood"); s.box((0, 24, 69), (62, 6, 6), "wood"); s.box((0, 14, 66), (50, 7, 7), "wood")
    for i in range(3): s.box((0, 14, 61 - i * 3), (4 if i % 2 else 2, 2 if i % 2 else 4, 2.6), "iron")
    s.frustum((0, 14, 36), 3, 2.2, 18, "iron", 12); s.frustum((0, 14, 22), 4.4, 8, 8, "iron", 14); s.frustum((0, 14, 30), 8, 3.4, 7, "iron", 14); s.frustum((0, 14, 28.6), 8.6, 8.6, 2.2, "brass", 14)
    for i, (x, y, q) in enumerate(((-15, 6, 4), (12, 4, 5), (-4, 1, 3.4), (18, 14, 4), (-18, 18, 3.6))): s.frustum((x, y, 9.6), q, .6, 2.4, "castbell" if i % 2 else "brass", 9)      # кучки бронзового песка
    roof(s, -38, 39, -6, 34, 71, 20, mats=("tile", "tile", "tile", "roof2", "tile")); gable(s, 34, -2, 30, 71, 17, "plank")
    s.frustum((0, 14, 92), 2.4, 2.4, 4, "brass", 10); s.frustum((0, 14, 96), 1, .3, 8, "brass", 8)
    return s


SPEC = {"ringer_tongue": (tongue, 88, 84, 40, 70), "ringer_bed": (bed, 60, 46, 28, 36), "ringer_desk": (desk, 64, 56, 28, 40), "ringer_bells": (plates, 116, 62, 54, 52),
        "ringer_ladder": (ladder, 58, 96, 20, 84), "town_tongue": (frame, 108, 132, 48, 112)}


def one(name):
    if name == "guild_bell":
        strip = Image.new("RGBA", (40 * 3, 52))
        for k, a in enumerate((0, -.42, .42)): strip.paste(render(post(a), 40, 52, 17, 45, 0), (k * 40, 0))
        strip.save(OUT / "guild_bell.png", optimize=True); shadow(post(), 72, 52, 17, 45).save(OUT / "guild_bell_shadow.png", optimize=True); return
    make, w, h, ox, oy = SPEC[name]; s = make()
    render(s, w, h, ox, oy, 0).save(OUT / f"{name}.png", optimize=True); shadow(s, w + 48, h, ox, oy).save(OUT / f"{name}_shadow.png", optimize=True)


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, sys.argv[1:] or ["guild_bell", *SPEC]))

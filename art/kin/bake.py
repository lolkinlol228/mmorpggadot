"""Листы слоёв всех рас и цвета для игры: python art/kin/bake.py"""
import json
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

import hero
import weapons as W
from layer import CELL, ROLES, Layer
from palette import EYES, FUR, HAIR, INK, R, SKIN
from poses import COLS, DOWN, UP, sheet
from races import BUILDS

OUT = Path(__file__).resolve().parents[2] / "assets/custom/kin"
OUTFITS = ("base", "jerkin", "armor", "robe")
LOOKS = json.loads((OUT.parent / "char_v2/char.json").read_text(encoding="utf-8"))["races"]   # что выбирают в меню
LOCKS = ("straight", "long", "tail", "braid", "bob")
HATS = ("helm", "hood", "dawn_crown", "mirror_visor")


def lay(paint, both=False, archer=False):
    """Строки 0-2 поверх тела, 3-5 за телом. При both рисунок отдаётся парой (перед, зад)."""
    a = np.zeros((CELL * (6 if both else 3), CELL * COLS, 4), np.uint8)
    for row in range(3):
        for col, p in enumerate(sheet(row, archer)):
            out = paint(p, row, col)
            for k, d in enumerate(out if both else (out,)):
                if d is not None:
                    y = (row + 3 * k) * CELL
                    a[y:y + CELL, col * CELL:(col + 1) * CELL] = d.a
    return a


def split(front, d):
    return (d, None) if front else (None, d)


def pair(draw, slot=""):
    """Обе руки: каждая ложится перед телом или за ним по своей позе."""
    def paint(p, row, col):
        both = Layer(slot), Layer(slot)
        for main in (False, True):
            d = draw(p, row, main)
            m = d.a[..., 3] > 0
            both[0 if hero.in_front(p, row, main) else 1].a[m] = d.a[m]
        return both
    return paint


def layers(race="human"):
    hero.use(race)
    look = {k: [v for v in LOOKS[race][k] if v not in ("none", "bald")] for k in ("hair", "beards", "marks")}
    out = {"boots": lay(lambda p, r, c: hero.legs(p, r, "feet", "m")), "scarf": lay(lambda p, r, c: hero.scarf(p, r)),
           "head": lay(lambda p, r, c: hero.head(p, r))}
    for sex in "mf":
        out[f"legs-{sex}"] = lay(lambda p, r, c: hero.legs(p, r, "", sex))
        if race in ("elf", "goblin", "orc", "felin"):
            out[f"ears-{sex}"] = lay(lambda p, r, c: hero.ears(p, r, sex))
        out[f"eyes-{sex}"] = lay(lambda p, r, c: hero.eyes(p, r, sex))
        for o in OUTFITS:
            key = "" if o == "base" else o
            out[f"torso-{o}-{sex}"] = lay(lambda p, r, c: hero.torso(p, r, key, sex))
            for tail in ("", "-bow"):
                out[f"arms-{o}-{sex}{tail}"] = lay(pair(lambda p, r, m: hero.arm(p, r, m, key, sex), "body"), True, tail != "")
    for tail in ("", "-bow"):
        out["fists" + tail] = lay(pair(hero.fist), True, tail != "")
    out["shield"] = lay(lambda p, r, c: split(r == DOWN, W.shield(p, r)), True)
    if race == "felin":
        out["tail"] = lay(lambda p, r, c: split(r == UP, hero.tail(p, r, c)), True)
    for h in look["hair"]:
        out[f"hair-{h}"] = lay(lambda p, r, c: hero.hair(p, r, h))
    for h in [v for v in LOCKS if v in look["hair"]]:
        out[f"locks-{h}"] = lay(lambda p, r, c: split(r == UP, hero.locks(p, r, h)), True)
    for b in look["beards"]:
        out[f"beard-{b}"] = lay(lambda p, r, c: hero.beard(p, r, b))
    for m in look["marks"]:
        out[f"marks-{m}"] = lay(lambda p, r, c: hero.marks(p, r, m))
    for h in HATS:
        out[f"hat-{h}"] = lay(lambda p, r, c: hero.hat(p, r, h))
    for w in W.REACH:
        bow = w in W.BOWS
        out[f"weapon-{w}"] = lay(lambda p, r, c: split(W.carried(w, p, r, c), W.weapon(w, p, r, c)), True, bow)
    return out


def build(race):
    """Рисует листы одной расы и отдаёт точки хвата."""
    folder = OUT / race
    folder.mkdir(parents=True, exist_ok=True)
    for name, a in layers(race).items():
        Image.fromarray(a).save(folder / f"{name}.png", optimize=True)
    return {f"{r}:{c}": list(hero.hand(p, r, True)[1]) for r in range(3) for c, p in enumerate(sheet(r))}


def main():
    with Pool(4) as pool:
        grips = dict(zip(BUILDS, pool.map(build, BUILDS)))
    data = {"cell": CELL, "columns": COLS, "roles": ROLES, "ink": INK, "ramps": R, "skin": SKIN, "fur": FUR, "hair": HAIR, "eyes": EYES,
            "shoulders": {k: v["y"] for k, v in BUILDS.items()}, "grips": grips}
    (OUT / "kin.json").write_text(json.dumps(data, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()

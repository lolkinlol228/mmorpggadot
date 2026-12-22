"""Листы врагов: python art/foes/bake.py [кто]. Стойка старых врагов лежит рядом в <кто>_rest.png."""
import sys
from pathlib import Path

import beasts
import walkers
import kit

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
FOES = {"slime": (beasts.slime, 30, 26), "wolf": (beasts.wolf, 40, 26), "boar": (beasts.boar, 42, 28), "bear": (beasts.bear, 52, 40), "spider": (beasts.spider, 40, 28),
        "wasp": (beasts.wasp, 28, 26), "bat": (beasts.bat, 36, 26), "ember_dog": (beasts.ember_dog, 40, 26), "crab": (beasts.crab, 36, 26)}
FOES.update({"undead": (walkers.warrior, 32, 38), "undead_archer": (walkers.archer, 32, 38), "undead_necromancer": (walkers.necromancer, 32, 38), "ringer": (walkers.ringer, 34, 38),
             "shell": (walkers.shell, 42, 32), "golem": (walkers.golem, 58, 58), "warden": (walkers.warden, 62, 64)})
SIX = ("ember_dog", "crab")
RING = [kit.P(special="ring", i=i) for i in range(8)]                  # звон, у Панцирника открытая спина
OPEN = [kit.P(special="open", i=i) for i in range(8)]                  # раскрытый Страж
LAYOUT = {k: kit.OLD + [RING] for k in ("ringer", "shell", "warden")}
REST = {"warden": [OPEN, kit.IDLE]}                                    # строки, которые дописываются под основной лист


def build(name, out=OUT):
    draw, w, h = FOES[name]
    if name in SIX:
        kit.sheet(draw, w, h, kit.NEW).save(out / f"{name}.png", optimize=True)
        return
    kit.sheet(draw, w, h, LAYOUT.get(name, kit.OLD)).save(out / f"{name}.png", optimize=True)
    kit.sheet(draw, w, h, REST.get(name, [kit.IDLE])).save(out / f"{name}_rest.png", optimize=True)


if __name__ == "__main__":
    for foe in sys.argv[1:] or FOES:
        build(foe)

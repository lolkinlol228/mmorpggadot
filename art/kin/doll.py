"""Кукла жителя: складывает слои тела, одежды и вещей в один кадр."""
import numpy as np

import hero
from layer import CELL, Layer
from poses import pose


class Doll:
    """Складывает слои одного кадра снизу вверх."""

    def __init__(self, race, row, sex="m", gaze=0, **kw):
        """Голова не двигается: дышат плечи и руки, а в сторону смотрят только глаза (gaze)."""
        hero.use(race)
        kw["head"] = (0, -kw.get("bob", 0))
        self.gaze = gaze
        self.row, self.sex, self.p = row, sex, pose(row, **kw)
        self.a = np.zeros((CELL, CELL, 4), np.uint8)
        self.x, self.y, self.hx, self.hy = hero.anchors(self.p)

    def put(self, *layers):
        for d in layers:
            m = d.a[..., 3] > 0
            self.a[m] = d.a[m]
        return self

    def new(self):
        d = Layer()
        self.extra = d
        return d

    def hand(self, main=True):
        return hero.hand(self.p, self.row, main)[1]

    def legs(self, boots=True):
        self.put(hero.legs(self.p, self.row, "", self.sex))
        return self.put(hero.legs(self.p, self.row, "feet", self.sex)) if boots else self

    def torso(self, outfit=""):
        return self.put(hero.torso(self.p, self.row, outfit, self.sex))

    def head(self, hair="", beard="", ears=False, scarf=True):
        p, row = self.p, self.row
        self.put(hero.head(p, row), hero.eyes(dict(p, head=(self.gaze, p["head"][1])), row, self.sex))
        if scarf:
            self.put(hero.scarf(p, row))
        if beard:
            self.put(hero.beard(p, row, beard))
        if hair:
            self.put(hero.hair(p, row, hair))
        return self.put(hero.ears(p, row, self.sex)) if ears else self

    def arm(self, main, outfit="", sleeve=None):
        old = hero.B
        if sleeve:
            hero.B = dict(old, sleeve=sleeve)
        self.put(hero.arm(self.p, self.row, main, outfit, self.sex))
        hero.B = old
        return self

    def fist(self, main):
        return self.put(hero.fist(self.p, self.row, main))

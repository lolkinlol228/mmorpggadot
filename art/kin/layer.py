"""Слой героя. Хранит не цвет, а материал и тон: цвета кожи, волос и редкости подставляет игра."""
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

CELL = 64
ROLES = ["skin", "hair", "iris", "dark", "white", "steel", "iron", "gold", "wood", "leather", "boot", "cloth", "linen",
         "slate", "moss", "violet", "fur", "bone", "fire", "ghost", "acid", "trim", "trail", "blush", "stone", "moon"]
SLOTS = {"": 0, "body": 1, "feet": 2, "head": 3, "weapon": 4, "offhand": 5}


class Layer:
    """Клетка 64 на 64. Тоны: 0 свет, 1 основной, 2 тень, 3 контур, 4 контур снизу."""

    def __init__(self, slot=""):
        self.a = np.zeros((CELL, CELL, 4), np.uint8)
        self.slot = SLOTS[slot]

    def _put(self, mask, role, tone):
        self.a[mask] = (ROLES.index(role) + 1, tone * 40, self.slot * 40, 255)

    def part(self, role, *shapes, lit=1, dark=1, line=True, tone=None):
        im = Image.new("1", (CELL, CELL))
        q = ImageDraw.Draw(im)
        for kind, pts, *rest in shapes:
            pts = [tuple(int(round(v)) for v in p) for p in pts] if isinstance(pts[0], (tuple, list)) else [int(round(v)) for v in pts]
            if kind == "e":
                q.ellipse(pts, 1)
            elif kind == "r":
                q.rectangle(pts, 1)
            elif kind == "p":
                q.polygon(pts, 1)
            elif kind == "l":
                q.line(pts, 1, rest[0] if rest else 1)
        m = np.array(im)
        big = np.pad(m, 4)
        at = lambda dx, dy: big[4 + dy:4 + dy + CELL, 4 + dx:4 + dx + CELL]
        if line:
            ring = nd.binary_dilation(m) & ~m
            self._put(ring, role, 3)
            self._put(ring & at(0, -1), role, 4)
        t = np.ones(m.shape, int)
        if tone is not None:
            t[:] = tone
        else:
            t[~at(dark, 0) | ~at(0, dark)] = 2
            t[(~at(-lit, 0) & at(dark, 0)) | (~at(0, -lit) & at(0, dark))] = 0
        for k in range(3):
            self._put(m & (t == k), role, k)
        return self

    def dots(self, role, tone, *pts):
        for x, y in pts:
            x, y = int(round(x)), int(round(y))
            if 0 <= x < CELL and 0 <= y < CELL:
                self.a[y, x] = (ROLES.index(role) + 1, tone * 40, self.slot * 40, 255)
        return self


def polar(at, angle, r, side=0.0):
    """Точка на расстоянии r вдоль угла (0 вправо, 90 вниз) и side поперёк."""
    a = math.radians(angle)
    return at[0] + math.cos(a) * r - math.sin(a) * side, at[1] + math.sin(a) * r + math.cos(a) * side

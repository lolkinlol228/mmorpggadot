"""Скелеты склепа: воин, лучник, некромант. Клетка 32 на 38."""
import numpy as np

from paint import ink, rgb

ROLES = ("warrior", "archer", "necromancer")
# рассыпаясь, каждый остаётся в своей одежде: тёмный, средний
CLOTH = {"warrior": ("5a2c30", "8c4038"), "archer": ("2c4a40", "4c7a62"), "necromancer": ("3f2f52", "6e4c8a")}
FALL = {"222b2b": "28243a", "79573b": "8a5a48", "a7a396": "a89c94", "c6bda5": "dccfb0", "e0d4ba": "f8efd4"}
LIFT = {"52515a": "5c6478", "858287": "93a0b0", "383039": "3d3950", "335045": "33584a", "537565": "5a8a6c", "90aa79": "a6c884"}
STEEL = {"bf7947": "8c9aac", "d3be98": "dde6ea", "f3dfb8": "f4f8f4"}


def swap(cell, colors, where=True):
    src = cell.copy()
    for a, b in colors.items():
        cell[(src[..., :3] == rgb(a)).all(-1) & (src[..., 3] > 0) & where] = (*rgb(b), 255)


def paint(role, a):
    out = np.zeros_like(a)
    x, y = np.meshgrid(np.arange(32), np.arange(38))
    for r in range(4):
        for f in range(8):
            at = (slice(r * 38, r * 38 + 38), slice(f * 32, f * 32 + 32))
            c = a[at].copy()
            m = c[..., 3] > 200
            if not m.any():
                continue
            if r == 2 and f >= 2:
                dark, mid = CLOTH[role]
                swap(c, dict(FALL, **{"34343e": dark, "494752": mid}))
            else:
                if role == "warrior":                                  # клинок стальной
                    up = r == 1 and f in (1, 2, 3)
                    swap(c, STEEL, (x < 12) & (y < 13) if up else x < 9)
                swap(c, LIFT)
            ink(c, m, (24, 21, 34))
            out[at] = c
    return out

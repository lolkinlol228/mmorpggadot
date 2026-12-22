"""Листы врагов: python art/foes/bake.py [кто]. Берёт позы из art/foes/base, красит их и добавляет глаза, ядро, колокола и стойку.
Стойка (4 кадра) и раскрытый Страж лежат рядом в <кто>_rest.png. Пёс и краб рисованы сразу начисто и сюда не входят."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import marks
import paint
import skeletons

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1] / "assets/custom/actors"


def load(name):
    return np.array(Image.open(HERE / "base" / f"{name}.png").convert("RGBA"))


def save(a, path):
    Image.fromarray(a).save(path, optimize=True)


def breathe(cell, down):
    """Грудь и голова опускаются на точку: одна строка середины уходит."""
    if not down:
        return cell
    ys = np.where(cell[..., 3].any(1))[0]
    mid = int(ys[0] + (ys[-1] - ys[0]) * 0.55)
    out = cell.copy()
    out[1:mid + 1] = cell[:mid]
    out[0] = 0
    return out


def build(kind, out=OUT):
    w, h = paint.SIZE[kind]
    base = load(kind)
    rows = base.shape[0] // h
    cut = lambda r, f: base[r * h:(r + 1) * h, f * w:(f + 1) * w]
    first = paint.tones(kind, cut(0, 0))

    def frame(r, f, blink=False, breach=None):
        t = paint.tones(kind, cut(r, f))
        q = t.copy()
        if kind == "slime":                                            # глаза основы заменены своими
            inner = np.zeros_like(t, bool)
            ys = np.where((t >= 0).any(1))[0]
            inner[ys[0] + 3:ys[-1] - 1, 3:-3] = True
            inner &= np.roll(t, 2, 1) >= 0
            inner &= np.roll(t, -2, 1) >= 0
            q[(t == 0) & inner] = 2
        elif kind == "shell" and r != 3:
            q[(t == 4) | (t == 6)] = 0
        a = paint.coat(kind, q)
        marks.draw(kind, a, t, first, r, f, blink)
        if breach is not None:
            marks.breach(a, breach, f)
        return a

    main = np.zeros((rows * h, w * 8, 4), np.uint8)
    for r in range(rows):
        for f in range(8):
            jump = marks.jump(w, h, f) if kind == "slime" and r == 1 else None
            src = (0, 0) if kind == "slime" and r == 1 and f in (6, 7) else (r, [0, 3, 2, 3, 3, 0, 0, 0][f] if kind == "slime" and r == 1 else f)
            main[r * h:(r + 1) * h, f * w:(f + 1) * w] = frame(*src) if jump is None else jump
    save(main, out / f"{kind}.png")
    rest = np.zeros((h * (2 if kind == "warden" else 1), w * 8, 4), np.uint8)
    if kind == "warden":
        for f in range(8):
            rest[:h, f * w:(f + 1) * w] = frame(1, 6 if f in (0, 7) else 5, breach=(0, 1, 2, 3, 2, 2, 1, 0)[f])
    for f in range(4):
        rest[-h:, f * w:(f + 1) * w] = breathe(frame(0, 0, blink=f == 3), f in (1, 2))
    save(rest, out / f"{kind}_rest.png")


if __name__ == "__main__":
    for foe in sys.argv[1:] or [*paint.SIZE, *skeletons.ROLES]:
        if foe in skeletons.ROLES:
            sheet = skeletons.paint(foe, load(f"undead_{foe}"))
            name = "undead" if foe == "warrior" else f"undead_{foe}"
            save(sheet[:114], OUT / f"{name}.png")
            save(sheet[114:], OUT / f"{name}_rest.png")
        else:
            build(foe)

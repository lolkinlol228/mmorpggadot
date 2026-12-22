"""Мелочи поверх краски: глаза, ядро Голема, прыжок слизня, раскрытая грудь Стража."""
import numpy as np

from paint import rgb

DARK = rgb("17131f")
# окно в первом кадре, по которому ищется голова в остальных (x, y, x2, y2), и точки глаз
FACE = {"wolf": ((6, 5, 17, 14), [(11, 10, "ffd24a"), (12, 10, "17131f")]),
        "boar": ((5, 9, 16, 19), [(12, 12, "ffd24a"), (13, 12, "17131f"), (12, 11, "17131f"), (13, 11, "17131f"), (7, 16, "e09a88"), (7, 17, "b0605c"), (7, 18, "e09a88"), (8, 16, "e09a88"), (8, 17, "e09a88"), (8, 18, "c47a70"), (10, 15, "fff8e0"), (10, 16, "fff8e0"), (11, 17, "fff8e0"), (11, 18, "fff8e0"), (12, 18, "d8c49c")]),
        "spider": ((11, 11, 19, 18), [(13, 14, "ffe07a"), (15, 13, "ffe07a"), (14, 16, "ffe07a")]),
        "golem": ((20, 17, 33, 28), [(24, 23, "ffc45a"), (27, 23, "ffc45a"), (23, 23, "2a2438"), (25, 23, "2a2438"), (26, 23, "2a2438"), (28, 23, "2a2438"), *[(x, 22, "2a2438") for x in range(23, 29)]]),
        "warden": ((18, 17, 30, 32), [(21, 26, "ff7a3a"), (22, 26, "ffd27a"), (25, 26, "ff7a3a"), (26, 26, "ffd27a")])}
FIX = {("warden", 1, 2): (10, -4), ("warden", 1, 3): (12, -4), ("warden", 2, 0): (9, -11)}   # голова запрокинута, окно не находится


def put(a, x, y, color, inside=False):
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1] and (not inside or a[y, x, 3]):
        a[y, x] = (*(rgb(color) if isinstance(color, str) else color), 255)


def stamp(a, x, y, rows, inks, inside=False):
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c != ".":
                put(a, x + i, y + j, inks[c], inside)


def track(first, t, box, reach=14):
    """Насколько сместилась голова: лучшее совпадение тонов окна."""
    x, y, x2, y2 = box
    want = first[y:y2, x:x2]
    best, at = -1e9, (0, 0)
    for dy in range(-y, t.shape[0] - y2 + 1):
        for dx in range(-x, t.shape[1] - x2 + 1):
            if abs(dx) > reach or abs(dy) > reach:
                continue
            got = t[y + dy:y2 + dy, x + dx:x2 + dx]
            s = -np.minimum(np.abs(got - want), 3).sum() - 0.6 * (abs(dx) + abs(dy))
            if s > best:
                best, at = s, (dx, dy)
    return at


def draw(kind, a, t, first, r, f, blink):
    fallen = r == 2 and f >= 3
    if kind == "golem" and not fallen:
        core(a, t, hot=r == 1 and f in (1, 2, 3))
    if kind in FACE and not fallen and not blink:
        box, dots = FACE[kind]
        dx, dy = FIX.get((kind, r, f)) or track(first, t, box)
        for x, y, c in dots:
            put(a, x + dx, y + dy, c, True)
    if kind == "slime" and not fallen:
        glare(a, blink)


def glare(a, blink):
    """Хмурый взгляд слизня: держится середины тела, как бы оно ни сплющилось."""
    ys, xs = np.where(a[..., 3] > 0)
    y = int(ys.min() + (ys.max() - ys.min()) * 0.56)
    x = int(round((xs.min() + xs.max()) / 2)) - 2
    if blink:
        rows = ["oo...oo"]
        y += 1
    else:
        rows = ["o.....o", "oo...oo", "ow...ow"]
    stamp(a, x - 3, y - (not blink), rows, {"o": "12262e", "w": "f4ffd8"}, True)


def core(a, t, hot):
    ys, xs = np.where(t == 2)
    if len(xs) < 4:
        return
    cx, cy = int(round(xs.mean())), int(round(ys.mean()))
    near = (np.abs(ys - cy) < 5) & (np.abs(xs - cx) < 5)
    cx, cy = int(round(xs[near].mean())), int(round(ys[near].mean()))
    for y in range(-3, 4):
        for x in range(-3, 4):
            d = abs(x) + abs(y)
            if d <= 3:
                c = ("fff4c8" if hot or d == 0 else "ffd060", "ffd060" if hot else "ff9a40", "ff9a40" if hot else "e0602c", "a03a28")[d]
                put(a, cx + x, cy + y, c, True)


RISE = [".....ooo.....", "...ooduuoo...", "..oduxxxuuo..", ".oduxxuuuuuo.", ".oauxuuaaauo.", "odauuaaaaaado", "oauuaaaadaado", "oaaaadaaddado", "oadodaadoaado", "oadjdaadjaddo",
        ".oaddaaadddo.", ".odaaddadddo.", ".odaaaaadddo.", "..odaaddddo..", "..oddaadddo..", "...odddddo...", "...oduuado...", "....odddo....", ".....ooo....."]
APEX = ["......ooooo.....", "....ooduuuudo...", "...oduxxxxuuuo..", "..oduxxuuuuuuuo.", ".oduuxuuaaaauuo.", ".oauuuaaaaaaaado", "odauaaadaaaadado", "oaaadodaaadodado", "oaaadjaaaadjaado",
        "odaaaddaaaaddddo", ".oaaauaaaaadddo.", ".odaaaaaaaddddo.", "..oddaaaaddddo..", "...oddduddddo...", "....ooddddoo....", "......oooo......"]
JELLY = {"o": "0e242a", "d": "23635a", "a": "3f9a78", "u": "76c98c", "x": "c8f0a8", "j": "12262e"}


def jump(w, h, f):
    if f not in (2, 3):
        return None
    rows = RISE if f == 2 else APEX
    a = np.zeros((h, w, 4), np.uint8)
    stamp(a, (w - len(rows[0])) // 2, h - 3 - len(rows), rows, JELLY)
    return a


BREACH = [["..lllllll..", ".smmtgtmms.", "kskkgjgkksk", "kskmnjmmksk", ".mskknkksm.", "..mskkksm..", "...msssm..."],
          [".lli...ill.", "smtkknkktms", "skknajankks", "kmknjxjnkmk", "msknujunksm", ".mskankksm.", "..mssnssm.."],
          ["li.......il", "mtk.nnn.ktm", "skknujjunks", "mknjxxxjnkm", "sknjxxxjnks", "msknujunksm", ".msknjnksm.", "..mssnssm.."],
          ["li...j...il", "mtk.njn.ktm", "skknujjunks", "mknjxjxjnkm", "sknujxjunks", "msknujunksm", ".msknjnksm.", "..mssnssm.."]]
CHEST = {"k": "1a1a2c", "s": "384159", "m": "8492aa", "l": "b6c2cc", "i": "fff0bc", "t": "c98b3e", "g": "f8d67c", "n": "2f7f88", "a": "3aa0a0", "u": "66d0c0", "j": "a8f4e4", "x": "ffffff"}


def breach(a, stage, f):
    x, y = (19, 36) if stage == 0 else (17, 40)
    stamp(a, x, y, BREACH[stage], CHEST, True)

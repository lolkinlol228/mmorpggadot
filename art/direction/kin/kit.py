"""Общий набор для фигурок: цвета нашего мира, свет слева сверху. Контур своего цвета, как у домов и деревьев."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

INK = (30, 27, 38)
# свет, основной, тень, линия внутри фигуры
R = {k: [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in v.split()] for k, v in {
    "steel": "c9cdc6 8f979b 5f6874 343a48", "iron": "8b8d94 62626e 454452 2a2833", "gold": "e6c37a b98a4a 7f5a36 47301f",
    "wood": "b98a58 8a6040 5f4330 35261f", "leather": "b07a4c 825638 5a3c2e 33231f", "boot": "85603f 5f4433 432f2a 281d1e",
    "cloth": "b8705a 94503f 693a36 3b2228", "linen": "e0d4ba bca98a 8d7a66 4f4340", "slate": "6d8190 4c5d6e 364454 222b39",
    "moss": "8aa06a 5f7d52 425d46 263a33", "ash": "6b6675 4b4756 35323f 211f2a", "violet": "9a80ac 6c5684 4a3c62 2b2440",
    "fur": "9c8468 6f5a48 4c3e38 2d2427", "dark": "57606a 3d444f 2b303a 1b1e27",
    "light": "efc7a0 d79f78 a76f58 5e3a38", "tan": "d8a478 b57c56 865546 4a2f30", "orc": "a3b07a 7a8c5c 566a4c 303f36",
    "goblin": "c0b45c 93924a 676f42 3a4330", "dead": "c3d0c8 94a8a8 687c86 38444f", "sand": "e2b67c c08b56 8d6042 4f3430",
    "bone": "e6dec6 bdb299 877d70 473f42", "brown": "8f6444 684532 4a3129 2a1d1f", "pale": "e6dab8 c0ab83 8e7a60 4f4238",
    "red": "c9704a 9c4a35 6d332e 3c2023", "black": "5a5464 3f3b4a 2d2a36 1c1a23", "white": "e8e6de bdbfc2 878c98 4a4e5c",
    "slime": "a6d3a4 66a586 41776f 24474a", "wolf": "a7a8ac 74767f 50525e 2e2f3a", "bear": "b1835a 805a40 593f34 332524",
    "boar": "a87c58 77543f 523a33 2f2224", "rock": "a7a396 76747a 53525e 302f3a", "fire": "ffe08a f29a45 c8552f 6a2b28",
    "ghost": "a8f0ee 5fc4cc 3a8794 22505e", "wasp": "f0c860 cf9440 8c5a34 45302c", "wing": "d9e4e0 a9bfc0 7c939a 4a5c66"}.items()}

# блики не ярче, чем у построек: светлый тон подтянут к основному, белое приглушено
for k, (hi, mid, low, ln) in list(R.items()):
    hi = [h * 0.55 + m * 0.45 for h, m in zip(hi, mid)]
    cap = min(1.0, 178 / max(1, hi[0] * 0.3 + hi[1] * 0.59 + hi[2] * 0.11))
    R[k] = [tuple(int(v * cap) for v in hi), tuple(int(v * min(1, cap + 0.04)) for v in mid), low, ln]


class Doll:
    def __init__(self, w=48, h=48):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        self.edge = np.zeros((h, w, 3), np.uint8)

    def part(self, ramp, *shapes, lit=1, dark=2, line=True, tone=None):
        """Одна деталь: свет по левому верхнему краю, тень по правому нижнему, линия только поверх своих же."""
        im = Image.new("1", (self.w, self.h))
        q = ImageDraw.Draw(im)
        for kind, pts, *rest in shapes:
            if kind == "e":
                q.ellipse(pts, 1)
            elif kind == "r":
                q.rectangle(pts, 1)
            elif kind == "p":
                q.polygon(pts, 1)
            elif kind == "l":
                q.line(pts, 1, rest[0] if rest else 1)
            elif kind == "cut":
                q.rectangle(pts, 0)
        m = np.array(im)
        big = np.pad(m, 4)
        at = lambda dx, dy: big[4 + dy:4 + dy + self.h, 4 + dx:4 + dx + self.w]
        if line:
            ring = nd.binary_dilation(m) & ~m & (self.a[..., 3] > 0)
            self.a[ring] = R[ramp][3] + (255,)
        t = np.ones(m.shape, int)
        if tone is not None:
            t[:] = tone
        else:
            t[~at(dark, 0) | ~at(0, dark) | ~at(dark - 1, dark - 1)] = 2
            t[(~at(-lit, 0) & at(dark, 0)) | (~at(0, -lit) & at(0, dark))] = 0
        self.edge[m] = R[ramp][3]
        for k in range(3):
            self.a[m & (t == k)] = R[ramp][k] + (255,)
        return self

    def dots(self, color, *pts):
        c = R[color[0]][color[1]] if isinstance(color, tuple) else tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))
        for x, y in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                if not self.a[y, x, 3]:
                    self.edge[y, x] = R[color[0]][3] if isinstance(color, tuple) else INK
                self.a[y, x] = c + (255,)
        return self

    def done(self, glow=None):
        a = self.a
        solid = a[..., 3] > 0
        near = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True)
        ring = nd.binary_dilation(solid) & ~solid
        side = self.edge[near[0], near[1]].astype(float)
        low = near[0] < np.arange(self.h)[:, None]                                              # снизу контур гуще
        k = np.where(low, 0.45, 0.12)[..., None]
        a[ring] = np.dstack([side * (1 - k) + np.array(INK) * k, np.full(solid.shape, 255)]).astype(np.uint8)[ring]
        if glow:
            for x, y, name in glow:
                self.dots((name, 0), (x, y))
        return Image.fromarray(a)

"""Лепка врага одним телом: части сплавлены в общий объём, свет и тень общие, контур только снаружи.
Считается сразу в точках листа, без уменьшения. x - вперёд влево, y - вверх, z - к зрителю.
Цвет кожи меняется по месту на части, поэтому пятна едут вместе с ней и не мерцают."""
import math

import numpy as np
from scipy import ndimage as nd

hexes = lambda s: [tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for v in s.split()]
KEY = np.array([-0.52, 0.72, 0.46]) / np.linalg.norm([-0.52, 0.72, 0.46])


def noise(q, seed=0.0):
    """Гладкие пятна по месту."""
    x, y, z = q[..., 0] + seed, q[..., 1] + seed * 1.7, q[..., 2] - seed
    return (np.sin(x * 0.51 + 1.3 * np.sin(z * 0.37)) + np.sin(z * 0.47 + 1.1 * np.sin(y * 0.43)) + np.sin(y * 0.55 + 1.2 * np.sin(x * 0.33))) / 3


class Body:
    """yaw - поворот морды к зрителю, pitch - взгляд сверху, как у домов."""

    def __init__(self, w, h, ground, cx, yaw=26, pitch=18):
        self.w, self.h, self.g, self.cx = w, h, ground, cx
        a, b = math.radians(yaw), math.radians(pitch)
        self.right = np.array([math.cos(a), 0, math.sin(a)])
        fwd = np.array([-math.sin(a), 0, math.cos(a)])               # к зрителю
        self.look = fwd * math.cos(b) + np.array([0, math.sin(b), 0])
        self.up = np.array([0, math.cos(b), 0]) - fwd * math.sin(b)
        self.parts, self.cuts = [], []
        self.squash, self.shift, self.lift, self.base, self.scale = 1.0, 0.0, 0.0, 0.0, 1.0

    def ell(self, c, r, mat, k=3.0, turn=0.0):
        self.parts.append(("e", np.array(c, float), np.array(r, float), mat, k, math.radians(turn)))

    def limb(self, pts, rs, mat, k=2.5):
        for i in range(len(pts) - 1):
            self.parts.append(("c", np.array(pts[i], float), np.array(pts[i + 1], float), mat, k, (rs[i], rs[i + 1])))

    def slab(self, c, half, mat, k=1.0, yaw=0.0, lean=0.0):
        """Доска или ящик: half - половины сторон, yaw - поворот вокруг оси вверх, lean - наклон вперёд."""
        a, t = math.radians(yaw), math.radians(lean)
        turn = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
        tip = np.array([[math.cos(t), math.sin(t), 0], [-math.sin(t), math.cos(t), 0], [0, 0, 1]])
        self.parts.append(("b", np.array(c, float), np.array(half, float), mat, k, tip @ turn))

    def shard(self, a, b, wide, mat, k=0.3, fat=0.6, at=0.35, roll=20.0):
        """Гранёный осколок от a до b: четыре плоских бока, шире всего на доле at, острый с обоих концов."""
        a, b = np.array(a, float), np.array(b, float)
        ax = (b - a) / max(np.linalg.norm(b - a), 1e-6)
        s = np.cross(ax, [0.31, 0.12, 0.94])
        s /= max(np.linalg.norm(s), 1e-6)
        t, r = np.cross(ax, s), math.radians(roll)
        self.parts.append(("s", a, b, mat, k, (ax, s * math.cos(r) + t * math.sin(r), t * math.cos(r) - s * math.sin(r), wide, wide * fat, at)))

    def carve(self, c, r, mat, turn=0.0):
        self.cuts.append(("e", np.array(c, float), np.array(r, float), mat, 0, math.radians(turn)))

    def one(self, part, p):
        kind, a, b, _, _, e = part
        if kind == "e":
            q = p - a
            if e:
                c, s = math.cos(e), math.sin(e)
                q = np.stack([q[..., 0] * c + q[..., 1] * s, -q[..., 0] * s + q[..., 1] * c, q[..., 2]], -1)
            k0 = np.linalg.norm(q / b, axis=-1)
            k1 = np.linalg.norm(q / (b * b), axis=-1)
            return np.where(k1 > 1e-6, k0 * (k0 - 1) / np.maximum(k1, 1e-6), -b.min())
        if kind == "b":
            q = np.abs((p - a) @ e.T) - b + 0.6
            return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - 0.6
        if kind == "s":
            ax, s, u, w1, w2, f = e
            q, long = p - a, np.linalg.norm(b - a)
            t = (q @ ax) / long
            room = np.where(t < f, t / f, (1 - t) / (1 - f))
            slope = min(f, 1 - f) * long
            return (np.abs(q @ s) / w1 + np.abs(q @ u) / w2 - room) / math.sqrt(1 / w1 ** 2 + 1 / w2 ** 2 + 1 / slope ** 2)
        ab = b - a
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-6), 0, 1)
        return np.linalg.norm(p - a - t[..., None] * ab, axis=-1) - (e[0] + (e[1] - e[0]) * t)

    def dist(self, p, who=False):
        d, best, idx = None, None, None
        for n, part in enumerate(self.parts):
            v = self.one(part, p)
            if d is None:
                d, best, idx = v, v.copy(), np.zeros(v.shape, int)
                continue
            k = part[4]
            h = np.maximum(k - np.abs(d - v), 0) / k
            idx = np.where(v < best, n, idx)
            best = np.minimum(best, v)
            d = np.minimum(d, v) - h * h * k * 0.25
        for n, part in enumerate(self.cuts):
            v = -self.one(part, p)
            idx = np.where(v > d, len(self.parts) + n, idx)
            d = np.maximum(d, v)
        return (d, idx) if who else d

    def world(self, sx, sy):
        """Точка экрана - в плоскость фигуры с учётом приседания и прыжка."""
        u, v = (sx - self.cx - self.shift), (self.g - self.base - self.lift - sy) / self.squash
        return (self.right * u[..., None] + self.up * v[..., None]) / self.scale

    def spot(self, c):
        """Где на экране точка фигуры и насколько она близко."""
        c = np.array(c, float)
        c = c * self.scale
        return (c @ self.right + self.cx + self.shift, self.g - self.base - self.lift - (c @ self.up) * self.squash, c @ self.look)

    def shade(self, mats, tint=None, dim=None, cuts=(0.93, 0.74, 0.52, 0.3), relief=None, deep=0.0):
        """mats: имя -> шесть цветов от света к тени. tint(имя, место на части, нормаль) меняет имя.
        relief(имя, место на части, нормаль, место) - складки и щели: насколько светлее или темнее.
        deep - насколько гуще тень от частей друг на друга и ярче кромка, что выступает вперёд."""
        sy, sx = np.mgrid[0:self.h, 0:self.w].astype(float)
        o = self.world(sx, sy)
        t = np.full(sx.shape, 90.0)
        live = np.ones(sx.shape, bool)
        hit = np.zeros(sx.shape, bool)
        for _ in range(64):
            p = o[live] + self.look * t[live][:, None]
            d = self.dist(p)
            where = np.argwhere(live)
            done = d < 0.12
            hit[tuple(where[done].T)] = True
            t[live] -= np.maximum(d * 0.85, 0.05)
            live[tuple(where[done].T)] = False
            live &= t > -90
            if not live.any():
                break
        p = o[hit] + self.look * t[hit][:, None]
        d, idx = self.dist(p, True)
        e = 0.7
        n = np.stack([self.dist(p + v) - self.dist(p - v) for v in np.eye(3) * e], -1)
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
        ao = np.ones(len(p))
        for far, w in ((2.0, 0.5), (5.0, 0.38), (9.0, 0.2)):
            ao -= w * np.clip(1 - self.dist(p + n * far) / far, 0, 1)
        sun = np.ones(len(p))
        for far in (3.0, 6.0, 10.0, 15.0):
            sun = np.minimum(sun, np.clip(self.dist(p + n * 0.8 + KEY * far) / (far * 0.25) + 0.25, 0, 1))
        low = np.clip(p[:, 1] / 26.0, 0, 1) * 0.16 - 0.1                    # низ у земли темнее
        lum = np.clip(n @ KEY, -0.4, 1) * (0.35 + 0.65 * sun) * (0.72 + 0.16 * deep) + 0.34 * ao + low - deep * 0.3 * (1 - np.clip(ao, 0, 1)) - deep * 0.05
        every = self.parts + self.cuts
        name = np.array([v[3] for v in every], object)[idx]
        home = np.array([v[1] for v in every])[idx]
        if tint:
            name = tint(name, p - home, n, p)
        if relief:
            lum = lum + relief(name, p - home, n, p)
        for m, v in (dim or {}).items():
            lum = np.where(name == m, lum - v, lum)
        tone = np.full(sx.shape, -1)
        tone[hit] = 4 - sum((lum > c).astype(int) for c in cuts)
        names = np.full(sx.shape, "", object)
        names[hit] = name
        depth = np.full(sx.shape, -999.0)
        depth[hit] = t[hit]
        tone = self.clean(tone)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):                  # складка там, где одна часть заходит за другую
            near = np.roll(np.roll(depth, dx, 1), dy, 0)
            tone[hit & (near - depth > 3.2) & (near > -900)] = 4
        if deep:                                                           # кромка ближней части ловит свет там, где за ней провал
            for dx, dy in ((1, 0), (0, 1)):
                back = np.roll(np.roll(depth, dx, 1), dy, 0)
                edge = hit & (depth - back > 3.2) & (back > -900) & (tone > 0) & (tone < 4)
                tone[edge] -= 1
        a = np.zeros((self.h, self.w, 4), np.uint8)
        for m in mats:
            for k in range(5):
                a[(names == m) & (tone == k)] = (*mats[m][k], 255)
        ring = nd.binary_dilation(hit) & ~hit
        near = nd.distance_transform_edt(~hit, return_distances=False, return_indices=True)
        for y, x in np.argwhere(ring):
            a[y, x] = (*mats[names[near[0][y, x], near[1][y, x]]][5], 255)
        self.names, self.depth = names, depth
        return a

    @staticmethod
    def clean(t):
        """Одинокие точки тона сливаются с соседями."""
        for _ in range(2):
            pad = np.pad(t, 1, constant_values=-1)
            ns = np.stack([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
            alone = (t >= 0) & ((ns == t).sum(0) == 0)
            t = np.where(alone & (ns >= 0).any(0), np.sort(np.where(ns < 0, t, ns), 0)[1], t)
        return t

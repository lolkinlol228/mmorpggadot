"""Рельеф локаций: уступы, впадины, подъёмы, рваные пятна земли, каменистый берег.

Запуск: python art/terrain/terrain.py [локация ...]
Берёт ровную землю из art/terrain/base/<id>.png, смыкает края соседних земель (atlas.py), пишет assets/custom/world/regions/<id>.png
и assets/custom/world/terrain.json (клетки уступов и подъёмов — их читает scripts/terrain.gd).
Формы мест — в layouts.py. Запускать можно сколько угодно раз: исходник не меняется."""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
import atlas
import bog
import finish
import layouts
import sand
import foundry as foundry_art
import sky as sky_art
import stairs
import sunken as sunken_art

WORLD = ROOT / "assets" / "custom" / "world"
CELL = 8
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def hx(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def shift(m, dy, dx=0):
    out = np.zeros_like(m)
    h, w = m.shape
    out[max(0, dy):min(h, h + dy), max(0, dx):min(w, w + dx)] = m[max(0, -dy):min(h, h - dy), max(0, -dx):min(w, w - dx)]
    return out


def erode(m, n):
    """Сужает маску на n; у края картинки не сужает: там уступ уходит за карту."""
    for _ in range(n):
        p = np.pad(m, 1, mode="edge")
        m = p[1:-1, 1:-1] & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return m


def grow(m, n):
    return ~erode(~m, n)


class Land:
    def __init__(self, img, spec):
        self.img = img.astype(float)
        self.h, self.w = self.img.shape[:2]
        self.Y, self.X = np.mgrid[0:self.h, 0:self.w].astype(float)
        self.rng = np.random.default_rng(spec.get("seed", 7))
        self.dith = np.tile(BAYER, (self.h // 4 + 1, self.w // 4 + 1))[:self.h, :self.w]
        self.spec = spec
        self.rock = [hx(c) for c in spec["rock"]]          # от щели к свету: 5 тонов
        self.dirt = [hx(c) for c in spec["dirt"]]          # тень, основа, свет
        self.solid = np.zeros((self.h, self.w), bool)
        self.ramps = np.zeros((self.h, self.w), bool)
        b = self.img
        self.water = (b[..., 2] > b[..., 0] + 34) & (b[..., 2] > b[..., 1] + 14)
        self.water = grow(erode(erode(grow(self.water, 2), 2), 5), 5) if spec.get("water", True) else np.zeros_like(self.solid)
        self.pebbles = np.zeros_like(self.solid)   # камни у воды
        self.paved = np.zeros_like(self.solid)     # лестницы и площадки: сюда не лезут пятна и травинки
        self.level = np.zeros((self.h, self.w), int)
        self.bare = np.zeros_like(self.solid)
        self.props = []
        self.far = {}
        self.ox = 0                   # сдвиг части, чьи формы сейчас ставим

    # ---------- поля ----------
    def noise(self, cell):
        g = self.rng.random((self.h // cell + 3, self.w // cell + 3))
        y, x = np.arange(self.h) / cell, np.arange(self.w) / cell
        yi, xi = y.astype(int), x.astype(int)
        fy, fx = (y - yi)[:, None], (x - xi)[None, :]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        return (g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx) * (1 - fy) + (g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx) * fy

    def shape(self, parts, rough=11.0):
        """Объединение эллипсов (cx, cy, rx, ry) и полос ("y<", y): край неровный, как у настоящего уступа."""
        f = np.full((self.h, self.w), -1e9)
        for p in parts:
            if p[0] == "y<":
                d = p[1] - self.Y
            else:
                cx, cy, rx, ry = p[0] + self.ox, *p[1:]
                d = (1 - np.hypot((self.X - cx) / rx, (self.Y - cy) / ry)) * min(rx, ry)
            f = np.maximum(f, d)
        f += (self.noise(46) - 0.5) * rough * 3.2 + (self.noise(17) - 0.5) * rough
        m = f > 0
        return self.whole(m)

    @staticmethod
    def whole(m):
        """Без крошечных островков, ямок и узких выступов."""
        m = m & grow(erode(m, 14), 20)
        return m | ~grow(erode(~m, 14), 20)

    def line(self, pts):
        d = np.full((self.h, self.w), 1e9)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            x0, x1 = x0 + self.ox, x1 + self.ox
            dx, dy = x1 - x0, y1 - y0
            t = (((self.X - x0) * dx + (self.Y - y0) * dy) / max(1.0, dx * dx + dy * dy)).clip(0, 1)
            d = np.minimum(d, np.hypot(self.X - x0 - t * dx, self.Y - y0 - t * dy))
        return d

    def road(self, pts):
        """Расстояние до дороги: дороги заданы сразу в координатах всей локации."""
        key = str(pts)
        if key not in self.far:
            was, self.ox = self.ox, 0
            self.far[key] = self.line(pts).astype(np.float32)
            self.ox = was
        return self.far[key]

    def stones(self, u, v, cw, ch, seed):
        """Камни кладки: номер камня, расстояние до щели и место внутри камня (-1..1)."""
        rng = np.random.default_rng(seed)
        gw, gh = int(u.max() // cw) + 4, int(v.max() // ch) + 4
        jx, jy = rng.random((gh, gw)) * 0.72 + 0.14, rng.random((gh, gw)) * 0.72 + 0.14
        cx, cy = (u // cw).astype(int) + 1, (v // ch).astype(int) + 1
        d1, d2 = np.full(u.shape, 1e9), np.full(u.shape, 1e9)
        sx, sy, sid = np.zeros(u.shape), np.zeros(u.shape), np.zeros(u.shape, int)
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                gx, gy = (cx + ox).clip(0, gw - 1), (cy + oy).clip(0, gh - 1)
                px, py = (gx - 1 + jx[gy, gx]) * cw, (gy - 1 + jy[gy, gx]) * ch
                d = np.hypot(u - px, (v - py) * cw / ch)
                near = d < d1
                d2 = np.where(near, d1, np.minimum(d2, d))
                sx, sy = np.where(near, (u - px) / cw * 2, sx), np.where(near, (v - py) / ch * 2, sy)
                sid = np.where(near, gy * 977 + gx, sid)
                d1 = np.where(near, d, d1)
        return sid, d2 - d1, sx, sy

    def masonry(self, mask, v, cw, ch, bias, seed):
        ys, xs = np.nonzero(mask)
        if len(ys) == 0:
            return
        u, vv = xs.astype(float), v[ys, xs].astype(float)
        sid, gap, sx, sy = self.stones(u, vv, cw, ch, seed)
        tone = 2 + ((sid * 7919) % 5 == 0) - ((sid * 7919) % 5 == 1) * 1
        light = -sx * 0.6 - sy
        tone = tone + (light > 0.42).astype(int) - (light < -0.5).astype(int)
        tone = np.where(gap < 1.5, 0, tone + (bias[ys, xs] if isinstance(bias, np.ndarray) else bias))
        self.img[ys, xs] = np.array(self.rock)[tone.clip(0, 4)]

    # ---------- уступ ----------
    def raise_(self, parts, H, ramps=(), rough=11.0, seed=1):
        self.cut(self.shape(parts, rough), H, ramps, seed)

    def sink(self, parts, H, ramps=(), rough=11.0, seed=1):
        self.cut(~self.shape(parts, rough), H, ramps, seed, low=True)

    def cut(self, high, H, ramps, seed, low=False):
        lines = [(q, 0) for q in self.spec.get("roads", [])] + [(q, self.ox) for q in ramps]
        high = high.copy()
        stairs.crossings(self, high, lines)                    # сначала отвести кромку от касаний дороги
        steps = stairs.crossings(self, high, lines)
        for x, y, way in steps:
            stairs.straighten(high, x, y, way)
        high = self.whole(high)
        face = np.zeros_like(high)
        depth = np.zeros((self.h, self.w))
        m = high.copy()
        for i in range(1, H + 1):
            s = shift(high, i)
            new = s & ~m
            face |= new
            depth[new] = i
            m |= s
        under = ~high & ~face
        self.level += high
        if low:
            self.tone(~high, 0.86, -2)
        else:
            self.tone(high, 1.05, 3)
        # тень у подножия и справа от уступа: свет всегда слева сверху
        for n, k in ((4, 0.62), (9, 0.80)):
            self.img[shift(face, n) & under] *= k if n == 4 else 1.0
            self.img[shift(high | face, 2, n) & under & (self.dith < 0.75)] *= 0.82
        rim = high & ~erode(high, 6)
        south = grow(face, 1) & high
        cap = np.zeros_like(high)
        for i in range(1, 8):
            cap |= shift(face, -i) & high
        rim |= cap
        wall = (face | rim) & ~self.water
        dark = ((depth > H * 0.72).astype(int) * -1) + (depth < 4) * -1
        self.masonry(face & wall, depth + 40, 15, 12, dark, seed)
        self.masonry(rim & wall, self.Y, 12, 10, np.ones((self.h, self.w), int), seed + 50)
        edge = wall & ~erode(wall, 1)
        self.img[edge] = self.rock[0] * 0.82
        self.img[south & wall] = self.rock[4]
        self.overhang(rim & wall, high & ~rim)
        self.solid |= wall
        for k, (x, y, way) in enumerate(steps):
            stairs.Flight(self, x, y, way, H, seed * 10 + k).build()

    def slab(self, parts, seed, cw=30, ch=22):
        """Голый каменный верх скалы крупными плитами."""
        m = self.shape(parts, 6.0)
        self.masonry(m & ~self.solid & ~self.ramps & ~self.paved, self.Y, cw, ch, np.full((self.h, self.w), -1), seed)
        self.solid |= m
        return m

    def tone(self, mask, k, add):
        self.img[mask] = (self.img[mask] * k + add).clip(0, 255)

    def overhang(self, rim, top):
        """Трава наползает на камни кромки языками."""
        inner = grow(top, 3) & rim & (self.noise(9) > 0.52)
        src = np.roll(self.img, (-9, 7), (0, 1))
        ok = np.roll(top, (-9, 7), (0, 1))
        self.img[inner & ok] = src[inner & ok]

    def lane(self, lane):
        """Лаз в лесной стене: узкая тропка и полянка в конце."""
        d = self.line(lane["path"]) + (self.noise(12) - 0.5) * 9
        x, y, rx, ry = lane["glade"]
        glade = np.hypot((self.X - x) / rx, (self.Y - y) / ry) + (self.noise(20) - 0.5) * 0.35 < 1
        self.tone(glade & (self.img.mean(2) < 150), 1.13, 6)
        path = d < 7
        self.img[path] = np.where((self.noise(9) > 0.5)[..., None], self.dirt[1], self.dirt[0] * 1.2)[path]

    # ---------- покров ----------
    def patches(self, amount, pal, cell=70):
        """Рваные пятна голой земли: спокойный цвет и короткая тёмная кромка."""
        f = self.noise(cell) * 0.62 + self.noise(23) * 0.25 + self.noise(8) * 0.13
        free = ~grow(self.solid | self.water | self.ramps | self.paved, 9)
        for r in self.spec.get("roads", []):
            free &= self.road(r) > 26
        for x, y, w, h in self.spec.get("keep", []):
            free[y:y + h, x:x + w] = False
        t = np.quantile(f[free], 1 - amount)
        m = free & (f > t)
        m = grow(erode(m, 3), 3)
        n = self.noise(12)
        deep = np.quantile(f[free], 1 - amount * 0.4)
        self.img[m] = np.where((f > deep)[..., None], pal[0], pal[1])[m]
        self.img[m & (n > 0.8)] = pal[2]
        self.bare = m

    def tufts(self, count, pal, where=None):
        """Травинки кучками, гуще у кромок земли и уступов."""
        near = grow(self.solid, 14) | (grow(self.bare, 5) & ~self.bare)
        ok = ~(self.solid | self.water | self.ramps | self.paved)
        for r in self.spec.get("roads", []):
            ok &= self.road(r) > 17
        for x, y, w, h in self.spec.get("keep", []):
            ok[y:y + h, x:x + w] = False
        for x, y, w, h in self.spec.get("bridges", []):
            ok[y - 4:y + h + 4, x:x + w] = False
        ok &= ~self.bare
        clump = self.noise(38)
        for _ in range(count):
            x, y = int(self.rng.integers(4, self.w - 8)), int(self.rng.integers(5, self.h - 4))
            if not ok[y, x] or not (near[y, x] or clump[y, x] > 0.66):
                continue
            for k in range(int(self.rng.integers(3, 6))):
                tall = int(self.rng.integers(2, 5))
                xx = x + k * 2 - 3 + int(self.rng.integers(0, 2))
                if 0 <= xx < self.w:
                    self.img[max(0, y - tall):y, xx] = pal[1]
                    self.img[max(0, y - tall), xx] = pal[2]
                    self.img[y, xx] = pal[0]

    def rubble(self, count):
        """Камешки у подножия уступов."""
        foot = grow(shift(self.solid, 10), 6) & ~self.solid & ~self.ramps & ~self.paved & ~self.water
        ys, xs = np.nonzero(foot)
        for i in self.rng.integers(0, max(1, len(ys)), count if len(ys) else 0):
            x, y, s = xs[i], ys[i], int(self.rng.integers(2, 5))
            if x + s + 1 < self.w and y + s < self.h and y > 1:
                self.img[y:y + s - 1, x:x + s + 1] = self.rock[2]
                self.img[y, x:x + s] = self.rock[4]
                self.img[y + s - 1, x:x + s + 1] = self.rock[0]

    def shore(self):
        """Берег: цепочка камней по кромке воды и тень под ней."""
        if not self.water.any():
            return
        ring = grow(self.water, 5) & ~grow(self.water, 0) & ~self.solid
        for r in self.spec.get("roads", []):
            ring &= self.road(r) > 34
        seen = ring & (self.noise(30) > 0.66)             # камни лежат кучками, а не каймой
        if not self.spec.get("shore_stones", True):
            seen.fill(False)
        self.pebbles = seen
        self.masonry(seen, self.Y, 10, 8, np.zeros((self.h, self.w), int), 91)
        self.img[seen & ~erode(seen | self.water, 1)] = self.rock[0] * 0.9
        for i in (1, 2):
            s = shift(seen, i) & self.water
            self.img[s] *= 0.72

    def grove(self, cx, cy, rad, count, kinds, gap=20):
        """Кучка деревьев и кустов: не на дороге, не на уступе, не на подъёме."""
        cx += self.ox
        ok = ~(grow(self.solid, 9) | grow(self.water, 12) | grow(self.ramps | self.paved, 14))
        for r in self.spec.get("roads", []):
            ok &= self.road(r) > 30
        for x, y, w, h in self.spec.get("keep", []):
            ok[y:y + h, x:x + w] = False
        for _ in range(count * 14):
            if count <= 0:
                return
            a, d = self.rng.random() * 6.283, rad * self.rng.random() ** 0.6
            x, y = int(cx + np.cos(a) * d), int(cy + np.sin(a) * d * 0.7)
            if not (30 < x < self.w - 30 and 40 < y < self.h - 20) or not ok[y, x]:
                continue
            if any(abs(x - q[1]) < gap and abs(y - q[2]) < gap * 0.7 for q in self.props):
                continue
            self.props.append([str(self.rng.choice(kinds)), x, y])
            count -= 1

    def belt(self, sides, depth=86, kinds=("pine", "pine", "pine_big", "pine_small")):
        """Стена леса у внешнего края новой части: [сторона, от, до]."""
        step = 15
        for y in range(16, self.h, step - 2):
            for x in range(max(6, self.ox), self.w, step):
                px, py = x + int(self.rng.integers(-5, 6)), y + int(self.rng.integers(-4, 5))
                for side, lo, hi in sides:
                    d = {"left": px, "right": self.w - px, "top": py, "bottom": self.h - py}[side]
                    along = py if side in ("left", "right") else px - self.ox
                    if d < depth + int(self.rng.integers(-16, 14)) and lo <= along < hi and 4 < px < self.w - 4 and py < self.h - 2:
                        if not any(self.near_lane(g, px, py) for g in self.spec.get("glades", [])):
                            self.props.append([str(self.rng.choice(kinds)), px, py])
                        break

    @staticmethod
    def near_lane(lane, x, y):
        gx, gy, rx, ry = lane["glade"]
        if np.hypot((x - gx) / (rx + 6), (y - gy) / (ry + 8)) < 1:
            return True
        for (x0, y0), (x1, y1) in zip(lane["path"], lane["path"][1:]):
            dx, dy = x1 - x0, y1 - y0
            t = min(1, max(0, ((x - x0) * dx + (y - y0) * dy) / max(1, dx * dx + dy * dy)))
            if np.hypot(x - x0 - t * dx, y - y0 - t * dy) < 17:
                return True
        return False

    # ---------- выход ----------
    def cells(self, mask, share):
        gh, gw = self.h // CELL, self.w // CELL
        part = mask[:gh * CELL, :gw * CELL].reshape(gh, CELL, gw, CELL).mean((1, 3))
        return part > share

    def runs(self, grid):
        """Клетки → горизонтальные полосы [x, y, w, h] в пикселях локации, одинаковые соседние строки слиты."""
        done, out = {}, []
        for y in range(grid.shape[0]):
            x, now = 0, {}
            while x < grid.shape[1]:
                if not grid[y, x]:
                    x += 1
                    continue
                a = x
                while x < grid.shape[1] and grid[y, x]:
                    x += 1
                key = (a, x - a)
                if key in done:
                    done[key][3] += CELL
                    now[key] = done[key]
                else:
                    now[key] = [a * CELL, y * CELL, (x - a) * CELL, CELL]
                    out.append(now[key])
            done = now
        return out

    def result(self):
        ramp = self.cells(self.ramps, 0.4)
        wall = self.cells(self.solid, 0.34) & ~ramp
        gh, gw = self.h // CELL, self.w // CELL
        mid = self.level[CELL // 2::CELL, CELL // 2::CELL][:gh, :gw]
        low = int(self.level.min())
        out = {"walls": self.runs(wall), "ramps": self.runs(ramp), "level": ["".join(str(v - low) for v in row) for row in mid], "props": self.props}
        for key in ("thickets", "boulders", "glades", "new_roads", "open"):
            out[key] = self.spec.get(key, [])
        fresh = self.water.copy()
        fresh[:, :self.spec.get("old_width", self.w)] = False
        if "redrawn" in self.spec:                               # старая вода здесь нарисована заново: преграды тоже новые
            x0, y0, x1, y1 = self.spec["redrawn"]
            fresh[y0:y1, x0:x1] = self.water[y0:y1, x0:x1]
        out["water"] = self.runs(self.cells(fresh, 0.5))
        if "mires" in self.spec:                                 # трясина: вязко; топь: тонут (scripts/swamp.gd)
            mud = bog.mask(self.spec, finish.whole(self.water), self.solid | self.ramps | self.paved | self.pebbles)
            out["mire"], out["deep"] = self.runs(self.cells(mud > 0, 0.5)), self.runs(self.cells(mud == 2, 0.5))
        return out


def build(rid, img):
    spec = layouts.LANDS[rid]
    land = Land(img, spec)
    for x, y, w, h in spec.get("bridges", []):
        land.water[y:y + h, x:x + w] = False
    for lane in spec.get("glades", []):
        land.lane(lane)
    spec["make"](land)
    return land


def make(job):
    """Одна локация целиком: рельеф и последний проход."""
    rid, img = job
    protect = np.zeros(img.shape[:2], bool)
    water, solid = protect.copy(), protect.copy()
    data = None
    if rid in layouts.LANDS:
        land = build(rid, atlas.lay_roads(rid, img, layouts.LANDS[rid]))
        data, img, water = land.result(), land.img.clip(0, 255).astype("uint8"), land.water
        solid = land.solid
        protect = land.solid | land.ramps | land.paved | land.pebbles
        for x, y, w, h in layouts.LANDS[rid].get("bridges", []) + layouts.LANDS[rid].get("decks", []):
            protect[y:y + h, x:x + w] = True
        for x, y, rx, ry in layouts.LANDS[rid].get("plazas", []):
            protect |= np.hypot((land.X - x) / rx, (land.Y - y) / ry) < 1
        if layouts.LANDS[rid].get("stone"):                      # земля рисуется целиком своим файлом
            art = {"sunken": sunken_art, "sky": sky_art, "foundry": foundry_art}[rid]
            z = art.height(land) if hasattr(art, "height") else None
            if z is not None:
                Image.fromarray((z * 80).clip(0, 255).astype(np.uint8)).save(WORLD / (rid + "_height.png"), optimize=True)
            img = art.paint(img, land.solid, land.ramps, z, land.spec)
    return rid, data, img, water, protect, solid


def pier_posts(img, water, bridges):
    """Brown timber at the edge of the deck, with a short water-only contact shadow."""
    for x, y, w, h in bridges:
        # Determine the submerged end from the pixels outside the two deck edges.
        def wet(row):
            return sum(water[row, xx] for xx in (x - 1, x + w))
        end = y + h - 1 if wet(y + h - 1) >= wet(y) else y
        for edge, outside in ((x, x - 1), (x + w - 1, x + w)):
            for offset in (3, 19):
                top = end - offset if end > y else end + offset
                if not water[top:top + 8, outside].all():
                    continue
                cols = min(edge, outside)
                shadow_x = outside - 2 if outside < edge else outside - 1
                shadow = img[top + 7:top + 10, shadow_x:shadow_x + 6]
                mask = water[top + 7:top + 10, shadow_x:shadow_x + 6].copy()
                mask[0, [0, -1]] = False
                mask[-1, [0, 1, -2, -1]] = False
                shadow[mask] = (shadow[mask].astype(float) * 0.77).astype(np.uint8)
                # Join the post to the side board; leave the walking surface untouched.
                img[top:top + 7, cols:cols + 2] = (82, 59, 42)
                img[top + 2:top + 6, cols] = (125, 91, 58)
                img[top + 6, cols:cols + 2] = (52, 49, 42)


def render(rid, img, water, protect, solid):
    spec = layouts.LANDS.get(rid, {})
    if spec.get("stone"):
        return img
    result = finish.finish(rid, img, water, protect, solid)
    if "mires" in spec:
        result = bog.paint(result, spec, finish.whole(water), protect)
    if "sheets" in spec:                                         # песок и сплавленное стекло
        yard = np.zeros_like(solid)
        for e in finish.PLAZAS.get(rid, []):
            yard |= finish.ellipse(yard.shape, e, 4)
        yard &= ~solid
        result, sheet = sand.paint(result, spec, protect | yard, solid)
        Image.fromarray((sheet * 255).astype(np.uint8)).save(WORLD / (rid + "_glass.png"), optimize=True)
        result[yard] = (result[yard] * np.array([1.30, 1.10, 0.84])).clip(0, 255).astype(np.uint8)
    if "gild" in spec:                                           # выгоревшая степь: золотится только трава
        c = result.astype(np.float32)
        grass = ((c[..., 1] - np.maximum(c[..., 0] * 0.94, c[..., 2] * 1.12)) / 10).clip(0, 1)[..., None] * ~finish.whole(water)[..., None]
        result = (c * (1 + (np.array(spec["gild"], np.float32) - 1) * grass)).clip(0, 255).astype(np.uint8)
    if spec.get("pier_posts"):
        pier_posts(result, water, spec["bridges"])
    return result


def polish(job):
    rid, img, water, protect, solid = job
    Image.fromarray(render(rid, img, water, protect, solid)).save(WORLD / "regions" / (rid + ".png"), optimize=True)
    return rid


if __name__ == "__main__":
    only = sys.argv[1:]
    path = WORLD / "terrain.json"
    data = json.loads(path.read_text()) if only and path.exists() else {}
    ground = atlas.joined(layouts.PARTS, only)
    with ProcessPoolExecutor(4) as pool:
        made = list(pool.map(make, [(rid, img) for rid, img in ground.items() if not only or rid in only]))
        for rid, spec, *_ in made:
            if spec is not None:
                data[rid] = spec
                print(rid, len(spec["walls"]), "полос")
        sheet = atlas.water_mask({rid: water for rid, spec, _, water, *_ in made if spec is not None}, only)
        jobs = []
        for rid, spec, img, water, protect, solid in made:
            x, y = atlas.corner(rid)
            h, w = img.shape[:2]
            jobs.append((rid, img, sheet[y:y + h, x:x + w] > 0, protect, solid))
        print(*pool.map(polish, jobs))
    Image.fromarray(finish.mask(sheet > 0)).save(WORLD / "water_mask.png", optimize=True)
    path.write_text(json.dumps(data, separators=(",", ":")))

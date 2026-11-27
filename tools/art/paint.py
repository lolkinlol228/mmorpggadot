"""Кисть для земли одной локации (локальные координаты холста).

Спокойные тональные зоны с упорядоченным дизерингом на границах, дороги с мягкой кромкой,
вода с отмелью и пеной, мощёные камни со светом, скальные откосы, ручные декали (трава, цветы,
камешки, камыш). Холст помнит, где вода (`water`) и где ничего не должно расти (`busy`)."""
import random
import numpy as np
from PIL import Image

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) / 16.0
TUFT = ["a.a.a", ".bab.", "..b.."]
TUFT2 = ["a...a", ".a.a.", ".bab."]
FLOWER = [".c.", "cdc", ".c."]
PEBBLE = [".ab", "abb", "bbc"]
REED = ["a.a", "a.a", "aba", ".b."]
DIRT = [(82, 66, 50), (92, 74, 56), (100, 82, 62)]


class Canvas:
    def __init__(self, w, h, seed):
        self.w, self.h, self.seed = w, h, seed
        self.YY, self.XX = np.mgrid[0:h, 0:w].astype(np.float32)
        self.img = np.zeros((h, w, 3), dtype=np.uint8)
        self.dith = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
        self.rnd = random.Random(seed)
        self.water = np.zeros((h, w), bool)
        self.busy = np.zeros((h, w), bool)
        self.roads = []                     # полилинии дорог — для Sites.on_road и деревьев

    # ---------- поля значений ----------
    def noise(self, scale, seed):
        r = np.random.default_rng(self.seed * 100 + seed)
        gw, gh = self.w // scale + 2, self.h // scale + 2
        grid = r.random((gh, gw))
        ys, xs = np.arange(self.h) / scale, np.arange(self.w) / scale
        y0, x0 = ys.astype(int), xs.astype(int)
        fy, fx = (ys - y0)[:, None], (xs - x0)[None, :]
        fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
        a, b = grid[y0][:, x0], grid[y0][:, x0 + 1]
        c, d = grid[y0 + 1][:, x0], grid[y0 + 1][:, x0 + 1]
        return ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy).astype(np.float32)

    def tone(self, field, levels):
        v = np.clip(field, 0, 0.999) * levels + (self.dith - 0.5) * 0.45
        return np.clip(v.astype(int), 0, levels - 1)

    def fill(self, mask, palette, field):
        idx = self.tone(field, len(palette))
        for i, c in enumerate(palette):
            self.img[mask & (idx == i)] = c

    def dist_polyline(self, pts):
        d = np.full((self.h, self.w), 1e9, dtype=np.float32)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            L = max(1e-6, dx * dx + dy * dy)
            t = np.clip(((self.XX - x0) * dx + (self.YY - y0) * dy) / L, 0, 1)
            d = np.minimum(d, np.hypot(self.XX - (x0 + t * dx), self.YY - (y0 + t * dy)))
        return d

    def ellipse(self, cx, cy, rx, ry, wobble=0.0, seed=1):
        n = self.noise(48, seed) if wobble else 0.5
        return ((self.XX - cx) / rx) ** 2 + ((self.YY - cy) / ry) ** 2 + (n - 0.5) * wobble < 1.0

    def rect(self, x0, y0, x1, y1):
        return (self.XX >= x0) & (self.XX < x1) & (self.YY >= y0) & (self.YY < y1)

    # ---------- покрытия ----------
    def grass(self, palette, scale=140):
        f = self.noise(scale, 1) * 0.75 + self.noise(48, 2) * 0.25
        self.fill(np.ones((self.h, self.w), bool), palette, f)

    def patch(self, mask, palette, scale=60, seed=3):
        """Пятно другой почвы (лесная подстилка, мох) с дизерингом по краю."""
        self.fill(mask, palette, self.noise(scale, seed))

    def road(self, pts, width=26, palette=DIRT):
        self.roads.append(pts)
        dp = self.dist_polyline(pts)
        half = width / 2 + (self.noise(48, 9) - 0.5) * 3
        core = dp < half - 2
        self.fill(core, palette, self.noise(20, 10) * 0.7 + self.noise(140, 1) * 0.3)
        worn = (dp >= half - 2) & ((dp - half + 2) / 5.0 < (1.0 - self.dith))
        self.img[worn] = (76, 70, 50)
        self.img[worn & (self.dith > 0.6)] = (66, 72, 50)
        self.busy |= dp < half + 12                     # деревья не загораживают дорогу
        return dp

    def river(self, pts, width, bridge=None):
        """Река; bridge = (y0, y1) — поперечный мост на этих строках."""
        drv = self.dist_polyline(pts)
        nm = self.noise(48, 11)
        half = width / 2 + (nm - 0.5) * 8
        water = drv < half
        bank = (drv >= half) & (drv < half + 4)
        self.img[bank] = (110, 98, 72)
        self.img[(drv >= half + 3) & (drv < half + 4)] = (88, 80, 60)
        depth = 1 - drv / half
        self.fill(water, [(52, 92, 124), (40, 74, 108), (32, 60, 94), (26, 50, 82)], depth * 1.15)
        self.img[water & (drv > half - 2)] = (120, 160, 180)
        flow = water & (np.sin((self.YY + self.XX * 0.15) / 9.0 + nm * 6) > 0.97) & (depth > 0.25)
        self.img[flow] = (78, 118, 148)
        self.busy |= drv < half + 16
        if bridge:
            by0, by1 = bridge
            deck = (self.YY >= by0) & (self.YY < by1) & (drv < width / 2 + 22)
            self.planks(deck, by0, by1)
            water &= ~deck
        self.water |= water
        return drv

    def planks(self, deck, by0, by1):
        xi, yi = self.XX.astype(int), self.YY.astype(int)
        plank = (xi // 6) % 3
        self.img[deck] = (104, 74, 50)
        self.img[deck & (plank == 1)] = (116, 84, 56)
        self.img[deck & (plank == 2)] = (96, 68, 46)
        self.img[deck & ((xi % 6) == 0)] = (64, 44, 32)
        self.img[deck & ((xi % 6) == 1)] = (132, 98, 66)
        for yy, c in ((by0, (60, 42, 30)), (by0 + 1, (150, 112, 74)), (by0 + 2, (120, 88, 58)),
                      (by1 - 3, (120, 88, 58)), (by1 - 2, (96, 68, 46)), (by1 - 1, (54, 38, 28))):
            self.img[deck & (yi == yy)] = c
        self.busy |= deck

    def pond(self, mask):
        """Пруд по маске: отмель, глубина к центру, блики."""
        rim = dilate(mask, 3) & ~mask
        self.img[rim] = (104, 94, 70)
        self.img[dilate(mask, 1) & ~mask] = (84, 76, 58)
        inner = mask.copy()
        depth = np.zeros(mask.shape, np.float32)
        for k in range(1, 9):
            inner = erode(inner)
            depth += inner
        self.fill(mask, [(52, 92, 124), (40, 74, 108), (32, 60, 94), (26, 50, 82)], depth / 8.0)
        self.img[mask & ~erode(mask)] = (120, 160, 180)
        self.img[mask & (self.noise(3, 12) > 0.86) & erode(erode(mask))] = (78, 118, 148)
        self.water |= mask
        self.busy |= dilate(mask, 14)

    def field(self, x0, y0, x1, y1):
        f = self.rect(x0, y0, x1, y1)
        furrow = self.YY.astype(int) % 6
        self.img[f] = (86, 66, 46)
        self.img[f & (furrow < 2)] = (68, 52, 38)
        self.img[f & (furrow == 3)] = (104, 122, 62)
        self.img[f & (furrow == 4)] = (124, 142, 72)
        self.busy |= dilate(f, 6)
        return f

    def stones(self, mask, sw, sh, base, mortar):
        xi, yi = self.XX.astype(int), self.YY.astype(int)
        row = yi // sh
        lx = (xi + (row % 2) * (sw // 2)) % sw
        sx = (xi + (row % 2) * (sw // 2)) // sw
        ly = yi % sh
        var = (sx * 7 + row * 13) % 4
        for i, f in enumerate((0.86, 0.94, 1.0, 1.06)):
            self.img[mask & (var == i)] = tuple(int(c * f) for c in base)
        self.img[mask & ((lx == 1) | (ly == 1))] = tuple(min(255, int(c * 1.25)) for c in base)
        self.img[mask & ((lx == sw - 1) | (ly == sh - 1))] = tuple(int(c * 0.66) for c in base)
        self.img[mask & ((lx == 0) | (ly == 0))] = mortar
        self.busy |= mask

    def whole_stones(self, core, sw, sh):
        """Маска камней, чей центр внутри core: край идёт по швам, камни не режутся."""
        xi, yi = self.XX.astype(int), self.YY.astype(int)
        row = yi // sh
        off = (row % 2) * (sw // 2)
        cx = np.clip(((xi + off) // sw) * sw - off + sw // 2, 0, self.w - 1)
        cy = np.clip(row * sh + sh // 2, 0, self.h - 1)
        return core[cy, cx]

    def cliff(self, mask, seed=5):
        """Скала сверху: тёмная масса с бликом по северной кромке и откосом с тенью на юг."""
        n = self.noise(22, seed) * 0.6 + self.noise(8, seed + 1) * 0.4
        self.fill(mask, [(48, 45, 46), (58, 54, 54), (68, 63, 61), (78, 72, 68)], (n - 0.2) * 1.6)
        # глыбы: светлая грань сверху-слева, тёмная щель снизу
        blk = self.noise(9, seed + 2)
        edge = mask & (np.abs(blk - 0.5) < 0.025)
        self.img[edge] = (36, 33, 34)
        self.img[np.roll(edge, -1, 0) & mask & ~edge] = (92, 86, 80)
        top = mask & ~np.roll(mask, 2, 0)
        self.img[top] = (104, 98, 92)
        face = np.zeros_like(mask)
        for k in range(1, 8):
            face |= np.roll(mask, k, 0)
        face &= ~mask
        fn = self.noise(3, seed + 4)
        self.img[face] = (np.array([58, 54, 58], np.float32) + fn[face][:, None] * 26).astype(np.uint8)
        self.img[face & ((self.YY.astype(int) + (fn * 4).astype(int)) % 3 == 0)] = (40, 37, 42)
        for k in range(1, 5):
            sh = ~(mask | face) & np.roll(face, k, 0)
            self.img[sh] = (self.img[sh] * (0.7 + k * 0.06)).astype(np.uint8)
        self.busy |= mask | face

    def shade(self, mask, k):
        self.img[mask] = (self.img[mask] * k).astype(np.uint8)

    # ---------- мелочи ----------
    def put(self, x, y, pattern, colors):
        for dy, row in enumerate(pattern):
            for dx, ch in enumerate(row):
                if ch != "." and 0 <= x + dx < self.w and 0 <= y + dy < self.h:
                    self.img[y + dy, x + dx] = colors[ch]

    def decals(self, count, free, flowers=True, reeds=None, tuft=((82, 114, 70), (36, 52, 38))):
        rnd = random.Random(self.seed + 77)
        tcol = {"a": tuft[0], "b": tuft[1]}
        fcols = [((196, 120, 150), (240, 210, 120)), ((150, 170, 220), (250, 240, 200)), ((220, 200, 110), (180, 90, 60))]
        pcol = {"a": (140, 132, 124), "b": (104, 98, 96), "c": (70, 64, 66)}
        for _ in range(count):
            x, y = rnd.randrange(4, self.w - 6), rnd.randrange(4, self.h - 6)
            if not free[y, x]:
                continue
            r = rnd.random()
            if reeds is not None and reeds[y, x]:
                self.put(x, y, REED, {"a": (96, 120, 70), "b": (60, 80, 50)})
            elif r < 0.7:
                self.put(x, y, TUFT if r < 0.4 else TUFT2, tcol)
            elif r < 0.85 and flowers:
                fc = rnd.choice(fcols)
                self.put(x, y, FLOWER, {"c": fc[0], "d": fc[1]})
            else:
                self.put(x, y, PEBBLE, pcol)

    def edge_shade(self, width=70):
        """Края локации темнее — под кронами стены леса, взгляд тянется к середине."""
        d = np.minimum.reduce([self.XX, self.w - 1 - self.XX, self.YY, self.h - 1 - self.YY])
        k = np.clip(d / width, 0, 1) * 0.35 + 0.65
        k = np.where(self.dith < (k - 0.65) / 0.35, 1.0, k)
        self.img[:] = (self.img * k[..., None]).astype(np.uint8)

    def image(self):
        return Image.fromarray(self.img, "RGB")


def dilate(mask, steps):
    out = mask.copy()
    for _ in range(steps):
        out = out | np.roll(out, 1, 0) | np.roll(out, -1, 0) | np.roll(out, 1, 1) | np.roll(out, -1, 1)
    return out


def erode(mask):
    return mask & np.roll(mask, 1, 0) & np.roll(mask, -1, 0) & np.roll(mask, 1, 1) & np.roll(mask, -1, 1)

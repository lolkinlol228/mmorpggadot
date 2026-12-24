"""Каменные лестницы на уступах: прямой марш, боковые стенки, площадки из плит сверху и снизу.

Лестница встаёт там, где дорога или тропа пересекает кромку. Кромка рядом выпрямляется, чтобы
скала подходила к стенкам ровно. Проход 48 px выровнен по клеткам столкновений (8 px)."""
import numpy as np

W = 48                         # проход
C = 8                          # боковая стенка
EASE = 46                      # на таком расстоянии кромка возвращается к своей форме


def crossings(land, high, lines):
    """Точки, где линии пересекают кромку: [x, y, куда вверх]. Касания сглаживаются, соседние сливаются."""
    out = []
    for pts, ox in lines:
        walk = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(np.hypot(x1 - x0, y1 - y0) / 2))
            walk += [(x0 + ox + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n + 1)]
        walk = [(int(x), int(y)) for x, y in walk if 4 <= x < land.w - 4 and 4 <= y < land.h - 4]
        if not walk:
            continue
        runs = []
        for i, (x, y) in enumerate(walk):
            v = bool(high[y, x])
            if not runs or runs[-1][0] != v:
                runs.append([v, i, i])
            runs[-1][2] = i
        for k in range(1, len(runs) - 1):                  # дорога лишь задела уступ: кромка отходит в сторону
            v, a, b = runs[k]
            if b - a < 34 and runs[k - 1][0] != v:
                for x, y in walk[a:b + 1:3]:
                    r = 40
                    ys, xs = slice(max(0, y - r), y + r), slice(max(0, x - r), x + r)
                    near = np.hypot(land.X[ys, xs] - x, land.Y[ys, xs] - y) < r
                    high[ys, xs][near] = not v
                runs[k][0] = not v
        for (x0, y0), (x1, y1) in zip(walk, walk[1:]):
            if high[y0, x0] == high[y1, x1]:
                continue
            r = 22
            box = high[max(0, y0 - r):y0 + r, max(0, x0 - r):x0 + r]
            yy, xx = np.nonzero(box)
            my, mx = yy.mean() - min(r, y0), xx.mean() - min(r, x0)
            if abs(my) >= abs(mx) * 0.5:
                way = "up" if my < 0 else "down"
            else:
                way = "left" if mx < 0 else "right"        # с какой стороны высокая земля
            if all(np.hypot(x0 - q[0], y0 - q[1]) > 84 for q in out):
                out.append((x0, y0, way))
    return out


def straighten(high, x, y, way):
    """Делает кромку у лестницы прямой и плавно возвращает её к прежней форме по сторонам."""
    g = high if way in ("up", "down") else high.T
    a, e = (x, y) if way in ("up", "down") else (y, x)
    first = way in ("up", "left")                          # высокое — до кромки
    flat, reach = W // 2 + C + 4, 70
    lo, hi = max(0, e - reach), min(g.shape[0], e + reach)
    for c in range(max(0, a - flat - EASE), min(g.shape[1], a + flat + EASE)):
        col = g[lo:hi, c] if first else ~g[lo:hi, c]
        mid = e - lo
        if col[min(mid, len(col) - 1)]:
            low = np.nonzero(~col[mid:])[0]
            was = mid + low[0] if len(low) else None
        else:
            top = np.nonzero(col[:mid])[0]
            was = top[-1] + 1 if len(top) else None
        t = max(0.0, min(1.0, (abs(c - a) - flat) / EASE))
        if was is None:
            if t > 0:
                continue
            was = mid
        t = t * t * (3 - 2 * t)
        now = int(round(mid + (was - mid) * t))
        s, b = min(was, now), max(was, now)
        g[lo + s:lo + b, c] = (now > was) == first
        if t == 0:
            g[lo:lo + now, c] = first
            g[lo + now:hi, c] = not first


class Flight:
    """Один марш: рисует себя и отдаёт маски прохода и стенок."""

    def __init__(self, land, x, y, way, H, seed):
        self.l, self.way, self.H = land, way, H
        self.rng = np.random.default_rng(seed * 101 + x * 7 + y)
        self.walk = np.zeros((land.h, land.w), bool)
        self.wall = np.zeros_like(self.walk)
        self.zone = np.zeros_like(self.walk)
        if way in ("up", "down"):
            self.a = int(round((x - W / 2) / 8)) * 8
            self.e = y
        else:
            self.a = int(round((y - W / 2) / 8)) * 8
            self.e = x

    def px(self, x0, y0, x1, y1, color):
        l = self.l
        x0, y0, x1, y1 = max(0, int(x0)), max(0, int(y0)), min(l.w, int(x1)), min(l.h, int(y1))
        if x1 > x0 and y1 > y0:
            l.img[y0:y1, x0:x1] = color

    def mark(self, m, x0, y0, x1, y1):
        m[max(0, int(y0)):max(0, int(y1)), max(0, int(x0)):max(0, int(x1))] = True

    def tone(self, i, k=1.0):
        r = self.l.rock
        i = max(0.0, min(4.0, i))
        a = int(i)
        c = r[a] if a >= 4 else r[a] * (1 - i + a) + r[a + 1] * (i - a)
        return (c * k).clip(0, 255)

    def flags(self, x0, y0, x1, y1, dy):
        """Площадка: плиты лежат плотно у лестницы и редеют к траве."""
        rows = 3
        for r in range(rows):
            y = y0 + r * 7 if dy > 0 else y1 - (r + 1) * 7
            x = x0 + int(self.rng.integers(0, 5)) + r * 2
            while x < x1 - 6 - r * 2:
                w = min(int(self.rng.integers(9, 15)), x1 - x)
                if self.rng.random() > r * 0.34:
                    self.flag(x, y, w, 6)
                x += w + 1
        self.mark(self.zone, x0 - 4, y0, x1 + 4, y1)

    def flag(self, x, y, w, h):
        t = 2.5 + self.rng.random() * 0.8
        self.px(x + 1, y, x + w - 1, y + h, self.tone(t))
        self.px(x, y + 1, x + w, y + h - 1, self.tone(t))
        self.px(x + 1, y, x + w - 2, y + 1, self.tone(t + 0.9))
        self.px(x + 1, y + h - 1, x + w - 1, y + h, self.tone(0.6))

    def tread(self, x0, x1, y, h, riser, k):
        """Ступень: светлая плита со швами и тёмный подступенок под ней."""
        self.px(x0, y, x1, y + h, self.tone(3.2, k))
        x = x0
        while x < x1:
            w = int(self.rng.integers(13, 22))
            self.px(x, y + 1, min(x1, x + w), y + h, self.tone(2.9 + self.rng.random() * 0.7, k))
            if x > x0:
                self.px(x, y, x + 1, y + h, self.tone(1.2, k))
            x += w
        self.px(x0, y, x1, y + 1, self.tone(4.0, min(1.12, k * 1.08)))
        self.px(x0, y + h, x1, y + h + riser, self.tone(0.9, k))
        self.px(x0, y + h, x1, y + h + 1, self.tone(0.2, k))

    def coping(self, x, y0, y1):
        """Боковая стенка сверху: ряд тёсаных камней."""
        self.px(x, y0, x + C, y1, self.tone(0))
        y = y0 + 1
        while y < y1 - 1:
            h = min(int(self.rng.integers(8, 12)), y1 - 1 - y)
            t = 2.6 + self.rng.random() * 0.8
            self.px(x + 1, y, x + C - 1, y + h - 1, self.tone(t))
            self.px(x + 1, y, x + C - 1, y + 1, self.tone(4))
            self.px(x + 1, y, x + 2, y + h - 1, self.tone(min(4, t + 0.8)))
            self.px(x + C - 2, y + 1, x + C - 1, y + h - 1, self.tone(t - 1))
            y += h

    def post(self, x, y):
        """Столбик у подножия: стенка заканчивается, а не обрывается."""
        self.px(x - 1, y, x + C + 1, y + 14, self.tone(0))
        self.px(x, y + 1, x + C, y + 6, self.tone(3.4))
        self.px(x, y + 1, x + C, y + 2, self.tone(4))
        self.px(x, y + 7, x + C, y + 13, self.tone(1.7))
        self.px(x, y + 7, x + 2, y + 13, self.tone(2.4))
        l = self.l
        l.img[y + 14:y + 17, max(0, x + 1):x + C + 4] *= 0.68

    def front(self):
        a, b, e, H = self.a, self.a + W, self.e, self.H
        n = max(3, int(round((H + 16) / 8)))
        top, bottom = e - 6, e - 6 + n * 8
        self.flags(a, bottom + 1, b, bottom + 23, 1)
        self.flags(a, top - 22, b, top, -1)
        for i in range(n):
            self.tread(a, b, top + i * 8, 5, 3, 1.04 - 0.16 * i / n)
        self.l.img[top:bottom, a:a + 4] *= 0.76                # тень от левой стенки
        self.px(a, bottom, b, bottom + 1, self.tone(0))
        for x in (a - C, b):
            self.coping(x, top - 8, bottom - 4)
            self.post(x, bottom - 6)
            self.mark(self.wall, x, top - 8, x + C, bottom + 8)
        self.mark(self.walk, a, top - 10, b, bottom + 10)

    def slope(self):
        """Въезд для телег: утоптанная земля, две колеи и каменные бока."""
        a, b, l = self.a, self.a + W, self.l
        top, bottom = self.e - 14, self.e + self.H + 14
        for y in range(max(0, top), min(l.h, bottom)):
            t = (y - top) / (bottom - top)
            row = np.repeat((l.dirt[1] * (1.12 - 0.24 * t))[None], W, 0)
            for rut in (12, 34):
                row[rut:rut + 4] = l.dirt[0] * (1.08 - 0.18 * t)
                row[rut + 4] = l.dirt[2] * (1.04 - 0.2 * t)
            row[self.rng.integers(0, W, 3)] = l.dirt[2]
            l.img[y, a:b] = row
        l.img[top:bottom, a:a + 4] *= 0.76
        for x in (a - C, b):
            self.coping(x, top - 2, bottom - 4)
            self.post(x, bottom - 10)
            self.mark(self.wall, x, top - 2, x + C, bottom + 4)
        self.mark(self.walk, a, top - 10, b, bottom + 10)

    def back(self):
        """Спуск за гребень: видны только верхние плиты, чем дальше, тем темнее."""
        a, b, e = self.a, self.a + W, self.e
        top, bottom = e - 16, e + 8
        self.flags(a, top - 22, b, top, -1)
        self.flags(a, bottom, b, bottom + 22, 1)
        for i in range(4):
            self.tread(a, b, top + i * 6, 5, 1, 0.74 + 0.09 * i)
        self.l.img[top:bottom, a:a + 4] *= 0.8
        for x in (a - C, b):
            self.coping(x, top - 4, bottom + 6)
            self.mark(self.wall, x, top - 4, x + C, bottom + 6)
        self.mark(self.walk, a, top - 10, b, bottom + 10)

    def side(self):
        """Боковой марш: ступени уходят вбок и вниз, под ними видна кладка."""
        s = 1 if self.way == "left" else -1                    # вниз — вправо или влево
        a, H, e = self.a, self.H, self.e
        n, w = 7, 8
        drop = [int(round(H * (k + 1) / n)) for k in range(n)]
        base = a + W + H
        l = self.l
        for k in range(n):
            x = e + s * (k - 1) * w - (0 if s > 0 else w)
            y, yb = a + drop[k], a + W + drop[k]
            t = 1.06 - 0.14 * k / n
            self.px(x, y - C, x + w, yb + C, self.tone(0))
            self.px(x, y, x + w, yb, self.tone(3.1, t))
            yy = y
            while yy < yb:                                     # швы плит
                h = int(self.rng.integers(12, 20))
                self.px(x, yy, x + w, min(yb, yy + h) - 1, self.tone(2.8 + self.rng.random() * 0.7, t))
                self.px(x, min(yb, yy + h) - 1, x + w, min(yb, yy + h), self.tone(1.3, t))
                yy += h
            near, far = (x, x + w) if s > 0 else (x + w, x)    # верхний и нижний край ступени
            self.px(min(near, near + s), y, max(near, near + s), yb, self.tone(0.7, t))
            self.px(min(near + s, near + 3 * s), y, max(near + s, near + 3 * s), yb, self.tone(1.6, t) if s > 0 else self.tone(2.2, t))
            self.px(min(far, far - s), y, max(far, far - s), yb, self.tone(4, t))
            l.img[y:y + 4, max(0, x):x + w] *= 0.78
            self.px(x, y - C + 1, x + w, y - 1, self.tone(3.0))          # дальняя стенка
            self.px(x, y - C + 1, x + w, y - C + 2, self.tone(4))
            self.px(x, yb + 1, x + w, yb + C - 2, self.tone(3.2))        # ближняя стенка
            self.px(x, yb + 1, x + w, yb + 2, self.tone(4))
            if k % 2:
                self.px(x, y - C + 1, x + 1, y - 1, self.tone(1))
                self.px(x, yb + 1, x + 1, yb + C - 2, self.tone(1))
            for yy in range(yb + C - 1, base + C):                       # кладка под маршем
                row = (yy - base) // 6
                seam = (yy - base) % 6 == 0 or ((x + row * 5) // 2) % 6 == 0
                self.px(x, yy, x + w, yy + 1, self.tone(0.3 if (yy - base) % 6 == 0 else 1.6))
                if (yy - base) % 6:
                    sx = x + (row * 5) % w
                    self.px(sx, yy, sx + 1, yy + 1, self.tone(0.3))
            self.px(x, base + C - 1, x + w, base + C, self.tone(0))
            l.img[base + C:base + C + 4, max(0, x):x + w] *= 0.7
            self.mark(self.walk, x, y, x + w, yb)
            self.mark(self.wall, x, y - C, x + w, y)
            self.mark(self.wall, x, yb, x + w, base + C)
        hx = e - s * w * 1 - (0 if s < 0 else 14)
        lx = e + s * (n - 1) * w - (14 if s < 0 else 0)
        for x, y in ((hx, a), (lx, a + H)):
            yy = y + 1
            while yy < y + W - 6:
                h = int(self.rng.integers(8, 12))
                if self.rng.random() > 0.12:
                    self.flag(x + int(self.rng.integers(0, 3)), yy, 11, min(h, y + W - yy))
                yy += h + 1
            self.mark(self.zone, x - 4, y - 4, x + 20, y + W + 4)
            self.mark(self.walk, x - 2, y, x + 16, y + W)

    def build(self):
        soft = any(abs(self.a + W / 2 - x) < 90 and abs(self.e - y) < 90 for x, y in self.l.spec.get("slopes", []))
        {"up": self.slope if soft else self.front, "down": self.back}.get(self.way, self.side)()
        l = self.l
        l.solid |= self.wall
        l.solid &= ~(self.walk & ~self.wall)
        l.ramps &= ~self.wall
        l.ramps |= self.walk & ~self.wall
        l.paved |= self.walk | self.wall | self.zone

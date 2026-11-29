"""Локация мира: холст земли + объекты, коллизии, выходы, подписи.

Координаты внутри строителя локации — локальные (0..w, 0..h); в layout.json всё уходит
в мировых координатах (локальные + origin). Деревья ставятся с отступом друг от друга и
никогда не растут на дорогах, воде, камне и в оставленных полянах."""
import math
import random
import numpy as np
from paint import Canvas, erode

PINES = ("pine", "pine", "pine_big", "pine_small")
EXIT_DEPTH = 40           # глубина полосы перехода у края


class Region:
    def __init__(self, rid, name, sub, x, y, w, h, seed):
        self.id, self.name, self.sub = rid, name, sub
        self.ox, self.oy, self.w, self.h = x, y, w, h
        self.c = Canvas(w, h, seed)
        self.rnd = random.Random(seed + 5)
        self.props, self.rects, self.circles = [], [], []
        self.trees = []                     # локальные точки деревьев/кустов — для отступов
        self.clear = []                     # (x, y, r) полян, где ничего не ставится
        self.exits = []                     # (id, side, a, b, to_region, to_local, label)
        self.labels = []                    # [text, x, y] мировые
        self.extra = {}                     # зоны врагов и прочее для layout.zones
        self.camps = []                     # лагеря врагов: {kind, x, y, r, n, leader}
        self.nodes = []                     # точки добычи: {id, sprite, res, tier, x, y} (мировые)
        self.vein_spots = []                # где может вырасти жила (хост выбирает случайно)

    # ---------- точки добычи ----------
    SOLID = {"birch": 5, "old_pine": 7}             # жилы переносятся при отрастании — без коллизии

    def node(self, sprite, res, tier, x, y):
        """Жила, рубимое дерево или росток. Вокруг остаётся место, чтобы подойти с любой стороны."""
        gx, gy = self.g(x, y)
        self.nodes.append({"id": "%s%d" % (self.id[:2], len(self.nodes)), "sprite": sprite, "res": res,
                           "tier": tier, "x": gx, "y": gy})
        if sprite in self.SOLID:
            self.circles.append([gx, gy - 4, self.SOLID[sprite]])
        self.trees.append((x, y))
        self.keep_clear(x, y, 22)

    def vein_spots_scatter(self, n, density, spacing=60):
        """Места, где хост может вырастить жилу: при каждом запуске и после выработки — случайное."""
        for _ in range(8000):
            if len(self.vein_spots) >= n:
                return
            x, y = self.rnd.uniform(120, self.w - 120), self.rnd.uniform(120, self.h - 110)
            if self.rnd.random() > density[int(y), int(x)] or not self.free(x, y, 18):
                continue
            gx, gy = self.g(x, y)
            if any(abs(sx - gx) < spacing and abs(sy - gy) < spacing for sx, sy in self.vein_spots):
                continue
            self.vein_spots.append([gx, gy])
            self.keep_clear(x, y, 20)

    def nodes_scatter(self, n, density, sprite, res, tier, spacing=40):
        placed = 0
        for _ in range(6000):
            if placed >= n:
                return
            x, y = self.rnd.uniform(120, self.w - 120), self.rnd.uniform(120, self.h - 110)   # не в стене леса у края
            if self.rnd.random() > density[int(y), int(x)] or not self.free(x, y, 18):
                continue
            if any(abs(nd["x"] - self.ox - x) < spacing and abs(nd["y"] - self.oy - y) < spacing for nd in self.nodes):
                continue
            self.node(sprite, res, tier, x, y)
            placed += 1

    def camp(self, kind, x, y, r, n, leader=""):
        """Место, где живёт стая: n врагов бродят в радиусе r; leader — имя вожака (усиленный враг)."""
        gx, gy = self.g(x, y)
        self.camps.append({"kind": kind, "x": gx, "y": gy, "r": r, "n": n, "leader": leader})

    def webs(self, x, y, r, seed=1):
        """Паутина на земле: лучи и кольца тонкими светлыми линиями."""
        import math
        rnd = __import__("random").Random(seed)
        c = self.c
        for k in range(9):
            a = k * math.tau / 9 + rnd.uniform(-0.15, 0.15)
            for t in range(int(r)):
                px, py = int(x + math.cos(a) * t), int(y + math.sin(a) * t * 0.6)
                if 0 <= px < c.w and 0 <= py < c.h:
                    c.img[py, px] = (196, 196, 204)
        for rr in range(14, int(r), 13):
            for k in range(int(rr * 5)):
                a = k / (rr * 5) * math.tau
                px, py = int(x + math.cos(a) * rr), int(y + math.sin(a) * rr * 0.6 + math.sin(a * 9) * 1.5)
                if 0 <= px < c.w and 0 <= py < c.h and (k // 3) % 3:
                    c.img[py, px] = (170, 170, 180)

    def bones(self, x, y, r, n=40, seed=2):
        rnd = __import__("random").Random(seed)
        for _ in range(n):
            px, py = int(x + rnd.uniform(-r, r)), int(y + rnd.uniform(-r, r) * 0.6)
            if 0 <= px < self.c.w - 4 and 0 <= py < self.c.h - 2:
                self.c.img[py, px:px + 3] = (214, 206, 186)
                self.c.img[py + 1, px] = (150, 142, 126)

    # ---------- координаты ----------
    def g(self, x, y):
        return int(x + self.ox), int(y + self.oy)

    def rect_g(self):
        return [self.ox, self.oy, self.w, self.h]

    # ---------- объекты ----------
    def prop(self, kind, x, y, col=None, local=True):
        if local:
            x, y = x + self.ox, y + self.oy
        self.props.append({"k": kind, "x": int(x), "y": int(y)})
        if col == "circle":
            self.circles.append([int(x), int(y) - 3, 7])
        elif col:
            cx, cy, cw, ch = col
            self.rects.append([int(x + cx), int(y + cy), cw, ch])
        lx, ly = (x - self.ox, y - self.oy)
        self.trees.append((lx, ly))

    def label(self, text, x, y):
        self.labels.append([text, *self.g(x, y)])

    def keep_clear(self, x, y, r):
        self.clear.append((x, y, r))

    def free(self, x, y, spacing=18, margin=8):
        if not (margin <= x < self.w - margin and 14 <= y < self.h - margin):
            return False
        if self.c.busy[int(y), int(x)]:
            return False
        if any(math.hypot(x - cx, y - cy) < r for cx, cy, r in self.clear):
            return False
        return not any(abs(x - tx) < spacing and abs(y - ty) < spacing * 0.75 for tx, ty in self.trees)

    def scatter(self, n, density, kinds, spacing=18, col="circle"):
        """n попыток; точка принимается с вероятностью density[y, x] (0..1)."""
        for _ in range(n):
            x, y = self.rnd.uniform(0, self.w), self.rnd.uniform(0, self.h)
            if self.rnd.random() > density[int(y), int(x)] or not self.free(x, y, spacing):
                continue
            kind = self.rnd.choice(kinds)
            c = col if kind.startswith("pine") or kind == "deadtree" else (-8, -5, 16, 5) if col else None
            self.prop(kind, x, y, c)

    def belt(self, depth=80, openings=(), kinds=PINES, step=17):
        """Стена леса по краям: плотные ряды деревьев, разрывы — там, где выходы."""
        for side in ("top", "bottom", "left", "right"):
            length = self.w if side in ("top", "bottom") else self.h
            for row in range(0, depth, 15):
                for t in range(-10, length + 10, step):
                    t2 = t + self.rnd.uniform(-5, 5) + (step / 2 if (row // 15) % 2 else 0)
                    if any(s == side and a - 26 < t2 < b + 26 for s, a, b in openings):
                        continue
                    d = row + self.rnd.uniform(0, 10) + 12
                    x, y = {"top": (t2, d), "bottom": (t2, self.h - d + 22), "left": (d - 6, t2),
                            "right": (self.w - d + 6, t2)}[side]
                    if not (2 <= x < self.w - 2 and 10 <= y < self.h + 18):
                        continue
                    y = min(y, self.h + 16)
                    yy = min(int(y), self.h - 1)
                    if self.c.busy[yy, int(x)] or any(abs(x - tx) < 11 and abs(y - ty) < 9 for tx, ty in self.trees):
                        continue
                    self.prop(self.rnd.choice(kinds), x, y, "circle")

    def solid(self, mask, step=12, r=9):
        """Непроходимая маска (вода, скала) → круги коллизий по сетке, у кромки остаётся мелководье."""
        core = mask.copy()
        for _ in range(r):
            core = erode(core)
        for gy in range(step // 2, self.h, step):
            for gx in range(step // 2, self.w, step):
                if core[gy, gx]:
                    self.circles.append([gx + self.ox, gy + self.oy, r + 3])

    def exit(self, eid, side, a, b, to_region, to_local, label):
        self.exits.append((eid, side, a, b, to_region, to_local, label))

    def future(self, eid, side, a, b, label):
        """Закрытый путь к будущей локации: дорога до края, завал поперёк и табличка.
        Когда локация появится — заменить на exit(...) и убрать вызов future()."""
        self.exits.append((eid, side, a, b, None, None, label))
        mid, d = (a + b) / 2, 58
        horiz = side in ("top", "bottom")
        edge = {"top": d, "bottom": self.h - d + 10, "left": d, "right": self.w - d}[side]
        self.keep_clear(*((mid, edge) if horiz else (edge, mid)), 70)
        for k, off in (("fence_long", -24), ("fence_long", 14), ("crate", -46), ("barrel", 40), ("rock", 0)):
            x, y = (mid + off, edge + (6 if k == "rock" else 0)) if horiz else (edge, mid + off)
            if not horiz and k == "fence_long":
                k = "fence"
            self.prop(k, x, y, (-20, -5, 40, 6) if horiz else (-8, -14, 16, 28))
        if horiz:
            sx, sy = mid + 34, (edge + 30 if side == "top" else edge - 26)
        else:
            sx, sy = edge + (30 if side == "left" else -30), mid + 30
        self.prop("signpost", sx, sy, (-3, -3, 6, 3))

    def exit_rect(self, side, a, b):
        d = EXIT_DEPTH
        return {"top": (a, 0, b - a, d), "bottom": (a, self.h - d, b - a, d),
                "left": (0, a, d, b - a), "right": (self.w - d, a, d, b - a)}[side]

    def water_mask(self):
        return self.c.water

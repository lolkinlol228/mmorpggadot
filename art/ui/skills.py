"""Значки умений 22x22, рисуются попиксельно: python art/ui/skills.py
Порядок клеток пишется в assets/custom/ui/skills.json, читает его scripts/skill_icons.gd."""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path("assets/custom/ui")
S, COLS = 22, 12
INK = (20, 14, 20)
# темный край, середина, светлое пятно за предметом
BACK = {"steel": ((32, 36, 48), (47, 54, 70), (68, 78, 98)), "blood": ((46, 16, 24), (76, 24, 34), (112, 36, 42)),
        "fire": ((52, 22, 20), (88, 34, 24), (130, 54, 28)), "ice": ((20, 34, 62), (28, 54, 92), (44, 84, 126)),
        "arcane": ((36, 24, 64), (56, 38, 96), (84, 58, 134)), "holy": ((62, 42, 24), (98, 68, 32), (146, 106, 46)),
        "heal": ((18, 46, 36), (28, 72, 50), (44, 104, 64)), "nature": ((30, 42, 26), (46, 64, 34), (70, 92, 46)),
        "shadow": ((24, 18, 38), (38, 28, 58), (58, 42, 84)), "earth": ((44, 32, 26), (70, 50, 36), (100, 72, 48))}
# от светлого к тёмному
STEEL = [(240, 244, 246), (184, 194, 206), (118, 128, 148), (70, 76, 96)]
GOLD = [(255, 246, 190), (248, 206, 98), (204, 142, 52), (128, 80, 36)]
FIRE = [(255, 244, 178), (255, 190, 62), (240, 104, 34), (160, 40, 32)]
ICE = [(236, 252, 255), (156, 222, 248), (82, 156, 220), (44, 88, 158)]
ARC = [(244, 226, 255), (198, 148, 255), (136, 86, 220), (78, 46, 146)]
RED = [(255, 188, 168), (236, 84, 76), (178, 40, 52), (106, 22, 40)]
GREEN = [(226, 255, 190), (130, 222, 104), (66, 158, 78), (34, 96, 62)]
WOOD = [(206, 158, 100), (158, 106, 64), (108, 68, 46), (68, 42, 34)]
SHADE = [(196, 170, 230), (126, 96, 172), (78, 56, 118), (44, 32, 70)]
BONE = [(250, 242, 218), (220, 204, 170), (164, 144, 118), (100, 84, 76)]
STONE = [(204, 192, 172), (152, 138, 124), (106, 94, 90), (66, 58, 60)]


def at(x, y, ang, along, side=0.0):
    a = math.radians(ang)
    return x + math.cos(a) * along - math.sin(a) * side, y + math.sin(a) * along + math.cos(a) * side


class Icon:
    def __init__(self, back, x=11, y=11):
        self.im = Image.new("RGBA", (S, S))
        a, b, c = BACK[back]
        for j in range(S):
            for i in range(S):
                d = math.hypot(i - x, j - y) + ((i + j) % 2) * 0.9
                self.im.putpixel((i, j), (c if d < 6 else b if d < 11 else a) + (255,))
        self.cut()

    def cut(self):
        """Готовый слой обводится тёмным и ложится на значок."""
        if hasattr(self, "layer"):
            src, out = self.layer.load(), self.im.load()
            for j in range(S):
                for i in range(S):
                    if not src[i, j][3] and self.line and any(0 <= i + u < S and 0 <= j + v < S and src[i + u, j + v][3] for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        out[i, j] = INK + (255,)
            self.im.alpha_composite(self.layer)
        self.layer = Image.new("RGBA", (S, S))
        self.d = ImageDraw.Draw(self.layer)
        self.line = True
        return self

    def glow(self):
        """Слой без обводки: свет, следы, волны."""
        self.line = False
        self.cut()
        return self

    def poly(self, pts, c):
        self.d.polygon([(round(x), round(y)) for x, y in pts], fill=c)
        return self

    def seg(self, x0, y0, x1, y1, c, w=1):
        self.d.line([(round(x0), round(y0)), (round(x1), round(y1))], fill=c, width=w)
        return self

    def disc(self, x, y, r, c, ry=None):
        ry = r if ry is None else ry
        for j in range(S):
            for i in range(S):
                if ((i - x) / (r + 0.2)) ** 2 + ((j - y) / (ry + 0.2)) ** 2 <= 1:
                    self.layer.putpixel((i, j), c)
        return self

    def dots(self, c, *pts):
        for x, y in pts:
            if 0 <= x < S and 0 <= y < S:
                self.layer.putpixel((x, y), c)
        return self

    def arc(self, x, y, r, a0, a1, c, w=1.0, ry=None, taper=False):
        ry = r if ry is None else ry
        for n in range(97):
            u = n / 96
            a = math.radians(a0 + (a1 - a0) * u)
            t = w * (math.sin(u * math.pi) if taper else 1)
            for k in range(int(t * 2) + 1):
                m = r - k / 2
                self.dots(c, (round(x + math.cos(a) * m), round(y + math.sin(a) * m * ry / r)))
        return self

    # ---- предметы
    def orb(self, x, y, r, m):
        return self.disc(x, y, r, m[2]).disc(x - r * 0.18, y - r * 0.18, r * 0.75, m[1]).disc(x - r * 0.3, y - r * 0.35, r * 0.35, m[0])

    def sword(self, x, y, ang, n=13, m=STEEL, hilt=GOLD, w=1.2):
        """x, y - гарда, лезвие уходит по углу."""
        tip = at(x, y, ang, n)
        self.poly([at(x, y, ang, 0, -w), at(x, y, ang, n - 2.5, -w), tip, at(x, y, ang, n - 2.5, w), at(x, y, ang, 0, w)], m[1])
        self.seg(*at(x, y, ang, 0, w), *at(x, y, ang, n - 2.5, w), m[2])
        self.seg(*at(x, y, ang, 1, -w), *at(x, y, ang, n - 2.5, -w), m[0])
        self.seg(*at(x, y, ang, -4), *at(x, y, ang, -1), WOOD[1], 2)
        self.seg(*at(x, y, ang, 0, -3), *at(x, y, ang, 0, 3), hilt[1], 2)
        return self.dots(hilt[0], tuple(round(v) for v in at(x, y, ang, -5)))

    def knife(self, x, y, ang, n=8, m=STEEL):
        self.seg(*at(x, y, ang, -3), *at(x, y, ang, 0), WOOD[1], 2)
        self.poly([at(x, y, ang, 0, -1.3), at(x, y, ang, n), at(x, y, ang, 0, 1.3)], m[1])
        self.seg(*at(x, y, ang, 0, -1), *at(x, y, ang, n), m[0])
        return self.seg(*at(x, y, ang, 0, -2), *at(x, y, ang, 0, 2), GOLD[2])

    def arrow(self, x, y, ang, n=14, m=STEEL, fin=RED):
        """x, y - остриё."""
        self.seg(*at(x, y, ang, -n), *at(x, y, ang, -3), WOOD[0])
        for s in (-1, 1):
            self.seg(*at(x, y, ang, -n), *at(x, y, ang, -n - 1.5, 2 * s), fin[1])
            self.seg(*at(x, y, ang, -n + 2), *at(x, y, ang, -n + 0.5, 2 * s), fin[2])
        return self.poly([(x, y), at(x, y, ang, -4, -2), at(x, y, ang, -3), at(x, y, ang, -4, 2)], m[0]).seg(x, y, *at(x, y, ang, -4, 2), m[1])

    def shield(self, x, y, w, h, m, rim=STEEL):
        def shape(k):
            return [(x - w + k, y - h + k), (x, y - h + k - 1), (x + w - k, y - h + k), (x + w - k, y + h * 0.15), (x + w * 0.5, y + h * 0.7 - k * 0.5), (x, y + h - k),
                    (x - w * 0.5, y + h * 0.7 - k * 0.5), (x - w + k, y + h * 0.15)]
        self.poly(shape(0), rim[1]).poly(shape(1.6), m[1])
        half = [p for p in shape(1.6) if p[0] >= x]
        return self.poly(half + [(x, y - h + 2)], m[2]).seg(x - w, y - h, x + w, y - h, rim[0])

    def hammer(self, x, y, ang, n=11, m=STEEL, w=4.5):
        self.seg(x, y, *at(x, y, ang, n), WOOD[1], 2)
        h = at(x, y, ang, n)
        self.poly([at(*h, ang, -2.4, -w), at(*h, ang, 2.6, -w), at(*h, ang, 2.6, w), at(*h, ang, -2.4, w)], m[1])
        self.poly([at(*h, ang, -2.4, w * 0.3), at(*h, ang, 2.6, w * 0.3), at(*h, ang, 2.6, w), at(*h, ang, -2.4, w)], m[2])
        return self.seg(*at(*h, ang, 2.6, -w), *at(*h, ang, 2.6, w), m[0])

    def heart(self, x, y, r, m=RED):
        self.disc(x - r * 0.5, y - r * 0.3, r * 0.55, m[1]).disc(x + r * 0.5, y - r * 0.3, r * 0.55, m[1])
        self.poly([(x - r, y), (x + r, y), (x, y + r)], m[1])
        self.poly([(x + r * 0.4, y + r * 0.1), (x + r, y), (x, y + r)], m[2])
        return self.dots(m[0], (round(x - r * 0.6), round(y - r * 0.5)), (round(x - r * 0.6) + 1, round(y - r * 0.5)), (round(x - r * 0.6), round(y - r * 0.5) + 1))

    def cross(self, x, y, r, m=GREEN, w=1):
        self.d.rectangle((x - w, y - r, x + w, y + r), fill=m[1])
        self.d.rectangle((x - r, y - w, x + r, y + w), fill=m[1])
        self.seg(x - w, y - r, x + w, y - r, m[0]).seg(x - w, y - r, x - w, y - w, m[0]).seg(x - r, y - w, x - w, y - w, m[0])
        return self.seg(x + w, y + w, x + r, y + w, m[2]).seg(x + w, y + w, x + w, y + r, m[2])

    def flame(self, x, y, r, m=FIRE):
        """x, y - низ язычка, r - полуширина."""
        def tongue(k, c):
            q = r * k
            self.poly([(x - q, y - q), (x - q * 0.9, y - q * 1.8), (x - q * 0.5, y - q * 1.5), (x - q * 0.1, y - q * 3.2), (x + q * 0.5, y - q * 2.1),
                       (x + q * 0.8, y - q * 2.4), (x + q, y - q), (x + q * 0.5, y), (x - q * 0.5, y)], c)
        tongue(1, m[2]); tongue(0.72, m[1]); tongue(0.4, m[0])
        return self

    def flake(self, x, y, r, m=ICE):
        for k in range(6):
            a = k * 60 + 30
            self.seg(x, y, *at(x, y, a, r), m[1])
            for s in (-35, 35):
                p = at(x, y, a, r * 0.6)
                self.seg(*p, *at(*p, a + s, r * 0.36), m[1])
        return self.disc(x, y, 1.2, m[0])

    def crystal(self, x, y, ang, n, w=2.4, m=ICE):
        """x, y - остриё, тело тянется назад."""
        self.poly([(x, y), at(x, y, ang, -n * 0.35, -w), at(x, y, ang, -n, -w * 0.3), at(x, y, ang, -n, w * 0.3), at(x, y, ang, -n * 0.35, w)], m[1])
        self.poly([(x, y), at(x, y, ang, -n, w * 0.3), at(x, y, ang, -n * 0.35, w)], m[2])
        return self.seg(x, y, *at(x, y, ang, -n * 0.7), m[0])

    def rays(self, x, y, r0, r1, n, c, turn=0):
        for k in range(n):
            a = turn + k * 360 / n
            self.seg(*at(x, y, a, r0), *at(x, y, a, r1 if k % 2 else r1 * 0.75), c)
        return self

    def star(self, x, y, r, m=GOLD, n=8, turn=0):
        for q, c in ((1, m[1]), (0.6, m[0])):
            self.poly([at(x, y, turn + k * 180 / n, (r if k % 2 == 0 else r * 0.42) * q) for k in range(n * 2)], c)
        return self

    def skull(self, x, y, m=BONE):
        self.disc(x, y, 4.6, m[1]).disc(x - 1, y - 1, 3, m[0])
        self.d.rectangle((x - 2, y + 3, x + 2, y + 6), fill=m[1])
        self.d.rectangle((x - 3, y, x - 2, y + 1), fill=INK); self.d.rectangle((x + 2, y, x + 3, y + 1), fill=INK)
        return self.dots(INK, (x, y + 3), (x - 1, y + 5), (x + 1, y + 5), (x - 1, y + 6), (x + 1, y + 6))

    def boot(self, x, y, m=WOOD):
        """x, y - пятка."""
        self.poly([(x, y - 10), (x + 5, y - 10), (x + 5, y - 4), (x + 10, y - 2), (x + 10, y), (x, y)], m[1])
        self.poly([(x + 3, y - 9), (x + 5, y - 9), (x + 5, y - 3), (x + 9, y - 1), (x + 3, y - 1)], m[0])
        return self.seg(x, y, x + 10, y, m[3]).seg(x - 1, y - 10, x + 6, y - 10, m[2], 2)

    def wing(self, x, y, s, m=GOLD, n=9):
        """Крыло от плеча x, y в сторону s: три ряда перьев."""
        for k, (w, h, up) in enumerate(((n, 4, 6), (n * 0.8, 4, 2), (n * 0.55, 4, -1))):
            self.poly([(x, y + k * 2), (x + s * w * 0.5, y - up + 1), (x + s * w, y - up - 1), (x + s * w * 0.9, y - up + 3), (x + s * w * 0.5, y - up + 6), (x, y + 4 + k * 2)], m[k])
            self.seg(x + s * w * 0.4, y - up + 6, x + s * w * 0.9, y - up + 3, m[2])
        return self

    def bolt(self, pts, m=GOLD):
        for (a, b), (c, d) in zip(pts, pts[1:]):
            self.seg(a, b, c, d, m[1], 3)
        for (a, b), (c, d) in zip(pts, pts[1:]):
            self.seg(a, b, c, d, m[0])
        return self

    def drop(self, x, y, r=1.6, m=RED):
        return self.poly([(x - r, y), (x, y - r * 2.2), (x + r, y)], m[1]).disc(x, y, r, m[1]).dots(m[0], (round(x) - 1, round(y)))

    def leaf(self, x, y, ang, n=8, m=GREEN):
        self.poly([(x, y), at(x, y, ang, n * 0.4, -n * 0.32), at(x, y, ang, n), at(x, y, ang, n * 0.4, n * 0.32)], m[1])
        self.poly([(x, y), at(x, y, ang, n), at(x, y, ang, n * 0.4, n * 0.32)], m[2])
        return self.seg(x, y, *at(x, y, ang, n * 0.8), m[0])

    def ground(self, y=18, m=STONE):
        self.d.rectangle((1, y, 20, 20), fill=m[2])
        return self.seg(1, y, 20, y, m[1])

    def man(self, x, y, m, flat=False):
        self.disc(x, y - 9, 2, m[1])
        self.poly([(x - 2, y - 6), (x + 2, y - 6), (x + 3, y - 1), (x + 2, y + 3), (x + 1, y + 3), (x, y - 1), (x - 1, y + 3), (x - 2, y + 3), (x - 3, y - 1)], m[1])
        if not flat:
            self.dots(m[0], (x - 1, y - 10), (x - 1, y - 5), (x - 2, y - 4))
        return self

    def cloud(self, x, y, m):
        for i, r in ((-6, 2.4), (-2, 3.6), (3, 3.2), (6, 2)):
            self.disc(x + i, y - (r > 3), r, m[1])
        return self.disc(x - 2, y - 2, 1.8, m[0]).seg(x - 7, y + 2, x + 7, y + 2, m[2])


I = {}


def icon(name, back, *where):
    def keep(draw):
        i = Icon(back, *where)
        draw(i)
        i.cut()
        frame = ImageDraw.Draw(i.im)
        frame.rectangle((0, 0, S - 1, S - 1), outline=INK)
        I[name] = i.im
        return draw
    return keep


def flat(name, back, draw, *where):
    icon(name, back, *where)(draw)


def wave(i, x, y, c, a0=-40, a1=40, rs=(5, 8, 11)):
    for r in rs:
        i.arc(x, y, r, a0, a1, c, 0.4)
    return i


# ---- воин
flat("smash", "steel", lambda i: i.rays(11, 17, 4, 10, 10, GOLD[1], 180).glow().ground().cut().sword(11, 6, 90, 12, w=1.6).cut().star(11, 18, 4))
flat("cleave", "steel", lambda i: i.arc(7, 14, 13, -95, 15, STEEL[1], 4, taper=True).arc(7, 14, 13, -90, 10, STEEL[0], 1.5, taper=True).cut().sword(7, 15, -40, 11))
flat("hamstring", "steel", lambda i: i.boot(7, 17).cut().arc(15, 9, 12, 95, 170, RED[1], 2.5, taper=True).arc(15, 9, 12, 105, 160, RED[0], 1, taper=True))
flat("shield_bash", "steel", lambda i: i.rays(16, 11, 3, 8, 12, GOLD[1]).glow().shield(8, 11, 6, 8, ICE).cut().star(16, 11, 5))
flat("whirl", "steel", lambda i: i.arc(11, 11, 9, 200, 340, STEEL[1], 2.5, taper=True).arc(11, 11, 9, 20, 160, STEEL[1], 2.5, taper=True).arc(11, 11, 9, 230, 330, STEEL[0], 1).arc(11, 11, 9, 50, 150, STEEL[0], 1).cut().sword(7, 15, -45, 11))
flat("quake", "earth", lambda i: i.ground(14).seg(11, 14, 8, 17, INK).seg(8, 17, 10, 20, INK).seg(11, 14, 15, 17, INK).seg(15, 17, 14, 20, INK).seg(11, 14, 3, 16, INK).seg(11, 14, 19, 15, INK).cut()
     .poly([(3, 10), (6, 8), (8, 11), (5, 13)], STONE[1]).poly([(9, 7), (12, 3), (14, 7), (12, 10)], STONE[1]).poly([(9, 7), (12, 3), (12, 7)], STONE[0]).poly([(15, 11), (18, 8), (19, 12)], STONE[1]).dots(STONE[0], (4, 10), (5, 9), (17, 9)))
flat("blood_whirl", "blood", lambda i: i.arc(11, 11, 9, 200, 340, RED[1], 3, taper=True).arc(11, 11, 9, 20, 160, RED[1], 3, taper=True).arc(11, 11, 9, 230, 330, RED[0], 1).arc(11, 11, 9, 50, 150, RED[0], 1).cut().drop(11, 13, 3))
flat("throwing_knives", "steel", lambda i: i.knife(4, 11, -100, 10).cut().knife(10, 13, -72, 12).cut().knife(13, 18, -40, 10))
flat("warcry", "blood", lambda i: wave(i, 9, 12, GOLD[1], -38, 38, (6, 9, 12)).glow().poly([(2, 5), (4, 3), (8, 3), (10, 5), (10, 8), (12, 10), (10, 11), (7, 12), (7, 14), (10, 15), (9, 18), (6, 18), (6, 21), (1, 21), (1, 9)], BONE[1])
     .poly([(1, 9), (4, 9), (4, 15), (6, 18), (6, 21), (1, 21)], BONE[2]).poly([(1, 3), (4, 1), (9, 2), (11, 5), (4, 6), (4, 10), (1, 10)], RED[2]).seg(4, 2, 9, 3, RED[1]).dots(INK, (8, 7), (7, 6), (9, 7)).dots(BONE[0], (9, 9), (10, 9), (8, 5)))
flat("berserk_rage", "blood", lambda i: i.flame(11, 19, 6.5, RED).cut().poly([(5, 9), (10, 12), (6, 13)], GOLD[0]).poly([(17, 9), (12, 12), (16, 13)], GOLD[0]).cut().poly([(6, 16), (8, 15), (11, 16), (14, 15), (16, 16), (14, 19), (8, 19)], INK).poly([(7, 16), (9, 16), (8, 18)], BONE[0]).poly([(13, 16), (15, 16), (14, 18)], BONE[0]))
flat("war_horn", "steel", lambda i: wave(i, 13, 7, GOLD[1], -75, 15, (4, 6, 8)).glow().poly([(3, 14), (6, 17), (11, 16), (16, 10), (12, 5), (9, 10), (6, 13)], BONE[1]).poly([(5, 14), (8, 13), (11, 10), (13, 7), (12, 6), (9, 10)], BONE[0]).seg(16, 10, 12, 5, GOLD[1], 2).seg(3, 14, 5, 17, GOLD[2], 2).seg(9, 11, 12, 14, GOLD[2]))
flat("aura_of_speed", "holy", lambda i: i.arc(11, 17, 9, 0, 360, GOLD[1], 1, 3).glow().boot(7, 17).cut().wing(7, 8, -1, GOLD, 7))
flat("bulwark", "earth", lambda i: i.shield(11, 11, 7, 9, STONE, STEEL).seg(11, 4, 11, 18, STEEL[2]).seg(5, 10, 17, 10, STEEL[2]).dots(STEEL[0], (6, 5), (16, 5), (11, 10)).dots(STONE[3], (8, 7), (14, 13), (8, 14), (14, 6)))
flat("execute", "blood", lambda i: i.skull(8, 13).cut().seg(20, 19, 12, 3, WOOD[1], 2).poly([(9, 3), (15, 1), (18, 4), (16, 9), (12, 7)], STEEL[1]).seg(18, 4, 16, 9, STEEL[0]).seg(15, 1, 18, 4, STEEL[0]))
flat("charge", "steel", lambda i: i.seg(1, 7, 6, 7, STEEL[1]).seg(1, 11, 5, 11, STEEL[0]).seg(1, 15, 6, 15, STEEL[1]).glow().disc(12, 11, 5.4, STEEL[1]).disc(11, 9, 3.4, STEEL[0]).poly([(13, 10), (19, 9), (17, 13), (13, 13)], INK).poly([(8, 16), (17, 16), (15, 19), (8, 19)], STEEL[2]).arc(12, 9, 7, 200, 290, RED[1], 2.5).cut().dots(GOLD[0], (15, 11), (16, 11)))
# ---- маг
flat("fireball", "fire", lambda i: i.poly([(1, 2), (13, 7), (9, 14)], FIRE[3]).poly([(4, 4), (14, 8), (10, 13)], FIRE[2]).poly([(7, 6), (14, 9), (11, 13)], FIRE[1]).orb(13, 13, 5.2, FIRE).dots(FIRE[1], (4, 9), (9, 3)))
flat("ice_lance", "ice", lambda i: i.seg(3, 10, 6, 7, ICE[2]).seg(2, 15, 5, 12, ICE[2]).seg(10, 19, 13, 16, ICE[2]).glow().crystal(19, 2, -45, 21, 3.2).cut().crystal(9, 9, -20, 6, 1.4))
flat("arcane_missiles", "arcane", lambda i: i.seg(2, 11, 9, 7, ARC[2], 2).seg(4, 18, 12, 14, ARC[2], 2).glow().orb(13, 6, 3.6, ARC).cut().orb(16, 13, 3.6, ARC).cut().dots(ARC[0], (3, 5), (8, 15), (18, 3), (9, 19)))
flat("holy_fire", "holy", lambda i: i.flame(11, 19, 6, GOLD).cut().cross(11, 14, 3, [(255, 255, 255)] * 2 + [GOLD[1]]))
flat("frost_nova", "ice", lambda i: i.flake(11, 11, 9).cut())
flat("fire_ring", "fire", lambda i: [i.flame(11 + math.cos(a) * 7, 10 + math.sin(a) * 4, 1.9).cut() for a in (4.71, 3.9, 5.5, 3.1, 6.3)] and i.man(11, 14, BONE).cut() and [i.flame(11 + math.cos(a) * 7, 14 + math.sin(a) * 4, 2.4).cut() for a in (2.5, 0.65, 1.57)])
flat("chain_lightning", "arcane", lambda i: i.bolt([(3, 3), (9, 6), (6, 11), (14, 10), (12, 15), (18, 18)], ICE).cut().orb(3, 3, 2, ARC).orb(18, 18, 2.4, ARC).cut().seg(14, 10, 18, 6, ICE[1]).dots(ICE[0], (19, 5)))
flat("chastise", "holy", lambda i: i.rays(14, 8, 4, 9, 12, GOLD[1], 15).glow().seg(3, 19, 12, 10, GOLD[2], 3).seg(3, 18, 11, 10, GOLD[0]).cut().star(14, 8, 6, [(255, 255, 240), GOLD[1]], 4))
flat("blink", "arcane", lambda i: i.man(5, 15, [ARC[3]] * 3, True).glow().man(10, 15, [ARC[2]] * 3, True).glow().man(16, 15, [(255, 255, 255), ICE[1]]).cut().dots(ARC[0], (3, 3), (8, 4), (12, 19), (19, 3), (4, 20)))
flat("mana_shield", "ice", lambda i: i.disc(11, 11, 9, (62, 116, 190)).disc(11, 11, 7.6, (34, 66, 122)).arc(11, 11, 7.6, 190, 260, ICE[0], 1).cut().drop(11, 13, 3.4, ICE))
flat("haste", "ice", lambda i: i.seg(1, 8, 6, 8, ICE[1]).seg(2, 12, 6, 12, ICE[0]).seg(1, 16, 6, 16, ICE[1]).glow().boot(9, 17, [ICE[1], ICE[2], ICE[0], ICE[3]]))
flat("swift_faith", "holy", lambda i: i.wing(10, 9, -1, [(255, 255, 255), GOLD[0], GOLD[1]], 9).cut().wing(12, 9, 1, [(255, 255, 255), GOLD[0], GOLD[1]], 9).cut().orb(11, 12, 2.4, GOLD))
flat("meteor", "fire", lambda i: i.poly([(14, 0), (21, 0), (21, 6), (12, 15), (5, 10)], FIRE[3]).poly([(16, 1), (20, 2), (12, 13), (7, 9)], FIRE[2]).poly([(17, 3), (12, 11), (9, 8)], FIRE[1]).glow().disc(8, 13, 5.4, STONE[2]).disc(7, 12, 3.8, STONE[1]).dots(STONE[0], (5, 10), (6, 10), (5, 11)).dots(STONE[3], (9, 14), (8, 11), (6, 15), (11, 12)).dots(FIRE[1], (10, 16), (12, 14)))
flat("blizzard", "ice", lambda i: i.cloud(11, 6, ICE).cut().flake(6, 14, 3).flake(15, 16, 3.4).cut().dots(ICE[0], (11, 12), (18, 11), (10, 19), (3, 19)))
flat("fire_pillar", "fire", lambda i: i.poly([(6, 20), (7, 1), (9, 3), (11, 0), (13, 3), (15, 1), (16, 20)], FIRE[2]).poly([(8, 20), (9, 5), (11, 2), (13, 6), (14, 20)], FIRE[1]).poly([(10, 20), (10, 9), (11, 6), (12, 9), (12, 20)], FIRE[0]).cut().flame(5, 20, 2.4).flame(17, 20, 2.4))
flat("wrath_of_heaven", "holy", lambda i: i.poly([(9, 0), (13, 0), (16, 17), (6, 17)], GOLD[1]).poly([(10, 0), (12, 0), (13, 17), (9, 17)], (255, 255, 240)).glow().disc(11, 17, 8, GOLD[2], 2.6).disc(11, 17, 5, GOLD[0], 1.5).cut().dots(GOLD[0], (4, 10), (17, 8), (18, 13), (5, 5)))
# ---- жрец
flat("holy_light", "holy", lambda i: i.rays(11, 11, 6, 10, 12, GOLD[1]).glow().orb(11, 11, 5.6, GOLD).cut().cross(11, 11, 3, [(255, 255, 255)] * 2 + [GREEN[1]]))
flat("flash_heal", "heal", lambda i: i.seg(1, 7, 5, 7, GREEN[1]).seg(1, 11, 4, 11, GREEN[0]).seg(1, 15, 5, 15, GREEN[1]).glow().cross(13, 11, 6, GREEN, 2))
flat("self_heal", "heal", lambda i: i.heart(11, 11, 7.5).cut().cross(11, 11, 3, [(255, 255, 255)] * 2 + [BONE[1]]))
flat("paladin_light", "heal", lambda i: i.rays(11, 9, 5, 10, 12, GOLD[1]).glow().heart(11, 10, 6, GOLD).cut().dots(GREEN[1], (4, 17), (18, 16)))
flat("smite", "holy", lambda i: i.poly([(1, 1), (5, 0), (17, 13), (13, 17)], GOLD[1]).poly([(2, 1), (4, 1), (16, 14), (14, 16)], (255, 255, 236)).glow().star(15, 15, 6.5, [(255, 255, 255), GOLD[1]], 6))
flat("barrier", "holy", lambda i: i.shield(11, 11, 7, 9, ICE, GOLD).cut().cross(11, 10, 4, [(255, 255, 255), GOLD[0], GOLD[1]]))
flat("blessing", "holy", lambda i: i.arc(11, 5, 6, 0, 360, GOLD[0], 1, 2.2).cut().sword(11, 16, -90, 13, [(255, 255, 255), GOLD[0], GOLD[1]]).cut().dots(GOLD[0], (4, 12), (4, 13), (18, 10), (18, 11), (5, 17), (17, 16)))
flat("aura_of_guard", "holy", lambda i: i.arc(11, 11, 10, 0, 360, GOLD[0], 0.4).arc(11, 11, 8, 30, 150, GOLD[1], 0.4).arc(11, 11, 8, 210, 330, GOLD[1], 0.4).glow().shield(11, 11, 5, 7, ICE, GOLD))
flat("renew", "heal", lambda i: i.seg(11, 20, 11, 9, GREEN[2], 2).leaf(11, 14, -150, 9).leaf(11, 12, -30, 9).cut().leaf(11, 10, -90, 8).cut().dots(GREEN[0], (4, 5), (17, 4), (18, 16), (4, 17)))
flat("heaven_light", "holy", lambda i: i.poly([(8, 0), (14, 0), (20, 16), (2, 16)], GOLD[2]).poly([(10, 0), (12, 0), (15, 16), (7, 16)], GOLD[1]).glow().cross(11, 9, 3, [(255, 255, 255)] * 2 + [GREEN[0]]).cut().cross(5, 16, 2, GREEN, 0).cross(17, 16, 2, GREEN, 0).cross(11, 18, 2, GREEN, 0))
# ---- следопыт
flat("power_shot", "nature", lambda i: i.disc(14, 8, 6.6, BONE[0]).disc(14, 8, 5, RED[1]).disc(14, 8, 3.2, BONE[0]).disc(14, 8, 1.4, RED[1]).cut().arrow(14, 8, -45, 14, fin=GREEN))
flat("snare_arrow", "nature", lambda i: i.arrow(11, 14, 90, 11, fin=GREEN).cut().arc(11, 14, 8, 0, 180, STEEL[1], 2, 4.5).cut().poly([(3, 14), (6, 14), (5, 9)], STEEL[0]).poly([(16, 14), (19, 14), (17, 9)], STEEL[0]).poly([(7, 17), (9, 18), (8, 13)], STEEL[0]).poly([(13, 18), (15, 17), (14, 13)], STEEL[0]))
flat("double_shot", "nature", lambda i: i.arrow(16, 3, -45, 14, fin=GREEN).cut().arrow(19, 9, -45, 14, fin=GREEN))
flat("volley", "nature", lambda i: i.arrow(11, 2, -90, 14, fin=GREEN).cut().arrow(4, 5, -112, 12, fin=GREEN).cut().arrow(18, 5, -68, 12, fin=GREEN))
flat("fan_of_arrows", "nature", lambda i: [i.arrow(*at(11, 21, a, r), a, 10, fin=GREEN).cut() for a, r in ((-160, 10), (-20, 10), (-125, 15), (-55, 15), (-90, 18))])
flat("piercing_shot", "nature", lambda i: i.poly([(10, 2), (14, 4), (14, 19), (10, 17)], STEEL[2]).poly([(10, 2), (12, 3), (12, 18), (10, 17)], STEEL[1]).cut().arrow(20, 10, 0, 16, GOLD, GREEN).cut().rays(13, 10, 3, 5, 6, GOLD[0], 30))
flat("bloodletting", "blood", lambda i: i.sword(6, 17, -50, 15, [RED[0], STEEL[1], RED[1]]).cut().drop(16, 11, 2).cut().drop(13, 18, 2).cut().drop(18, 18, 1.4))
flat("hunter_pace", "nature", lambda i: i.boot(9, 16, [(150, 176, 96), (104, 134, 66), (190, 206, 128), WOOD[3]]).cut().leaf(7, 18, 190, 6).leaf(8, 7, 215, 6).cut().seg(1, 11, 6, 11, GREEN[0]))
flat("camouflage", "nature", lambda i: i.disc(11, 11, 8, BONE[0], 4.4).disc(11, 11, 3.6, GREEN[2]).disc(11, 11, 1.6, INK).dots((255, 255, 255), (9, 9), (10, 9)).cut().leaf(1, 3, 12, 10).leaf(21, 5, 195, 10).leaf(0, 18, -8, 11).leaf(21, 17, 172, 10))
flat("battle_spirit", "ice", lambda i: i.poly([(4, 2), (8, 6), (13, 6), (17, 2), (18, 10), (15, 14), (12, 19), (9, 19), (6, 14), (3, 10)], ICE[1]).poly([(11, 6), (13, 6), (17, 2), (18, 10), (15, 14), (12, 19), (11, 19)], ICE[2]).poly([(5, 4), (7, 6), (6, 8)], ICE[3]).poly([(16, 4), (14, 6), (15, 8)], ICE[3]).poly([(6, 10), (9, 11), (7, 12)], INK).poly([(15, 10), (12, 11), (14, 12)], INK).disc(10.5, 17, 1.2, INK).dots(GOLD[0], (7, 11), (14, 11)))
flat("shadow_step", "shadow", lambda i: i.disc(4, 16, 2.6, SHADE[2]).disc(3, 11, 2, SHADE[2]).disc(8, 18, 2.4, SHADE[2]).disc(5, 7, 1.4, SHADE[2]).glow().boot(9, 16, [SHADE[1], SHADE[2], SHADE[0], SHADE[3]]).cut().dots(ARC[0], (3, 4), (18, 5), (6, 12)))
flat("arrow_rain", "nature", lambda i: [i.arrow(x, y, 90, n, fin=GREEN).cut() for x, y, n in ((4, 14, 10), (11, 20, 15), (18, 15, 11))])
flat("fire_volley", "fire", lambda i: [i.arrow(x, y, 90, n, fin=RED).cut().flame(x, y + 1, 2.6).cut() for x, y, n in ((4, 14, 10), (18, 15, 11), (11, 20, 15))])
flat("ice_rain", "ice", lambda i: [i.crystal(x, y, 105, n, 1.8).cut() for x, y, n in ((4, 11, 9), (15, 9, 8), (10, 16, 11), (18, 19, 9), (4, 20, 7))])
flat("deadly_poison", "nature", lambda i: i.skull(11, 9, [GREEN[0], GREEN[1], GREEN[2]]).cut().drop(5, 18, 1.8, GREEN).cut().drop(17, 19, 1.4, GREEN).cut().drop(11, 20, 1.2, GREEN))
# ---- разбойник
flat("dirty_trick", "shadow", lambda i: i.knife(7, 15, -45, 13, [GREEN[0], GREEN[1]]).cut().star(16, 5, 5, [(255, 255, 255), GREEN[0]], 4).cut().dots(GREEN[1], (5, 6), (12, 17), (17, 14)))
flat("hamstring_cut", "blood", lambda i: i.arc(3, 3, 15, 5, 85, RED[1], 3, taper=True).arc(3, 3, 15, 12, 78, RED[0], 1, taper=True).cut().knife(6, 7, 45, 10).cut().drop(17, 17, 1.6))
flat("pounce", "shadow", lambda i: i.disc(11, 14, 5, GOLD[1], 4).disc(10, 13, 3, GOLD[0], 2).disc(4, 9, 2, GOLD[1], 2.4).disc(8, 5, 2, GOLD[1], 2.6).disc(14, 5, 2, GOLD[1], 2.6).disc(18, 9, 2, GOLD[1], 2.4).dots(GOLD[0], (3, 8), (7, 4), (13, 4), (17, 8)))
flat("vanish", "shadow", lambda i: i.poly([(11, 2), (16, 6), (18, 14), (17, 20), (5, 20), (4, 14), (6, 6)], SHADE[1]).poly([(11, 2), (12, 2), (17, 8), (18, 14), (17, 20), (13, 20)], SHADE[2]).disc(11, 11, 4, INK, 5).dots(ARC[0], (9, 11), (10, 11), (13, 11), (14, 11)).cut().disc(3, 18, 3, SHADE[0]).disc(8, 20, 3, SHADE[0]).disc(15, 20, 3, SHADE[0]).disc(19, 17, 2.4, SHADE[0]))
flat("blade_fan", "shadow", lambda i: [i.knife(*at(11, 11, a, 4), a, 7).cut() for a in range(-90, 270, 72)])
flat("blade_whirl", "shadow", lambda i: [i.arc(*at(11, 11, a, 4), 6, a - 90, a + 60, STEEL[1], 2.6, taper=True).arc(*at(11, 11, a, 4), 6, a - 80, a + 50, STEEL[0], 1, taper=True).cut() for a in (30, 150, 270)] and i.orb(11, 11, 1.6, RED))
flat("assassinate", "blood", lambda i: i.heart(11, 14, 7).cut().sword(11, 6, 90, 14, STEEL, SHADE).cut().drop(6, 20, 1.2).drop(16, 20, 1.2))
flat("backstab", "shadow", lambda i: i.disc(8, 6, 3, SHADE[1]).poly([(3, 10), (13, 10), (14, 20), (2, 20)], SHADE[1]).poly([(8, 10), (13, 10), (14, 20), (8, 20)], SHADE[2]).cut().knife(17, 7, 135, 9).cut().star(10, 14, 3.6, [(255, 255, 255), RED[1]], 6))
# ---- паладин
flat("holy_strike", "holy", lambda i: i.arc(6, 15, 14, -90, 0, GOLD[2], 4, taper=True).glow().sword(6, 16, -45, 15, [(255, 255, 255), GOLD[0], GOLD[1]], w=1.5).cut().dots((255, 255, 255), (17, 11), (10, 3), (18, 14)))
flat("judgement", "holy", lambda i: i.ground(18, GOLD[1:] + [INK]).rays(11, 18, 4, 9, 14, GOLD[1]).glow().hammer(17, 2, 118, 13, GOLD, 5).cut())
flat("lay_hands", "heal", lambda i: i.rays(11, 11, 8, 11, 12, GOLD[1]).glow().poly([(6, 11), (15, 11), (15, 16), (13, 20), (9, 20), (6, 16)], BONE[1]).seg(7, 5, 7, 12, BONE[0], 2).seg(9, 3, 9, 12, BONE[0], 2).seg(12, 3, 12, 12, BONE[1], 2).seg(15, 5, 15, 12, BONE[1], 2).seg(4, 12, 7, 16, BONE[1], 2).seg(8, 6, 8, 11, BONE[2]).seg(13, 6, 13, 11, BONE[2]).cut().cross(11, 14, 2, GREEN, 0))
flat("light_for_all", "holy", lambda i: i.rays(11, 9, 5, 10, 12, GOLD[1]).glow().orb(11, 9, 4.6, GOLD).cut().heart(4, 17, 3).cut().heart(18, 17, 3).cut().heart(11, 18, 3))
flat("valor_aura", "holy", lambda i: i.arc(11, 17, 9, 0, 360, GOLD[1], 1, 3).rays(11, 9, 6, 10, 10, GOLD[2], 180).glow().sword(11, 15, -90, 13).cut().arc(11, 17, 9, 10, 170, GOLD[0], 1, 3))
flat("divine_shield", "holy", lambda i: i.rays(11, 11, 8, 11, 16, GOLD[0]).glow().shield(11, 11, 6, 8, GOLD, [(255, 255, 255), GOLD[0]]).cut().star(11, 10, 4, [(255, 255, 255)] * 2, 4))
flat("consecration", "holy", lambda i: i.disc(11, 15, 9, GOLD[1], 4.4).disc(11, 15, 7.4, GOLD[3], 3.2).seg(4, 15, 18, 15, GOLD[0]).seg(11, 12, 11, 18, GOLD[0]).cut().seg(4, 12, 4, 6, GOLD[1]).seg(8, 11, 8, 3, GOLD[0]).seg(14, 11, 14, 4, GOLD[0]).seg(18, 12, 18, 7, GOLD[1]).seg(11, 9, 11, 1, GOLD[1]).glow())
flat("wrath_of_gods", "arcane", lambda i: i.bolt([(3, 1), (6, 6), (3, 10), (5, 17)], GOLD).bolt([(18, 1), (16, 6), (19, 10), (17, 17)], GOLD).cut().hammer(11, 0, 90, 13, [(255, 255, 255), GOLD[0], GOLD[1]], 6))
# ---- вторая развилка
flat("wide", "steel", lambda i: i.arc(11, 21, 15, 215, 325, STEEL[1], 4, taper=True).arc(11, 21, 15, 222, 318, STEEL[0], 1).cut().poly([(1, 17), (5, 13), (5, 21)], GOLD[1]).seg(5, 17, 9, 17, GOLD[1], 2).poly([(20, 17), (16, 13), (16, 21)], GOLD[1]).seg(12, 17, 16, 17, GOLD[1], 2))
flat("echo", "arcane", lambda i: i.star(14, 14, 6.5, [ARC[1], ARC[2]], 6).cut().star(8, 8, 6.5, [(255, 255, 255), GOLD[1]], 6))
flat("split", "arcane", lambda i: i.seg(3, 11, 8, 11, ARC[1], 2).seg(8, 11, 15, 4, ARC[1]).seg(8, 11, 16, 11, ARC[1]).seg(8, 11, 15, 18, ARC[1]).cut().orb(17, 4, 2.4, ARC).orb(18, 11, 2.4, ARC).orb(17, 18, 2.4, ARC))
flat("blast", "fire", lambda i: i.star(11, 11, 10, [FIRE[2], FIRE[3]], 9).star(11, 11, 6.6, FIRE, 9))
flat("more", "arcane", lambda i: i.orb(6, 6, 3, ARC).orb(6, 15, 3, ARC).cut().orb(12, 11, 3, ARC).cut().cross(17, 5, 3, GREEN, 0).cut().cross(17, 17, 3, GREEN, 0))
flat("tight", "steel", lambda i: i.arrow(17, 9, 14, 13).cut().arrow(18, 11, 0, 14).cut().arrow(17, 13, -14, 13).cut().star(18, 11, 3, [(255, 255, 255), GOLD[1]], 6))
flat("shield", "heal", lambda i: i.shield(11, 11, 7, 8, GREEN, STEEL).cut().cross(11, 10, 3, [(255, 255, 255)] * 3))
flat("regen", "heal", lambda i: i.arc(11, 11, 9, -60, 210, GREEN[1], 2).poly([(13, 0), (18, 4), (12, 6)], GREEN[1]).cut().cross(11, 12, 4, [(255, 255, 255)] * 2 + [GREEN[0]]))
flat("burst", "holy", lambda i: i.arc(11, 13, 10, 0, 360, GOLD[2], 1, 6).arc(11, 13, 7, 0, 360, GOLD[1], 1.5, 4).glow().star(11, 12, 5, [(255, 255, 255), GOLD[0]], 6))
flat("mend", "heal", lambda i: i.heart(9, 12, 7).cut().cross(16, 6, 4, GREEN, 1))
flat("arrive", "steel", lambda i: i.ground(18).rays(11, 17, 3, 9, 12, GOLD[1]).glow().boot(7, 16))
flat("guard", "ice", lambda i: i.seg(1, 8, 5, 8, ICE[1]).seg(1, 12, 4, 12, ICE[0]).seg(1, 16, 5, 16, ICE[1]).glow().shield(13, 11, 6, 8, ICE))
# ---- чужие приёмы
SKY = [(212, 244, 255), (108, 134, 184), (72, 97, 154), (28, 47, 100)]
GLASS = [(223, 252, 244), (126, 208, 188), (58, 130, 136), (18, 51, 64)]
ROPE = [(238, 206, 150), (200, 154, 96), (146, 100, 62), (88, 58, 42)]


def own_golem(i):
    """Стоячие камни кольцом, в главном горит замочная скважина."""
    for x, y, h, k in ((3, 13, 8, 1), (18, 13, 8, -1)):
        i.poly([(x - 2, y), (x - 2, y - h + 2), (x - k, y - h), (x + 2, y - h + 1), (x + 2, y)], STONE[2]).seg(x - 1, y - h + 2, x - 1, y, STONE[1]).cut()
    i.poly([(6, 18), (6, 4), (9, 1), (13, 1), (16, 5), (16, 18)], STONE[1]).seg(16, 5, 16, 18, STONE[2]).seg(15, 5, 15, 18, STONE[2]).seg(6, 4, 9, 1, STONE[0]).seg(6, 5, 6, 12, STONE[0]).seg(9, 1, 12, 1, STONE[0]).cut()
    i.disc(11, 7, 3, FIRE[2]).poly([(10, 8), (12, 8), (14, 15), (8, 15)], FIRE[2]).dots(FIRE[1], (9, 5), (10, 4), (8, 14), (9, 11), (8, 6)).disc(11, 7, 1.6, INK).poly([(10, 8), (12, 8), (13, 14), (9, 14)], INK).glow()
    for x, y, h, k in ((2, 21, 6, 1), (19, 21, 6, -1), (8, 21, 3, 1), (14, 21, 3, -1)):
        i.poly([(x - 2, y), (x - 2, y - h + 1), (x - k, y - h), (x + 2, y - h + 1), (x + 2, y)], STONE[1]).seg(x + 2, y - h + 1, x + 2, y, STONE[2]).dots(STONE[0], (x - 2, y - h + 1), (x - 1, y - h + 1)).cut()


def own_ataman(i):
    """Кнут: петля, рукоять в оплётке и щёлкнувший конец с железным крюком."""
    path = [(12, 15), (7, 17), (3, 14), (3, 9), (7, 6), (12, 7), (15, 10)]
    tail = [(15, 10), (18, 9), (19, 6), (17, 4)]
    for run, w in ((path, 3), (tail, 2)):
        for a, b in zip(run, run[1:]):
            i.seg(*a, *b, ROPE[1], w)
    for a, b in zip(path + tail, (path + tail)[1:]):
        i.seg(a[0], a[1] - 1, b[0], b[1] - 1, ROPE[0])
    i.dots(ROPE[2], (3, 12), (4, 15), (8, 17), (5, 7), (10, 7), (14, 9), (3, 9), (18, 7)).cut()
    i.seg(11, 14, 19, 20, WOOD[3], 4).seg(12, 14, 19, 19, RED[2], 2).dots(RED[0], (12, 13), (15, 15), (18, 18)).cut().disc(19, 19, 1.6, GOLD[1]).dots(GOLD[0], (18, 18)).cut()
    i.seg(17, 4, 14, 4, STEEL[1], 2).seg(13, 4, 12, 2, STEEL[1]).seg(12, 2, 13, 1, STEEL[0]).seg(14, 3, 17, 3, STEEL[0]).cut()
    i.dots(GOLD[0], (9, 2), (8, 2), (10, 4), (9, 5), (12, 0), (15, 1), (16, 0)).glow()


def own_mirror(i):
    """Золотая рама с шипом, стекло треснуло, внутри чужая фигура."""
    i.poly([(11, 0), (13, 3), (9, 3)], GOLD[1]).disc(11, 12, 7.4, GOLD[2], 9).disc(11, 12, 6.8, GOLD[1], 8.4).arc(11, 12, 7.2, 180, 280, GOLD[0], 0.4, 8.8).cut()
    i.disc(11, 12, 5.2, INK, 7.2).disc(11, 12, 4.8, GLASS[3], 6.8).glow()
    i.disc(11, 8.5, 1.9, GLASS[1]).poly([(7, 13), (9, 11), (13, 11), (15, 13), (14, 18), (8, 18)], GLASS[1]).poly([(12, 11), (15, 13), (14, 18), (12, 18)], GLASS[2]).dots(GLASS[0], (10, 7), (10, 8), (8, 12), (8, 13), (9, 11), (9, 12)).dots(INK, (10, 9), (12, 9)).glow()
    i.seg(17, 9, 13, 13, INK).seg(13, 13, 15, 17, INK).seg(13, 13, 9, 15, INK).dots((255, 255, 255), (16, 9), (12, 13), (9, 14), (14, 16)).glow()
    i.poly([(16, 15), (20, 18), (17, 21)], GLASS[0]).cut().poly([(2, 18), (5, 16), (5, 21)], GLASS[1]).cut()


def own_choir(i):
    """Три свечи, пламя средней поёт раскрытым ртом."""
    for x, y in ((3, 13), (18, 13)):
        i.d.rectangle((x - 2, y, x + 2, 21), fill=BONE[1]); i.seg(x + 2, y, x + 2, 21, BONE[2]).seg(x + 1, y + 2, x + 1, 21, BONE[2]).dots(BONE[0], (x - 2, y), (x - 1, y), (x - 2, y + 1), (x - 2, y + 2), (x, y + 1)).cut()
        i.poly([(x - 1, y - 2), (x - 1, y - 4), (x, y - 7), (x + 1, y - 4), (x + 1, y - 2)], FIRE[1]).dots(FIRE[0], (x, y - 3), (x, y - 2)).cut()
    i.d.rectangle((8, 17, 13, 21), fill=BONE[1]); i.d.rectangle((12, 17, 13, 21), fill=BONE[2])
    i.seg(8, 17, 13, 17, BONE[0]).dots(BONE[0], (9, 18), (9, 19), (11, 18)).cut()
    i.poly([(6, 12), (7, 8), (9, 5), (9, 2), (11, 0), (11, 3), (14, 7), (15, 11), (14, 15), (7, 15)], FIRE[2])
    i.poly([(7, 12), (8, 8), (10, 5), (13, 8), (14, 11), (13, 14), (8, 14)], FIRE[1]).poly([(8, 12), (9, 8), (11, 7), (12, 9), (13, 12), (12, 13), (9, 13)], FIRE[0]).cut()
    i.dots(INK, (9, 9), (12, 9), (9, 8), (12, 8)); i.d.rectangle((10, 11, 11, 13), fill=RED[3]); i.glow()


def own_storm(i):
    """Одно распахнутое крыло птицы: белые концы перьев и рваный ветер из-под них."""
    for k, (x, y) in enumerate(((20, 5), (20, 9), (18, 12), (15, 15))):
        i.poly([(5, 9 + k), (x - 5, y - 2), (x, y), (x - 4, y + 2), (6, 12 + k)], SKY[1 if k < 2 else 2])
        i.poly([(x - 7, y - 1), (x - 5, y - 2), (x, y), (x - 4, y + 2), (x - 7, y + 2)], SKY[0]).seg(x - 6, y + 2, x - 2, y + 1, ICE[1]).cut()
    i.poly([(1, 13), (2, 8), (6, 4), (13, 2), (19, 1), (13, 6), (7, 9), (6, 14)], SKY[2]).poly([(3, 9), (6, 5), (13, 3), (16, 2), (12, 5), (6, 8)], SKY[1]).seg(4, 7, 7, 4, SKY[0]).cut()
    i.seg(1, 17, 9, 17, SKY[0]).dots(SKY[0], (10, 16), (10, 15), (9, 14), (8, 15)).seg(4, 20, 14, 20, SKY[0]).dots(SKY[0], (15, 19), (15, 18), (14, 18)).glow()


def own_severin(i):
    """Ковш литейщика: носик наклонён, металл льётся и растекается."""
    i.disc(9, 19, 8, FIRE[3], 2).disc(9, 19, 6.6, FIRE[2], 1.4).disc(8, 19, 4, FIRE[1], 0.8).cut()
    i.d.rectangle((5, 9, 7, 18), fill=FIRE[1]); i.seg(6, 9, 6, 18, FIRE[0]).cut()
    i.seg(14, 5, 21, 1, WOOD[1], 2).seg(14, 4, 20, 1, WOOD[0]).cut()
    i.poly([(3, 7), (13, 2), (17, 8), (15, 13), (10, 14), (7, 10)], STEEL[2]).poly([(12, 4), (13, 2), (17, 8), (15, 13), (11, 13), (14, 9)], STEEL[3]).seg(8, 10, 10, 12, STEEL[1])
    i.poly([(3, 7), (13, 2), (13, 4), (7, 9)], FIRE[1]).seg(4, 7, 12, 3, FIRE[0]).cut().dots(FIRE[1], (2, 14), (10, 16), (1, 16)).dots(FIRE[0], (3, 12)).glow()


flat("own_golem", "earth", own_golem)
flat("own_ataman", "blood", own_ataman)
flat("own_mirror", "shadow", own_mirror)
flat("own_choir", "heal", own_choir)
flat("own_storm", "steel", own_storm)
flat("own_severin", "fire", own_severin)


def main():
    names = list(I)
    sheet = Image.new("RGBA", (COLS * S, -(-len(names) // COLS) * S))
    for n, name in enumerate(names):
        sheet.paste(I[name], (n % COLS * S, n // COLS * S))
    sheet.save(OUT / "skills.png", optimize=True)
    (OUT / "skills.json").write_text(json.dumps({"size": S, "columns": COLS, "order": names}, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
    return sheet


if __name__ == "__main__":
    main()

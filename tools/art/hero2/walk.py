"""Шаг героя по циклу LPC (тот же рост ~46px и вид 3/4): 8 фаз, сбоку колено и локоть сгибаются,
таз ставится по опорной ноге (тело само проседает на касании). Спереди/сзади ноги из той же фазы:
нога, идущая вперёд, на экране ниже на пиксель (ближе к камере), задняя/поднятая — выше и короче."""
import math
from PIL import Image
from parts import PAL, FRONT, BACK, SIDE
import limbs

W, H = 32, 56
GROUND = 53           # нижний ряд контура ступни
SHIFT_Y = GROUND - 45  # части в parts.py нарисованы с землёй на y=45
FRONT_X = 6
DARK = {'P': 'p', 'p': 'q', 'K': 'k', 'k': 'n', 'L': 'l', 'l': 'm', 'S': 's', 's': 'z', 'V': 'v', 'v': 'u', 'H': 'h', 'h': 'j'}

# (бедро, голень) в градусах от вертикали, + вперёд; ближняя нога, дальняя = фаза + 4
WALK = [(26, 20), (16, 6), (0, -4), (-12, -18), (-22, -30), (-4, -42), (24, -24), (30, 12)]
TOE = {4}


def rgba(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


class Canvas:
    def __init__(self, pal):
        self.img = Image.new('RGBA', (W, H)); self.p = self.img.load(); self.pal = pal

    def row(self, x, y, r, dark=False):
        for i, ch in enumerate(r):
            if ch == '.': continue
            if dark: ch = DARK.get(ch, ch)
            X, Y = x + i, y
            if 0 <= X < W and 0 <= Y < H: self.p[X, Y] = rgba(self.pal[ch])

    def part(self, pt, dx=0, dy=0, dark=False, rows=None):
        (x0, y0), rr = pt
        for i, r in enumerate(rows or rr):
            self.row(x0 + dx, y0 + dy + i, r, dark)

    def stamps(self, st, dx=0, dy=0, dark=False):
        for x, y, r in st: self.row(x + dx, y + dy, r, dark)


def leg_geo(ph, scale=1.0):
    a, b = ph
    L1, L2 = 6.5 * scale, 10.5 * scale
    x = L1 * math.sin(math.radians(a)) + L2 * math.sin(math.radians(b))
    h = L1 * math.cos(math.radians(a)) + L2 * math.cos(math.radians(b))
    return x, h


def resample(rows, n):
    """Сжать/растянуть стопку рядов до n рядов, сохраняя первый и последний."""
    if n <= 1: return rows[:1]
    m = len(rows)
    return [rows[round(i * (m - 1) / (n - 1))] for i in range(n)]


def front_leg(rows, h, fwd, full_h):
    """Нога спереди: брючина+голенище ужимаются на высоту h, ступня (3 нижних ряда) целая."""
    body, foot = rows[:-3], rows[-3:]
    n = len(body) - round(full_h - h)
    return resample(body, max(4, n)), round(fwd * 0.25)


def overlays(c, look, view, layer, dy):
    for lay, (x, y), rows in look.over.get(view, []):
        if lay == layer:
            for i, r in enumerate(rows): c.row(x + FRONT_X, y + dy + i, r)


def frame(view, f, walking=True, look=None):
    from look import Look
    look = look or Look()
    c = Canvas(look.pal)
    sc = look.height
    full = leg_geo((0, 0), sc)[1]
    near = WALK[f] if walking else (0, 0)
    far = WALK[(f + 4) % 8] if walking else (0, 0)
    (xn, hn), (xf, hf) = leg_geo(near, sc), leg_geo(far, sc)
    hip_drop = round(full - max(hn, hf))
    grow = round(leg_geo((0, 0))[1] - full)        # короче ноги — ниже весь верх
    up = hip_drop + SHIFT_Y + grow                 # для ног (таз)
    top = up + look.short                          # для корпуса/головы/рук
    if view == 'side':
        S = look.S
        hip_y = 24 + up
        arm_n = -near[0] * 0.6; arm_f = -far[0] * 0.6
        overlays(c, look, 'side', 'back', top)
        sx = FRONT_X + 9 - look.sh
        c.stamps(limbs.arm(sx - 1, 15 + top, arm_f, arm_f + (18 if arm_f > 0 else 4)), dx=-1, dark=True)
        st, _ = limbs.leg(FRONT_X + 7, hip_y, *far, scale=sc, toe=walking and (f + 4) % 8 in TOE)
        c.stamps(st, dx=-1, dark=True)
        st, _ = limbs.leg(FRONT_X + 8, hip_y, *near, scale=sc, toe=walking and f in TOE)
        c.stamps(st)
        c.part(S['torso'], FRONT_X, top)
        overlays(c, look, 'side', 'under', top)
        c.part(S['head'], FRONT_X, top)
        overlays(c, look, 'side', 'over', top)
        c.stamps(limbs.arm(sx, 15 + top, arm_n, arm_n + (18 if arm_n > 0 else 4)))
        return c.img
    P = look.F if view == 'front' else look.B
    sign = 1 if view == 'front' else -1
    for key, (x, h) in (('leg_l', (xn, hn)), ('leg_r', (xf, hf))):
        (lx, ly), rows = P[key]
        t = ly + up
        bottom = GROUND - round((full - h) * 0.6) + round(x * sign * 0.15)
        body = resample(rows[:-3], max(3, bottom - 3 - t + 1))
        for i, r in enumerate(body + rows[-3:]):
            c.row(lx + FRONT_X, t + i, r)
    c.part(P['torso'], FRONT_X, top)
    if view == 'back': overlays(c, look, view, 'over', top) if look.race == 'felin' else None
    for key, x in (('arm_l', -xf), ('arm_r', -xn)):
        (ax, ay), rows = P[key]
        upper, lower = rows[:7 - look.short], rows[7 - look.short:]
        lower = resample(lower[:-2], max(3, len(lower) - 2 + round(x * 0.2 * sign))) + lower[-2:]
        for i, r in enumerate(upper + lower):
            c.row(ax + FRONT_X, ay + top + i, r)
    overlays(c, look, view, 'under', top)
    c.part(P['head'], FRONT_X, top)
    overlays(c, look, view, 'over', top)
    return c.img

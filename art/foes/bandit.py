"""Разбойники Западного тракта и их Атаман: лепка одним телом (sculpt.py), смотрят влево.

    python art/foes/bandit.py      # пишет листы в assets/custom/actors
"""
import math
from pathlib import Path

from bog import pen
from kit import NEW, sheet
from sculpt import Body, hexes, noise
from toad import boss_rows

OUT = Path(__file__).resolve().parents[2] / "assets/custom/actors"
MATS = {
    "skin": hexes("f0bd92 d0936c a56a52 774843 4d3138 26191f"),
    "coat": hexes("b07d50 875a3c 643f32 472d2b 2f2024 181218"),
    "hide": hexes("8f6a4c 6b4c3a 4e372f 382829 261c21 141015"),
    "red": hexes("e8675a c23f41 922f3b 672436 431b2d 220f1a"),
    "pants": hexes("77707a 57525f 403c4a 2e2b38 201e29 111017"),
    "boot": hexes("6e5244 4e3a34 38292a 281e22 1b151a 0e0b0f"),
    "door": hexes("c89c62 9f7547 775437 563b2e 3b2927 1c1416"),
    "iron": hexes("c6cbd0 959ca6 69707e 484d5c 313443 171823"),
    "steel": hexes("f4f6f2 c8d0d6 929eac 626d80 424a5e 1c2030"),
    "hood": hexes("8b9862 667348 4a5539 353e30 252c26 121716"),
    "fur": hexes("bfa684 96795c 6d5546 4d3c37 35292a 1a1417"),
    "mail": hexes("a4aab4 767d8b 555b6a 3c414f 292d39 14161f"),
    "gold": hexes("ffe08a e8b04a b87c34 80532c 543626 291a16"),
    "hair": hexes("7c5238 5a3a2c 402a25 2d1e1f 1f1619 100c0f"),
    "wine": hexes("a05a52 78393f 572a36 3d202d 291824 160d15"),
    "wolf": hexes("8d8a94 656270 474553 32303f 22212d 121119"),
    "rope": hexes("dcc08c b08f5e 80643f 5a4532 3d2f28 1d1615")}
INK, WHITE, LIP = (22, 16, 22), (250, 244, 228), (96, 44, 46)
mix = lambda a, b, k: tuple(u + (v - u) * k for u, v in zip(a, b))


class Man:
    """Коренастый человек. Сначала поза, потом части в общее тело."""

    def __init__(self, b, p, big=1.0, stoop=0.0):
        self.b, self.p, self.big = b, p, big
        w = p["walk"]
        a = [0.0] * 2 if w is None else [w * math.tau, (w + 0.5) * math.tau]
        self.dx = [0.0 if w is None else -math.cos(v) * 4.6 * big for v in a]
        self.dy = [0.0 if w is None else max(0.0, math.sin(v)) * 4.0 * big for v in a]
        self.bob = 0.0 if w is None else abs(math.sin(w * math.tau)) * 1.0
        self.lean = p["hit"] * 5 - p["coil"] * 3 - p["hurt"] * 4 + stoop + (1.5 if w is not None else 0)
        self.breath = 0.5 * p["breath"]
        self.down = 0.0

    def at(self, x, y, z):
        """Верх тела наклоняется вместе с замахом."""
        g = self.big
        k = max(0.0, y - 10) / 24
        return (x * g - self.lean * k, y * g + self.bob + (self.breath if y > 14 else 0) - self.down * min(1, y / 12), z * g)

    def legs(self, cloth="pants", boot="boot", wide=4.0):
        g, b = self.big, self.b
        for n, z in ((0, 1), (1, -1)):
            foot = (self.dx[n], 1.8 * g + self.dy[n], z * wide * 1.15 * g)
            knee = ((self.dx[n] * 0.5 - 1.6) * 1.0, 6.2 * g + self.dy[n] * 0.6 - self.down * 0.4, z * wide * 1.1 * g)
            b.limb([self.at(0.5, 12, z * wide * 0.8), knee], [4.0 * g, 3.4 * g], cloth, 2)
            b.limb([knee, foot], [3.3 * g, 2.9 * g], boot, 1.2)
            b.ell((foot[0] - 2.2 * g, foot[1] - 0.2, foot[2]), (4.3 * g, 2.1 * g, 2.8 * g), boot, 1.2)

    def arm(self, z, elbow, hand, sleeve, r=3.0):
        g, b = self.big, self.b
        b.limb([self.at(0.5, 22.5, z * 6.6), self.at(*elbow)], [r * 1.2 * g, r * g], sleeve, 2.2)
        b.limb([self.at(*elbow), self.at(*hand)], [r * g, r * 0.78 * g], sleeve, 1.6)
        b.ell(self.at(*hand), (2.6 * g,) * 3, "skin", 0.8)

    def face(self, put, z=2.7, y=32.0, x=-6.4, brow=True):
        """Глаза точками: белок, зрачок к носу, брови сдвинуты."""
        shut = self.p["blink"] or self.p["fall"] > 0.4 or self.p["hurt"] == 1
        for side in (-1, 1):
            u, v, _ = self.b.spot(self.at(x, y, side * z + 0.4))
            if shut:
                put(INK, (u - 1, v), (u, v), (u + 1, v))
                continue
            put(WHITE, (u, v), (u + 1, v))
            put(INK, (u if side > 0 else u + 1, v), (u if side > 0 else u + 1, v + 1))
            if brow:
                put(INK, (u - 1, v - (1 if side > 0 else 2)), (u, v - 1 - (side < 0)), (u + 1, v - (2 if side > 0 else 1)))


def fall(b, p):
    """Падение: ноги подкосились, тело оседает и валится назад."""
    k = p["fall"]
    b.squash = 1 - 0.62 * k
    b.shift += 5 * k


# ---------- щит из двери повозки, 48 на 48
def shield(d, p):
    row, c, h = p["row"], p["coil"], p["hit"]
    b = Body(48, 48, 45, 25, yaw=44, pitch=15)
    b.base = 2
    m = Man(b, p)
    fall(b, p)
    if row == 1:
        m.lean = h * 8 - c * 4
    m.legs()
    b.ell(m.at(0.5, 13, 0), (6.2, 4.4, 7.0), "coat", 2)
    b.ell(m.at(0, 19.5, 0), (6.8, 7.4, 8.4), "coat", 3)
    b.ell(m.at(-0.4, 12.6, 0), (6.7, 1.5, 7.5), "hide", 0.6)               # ремень
    b.ell(m.at(0, 25.5, 0), (4.6, 2.6, 5.0), "red", 1.4)                     # платок на шее
    b.ell(m.at(-1, 31, 0), (6.7, 7.0, 6.7), "skin", 1)
    b.ell(m.at(-2.6, 28.0, 0), (5.7, 3.7, 5.9), "red", 0.6)                 # и на лице
    b.ell(m.at(0.9, 34.4, 0), (7.1, 4.4, 7.1), "hair", 0.8)
    b.ell(m.at(-0.4, 35.0, 0), (7.4, 1.7, 7.4), "red", 0.6)                 # повязка
    b.limb([m.at(6.4, 34.8, 2), m.at(9.6, 32.6 + math.sin(p["i"] * 1.6), 3)], [1.5, 0.8], "red", 1)
    # дубина в дальней руке
    swing = m.dx[0] * 0.6
    hand, tip = (-2 + swing, 15.5, -11.0), (-5.5 + swing, 26.5, -12.5)
    if row == 0:
        hand = mix(mix(hand, (4, 34, -9), c), (-14, 15, -5), h)
        tip = mix(mix(tip, (10, 45, -8), c), (-26, 9, -3), h)
    m.arm(-1, mix((3, 18, -10.5), (3, 28, -10), max(c, h * 0.4) if row == 0 else 0), hand, "coat")
    b.limb([m.at(*hand), m.at(*tip)], [1.5, 3.0], "hide", 0.6)
    b.ell(m.at(*tip), (3.2, 3.2, 3.2), "hide", 1)
    b.ell(m.at(*mix(hand, tip, 0.72)), (3.2, 1.0, 3.2), "iron", 0.4)
    # дверь на ближней руке
    up = (7.0 * max(c, h) if row == 2 else 0)
    push = (h * 8 - c * 3) if row == 1 else (-2 * c if row == 0 else 0)
    at = (-9.5 - push * 0.9, 14.5 + up + 1.0 * p["breath"] - p["fall"] * 4, 7.5)
    m.arm(1, (-3 - push * 0.4, 18 + up * 0.4, 10), (at[0] + 2.0, at[1] + 1, at[2]), "coat")
    turn = 34
    a = math.radians(turn)
    front, side = (-math.cos(a), 0, math.sin(a)), (math.sin(a), 0, math.cos(a))
    b.slab(m.at(*at), (1.2, 10.4, 6.6), "door", 0.3, yaw=-turn)
    for dy in (-6.5, 6.5):
        q = tuple(at[i] + front[i] * 1.2 for i in range(3))
        b.slab(m.at(q[0], q[1] + dy, q[2]), (0.8, 1.1, 6.9), "iron", 0.2, yaw=-turn)
    q = tuple(at[i] + front[i] * 1.6 - side[i] * 0.2 for i in range(3))
    b.ell(m.at(*q), (1.8, 2.0, 2.0), "iron", 0.3)                              # дверное кольцо

    d.a[:] = b.shade(MATS, None, {"red": -0.02})
    put = pen(d, b)
    for off in (-2.3, 2.3):                                                   # щели между досками
        for y in range(-9, 10):
            q = tuple(at[i] + front[i] * 1.3 + side[i] * off for i in range(3))
            u, v, _ = b.spot(m.at(q[0], q[1] + y, q[2]))
            put(MATS["door"][3], (u, v), need=("door",))
    m.face(put)


# ---------- лук, капюшон, колчан, 48 на 48
def bow(d, p):
    row, c, h = p["row"], p["coil"], p["hit"]
    b = Body(48, 48, 45, 25, yaw=40, pitch=15)
    b.base = 2
    m = Man(b, p, 0.97)
    fall(b, p)
    if row == 2:
        m.down = 6 * max(c, h)
        m.lean = 5 * max(c, h)
    m.legs("hide", "boot", 3.4)
    b.ell(m.at(0.4, 13, 0), (4.9, 4.4, 5.8), "hood", 2)
    b.ell(m.at(0, 19.6, 0), (5.2, 7.2, 6.6), "hood", 3)
    b.ell(m.at(-0.2, 13.0, 0), (5.5, 1.3, 6.3), "hide", 0.5)
    b.limb([m.at(5.5, 10, 5), m.at(8.6, 19.5, 5.5)], [2.4, 2.8], "hide", 0.8)       # колчан
    for n, z in enumerate((4.2, 5.6, 6.8)):
        b.limb([m.at(8.8, 20, z), m.at(9.9 + n * 0.3, 24.5, z)], [0.6, 1.0], "red" if n % 2 == 0 else "rope", 0.2)
    b.ell(m.at(0, 25.2, 0), (5.6, 3.0, 6.0), "red", 1.6)
    b.ell(m.at(-1.2, 31, 0), (6.0, 6.4, 6.0), "skin", 1)
    b.ell(m.at(-2.8, 28.4, 0), (5.1, 3.4, 5.3), "red", 0.6)
    b.ell(m.at(1.9, 32.8, 0), (7.0, 7.4, 7.1), "hood", 0.8)
    b.ell(m.at(-1.6, 36.2, 0), (5.4, 2.4, 5.8), "hood", 1.5)                    # козырёк капюшона
    b.limb([m.at(4.5, 37.5, 0), m.at(9.6, 36.2, 0)], [3.6, 1.0], "hood", 3)          # хвост капюшона
    # лук в ближней вытянутой руке, тянет дальняя
    aim = max(c, h) if row < 2 else 0.0
    rise = 7 * aim if row == 1 else 0
    swing = m.dx[1] * 0.5
    grip = mix((-9 + swing, 16.5, 11.5), (-13.5, 23.5 + rise, 5.5), aim)
    m.arm(1, mix((-1, 17, 9.5), (-7, 22.5 + rise * 0.5, 7.5), aim), grip, "hood", 2.5)
    pull = mix((-3, 15, -8.5), mix((-9, 23.5 + rise * 0.6, 1.0), (0.5, 24.5 + rise * 0.3, 3.0), c if not h else 0.2), aim)
    if row == 2:
        pull = mix(pull, (-12, 4, -2), max(c, h))
    m.arm(-1, mix((3, 17.5, -8.5), (3.5, 23, -8.5), aim), pull, "hood", 2.5)
    bend = 1.0 + 2.4 * (c if row < 2 else 0)
    limb = [(grip[0] + 2.6 + bend, grip[1] + 11.5, grip[2]), (grip[0] - 0.8, grip[1] + 6, grip[2]), grip, (grip[0] - 0.8, grip[1] - 6, grip[2]), (grip[0] + 2.6 + bend, grip[1] - 11.5, grip[2])]
    b.limb([m.at(*q) for q in limb], [0.8, 1.25, 1.5, 1.25, 0.8], "door", 0.4)
    if row == 2 and (c > 0.6 or h):                                            # капкан
        for z in (-4, 0, 4):
            b.limb([(-17, 1, z), (-17 + (2 if z else 0), 4, z)], [1.2, 0.5], "steel", 0.4)
        b.limb([(-17, 0.8, -5), (-17, 0.8, 5)], [1.3, 1.3], "iron", 0.4)
    d.a[:] = b.shade(MATS)
    put = pen(d, b)
    top, low, mid = (b.spot(m.at(*q))[:2] for q in (limb[0], limb[-1], pull if aim > 0.2 and c else mix(limb[0], limb[-1], 0.5)))
    for a, e in ((top, mid), (mid, low)):                                       # тетива
        n = max(2, int(max(abs(a[0] - e[0]), abs(a[1] - e[1]))))
        put(MATS["rope"][0], *[mix(a, e, k / n) for k in range(n + 1) if not (0.2 < k / n < 0.8 and aim < 0.2 and k % 2)])
    if aim > 0.2 and c and p["fall"] == 0:
        a, e = mid, b.spot(m.at(grip[0] - 6, grip[1] + 0.6 + rise * 0.3, grip[2]))[:2]
        n = int(max(abs(a[0] - e[0]), 2))
        put(MATS["door"][0], *[mix(a, e, k / n) for k in range(n + 1)])
        put(WHITE, e, (e[0] - 1, e[1]))
    m.face(put, 2.3, 32.0, -6.0)


# ---------- Атаман, 96 на 84: шуба поверх кольчуги, усы, сабля и кнут
BW, BH = 96, 84
def ataman(d, p):
    row, c, h, back, roar = p["row"], p["coil"], p["hit"], p["back"], p["special"]
    b = Body(BW, BH, 79, 50, yaw=42, pitch=15)
    b.base = 3
    g = 1.62
    m = Man(b, p, g, 1.0)
    fall(b, p)
    b.shift += p["hurt"] * 2
    m.lean = (h * 8 - c * 5) if row != 2 else -3 * max(c, h)
    m.lean += 1 - p["hurt"] * 6
    if row == 3:
        m.down = 9 * c
        b.lift = 9 * h * (0 if back else 1)
    m.legs("pants", "boot", 4.4)
    sway = 0.0 if p["walk"] is None else math.sin(p["walk"] * math.tau) * 1.6
    # шуба: широкая книзу, распахнута спереди
    b.ell(m.at(0.6, 12.5, 0), (7.0 * g, 6.4 * g, 8.6 * g), "wine", 5)
    b.ell(m.at(1.6 + sway * 0.3, 7.6, 0), (7.0 * g, 4.2 * g, 8.8 * g), "wine", 4)
    b.ell(m.at(0.2, 19.8, 0), (7.4 * g, 7.0 * g, 9.4 * g), "wine", 5)
    b.ell(m.at(-3.6, 16, 0.6), (5.2 * g, 8.2 * g, 4.6 * g), "mail", 1.0)
    b.ell(m.at(-3.9, 12.6, 0.6), (5.4 * g, 1.5 * g, 5.0 * g), "hide", 0.5)
    b.ell(m.at(-8.9, 12.6, 0.8), (1.2 * g, 1.7 * g, 1.7 * g), "gold", 0.4)           # пряжка
    for z in (-5.2, 6.4):                                                         # меховая опушка полы
        b.limb([m.at(-4.6, 23.5, z * 0.8), m.at(-6.9, 15, z), m.at(-6.2 + sway * 0.2, 5.6, z * 1.12)], [2.3 * g, 1.9 * g, 2.1 * g], "fur", 2.2)
    hem = [m.at(1.6 + math.cos(a) * -7.2, 4.8, math.sin(a) * 8.8) for a in [v * math.pi / 5 - 0.5 for v in range(8)]]
    b.limb(hem, [1.9 * g] * 8, "fur", 1.5)
    b.ell(m.at(0.4, 25.0, 0), (7.0 * g, 3.3 * g, 8.6 * g), "fur", 2)                 # воротник
    for n, (x, z) in enumerate(((-6.4, -3.4), (-5.4, 9.2), (-2.0, 10.2))):            # чужие кошели
        b.ell(m.at(x, 9.8 + math.sin(p["i"] + n) * 0.3, z), (1.8 * g, 2.2 * g, 1.8 * g), ("rope", "red", "hood")[n], 0.6)
    # голова: шапка с мехом, усы вразлёт
    b.ell(m.at(-2.6, 31.2, 0), (5.6 * g, 6.0 * g, 5.6 * g), "skin", 1)
    b.ell(m.at(-8.2, 30.3, 0.3), (1.7 * g, 1.5 * g, 1.5 * g), "skin", 1.2)              # нос
    b.ell(m.at(1.2, 30.6, 0), (4.8 * g, 5.0 * g, 5.8 * g), "hair", 1)
    b.ell(m.at(-1.4, 36.6, 0), (6.5 * g, 2.6 * g, 6.6 * g), "wolf", 1.6)               # папаха, шире кверху
    b.ell(m.at(-0.2, 40.0, 0), (7.1 * g, 3.6 * g, 7.2 * g), "wolf", 2.4)
    b.ell(m.at(0.4, 43.0, 0), (4.8 * g, 1.2 * g, 4.9 * g), "red", 0.6)
    b.ell(m.at(-7.6, 38.4, 0.6), (0.9 * g, 1.5 * g, 1.5 * g), "gold", 0.4)              # монета на папахе
    flick = 0.8 * h
    for z in (-1, 1):
        b.limb([m.at(-8.0, 28.4, z * 1.0), m.at(-7.4, 27.4, z * 4.4), m.at(-6.4, 28.9 + flick, z * 7.4)], [1.5 * g, 1.3 * g, 0.55 * g], "hair", 0.8)
    b.ell(m.at(-7.0, 25.8, 0), (1.6 * g, 1.4 * g, 2.0 * g), "hair", 1)                  # бородка
    # сабля в ближней руке
    swing = m.dx[1] * 0.35
    hand, tip = (-5.5 + swing, 17.5, 14.5), (8 + swing * 0.5, 35.5, 14)
    if row == 0:
        hand, tip = mix(mix(hand, (3, 32, 12), c), (-15, 14, 7), h), mix(mix(tip, (17, 44, 9), c), (-36, 7, 4), h)
    if row == 3:
        hand, tip = mix(mix(hand, (4, 30, 11), c), (-14, 18, 9), h), mix(mix(tip, (15, 45, 7), c), (-35, 9, 8), h)
    m.arm(1, mix((0, 17.5, 13), (2.5, 26, 13.5), max(c, 0.5 * h) if row in (0, 3) else 0), hand, "wine", 3.6)
    b.ell(m.at(*mix(hand, (1.5, 19, 13), 0.24)), (2.7 * g, 2.5 * g, 2.7 * g), "fur", 1)     # манжета
    mid = mix(hand, tip, 0.55)
    arc = 2.4 if row in (0, 3) and h else 2.0
    b.limb([m.at(*hand), m.at(mid[0] + (1.8 if not (row in (0, 3) and h) else -1.0), mid[1] - arc, mid[2]), m.at(*tip)], [1.0 * g, 1.5 * g, 0.6 * g], "steel", 0.4)
    b.ell(m.at(*mix(hand, tip, 0.13)), (1.9 * g, 1.9 * g, 1.9 * g), "gold", 0.4)
    # кнут в дальней
    fist = (-4 - swing, 15, -11.5)
    if row == 1:
        fist = mix(mix(fist, (5, 33, -10), c), (-14, 23, -8), h)
    if row == 2:
        fist = mix(fist, (-8.5, 28.2, -4.6), max(c, h))                             # пальцы у рта: свист
    m.arm(-1, mix((3, 18, -12.5), (1, 27, -13), max(c, h) if row in (1, 2) else 0), fist, "wine", 3.5)
    if row != 2 or not max(c, h) > 0.5:
        b.limb([m.at(*fist), m.at(fist[0] - 1.5, fist[1] + 4.2, fist[2])], [1.1 * g, 1.0 * g], "hide", 0.6)
    d.a[:] = b.shade(MATS, lambda name, q, n, w: coat_tint(name, w, n))
    put = pen(d, b)
    whip(b, m, put, fist, p)
    for y in range(BH):                                                           # звенья кольчуги
        for x in range(BW):
            if b.names[y, x] == "mail" and (x + (y // 2) % 2 * 2) % 4 == 0 and y % 2 == 0:
                put(MATS["mail"][3], (x, y))
    boss_face(b, m, put, p, roar)


def coat_tint(name, w, n):
    """Опушка лохматая: по меху бегут тёмные пряди."""
    name = name.copy()
    name[(name == "fur") & (noise(w * 1.7, 2.0) > 0.52)] = "hide"
    return name


def whip(b, m, put, fist, p):
    """Кнут рисуется одной живой линией: висит кольцами, в замахе летит назад, в ударе вперёд."""
    row, c, h = p["row"], p["coil"], p["hit"]
    u, v, _ = b.spot(m.at(fist[0] - 1.5, fist[1] + 4.6, fist[2]))
    if p["fall"] > 0.3 or (row == 2 and max(c, h) > 0.5):
        return
    pts = []
    if row == 1 and (c or h):
        way, long = (1, 26 * c) if c else (-1, 40 * h)
        for k in range(int(long) + 1):
            s = k / max(1, long)
            pts.append((u + way * k * (0.75 if c else 1), v - (math.sin(s * 3.0) * 9 * c if c else math.sin(s * 5 + p["i"]) * 3 * (1 - s) - s * 5)))
    else:
        for k in range(34):
            a = k / 33 * math.tau * 1.55 + 1.4
            pts.append((u - 2 + math.cos(a) * (4.4 - k * 0.03), v + 8 + math.sin(a) * 6.4 + math.sin(p["i"] * 1.2) * 0.4))
    for x, y in pts:
        put(MATS["rope"][5], (x, y + 1), (x + 1, y))
    for n, (x, y) in enumerate(pts):
        put(MATS["rope"][1 if n % 4 else 0], (x, y))


def boss_face(b, m, put, p, roar):
    shut = p["blink"] or p["fall"] > 0.4 or p["hurt"] == 1
    for side in (-1, 1):
        u, v, _ = b.spot(m.at(-7.6, 32.4, side * 2.7 + 0.3))
        out = 1 if side > 0 else -1
        if shut:
            put(INK, *[(u + k, v) for k in (-1, 0, 1)])
        else:
            put(WHITE, (u - 1, v), (u, v), (u + 1, v), (u, v + 1))
            put(INK, (u - out, v), (u - out, v + 1), (u - 1, v - 1), (u, v - 1), (u + 1, v - 1))
        for k in range(-2, 4):                                                    # густые брови к носу
            put(MATS["hair"][3], (u + k * out, v - 2 - max(0, k) * 0.5), (u + k * out, v - 3 - max(0, k) * 0.5))
    u, v, _ = b.spot(m.at(-8.6, 26.9, 0.5))
    if roar or p["hit"] > 0.6 and p["row"] != 2:
        put(LIP, *[(u + x, v + y) for x in range(-2, 3) for y in range(0, 3)])
        put(WHITE, *[(u + x, v) for x in range(-1, 3)])
    x, y, _ = b.spot(m.at(-6.4, 30.4, 4.2))                                         # шрам через щёку
    if not shut:
        put(MATS["skin"][0], (x, y - 1), (x + 1, y), (x + 1, y + 1))


if __name__ == "__main__":
    for name, draw, w, h, rows in (("shield_bandit", shield, 48, 48, NEW), ("bow_bandit", bow, 48, 48, NEW), ("boss_ataman", ataman, BW, BH, boss_rows())):
        sheet(draw, w, h, rows).save(OUT / (name + ".png"))

"""Позы на 86 столбцов и три ракурса. Удар: замах держим, рез быстрый, проводка с весом, возврат.
0-1 стойка, 2-9 ходьба, 10-17 бег, 18-23 рез сверху, 24-29 тяжёлый удар, 30-35 укол и выстрел,
36-37 работа, 38-39 урон, 40-41 блок, 42-47 обратный рез, 48-65 три концовки: укол, подъём, обвал.
Умения: 66-71 заклинание (у лучника выстрел в небо), 72-77 клич, 78-83 прыжок с ударом о землю, 84-85 вращение."""
import math

DOWN, UP, SIDE = 0, 1, 2
COLS = 86
# рука с оружием, свободная рука (от точки между плечами), угол оружия
REST = {DOWN: ((-8, 7), (7, 7), 128), UP: ((7, 7), (-8, 7), 52), SIDE: ((2, 8), (3, 7), 38)}


def pose(row, **kw):
    main, off, ang = REST[row]
    p = {"bob": 0, "lean": 0, "head": (0, 0), "feet": ((0, 0), (0, 0)), "main": main, "off": off, "ang": ang,
         "front": row != UP, "trail": None, "shut": False, "lag": 0}
    p.update(kw)
    return p


def gait(row, i, run):
    a = i / 8 * math.tau
    main, off, ang = REST[row]
    reach, lift = (6, 4) if run else (4, 2)
    feet = []
    for s in (0, math.pi):
        fwd, up = math.cos(a + s), max(0.0, -math.sin(a + s))
        feet.append((round(fwd * reach), -round(up * lift)) if row == SIDE
                    else (0, round((fwd if row == DOWN else -fwd) * (1.5 if run else 1)) - round(up * (lift - (0 if run else 0)))))
    swing = math.cos(a)
    bob = -1 if abs(swing) < 0.8 else 0
    if run and abs(swing) < 0.3:
        bob = -2
    k = 3 if run else 2
    if row == SIDE:                                                  # ближняя рука против ближней ноги
        main = (main[0] - round(swing * k), main[1] - (2 if run else 0))
        off = (off[0] + round(swing * k), off[1] - (2 if run else 0))
    else:
        s = 1 if row == DOWN else -1
        main = (main[0], main[1] - round(max(0, swing * s) * k * 0.7))
        off = (off[0], off[1] - round(max(0, -swing * s) * k * 0.7))
    return pose(row, bob=bob, lean=(2 if run else 1) if row == SIDE else 0, feet=tuple(feet), main=main, off=off,
                ang=ang + round(swing * 6), lag=1 if bob < 0 else 0)


WIDE = {DOWN: ((-1, 0), (2, 0)), UP: ((-1, 0), (2, 0)), SIDE: ((4, 0), (-4, 0))}
LUNGE = {DOWN: ((-1, 1), (2, -1)), UP: ((-2, 0), (1, -1)), SIDE: ((7, 0), (-5, 0))}

# (рука, угол, след от-до, наклон, подсед, свободная рука)
ATTACK = {
    SIDE: {
        "slash": [((-1, 0), -95, None, 0, 0, (5, 5)), ((-5, -2), -150, None, -1, 1, (6, 4)), ((7, 0), -25, (-150, -25), 2, 1, (-1, 6)),
                  ((7, 4), 45, (-70, 45), 3, 1, (-3, 6)), ((5, 7), 72, (10, 72), 2, 1, (-3, 6)), ((3, 8), 50, None, 1, 0, (1, 7))],
        "back": [((2, 8), 80, None, 1, 0, (2, 6)), ((-5, 6), 140, None, -1, 1, (5, 5)), ((6, 6), 35, (150, 35), 2, 1, (-1, 6)),
                 ((8, 0), -35, (75, -35), 3, 0, (-3, 6)), ((5, -3), -72, (0, -72), 2, 0, (-3, 6)), ((3, 3), -20, None, 1, 0, (1, 7))],
        "chop": [((-1, -2), -90, None, 0, 0, (4, 4)), ((-4, -5), -128, None, -2, 0, (2, -1)), ((-3, -6), -122, None, -1, -1, (3, -1)),
                 ((8, 2), 18, (-120, 18), 3, 2, (4, 4)), ((8, 6), 48, (-10, 48), 3, 2, (3, 6)), ((4, 7), 42, None, 1, 1, (3, 7))],
        "stab": [((-2, 4), 5, None, 0, 0, (4, 4)), ((-6, 3), 0, None, -1, 1, (6, 3)), ((5, 2), 0, None, 2, 1, (0, 5)),
                 ((10, 2), 0, (0, 0), 3, 1, (-4, 5)), ((9, 3), 4, None, 3, 1, (-4, 5)), ((3, 6), 24, None, 1, 0, (1, 7))],
    },
    DOWN: {
        "slash": [((-9, 2), 200, None, 0, 0, (6, 5)), ((-9, -3), 232, None, 0, 0, (6, 4)), ((-6, 7), 128, (232, 128), 0, 1, (7, 5)),
                  ((1, 9), 62, (170, 62), 1, 2, (8, 6)), ((5, 7), 28, (90, 28), 1, 1, (8, 6)), ((-3, 8), 95, None, 0, 0, (7, 7))],
        "back": [((-3, 8), 80, None, 0, 0, (7, 6)), ((4, 6), 20, None, 1, 1, (8, 5)), ((1, 9), 80, (10, 80), 0, 2, (7, 5)),
                 ((-7, 7), 150, (55, 150), -1, 1, (7, 5)), ((-10, 2), 196, (130, 196), -1, 0, (7, 6)), ((-9, 6), 150, None, 0, 0, (7, 7))],
        "chop": [((-8, -2), 262, None, 0, 0, (6, 3)), ((-7, -7), 278, None, 0, -1, (3, -4)), ((-7, -8), 274, None, 0, -1, (3, -5)),
                 ((-4, 8), 96, (262, 96), 0, 2, (3, 7)), ((-3, 9), 88, (150, 88), 0, 2, (3, 8)), ((-6, 8), 112, None, 0, 1, (6, 7))],
        "stab": [((-8, 3), 110, None, 0, 0, (6, 5)), ((-8, 0), 100, None, 0, -1, (6, 3)), ((-5, 7), 90, None, 0, 1, (7, 5)),
                 ((-3, 11), 88, (88, 88), 0, 2, (7, 5)), ((-3, 10), 90, None, 0, 2, (7, 5)), ((-6, 8), 112, None, 0, 0, (7, 7))],
    },
    UP: {
        "slash": [((8, 3), 20, None, 0, 0, (-7, 5)), ((9, 3), 40, None, 0, 1, (-7, 4)), ((7, -3), -45, (40, -45), 0, 0, (-8, 5)),
                  ((0, -7), -112, (0, -112), -1, -1, (-8, 6)), ((-6, -4), -150, (-80, -150), -1, 0, (-8, 6)), ((5, 5), -20, None, 0, 0, (-8, 7))],
        "back": [((4, -2), -100, None, 0, 0, (-8, 6)), ((-6, -3), -158, None, -1, 0, (-7, 4)), ((0, -8), -100, (-160, -100), 0, -1, (-8, 5)),
                 ((7, -4), -38, (-125, -38), 1, 0, (-8, 5)), ((9, 2), 16, (-60, 16), 1, 0, (-8, 6)), ((8, 6), 40, None, 0, 0, (-8, 7))],
        "chop": [((7, -1), -70, None, 0, 0, (-6, 4)), ((7, -4), -45, None, 0, 1, (-3, -1)), ((7, -4), -40, None, 0, 1, (-3, -1)),
                 ((2, -9), -92, (-30, -92), 0, -1, (-4, -3)), ((2, -8), -96, (-60, -96), 0, -1, (-4, -2)), ((6, 4), -50, None, 0, 0, (-7, 6))],
        "stab": [((7, 4), -70, None, 0, 0, (-6, 5)), ((7, 6), -82, None, 0, 1, (-6, 3)), ((5, -2), -90, None, 0, 0, (-7, 5)),
                 ((3, -9), -90, (-90, -90), 0, -1, (-7, 5)), ((3, -8), -90, None, 0, -1, (-7, 5)), ((6, 4), -60, None, 0, 0, (-7, 7))],
    }}
FRONT_ARMS = {SIDE: (2, 7), DOWN: (0, 8), UP: (0, 6)}
AIM = {SIDE: 0, DOWN: 90, UP: -90}


# Умения: (рука, угол, след, наклон, подсед, свободная рука). Прыжок поднимает фигуру уже в игре.
SKILL = {
    SIDE: {
        "cast": [((3, 6), -55, None, 0, 1, (5, 6)), ((-1, 5), -70, None, -1, 2, (2, 5)), ((4, -4), -95, None, 0, -1, (7, -3)),
                 ((9, 0), -22, None, 3, 1, (10, 3)), ((9, 1), -18, None, 3, 1, (9, 3)), ((3, 6), 20, None, 1, 0, (3, 7))],
        "roar": [((2, 5), -20, None, 1, 2, (5, 5)), ((3, 6), -10, None, 2, 3, (5, 6)), ((-6, -5), -118, None, -1, -1, (8, -4)),
                 ((-7, -5), -124, None, -2, -1, (9, -4)), ((-6, -4), -116, None, -1, 0, (8, -3)), ((0, 6), 10, None, 0, 0, (3, 7))],
        "slam": [((-4, 4), -160, None, -1, 3, (4, 5)), ((-3, -7), -118, None, -1, 0, (3, -6)), ((2, -8), -84, None, 1, 0, (5, -6)),
                 ((8, 6), 48, (-110, 48), 3, 4, (4, 6)), ((8, 7), 54, None, 3, 4, (3, 7)), ((4, 7), 42, None, 1, 1, (3, 7))],
        "spin": [((9, 2), 6, None, 1, 2, (-6, 4)), ((9, 3), 14, None, 1, 1, (-7, 3))],
        "sky": [((0, 4), -40, None, 0, 1, (6, -1)), ((-1, 2), -58, None, -1, 1, (7, -4)), ((-3, 2), -66, None, -1, 2, (6, -6)),
                ((-4, 3), -66, None, -2, 2, (6, -6)), ((3, 0), -66, None, -1, 0, (6, -6)), ((3, 6), -20, None, 0, 0, (5, 2))],
    },
    DOWN: {
        "cast": [((-4, 7), -80, None, 0, 1, (4, 7)), ((-3, 6), -85, None, 0, 2, (3, 6)), ((-7, -5), -100, None, 0, -1, (6, -5)),
                 ((-3, 9), 70, None, 0, 2, (4, 9)), ((-3, 9), 76, None, 0, 2, (4, 10)), ((-7, 7), 120, None, 0, 0, (7, 7))],
        "roar": [((-5, 6), 170, None, 0, 2, (5, 6)), ((-4, 7), 160, None, 0, 3, (4, 7)), ((-10, -3), 238, None, 0, -1, (10, -3)),
                 ((-11, -4), 232, None, 0, -1, (11, -4)), ((-10, -3), 236, None, 0, 0, (10, -3)), ((-8, 6), 140, None, 0, 0, (7, 7))],
        "slam": [((-9, 4), 215, None, 0, 3, (6, 5)), ((-6, -7), 262, None, 0, 0, (3, -6)), ((-5, -8), 272, None, 0, 0, (3, -7)),
                 ((-3, 9), 92, (262, 92), 0, 4, (3, 8)), ((-3, 9), 88, None, 0, 4, (3, 8)), ((-6, 8), 112, None, 0, 1, (6, 7))],
        "spin": [((-10, 4), 172, None, 0, 2, (9, 4)), ((-10, 5), 164, None, 0, 1, (9, 3))],
        "sky": [((0, 5), -90, None, 0, 1, (5, 1)), ((-1, 3), -84, None, 0, 1, (5, -3)), ((-3, 4), -80, None, 0, 2, (5, -5)),
                ((-3, 5), -80, None, 0, 2, (5, -5)), ((1, 1), -80, None, 0, 0, (5, -5)), ((-4, 6), -90, None, 0, 0, (6, 3))],
    },
    UP: {
        "cast": [((4, 5), -80, None, 0, 1, (-4, 5)), ((3, 5), -90, None, 0, 2, (-3, 5)), ((7, -5), -78, None, 0, -1, (-6, -5)),
                 ((3, -8), -92, None, 0, -1, (-3, -8)), ((3, -7), -90, None, 0, -1, (-3, -7)), ((7, 5), 20, None, 0, 0, (-7, 7))],
        "roar": [((5, 6), 10, None, 0, 2, (-5, 6)), ((4, 6), 20, None, 0, 3, (-4, 6)), ((10, -3), -58, None, 0, -1, (-10, -3)),
                 ((11, -4), -52, None, 0, -1, (-11, -4)), ((10, -3), -56, None, 0, 0, (-10, -3)), ((8, 6), 30, None, 0, 0, (-7, 7))],
        "slam": [((8, 4), -10, None, 0, 3, (-6, 5)), ((6, -7), -72, None, 0, 0, (-3, -6)), ((5, -8), -88, None, 0, 0, (-3, -7)),
                 ((2, -5), -92, (-20, -92), 0, 3, (-3, -2)), ((2, -4), -94, None, 0, 3, (-3, -1)), ((6, 5), -40, None, 0, 0, (-7, 6))],
        "spin": [((10, 3), 8, None, 0, 2, (-9, 4)), ((10, 4), 16, None, 0, 1, (-9, 3))],
        "sky": [((0, 4), -90, None, 0, 1, (-5, 1)), ((1, 2), -96, None, 0, 1, (-5, -3)), ((3, 3), -100, None, 0, 2, (-5, -5)),
                ((3, 4), -100, None, 0, 2, (-5, -5)), ((-1, 0), -100, None, 0, 0, (-5, -5)), ((4, 6), -90, None, 0, 0, (-6, 3))],
    }}


def skill(row, kind):
    out = []
    for i, (hand, ang, trail, lean, sink, off) in enumerate(SKILL[row][kind]):
        feet = WIDE[row]
        if kind == "cast" and i in (3, 4) or kind == "slam" and i in (3, 4):
            feet = LUNGE[row]
        up = -1 if kind == "roar" and i in (2, 3, 4) or kind == "sky" and i in (2, 3, 4) else 0
        out.append(pose(row, main=hand, ang=ang, trail=trail, lean=lean, bob=sink, off=off, feet=feet, head=(up * (row == SIDE), up),
                        front=row != UP or hand[1] > 3, shut=kind == "roar" and i < 2, lag=1 if sink < 0 else 0,
                        **({"draw": [1, 3, 6, 8, 0, 0][i]} if kind == "sky" else {})))
    return out


def attack(row, kind, weight=0, hop=0):
    out = []
    for i, (hand, ang, trail, lean, sink, off) in enumerate(ATTACK[row][kind]):
        hit = i in (2, 3, 4)
        if weight:
            hand = (hand[0] + (weight if row == SIDE and hit else 0), hand[1])
            lean += weight if row == SIDE and hit else (-weight if row == SIDE and i == 1 else 0)
        jump = -hop if hop and i in (3, 4) else 0
        feet = LUNGE[row] if hit else (WIDE[row] if i else ((0, 0), (0, 0)))
        feet = tuple((x, y + jump) for x, y in feet)
        out.append(pose(row, main=hand, ang=ang, trail=trail, lean=lean, bob=sink + jump, off=off, feet=feet,
                        head=(1 if row == SIDE and hit else 0, 0), front=row != UP or i in (0, 5) and hand[1] > 3, lag=1 if hit else 0))
    return out


def bow(row):
    """Натяжение: дальняя рука держит лук, рука с оружием тянет тетиву к щеке."""
    out = []
    dx, dy = {SIDE: (1, 0), DOWN: (0, 1), UP: (0, -1)}[row]
    side = {SIDE: 0, DOWN: 4, UP: -6}[row]
    for i, (pull, hold) in enumerate([(2, 5), (0, 7), (-3, 8), (-5, 8), (4, 8), (3, 6)]):
        base = 3 if row != UP else -1
        off = (side + dx * hold, base + dy * (hold * 0.6))
        main = (side + dx * pull - (3 if row == DOWN else -3 if row == UP else 0), base + dy * pull * 0.5)
        out.append(pose(row, main=main, off=off, ang=AIM[row], lean=-dx if i in (2, 3) else 0, bob=1 if i in (2, 3) else 0,
                        feet=WIDE[row], front=row != UP, trail=None, draw=[1, 3, 6, 8, 0, 0][i]))
    return out


def sheet(row, archer=False):
    out = [pose(row), pose(row, bob=1, lag=-1)]
    out += [gait(row, i, False) for i in range(8)] + [gait(row, i, True) for i in range(8)]
    out += attack(row, "slash") + attack(row, "chop")
    out += bow(row) if archer else attack(row, "stab")
    fa = FRONT_ARMS[row]
    out += [pose(row, main=(fa[0] + 4 * (row == SIDE) - 2 * (row != SIDE), fa[1] - 3 * i), off=(fa[0] + 3, fa[1] - 3 * i),
                 ang=AIM[row] - 60 if row == SIDE else -90, feet=WIDE[row], bob=1 - i) for i in (0, 1)]
    back = {SIDE: -2, DOWN: 0, UP: 0}[row]
    out += [pose(row, lean=back - i * (row == SIDE), bob=1, head=(back // 2, 0), shut=True, feet=WIDE[row],
                 main=(REST[row][0][0] + (1 if row == SIDE else -1 if row == DOWN else 1), 4), off=(REST[row][1][0], 4)) for i in (0, 1)]
    guard = {SIDE: ((6, 1), -70, (7, 3)), DOWN: ((-5, 5), -35, (4, 5)), UP: ((5, 2), 215, (-4, 2))}[row]
    out += [pose(row, main=(guard[0][0], guard[0][1] - i), ang=guard[1], off=guard[2], bob=1 + i, feet=WIDE[row]) for i in (0, 1)]
    out += attack(row, "back")
    out += attack(row, "stab", weight=1) + attack(row, "back", hop=2) + attack(row, "chop", weight=1)
    out += skill(row, "sky" if archer else "cast") + skill(row, "roar") + skill(row, "slam") + skill(row, "spin")
    assert len(out) == COLS
    return out

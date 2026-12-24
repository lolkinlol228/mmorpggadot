"""Вещи воспоминаний: колокол, стол, хор, зеркало, сапоги, лежащий. Звери, места и общие краски - beasts.py. rows() - порядок строк листа."""
from beasts import *   # noqa: F401,F403


# ---------- колокольчик, стена с крюком
def wall(k):
    """0 пустой крюк, 1 висит целым боком, стена шахты за ним."""
    d = pic()
    d.part("low", ("p", [(19, 11), (24, 11), (24, 6), (29, 6), (29, 3), (37, 3), (37, 7), (42, 7), (42, 13), (46, 13), (46, 24), (48, 34), (46, 47), (17, 47), (15, 33), (17, 20)]), lit=1, dark=2)
    for (a, b) in (((17, 17), (46, 16)), ((16, 28), (47, 29)), ((16, 38), (47, 38)), ((25, 11), (41, 10)), ((29, 7), (29, 17)), ((38, 17), (38, 28)), ((25, 29), (25, 38)), ((36, 38), (36, 47))):
        d.a[d.mask([("l", [a, b], 1)])] = (*R["deep"][2], 255)
    d.part("lite", ("l", [(30, 12), (30, 15), (33, 15)], 1))
    if k:
        d.a[:] = np.where(bell(0, 9).a[..., 3:] > 0, bell(0, 9).a, d.a)
    return d


def bell(crack=1, lift=0, big=0):
    d = pic()
    y = 26 - lift
    d.part("lite", ("p", [(30, y), (34, y), (36, y + 3), (37, y + 9), (40, y + 13), (24, y + 13), (27, y + 9), (28, y + 3)]), lit=2, dark=2)
    d.part("lite", ("r", (31, y - 3, 33, y - 1)))
    d.part("mid", ("r", (31, y + 15, 33, y + 16)))
    d.dots("mid", *[(x, y + 11) for x in range(26, 39)], over=True)
    if crack:
        d.dots(INKY, (34, y + 13), (34, y + 12), (33, y + 11), (34, y + 10), (35, y + 9), (34, y + 8), (33, y + 7), (34, y + 6), (35, y + 12), (33, y + 10))
    return d


# ---------- стол: кости, монеты, плащ на кону
SIX = ["kkkkkkkkk", "kwwwwwwwk", "kwkkwkkwk", "kwwwwwwwk", "kwkkwkkwk", "kwwwwwwwk", "kwkkwkkwk", "kwwwwwwwk", "kkkkkkkkk"]
SIDE1 = ["..kkk..", ".kwwwk.", "kwwkwwk", "kwkwkwk", "kwwwwwk", ".kwwwk.", "..kkk.."]


def table(k):
    """0 плащ и монеты, 1-2 кости катятся, 3 две шестёрки, 4 монеты сгребли, осталась пробитая."""
    d = pic()
    d.part("low", ("r", (13, 38, 17, 50)), ("r", (46, 38, 50, 50)))
    d.part("mid", ("p", [(9, 30), (54, 30), (58, 37), (5, 37)]), lit=1, dark=1)
    d.part("low", ("r", (5, 38, 58, 40)))
    if k < 4:                                                                                       # кучка монет и сложенный плащ
        for x, y in ((11, 35), (16, 36), (13, 32), (19, 33)):
            d.part("lite", ("e", (x - 2, y - 2, x + 2, y)))
        d.part("deep", ("p", [(42, 35), (43, 29), (50, 27), (55, 31), (55, 36)]), lit=1, dark=1)
        d.dots("mid", (45, 31), (47, 33), (50, 30), (52, 33))
    if k in (1, 2):
        stamp(d, SIDE1, 21 + k * 3, 24 - k * 2)
        stamp(d, SIDE1, 31 + k, 28 - k * 3)
    elif k == 3:
        stamp(d, SIX, 21, 26)
        stamp(d, SIX, 31, 27)
    elif k == 4:
        stamp(d, SIX, 42, 26)
        stamp(d, SIX, 32, 27)
        stamp(d, ["...kkkkk...", ".kkwwwwlkk.", "kwwwkkkwllk", "kwwkmmmkllk", "kwllkkklldk", ".kkllllddk.", "...kkkkk..."], 13, 29)
    return d


# ---------- лавка хора
def desk(k):
    """Пюпитр: k 1 вздрогнул от удара."""
    d = pic()
    d.part("low", ("r", (31, 32, 33, 45)), ("p", [(26, 47), (32, 43), (38, 47)]))
    d.part("mid", ("p", [(22, 24 - k), (40, 28 - k), (41, 34 - k), (23, 31 - k)]), lit=1, dark=1)
    d.part("lite", ("p", [(24, 22 - k), (38, 25 - k), (39, 31 - k), (25, 29 - k)]), lit=0, dark=1, tone=0)
    d.dots("low", *[(26 + i, 25 - k + i // 5) for i in range(0, 11, 2)], *[(27 + i, 28 - k + i // 5) for i in range(0, 9, 2)])
    return d


def pew():
    d = pic()
    d.part("low", ("r", (4, 34, 59, 47)), lit=1, dark=2)
    d.part("mid", ("r", (2, 31, 61, 34)), lit=1)
    for x in (14, 23, 32, 41, 50):
        d.dots("deep", *[(x, y) for y in range(37, 47)], *[(x + 1, y) for y in range(37, 47)], over=True)
    return d


def bubble(k):
    return stamp(pic(), [[".kk.", "kwlk", "kllk", ".kk."], [".k.", "kwk", ".k."]][k], 30, 40)


# ---------- зеркало
def mirror(front):
    """Рама и стекло; front - только рама, она ложится поверх отражения."""
    d = pic()
    d.part("mid", ("p", [(14, 47), (14, 10), (19, 4), (32, 1), (45, 4), (50, 10), (50, 47)]), lit=2, dark=2)
    glass = d.mask([("p", [(18, 43), (18, 12), (22, 8), (32, 5), (42, 8), (46, 12), (46, 43)])])
    d.part("low", ("r", (10, 45, 54, 47)))
    d.a[glass & (np.arange(64)[:, None] < 44)] = (*R["deep"][1], 255) if not front else (0, 0, 0, 0)
    rim = glass & ~np.roll(glass, 1, 1) | glass & ~np.roll(glass, 1, 0)
    if not front:
        for i in range(9):
            d.dots("deep", (22 + i, 22 - i), (23 + i, 22 - i), (40 + i // 2, 40 - i), tone=0)
    d.a[rim & (np.arange(64)[:, None] < 44)] = (*INKY, 255)
    d.part("lite", ("p", [(32, -1), (35, 2), (32, 5), (29, 2)]))
    return d


# ---------- сапоги, огонёк
BOOT = ["kkkkk..", "kllmk..", "kkkkk..", ".kmdk..", ".kmdk..", ".kmdkk.", ".kmmmdk", ".kmmddk", ".kkkkkk"]


def boots(k):
    """Стоят рядом; 1 парит."""
    d = stamp(stamp(pic(), BOOT, 25, 38), BOOT, 32, 38)
    if k:
        for x, y in ((28, 34), (27, 31), (35, 35), (36, 32), (35, 29)):
            d.dots("mid", (x, y), (x + (y % 2), y - 1))
    return d


def drops(k):
    d = pic()
    for x, y in ((31, 20), (32, 27), (31, 34), (33, 40)):
        y += k * 3
        d.dots("lite", (x, y), (x, y + 1), (x - 1, y + 2), (x, y + 2), tone=0)
        d.dots("mid", (x + 1, y + 1), (x + 1, y + 2))
    d.part("deep", ("p", [(24, 47), (28, 45), (36, 45), (41, 47)]), lit=0)
    return d


def wisp(k):
    """Болотный огонёк: язычок с двумя хвостами."""
    return stamp(pic(), [["...l....", "..lw....", "..lwl...", ".lwwl.l.", ".lwwwl..", "..lwl...", "...m...."], ["....l...", "....wl..", "...lwl..", ".l.lwwl.", "..lwwwl.", "...lwl..", "....m..."]][k], 28, 34)


def spark(k):
    return stamp(pic(), [["...l...", "...w...", ".lwwwl.", "...w...", "...l..."], [".......", "...w...", "..www..", "...w...", "......."]][k], 29, 40)


def fire(k):
    im = Image.open(ROOT / "assets/custom/props/campfire_anim.png").convert("RGBA").crop((k * 30, 0, k * 30 + 30, 28))
    d = pic()
    d.a[20:48, 17:47] = np.array(im)
    d.a[d.a[..., 3] < 128] = 0
    return d


def knife():
    return stamp(pic(), ["........kk", "......kkwk", "....kkwlk.", "kkkkwwlk..", "kmdkllk...", ".kkkkk...."], 27, 40)


def ladle():
    d = pic()
    d.part("low", ("l", [(20, 38), (28, 42)], 1))
    d.part("mid", ("p", [(27, 40), (39, 40), (37, 47), (29, 47)]))
    d.dots("lite", *[(x, 41) for x in range(29, 38)], tone=0)
    return d


def lying(k):
    """Тело лежащего, голову ставит игра со спрайта героя: 0 навзничь, 1 приподнялся на локте. Голова слева."""
    d = pic()
    d.part("low", ("p", [(36, 38), (45, 35), (47, 38), (42, 46), (36, 46)]), ("p", [(44, 35), (48, 37), (52, 46), (47, 46)]), lit=2, dark=2)      # колено согнуто
    d.part("low", ("p", [(36, 41), (54, 42), (54, 46), (36, 46)]), lit=1, dark=2)                       # вторая нога вытянута
    d.part("deep", ("p", [(53, 37), (57, 37), (58, 46), (53, 46)]), ("p", [(47, 43), (52, 43), (53, 47), (47, 47)]), lit=1)                       # сапоги
    if k:
        d.part("low", ("p", [(21, 34), (24, 36), (22, 46), (17, 46), (17, 44), (20, 43)]), lit=1)       # опёрся на локоть
        d.part("mid", ("p", [(21, 33), (29, 31), (39, 38), (39, 46), (30, 46), (23, 39)]), lit=2, dark=2)
        d.part("lite", ("p", [(28, 35), (31, 36), (36, 42), (34, 44), (28, 39)]), lit=1, dark=1)
    else:
        d.part("mid", ("p", [(21, 39), (25, 36), (34, 36), (39, 38), (39, 46), (22, 46)]), lit=2, dark=2)
        d.part("lite", ("p", [(25, 40), (29, 40), (37, 43), (36, 46), (25, 44)]), lit=1, dark=1)         # рука вдоль тела
    d.dots("deep", *[(38, y) for y in range(39, 46)], over=True)                                        # пояс
    return d


def rows():
    return {
        "pond": [pond(0), pond(1), pond(0, False, 1), pond(0, False, 2), pond(0, False), pond(1, False)], "pups": [pups(k) for k in range(3)], "acorns": [acorns()],
        "web": [web(k) for k in range(6)], "mite": [mite(0), mite(1)], "apple": [apple(0), apple(1)], "swarm": [swarm(k) for k in range(5)], "cub": [cub(0), cub(1), drift()],
        "bats": [ledge(), hang(0), hang(1), hang(2), cry(), huddle(0), huddle(1)], "nest": [nest(k) for k in range(4)] + [string(0), string(1)],
        "shard": [shard(1), shard(2)], "crab": [crab(k) for k in range(3)] + [splash(k) for k in range(3)], "kennel": [kennel()], "board": [board(k) for k in range(-1, 6)],
        "locket": [locket(0), locket(1), sack(0), sack(1), ash()], "bell": [wall(0), wall(1), bell(1), bell(0)], "table": [table(k) for k in range(5)],
        "choir": [desk(0), desk(1), pew(), bubble(0), bubble(1)], "mirror": [mirror(False), mirror(True)], "boots": [boots(0), boots(1), drops(0), drops(1), wisp(0), wisp(1)], "fire": [fire(k) for k in range(6)],
        "spark": [spark(0), spark(1), knife(), ladle(), lying(0), lying(1)]}

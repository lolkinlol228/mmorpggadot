"""Убежище звонаря, стол и двери последнего вечера и мелочь дальних земель той же рукой, что дома (homes.py).
python art/buildings/relics.py [имя…]. Размер кадра и подошва прежние. Столбики с колокольчиками стоят там, где у гильдии была работа;
в комнате под колодцем жил звонарь: перед ударом ему нельзя было ни с кем говорить."""
import math
import sys

from PIL import Image

from far import CLOTH, RED, SAND, limb, lump
from far import GLASS as TEAL
from gear import ALLBARE, disc, tub
from hearth import BRONZE, IRON
from homes import INK, OUT, STONE, WOOD, Pic, hx, rnd, shade
from lands import GOLD, LIT, save
from rocks import crag
from works import COPPER, cast

KELP, WINE = hx("6f9a62", "4c7a58", "33594c", "24423e"), hx("a8566a", "84405a", "5e2f48", "40223a")
DUNE = SAND + hx("71563c", "4a3a30")


def boards(p, x, y, w, deep, lean=.5, c=WOOD, n=5):
    """Доски лежат, вид сверху: дальний край вверху и правее."""
    for i in range(deep): p.box(x + round(i * lean), y - i, w, 1, c[1 if i % n else 3]); p.box(x + round(i * lean), y - i, 1, 1, c[0])
    p.box(x + round((deep - 1) * lean), y - deep + 1, w, 1, c[0])


def leg(p, x, y, h): p.box(x, y, 4, h, WOOD[1]); p.box(x, y, 1, h, WOOD[0]); p.box(x + 3, y, 1, h, WOOD[3])


def ringer_tongue():
    """Язык Колокола Удачи: кованый, с человека ростом. Подвешен на цепях к козлам, чтобы не ржавел на полу."""
    p = Pic(88, 84); cx = 42
    for x in (18, 70): limb(p, [(x, 14), (x + 2, 34), (x + 4, 54)], 4, 4, WOOD[1:]); p.box(x - 3, 43, 7, 3, WOOD[2])
    p.beam(11, 9, 66, 5)
    for x in (18, 70): p.post(x - 6, 12, 60, 5); p.box(x - 7, 12, 7, 2, IRON[1]); p.box(x - 7, 70, 7, 3, WOOD[3])
    for i in range(4): p.box(cx - 1 + i % 2, 14 + i * 3, 4 - i % 2 * 2, 3, IRON[1 if i % 2 else 3])
    disc(p, cx + 1, 26, 4, 4, IRON[2]); p.box(cx - 1, 23, 3, 1, IRON[0]); p.box(cx, 25, 3, 3, INK)
    tub(p, cx, 30, 45, 3, 4, IRON, 1); tub(p, cx, 31, 32, 5, 5, GOLD, 1); lump(p, cx, 51, 10, 9, IRON, 4, 99, .1); tub(p, cx, 52, 54, 10, 10, GOLD, 3); lump(p, cx, 60, 4, 3, IRON[1:], 1, 99, .1)
    for x, y in ((36, 47), (46, 58), (39, 59)): p.box(x, y, 2, 1, COPPER[3])                 # вмятины от ударов
    return p, ALLBARE


def ringer_bed():
    """Койка для подростка: короткая. Одеяло подоткнуто, под койкой сундучок."""
    p = Pic(60, 46); leg(p, 15, 6, 14); leg(p, 51, 13, 12)
    for i in range(16): p.box(10 + round(i * .45), 25 - i, 40, 1, CLOTH[1]); p.box(10 + round(i * .45), 25 - i, 1, 1, CLOTH[0])
    for i in range(16):                                                      # одеяло: подворот светлый, два заплатных квадрата
        x = 23 + round(i * .45); p.box(x, 25 - i, 28, 1, RED[1]); p.box(x, 25 - i, 4, 1, RED[0]); p.box(x + 27, 25 - i, 1, 1, RED[2])
        if 4 < i < 10: p.box(x + 13, 25 - i, 6, 1, RED[2])
    p.box(23, 26, 28, 4, RED[2]); p.box(23, 26, 28, 1, RED[1]); p.box(10, 26, 13, 4, CLOTH[2])
    lump(p, 18, 17, 5, 7, CLOTH, 2, 99, .1); p.box(15, 14, 1, 5, CLOTH[2])
    p.beam(9, 29, 43, 4); p.box(22, 33, 17, 5, WOOD[3]); p.box(22, 33, 17, 1, WOOD[2]); p.box(29, 34, 3, 2, GOLD[1])
    for i in range(7): p.box(8 + i, 19 - i * 2, 2, 12, WOOD[1]); p.box(8 + i, 19 - i * 2, 2, 1, WOOD[0])
    leg(p, 7, 17, 20); p.box(6, 16, 6, 2, WOOD[0]); leg(p, 49, 24, 13); p.box(48, 23, 6, 2, WOOD[0]); return p, ALLBARE


def ringer_desk():
    """Стол у стены: дневник, огарок, кружка. На краю стопка исписанных листов."""
    p = Pic(64, 56); leg(p, 49, 18, 14); boards(p, 9, 21, 39, 12); p.box(8, 22, 41, 3, WOOD[1]); p.box(8, 22, 41, 1, WOOD[0]); p.box(8, 24, 41, 1, WOOD[4])
    p.box(11, 25, 36, 5, WOOD[2]); p.box(24, 26, 10, 3, WOOD[1]); p.box(28, 27, 2, 1, GOLD[0]); leg(p, 10, 25, 15); leg(p, 44, 25, 15)
    p.box(20, 19, 20, 1, WOOD[4])
    for i in range(8): x = 21 + i // 2; p.box(x + 18, 18 - i, 1, 1, WOOD[4]); p.box(x, 18 - i, 9, 1, CLOTH[0]); p.box(x + 9, 18 - i, 9, 1, CLOTH[1]); p.box(x + 9, 18 - i, 1, 1, CLOTH[3])       # раскрытый дневник
    for i in (2, 4, 6): x = 21 + i // 2; p.box(x + 2, 18 - i, 5, 1, CLOTH[3]); p.box(x + 11, 18 - i, 4 if i < 6 else 2, 1, CLOTH[3])
    for i in range(3): p.box(43 + i % 2, 14 - i * 2, 8, 2, CLOTH[i % 2]); p.box(43 + i % 2, 15 - i * 2, 8, 1, CLOTH[3])
    p.box(13, 17, 6, 2, GOLD[1]); p.box(13, 17, 6, 1, GOLD[0]); p.box(15, 12, 3, 5, CLOTH[0]); p.box(17, 12, 1, 5, CLOTH[2]); p.box(15, 8, 3, 4, LIT[1]); p.box(16, 7, 1, 4, LIT[0])
    boards(p, 18, 40, 13, 6); p.box(18, 41, 13, 2, WOOD[2]); leg(p, 18, 42, 6); leg(p, 28, 42, 6); return p, ALLBARE


def ringer_bells():
    """Полка у стены: семь бронзовых голосов, такие же, как в долине. По ним звонарь учил порядок."""
    p = Pic(116, 62); boards(p, 9, 44, 93, 6); p.box(8, 45, 95, 5, WOOD[1]); p.box(8, 45, 95, 1, WOOD[0]); p.box(8, 49, 95, 1, WOOD[4])
    for x in (10, 98): p.post(x, 12, 34, 5)
    p.beam(7, 8, 98, 5)
    for a, s in ((15, 1), (97, -1)): limb(p, [(a, 22), (a + s * 4, 17), (a + s * 8, 13)], 3, 3)
    for i in range(7):
        r = 4 + (i * 3) % 3 + (i % 3 == 2); r = (4, 5, 6, 4, 5, 6, 4)[i]; x = 21 + i * 12; p.box(x, 13, 1, 6, CLOTH[2]); cast(p, x, 20, r, COPPER if i % 3 else BRONZE)
        for k in range(i + 1): p.box(x - 3 + k % 4 * 2, 46 + k // 4 * 2, 1, 1, CLOTH[0])                    # под каждым мелом его номер
    return p, ALLBARE


def ringer_ladder():
    """Лестница в шахту колодца. Рядом ведро на верёвке: в нём звонарю спускали еду."""
    p = Pic(58, 96)
    for i in range(10): y = 11 + i * 7; p.box(14, y, 18, 3, WOOD[1]); p.box(14, y, 18, 1, WOOD[0]); p.box(14, y + 2, 18, 1, WOOD[4]); p.box(20, y + 1, 5, 1, WOOD[2])
    for x in (12, 29): p.post(x, 6, 77, 4); [p.box(x - 1, y, 6, 2, CLOTH[2]) for y in (24, 52)]
    for y in range(6, 62): p.box(43, y, 2, 1, CLOTH[1 if y % 4 < 2 else 3])
    p.d.arc((38, 60, 50, 74), 180, 360, fill=IRON[1]); tub(p, 44, 67, 77, 6, 5, WOOD, 2); disc(p, 44, 66, 6, 2, WOOD[4]); tub(p, 44, 70, 71, 6, 6, IRON, 2); lump(p, 43, 65, 4, 2.4, GOLD + WOOD[2:3], 2, 99, .1)       # краюха
    return p, ALLBARE


def guild_post(k):
    """Столбик гильдии: медный колокольчик позеленел, под ним дощечка для знака. k — наклон при ударе."""
    p = Pic(40, 52); p.stone(4, 37, 15, 7, 1); p.post(8, 6, 32, 5); p.box(7, 3, 7, 3, WOOD[0]); p.box(7, 5, 7, 1, WOOD[3]); p.beam(12, 6, 19, 3); limb(p, [(13, 17), (17, 13), (21, 9)], 3, 3)
    p.box(4, 22, 13, 11, WOOD[1]); p.box(4, 22, 13, 1, WOOD[0]); p.box(4, 32, 13, 1, WOOD[4]); p.box(16, 23, 1, 9, WOOD[3]); p.box(6, 24, 1, 1, IRON[0]); p.box(14, 24, 1, 1, IRON[0])
    for j in range(13):                                                      # колокол качается вокруг крюка
        t = j / 13; w = 6 * (.45 + .3 * min(1, t * 4) + .3 * max(0, t - .65) / .35); d = round(k * (j + 2)); y = 11 + j - round(abs(k) * 1.5)
        for X in range(round(-w), round(w) + 1): u = X / w; c = GOLD if j > 10 else COPPER; p.box(26 + X + d, y, 1, 1, c[0 if -.6 < u < -.15 else 1 if u < .3 else 2])
    p.box(26 + round(k * 18), 24 - round(abs(k) * 1.5), 2, 2, IRON[3]); p.box(25, 9, 3, 2, IRON[1]); return p


def eve_table():
    """Длинный стол из козел и досок, скатерть с красной каймой. Накануне удара каждый дом выносил сюда по вещи, на удачу."""
    p = Pic(124, 44)
    for x in (14, 96): limb(p, [(x + 9, 10), (x + 8, 18), (x + 9, 24)], 3, 3, WOOD[1:]); limb(p, [(x, 18), (x - 1, 24), (x - 3, 30)], 4, 4)
    boards(p, 5, 13, 101, 12, .45); p.box(5, 14, 101, 2, WOOD[2])
    for i in range(12): p.box(9 + round(i * .45), 13 - i, 93, 1, CLOTH[1 if 0 < i < 11 else 0]); p.box(9 + round(i * .45), 13 - i, 2, 1, RED[1]); p.box(100 + round(i * .45), 13 - i, 2, 1, RED[2])
    for x in range(93):                                                      # край скатерти свисает складками
        h = 7 + (x // 4 % 3 == 1); t = (1, 1, 2, 2, 1, 0, 1, 2)[x // 2 % 8]; p.box(9 + x, 14, 1, h, CLOTH[t + (t < 2)]); p.box(9 + x, 14 + h, 1, 2, RED[1 if t < 2 else 2])
        if x % 12 == 6: p.box(8 + x, 16, 3, 3, RED[1]); p.box(9 + x, 17, 1, 1, CLOTH[0])
    for x in (30, 66): p.box(x, 3, 1, 10, CLOTH[2])
    return p, ALLBARE


def eve_door(light):
    """Дверь в косяке: дома вокруг давно нет. light — под ней и в щелях горит свет."""
    p = Pic(54, 70); p.stone(4, 57, 38, 6, 1); p.box(4, 57, 38, 1, STONE[0])
    for x in (6, 34): p.post(x, 12, 46, 6)
    p.box(12, 14, 22, 43, LIT[1] if light else INK)
    for i in range(4):
        x = 12 + i * 6 - (i > 1); p.box(x, 14, 5, 41 if light else 43, WOOD[1 + i % 2]); p.box(x, 14, 1, 41 if light else 43, WOOD[0 if i % 2 == 0 else 1])
        for y in (22 + i * 5 % 13, 44 - i * 3): p.box(x + 2, y, 1, 5, WOOD[3])
        if not light: p.box(x + 5, 14, 1, 43, WOOD[4])
    if light: p.box(11, 57, 24, 1, LIT[0]); p.box(8, 58, 29, 1, LIT[1]); p.box(12, 55, 22, 2, LIT[0])
    for y in (19, 46): p.box(12, y, 19, 3, IRON[2]); p.box(12, y, 19, 1, IRON[0]); p.box(31, y + 1, 1, 1, IRON[2]); [p.box(q, y + 1, 1, 1, IRON[4]) for q in (15, 21, 27)]
    disc(p, 30, 35, 2, 2, GOLD[1]); p.box(29, 33, 2, 1, GOLD[0]); p.box(29, 39, 2, 3, INK)
    p.beam(5, 9, 36, 5)
    for i in range(5): p.box(3 + i // 2, 8 - i, 38, 1, WOOD[1 if i else 3])
    p.box(5, 4, 38, 1, WOOD[0]); p.box(18, 6, 1, 3, WOOD[3]); p.box(31, 5, 1, 3, WOOD[3]); p.box(22, 13, 3, 1, GOLD[0]); p.box(21, 14, 5, 3, GOLD[1]); p.box(21, 14, 1, 3, GOLD[0]); p.box(20, 17, 7, 1, GOLD[2]); p.box(23, 18, 1, 1, IRON[4]); return p, ALLBARE


def things():
    """Пять вещей с соседских порогов, 18×18: подкова, ключ, рыба, сноп, подсолнух, и мелок с колокольчиком для шестого дома."""
    sheet = Image.new("RGBA", (18 * 6, 18)); ink = "#2b1d1c"
    def put(k, rows, pal, x0=0, y0=0):
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c != ".": sheet.putpixel((k * 18 + x + x0, y + y0), tuple(int(pal[c][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    iron, gold = {"o": ink, "a": "#c7ccd1", "b": "#8a929c", "c": "#5b616e"}, {"o": ink, "a": "#ffe08a", "b": "#d69f3c", "c": "#8e5f2a"}
    put(0, ["..oooooooo..", ".oaabbbbbco.", "oabboooobbco", "oabo....obco", "oaco....ocbo", "oabo....obco", "oaco....ocbo", "oabbo..obbco", ".oabo..obco.", ".oaao..obbo.", "..oo....oo.."], iron, 3, 3)
    put(1, ["..oooo......", ".oaabbo.....", "oabooboo....", "oabo.obo....", "oabooboo....", ".oabbbbo....", "..oooabbo...", "....ooabbo..", ".....ooabboo", "......oabbbo", ".......obobo", "........o.o."], gold, 3, 3)
    put(2, ["....ooooo.....", "..ooaaabboo.oo", ".oaaabbbbbooco", "oawabbbbbbbbco", "oaaabbbbbbcbo.", ".occcbbbccooco", "..ooccccoo.oo.", "....oooo......"], {"o": ink, "a": "#b9dce4", "b": "#6fa3b8", "c": "#41708c", "w": "#1c1620"}, 2, 5)
    put(3, ["..o.oo.o....", ".oaoaaoao.o.", "oabaabbaboao", "oabbabbabbao", ".oabbbbbbbo.", "..oabbbbbo..", "...orrrro...", "...oabbco...", "..oabbbcco..", "..oabbbcco..", ".oabbbbbcco.", ".ooooooooo.."], {**gold, "r": "#a8503f"}, 3, 3)
    put(4, ["...ooooo...", "..oaaoaao..", ".oaabbbaao.", "oaabcccbaao", "oabcccccbao", "oaabcccbaao", ".oaabbbaao.", "..oaagaao..", "...oogoo...", ".oo.ogo....", "oggoogo....", ".ogggo.....", "..oogo.....", "...ogo....."], {"o": ink, "a": "#ffd257", "b": "#d08e2e", "c": "#5a3a24", "g": "#6f9a4a"}, 4, 2)
    put(5, [".....oo.....", "....obbo....", "...oabbo....", "...oabbco...", "..oabbbco...", "..oabbbco...", ".oabbbbbco..", ".oaabbbbco..", "oooooooooo..", "....occo....", ".....oo....."], gold, 3, 3)
    sheet.save(OUT / "eve_things.png", optimize=True)

def kelp():
    """Водоросль: длинные ленты с волнистым краем, каждая растёт от камня на дне."""
    p = Pic(48, 66)
    for x, h, lean, s, w in ((29, 52, 3, 1, 5), (12, 22, -4, 3, 4), (39, 34, 3, 4, 5), (21, 44, -5, 2, 5), (33, 24, 2, 5, 4)):
        for j in range(h):
            t = j / h; cx = x + lean * t * t * 2 + math.sin(j / 6 + s) * 2.4 * t; W = w * (1 - t ** 3) * (.75 + .25 * math.sin(j / 2.2 + s)) + 1; a, b = round(cx - W / 2), round(cx + W / 2); y = 60 - j; k = s in (1, 5)
            p.box(a, y, max(1, b - a), 1, KELP[1 + k]); p.box(a, y, max(1, (b - a) // 3), 1, KELP[k]); p.box(b - 1, y, 1, 1, KELP[2 + k]); p.box(round(cx), y, 1, 1, KELP[2 + k])
    for x, y, w in ((7, 56, 9), (17, 57, 11), (29, 56, 10)): p.stone(x, y, w, 5, 2)
    return p, ALLBARE


def shell_table():
    """Стол напёрсточника: зелёное сукно, занавесь до земли. На сукне пусто, стаканчики ставит игра."""
    p = Pic(78, 42)
    for x in (13, 62): limb(p, [(x, 22), (x, 26), (x - 2, 31)], 3, 3)
    boards(p, 4, 19, 64, 14, .5); p.box(4, 20, 64, 2, WOOD[1]); p.box(4, 21, 64, 1, WOOD[4])
    for i in range(1, 13): p.box(7 + round(i * .5), 19 - i, 58, 1, KELP[1 if i % 11 else 2]); p.box(7 + round(i * .5), 19 - i, 1, 1, KELP[0])
    for i in range(12): p.box(10 + i * 5, 10 if i % 2 else 13, 1, 1, KELP[2])
    for x in range(60): t = (0, 1, 1, 2, 2, 1)[x % 6]; h = 7 + (x // 6 % 2); p.box(6 + x, 22, 1, h, WINE[t]); p.box(6 + x, 21 + h, 1, 1, GOLD[1 if t < 2 else 2])
    p.box(6, 22, 60, 1, WINE[3]); return p, ALLBARE


def way_pole():
    """Веха в песках: шест обложен камнями, на шесте красный лоскут, его видно издалека."""
    p = Pic(34, 52); [p.box(8 + (y > 16), y, 3, 1, WOOD[1]) or p.box(8 + (y > 16), y, 1, 1, WOOD[0]) or p.box(10 + (y > 16), y, 1, 1, WOOD[3]) for y in range(3, 45)]
    for x, y in ((8, 5), (8, 13)): p.box(x, y, 3, 1, CLOTH[0])
    for i in range(16):
        y = 5 + round(math.sin(i / 3) * 1.3 + i * .12); h = 8 - i // 4 - (i > 12) * 2 * (i % 2); t = 0 if i % 7 < 2 else 1 if i % 7 < 5 else 2; p.box(10 + i, y, 1, h, RED[t]); p.box(10 + i, y + h - 1, 1, 1, RED[min(3, t + 1)])
    for x, y, w, h, s in ((9, 47, 9, 9, 2), (1, 49, 9, 8, 5), (7, 50, 10, 6, 8)): crag(p, x, y, w, h, s, 0, DUNE)
    return p, ALLBARE


def glass_panes():
    """Готовые листы стекла стоят на ребре в деревянной стойке, чтобы не побились."""
    p = Pic(60, 38); pane = hx("94c2b8", "6fa39e", "4c7f82"); p.post(12, 4, 20, 3); p.post(49, 4, 20, 3); p.box(13, 21, 38, 6, WOOD[4]); p.beam(12, 8, 40, 2)
    for k in range(5):                                                       # лист: ребро светлое, лицо прозрачное, между листами щель
        x = 12 + k * 7
        for i in range(8): p.box(x + i, 8 - i, 1, 20, pane[1 if i not in (3, 4) else 0]); p.box(x + i, 27 - i, 1, 1, pane[2])
        p.box(x, 8, 1, 20, TEAL[0]); p.box(x + 1, 8, 1, 20, pane[2])
    p.post(8, 8, 22, 4); p.post(45, 8, 22, 4); p.beam(6, 15, 45, 3); p.beam(6, 27, 45, 4); return p, ALLBARE


def saxaul():
    """Саксаул: кручёный серый ствол, вместо листьев тонкие зелёные метёлки. Ветер всегда с одной стороны."""
    p = Pic(100, 62); bark = hx("b39a7c", "8d745c", "685443", "483a33"); green = hx("a3b070", "7b9058", "586f4a", "3c5040")
    limb(p, [(58, 57), (54, 46), (46, 38), (30, 37), (19, 32)], 9, 3, bark); limb(p, [(47, 39), (44, 26), (47, 17), (52, 10)], 6, 2, bark); limb(p, [(58, 55), (64, 42), (68, 32), (79, 24)], 7, 3, bark); limb(p, [(67, 34), (64, 27), (62, 22)], 3, 2, bark); limb(p, [(31, 37), (24, 42), (20, 46)], 3, 2, bark); limb(p, [(44, 27), (38, 20), (34, 14)], 3, 2, bark)
    limb(p, [(56, 53), (49, 55), (44, 57)], 4, 2, bark); limb(p, [(60, 54), (66, 56), (71, 57)], 4, 2, bark)
    for n, (cx, cy, r) in enumerate(((18, 29, 10), (18, 47, 7), (33, 12, 9), (53, 9, 10), (62, 21, 7), (80, 22, 11))):
        for i in range(r * 5):
            a, q = rnd(n, i) * math.tau, rnd(n, i, 2) ** .5; x, y = cx + math.cos(a) * r * q, cy + math.sin(a) * r * .62 * q; t = 0 if y < cy - r * .2 and rnd(i, n, 4) > .4 else 1 if y < cy + r * .2 else 2
            p.box(round(x), round(y), 1, 4 + i % 3, green[t]) if i % 3 else p.box(round(x) - 1, round(y), 3, 2, green[min(3, t + 1)])
    return p, ALLBARE


def glass_spikes():
    """Песок, спёкшийся в стекло: гранёные шипы из одного корня, у подошвы намело песка."""
    p = Pic(54, 44)
    for x, foot, w, h, lean in ((25, 38, 9, 26, 3), (15, 39, 8, 18, -5), (35, 39, 8, 20, 6), (8, 40, 7, 9, -4), (43, 40, 6, 9, 4), (21, 41, 7, 12, -2), (31, 41, 7, 11, 3)):
        top = (x + lean, foot - h); p.d.polygon([(x - w // 2, foot), top, (x, foot)], fill=TEAL[0]); p.d.polygon([(x, foot), top, (x + w // 2, foot)], fill=TEAL[2]); p.d.polygon([(x - 1, foot), top, (x + w // 4, foot)], fill=TEAL[1]); p.box(top[0], top[1], 1, 2, TEAL[0])
    lump(p, 26, 42, 20, 3, DUNE, 3, 43, .2); return p, ALLBARE


def sand_arch(k):
    """Арка в скале: 0 — заложена камнем, 1 — дверь с кварцевым глазком, 2 — открыта, внутри лампа и скамья."""
    p = Pic(44, 56); cx = 21
    for y in range(12, 54):
        w = 14 if y > 25 else round(math.sqrt(max(0, 196 - (25 - y) ** 2))); p.box(cx - w, y, w * 2 + 1, 1, DUNE[2] if k == 0 else WOOD[2] if k == 1 else INK)
    if k == 0:
        for r in range(7):
            y = 12 + r * 6; w = 13 if y > 22 else (7, 12)[r > 0]
            for q in range(-w - r % 2 * 5, w, 10): a, b = max(-w, q), min(w, q + 9); b - a > 2 and (p.box(cx + a, y, b - a, 5, DUNE[2 if rnd(r, q) > .4 else 1]), p.box(cx + a, y, b - a - 1, 1, DUNE[1]), p.box(cx + a, y + 5, b - a, 1, DUNE[3]))
    elif k == 1:
        for i in range(5): p.box(cx - 13 + i * 5 + (i > 2), 13 if 0 < i < 4 else 19, 1, 41 if 0 < i < 4 else 35, WOOD[4]); p.box(cx - 12 + i * 5 + (i > 2), 14 if 0 < i < 4 else 20, 1, 40 if 0 < i < 4 else 34, WOOD[1])
        for y in (24, 45): p.box(cx - 14, y, 27, 3, COPPER[1]); p.box(cx - 14, y, 27, 1, COPPER[0]); p.box(cx - 14, y + 2, 27, 1, COPPER[3]); [p.box(cx + q, y + 1, 1, 1, GOLD[0]) for q in (-11, -3, 5, 11)]
        disc(p, cx, 34, 5, 5, GOLD[1]); p.d.arc((cx - 5, 29, cx + 5, 39), 160, 300, fill=GOLD[0]); disc(p, cx, 34, 3, 3, TEAL[1]); p.box(cx - 2, 32, 2, 2, TEAL[0]); p.box(cx + 9, 36, 2, 4, GOLD[0])
    else:
        for i in range(12): p.box(cx - 13 + i // 2, 53 - i, 26 - i, 1, WOOD[4] if i % 4 else INK)
        p.box(cx + 6, 17, 1, 5, IRON[2]); p.box(cx + 3, 22, 7, 9, GOLD[2]); p.box(cx + 4, 23, 5, 7, LIT[1]); p.box(cx + 5, 24, 3, 4, LIT[0]); p.box(cx + 3, 21, 7, 1, GOLD[0])
        p.beam(cx - 7, 41, 15, 3); p.box(cx - 6, 44, 2, 5, WOOD[2]); p.box(cx + 5, 44, 2, 5, WOOD[2]); p.box(cx - 5, 39, 9, 2, RED[1])
    for i in range(9):                                                       # клинья свода и косяки
        t = math.pi * (i + .5) / 9; x, y = cx + math.cos(t) * 17, 25 - math.sin(t) * 17; c = DUNE[0 if i in (4, 5, 6) else 1 if i > 2 else 2]
        q = [(cx + math.cos(a) * r, 25 - math.sin(a) * r) for a, r in ((t - .16, 14.5), (t - .16, 20), (t + .16, 20), (t + .16, 14.5))]; p.d.polygon(q, fill=c, outline=c); p.d.line((*q[0], *q[1]), fill=DUNE[3])
    for z in range(4):
        for x, t in ((1, 0), (35, 1)): y = 26 + z * 7; p.box(x + z % 2, y, 6, 6, DUNE[t + (z == 2)]); p.box(x + z % 2, y, 5, 1, DUNE[0]); p.box(x + z % 2, y + 6, 6, 1, DUNE[3])
    if k == 2:                                                               # створка отворена наружу
        for i in range(6): p.box(2 + i, 22 + i // 2 - 2, 1, 34 - i, WOOD[1 + (i % 3 == 2) * 2])
        p.box(2, 26, 6, 2, COPPER[1]); p.box(2, 45, 6, 2, COPPER[1])
    return p


def strip(name, frames, cell):
    im = Image.new("RGBA", (cell[0] * len(frames), cell[1]))
    for i, p in enumerate(frames): im.paste(p.finish(ALLBARE).im, (i * cell[0], 0))
    im.save(OUT / f"{name}.png", optimize=True)


ALL = {f.__name__: f for f in (ringer_tongue, ringer_bed, ringer_desk, ringer_bells, ringer_ladder, eve_table, kelp, shell_table, way_pole, glass_panes, saxaul, glass_spikes)}
ALL |= {"eve_door": lambda: eve_door(True), "eve_door_dark": lambda: eve_door(False)}
if __name__ == "__main__":
    save(ALL, sys.argv[1:])
    if not sys.argv[1:]:
        things(); strip("sand_arch", [sand_arch(k) for k in range(3)], (44, 56)); strip("guild_bell", [guild_post(k) for k in (0, .42, -.42)], (40, 52))
        shade(guild_post(0).finish(ALLBARE).im).crop((0, 0, 72, 52)).save(OUT / "guild_bell_shadow.png", optimize=True)

"""Литейная той же рукой: казарма, чертёжная Северина, формовочная, недоделанные машины, большой колокол и что от него осталось на площади.
python art/buildings/casting.py [имя…]. Размер кадра и подошва прежние."""
import math
import sys

from far import BLUE, CLOTH, RED, limb, lump
from gear import ALLBARE, disc, tub
from hearth import BRONZE, COAL, IRON, LEATHER, PLAT, SOOT, bar, barrel, bolt, brick, flank, hood, rock
from homes import INK, STONE, WOOD, Pic, chimney, hx, rnd, slope
from lands import GOLD, LIT, save
from things import block
from works import COPPER, cast

SAND = hx("c8a87c", "a58662", "806449", "5a4638", "3b2f2b")


def barrack():
    """Казарма литейщиков: длинный низкий дом, у стены сушатся фартуки."""
    p = Pic(134, 90); x, w, foot, tall, deep = 12, 104, 80, 30, 32; y = foot - tall
    flank(p, x + w, foot, tall, deep); brick(p, x, y, w, tall, 5); p.box(x, y, w, 4, INK)
    for q in range(11): p.stone(x - 1 + q * 10, foot - 5, 10, 6, q % 2)
    p.door(x + 9, foot - 1, 12, 19); p.window(x + 38, y + 10, 11, 9); p.window(x + 88, y + 10, 11, 9)
    p.box(x + 53, y + 8, 31, 1, IRON[1])
    for i in range(3):                                                       # фартуки на перекладине
        q = x + 54 + i * 10; p.box(q, y + 9, 8, 13 - i % 2 * 2, LEATHER[1]); p.box(q, y + 9, 1, 13 - i % 2 * 2, LEATHER[0]); p.box(q + 6, y + 9, 2, 13 - i % 2 * 2, LEATHER[2]); p.box(q + 2, y + 15, 4, 3, LEATHER[2]); p.box(q, y + 21 - i % 2 * 2, 8, 1, LEATHER[3])
    slope(p, x, foot, w, tall, deep, 18, "slate"); chimney(p, x + 74, 36, 26)
    p.beam(x + 24, foot - 3, 20, 3); p.box(x + 26, foot, 2, 4, WOOD[2]); p.box(x + 40, foot, 2, 4, WOOD[2]); return p, ALLBARE


def drawing_house():
    """Чертёжная Северина: высокий узкий дом с большим окном на цех. Свет в нём горит всегда."""
    p = Pic(112, 122); x, w, foot, tall, deep = 26, 66, 108, 58, 34; y = foot - tall
    flank(p, x + w, foot, tall, deep); brick(p, x, y, w, tall, 9); p.box(x, y, w, 4, INK)
    for q in (x - 1, x + w - 8):
        for z in range(8): p.stone(q + z % 2, y + 5 + z * 7, 8, 7, 1 - z % 2)
    p.box(x - 2, foot - 29, w + 5, 5, STONE[1]); p.box(x - 2, foot - 29, w + 5, 1, STONE[0]); p.box(x - 2, foot - 25, w + 5, 1, STONE[3])
    p.window(x + 11, y + 10, 9, 12); p.door(x + 11, foot - 1, 13, 20)
    a, b = x + 26, y + 8; p.box(a - 2, b - 2, 34, 20, IRON[3]); p.box(a, b, 30, 16, LIT[1]); p.box(a, b, 30, 2, LIT[2]); p.box(a + 14, b + 3, 14, 7, LIT[0])
    p.box(a + 5, b + 5, 5, 5, INK); p.box(a + 3, b + 10, 10, 6, INK); p.box(a + 10, b + 9, 6, 2, INK); p.box(a + 1, b + 14, 20, 2, INK)       # тень мастера за столом
    for q in (9, 20): p.box(a + q, b, 1, 16, IRON[3])
    p.box(a, b + 7, 30, 1, IRON[3]); p.box(a - 3, b + 17, 36, 3, STONE[1]); p.box(a - 3, b + 17, 36, 1, STONE[0]); p.box(a - 3, b + 19, 36, 1, STONE[3])
    p.box(a + 5, foot - 20, 19, 11, STONE[3]); p.box(a + 7, foot - 18, 15, 8, INK); [p.box(a + q, foot - 18, 1, 8, IRON[1]) for q in (10, 14, 18)]; p.box(a + 4, foot - 9, 21, 2, STONE[0])
    slope(p, x, foot, w, tall, deep, 22, "slate"); chimney(p, x + 48, 32, 22)
    limb(p, [(7, 94), (8, 104), (6, 112)], 2, 2); limb(p, [(20, 92), (19, 102), (21, 112)], 2, 2)              # доска с чертежом
    for i in range(13): p.box(5 + i // 3, 98 - i, 17, 1, WOOD[1]); p.box(6 + i // 3, 98 - i, 14, 1 if 0 < i < 12 else 0, CLOTH[0])
    p.box(4, 98, 19, 2, WOOD[0]); p.box(4, 100, 19, 1, WOOD[3]); p.d.arc((9, 88, 17, 96), 180, 360, fill=BLUE[1]); p.box(9, 93, 9, 1, BLUE[1]); return p, ALLBARE


def mold_kiln():
    """Сушильная печь для форм: в арках стоят готовые глиняные формы колоколов."""
    p = Pic(122, 98); foot = 88; flank(p, 102, foot, 36, 34); brick(p, 10, 52, 92, 36, 2)
    for i in range(18): p.box(7 + round(i * .5), 46 - i, 97, 1, STONE[1 if i < 17 else 2])
    p.box(7, 47, 97, 6, STONE[1]); p.box(7, 47, 97, 1, STONE[0]); p.box(7, 52, 97, 1, STONE[4]); [p.box(q, 48, 1, 4, STONE[3]) for q in (24, 40, 59, 78, 91)]
    for i in range(18): p.box(104 + i // 2, 47 - i, 1, 6, STONE[3])
    for k in range(3):                                                       # чугунные заслонки сверху
        for i in range(11): p.box(15 + k * 21 + i // 2, 43 - i, 17, 1, SOOT[1 if i < 10 else 2]); p.box(15 + k * 21 + i // 2, 43 - i, 1, 1, SOOT[0])
        p.box(15 + k * 21, 44, 17, 1, SOOT[4]); p.box(24 + k * 21, 37, 4, 2, IRON[0])
    brick(p, 84, 8, 13, 32, 4); p.box(97, 9, 3, 30, hx("4b2e2e")[0]); p.box(81, 3, 20, 6, STONE[1]); p.box(81, 3, 20, 2, STONE[0]); p.box(81, 8, 20, 1, STONE[4]); p.box(85, 3, 12, 1, INK)
    for i, cx in enumerate((26, 56, 86)): hood(p, cx, foot, 10, 16, INK); r = 9 if i == 1 else 8; cast(p, cx, foot - round(r * 2.1) - 1, r, SAND)
    return p, ALLBARE


def flawed_bell():
    """Треснувший колокол выше человека лежит на боку. Внутри постель, свеча и мелом исписанные стенки."""
    p = Pic(92, 92); cx, cy = 40, 50
    limb(p, [(70, 28), (77, 23), (80, 30)], 5, 5, STONE); barrel(p, cx, cy, 33, 30, .85, -.55, .55, BRONZE)
    for y in range(cy - 35, cy + 36):                                       # губа колокола и нутро
        for x in range(cx - 35, cx + 36):
            d = math.hypot(x - cx, y - cy); lit = -(x - cx) / 35 * .5 - (y - cy) / 35 * .8
            if d > 35: continue
            if d > 27: p.box(x, y, 1, 1, BRONZE[4 if d < 28.2 else 0 if lit > .4 else 1 if lit > -.3 else 2]); p.box(x, y, 30.5 < d < 32.3, 1, COPPER[1 if lit > 0 else 2])
            else: q = math.hypot(x - cx - 5, y - cy + 4); p.box(x, y, 1, 1, INK if q < 14 else BRONZE[4] if q < 21 else BRONZE[3])
    for x, y in ((17, 44), (20, 42), (23, 41), (17, 49), (20, 47)): p.box(x, y, 1, 4, CLOTH[1])                      # счёт дней мелом
    p.box(16, 47, 9, 1, CLOTH[1])
    for y in range(62, 77): w = round(math.sqrt(27 ** 2 - (y - cy) ** 2)); p.box(cx - w, y, w * 2, 1, SAND[1] if y < 66 or rnd(y, 3) > .7 else SAND[2])       # солома
    p.box(24, 58, 34, 8, RED[1]); p.box(24, 58, 34, 2, RED[0]); p.box(24, 65, 34, 2, RED[3]); [p.box(q, 60, 1, 5, RED[2]) for q in (34, 45, 52)]; p.box(19, 55, 11, 9, CLOTH[0]); p.box(19, 62, 11, 2, CLOTH[2])
    p.box(55, 64, 9, 8, WOOD[1]); p.box(55, 64, 9, 2, WOOD[0]); p.box(55, 71, 9, 1, WOOD[3]); p.box(58, 58, 3, 6, CLOTH[0]); p.box(58, 54, 3, 4, LIT[1]); p.box(59, 55, 1, 2, LIT[0])
    way = [(23, 21), (25, 23), (21, 26), (27, 32)]                          # трещина через губу
    for a, b in zip(way, way[1:]): p.d.line(a + b, fill=INK, width=3)
    for q in (8, 60): p.d.polygon([(q, 86), (q + 16, 86), (q + (11 if q < 20 else 5), 77)], fill=WOOD[1]); p.box(q, 85, 17, 2, WOOD[3])
    return p, ALLBARE


def crack(p, x, y, h):
    for j in range(h): p.box(x + (0, 1, 2, 1, 0, -1)[j // 2 % 6], y + j, 2, 1, INK)


def bell_scrap():
    """Куча неудавшихся колоколов: треснутые, косые, без ушка."""
    p = Pic(104, 58); cast(p, 58, 13, 15, COPPER); cast(p, 26, 17, 12, BRONZE); cast(p, 85, 22, 10, BRONZE); crack(p, 61, 20, 22); crack(p, 22, 25, 15)
    cast(p, 42, 31, 8, BRONZE); cast(p, 70, 34, 7, COPPER); crack(p, 71, 37, 9)
    for x, y, w, h, c in ((6, 44, 15, 6, BRONZE), (50, 46, 13, 5, BRONZE), (82, 46, 14, 5, COPPER), (30, 48, 9, 4, COPPER)): rock(p, x, y, w, h, c, 0)
    return p, ALLBARE


def pig_stack():
    """Штабель чугунных чушек: запас, который снова пойдёт в печь или под пресс."""
    p = Pic(64, 46)
    for r in range(3):
        for i in range(4 - r % 2):                                           # торцы: трапеция, верх на свету
            x, y = 6 + i * 9 + r % 2 * 4, 32 - r * 7
            for j in range(6): k = 1 if j < 2 else 0; p.box(x + k, y + j, 8 - k * 2, 1, IRON[0 if j == 0 else 2 if j < 5 else 3])
            p.box(x + 7, y + 2, 1, 4, IRON[4])
        for i in range(8): p.box(42 - (r % 2) * 1 + i, 32 - r * 7 - i // 2 * 1, 1, 6, IRON[3 if i % 7 else 4])
    for i in range(3):                                                       # верхний ряд поперёк
        y = 13 - i * 4; p.box(8 + i * 2, y, 34, 4, IRON[1]); p.box(8 + i * 2, y, 34, 1, IRON[0]); p.box(8 + i * 2, y + 3, 34, 1, IRON[4]); p.box(42 + i * 2, y, 2, 4, IRON[3])
    return p, ALLBARE


def mold_bench():
    """Лепка: на оси вертится доска-шаблон, она обтачивает глину в форму колокола."""
    p = Pic(92, 74); cx = 42; tub(p, cx, 62, 67, 27, 27, WOOD, 9); disc(p, cx, 57, 27, 9, WOOD[1]); p.d.arc((cx - 27, 48, cx + 27, 66), 160, 300, fill=WOOD[0]); disc(p, cx, 57, 22, 7, WOOD[2])
    bar(p, cx - 1, 2, 4, 24); cast(p, cx, 24, 16, SAND); p.box(cx - 2, 20, 5, 5, IRON[2])
    p.beam(cx + 1, 6, 24, 4)
    for y in range(9, 59):                                                   # шаблон вырезан по стану колокола
        t = max(0, (y - 24) / 34); a = round(16 * (.42 + .22 * min(1, t * 5) + .1 * t + .26 * max(0, t - .72) / .28)) + 2 if y > 24 else 13
        p.box(cx + a, y, max(3, 26 - a), 1, WOOD[1]); p.box(cx + a, y, 1, 1, WOOD[0]); p.box(cx + 25, y, 1, 1, WOOD[3])
    for x, y, w, h in ((6, 55, 14, 10), (3, 60, 13, 9), (14, 62, 12, 7)): lump(p, x + w / 2, y + h / 2, w / 2, h / 2, SAND, x)
    tub(p, 74, 56, 66, 7, 6, WOOD, 3); disc(p, 74, 53, 7, 2, WOOD[0]); disc(p, 74, 53, 5, 1, BLUE[0]); tub(p, 74, 61, 62, 7, 7, IRON, 3); return p, ALLBARE


def shell(k):
    """Недоделанная машина на козлах: котёл уже склёпан, ноги и поршень лежат рядом."""
    p = Pic(96, 66 if k else 58); o = 8 if k else 0; cx = 42
    for x in (28, 56): limb(p, [(x, 28 + o), (x - 4, 38 + o), (x - 7, 48 + o)], 3, 3); limb(p, [(x, 28 + o), (x + 4, 38 + o), (x + 7, 48 + o)], 3, 3); p.box(x - 5, 40 + o, 11, 2, WOOD[2])
    p.beam(20, 31 + o, 45, 4); tub(p, cx, 20 + o, 34 + o, 18, 17, IRON, 6)
    for y in range(3, 19):                                                   # колпак котла
        w = 18 * math.sqrt(max(0, 1 - ((18 - y) / 17) ** 2))
        for X in range(round(-w), round(w) + 1): u = X / max(1, w); d = round(math.sqrt(1 - (X / 18.5) ** 2) * 6) - 6; p.box(cx + X, y + d + 1 + o, 1, 2, SOOT[0 if u < -.2 and y < 12 else 1 if u < .4 else 2])
    tub(p, cx, 18 + o, 20 + o, 19, 19, GOLD, 6)
    for a in (-.8, -.4, 0, .4, .8): p.box(round(cx + a * 17), round(26 + math.sqrt(1 - a * a) * 6) - 6 + o, 2, 2, IRON[0])
    p.box(36, 22 + o, 13, 10, IRON[4]); p.box(37, 23 + o, 11, 8, INK); p.box(36, 22 + o, 13, 1, IRON[0])
    if k: tub(p, 48, 3, 14, 4, 4, COPPER, 1); tub(p, 48, 2, 4, 5, 5, GOLD, 1); p.box(59, 24 + o, 12, 5, PLAT[1]); p.box(59, 24 + o, 12, 1, PLAT[0]); p.box(59, 28 + o, 12, 1, PLAT[3]); bar(p, 70, 21 + o, 5, 11)
    for x, y in ((3, 50), (10, 47)): limb(p, [(x, y + o), (x + 6, y - 6 + o), (x + 12, y - 11 + o)], 5, 4, IRON[1:])
    limb(p, [(68, 50 + o), (71, 43 + o), (73, 36 + o)], 5, 4, IRON[1:])
    p.box(76, 33 + o, 13, 11, WOOD[1]); p.box(76, 33 + o, 13, 2, WOOD[0]); p.box(76, 38 + o, 13, 1, WOOD[3]); p.box(87, 34 + o, 2, 10, WOOD[3]); lump(p, 82, 30 + o, 5, 4, GOLD + COAL[3:], 3, 33 + o, 0); bolt(p, 81, 28 + o); return p, ALLBARE


def cast_anvil():
    """Наковальня на дубовой колоде: делит удар на двоих."""
    p = Pic(52, 40); tub(p, 25, 23, 36, 12, 13, WOOD, 4); disc(p, 25, 20, 12, 4, WOOD[0]); tub(p, 25, 27, 29, 13, 13, IRON, 4)
    p.box(18, 12, 14, 8, IRON[2]); p.box(18, 12, 3, 8, IRON[1]); p.box(16, 18, 18, 4, IRON[2]); p.box(16, 18, 18, 1, IRON[0]); p.box(16, 21, 18, 1, IRON[4])
    for j in range(8): a = (3, 4, 6, 8, 11, 14, 15, 16)[j]; b = 43 if j < 6 else 38; p.box(a, 4 + j, b - a, 1, PLAT[0 if j < 2 else 1 if j < 4 else 2 if j < 7 else 3])
    p.box(41, 5, 2, 5, PLAT[3]); p.box(35, 4, 2, 1, INK); return p, ALLBARE


def bigbell(p, cx, top, r, h, patched):
    """Большой колокол. patched — собран из осколков на платиновых скобах, нижнего угла не хватает."""
    seeds = [(rnd(i, 1) * 2 - 1, (i + .5) / 13, i) for i in range(13)]
    for j in range(h):
        t = j / h; w = r * (.5 + .2 * min(1, t * 4) + .12 * t + .18 * max(0, t - .7) / .3)
        for X in range(round(-w), round(w) + 1):
            u = X / w; d = round(math.sqrt(max(0, 1 - u * u)) * r * .16); k = 0 if -.65 < u < -.3 else 1 if u < .25 else 2 if u < .72 else 3; c = BRONZE; x, y = cx + X, top + j + d
            if patched:
                near = sorted(((u - a) ** 2 + ((t - b) * 1.7) ** 2, i) for a, b, i in seeds); c = COPPER if near[0][1] % 4 == 1 else BRONZE; k = min(3, k + (near[0][1] % 3 == 2))
                if near[1][0] - near[0][0] < .016: c, k = BRONZE, 4
                if t > .8 and .12 < u < .12 + (t - .8) * 2.6: p.box(x, y, 1, 2, INK); continue
            p.box(x, y, 1, 2, c[k])
    for t in (.07, .72, .95):                                               # литые пояса
        w = r * (.5 + .2 * min(1, t * 4) + .12 * t + .18 * max(0, t - .7) / .3) + 1
        for X in range(round(-w), round(w) + 1):
            u = X / w
            if not (patched and t > .8 and .1 < u < .6): p.box(cx + X, round(top + t * h + math.sqrt(max(0, 1 - u * u)) * r * .16), 1, 2, GOLD[0 if u < -.2 else 1 if u < .5 else 2])


def shard_bell():
    """Большой колокол, собранный из осколков на платиновых скобах. Нижнего угла не хватает."""
    p = Pic(88, 96); cx = 41; p.box(cx - 7, 5, 14, 13, GOLD[1]); p.box(cx - 7, 5, 14, 2, GOLD[0]); p.box(cx + 5, 6, 2, 12, GOLD[2]); p.box(cx - 3, 9, 6, 5, INK)
    for y in range(13, 24): w = 17 * math.sqrt(1 - ((24 - y) / 11.5) ** 2); [p.box(cx + X, y, 1, 1, BRONZE[0 if X / w < -.2 else 1 if X / w < .4 else 2]) for X in range(round(-w), round(w) + 1)]
    bigbell(p, cx, 20, 34, 64, True)
    for x, y in ((28, 36), (48, 33), (55, 47), (33, 52), (22, 61), (45, 62), (60, 68), (28, 76)): p.box(x, y, 7, 2, PLAT[1]); p.box(x, y, 7, 1, PLAT[0]); p.box(x, y + 1, 1, 2, PLAT[2]); p.box(x + 6, y + 1, 1, 2, PLAT[3])       # скобы
    return p, ALLBARE


def town_belfry(bell=True):
    """Звонница на площади Брода: новый колокол из осколков. Без него под балкой висит один язык: кто звонил, унёс звон с собой."""
    p = Pic(108, 132); block(p, 8, 117, 74, 5, 28, 1); block(p, 14, 107, 64, 4, 18, 0)
    for q in (30, 52, 68): p.box(q, 113, 1, 4, STONE[3])
    for x in (33, 79): p.post(x, 46, 46, 5); p.stone(x - 2, 88, 9, 7, 1)
    p.beam(22, 48, 64, 5); cx = 52
    if bell: p.box(cx - 4, 51, 9, 6, GOLD[1]); p.box(cx - 4, 51, 9, 1, GOLD[0]); p.box(cx - 1, 53, 3, 3, INK); bigbell(p, cx, 57, 20, 36, False); p.box(cx - 2, 97, 5, 5, IRON[2]); p.box(cx - 2, 97, 3, 2, IRON[0])
    else:
        for i in range(4): p.box(cx - 1 + i % 2, 53 + i * 3, 4 - i % 2 * 2, 3, IRON[1 if i % 2 else 2])
        p.box(cx - 1, 64, 4, 18, IRON[1]); p.box(cx - 1, 64, 1, 18, IRON[0]); p.box(cx + 2, 64, 1, 18, IRON[3]); lump(p, cx + .5, 87, 8, 8, IRON, 4, 99, .1); tub(p, cx, 88, 90, 8, 8, GOLD, 2)
        for x, y, w in ((36, 97, 9), (58, 95, 10), (47, 103, 8), (66, 100, 7)): p.box(x, y, w, 2, BRONZE[1]); p.box(x + 1, y - 1, w - 3, 1, BRONZE[0]); p.box(x + 1, y + 2, w - 1, 1, BRONZE[2])       # бронзовый песок
    for x in (20, 68): p.post(x, 46, 60, 7); p.stone(x - 3, 101, 13, 9, 1)
    for a, s in ((27, 1), (67, -1)): limb(p, [(a, 64), (a + s * 5, 57), (a + s * 10, 52)], 3, 3)
    slope(p, 18, 104, 60, 60, 32, 17, "red"); p.beam(15, 49, 66, 4)
    p.box(53, 6, 3, 13, GOLD[1]); p.box(53, 6, 1, 13, GOLD[0]); lump(p, 54, 12, 3.5, 3.5, GOLD + COAL[3:], 1, 99, 0); return p, ALLBARE


def town_shards():
    """Памятник: осколки разбитого колокола вмурованы в круг, между ними лампада."""
    p = Pic(96, 72); cx = 46; tub(p, cx, 60, 66, 37, 37, STONE, 12); disc(p, cx, 49, 37, 12, STONE[1]); p.d.arc((cx - 37, 37, cx + 37, 61), 150, 300, fill=STONE[0], width=2); tub(p, cx, 52, 55, 29, 29, STONE[1:], 9); disc(p, cx, 45, 29, 9, STONE[1]); p.d.arc((cx - 29, 36, cx + 29, 54), 150, 300, fill=STONE[0])

    def piece(x, foot, w, h, lean, c, s):
        for i in range(w):
            top = h - abs(i - w * .4) * 1.1 - rnd(i // 3, s) * 8
            for z in range(round(top)): p.box(x + i + round(z * lean), foot - z, 1, 1, c[4 if i == w - 1 or z > top - 1.2 and i > w * .4 else 0 if i < 3 or z > top - 2 else 1 if i < w * .6 else 2])
        for z in (5, 6, 7): p.box(x + 1 + round(z * lean), foot - z, w - 2, 1, GOLD[2 if z == 5 else 1 if z == 6 else 0])
    for a in ((38, 41, 16, 40, 0, COPPER, 1), (22, 43, 14, 33, .12, BRONZE, 2), (56, 43, 15, 33, -.12, BRONZE, 3)): piece(*a)
    tub(p, 47, 44, 48, 5, 6, STONE, 2); p.box(44, 35, 7, 7, LIT[2]); p.box(45, 34, 5, 7, LIT[1]); p.box(46, 36, 3, 4, LIT[0]); p.box(47, 31, 1, 3, LIT[1])
    for a in ((13, 50, 12, 22, .1, COPPER, 4), (28, 54, 12, 21, .05, BRONZE, 5), (55, 54, 13, 19, -.1, COPPER, 6), (69, 50, 10, 16, -.12, BRONZE, 7)): piece(*a)
    return p, ALLBARE


ALL = {f.__name__: f for f in (barrack, drawing_house, mold_kiln, flawed_bell, bell_scrap, pig_stack, mold_bench, cast_anvil, shard_bell, town_belfry, town_shards)}
ALL |= {"machine_shell": lambda: shell(0), "machine_shell2": lambda: shell(1), "town_tongue": lambda: town_belfry(False)}
if __name__ == "__main__": save(ALL, sys.argv[1:])

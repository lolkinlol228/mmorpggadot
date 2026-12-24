"""Предметы той же рукой, что дома и деревья: python art/buildings/things.py. Размер и точка опоры прежние, меняется только рисунок."""
import math

from PIL import Image

from homes import DARK, INK, MX, OUT, ROOFS, STONE, WOOD, Pic, hx, house, rnd, shade

LEAF = hx("52775a", "3d604a", "294638", "222b2b")
HONEY = hx("f0c564", "d99a3c", "a8682c", "6e4326")


def crown(p, balls):
    """Листва шапками, как у дуба: свет слева сверху, между шапками темно. От дальних к ближним."""
    for n, (cx, cy, r) in enumerate(balls):
        for y in range(cy - r - 1, cy + r + 2):
            for x in range(cx - r - 1, cx + r + 2):
                d = math.hypot(x - cx, (y - cy) * 1.08) / r + (rnd(x // 3, y // 3, n) - .5) * .22
                if d > 1 or not (0 <= x < p.w and 0 <= y < p.h): continue
                lit = ((cx - x) * .55 + (cy - y) * .85) / r + (rnd(x // 3, y // 2, n + 9) - .5) * .3
                p.im.putpixel((x, y), LEAF[3 if d > .86 and lit < .3 else 0 if lit > .42 else 1 if lit > -.12 else 2 if lit > -.62 else 3])


def hive():
    """Старый дуб с дуплом: внутри соты, мёд натёк по коре, вокруг пчёлы."""
    p = Pic(56, 84); foot = 78
    for y in range(26, foot + 1):                                           # ствол: корни внизу, развилка вверху
        k = max(0, y - 66) / 12; half = 10 + (abs(y - 52) < 12) * 1 + k * k * 8 + max(0, 34 - y) * .25; cx = 28 + math.sin(y / 15) * 1.5
        for x in range(round(cx - half), round(cx + half) + 1):
            u = (x - cx) / half; g = rnd(x // 2 + int(math.sin(y / 9) * 1.4), y // 9)
            p.box(x, y, 1, 1, WOOD[1 if u < -.35 and g > .3 else 3 if u > .55 or g < .16 else 2])
    for x in (20, 27, 35): p.box(x, foot - 5, 2, 6, WOOD[4])                 # щели между корнями
    for x, y, w in ((15, 77, 5), (38, 77, 4)): p.box(x, y, w, 2, WOOD[2])
    for y in range(-13, 14):                                                # дупло: кора валиком, внутри темно
        w = 8.6 * math.sqrt(max(0, 1 - (y / 13.5) ** 2)); p.box(round(29 - w), 52 + y, round(w * 2), 1, WOOD[1] if y < 3 else WOOD[2])
    for y in range(-11, 11):
        w = 6.4 * math.sqrt(max(0, 1 - (y / 11) ** 2)); p.box(round(29 - w), 52 + y, round(w * 2), 1, INK)
    for x, y, h in ((24, 44, 8), (27, 42, 13), (31, 43, 10)):                # три языка сот с ячейками
        p.box(x, y, 3, h, HONEY[1]); p.box(x, y, 1, h, HONEY[0]); p.box(x + 1, y + h, 1, 1, HONEY[2])
        for q in range(y + 2, y + h, 3): p.box(x + 1, q, 1, 1, HONEY[3])
    p.box(24, 60, 9, 3, HONEY[1]); p.box(24, 60, 7, 1, HONEY[0])            # мёд через край
    for x, h in ((25, 8), (29, 5), (31, 10)): p.box(x, 62, 2, h, HONEY[1]); p.box(x, 62, 1, h - 2, HONEY[0]); p.box(x, 61 + h, 2, 1, HONEY[2])
    crown(p, [(29, 16, 13), (13, 20, 11), (43, 19, 11), (21, 11, 10), (37, 11, 10), (9, 28, 8), (47, 28, 8), (20, 25, 9), (36, 25, 9), (28, 20, 9)])
    p.finish()
    for x, y in ((14, 46), (42, 43), (45, 57), (12, 60)):                    # пчёлы
        p.box(x, y, 3, 2, HONEY[0]); p.box(x + 1, y, 1, 2, INK); p.box(x + 1, y - 1, 2, 1, STONE[0])
    return p


def block(p, x, y, w, h, top, tone=1):
    """Тёсаный камень: светлый верх уходит вглубь, лицо со сколами. x, y — левый нижний угол лица."""
    d = round(top * .5)
    for j in range(top): p.box(x + round((j + 1) * .5), y - h - j - 1, w, 1, STONE[max(0, tone - 1)])
    for i in range(d + 1): p.box(x + w + i, y - h - round(i * 2) - 1 + 1, 1, h, STONE[tone + 2])      # бок в тени
    p.box(x, y - h, w, h, STONE[tone]); p.box(x, y - h, w, 1, STONE[0]); p.box(x, y - h, 1, h, STONE[max(0, tone - 1)]); p.box(x, y - 1, w, 1, STONE[tone + 2]); p.box(x + w - 1, y - h + 1, 1, h - 1, STONE[tone + 1])
    for i in range(w * h // 34):                                            # следы зубила
        a, b = x + 2 + int(rnd(x, y, i) * (w - 6)), y - h + 3 + int(rnd(y, x, i) * max(1, h - 6)); p.box(a, b, 2 + int(rnd(i, x) * 2), 1, STONE[tone + 1])
    for i in range(w // 9): p.box(x + 4 + int(rnd(x, i, 5) * (w - 6)), y - h - 2 - int(rnd(i, y, 6) * (top - 3)), 3, 1, STONE[tone])
    for a, b in ((x, y - 1), (x + w - 1, y - h)): p.box(a, b, 1, 1, STONE[tone + 2])      # сколотые углы


def pile(w, h, foot, rows, rope=()):
    p = Pic(w, h)
    for x in range(rows[0][0] + 3, rows[0][0] + rows[0][1] * rows[0][2] - 4, 15): p.box(x, foot - 3, 6, 4, WOOD[2]); p.box(x, foot - 3, 6, 1, WOOD[1]); p.box(x + 1, foot - 2, 3, 2, WOOD[0]); p.box(x + 2, foot - 2, 1, 1, WOOD[3])     # лежни
    y = foot - 3
    for r, (x, n, bw, bh, top) in enumerate(rows):
        for i in range(n): block(p, x + i * bw, y, bw - 1, bh, top, 1 + (rnd(r, i, w) > .6))
        y -= bh + 1
    return p


def stack():
    """Плиты для дозорной вышки: сложены уступом на лежнях, верхняя обвязана верёвкой под подъём."""
    p = pile(76, 54, 46, [(5, 3, 19, 10, 9), (12, 2, 20, 10, 8), (21, 1, 24, 8, 8)])
    for x in (27, 39):                                                      # верёвка с петлёй
        for j in range(8): p.box(x + round((7 - j) * .5), 5 + j, 2, 1, ROOFS["straw"][j % 2])
        p.box(x, 13, 2, 8, ROOFS["straw"][1]); p.box(x, 13, 1, 8, ROOFS["straw"][0])
    p.box(32, 3, 9, 2, ROOFS["straw"][1]); p.box(34, 1, 5, 2, ROOFS["straw"][0]); p.box(35, 3, 3, 1, INK)
    p.stone(1, 41, 9, 6, 1); return p


def cut():
    """Тёсаные глыбы, приготовленные к вывозу."""
    p = pile(64, 48, 44, [(4, 3, 16, 11, 9), (12, 2, 17, 11, 8)]); return p


def goat(b, x, foot, f):
    """Коза за полудверкой, кадр f из 48 (шесть секунд): моргает, жуёт, дёргает ухом, поглядывает в стороны."""
    c, h = hx("a8754c", "855839", "5e4030"), hx("cbbd9c", "8d8068")
    blink = f in (9, 27, 29, 44); turn = -1 if 16 <= f < 25 else 1 if 33 <= f < 42 else 0; chew = (0, 1, 1, 0)[f % 4] if 12 <= f < 32 else 0; flick = f in (5, 6, 36, 38); nod = 1 if f in (32, 33, 42, 43) else 0
    b.box(x + 3, foot - 11, 12, 3, c[2]); x += turn; y = foot + nod          # шея остаётся на месте
    for q, k in ((x + 5, -1), (x + 11, 1)):                                 # рога дугой назад, уши в стороны
        b.box(q, y - 19, 2, 4, h[0]); b.box(q + k, y - 21, 2, 2, h[0]); b.box(q + k, y - 21, 1, 1, h[1])
        up = 2 if flick and k > 0 else 0; b.box(q + (2 if k > 0 else -3), y - 15 - up, 3, 2, c[1]); b.box(q + (3 if k > 0 else -3), y - 14 - up, 2, 1, c[2])
    b.box(x + 5, y - 15, 8, 5, c[0]); b.box(x + 6, y - 10, 6, 4, c[0]); b.box(x + 12, y - 15, 1, 5, c[1]); b.box(x + 11, y - 10, 1, 4, c[1])
    b.box(x + 7 + chew, y - 6, 4, 2 + chew, c[1]); b.box(x + 8 + chew, y - 4 + chew, 2, 2, c[2])      # челюсть и бородка ходят при жевании
    b.box(x + 8 + turn, y - 15, 2, 8, STONE[0]); b.box(x + 7, y - 9, 4, 3, STONE[0])
    for q in (x + 6, x + 11): b.box(q, y - 13, 1, 2, c[1] if blink else INK); b.box(q, y - 12, 1, 1, c[2]) if blink else None
    b.box(x + 7, y - 7, 1, 1, h[1]); b.box(x + 10, y - 7, 1, 1, h[1])
    if 12 <= f < 32: b.box(x + 10 + chew, y - 5, 4, 1, ROOFS["straw"][0]); b.box(x + 13 + chew, y - 6, 1, 1, ROOFS["straw"][1])      # соломинка во рту


def goat_shed(f=0):
    """Козий сарай: дощатый, под соломой, крыша придавлена камнями от ветра. Из-за полудверки смотрит коза, сбоку кормушка."""
    b = house("goat_shed", 60, 25, "straw", "wood", [], [], None, None, None, (), 34, 12); foot = b.h - 4; x = MX + 12
    b.box(x - 2, foot - 22, 22, 21, WOOD[3]); b.box(x, foot - 20, 18, 19, INK); b.beam(x - 3, foot - 23, 24, 3)
    for i in range(3): b.box(x + i * 6, foot - 8, 6, 7, WOOD[1 + i % 2]); b.box(x + i * 6, foot - 8, 1, 7, WOOD[3])
    b.beam(x - 1, foot - 8, 20, 2)
    goat(b, x, foot, f)
    b.box(MX + 42, foot - 17, 10, 6, INK); b.beam(MX + 41, foot - 18, 12, 2); b.beam(MX + 41, foot - 12, 12, 2)      # отдушина
    for q, y in ((12, 7), (36, 9), (57, 7), (2, 18), (25, 21), (47, 19)): b.stone(MX + q, y + 10, 9, 6, 1)
    p = Pic(104, 66); p.im.alpha_composite(b.im, (3, 58 - foot)); foot = 58
    f = 76                                                                  # кормушка с сеном на козлах
    for q in (f + 2, f + 17): p.box(q, foot - 7, 2, 8, WOOD[2]); p.box(q, foot - 7, 1, 8, WOOD[1])
    for i in range(18): p.box(f + 2 + i, foot - 13 - int(rnd(i, 3) * 4), 1, 6, ROOFS["straw"][int(rnd(i, 4) * 3)])
    p.beam(f, foot - 10, 22, 5); return p


def hay():
    """Копна сена: пласты травинок, макушка примята, сбоку воткнуты вилы."""
    p = Pic(26, 22); c = ROOFS["straw"]
    for y in range(3, 18):
        t = (y - 3) / 14; half = 2.5 + 8.2 * math.sin(min(1, t * 1.05) * math.pi / 2)
        for x in range(round(12 - half), round(12 + half) + 1):
            u = (x - 12) / half; g = rnd(x // 2 + y // 3, y // 2 + x // 5, 7); v = (0 if g > .55 else 1) if u + t * .5 < .1 else (1 if g > .5 else 2) if u + t * .5 < .85 else 3 if g < .6 else 2
            p.box(x, y, 1, 1, c[v])
    for x, y, w in ((5, 11, 6), (11, 8, 5), (8, 14, 7), (15, 13, 4)): p.box(x, y, w, 1, c[3])      # слои
    for x in (1, 4, 20, 23): p.box(x, 17, 2, 1, c[1])
    p.box(19, 2, 1, 12, WOOD[1]); p.box(17, 1, 5, 1, STONE[1]); p.box(17, 0, 1, 2, STONE[0]); p.box(21, 0, 1, 2, STONE[0]); p.box(19, 0, 1, 2, STONE[0])
    return p


def herd():
    """Все кадры сарая подряд: их крутит scripts/buildings.gd."""
    out = Image.new("RGBA", (104 * 48, 66))
    for f in range(48): out.alpha_composite(goat_shed(f).finish().im, (104 * f, 0))
    return out


ALL = {"woods_hive": hive, "stone_stack": stack, "cut_stones": cut, "haybale": hay}
if __name__ == "__main__":
    for name, make in ALL.items():
        p = make(); im = p.im if name == "woods_hive" else p.finish().im; im.save(OUT / f"{name}.png", optimize=True)
        if name != "woods_hive": shade(im).save(OUT / f"{name}_shadow.png", optimize=True)
        print(name, im.size)
    im = herd(); im.save(OUT / "goat_shed_anim.png", optimize=True); shade(im.crop((0, 0, 104, 66))).save(OUT / "goat_shed_shadow.png", optimize=True)

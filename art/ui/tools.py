"""Инструменты добычи, нарисованы по пикселям: python art/ui/tools.py -> assets/custom/tools.png и work_contact.png.
Столбец = инструмент, строка = ступень. 1 2 3 железо от света к тени, H D рукоять, j обвязка, 4 леска, a край.
Правило: в одном пятне один материал, рукоять темнее железа, одиноких пикселей нет."""
from PIL import Image

PAL = [("f0dcb4", "cdbb98", "968672", "b0723f", "413833"), ("eeece0", "b7bfba", "76828a", "b0723f", "2e3237"), ("ffffff", "c5d8e4", "8494b0", "cca552", "2b3442"),
       ("ccffff", "62bcd1", "416cac", "d79855", "202944"), ("ffeaa8", "e6ae52", "b06c30", "6cc0a0", "36211e")]
WOOD = ("80624c", "4c3a34")
AXE = """
.........a122a...aa.
.........a1223a.aHDa
..........a2233aHDa.
...........a233HDa..
............a3HD3aa.
...........aaHD332a.
..........aaHD33221a
..........aHDa33221a
.........aHDaa33221a
........aHDa.a32211a
.......aHDa.a22111a.
......aHDa..a1111a..
.....aHDa....aaaa..."""
PICK = """
....aa1112222aa.....
....a11222222222a...
.....aa3333332222a..
.......aaaaaa33322a.
............aaHD322a
............aHDa322a
...........aHDa.a32a
..........aHDa..a32a
.........aHDa...a32a
........aHDa.....a1a
.......aHDa......a1a
......aHDa........a."""
KNIFE = """
.................aa.
................a31a
...............a321a
..............a3221a
.............a3221a.
............a3221a..
...........a3221a...
..........a3221a....
......ajaa3221a.....
.......aj3221a......
.......aHjj1a.......
......aHDajja.......
.....aHDa.aja.......
....aHDa...a........"""
ROD = """
...........aaaHHHHHa
.........aaHHHaaa.4.
........aHHaaa....4.
.......aHDa.......4.
......aHDa........4.
......aHDa........4.
.....aHDa.........4.
.....ajja.........4.
....ajjDa........a1a
....ajjDa........a1a
....ajjDa.........a.
....ajjDa...........
....aaHDa..........."""
SICKLE = """
.........aa22222aa..
........a122222222a.
.......a1233aaa3322a
.......a123a...a322a
......a12a......a32a
......a1a.......a32a
......aa........a32a
...............a321a
.........aaa..a3211a
........ajjaaa3211a.
.......aHjj332211a..
......aHDajj2111a...
.....aHDa.aaaaaa...."""
HAMMER = """
.........a111a......
........a11222a..aa.
.......a112222aaHDa.
.......a1222222HDa..
........a32222HD22a.
.........a333HD2222a
..........a3HD22222a
..........aHD33322a.
.........aHDaa3332a.
........aHDa..a333a.
.......aHDa....aaa.."""
TOP = ["..........aaa.......", "......aaaaaaa.......", "....................", "..............aaaaa.", "...........aaaaa....", "..........aaa......."]
STILL = [AXE, PICK, KNIFE, ROD, SICKLE, HAMMER]
# удар (рукоять вбок) и замах (рукоять вверх): где стоит головка и её рисунок; край обводится сам
DOWN = {0: (15, 7, ".222..|.223..|.jj3..|.jj3..|.2333.|22333.|222333|111111"), 1: (15, 8, ".222...|23332..|jj.332.|jj..32.|....32.|....32.|.....1.|.....1."),
        2: (1, 6, ".......j..........|.......j22222222111|HHHHHHHj2222222211|DDDDDDDj333333332.|.......j.........."),
        4: (15, 9, "...222..|jj22.22.|jj....22|......22|......32|.....321|...3321.|..111..."), 5: (14, 7, "111111|122222|22jj22|22jj22|22jj23|222223|333333")}
UP = {0: (11, 1, ".122HD..1.|.122jj321.|.223jj3221|..33jj3221|....HD.321|....HD..21"), 1: (9, 1, "....12222....|..122222222..|.12..3jj..32.|12....jj...32|1.....HD....3"),
      5: (10, 1, "111111111112|122222222223|22222jj22223|33333jj33333")}


def still(col):
    out = {}
    for y in range(12, 20): out.update({(18 - y, y): "a", (19 - y, y): "H", (20 - y, y): "D", (21 - y, y): "a"})
    rows = [TOP[col]] + STILL[col].strip("\n").split("\n")
    for y, row in enumerate(rows):
        assert len(row) == 20, (col, y, len(row))
        for x in range(20):
            out.pop((x, y), None)
            if row[x] != ".": out[x, y] = row[x]
    return out


def pose(spec, up, col):
    x0, y0, art = spec; out = {}
    if up: out = {(x, y): c for y in range(5, 20) for x, c in ((15 - (y > 8) - (y > 13), "H"), (16 - (y > 8) - (y > 13), "D"))}
    elif col != 2: out = {(x, 8 + (x - 1) // 5 + k): c for x in range(1, 16) for k, c in enumerate("HD")}
    for y, row in enumerate(art.split("|")):
        out.update({(x0 + x, y0 + y): c for x, c in enumerate(row) if c != "."})
    return {**{(x + i, y + j): "a" for x, y in out for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))}, **out}


def paint(sheet, art, ox, oy, w, tier):
    c = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in zip("123jaHD4", PAL[tier] + WOOD + (PAL[tier][2],))}
    for (x, y), k in art.items():
        if 0 <= x < w and 0 <= y < 20: sheet.putpixel((ox + x, oy + y), c[k])


if __name__ == "__main__":
    a = Image.new("RGBA", (120, 100)); b = Image.new("RGBA", (168, 200))
    for tier in range(5):
        for col in range(6):
            paint(a, still(col), col * 20, tier * 20, 20, tier)
            if col in DOWN: paint(b, pose(DOWN[col], False, col), col * 28, tier * 20, 28, tier)
            if col in UP: paint(b, pose(UP[col], True, col), col * 28, tier * 20 + 100, 28, tier)
    a.save("assets/custom/tools.png", optimize=True); b.save("assets/custom/work_contact.png", optimize=True)

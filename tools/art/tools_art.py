"""Инструменты добычи: топор, кирка, нож, удочка, серп, молот — в двух тирах.

Лист assets/custom/tools.png: столбцы — инструменты (TOOLS), строки — тир (0 — простой, 1 — выкованный у Горна).
Клетка 20x20, инструмент лежит по диагонали: рукоять снизу-слева (точка хвата — GRIP), рабочая часть сверху-справа.
В игре спрайт поворачивается вокруг хвата (scripts/work_anim.gd), в мастерской — иконка.
Запуск: python tools/art/tools_art.py [--preview out.png]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "custom" / "tools.png"
TOOLS = ["axe", "pick", "knife", "rod", "sickle", "hammer"]
CELL = 20
GRIP = (4, 16)

# тир 0 — потемневшее железо и простая рукоять, тир 1 — светлая сталь, латунное кольцо, обмотка
METAL = [{"hi": (176, 172, 164), "mid": (128, 124, 118), "lo": (78, 74, 72)},
         {"hi": (232, 240, 248), "mid": (168, 184, 204), "lo": (92, 104, 128)}]
WOOD = [{"hi": (160, 112, 70), "mid": (118, 80, 50), "lo": (78, 52, 34)},
        {"hi": (176, 120, 72), "mid": (132, 86, 50), "lo": (86, 54, 32)}]
BRASS = {"hi": (250, 220, 120), "mid": (204, 160, 60), "lo": (130, 96, 36)}
WRAP = {"hi": (190, 80, 70), "mid": (140, 50, 46), "lo": (90, 30, 30)}
OUTLINE = (26, 20, 22, 255)


def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c + (255,) if len(c) == 3 else c)


def handle(img, tier, length=12):
    """Рукоять по диагонали от хвата вверх-вправо: светлая кромка сверху, тёмная снизу."""
    w = WOOD[tier]
    x0, y0 = GRIP
    for i in range(length):
        x, y = x0 + i, y0 - i
        px(img, x, y, w["mid"])
        px(img, x + 1, y, w["hi"])
        px(img, x, y + 1, w["lo"])
    if tier:                                                  # обмотка у хвата и латунное кольцо
        for i in (1, 2, 3):
            px(img, x0 + i, y0 - i, WRAP["mid"] if i % 2 else WRAP["hi"])
            px(img, x0 + i, y0 - i + 1, WRAP["lo"])
        px(img, x0 + 6, y0 - 6, BRASS["hi"])
        px(img, x0 + 6, y0 - 5, BRASS["lo"])
        px(img, x0 + 7, y0 - 6, BRASS["mid"])


def blade(img, pts, tier, edge=None):
    """Металлическая часть многоугольником: заливка, светлая грань, тёмная кромка."""
    m = METAL[tier]
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=m["mid"] + (255,))
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        d.line([(ax, ay), (bx, by)], fill=m["lo"] + (255,))
    if edge:
        d.line(edge, fill=m["hi"] + (255,))
    if tier:                                                   # блик на стали
        cx = sum(p[0] for p in pts) // len(pts)
        cy = sum(p[1] for p in pts) // len(pts)
        px(img, cx, cy, (255, 255, 255))


def axe(img, t):
    handle(img, t, 13)
    blade(img, [(12, 3), (17, 2), (18, 8), (14, 9), (12, 7)], t, [(17, 3), (18, 7)])
    if t:
        px(img, 13, 5, BRASS["mid"])


def pick(img, t):
    handle(img, t, 12)
    blade(img, [(7, 4), (11, 5), (15, 4), (19, 9), (15, 7), (11, 8), (8, 7)], t, [(8, 4), (12, 5)])
    blade(img, [(15, 4), (17, 2), (18, 3), (16, 6)], t) if t else None   # кованый наконечник


def knife(img, t):
    handle(img, t, 6)
    blade(img, [(9, 10), (16, 3), (18, 3), (12, 11)], t, [(10, 9), (17, 3)])
    px(img, 10, 11, BRASS["mid"] if t else METAL[t]["lo"])
    px(img, 9, 12, BRASS["lo"] if t else METAL[t]["lo"])


def rod(img, t):
    w = WOOD[t]
    for i in range(16):                                        # длинное тонкое удилище
        px(img, GRIP[0] + i, GRIP[1] - i, w["mid"] if i % 3 else w["hi"])
    if t:
        for i in (2, 6, 10, 14):                               # кольца для лески
            px(img, GRIP[0] + i + 1, GRIP[1] - i + 1, BRASS["hi"])
        px(img, 6, 15, BRASS["mid"])                           # катушка
        px(img, 7, 15, BRASS["lo"])
        px(img, 6, 16, BRASS["lo"])
    for y in range(1, 10):                                     # леска
        px(img, 19, y, (220, 226, 232))
    px(img, 19, 10, (214, 70, 60))                             # поплавок


def sickle(img, t):
    handle(img, t, 7)
    m = METAL[t]
    d = ImageDraw.Draw(img)
    d.arc([7, 1, 19, 13], 180, 330, fill=m["lo"] + (255,), width=3)
    d.arc([8, 2, 18, 12], 185, 325, fill=m["mid"] + (255,), width=1)
    d.arc([7, 1, 19, 13], 200, 300, fill=m["hi"] + (255,), width=1)


def hammer(img, t):
    handle(img, t, 11)
    blade(img, [(11, 2), (15, 0), (19, 5), (15, 8)], t, [(12, 2), (15, 1)])


DRAW = {"axe": axe, "pick": pick, "knife": knife, "rod": rod, "sickle": sickle, "hammer": hammer}


def outline(img):
    """Тёмная обводка по краю силуэта — инструмент читается на любой земле."""
    out = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if img.getpixel((x, y))[3] == 0 and any(
                    0 <= x + dx < img.width and 0 <= y + dy < img.height and img.getpixel((x + dx, y + dy))[3] > 0
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), OUTLINE)
    return out


def sheet():
    img = Image.new("RGBA", (CELL * len(TOOLS), CELL * 2))
    for tier in (0, 1):
        for i, name in enumerate(TOOLS):
            cell = Image.new("RGBA", (CELL, CELL))
            DRAW[name](cell, tier)
            img.alpha_composite(outline(cell), (i * CELL, tier * CELL))
    return img


if __name__ == "__main__":
    s = sheet()
    s.save(OUT)
    if "--preview" in sys.argv:
        p = sys.argv[sys.argv.index("--preview") + 1]
        bg = Image.new("RGBA", (s.width * 8 + 20, s.height * 8 + 20), (52, 72, 50, 255))
        bg.alpha_composite(s.resize((s.width * 8, s.height * 8), Image.NEAREST), (10, 10))
        bg.save(p)
    print("tools", s.size)

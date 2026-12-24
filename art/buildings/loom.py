"""Ткацкий станок на лужайке Брода, нарисован пикселями в красках кузницы: python art/buildings/loom.py. Кадр и тень в assets/custom/props."""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/custom/props"
C = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in {
    "line": "2b2a24", "dark": "222b2b", "w0": "a17b50", "w1": "79573b", "w2": "624b36", "w3": "453c2a", "t1": "626f73", "t2": "62616b", "t3": "494752", "t4": "414f57", "t5": "34343e",
    "l0": "e4dabc", "l1": "cabd9c", "l2": "a7a396", "l3": "7f735f", "b1": "5c7c90", "b2": "41586c", "s1": "a7a396", "s2": "82818a", "s3": "494752", "f1": "b09c5a", "f2": "847440"}.items()}
ROOF = ("t2", "t4", "t2", "t4", "t4", "t2", "t4", "t2", "t2", "t4")      # чередование плиток, как на кузнице


def loom():
    im = Image.new("RGBA", (96, 78)); d = ImageDraw.Draw(im)
    box = lambda x, y, x1, y1, c: d.rectangle((x, y, x1, y1), fill=C[c])

    def post(x, y, y1):
        box(x, y, x + 3, y1, "w1"); box(x, y, x, y1, "w0"); box(x + 2, y, x + 2, y1, "w2"); box(x + 3, y, x + 3, y1, "w3")

    def beam(x, x1, y, h=4):
        box(x, y, x1, y + h - 1, "w1"); box(x, y, x1, y, "w0"); box(x, y + h - 2, x1, y + h - 2, "w2"); box(x, y + h - 1, x1, y + h - 1, "w3")

    box(20, 25, 76, 29, "dark")                                            # глубина под крышей
    for x in (15, 77):
        post(x, 25, 71); box(x, 25, x + 3, 28, "w3")
        box(x - 2, 70, x + 5, 74, "s3"); box(x - 1, 70, x + 4, 72, "s2"); box(x - 1, 70, x + 3, 70, "s1")
    d.polygon([(14, 3), (80, 3), (90, 23), (4, 23)], fill=C["t5"])
    for r in range(3):                                                     # крыша: крупная плитка со сдвигом, свет сверху слева
        y = 3 + r * 7; a = 14 - r * 4; b = 80 + r * 4; x = a - r % 2 * 5; i = r * 3
        while x < b:
            x1 = x + 9 + i % 3; x1 = b if x1 > b - 5 else x1; xa = max(x, a); c = ROOF[i % 10]
            d.polygon([(xa + 1, y), (x1, y), (x1 - 2, y + 6), (xa - 2, y + 6)], fill=C[c])
            d.line((xa + 1, y, x1 - 1, y), fill=C["s2" if c == "t2" else "t1"]); d.line((xa - 2, y + 6, x1 - 2, y + 6), fill=C["t5"]); d.line((x1, y + 1, x1 - 2, y + 6), fill=C["t5"])
            x = x1 + 1; i += 1
    box(5, 24, 88, 24, "dark")
    for x in (28, 64): post(x, 31, 72)                                     # станина
    beam(26, 69, 30)
    for i in range(32, 64): box(i, 34, i, 46, "l1" if i % 2 else "l3")     # нити основы
    box(32, 34, 63, 35, "l3")
    beam(30, 65, 46, 3)
    box(32, 49, 63, 60, "l1"); box(32, 49, 63, 49, "l3"); box(32, 50, 33, 60, "l0"); box(62, 50, 63, 60, "l2")       # готовая ткань
    for y in (52, 57): box(32, y, 63, y + 1, "b1"); box(62, y, 63, y + 1, "b2")
    box(32, 61, 63, 66, "l1"); box(32, 61, 63, 62, "l0"); box(32, 65, 63, 65, "l2"); box(32, 66, 63, 66, "l3")       # рулон
    for x in (28, 64): box(x, 61, x + 3, 66, "w2"); box(x, 61, x + 3, 61, "w0"); box(x, 66, x + 3, 66, "line")
    for x in (36, 57): box(x, 71, x + 2, 74, "w3"); box(x, 71, x, 73, "w2")                                          # лавка
    beam(33, 62, 68, 4)
    for i, h in enumerate((5, 8, 6, 9, 7, 5)): box(2 + i * 2, 63 - h, 3 + i * 2, 64, "f1" if i % 2 else "f2")       # корзина со льном
    d.polygon([(0, 63), (15, 63), (13, 74), (2, 74)], fill=C["w2"]); box(0, 63, 15, 64, "w1"); box(0, 63, 14, 63, "w0")
    box(1, 68, 14, 68, "w3"); box(2, 74, 13, 74, "line"); d.line((14, 65, 13, 73), fill=C["w3"]); d.line((2, 66, 3, 72), fill=C["w1"])
    for y, a, b, c in ((69, "b1", "b1", "b2"), (64, "l0", "l1", "l3")):                                              # сложенная ткань
        box(82, y, 94, y + 4, b); box(82, y, 94, y, a); box(82, y + 4, 94, y + 4, c); box(94, y, 94, y + 4, c)
    return im


def shade(im):                                                             # тень от подошвы вправо, как у соседних построек
    out = Image.new("RGBA", (im.width + 48, im.height)); a = im.getchannel("A").load(); p = out.load()
    for y in range(20, im.height - 4):
        up = im.height - 4 - y
        for x in range(im.width):
            if a[x, y]:
                p[x + int(up * .8), im.height - 4 - int(up * .35)] = (8, 10, 20, 95)
    return out


if __name__ == "__main__":
    im = loom(); im.save(OUT / "loom.png", optimize=True); shade(im).save(OUT / "loom_shadow.png", optimize=True)

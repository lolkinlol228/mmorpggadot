"""Знаки над людьми и местами: python art/ui/signs.py -> assets/custom/ui/signs.png + signs.json (порядок).
Табличка-облачко из пергамента с хвостиком вниз, внутри рисунок 11x11. Второй ряд — под курсором или рядом с героем."""
import json
from pathlib import Path

from PIL import Image

OUT = Path("assets/custom/ui")
W, H = 17, 20
C = dict(zip("krRoyYbBcgGwsSnNp", ["3a2520", "d2493f", "8e2c34", "ee8a30", "eeb03a", "ffe48e", "3f86c8", "28508a", "9adcf6", "58a84c", "2e6a40", "fffaec",
                                  "a4a8b6", "5c6074", "a86c3e", "6e4229", "8a5cc4"]))
ICONS = {
    "talk": ["...........", "...........", "...........", "...........", ".kk..kk..kk", ".kk..kk..kk", "...........", "...........", "...........", "...........", "..........."],
    "quest": ["....kkk....", "...krrrk...", "...krrrk...", "...krrrk...", "...krrrk...", "....krk....", "....krk....", "....kkk....", "...krrrk...", "...krrrk...", "....kkk...."],
    "bank": [".kkkkkkkkk.", "knnnnnnnnnk", "knNNNNNNNnk", "kyyyyyyyyyk", "kkkkkykkkkk", "knnnyYynnnk", "knnnkykNnnk", "knnnnnnnnnk", "knNNNNNNNnk", "kkkkkkkkkkk", "..........."],
    "shop": ["....kkk....", "....knk....", "....kck....", "...kcwck...", "..kcccwck..", ".krrrrrrrk.", ".krYrrrrRk.", ".krrrrrrRk.", ".krrrrrRRk.", "..kRRRRRk..", "...kkkkk..."],
    "market": ["....kkkkk..", "...kYYYyyk.", "...kyyyyyk.", "...kkkkkkk.", ".kkkkkyyyk.", "kYYYyykkkk.", "kyyyyykyyyk", "kkkkkkkkkkk", "kYYYyykyyyk", "kyyyyykyyyk", ".kkkkkkkkk."],
    "work": ["..kkkkkk...", ".kwsssSSk..", ".ksssSSSk..", "..kkknkkk..", "....knk....", "....knk....", "....knk....", "....knk....", "....knk....", "....kNk....", "....kkk...."],
    "travel": ["...kkkkk...", "..kcccbbk..", ".kcwwcbBBk.", "kcwk.kcbBBk", "kcck..kcbBk", "kcbBk.kcbBk", "kbbBkkcwbBk", "kbbBBccwbBk", ".kbbBBBBBk.", "..kbBBBBk..", "...kkkkk..."],
    "fish": ["...........", "....kkkk...", "..kkccbbk.k", ".kcccbbbbkb", "kckcbbbbBbk", "kccbbbbBBBk", ".kwwbbbBkBk", "..kkwwbk.kk", "....kkk....", "...........", "..........."],
    "enter": ["..kkkkkkk..", ".ksssssSSk.", "kssSSSSSsSk", "ksSkkkkkSSk", "ksSkkkkkSSk", "ksSkkykkSSk", "ksSkkyykSSk", "yyyyyyyySSk", "ksSkkyykSSk", "ksSkkykkSSk", "kkkkkkkkkkk"],
    "leave": ["..kkkkkkk..", ".ksssssSSk.", "kssSSSSSsSk", "ksSwwwwwSSk", "ksSwywwwSSk", "ksSyywwwSSk", "kyyyyyyyyyy", "ksSyywwwSSk", "ksSwywwwSSk", "ksSwwwwwSSk", "kkkkkkkkkkk"],
    "camp": [".....k.....", "....kok....", "....koyk...", "...kooyk...", "..kooyyok..", "..koyYYok..", "..koyYyok..", "...koyok...", ".kkkkkkkkk.", "knNnkkknNnk", ".kkk...kkk."],
    "water": [".....k.....", "....kck....", "....kck....", "...kcbbk...", "...kcbbk...", "..kcbbbbk..", ".kcwbbbbBk.", ".kcwbbbbBk.", ".kcbbbbBBk.", "..kbbBBBk..", "...kkkkk..."],
    "luck": ["...kk.kk...", "..kggkggk..", ".kgwggwggk.", ".kggggggGk.", "..kgggGGk..", ".kgggkgggk.", ".kgwggwgGk.", ".kggGkgGGk.", "..kkkgkkk..", "....kGk....", ".....k....."],
    "chest": ["...kkkkk...", "..kYyyyyk..", ".kkkkkkkkk.", "knnnnnnnnnk", "knNNNNNNNnk", "kkkkyYykkkk", "knnnykynnnk", "knnnkkknnnk", "knNNNNNNNnk", "kkkkkkkkkkk", "..........."],
    "push": ["...........", "......kkkk.", ".....ksssSk", "..k.kswssSS", "..ykkssssSS", "yyyyksssSSS", "yyyyksssSSS", "..ykkssSSSS", "..k.kSSSSSk", ".....kSSSk.", "......kkk.."],
    "look": ["..kkkk.....", ".kccwck....", "kccwwcck...", "kcwwcccbk..", "kcwccccbk..", "kccccccbk..", ".kcccbbk...", "..kkkkknk..", "......knnk.", ".......knNk", "........kk."],
    "hand": ["....kk.....", "...kwwk....", "...kwwkkk..", "...kwwkwwk.", "...kwwkwwkk", ".kkkwwwwwwk", "kwwkwwwwwwk", "kwwwwwwwwwk", ".kwwwwwwwk.", "..kwwwwwk..", "...kkkkk..."],
    "home": [".....k.....", "....krk....", "...krrrk...", "..krrrrRk..", ".krrrrrRRk.", "kkkkkkkkkkk", ".knnnnnnnk.", ".knkkkcckk.", ".knkNkcckk.", ".knkNknnnk.", ".kkkkkkkkk."],
    "frame": ["kkkkkkkkkkk", "kyyyyyyyyyk", "kykkkkkkkyk", "kykcckkckyk", "kykckwwkkyk", "kykckwwkkyk", "kykkppppkyk", "kykkppppkyk", "kykkkkkkkyk", "kyyyyyyyyyk", "kkkkkkkkkkk"],
    "barrel": ["..kkkkkkk..", ".knnNNNnnk.", ".kkkkkkkkk.", "knnnNnnNnnk", "kssssssSSSk", "knnnNnnNnNk", "knwnNnnNnNk", "kssssssSSSk", ".knnNnnNNk.", ".kkkkkkkkk.", "..........."],
    "fire": [".....k.....", "....kok..k.", "...kook.kok", "...koookook", "..koooyoook", ".kooyyyyook", ".koyYYYyook", ".koyYwYyok.", ".koyYwYyok.", "..koyYyok..", "...kkkkk..."],
    "flower": ["...kkkkk...", "..krrkrrk..", ".krrrrrrrk.", ".krrkyyrrk.", "..kryyyrk..", ".krrkyyrrk.", "..krrkrrk..", "...kkgkk...", ".kk.kgkkk..", ".kggkgkggk.", "..kkkgkkk.."],
    "boat": ["....kk.....", "....kwk....", "....kwwk...", "....kwwwk..", "....kwwwwk.", "....kkkkkk.", "kkkkkNkkkkk", "knnnnnnnnnk", ".knNNNNNnk.", "bbkkkkkkkbb", ".bb..bb..b."],
    "paw": ["...kk.kk...", "..kNkkkNk..", "..kNNkNNk..", "kk.kk.kk.kk", "kNk.....kNk", "kNkkkkkkkNk", ".kkNNNNNkk.", "..kNNNNNk..", ".kNNNNNNNk.", ".kNNkkkNNk.", "..kk...kk.."],
    "mushroom": ["...kkkkk...", ".kkrrrrrkk.", ".krwwrrwrk.", "krrwwrrrrRk", "krrrrrwwrRk", "kRrrrrwwRRk", ".kkkkkkkkk.", "...kwwsk...", "...kwwsk...", "...kwssk...", "....kkk...."],
    "dig": ["........kk.", ".......kNnk", "......knNk.", ".....knk...", ".k..knk....", "kskknk.....", "kwsskk.....", "kwsssk.....", "kwwsSk.....", ".kwsSk.....", "..kkk......"],
    "bell": [".....k.....", "....kyk....", "...kYyyk...", "..kYyyyyk..", "..kYyyyok..", "..kYyyyok..", "..kYyyyok..", ".kYyyyyook.", "kkkkkkkkkkk", "....kok....", "....kkk...."],
    "pick": ["..kkkkkk...", ".kwwssSSkk.", "..kkkkssSSk", ".....knkSSk", "....knnkkSk", "...knnk.kSk", "..knnk..kSk", ".knnk...kSk", "knnk.....k.", "kNk........", ".k........."],
    "cloth": ["...........", "..kkkkkkk..", ".kwwwwwwwk.", "kwccwwwwwsk", "kkkkkkkkkwk", "kwwwwwwskwk", "kbbbbbbBkwk", "kwwwwwwskk.", "kbbbbbbBk..", "kwwwwwwsk..", ".kkkkkkkk.."],
}
hx = lambda s: tuple(int(s[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def plate(on):
    """Облачко: тёмный край, латунная кайма, пергамент со светом слева сверху."""
    im = Image.new("RGBA", (W, H))
    p = im.load()
    rim, fill, light, low = (("fff0b0", "fff6d8", "ffffff", "f6dfa0") if on else ("c08a48", "ecd9ac", "f8ebc6", "d4b981"))
    for y in range(W):
        for x in range(W):
            cx, cy = min(x, W - 1 - x), min(y, W - 1 - y)
            if cx + cy < 2:
                continue
            edge = cx == 0 or cy == 0 or cx + cy == 2
            ring = cx == 1 or cy == 1 or cx + cy == 3
            p[x, y] = hx("24161a" if edge else rim if ring else light if y == 2 or x == 2 else low if y == W - 3 or x == W - 3 else fill)
    for i, half in enumerate((3, 2, 1, 0)):                  # хвостик
        y = W - 1 + i
        for x in range(W // 2 - half, W // 2 + half + 1):
            if y < H:
                p[x, y] = hx("24161a" if abs(x - W // 2) == half or i == 3 else rim)
    return im


def main():
    sheet = Image.new("RGBA", (W * len(ICONS), H * 2))
    for row in (0, 1):
        for i, (name, art) in enumerate(ICONS.items()):
            assert len(art) == 11 and all(len(r) == 11 for r in art), (name, [len(r) for r in art])
            im = plate(row)
            for y, line in enumerate(art):
                for x, ch in enumerate(line):
                    if ch != ".":
                        im.putpixel((x + 3, y + 3), hx(C[ch]))
            sheet.paste(im, (i * W, row * H))
    sheet.save(OUT / "signs.png")
    (OUT / "signs.json").write_text(json.dumps(list(ICONS)), encoding="utf-8")
    return sheet


if __name__ == "__main__":
    main()

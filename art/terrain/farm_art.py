"""Пугало в четырёх поворотах, дощечки со знаками, ворона и люк погреба: python art/terrain/farm_art.py"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "custom" / "props"


def c(s):
    return [int(s[i:i + 2], 16) for i in (0, 2, 4)] + [255]


def pixels(rows, colors):
    img = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, row in enumerate(rows):
        for x, k in enumerate(row):
            if k != ".":
                img[y, x] = c(colors[k])
    return img


def scarecrow():
    front = np.array(Image.open(OUT / "scarecrow.png").convert("RGBA"))
    back = front.copy()                                    # затылок: лица нет, только солома
    head = back[12:18, 10:20]
    solid = head[..., 3] > 0
    tones = np.array([c("5a3f28"), c("7d5a30"), c("9a7338")], np.uint8)
    yy, xx = np.indices(solid.shape)
    head[solid] = tones[(xx * 2 + yy) % 3][solid]
    side = front.copy()                                    # боком: одна рука, вытянутая туда, куда смотрит
    side[15:30, 0:11] = 0
    sleeve = [("a8543f", 16), ("8c4237", 17), ("6d342f", 18)]
    for tone, y in sleeve:
        side[y, 22:27] = c(tone)
    for x, y, tone in [(27, 15, "d9a84e"), (27, 16, "d9a84e"), (27, 17, "b8823c"), (28, 16, "e8c068"), (28, 17, "d9a84e"), (29, 16, "e8c068"), (30, 16, "d9a84e"), (29, 18, "b8823c"), (28, 14, "d9a84e"), (27, 19, "b8823c")]:
        side[y, x] = c(tone)
    side[19:30, 24:32] = 0
    face = side[12:18, 10:14]
    face[face[..., 3] > 0] = c("5a3f28")
    Image.fromarray(np.concatenate([side, front, side[:, ::-1], back], 1)).save(OUT / "scarecrow_turn.png")


def signs():
    board = ["..............", ".bbbbbbbbbbbb.", "baaaaaaaaaaaab", "baaaaaaaaaaaab", "baaaaaaaaaaaab", "baaaaaaaaaaaab", "baaaaaaaaaaaab", "baaaaaaaaaaaab", "baaaaaaaaaaaab", ".bbbbbbbbbbbb.", "......bb......", "......bb......"]
    marks = [["w.....w.", "ww...ww.", ".ww.ww..", "..www...", "...w....", "........"],
             [".wwwww..", ".wwwww..", "..www...", "..www...", "...w....", "...w...."],
             ["...w....", "..www...", ".wwwww..", ".wwwww..", "..www...", "........"],
             ["...w....", "..ww.w..", ".www.ww.", ".wwwwww.", "..wwww..", "........"]]
    tint = ["e8dcae", "f0ead8", "8cc4e8", "f09048"]
    sheet = []
    for m, t in zip(marks, tint):
        b = pixels(board, {"a": "6b4a2e", "b": "3a281c"})
        for y, row in enumerate(m):
            for x, k in enumerate(row):
                if k == "w":
                    b[y + 2, x + 3] = c(t)
        sheet.append(b)
    Image.fromarray(np.concatenate(sheet, 1)).save(OUT / "scare_signs.png")


def crow():
    a = ["..kk.......", ".kgkk......", "yykkkk.....", "..kkkkkk...", "..kkgkkkkk.", "...kkkkk.kk", "....kkk....", "....y.y...."]
    Image.fromarray(pixels(a, {"k": "1c1b24", "g": "4c5068", "y": "c08a3a"})).save(OUT / "crow.png")


def hatch():
    h, w = 20, 30
    out = []
    for opened in (False, True):
        img = np.zeros((h, w, 4), np.uint8)
        img[3:18, 1:29] = c("2b2420")
        for x in range(2, 28):
            for y in range(4, 17):
                plank = (x - 2) // 5
                tone = ["7a5636", "6b4a2e", "825e3c"][plank % 3]
                if (x - 2) % 5 == 4:
                    tone = "3a281c"
                img[y, x] = c(tone)
        for y in (6, 13):
            img[y, 2:28] = c("55585e")
            img[y + 1, 2:28] = c("33353b")
        img[9:12, 13:17] = c("8d9096")
        img[10, 14:16] = c("2b2420")
        if opened:
            img[4:17, 2:28] = c("12100f")
            for i, y in enumerate((6, 9, 12)):              # лестница вниз
                img[y, 9 + i:21 - i] = c(["7a5636", "5a4029", "3a281c"][i])
            img[0:4, 1:29] = c("6b4a2e")
            img[3, 1:29] = c("3a281c")
        out.append(img)
    Image.fromarray(np.concatenate(out, 1)).save(OUT / "cellar_hatch.png")


scarecrow()
signs()
crow()
hatch()

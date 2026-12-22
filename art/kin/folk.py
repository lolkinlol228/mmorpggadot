"""Жители: тело и лицо общие с героями, своё у каждого - одежда, вещь в руках и занятие.
python art/kin/folk.py собирает по ленте кадров на жителя и folk.json с порядком и длительностью."""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

import hero
from layer import CELL, ROLES, Layer, polar
from palette import EYES, FUR, HAIR, INK, R, SKIN
from poses import DOWN, SIDE, WIDE, pose
from races import BUILDS
from weapons import bar

OUT = Path(__file__).resolve().parents[2] / "assets/custom/kin/folk"


class Doll:
    """Складывает слои одного кадра снизу вверх."""

    def __init__(self, race, row, sex="m", gaze=0, **kw):
        """Голова не двигается: дышат плечи и руки, а в сторону смотрят только глаза (gaze)."""
        hero.use(race)
        kw["head"] = (0, -kw.get("bob", 0))
        self.gaze = gaze
        self.row, self.sex, self.p = row, sex, pose(row, **kw)
        self.a = np.zeros((CELL, CELL, 4), np.uint8)
        self.x, self.y, self.hx, self.hy = hero.anchors(self.p)

    def put(self, *layers):
        for d in layers:
            m = d.a[..., 3] > 0
            self.a[m] = d.a[m]
        return self

    def new(self):
        d = Layer()
        self.extra = d
        return d

    def hand(self, main=True):
        return hero.hand(self.p, self.row, main)[1]

    def legs(self, boots=True):
        self.put(hero.legs(self.p, self.row, "", self.sex))
        return self.put(hero.legs(self.p, self.row, "feet", self.sex)) if boots else self

    def torso(self, outfit=""):
        return self.put(hero.torso(self.p, self.row, outfit, self.sex))

    def head(self, hair="", beard="", ears=False, scarf=True):
        p, row = self.p, self.row
        self.put(hero.head(p, row), hero.eyes(dict(p, head=(self.gaze, p["head"][1])), row, self.sex))
        if scarf:
            self.put(hero.scarf(p, row))
        if beard:
            self.put(hero.beard(p, row, beard))
        if hair:
            self.put(hero.hair(p, row, hair))
        return self.put(hero.ears(p, row, self.sex)) if ears else self

    def arm(self, main, outfit="", sleeve=None):
        old = hero.B
        if sleeve:
            hero.B = dict(old, sleeve=sleeve)
        self.put(hero.arm(self.p, self.row, main, outfit, self.sex))
        hero.B = old
        return self

    def fist(self, main):
        return self.put(hero.fist(self.p, self.row, main))


def spear(x, foot, top):
    d = Layer()
    d.part("wood", ("l", [(x, top + 6), (x, foot)], 1))
    d.part("steel", ("p", [(x, top), (x + 1, top + 3), (x, top + 6), (x - 1, top + 3)]))
    return d


def crest(x, y, w=4):
    """Щит города: золотой ромб на красном поле."""
    d = Layer()
    d.part("cloth", ("p", [(x - w, y - 5), (x + w, y - 5), (x + w, y + 1), (x, y + 6), (x - w, y + 1)]))
    d.part("gold", ("p", [(x, y - 3), (x + 2, y), (x, y + 2), (x - 2, y)]), line=False)
    return d


# ---------- Горн: куёт на наковальне, она стоит перед ним на земле
def gorn(hit=None, bob=0, wipe=False, shut=False):
    main, ang = {None: ((-9, 4), 236), "up": ((-9, -5), 258), "top": ((-7, -7), 285), "down": ((-7, -1), 22), "lift": ((-9, 1), 252)}[hit]
    if wipe:
        main, ang = (-9, 0), 100
    k = Doll("dwarf", DOWN, main=main, off=(5, -5) if wipe else (8, 5), bob=bob + (1 if hit == "down" else 0), shut=shut)
    x, y = k.x, k.y
    k.legs().torso()
    d = k.new()                                                        # фартук с карманом под клещи
    d.part("leather", ("p", [(x - 4, y), (x + 3, y), (x + 5, 43), (x - 6, 43)]))
    d.part("leather", ("r", [x - 7, y + 5, x + 6, y + 5]), line=False, tone=2)
    d.dots("steel", 1, (x + 1, y + 6), (x + 1, y + 7), (x + 3, y + 6), (x + 3, y + 7))
    k.put(d).head("short", "full", scarf=False)
    d = Layer()
    d.part("cloth", ("r", [k.hx - 7, k.hy - 10, k.hx + 6, k.hy - 9]))
    k.put(d)
    h = k.hand()
    if not wipe:                                                       # раскалённая заготовка в клещах
        g = k.hand(False)
        d = Layer()
        d.part("iron", ("l", [g, (x + 4, 38)], 1))
        d.part("fire", ("r", [x - 3, 37, x + 3, 38]), tone=0 if hit == "down" else 1)
        k.put(d)
    k.arm(False, sleeve="skin").fist(False)
    d = Layer()
    d.part("wood", bar(h, ang, -3, 9, 0.6))
    d.part("iron", bar(h, ang, 7, 11, 4))
    d.dots("steel", 0, polar(h, ang, 11, -2), polar(h, ang, 11, -1))
    k.put(d).arm(True, sleeve="skin").fist(True)
    if hit == "down":
        d = Layer()
        d.dots("fire", 0, (x - 7, 36), (x + 7, 35), (x + 10, 38), (x - 4, 33), (x + 4, 32))
        d.dots("fire", 1, (x - 9, 39), (x + 8, 33), (x + 12, 36), (x + 1, 34))
        k.put(d)
    return k


# ---------- Мира: лоток с хлебом на ремне, зовёт рукой
def mira(wave=0, bob=0, tray=0, shut=False):
    main = {0: (-9, 7 - tray), 1: (-10, -2), 2: (-12, -4), 3: (-8, -4)}[wave]
    k = Doll("elf", DOWN, "f", main=main, off=(8, 7 - tray), bob=bob, shut=shut)
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    k.put(hero.locks(k.p, DOWN, "long")).legs()
    d = k.new()
    d.part("cloth", ("p", [(x - 4, y + 5), (x + 3, y + 5), (x + 7, 43), (x - 8, 43)]))
    d.part("cloth", ("r", [x - 4, y - 1, x + 3, y + 6]))
    d.part("linen", ("p", [(x - 3, y + 6), (x + 2, y + 6), (x + 4, 41), (x - 5, 41)]))
    d.dots("cloth", 0, *[(i, 40) for i in range(x - 4, x + 4, 2)])
    k.put(d).head("bob", scarf=False)
    d = Layer()                                                        # косынка с вышивкой, узел сбоку
    d.part("moss", ("p", [(hx + 6, hy - 8), (hx + 10, hy - 6), (hx + 9, hy - 3)]))
    d.part("moss", ("p", [(hx - 7, hy - 7), (hx - 7, hy - 11), (hx - 4, hy - 14), (hx + 3, hy - 14), (hx + 6, hy - 11), (hx + 6, hy - 7),
                          (hx + 3, hy - 10), (hx, hy - 11), (hx - 4, hy - 10)]))
    d.dots("gold", 0, (hx - 5, hy - 10), (hx - 2, hy - 12), (hx + 2, hy - 12), (hx + 5, hy - 10))
    d.dots("blush", 1, (hx - 4, hy - 3), (hx + 3, hy - 3))
    k.put(d, hero.ears(k.p, DOWN, "f"))
    t = y + 8 - tray
    d = Layer()
    d.part("leather", ("l", [(x - 4, y - 1), (x - 6, t)], 1), ("l", [(x + 3, y - 1), (x + 5, t)], 1), line=False, tone=2)
    d.part("gold", ("e", [x - 7, t - 4, x - 2, t]), ("e", [x + 1, t - 4, x + 6, t]))
    d.part("gold", ("e", [x - 3, t - 5, x + 2, t]))
    d.dots("gold", 2, (x - 5, t - 3), (x - 1, t - 4), (x + 1, t - 3), (x + 4, t - 3))
    d.part("wood", ("r", [x - 8, t, x + 7, t + 1]))
    for m in (False, True):
        k.arm(m, sleeve="linen")
    return k.put(d).fist(False).fist(True)


# ---------- стражники: копьё у прохода, щит с гербом
def guard(kind=0, look=0, lift=0, bob=0, shut=False):
    s = 1 if kind == 0 else -1                                         # копьё со стороны прохода, щит у башни
    spot = (s * 9 - (s > 0), 5 - lift)
    rest = (-s * 7, 6)
    kw = dict(main=spot, off=rest) if s < 0 else dict(main=rest, off=spot)
    k = Doll("human", DOWN, bob=bob, gaze=look, shut=shut, **kw)
    k.legs().torso("armor")
    d = k.new()                                                        # накидка цветов города
    d.part("cloth", ("p", [(k.x - 3, k.y + 7), (k.x + 2, k.y + 7), (k.x + 3, 42), (k.x - 4, 42)]))
    d.dots("gold", 1, *[(i, 41) for i in range(k.x - 3, k.x + 3)])
    k.put(d).head("", "moustache" if kind else "stubble")
    k.put(hero.hat(k.p, DOWN, "helm"))
    d = Layer()                                                        # гребень шлема
    d.part("cloth", ("p", [(k.hx - 2, k.hy - 14), (k.hx - 1, k.hy - 17), (k.hx + 1, k.hy - 17), (k.hx + 1, k.hy - 14)]))
    k.put(d)
    main = s < 0
    k.arm(not main, "armor").fist(not main)
    g = k.hand(not main)
    k.put(crest(g[0], g[1] - 1))
    h = k.hand(main)
    pole = spear(h[0], 45 - lift, 7 - lift)
    f = Layer()                                                        # вымпел качается от ветра
    f.part("cloth", ("p", [(h[0] + s, 14 - lift), (h[0] + s * 6, 15 - lift + (bob > 0)), (h[0] + s, 18 - lift)]))
    k.arm(main, "armor").put(f, pole)
    return k.fist(main)


def guardess(sway=0, turn=0, bob=0, shut=False, lift=0):
    k = Doll("felin", SIDE, "f", main=(-1, 8), off=(9, 5 - lift), bob=bob, gaze=-turn, shut=shut)
    k.put(hero.tail(k.p, SIDE, sway)).legs()
    h = k.hand(False)                                                  # копьё в дальней руке, морда открыта
    f = Layer()
    f.part("cloth", ("p", [(h[0] + 1, 14 - lift), (h[0] + 6, 15 - lift + (sway in (2, 3, 4))), (h[0] + 1, 18 - lift)]))
    k.arm(False, "armor").put(f, spear(h[0], 45 - lift, 7 - lift)).fist(False).torso("armor")
    d = k.new()
    d.part("cloth", ("p", [(k.x - 3, k.y + 7), (k.x + 2, k.y + 7), (k.x + 3, 42), (k.x - 4, 42)]))
    d.dots("gold", 1, *[(i, 41) for i in range(k.x - 3, k.x + 3)])
    k.put(d).head("tail").put(hero.locks(k.p, SIDE, "tail"))
    d = Layer()                                                        # налобник: уши свободны
    d.part("steel", ("p", [(k.hx - 6, k.hy - 9), (k.hx + 7, k.hy - 9), (k.hx + 6, k.hy - 12), (k.hx - 5, k.hy - 12)]))
    d.dots("gold", 0, (k.hx + 5, k.hy - 10), (k.hx + 5, k.hy - 11))
    k.put(d, hero.ears(k.p, SIDE, "f"))
    return k.arm(True, "armor").put(crest(k.x - 3, k.y + 8, 3))                            # щит висит на ближнем боку


# ---------- Лина: чертит карту
def lina(pen=None, bob=0, shut=False):
    k = Doll("human", SIDE, "f", main={None: (6, 6)}.get(pen, (6 + (pen or 0), 4)), off=(8, 6), bob=bob, shut=shut)
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    d = k.new()                                                        # тубус со свёртками за спиной
    for a, b in ((-9, -9), (-6, -11)):
        d.part("linen", ("l", [(x + a, y + b + 3), (x - 4, y + 7)], 2))
        d.dots("cloth", 1, (x + a, y + b + 3), (x + a + 1, y + b + 3))
    d.part("leather", ("p", [(x - 9, y + 1), (x - 5, y - 1), (x - 1, y + 8), (x - 4, y + 10)]))
    k.put(d).legs().arm(False).torso()
    k.head("tail").put(hero.locks(k.p, SIDE, "tail"))
    d = Layer()
    d.part("cloth", ("p", [(hx - 9, hy - 10), (hx - 7, hy - 14), (hx, hy - 16), (hx + 6, hy - 14), (hx + 8, hy - 10), (hx, hy - 9)]))
    d.dots("cloth", 0, (hx - 3, hy - 14), (hx - 2, hy - 14), (hx - 1, hy - 14))
    d.dots("gold", 0, (hx + 4, hy - 12), (hx + 4, hy - 11))
    k.put(d)
    g = k.hand(False)
    d = Layer()                                                        # развёрнутый лист на планшете
    d.part("wood", ("p", [(g[0] - 5, g[1] + 2), (g[0] + 5, g[1] - 2), (g[0] + 6, g[1] - 1), (g[0] - 4, g[1] + 3)]))
    d.part("linen", ("p", [(g[0] - 5, g[1] + 1), (g[0] - 2, g[1] - 4), (g[0] + 7, g[1] - 7), (g[0] + 5, g[1] - 2)]), tone=0)
    d.dots("cloth", 1, (g[0] - 1, g[1] - 2), (g[0], g[1] - 3), (g[0] + 2, g[1] - 3), (g[0] + 4, g[1] - 5))
    d.dots("slate", 1, (g[0] + 1, g[1] - 4), (g[0] + 3, g[1] - 4), (g[0] + 4, g[1] - 3))
    k.put(d).arm(True).fist(True)
    if pen is not None:
        h = k.hand()
        d = Layer()
        d.part("white", ("p", [(h[0], h[1] - 1), (h[0] - 2, h[1] - 6), (h[0] - 1, h[1] - 7), (h[0] + 1, h[1] - 3)]))
        k.put(d).fist(True)
    return k


# ---------- Лука: дозорный с островка, худой, в промокшем плаще, опирается на жердь
def luka(sway=0, bob=0, shut=False, look=0):
    k = Doll("felin", DOWN, main=(-10, 5), off=(7, 6), bob=bob, gaze=look, shut=shut)
    k.legs().torso("jerkin")
    d = k.new()                                                        # плащ города, выцветший и рваный
    d.part("moss", ("p", [(k.x - 6, k.y + 1), (k.x + 5, k.y + 1), (k.x + 6, 41), (k.x + 3, 39), (k.x + 1, 42), (k.x - 2, 39), (k.x - 4, 42), (k.x - 7, 40)]), dark=2)
    d.dots("gold", 1, (k.x - 1, k.y + 3), (k.x, k.y + 3))
    k.put(d).head("", "stubble").put(hero.ears(k.p, DOWN, "m"))
    h = k.hand(True)
    d = Layer()                                                        # жердь, на верхушке тряпка-метка
    d.part("wood", ("l", [(h[0], 5), (h[0], 45)], 2))
    d.part("cloth", ("p", [(h[0] - 1, 7), (h[0] - 6, 8 + (sway in (2, 3))), (h[0] - 1, 12)]))
    return k.arm(False, "jerkin").fist(False).arm(True, "jerkin").put(d).fist(True)


# ---------- Старый Ив: протирает кружку
# ---------- трое у западных ворот: возчик с кнутом, меняла со счётами, сапожник с сапогом
def suspect(kind, sway=0, bob=0, shut=False, look=0):
    race = ("human", "dwarf", "human")[kind]
    k = Doll(race, DOWN, main=(-9, 6), off=(7, 6), bob=bob, gaze=look, shut=shut)
    k.legs().torso(("jerkin", "", "")[kind])
    d = k.new()
    if kind == 0:                                                      # широкий кушак
        d.part("cloth", ("p", [(k.x - 6, k.y + 8), (k.x + 6, k.y + 8), (k.x + 6, k.y + 10), (k.x - 6, k.y + 10)]))
    elif kind == 1:                                                    # жилет менялы и цепочка
        d.part("moss", ("p", [(k.x - 6, k.y + 1), (k.x - 2, k.y + 1), (k.x - 3, k.y + 10), (k.x - 6, k.y + 10)]), ("p", [(k.x + 2, k.y + 1), (k.x + 6, k.y + 1), (k.x + 6, k.y + 10), (k.x + 3, k.y + 10)]))
        d.dots("gold", 1, *[(k.x - 2 + v, k.y + 6 + (v in (1, 2))) for v in range(4)])
    else:                                                              # кожаный фартук
        d.part("wood", ("p", [(k.x - 4, k.y + 3), (k.x + 4, k.y + 3), (k.x + 5, k.y + 14), (k.x - 5, k.y + 14)]), dark=2)
    k.put(d).head(("short", "short", "short")[kind], ("full", "full", "stubble")[kind], scarf=False)
    h = k.hand(True)
    d = Layer()
    if kind == 0:
        d.part("wood", ("l", [(h[0], h[1] + 2), (h[0] - 2, h[1] - 12)], 1))
        d.part("moss", ("l", [(h[0] - 2, h[1] - 12), (h[0] - 6, h[1] - 9 + (sway in (2, 3))), (h[0] - 6, h[1] - 2)], 1))
    elif kind == 1:
        d.part("gold", ("l", [(h[0] - 5, h[1] - 3), (h[0] + 4, h[1] - 3)], 1), ("l", [(h[0], h[1] - 7), (h[0], h[1] + 1)], 1))
        d.part("gold", ("e", [h[0] - 7, h[1] + 1 + (sway in (2, 3)), h[0] - 3, h[1] + 3 + (sway in (2, 3))]), ("e", [h[0] + 2, h[1] + 2 - (sway in (2, 3)), h[0] + 6, h[1] + 4 - (sway in (2, 3))]))
    else:
        d.part("wood", ("p", [(h[0] - 4, h[1] - 7), (h[0], h[1] - 7), (h[0], h[1] - 1), (h[0] + 3, h[1]), (h[0] + 3, h[1] + 2), (h[0] - 4, h[1] + 2)]))
    outfit = "jerkin" if kind == 0 else ""
    return k.arm(False, outfit).fist(False).arm(True, outfit).put(d).fist(True)


# ---------- Перекрёсток: весовщица с гирей, хранитель с ключами, торговка с пузырьком, напёрсточник, хозяйка круга, конюх
CROSS = {"agata": ("felin", "f"), "bruno": ("dwarf", "m"), "zarina": ("elf", "f"), "lis": ("goblin", "m"), "marta": ("orc", "f"), "savva": ("human", "m")}


def cross(who, sway=0, bob=0, shut=False, look=0, lift=0):
    race, sex = CROSS[who]
    k = Doll(race, DOWN, sex, main=(-8, 6 - lift), off=(7, 6), bob=bob, gaze=look, shut=shut)
    if who == "agata":
        k.put(hero.tail(k.p, DOWN, sway))
    k.legs().torso("jerkin" if who in ("savva", "marta") else "")
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    d = k.new()
    if who == "agata":                                                 # серый передник с кармашком для гирек
        d.part("linen", ("p", [(x - 4, y + 2), (x + 3, y + 2), (x + 5, y + 13), (x - 6, y + 13)]), dark=1)
        d.part("steel", ("r", [x - 2, y + 7, x + 2, y + 9]))
    elif who == "bruno":                                               # бархатный жилет, широкий пояс, пряжка
        d.part("violet", ("p", [(x - 7, y), (x - 2, y), (x - 3, y + 6), (x - 7, y + 6)]), ("p", [(x + 1, y), (x + 6, y), (x + 6, y + 6), (x + 2, y + 6)]))
        d.part("leather", ("r", [x - 7, y + 5, x + 6, y + 7]))
        d.part("gold", ("r", [x - 2, y + 5, x + 1, y + 7]))
    elif who == "zarina":                                              # юбка до земли и платок с монетками
        d.part("cloth", ("p", [(x - 5, y + 6), (x + 4, y + 6), (x + 7, 43), (x - 8, 43)]), lit=1, dark=2)
        d.part("violet", ("p", [(x - 6, y + 5), (x + 5, y + 5), (x + 1, y + 11), (x - 2, y + 9)]))
        d.dots("gold", 0, (x - 4, y + 7), (x - 1, y + 9), (x + 1, y + 10), (x + 3, y + 7))
    elif who == "lis":                                                 # клетчатая жилетка
        d.part("cloth", ("p", [(x - 6, y), (x + 5, y), (x + 5, y + 6), (x - 6, y + 6)]))
        d.dots("gold", 1, *[(x + i, y + j) for i in range(-5, 5, 2) for j in (1, 4)])
    elif who == "marta":                                               # красный кушак
        d.part("cloth", ("p", [(x - 7, y + 7), (x + 6, y + 7), (x + 6, y + 9), (x - 7, y + 9)]))
    else:                                                              # соломинки на куртке и верёвка через плечо
        d.part("linen", ("l", [(x - 5, y), (x + 5, y + 8)], 1), line=False, tone=1)
        d.dots("gold", 0, (x - 3, y + 5), (x + 2, y + 2), (x + 4, y + 9))
    k.put(d).head({"agata": "short", "zarina": "long", "marta": "tail", "savva": "short", "bruno": "short", "lis": ""}[who], {"bruno": "full", "savva": "moustache"}.get(who, ""), ears=race in ("felin", "elf", "goblin"), scarf=who in ("bruno",))
    hat = Layer()
    if who == "lis":                                                   # высокая мятая шляпа с картой за лентой
        hat.part("dark", ("p", [(hx - 5, hy - 9), (hx - 4 + (sway in (2, 3)), hy - 18), (hx + 4 + (sway in (2, 3)), hy - 17), (hx + 5, hy - 9)]))
        hat.part("dark", ("r", [hx - 9, hy - 9, hx + 8, hy - 8]))
        hat.part("cloth", ("r", [hx - 5, hy - 12, hx + 4, hy - 11]), line=False)
        hat.part("white", ("r", [hx + 2, hy - 15, hx + 4, hy - 11]))
        hat.dots("cloth", 0, (hx + 3, hy - 13))
    elif who == "savva":                                               # соломенная шляпа
        hat.part("gold", ("p", [(hx - 5, hy - 9), (hx - 4, hy - 14), (hx + 4, hy - 14), (hx + 5, hy - 9)]))
        hat.part("gold", ("r", [hx - 9, hy - 9, hx + 8, hy - 8]))
        hat.part("cloth", ("r", [hx - 5, hy - 10, hx + 4, hy - 10]), line=False)
    elif who == "zarina":                                              # повязка с монеткой
        hat.part("cloth", ("r", [hx - 6, hy - 9, hx + 5, hy - 8]), line=False)
        hat.dots("gold", 0, (hx - 1, hy - 8), (hx, hy - 7), (hx - 1, hy - 7))
    elif who == "marta":
        hat.part("cloth", ("r", [hx - 6, hy - 11, hx + 5, hy - 10]), line=False)
    k.put(hat)
    if who == "bruno":                                                 # очки
        g = Layer()
        g.dots("gold", 0, *[(hx + i, hy - 6) for i in (-5, -1, 0, 4)], *[(hx + i, hy - 5) for i in (-4, -3, -2, 1, 2, 3)])
        k.put(g)
    h = k.hand(True)
    d = Layer()
    if who == "agata":
        d.part("steel", ("p", [(h[0] - 4, h[1] + 2), (h[0] + 2, h[1] + 2), (h[0] + 3, h[1] + 8), (h[0] - 5, h[1] + 8)]))
        d.part("steel", ("r", [h[0] - 2, h[1], h[0], h[1] + 1]), tone=2)
    elif who == "bruno":
        d.part("gold", ("e", [h[0] - 4, h[1] - 1, h[0] + 1, h[1] + 4]))
        d.dots("dark", 2, (h[0] - 2, h[1] + 1), (h[0] - 1, h[1] + 2), (h[0] - 1, h[1] + 1), (h[0] - 2, h[1] + 2))
        for i in (-3, 0):
            d.part("steel", ("l", [(h[0] + i, h[1] + 3), (h[0] + i + (sway in (2, 3)), h[1] + 6)], 1))
    elif who == "zarina":
        d.part("moss", ("p", [(h[0] - 3, h[1] - 3), (h[0] + 1, h[1] - 3), (h[0] + 2, h[1] + 1), (h[0] - 4, h[1] + 1)]))
        d.part("wood", ("r", [h[0] - 2, h[1] - 6, h[0], h[1] - 4]))
        d.dots("white", 0, (h[0] - 2, h[1] - 2))
    elif who == "lis":                                                 # напёрсток
        d.part("wood", ("p", [(h[0] - 3, h[1] - 5), (h[0] + 1, h[1] - 5), (h[0] + 2, h[1]), (h[0] - 4, h[1])]))
        d.part("gold", ("r", [h[0] - 3, h[1] - 3, h[0] + 1, h[1] - 3]), line=False)
    elif who == "marta":                                               # колотушка для гонга
        d.part("wood", ("l", [(h[0], h[1] + 3), (h[0] - 3, h[1] - 10)], 1))
        d.part("linen", ("e", [h[0] - 7, h[1] - 16, h[0] - 1, h[1] - 10]))
        d.part("cloth", ("r", [h[0] - 6, h[1] - 13, h[0] - 2, h[1] - 13]), line=False)
    else:                                                              # вилы
        d.part("wood", ("l", [(h[0], 44), (h[0], h[1] - 14)], 1))
        d.part("steel", ("l", [(h[0] - 3, h[1] - 14), (h[0] + 3, h[1] - 14)], 1), *[("l", [(h[0] + i, h[1] - 20), (h[0] + i, h[1] - 14)], 1) for i in (-3, 0, 3)])
    outfit = "jerkin" if who in ("savva", "marta") else ""
    k.arm(False, outfit).fist(False).arm(True, outfit)
    return (k.put(d).fist(True))


def iv(rub=None, bob=0, show=0, shut=False):
    main = (-4, 7) if rub is None else [(-1, 6), (1, 4), (3, 6), (1, 7)][rub]
    k = Doll("human", DOWN, main=main, off=(8, 1) if show == 1 else (5, 6), bob=bob, shut=shut)
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    k.legs()
    d = k.new()
    d.part("fur", ("p", [(x - 6, y - 1), (x + 5, y - 1), (x + 6, 41), (x - 7, 41)]))
    d.part("linen", ("p", [(x - 3, y), (x + 2, y), (x + 4, 43), (x - 5, 43)]))
    d.part("leather", ("r", [x - 6, y + 6, x + 5, y + 6]), line=False, tone=2)
    k.put(d).head("short", "full", scarf=False)
    d = Layer()                                                        # борода длиннее и с усами
    d.part("hair", ("p", [(hx - 5, hy - 1), (hx + 4, hy - 1), (hx + 2, hy + 4), (hx - 1, hy + 7), (hx - 4, hy + 4)]))
    d.part("hair", ("r", [hx - 4, hy - 3, hx + 3, hy - 2]), tone=0)
    d.dots("hair", 2, (hx - 2, hy + 1), (hx + 1, hy + 2), (hx - 1, hy + 4))
    d.dots("hair", 3, (hx - 1, hy - 1), (hx, hy - 1))
    d.part("dark", ("p", [(hx - 5, hy - 11), (hx - 4, hy - 15), (hx + 3, hy - 15), (hx + 5, hy - 11)]))
    d.part("dark", ("r", [hx - 8, hy - 11, hx + 7, hy - 10]))
    k.put(d).arm(False, sleeve="fur")
    g = k.hand(False)
    d = Layer()
    d.part("wood", ("r", [g[0] - 2, g[1] - 5, g[0] + 2, g[1]]))
    d.part("wood", ("l", [(g[0] + 4, g[1] - 4), (g[0] + 4, g[1] - 1)], 1))
    d.dots("steel", 1, *[(g[0] + i, g[1] - 4) for i in range(-2, 3)], *[(g[0] + i, g[1] - 1) for i in range(-2, 3)])
    if show == 1:
        d.dots("white", 0, (g[0] - 1, g[1] - 7), (g[0], g[1] - 8), (g[0] - 1, g[1] - 9), (g[0] - 2, g[1] - 8))
    k.put(d).fist(False)
    h = k.hand()
    d = Layer()
    d.part("white", ("p", [(h[0] - 1, h[1] - 1), (h[0] + 2, h[1] - 1), (h[0] + 2, h[1] + 4), (h[0], h[1] + 5), (h[0] - 2, h[1] + 3)]))
    return k.arm(True, sleeve="fur").put(d).fist(True)


# ---------- Рыбак: удочка на плече, связка рыбы
def fisher(lift=0, flick=0, bob=0, shut=False):
    k = Doll("orc", SIDE, main=(7, 5 - lift), off=(3, 2), bob=bob, shut=shut)
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    r = k.hand(False)
    d = k.new()                                                        # удилище за головой, леска свисает
    tip = polar(r, -128, 29)
    d.part("wood", ("l", [polar(r, 52, 6), tip], 1))
    d.part("linen", ("l", [tip, (tip[0] - 1, tip[1] + 12 + flick)], 1), line=False, tone=1)
    d.part("cloth", ("r", [tip[0] - 2, tip[1] + 12 + flick, tip[0] - 1, tip[1] + 13 + flick]))
    k.put(d).legs().arm(False).torso("jerkin").head("", ears=True)
    d = Layer()                                                        # соломенная шляпа
    d.part("gold", ("p", [(hx - 5, hy - 9), (hx - 4, hy - 14), (hx + 4, hy - 14), (hx + 5, hy - 9)]))
    d.part("cloth", ("r", [hx - 5, hy - 10, hx + 5, hy - 10]), line=False)
    d.part("gold", ("p", [(hx - 10, hy - 7), (hx - 5, hy - 9), (hx + 6, hy - 9), (hx + 10, hy - 8), (hx + 6, hy - 8)]))
    k.put(d).fist(False)
    h = k.hand()
    d = Layer()
    for i, (a, n) in enumerate(((-2, 5), (2, 6))):
        fx, fy = h[0] + a, h[1] + 1
        s = flick * (1 if i else -1)
        d.part("moon", ("e", [fx - 1, fy, fx + 2, fy + n]))
        d.part("moon", ("p", [(fx, fy + n), (fx + 1, fy + n), (fx + 2 + s, fy + n + 2), (fx - 1 + s, fy + n + 2)]))
        d.dots("dark", 3, (fx + 1, fy + 2))
    return k.put(d).arm(True, "jerkin").fist(True)


def strike():
    return [(170, dict(hit="up")), (110, dict(hit="top")), (90, dict(hit="down")), (230, dict(hit="lift", bob=0))]


WAVE = [(130, dict(wave=1)), (130, dict(wave=2)), (130, dict(wave=1)), (130, dict(wave=2)), (160, dict(wave=3))]
RUB = [(150, dict(rub=i)) for i in (0, 1, 2, 3)]
STAND = [(1300, {}), (900, dict(bob=1))]
BLINK = [(120, dict(shut=True))]
PEN = [(140, dict(pen=0)), (140, dict(pen=2)), (120, dict(pen=1)), (150, dict(pen=3))]


def sway(n, **kw):
    return [(210, dict(sway=i % 8, bob=int(i % 16 > 9), **kw)) for i in range(n)]


# рисунок, раса, кожа, волосы, глаза, занятие по кругу
FOLK = {
    "gorn": (gorn, "dwarf", "mid", "red", "blue", STAND + strike() * 3 + STAND[:1] + strike() * 2 + [(700, dict(wipe=True)), (500, dict(wipe=True, shut=True))]),
    "mira": (mira, "elf", "pale", "red", "green", STAND * 2 + BLINK + WAVE + STAND + [(260, dict(tray=1)), (620, dict(tray=2)), (220, dict(tray=1))] + STAND + BLINK),
    "guard": (guard, "human", "light", "brown", "brown", STAND * 2 + BLINK + STAND[:1] + [(900, dict(look=-1)), (200, {}), (900, dict(look=1))] + STAND),
    "guard2": (lambda **k: guard(1, **k), "human", "mid", "black", "grey",
               STAND + [(140, dict(lift=1)), (160, dict(lift=2)), (90, {}), (500, {})] + STAND * 2 + BLINK + STAND + [(1000, dict(look=-1))]),
    "guardess": (guardess, "felin", "light", "blond", "amber", sway(16) + BLINK + sway(8) + [(700, dict(turn=1)), (140, dict(turn=1, lift=1)), (100, dict(turn=1))] + sway(8)),
    "luka": (luka, "felin", "mid", "black", "amber", sway(8) + BLINK + STAND + [(800, dict(look=-1)), (200, {}), (800, dict(look=1))] + sway(8)),
    "prokhor": (lambda **k: suspect(0, **k), "human", "mid", "brown", "brown", sway(8) + BLINK + STAND + [(700, dict(look=1)), (200, {})] + sway(8)),
    "frol": (lambda **k: suspect(1, **k), "dwarf", "light", "black", "grey", sway(8) + STAND + BLINK + [(900, dict(look=-1)), (200, {})] + sway(8)),
    "erema": (lambda **k: suspect(2, **k), "human", "light", "blond", "blue", STAND + sway(8) + BLINK + [(500, dict(look=-1)), (300, {}), (500, dict(look=1))]),
    "agata": (lambda **k: cross("agata", **k), "felin", "light", "white", "green", sway(8) + BLINK + STAND + [(260, dict(lift=2)), (600, dict(lift=4)), (260, dict(lift=2))] + sway(8)),
    "bruno": (lambda **k: cross("bruno", **k), "dwarf", "mid", "white", "brown", sway(8) + BLINK + STAND + [(900, dict(look=1)), (200, {})] + sway(8)),
    "zarina": (lambda **k: cross("zarina", **k), "elf", "mid", "black", "brown", STAND + BLINK + [(220, dict(lift=2)), (700, dict(lift=5)), (220, dict(lift=2))] + STAND + [(700, dict(look=-1)), (200, {})]),
    "lis": (lambda **k: cross("lis", **k), "goblin", "olive", "black", "amber", sway(8) + [(500, dict(look=-1)), (140, {}), (500, dict(look=1)), (140, {})] + BLINK + [(200, dict(lift=2)), (400, dict(lift=4)), (200, dict(lift=2))]),
    "marta": (lambda **k: cross("marta", **k), "orc", "olive", "red", "amber", STAND * 2 + BLINK + [(260, dict(lift=3)), (500, dict(lift=6)), (120, dict(lift=0))] + STAND + [(800, dict(look=-1)), (200, {})]),
    "savva": (lambda **k: cross("savva", **k), "human", "light", "white", "blue", STAND * 2 + BLINK + [(900, dict(look=1)), (200, {}), (700, dict(look=-1)), (200, {})] + STAND),
    "lina": (lina, "human", "light", "blond", "blue", STAND + PEN * 3 + [(300, dict(pen=0))] + PEN * 2 + [(900, {}), (120, dict(shut=True)), (700, {})]),
    "iv": (iv, "human", "light", "white", "blue", STAND + RUB * 3 + [(800, dict(show=1)), (120, dict(show=1, shut=True)), (400, dict(show=1))] + RUB * 2 + BLINK),
    "fisher": (fisher, "orc", "olive", "black", "amber",
               STAND * 2 + BLINK + [(200, dict(lift=2)), (160, dict(lift=5, flick=1)), (160, dict(lift=5)), (160, dict(lift=5, flick=1)), (500, dict(lift=5)), (180, dict(lift=2))] + STAND),
}


def color(codes, race, skin, hair, eye):
    """Те же правила цвета, что в scripts/kin_baker.gd."""
    out = np.zeros_like(codes)
    role, tone = codes[..., 0].astype(int), codes[..., 1] // 40
    for i, name in enumerate(ROLES):
        m = role == i + 1
        if not m.any():
            continue
        iris = [[int(EYES[eye][j:j + 2], 16) for j in (0, 2, 4)]] * 4
        ramp = {"skin": (FUR if race == "felin" else SKIN)[skin], "hair": HAIR[hair], "iris": iris}.get(name) or R[name]
        tones = [*ramp[:3], *([v * (1 - k) + n * k for v, n in zip(ramp[3], INK)] for k in (0.12, 0.45))]
        for t in range(5):
            out[m & (tone == t)] = [round(v) for v in tones[t]] + [255]
    return out


def build(name):
    """Лента разных кадров и порядок показа [кадр, мс]."""
    draw, race, skin, hair, eye, steps = FOLK[name]
    frames, order = [], []
    for ms, kw in steps:
        a = color(draw(**kw).a, race, skin, hair, eye)
        at = next((i for i, f in enumerate(frames) if np.array_equal(f, a)), len(frames))
        if at == len(frames):
            frames.append(a)
        order.append([at, ms])
    return np.concatenate(frames, 1), order, BUILDS[race]["y"] - 24


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    data = {}
    for name in FOLK:
        strip, order, lower = build(name)
        Image.fromarray(strip).save(OUT / f"{name}.png", optimize=True)
        data[name] = {"steps": order, "lower": lower}
    (OUT / "folk.json").write_text(json.dumps(data, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()

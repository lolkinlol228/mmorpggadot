"""Жители Перекрёстка, Стеклянных песков и Утонувшего города. Кадры и занятия собирает folk.py."""
import hero
from doll import Doll
from layer import Layer
from poses import DOWN

# ---------- Перекрёсток: весовщица с гирей, хранитель с ключами, торговка с пузырьком, напёрсточник, хозяйка круга, конюх
CROSS = {"agata": ("felin", "f"), "bruno": ("dwarf", "m"), "zarina": ("elf", "f"), "lis": ("goblin", "m"), "marta": ("orc", "f"), "savva": ("human", "m"), "zahra": ("human", "f"), "ilyas": ("human", "m")}


def cross(who, sway=0, bob=0, shut=False, look=0, lift=0):
    race, sex = CROSS[who]
    k = Doll(race, DOWN, sex, main=(-8, 6 - lift), off=(7, 6), bob=bob, gaze=look, shut=shut)
    if who == "agata":
        k.put(hero.tail(k.p, DOWN, sway))
    k.legs().torso("jerkin" if who in ("savva", "marta") else "")
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    d = k.new()
    if who == "zahra":                                                 # кожаный фартук стекловара с прожжённой полой
        d.part("leather", ("p", [(x - 5, y + 1), (x + 4, y + 1), (x + 6, y + 15), (x - 7, y + 15)]), lit=1, dark=2)
        d.part("ghost", ("r", [x - 3, y + 6, x + 1, y + 8]))
        d.dots("dark", 1, (x + 3, y + 13), (x - 5, y + 11), (x + 4, y + 12))
    elif who == "ilyas":                                               # светлый халат до земли и широкий пояс
        d.part("linen", ("p", [(x - 7, y), (x + 6, y), (x + 8, 43), (x - 9, 43)]), lit=1, dark=2)
        d.part("moss", ("r", [x - 7, y + 6, x + 6, y + 9]))
        d.dots("linen", 2, *[(x, y + j) for j in range(11, 17)])
    elif who == "agata":                                                 # серый передник с кармашком для гирек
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
    k.put(d).head({"agata": "short", "zarina": "long", "marta": "tail", "savva": "short", "bruno": "short", "lis": "", "zahra": "tail", "ilyas": ""}[who], {"bruno": "full", "savva": "moustache", "ilyas": "moustache"}.get(who, ""), ears=race in ("felin", "elf", "goblin"), scarf=who in ("bruno",))
    hat = Layer()
    if who == "ilyas":                                                 # чалма от солнца
        hat.part("white", ("p", [(hx - 7, hy - 10), (hx - 7, hy - 14), (hx - 3, hy - 17), (hx + 3, hy - 17), (hx + 6, hy - 14), (hx + 6, hy - 10)]), lit=2, dark=1)
        hat.dots("white", 2, *[(hx - 6 + i, hy - 11 - i // 3) for i in range(11)], *[(hx - 5 + i, hy - 14 - i // 5) for i in range(9)])
        hat.dots("ghost", 0, (hx, hy - 14), (hx, hy - 13))
    elif who == "zahra":                                               # очки стекловара на лбу
        hat.part("leather", ("r", [hx - 6, hy - 10, hx + 5, hy - 9]), line=False)
        hat.part("ghost", ("r", [hx - 4, hy - 11, hx - 2, hy - 9]))
        hat.part("ghost", ("r", [hx + 1, hy - 11, hx + 3, hy - 9]))
    elif who == "lis":                                                 # высокая мятая шляпа с картой за лентой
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
    if who == "zahra":                                                 # трубка стеклодува с раскалённой каплей
        d.part("steel", ("l", [(h[0] + 2, h[1] + 6), (h[0] - 3, h[1] - 13)], 1))
        d.part("fire", ("e", [h[0] - 7, h[1] - 20, h[0] - 1, h[1] - 13]), lit=2)
    elif who == "ilyas":                                               # бурдюк
        d.part("leather", ("p", [(h[0] - 4, h[1] + 1), (h[0] + 2, h[1] + 1), (h[0] + 4, h[1] + 6), (h[0], h[1] + 9), (h[0] - 5, h[1] + 7)]), lit=2, dark=1)
        d.part("wood", ("r", [h[0] - 2, h[1] - 2, h[0], h[1]]))
    elif who == "agata":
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


# ---------- Утонувший город: старшая водолазов с медным воротом и верёвкой, её ученик со шлемом, второй мастер в капюшоне
SUNK = {"fekla": ("dwarf", "f"), "tim": ("human", "m"), "master2": ("human", "m"),
        "yana": ("felin", "f"), "mitya": ("human", "m"), "master3": ("dwarf", "m"), "til": ("elf", "m"), "vera": ("human", "f")}


def sunk(who, sway=0, bob=0, shut=False, look=0, lift=0):
    race, sex = SUNK[who]
    k = Doll(race, DOWN, sex, main=(-8, (1 if who == "fekla" else 6) - lift), off=(7, 6), bob=bob, gaze=look, shut=shut)       # фонарь держит выше: он не должен волочиться
    k.legs().torso("")
    x, y, hx, hy = k.x, k.y, k.hx, k.hy
    d = k.new()
    if who == "fekla":                                                 # промасленная куртка, медный ворот от шлема, моток верёвки
        d.part("moss", ("p", [(x - 7, y + 1), (x + 6, y + 1), (x + 7, y + 9), (x - 8, y + 9)]), lit=1, dark=2)
        d.dots("moss", 3, *[(x, y + j) for j in range(5, 9)])
        d.part("gold", ("e", [x - 7, y - 2, x + 6, y + 3]), lit=2, dark=1)
        d.dots("gold", 3, (x - 5, y + 1), (x - 2, y + 2), (x + 1, y + 2), (x + 4, y + 1))
        d.part("linen", ("l", [(x - 6, y + 3), (x + 5, y + 8)], 2), dark=1)
        d.part("linen", ("e", [x + 2, y + 5, x + 8, y + 10]), lit=1, dark=1)
        d.dots("dark", 2, (x + 5, y + 8), (x + 5, y + 7))
    elif who == "tim":                                                 # мокрая рубаха на вырост и загубник на шнурке
        d.part("linen", ("p", [(x - 6, y), (x + 5, y), (x + 7, y + 12), (x - 8, y + 12)]), lit=1, dark=2)
        d.part("slate", ("p", [(x - 8, y + 9), (x + 7, y + 9), (x + 7, y + 12), (x - 8, y + 12)]), line=False)
        d.part("leather", ("l", [(x - 4, y), (x, y + 5), (x + 3, y)], 1), line=False)
        d.part("gold", ("r", [x - 1, y + 5, x + 1, y + 7]))
    elif who == "yana":                                                # лётная куртка с меховым воротом, пояс с карабинами, канат через плечо
        d.part("leather", ("p", [(x - 7, y + 1), (x + 6, y + 1), (x + 7, y + 10), (x - 8, y + 10)]), lit=1, dark=2)
        d.part("white", ("e", [x - 7, y - 2, x + 6, y + 3]), lit=1, dark=1)
        d.part("linen", ("l", [(x - 6, y + 2), (x + 6, y + 9)], 3), lit=1, dark=1)
        d.part("steel", ("r", [x - 8, y + 9, x + 7, y + 11]), dark=1)
        d.part("gold", ("e", [x - 7, y + 10, x - 3, y + 14]), lit=1)
        d.part("gold", ("e", [x + 2, y + 10, x + 6, y + 14]), lit=1)
    elif who == "mitya":                                               # козий тулуп мехом наружу, колокольчик на шее
        d.part("white", ("p", [(x - 7, y), (x + 6, y), (x + 8, y + 13), (x - 9, y + 13)]), lit=2, dark=2)
        d.dots("white", 2, *[(x - 6 + (j * 5) % 13, y + 3 + (j * 3) % 9) for j in range(11)])
        d.part("leather", ("r", [x - 8, y + 7, x + 7, y + 8]), dark=1)
        d.part("gold", ("r", [x - 2, y + 3, x + 1, y + 5]), lit=1)
    elif who == "master3":                                             # синий халат в звёздах, медная цепь с пробным колокольчиком
        d.part("violet", ("p", [(x - 8, y), (x + 7, y), (x + 9, 43), (x - 10, 43)]), lit=2, dark=2)
        d.dots("gold", 0, (x - 5, y + 5), (x + 4, y + 8), (x - 6, y + 9), (x + 6, y + 3))
        d.part("gold", ("l", [(x - 6, y), (x, y + 6), (x + 5, y)], 1), line=False)
        d.part("gold", ("p", [(x - 2, y + 6), (x + 1, y + 6), (x + 2, y + 10), (x - 3, y + 10)]), lit=1)
    elif who == "til":                                                 # закатанная рубаха, прожжённый фартук, грифельная доска на шнурке
        d.part("linen", ("p", [(x - 7, y), (x + 6, y), (x + 7, y + 9), (x - 8, y + 9)]), lit=1, dark=2)
        d.part("leather", ("p", [(x - 5, y + 1), (x + 4, y + 1), (x + 6, y + 17), (x - 7, y + 17)]), lit=1, dark=2)
        d.part("dark", ("r", [x - 4, y + 4, x + 3, y + 11]), lit=1)
        d.dots("white", 1, (x - 2, y + 6), (x - 1, y + 6), (x + 1, y + 6), (x - 2, y + 8), (x, y + 8), (x + 1, y + 8), (x - 1, y + 10))
        d.dots("fire", 2, (x + 3, y + 14), (x - 4, y + 15))
    elif who == "vera":                                                # отцовская рубаха вместо платья, подпоясана верёвкой, на подоле след мела
        d.part("linen", ("p", [(x - 5, y), (x + 4, y), (x + 8, 42), (x - 9, 42)]), lit=1, dark=2)
        d.part("moss", ("l", [(x - 6, y + 6), (x + 5, y + 6)], 2), dark=1)
        d.dots("linen", 2, *[(x - 1, y + j) for j in range(9, 15)], (x + 3, y + 12), (x - 5, y + 13))
        d.dots("white", 0, (x + 5, y + 12), (x + 4, y + 13), (x + 5, y + 14), (x + 6, y + 13))
    else:                                                              # рабочий балахон и кожаный фартук литейщика
        d.part("slate", ("p", [(x - 7, y), (x + 6, y), (x + 8, 43), (x - 9, 43)]), lit=1, dark=2)
        d.part("leather", ("p", [(x - 4, y + 2), (x + 3, y + 2), (x + 5, y + 15), (x - 6, y + 15)]), lit=1, dark=2)
        d.part("leather", ("r", [x - 3, y + 9, x + 2, y + 13]), line=False, tone=2)
        d.part("steel", ("l", [(x + 1, y + 6), (x + 1, y + 10)], 1))
    k.put(d).head({"fekla": "tail", "tim": "short", "master2": "short", "yana": "tail", "mitya": "short", "master3": "short", "til": "short", "vera": "long"}[who], "", ears=False)
    hat = Layer()
    if who == "fekla":                                                 # платок узлом
        hat.part("cloth", ("p", [(hx - 7, hy - 9), (hx - 6, hy - 13), (hx - 2, hy - 15), (hx + 2, hy - 15), (hx + 5, hy - 13), (hx + 6, hy - 9)]), lit=1, dark=1)
        hat.part("cloth", ("p", [(hx + 6, hy - 10), (hx + 10 + (sway in (2, 3)), hy - 12), (hx + 9, hy - 7)]))
    elif who == "master2":                                             # глубокий капюшон, седые пряди у лица
        hat.part("slate", ("p", [(hx - 8, hy + 1), (hx - 9, hy - 8), (hx - 5, hy - 15), (hx, hy - 17), (hx + 4, hy - 15), (hx + 8, hy - 8), (hx + 7, hy + 1), (hx + 5, hy - 2), (hx + 5, hy - 8), (hx + 2, hy - 10), (hx - 3, hy - 10), (hx - 6, hy - 8), (hx - 6, hy - 2)]), lit=2, dark=1)
        hat.dots("white", 1, *[(hx - 5, hy - j) for j in range(1, 8)], *[(hx + 4, hy - j) for j in range(1, 8)])
    elif who == "yana":                                                # лётные очки на лбу
        hat.part("leather", ("r", [hx - 7, hy - 11, hx + 6, hy - 9]), dark=1)
        hat.part("ghost", ("e", [hx - 6, hy - 13, hx - 1, hy - 8]), lit=1)
        hat.part("ghost", ("e", [hx, hy - 13, hx + 5, hy - 8]), lit=1)
    elif who == "vera":                                                # ленточка в волосах
        hat.part("cloth", ("l", [(hx - 6, hy - 10), (hx - 1, hy - 12), (hx + 5, hy - 10)], 2), line=False)
        hat.part("cloth", ("p", [(hx + 4, hy - 12), (hx + 9, hy - 15), (hx + 8, hy - 10)]), lit=1)
    elif who == "til":                                                 # медные заглушки на ушах, обруч через голову
        hat.part("gold", ("l", [(hx - 7, hy - 5), (hx - 6, hy - 12), (hx - 1, hy - 14), (hx + 4, hy - 12), (hx + 6, hy - 5)], 1))
        hat.part("gold", ("e", [hx - 10, hy - 7, hx - 6, hy - 1]), lit=1)
        hat.part("gold", ("e", [hx + 5, hy - 7, hx + 9, hy - 1]), lit=1)
    elif who == "mitya":                                               # войлочная шляпа с пером грифона
        hat.part("leather", ("p", [(hx - 11, hy - 8), (hx + 10, hy - 8), (hx + 7, hy - 11), (hx - 8, hy - 11)]), lit=1, dark=1)
        hat.part("leather", ("p", [(hx - 6, hy - 10), (hx - 5, hy - 15), (hx + 4, hy - 15), (hx + 5, hy - 10)]), lit=2, dark=1)
        hat.part("white", ("l", [(hx + 5, hy - 11), (hx + 9, hy - 18)], 3), lit=1)
    elif who == "master3":                                             # седая борода и колпак звездочёта
        hat.part("white", ("p", [(hx - 6, hy - 1), (hx + 5, hy - 1), (hx + 4, hy + 6), (hx, hy + 10), (hx - 4, hy + 6)]), lit=2, dark=1)
        hat.part("violet", ("p", [(hx - 8, hy - 8), (hx - 5, hy - 13), (hx + 5, hy - 19), (hx + 4, hy - 13), (hx + 7, hy - 8)]), lit=2, dark=1)
        hat.part("gold", ("r", [hx - 8, hy - 9, hx + 7, hy - 8]), dark=1)
    k.put(hat)
    h = k.hand(True)
    d = Layer()
    if who == "yana":                                                  # крюк на канате: проверяет, крепко ли держит
        d.part("linen", ("l", [(h[0] - 1, h[1] - 7), (h[0] - 1, h[1] + 1)], 2), dark=1)
        d.part("steel", ("l", [(h[0] - 1, h[1] + 2), (h[0] - 4, h[1] + 4), (h[0] - 2, h[1] + 7), (h[0] + 1, h[1] + 5)], 2), lit=1)
    elif who in ("til", "vera"):                                       # кусок мела
        d.part("white", ("r", [h[0] - 3, h[1] - 3, h[0] - 1, h[1] + 2]), lit=1)
    elif who == "mitya":                                               # пастуший посох
        d.part("leather", ("l", [(h[0] - 1, h[1] - 17), (h[0] - 1, 46)], 2), lit=1)
        d.part("leather", ("l", [(h[0] - 1, h[1] - 17), (h[0] - 4, h[1] - 19), (h[0] - 6, h[1] - 16)], 2), lit=1)
    elif who == "master3":                                             # подзорная труба
        d.part("gold", ("l", [(h[0] + 2, h[1] + 3), (h[0] - 6, h[1] - 6)], 4), lit=1, dark=1)
        d.part("steel", ("e", [h[0] - 9, h[1] - 9, h[0] - 4, h[1] - 4]), lit=1)
    elif who == "fekla":                                                 # фонарь на кольце: им светят вниз
        d.part("steel", ("l", [(h[0] - 1, h[1]), (h[0] - 1, h[1] + 3)], 1))
        d.part("gold", ("r", [h[0] - 4, h[1] + 3, h[0] + 2, h[1] + 4]))
        d.part("fire", ("r", [h[0] - 3, h[1] + 5, h[0] + 1, h[1] + 9]), lit=1)
        d.part("gold", ("r", [h[0] - 4, h[1] + 10, h[0] + 2, h[1] + 11]))
    elif who == "tim":                                                 # медный шлем больше его головы
        d.part("gold", ("e", [h[0] - 8, h[1] - 6, h[0] + 3, h[1] + 5]), lit=3, dark=2)
        d.part("gold", ("r", [h[0] - 7, h[1] + 4, h[0] + 2, h[1] + 6]), dark=1)
        d.part("ghost", ("e", [h[0] - 5, h[1] - 3, h[0], h[1] + 2]), lit=1)
    else:                                                              # свёрнутый чертёж
        d.part("white", ("l", [(h[0] - 4, h[1] - 7), (h[0] + 2, h[1] + 6)], 4), lit=1, dark=1)
        d.part("cloth", ("l", [(h[0] - 2, h[1] - 1), (h[0], h[1] - 2)], 2), line=False)
    k.arm(False, "").fist(False).arm(True, "")
    return k.put(d).fist(True)

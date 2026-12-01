"""Дикие локации: Тихие луга (ур. 1–3), Волчий лес (ур. 3–6), Круг Голема (босс), Пещера эха.

Правила, по которым они собраны:
  * вход всегда на дороге, от него видно главную тропу и первую цель;
  * тропа ведёт мимо точек интереса (ресурс, руины, лагерь), враги живут в карманах сбоку от неё;
  * край локации — стена леса или скала, а не рамка; выход — разрыв в стене с указателем;
  * у каждой локации свой тон земли, чтобы по скриншоту было понятно, где ты."""
import numpy as np
from paint import dilate
from region_kit import Region, PINES

FOREST_FLOOR = [(34, 46, 38), (39, 52, 42), (44, 58, 46)]
MOSS = [(46, 66, 58), (42, 61, 54), (50, 72, 60)]


def meadow():
    r = Region("meadow", "Тихие луга", "ур. 1–3 · слизни, лён, рыба, руда", 0, 1600, 1600, 1100, 41)
    c = r.c
    c.grass([(56, 80, 52), (63, 88, 57), (70, 96, 60)])
    marsh = c.ellipse(520, 330, 330, 185, wobble=0.35, seed=5)
    c.patch(marsh, MOSS, 40, 6)
    pn = c.noise(56, 7)
    ponds = marsh & (pn > 0.64) & c.ellipse(520, 330, 280, 150)
    c.pond(ponds)
    lake = c.ellipse(1160, 830, 125, 72, wobble=0.3, seed=8)
    c.pond(lake)
    for pts in ([(800, 1100), (800, 950), (770, 800), (800, 640)],            # от города к перекрёстку
                [(800, 640), (620, 664), (450, 700)],                        # на ферму
                [(800, 640), (720, 540), (640, 500)],                        # к краю топи
                [(800, 640), (930, 520), (1120, 410), (1290, 300)],         # к руинам дозора
                [(800, 640), (1000, 690), (1250, 720)],                      # к скалам с рудой
                [(1290, 300), (1250, 150), (1240, 0)]):                      # на Северный перевал (закрыт)
        c.road(pts, width=24)
    farm = c.field(170, 610, 420, 800)
    spring = c.ellipse(560, 985, 26, 15)                                      # Родник: лечит
    c.pond(spring)
    ruin = c.ellipse(1330, 250, 105, 90)
    c.img[ruin] = (66, 64, 70)
    c.stones(ruin & c.ellipse(1330, 250, 98, 84), 14, 10, (96, 94, 104), (52, 50, 58))
    crag = c.ellipse(1450, 730, 95, 120, wobble=0.6, seed=9) | c.ellipse(1530, 620, 80, 70, wobble=0.5, seed=10)
    ridge = np.zeros_like(crag)
    c.cliff(crag, 12)
    c.edge_shade()
    c.decals(5200, ~(c.busy | c.water), reeds=marsh)

    small = (-9, -5, 18, 5)
    for x in range(190, 420, 38):                                            # ферма
        r.prop("fence_long", x, 602, (-19, -4, 38, 4))
    r.prop("house", 250, 580, (-36, -36, 72, 36))
    r.prop("scarecrow", 300, 700, (-3, -3, 6, 3))
    for (x, y) in ((190, 820), (230, 826), (420, 590)):
        r.prop("haybale", x, y, small)
    r.prop("cart", 450, 740, (-18, -8, 36, 8))
    for (x, y) in ((690, 1000), (760, 975), (880, 990)):                     # тренировочные чучела у входа
        r.prop("scarecrow", x, y, (-3, -3, 6, 3))
    r.prop("signpost", 840, 1040, (-3, -3, 6, 3))
    r.prop("signpost", 830, 610, (-3, -3, 6, 3))
    for i in range(8):                                                       # руины дозора
        a = i * np.pi * 2 / 8
        r.prop("pillar_broken" if i % 3 == 1 else "pillar", 1330 + np.cos(a) * 82, 250 + np.sin(a) * 70 + 10, (-7, -5, 14, 5))
    for (x, y) in ((1370, 640), (1340, 800), (1395, 860), (1480, 560)):     # валуны у скал
        r.prop("rock", x, y, (-8, -5, 16, 5))
    for (x, y) in ((1040, 760), (1260, 900), (1100, 905)):                   # кувшинки на озере
        r.props.append({"k": "lily", "x": x + r.ox, "y": y + r.oy})
    for (x, y) in ((450, 300), (560, 260), (630, 380), (400, 380)):
        r.props.append({"k": "lily", "x": x + r.ox, "y": y + r.oy})
    for i in range(7):                                                       # камни вокруг родника
        a = i * np.pi * 2 / 7
        r.prop("rock", 560 + np.cos(a) * 40, 990 + np.sin(a) * 24, (-8, -5, 16, 5))
    r.camp("slime", 520, 330, 170, 6)
    r.camp("slime", 1040, 760, 90, 3)
    r.camp("slime", 380, 880, 80, 3)
    r.camp("slime", 1330, 260, 60, 1, "Король слизней")
    r.camp("boar", 1150, 540, 120, 3)
    r.camp("boar", 960, 210, 110, 3)
    r.camp("boar", 200, 300, 110, 2)
    r.camp("wasp", 330, 470, 70, 4)                                          # осиные рои у фермы и у озера
    r.camp("wasp", 1260, 930, 70, 4)
    r.camp("wasp", 640, 760, 60, 3)
    r.camp("slime", 760, 820, 70, 2)                                         # пара слизней у дороги — встреча сразу
    for spot in ((800, 1030, 70), (800, 640, 60), (1330, 250, 120), (450, 720, 60), (1250, 720, 50), (560, 985, 60)):
        r.keep_clear(*spot)
    open_ = ~(c.busy | c.water)
    near_crag = np.hypot(c.XX - 1440, c.YY - 720) < 260
    for x in range(198, 410, 34):                                            # посевы льна рядами на ферме
        for y in (648, 706, 764):
            r.node("flax", "cloth", 1, x, y)
    r.nodes_scatter(10, np.where(open_, np.where(near_crag, 0.7, 0.06), 0.0).astype(np.float32), "vein_iron", "ore", 1)
    r.nodes_scatter(5, np.where(open_ & ((c.YY < 320) | near_crag), 0.3, 0.0).astype(np.float32), "vein_coal", "coal", 1)
    r.nodes_scatter(14, np.where(open_ & ~marsh, 0.12, 0.0).astype(np.float32), "flax", "cloth", 1, spacing=60)
    r.vein_spots_scatter(45, np.where(open_ & ~marsh, np.where(near_crag, 0.8, 0.25), 0.0).astype(np.float32))
    rim = c.ellipse(520, 330, 380, 230) & ~marsh
    r.nodes_scatter(10, np.where(open_ & rim, 0.6, 0.02).astype(np.float32), "herb", "herb", 1)
    r.nodes_scatter(12, np.where(open_ & ~marsh, 0.1, 0.0).astype(np.float32), "birch", "wood", 1, spacing=70)
    dens = np.where(c.busy | c.water | marsh, 0.0, 0.05 + 0.5 * (c.noise(120, 13) > 0.68)).astype(np.float32)
    r.future("meadow_n", "top", 1200, 1280, "Северный перевал · ур. 8–12 · ещё строится")
    r.belt(depth=80, openings=[("bottom", 740, 860), ("top", 1200, 1280)])
    r.scatter(2600, dens, ["pine", "pine_small", "pine", "bush", "bush_berry"])
    r.scatter(400, np.where(marsh & ~c.busy & ~c.water, 0.15, 0.0).astype(np.float32), ["bush", "deadtree", "mushrooms"], col=None)
    r.solid(c.water)
    r.solid(crag | ridge, step=14, r=10)
    r.exit("meadow_s", "bottom", 740, 860, "town", (520, 70), "Пепельный Брод · город")
    r.label("Тихие луга", 800, 900)
    r.label("Слизневая топь", 520, 130)
    r.label("Старая ферма", 300, 520)
    r.label("Дозорная башня", 1330, 140)
    r.label("Родник", 560, 940)
    r.extra["slime"] = [520 + r.ox, 330 + r.oy, 260.0, 140.0]
    r.extra["butterflies"] = [[*r.g(780, 900)], [*r.g(300, 700)], [*r.g(1100, 600)]]
    r.points = {"ore": r.g(1338, 720), "cloth": r.g(440, 760), "fish": r.g(1030, 835), "herb": r.g(690, 470),
                "chest": r.g(1330, 262), "spring": r.g(560, 1010)}
    return r


def forest():
    r = Region("forest", "Волчий лес", "ур. 3–6 · волки, древесина, шкуры · Пристань у моста", 1700, 1600, 1800, 1300, 51)
    c = r.c
    c.grass([(50, 72, 50), (56, 79, 54), (60, 84, 56)])
    deep = (c.XX > 380 + c.noise(60, 3) * 120)
    c.patch(deep, FOREST_FLOOR, 90, 4)
    camp = c.ellipse(450, 760, 150, 110)
    c.patch(camp, [(58, 80, 54), (63, 88, 57)], 60, 5)
    for pts in ([(0, 660), (420, 660), (700, 630), (900, 560)],
                [(900, 560), (1100, 420), (1350, 260), (1560, 120), (1600, 0)],
                [(900, 560), (1050, 760), (1300, 950), (1500, 1120), (1550, 1150)],
                [(430, 680), (470, 800), (520, 850)],                      # к воротам шахты
                [(1270, 690), (1500, 640), (1800, 625)]):                  # в Гнилые топи (закрыто)
        c.road(pts, width=24)
    c.river([(240, -20), (275, 320), (235, 700), (285, 1050), (250, 1320)], 76, bridge=(636, 684))   # после дорог: доски моста поверх
    den = c.ellipse(1160, 680, 120, 80, wobble=0.4, seed=6)                  # логово стаи
    c.patch(den, [(58, 52, 40), (66, 58, 44)], 20, 7)
    r.bones(1160, 680, 90)
    nest = c.ellipse(1060, 1010, 110, 70, wobble=0.4, seed=13)                # паучье гнездо
    c.patch(nest, [(44, 46, 46), (50, 52, 52)], 20, 14)
    r.webs(1060, 1010, 100)
    c.busy |= nest
    shrine = c.ellipse(1460, 420, 38, 24)                                     # Камень удачи
    c.img[shrine] = (66, 64, 70)
    c.stones(shrine, 10, 7, (96, 94, 104), (52, 50, 58))
    crag = c.ellipse(1640, 1240, 160, 110, wobble=0.5, seed=8) | c.ellipse(1760, 980, 70, 160, wobble=0.5, seed=9)
    c.cliff(crag, 14)
    c.edge_shade(90)
    c.decals(5200, ~(c.busy | c.water), flowers=False, tuft=((70, 96, 62), (30, 44, 34)))

    small = (-9, -5, 18, 5)
    r.prop("campfire0", 450, 772, (-7, -6, 14, 6))                           # Пристань
    for k, x, y in (("crate", 400, 720), ("barrel", 388, 732), ("sacks", 512, 742), ("cart", 540, 700),
                    ("bench", 430, 800), ("crate", 360, 810), ("barrel", 372, 818)):
        r.prop(k, x, y, small)
    for (x, y) in ((340, 640), (340, 700), (400, 640)):
        r.prop("lamp", x, y, (-3, -3, 6, 3))
    for x in range(155, 330, 24):                                            # перила моста
        r.prop("rail", x + 12, 638)
        r.prop("rail", x + 12, 692)
    r.prop("signpost", 940, 600, (-3, -3, 6, 3))
    r.prop("signpost", 1590, 160, (-3, -3, 6, 3))
    r.prop("signpost", 560, 820, (-3, -3, 6, 3))
    for (x, y) in ((1100, 650), (1210, 700), (1150, 720)):                   # логово: брёвна и пни
        r.prop("log" if x != 1150 else "stump", x, y, (-7, -4, 14, 4))
    for (x, y) in ((1500, 1080), (1600, 1110), (1470, 1170)):
        r.prop("rock", x, y, (-8, -5, 16, 5))
    r.prop("pillar", 1460, 425, (-7, -5, 14, 5))
    for (x, y) in ((1000, 960), (1120, 1060), (980, 1050)):                    # мёртвые деревья над гнездом
        r.prop("deadtree", x, y, "circle")
    r.camp("wolf", 1160, 690, 120, 5, "Вожак стаи")
    r.camp("wolf", 1330, 300, 120, 3)
    r.camp("wolf", 780, 1040, 120, 3)
    r.camp("wolf", 700, 330, 110, 2)
    r.camp("spider", 1060, 1010, 110, 4, "Паучиха-ткачиха")
    r.camp("spider", 1600, 820, 90, 2)
    r.camp("bear", 1480, 940, 110, 2, "Старый Шатун")                       # медвежий малинник
    r.camp("bear", 560, 1120, 100, 1)
    r.camp("wolf", 950, 230, 110, 3)
    for (x, y) in ((1430, 900), (1520, 905), (1470, 990), (1560, 970), (1400, 960)):
        r.prop("bush_berry", x, y, (-8, -5, 16, 5))
    for spot in ((440, 760, 150), (70, 660, 80), (1600, 60, 70), (1160, 680, 110), (1550, 1150, 60), (520, 860, 50), (1460, 420, 60)):
        r.keep_clear(*spot)
    import math
    for k in range(6):                                                        # коконы шёлка по краю гнезда
        a = k * math.tau / 6 + 0.3
        r.node("cocoon", "cloth", 2, 1060 + math.cos(a) * 80, 1010 + math.sin(a) * 50)
    open_ = ~(c.busy | c.water)
    r.nodes_scatter(8, np.where(open_ & (c.XX < 1000), 0.12, 0.0).astype(np.float32), "vein_iron", "ore", 1)
    r.nodes_scatter(8, np.where(open_ & ((c.YY < 400) | (c.XX > 1350)), 0.15, 0.0).astype(np.float32), "vein_coal", "coal", 1)
    r.nodes_scatter(7, np.where(open_ & (c.XX > 1300), 0.25, 0.0).astype(np.float32), "vein_rich", "ore", 2)
    r.vein_spots_scatter(50, np.where(open_ & (c.XX > 330), 0.3, 0.0).astype(np.float32))
    r.nodes_scatter(7, np.where(open_ & (c.XX > 330) & (c.XX < 760), 0.3, 0.0).astype(np.float32), "birch", "wood", 1, spacing=60)
    r.nodes_scatter(8, np.where(open_ & deep, 0.15, 0.0).astype(np.float32), "old_pine", "wood", 2, spacing=90)
    r.nodes_scatter(8, np.where(open_ & deep, 0.1, 0.0).astype(np.float32), "herb", "herb", 1, spacing=80)
    grove = c.noise(110, 12) > 0.52                                          # рощи и прогалины, а не сплошная стена
    dens = np.where(c.busy | c.water, 0.0, np.where(deep & grove, 0.5, np.where(deep, 0.07, 0.05))).astype(np.float32)
    r.future("forest_e", "right", 585, 665, "Гнилые топи · ур. 6–9 · ещё строится")
    r.belt(depth=95, openings=[("left", 620, 700), ("top", 1550, 1650), ("right", 585, 665)])
    r.scatter(5200, dens, PINES, spacing=22)
    r.scatter(300, np.where(deep & ~grove & ~c.busy, 0.25, 0.0).astype(np.float32), ["deadtree"], spacing=60)
    r.scatter(600, np.where(deep & ~c.busy, 0.2, 0.0).astype(np.float32), ["mushrooms", "stump", "log"], col=None, spacing=14)
    r.solid(c.water)
    r.solid(crag, step=14, r=10)
    r.exit("forest_w", "left", 620, 700, "town", (930, 410), "Пепельный Брод · город")
    r.exit("forest_n", "top", 1550, 1650, "arena", (400, 620), "Круг Голема · босс")
    r.label("Волчий лес", 900, 470)
    r.label("Пристань", 450, 600)
    r.label("Логово стаи", 1160, 590)
    r.label("Паучье гнездо", 1060, 920)
    r.label("Камень удачи", 1460, 360)
    r.label("Малинник", 1480, 850)
    r.extra["wolf"] = [r.ox + 560, r.oy + 140, r.ox + 1720, r.oy + 1220]
    r.extra["leaves"] = [r.ox + 400, r.oy, r.ox + 1800, r.oy + 1300]
    r.points = {"camp": r.g(450, 760), "gate": r.g(520, 880), "fish": r.g(320, 760), "wood": r.g(700, 590),
                "pine": r.g(1290, 320), "silk": r.g(1120, 1000), "shrine": r.g(1460, 450), "ore": r.g(1560, 1060), "herb": r.g(880, 760),
                "chest": r.g(1700, 860), "cave": r.g(1550, 1150), "cave_out": r.g(1520, 1100),
                "cold": r.g(1450, 160), "fire": r.g(1400, 1180), "poison": r.g(1330, 1060), "trap": r.g(1620, 1050)}
    return r


def arena():
    r = Region("arena", "Круг Голема", "опасно · здесь пробуждается босс", 0, 2900, 800, 700, 61)
    c = r.c
    c.grass([(44, 58, 46), (48, 62, 50), (52, 66, 52)])
    bowl = c.ellipse(400, 330, 340, 285, wobble=0.5, seed=3)
    path = c.rect(360, 560, 440, 700)
    c.road([(400, 700), (400, 560)], width=30)
    ring = c.ellipse(400, 330, 235, 205)
    c.img[ring] = (66, 64, 70)
    c.stones(ring & c.ellipse(400, 330, 228, 198), 14, 10, (96, 94, 104), (52, 50, 58))
    rune = ring & (np.abs(np.hypot((c.XX - 400) / 1.15, c.YY - 330) - 120) < 2)
    c.img[rune] = (120, 112, 150)
    walls = ~bowl & ~path
    c.cliff(walls, 21)
    c.edge_shade(60)
    c.decals(900, ~(c.busy | c.water), flowers=False, tuft=((70, 90, 62), (30, 40, 32)))
    for i in range(10):
        a = i * np.pi * 2 / 10
        r.prop("pillar_broken" if i % 3 == 1 else "pillar", 400 + np.cos(a) * 200, 330 + np.sin(a) * 172 + 10, (-7, -5, 14, 5))
    for (x, y) in ((340, 640), (460, 640)):
        r.prop("lamp", x, y, (-3, -3, 6, 3))
    r.solid(walls, step=14, r=10)
    r.exit("arena_s", "bottom", 360, 440, "forest", (1600, 75), "Волчий лес")
    r.label("Круг Голема", 400, 100)
    r.extra["golem"] = [400 + r.ox, 320 + r.oy]
    return r


def cave():
    r = Region("cave", "Пещера эха", "мертвецы · не ходи один", 1000, 2900, 600, 320, 71)
    c = r.c
    c.grass([(52, 46, 56), (60, 53, 64), (68, 60, 72)], scale=40)
    hall = c.ellipse(300, 165, 290, 125, wobble=0.6, seed=4) | c.rect(0, 130, 80, 200)
    c.cliff(~hall, 31)
    c.edge_shade(40)
    c.decals(500, ~(c.busy | c.water), flowers=False, tuft=((88, 80, 96), (40, 34, 46)))
    for (x, y) in ((180, 110), (420, 230), (500, 120), (330, 250)):
        r.prop("pillar_broken", x, y, (-7, -5, 14, 5))
    for (x, y) in ((250, 200), (460, 170), (140, 230)):
        r.prop("mushrooms", x, y)
    r.solid(~hall, step=12, r=9)
    for x, y, s, res, t in ((200, 120, "vein_rich", "ore", 2), (380, 230, "vein_rich", "ore", 2), (520, 200, "vein_rich", "ore", 2),
                            (450, 110, "vein_coal", "coal", 1), (260, 230, "vein_coal", "coal", 1)):
        r.node(s, res, t, x, y)
    r.vein_spots = [[*r.g(x, y)] for x, y in ((160, 160), (200, 120), (260, 230), (330, 90), (380, 230), (450, 110),
                                             (470, 250), (520, 200), (540, 130), (300, 160), (420, 170))]
    r.camp("undead", 330, 165, 200, 5)
    r.camp("bat", 420, 100, 70, 4)                                           # стаи летучих мышей под сводом
    r.camp("bat", 200, 240, 60, 3)
    r.camp("undead", 500, 165, 60, 1, "Хозяин склепа")
    r.points = {"exit": r.g(60, 165), "enter": r.g(110, 165)}
    return r

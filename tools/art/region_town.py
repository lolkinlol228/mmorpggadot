"""Пепельный Брод — безопасный город-хаб. Врагов нет.

Читается с первого взгляда: стены с тремя воротами, площадь с хранилищем и доской заказов,
кузница, лавка, таверна. Из северных ворот дорога уходит к Тихим лугам (ур. 1–3), из восточных —
в Волчий лес (ур. 3–6); у каждого выхода указатель. На западе поля, на юге пруд — просто красиво."""
import numpy as np
from paint import dilate
from region_kit import Region

OX, OY = 480, 600                          # город остаётся на прежних мировых координатах
TOWN = (800, 850, 1240, 1170)              # x0, y0, x1, y1 — внутри стен (мировые)
GATE_N, GATE_E, GATE_W = (990, 1050), (980, 1040), (1030, 1090)
PLAZA = (930, 940, 1110, 1070)
SPAWN = (1020, 1005)
LANES = [[(1020, 822), (1020, 940)], [(1110, 1010), (1268, 1010)], [(772, 1060), (930, 1050)],
         [(880, 950), (930, 970)], [(1180, 980), (1110, 990)], [(880, 1130), (950, 1070)], [(1160, 1130), (1100, 1070)]]


def L(pts):
    return [(x - OX, y - OY) for x, y in pts]


def build():
    r = Region("town", "Пепельный Брод", "безопасный город · торговля, кузница, хранилище", OX, OY, 1000, 820, 31)
    c = r.c
    c.grass([(50, 72, 50), (57, 81, 55), (63, 88, 59)])
    north = L([(1020, 850), (1020, 760), (1000, 690), (1000, 600)])
    east = L([(1240, 1010), (1380, 1012), (1480, 1004)])
    west = L([(800, 1060), (660, 1062), (480, 1066)])
    for pts in (north, east, west):
        c.road(pts)
    # поля и ферма на западе
    f1 = c.field(40, 290, 290, 440)
    f2 = c.field(40, 500, 290, 650)
    # пруд-сквер на юге
    pond = c.ellipse(560, 712, 125, 52, wobble=0.25, seed=4)
    c.pond(pond)
    # мостовая: площадь, улочки и дороги внутри стен — целыми камнями
    tx0, ty0, tx1, ty1 = [v - o for v, o in zip(TOWN, (OX, OY, OX, OY))]
    town = c.rect(tx0, ty0, tx1, ty1)
    dl = np.full((c.h, c.w), 1e9, np.float32)
    for lane in LANES:
        dl = np.minimum(dl, c.dist_polyline(L(lane)))
    dr = np.minimum.reduce([c.dist_polyline(p) for p in (north, east, west)])
    px0, py0, px1, py1 = PLAZA
    core = c.rect(px0 - OX, py0 - OY, px1 - OX, py1 - OY) | (town & ((dl < 11) | (dr < 13))) | (dl < 9)
    plaza = c.whole_stones(core, 9, 6)
    soil = dilate(plaza, 3) & ~plaza
    c.img[soil] = (78, 68, 52)
    c.img[soil & (c.dith > 0.7)] = (70, 62, 48)
    c.stones(plaza, 9, 6, (100, 98, 108), (54, 52, 60))
    c.busy |= dilate(plaza, 4)
    c.busy |= dilate(town, 30)
    c.edge_shade()
    c.decals(3200, ~(c.busy | f1 | f2 | c.water))

    _walls(r)
    _buildings(r)
    _outskirts(r, pond)
    for x in range(64, 280, 36):                                             # посевы льна на обоих полях
        for y in (318, 372, 420, 528, 584, 632):
            r.node("flax", "cloth", 1, x, y)
    for x, y in ((420, 120), (860, 160), (880, 700)):
        r.node("birch", "wood", 1, x, y)
    for x, y in ((360, 700), (760, 640), (300, 180)):
        r.node("herb", "herb", 1, x, y)
    r.keep_clear(520, 60, 60)
    r.keep_clear(930, 410, 60)
    r.future("town_w", "left", 430, 500, "Западный тракт · ур. 12+ · путь закрыт")
    r.belt(depth=75, openings=[("top", 470, 570), ("right", 370, 450), ("left", 430, 500)])
    r.scatter(900, np.where(c.busy | c.water, 0.0, 0.05).astype(np.float32), ["pine", "pine_small", "bush", "bush_berry"])
    r.solid(pond)
    r.exit("town_n", "top", 470, 570, "meadow", (800, 1030), "Тихие луга · ур. 1–3")
    r.exit("town_e", "right", 370, 450, "forest", (70, 660), "Волчий лес · ур. 3–6")
    r.extra.update({"spawn": list(SPAWN), "town": list(TOWN)})
    return r


def _walls(r):
    tx0, ty0, tx1, ty1 = TOWN
    P = lambda k, x, y, col=None: r.prop(k, x, y, col, local=False)
    for x in range(tx0, tx1, 16):
        if not (GATE_N[0] - 8 <= x <= GATE_N[1]):
            P("wall_h", x + 8, ty0)
        P("wall_h", x + 8, ty1 + 14)
    r.rects += [[tx0, ty0 - 12, GATE_N[0] - tx0 - 6, 12], [GATE_N[1] + 6, ty0 - 12, tx1 - GATE_N[1] - 6, 12],
                [tx0, ty1, tx1 - tx0, 14]]
    for y in range(ty0, ty1 + 1, 16):
        if not (GATE_W[0] - 10 <= y <= GATE_W[1]):
            P("wall_v", tx0 - 6, y + 16)
        if not (GATE_E[0] - 10 <= y <= GATE_E[1]):
            P("wall_v", tx1 + 6, y + 16)
    r.rects += [[tx0 - 12, ty0 - 12, 12, GATE_W[0] - ty0 + 6], [tx0 - 12, GATE_W[1] + 6, 12, ty1 - GATE_W[1] + 8],
                [tx1, ty0 - 12, 12, GATE_E[0] - ty0 + 6], [tx1, GATE_E[1] + 6, 12, ty1 - GATE_E[1] + 8]]
    for (x, y) in ((GATE_N[0] - 14, ty0 + 4), (GATE_N[1] + 14, ty0 + 4), (tx1 + 6, GATE_E[0] - 8),
                   (tx1 + 6, GATE_E[1] + 24), (tx0 - 6, GATE_W[0] - 8), (tx0 - 6, GATE_W[1] + 24),
                   (tx0 - 6, ty0 + 4), (tx1 + 6, ty0 + 4), (tx0 - 6, ty1 + 16), (tx1 + 6, ty1 + 16)):
        P("tower", x, y, (-10, -12, 20, 12))


def _buildings(r):
    P = lambda k, x, y, col=None: r.prop(k, x, y, col, local=False)
    small = (-9, -5, 18, 5)
    for k, x, y, col in (("forge", 880, 935, (-38, -36, 76, 36)), ("anvil", 930, 958, (-8, -6, 16, 6)),
                         ("barrel", 834, 950, (-6, -6, 12, 6)), ("barrel", 846, 956, (-6, -6, 12, 6)),
                         ("stall", 1175, 965, (-28, -20, 56, 20)), ("crate", 1210, 975, (-6, -6, 12, 6)),
                         ("crate", 1221, 966, (-6, -6, 12, 6)), ("house", 1150, 905, (-36, -36, 72, 36)),
                         ("tavern", 880, 1150, (-40, -36, 80, 36)), ("campfire0", 950, 1120, (-7, -6, 14, 6)),
                         ("barrel", 925, 1150, (-6, -6, 12, 6)), ("house", 1165, 1150, (-36, -36, 72, 36))):
        P(k, x, y, col)
    for (x, y) in ((828, 880), (1212, 880), (832, 1100), (1215, 1100), (1080, 1145)):
        P("pine_small", x, y, "circle")
    for (x, y) in ((960, 900), (1070, 900), (1100, 1125)):
        P("bush_berry", x, y, (-8, -5, 16, 5))
    for (k, x, y) in (("planter", 1108, 918), ("planter2", 1196, 918), ("planter", 835, 1163), ("planter2", 926, 1163),
                      ("planter", 1124, 1163), ("planter2", 1207, 1163)):
        P(k, x, y, small)
    P("bench", 965, 1092, (-12, -6, 24, 6))
    P("bench", 1078, 1092, (-12, -6, 24, 6))
    P("laundry", 1200, 1068, (-20, -3, 40, 3))
    P("cart", 1214, 935, (-18, -8, 36, 8))
    P("sacks", 1140, 978, small)
    P("haybale", 826, 992, small)
    P("haybale", 842, 1004, small)
    P("fence_long", 838, 1092, (-19, -4, 38, 4))
    P("fence", 1206, 876, (-11, -4, 22, 4))
    P("crate", 1236, 1120, (-6, -6, 12, 6))
    P("barrel", 1224, 1128, (-6, -6, 12, 6))
    P("chest", SPAWN[0] + 46, SPAWN[1] - 6, (-9, -6, 18, 6))
    P("board", SPAWN[0] - 48, SPAWN[1] - 40, (-12, -5, 24, 5))
    P("well", SPAWN[0], SPAWN[1] + 70, (-12, -10, 24, 10))
    tx0, ty0, tx1, ty1 = TOWN
    for (x, y) in ((GATE_N[0] - 6, ty0 + 40), (GATE_N[1] + 6, ty0 + 40), (tx1 - 30, GATE_E[0] - 6),
                   (tx1 - 30, GATE_E[1] + 18), (PLAZA[0], PLAZA[1]), (PLAZA[2], PLAZA[3])):
        P("lamp", x, y, (-3, -3, 6, 3))


def _outskirts(r, pond):
    small = (-9, -5, 18, 5)
    # указатели у ворот: куда ведёт дорога
    r.prop("signpost", 1062 - OX, 800 - OY, (-3, -3, 6, 3))
    r.prop("signpost", 1300 - OX, 972 - OY, (-3, -3, 6, 3))
    r.prop("lamp", 1300 - OX, 1050 - OY, (-3, -3, 6, 3))
    r.prop("lamp", 975 - OX, 790 - OY, (-3, -3, 6, 3))
    # ферма: забор вдоль полей с калиткой у дороги, пугало, сено, телега
    for x in range(58, 290, 38):
        r.prop("fence_long", x, 284, (-19, -4, 38, 4))
    r.prop("house", 150, 250, (-36, -36, 72, 36))
    r.prop("scarecrow", 170, 370, (-3, -3, 6, 3))
    r.prop("scarecrow", 120, 575, (-3, -3, 6, 3))
    for (x, y) in ((60, 452), (90, 448), (270, 668), (240, 676)):
        r.prop("haybale", x, y, small)
    r.prop("cart", 300, 420, (-18, -8, 36, 8))
    r.prop("sacks", 322, 436, small)
    # пруд: скамейки и кувшинки
    for (x, y) in ((430, 690), (690, 690)):
        r.prop("bench", x, y, (-12, -6, 24, 6))
    for (x, y) in ((520, 712), (600, 700), (566, 728)):
        r.props.append({"k": "lily", "x": x + OX, "y": y + OY})
    r.prop("lamp", 470, 660, (-3, -3, 6, 3))
    r.prop("lamp", 650, 660, (-3, -3, 6, 3))

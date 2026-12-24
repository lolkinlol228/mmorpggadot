"""Дворы Пепельного Брода: у каждого дома участок с делом хозяев, своя калитка и тропка от двери.
Ничего не ложится на улицу, тропу, воду, стену, чужой дом или за дом, где не видно. python art/terrain/town_yards.py → town_yards.json"""
import json
import re

import numpy as np
from scipy import ndimage as nd

import town_plan as T

O, W, H = T.O, *T.SIZE
TALL = {"tall_red": 112, "tall_slate": 112, "house_c": 112, "tavern": 86, "shed": 60, "barracks": 98}


def things():
    text = (T.ROOT / "scripts/town_plan.gd").read_text(encoding="utf8")
    return [(k, int(x), int(y)) for k, x, y in re.findall(r'\["(\w+)", (-?\d+), (-?\d+)\]', text)]


def ways():
    """Где ходят жители: scripts/town_day.gd."""
    text = (T.ROOT / "scripts/town_day.gd").read_text(encoding="utf8")
    a, b = text.index("const WAYS"), text.index("const PLACES")
    pts = lambda s: [(int(x), int(y)) for x, y in re.findall(r"Vector2\((\d+), (\d+)\)", s)]
    lines = [pts(row) for row in re.findall(r"\[(Vector2[^\[\]]*)\]", text[a:b])]
    spots = [pts(m)[0] for m in re.findall(r'": \[(Vector2\(\d+, \d+\))', text[b:text.index("const PEOPLE")])]
    nodes = np.array([p for l in lines for p in l])
    return lines + [[s, tuple(nodes[np.hypot(*(nodes - s).T).argmin()])] for s in spots]


def busy():
    shape = (H, W)
    paved, dirt = T.streets(shape)
    road = paved | dirt
    out = nd.binary_dilation(road, iterations=3) | nd.binary_dilation(T.water(), iterations=8)
    yards, paths = T.trails(paved, dirt)
    out |= nd.binary_dilation(T._draw(shape, paths), iterations=2) | T._draw(shape, [(l, 16) for l in ways()])

    def box(x0, y0, x1, y1): out[max(0, int(y0) - O):max(0, int(y1) - O), max(0, int(x0) - O):max(0, int(x1) - O)] = True
    for x, y, w, h in T.WORK: box(x, y, x + w, y + h)
    for k, x, y in things():
        if k in T.HOMES or k in ("forge", "stall"):
            w = T.HOMES.get(k, (76, 0))[0]; box(x - w / 2 - 16, y - TALL.get(k, 90), x + w / 2 + 14, y + 10)
        elif k.startswith("pine"): box(x - 20, y - 50, x + 20, y + 6)
        elif k == "lamp": box(x - 9, y - 34, x + 9, y + 6)
        else: box(x - 24, y - 26, x + 24, y + 8)
    box(1402, 590, 1530, 730)                                               # мельница и колесо
    box(596, 280, 784, 398); box(962, 280, 1150, 398); box(2180, 540, 2370, 780)                       # огороды и поле, что уже есть
    for a in ((300, 0, 2400, 330), (300, 0, 580, 500), (300, 0, 350, 1300), (0, 0, 330, 1420), (330, 1210, 780, 1420), (740, 1140, 1520, 1420), (2110, 0, 2420, 540), (1600, 0, 2420, 400), (1660, 1210, 2420, 1420), (2110, 780, 2420, 1420)): box(*a)     # стены, лес, опушка
    return out, road


# чей дом (вид, x, y), что во дворе, левый верхний угол; у огорода ещё ширина и глубина в звеньях забора и калитка: сторона и звено
YARDS = [
    [("tall_slate", 806, 632), "garden", 714, 662, 5, 3, "n4", "pumpkin"],            # между домом и кузнечным переулком
    [("gable_slate", 380, 780), "garden", 353, 804, 2, 4, "n1", "cabbage"],           # вдоль городской стены
    [("tall_slate", 384, 1064), "garden", 429, 1006, 2, 2, "s0", "sprout"],
    [("home_wash", 962, 638), "wash", 1048, 572],                                     # вторая верёвка прачки
    [("home_moss", 1086, 856), "garden", 1146, 770, 2, 3, "s0", "pumpkin"],
    [("home_straw", 1290, 852), "garden", 1336, 786, 2, 3, "s0", "cabbage"],
    [("tall_red", 1330, 972), "garden", 1227, 878, 2, 3, "s1", "sprout"],
    [("home_red", 1690, 474), "garden", 1743, 408, 2, 3, "s0", "pumpkin"],            # посад
    [("home_moss", 1846, 456), "garden", 1898, 416, 2, 3, "s0", "cabbage"],
    [("tall_slate", 2014, 510), "rest", 2056, 446],
    [("home_slate", 1828, 616), "garden", 1884, 566, 2, 2, "s0", "sprout"],
    [("home_straw", 1990, 636), "garden", 2044, 638, 3, 2, "s0", "pumpkin"],
    [("gable_red", 1822, 822), "garden", 1876, 724, 2, 3, "s0", "cabbage"],
    [("home_red", 1986, 796), "berries", 1890, 820],
    [("home_moss", 1958, 962), "rest", 1862, 874],
    [("home_slate", 2040, 1096), "garden", 1994, 1126, 3, 2, "n1", "pumpkin"]]
# общее: дуб с лавкой у кузницы, где ждут заказ; яблони у стены; проходы к огородам за Верхней улицей
SHARED = [["oak", 800, 852], ["bench", 800, 868], ["oak", 1262, 1100], ["bench", 1262, 1116], ["apple", 424, 548], ["apple", 470, 536], ["apple", 512, 552]]
TRAILS = [[(712, 520), (704, 450), (706, 386)], [(1050, 514), (1058, 450), (1066, 386)]]


def plot(kind, x, y, cols=0, rows=0, gate="s0", crop=""):
    """Участок с левым верхним углом x, y: предметы, грядки, куда ведёт тропка от двери, размер."""
    if kind == "garden":
        w, h, g = cols * 26, rows * 24, int(gate[1])
        props = [["fence", x + 13 + i * 26, yy] for i in range(cols) for yy, s in ((y, "n"), (y + h, "s")) if gate != s + str(i)]
        props += [["fence_side", q, y + 24 * (j + 1)] for j in range(rows) for q in (x, x + w)]
        beds = [[x + 7, y + 7, w - 14, h - 17, crop]]
        if cols > 3: beds = [[x + 7, y + 7, w // 2 - 12, h - 17, crop], [x + w // 2 + 5, y + 7, w // 2 - 12, h - 17, "sprout"]]; props.append(["scarecrow", x + w // 2, y + h // 2 + 6])
        return props, beds, (x + 13 + g * 26, y + (4 if gate[0] == "n" else h - 6)), (w, h)
    if kind == "berries": return [["bush_berry", x + 14 + i * 24 + j * 6, y + 14 + j * 18] for j in range(2) for i in range(3)], [[x, y + 2, 82, 36, "bare"]], (x + 4, y + 20), (84, 40)
    if kind == "wash": return [["laundry", x + 26, y + 36], ["barrel", x + 60, y + 38]], [], (x + 16, y + 42), (70, 44)
    return [["oak", x + 24, y + 58], ["bench", x + 24, y + 74]], [], (x + 24, y + 78), (48, 78)     # лавка под деревом


def main():
    T.YARDS.write_text('{"trails":[]}')
    taken, road = busy()
    out, bad = {"props": list(SHARED), "beds": [], "trails": list(TRAILS)}, 0
    for (k, hx, hy), kind, x, y, *more in YARDS:
        assert (k, hx, hy) in T.homes(), (k, hx, hy)
        door = (hx + T.HOMES[k][1], hy + 10); props, beds, end, (w, h) = plot(kind, x, y, *more)
        s = np.s_[y - 12 - O:y + h - O, x - 4 - O:x + w + 4 - O]; line = np.linspace(door, end, 40).astype(int) - O
        soil = any(taken[b - O:b - O + d, a - O:a - O + c].mean() > .01 for a, b, c, d, _ in beds)         # на самой грядке не должно быть ничего
        why = ["занято %d%%" % (taken[s].mean() * 100)] if taken[s].mean() > .15 or soil else []
        if road[line[:, 1], line[:, 0]].any(): why.append("тропа через улицу")
        if np.hypot(end[0] - door[0], end[1] - door[1]) > 150: why.append("далеко от двери")
        if why: bad += 1; ys, xs = np.nonzero(taken[s]); print("BAD", k, hx, hy, kind, x, y, why, "мешает x", xs.min() + x - 4, xs.max() + x - 4, "y", ys.min() + y - 12, ys.max() + y - 12) if len(ys) else print("BAD", k, hx, hy, kind, why)
        out["props"] += props; out["beds"] += beds; out["trails"].append([door, ((door[0] + end[0]) // 2 + 4, (door[1] + end[1]) // 2 + 3), end]); taken[s] = True
    T.YARDS.write_text(json.dumps(out, separators=(",", ":"), default=int))
    print(len(YARDS), "дворов, плохих:", bad)
    return bad


if __name__ == "__main__":
    raise SystemExit(main())

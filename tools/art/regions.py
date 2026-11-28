"""Мир из отдельных локаций: город-хаб, Тихие луга, Волчий лес, Круг Голема, Пещера эха (+ шахта из mine.py).

Запуск: python tools/art/regions.py [--preview DIR]
Пишет: assets/custom/world/regions/<id>.png, layout.json, water_mask.png, menu_bg.png
и scripts/world_points.gd (точки добычи, лагеря, ворота шахты — их читает adventure_sites.gd)."""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import region_town
import region_wild

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "custom" / "world"
SIZE = (3600, 3700)
MINE_GATE_NOTE = "ворота шахты в лагере Пристань"


def check_layout(regions):
    """Локации не накладываются друг на друга и на шахту (зазор 100 px) и лежат внутри SIZE.
    Новую локацию ставь в свободное место (например, правее x=3600 или ниже y=3700) и увеличь SIZE."""
    rects = [(r.id, r.ox, r.oy, r.w, r.h) for r in regions] + [("mine", 2600, 200, 900, 700)]
    for i, (a, ax, ay, aw, ah) in enumerate(rects):
        assert ax >= 0 and ay >= 0 and ax + aw <= SIZE[0] and ay + ah <= SIZE[1], f"{a} вне мира {SIZE}"
        for b, bx, by, bw, bh in rects[i + 1:]:
            apart = ax + aw + 100 <= bx or bx + bw + 100 <= ax or ay + ah + 100 <= by or by + bh + 100 <= ay
            assert apart, f"{a} и {b} слишком близко"


def build():
    regions = [region_town.build(), region_wild.meadow(), region_wild.forest(), region_wild.arena(), region_wild.cave()]
    check_layout(regions)
    by_id = {r.id: r for r in regions}
    props, rects, circles, labels, exits = [], [], [], [], []
    for r in regions:
        props += r.props
        rects += r.rects
        circles += r.circles
        labels += r.labels
        for eid, side, a, b, to, to_local, label in r.exits:
            x, y, w, h = r.exit_rect(side, a, b)
            row = {"id": eid, "region": r.id, "rect": [x + r.ox, y + r.oy, w, h], "label": label, "side": side}
            if to is None:
                row.update({"to": None, "locked": True})              # путь к локации, которой ещё нет
            else:
                dest = by_id[to]
                row["to"] = [to_local[0] + dest.ox, to_local[1] + dest.oy]
            exits.append(row)
    m, f, cv = by_id["meadow"].points, by_id["forest"].points, by_id["cave"].points
    zones = {
        "spawn": by_id["town"].extra["spawn"], "town": by_id["town"].extra["town"],
        "slime": by_id["meadow"].extra["slime"], "wolf": by_id["forest"].extra["wolf"],
        "golem": by_id["arena"].extra["golem"], "leaves": by_id["forest"].extra["leaves"],
        "butterflies": by_id["meadow"].extra["butterflies"],
        "regions": [{"id": r.id, "name": r.name, "sub": r.sub, "rect": r.rect_g()} for r in regions],
        "exits": exits, "camps": [c for r in regions for c in r.camps], "roads": [[[x + r.ox, y + r.oy] for x, y in pts] for r in regions for pts in r.c.roads],
        "npcs": npcs(f), "interact": interact(f), "labels": labels,
        "chimneys": [[p["x"], p["y"], p["k"]] for p in props if p["k"] in ("house", "forge", "tavern")],
    }
    props.sort(key=lambda p: p["y"])
    lay = {"props": props, "rects": rects, "circles": circles, "zones": zones, "size": list(SIZE)}
    points = {"m": m, "f": f, "cave": cv, "cave_rect": by_id["cave"].rect_g()}
    return regions, lay, points


def npcs(f):
    cx, cy = f["camp"]
    return [
        ["Мира", "торговка", 1175, 950, {"race": "elf", "skin": "pale", "hair": "long", "hair_color": "red"}, {"body": ["robe", 1]}, "down"],
        ["Горн", "кузнец", 930, 946, {"race": "dwarf", "skin": "mid", "hair": "short", "hair_color": "red"}, {"body": ["armor", 0], "weapon": ["axe", 0]}, "down"],
        ["Стражник", "у северных ворот", 978, 836, {"skin": "light", "hair": "short", "hair_color": "brown"}, {"body": ["armor", 1], "head": ["helm", 1], "weapon": ["sword", 1]}, "down"],
        ["Стражник", "у северных ворот", 1064, 836, {"skin": "mid", "hair": "short", "hair_color": "black"}, {"body": ["armor", 1], "head": ["helm", 1], "weapon": ["sword", 1]}, "down"],
        ["Стражница", "у восточных ворот", 1262, 1050, {"race": "felin", "skin": "light", "hair": "tail", "hair_color": "blond"}, {"body": ["armor", 1], "weapon": ["sword", 1]}, "side_left"],
        ["Лина", "жительница", 1050, 1084, {"skin": "light", "hair": "tail", "hair_color": "blond"}, {}, "side_left"],
        ["Старый Ив", "трактирщик", 944, 1130, {"race": "human", "skin": "light", "hair": "short", "hair_color": "white"}, {}, "down"],
        ["Рыбак", "на Пристани", cx - 100, cy + 4, {"race": "orc", "skin": "olive", "hair": "spiky", "hair_color": "black"}, {"feet": ["boots", 0]}, "side_left"],
    ]


def interact(f):
    cx, cy = f["camp"]
    return [
        {"kind": "bank", "x": 1066, "y": 999, "h": 22, "label": "Хранилище"},
        {"kind": "shop", "x": 1175, "y": 962, "h": 50, "label": "Лавка Миры"},
        {"kind": "board", "x": 972, "y": 965, "h": 40, "label": "Доска заказов"},
        {"kind": "talk", "x": 930, "y": 946, "h": 46, "label": "Горн, кузнец", "lines": [
            "Принеси руду с Тихих лугов — научу чинить и улучшать инструмент.",
            "Волчьи клыки тупят даже хорошую сталь. Береги клинок в лесу."]},
        {"kind": "talk", "x": 978, "y": 836, "h": 46, "label": "Стражник", "lines": [
            "Северные ворота — к Тихим лугам. Слизни там слабые: начни с них (ур. 1–3).",
            "Внутри стен ни одна тварь тебя не тронет. Город под защитой."]},
        {"kind": "talk", "x": 1064, "y": 836, "h": 46, "label": "Стражник", "lines": [
            "С лугов неси лён и руду — в мастерской Горна из них делают снаряжение.",
            "Сдавай добычу в хранилище у колодца — сумка не резиновая."]},
        {"kind": "talk", "x": 1262, "y": 1050, "h": 46, "label": "Стражница", "lines": [
            "Восточные ворота — в Волчий лес (ур. 3–6). Сначала окрепни на лугах.",
            "За мостом — лагерь Пристань: там рынок, костёр и вход в затопленную шахту."]},
        {"kind": "talk", "x": 1050, "y": 1084, "h": 46, "label": "Лина", "lines": [
            "Говорят, раз в тысячу находок вещь выходит сияющей!",
            "Вода в колодце ледяная даже летом."]},
        {"kind": "talk", "x": 944, "y": 1130, "h": 46, "label": "Старый Ив", "lines": [
            "В глубине Волчьего леса тропа уходит к Кругу Голема. Один туда не ходи.",
            "Платиновый Осколок Удачи... за жизнь видел всего два."]},
        {"kind": "talk", "x": cx - 100, "y": cy + 4, "h": 46, "label": "Рыбак", "lines": [
            "Клюёт плохо. Волки распугали всю рыбу.",
            "На северо-восток тропа к Кругу Голема, на юго-восток — Пещера эха."]},
    ]


def points_gd(p):
    m, f, cv = p["m"], p["f"], p["cave"]
    V = lambda xy: "Vector2(%d, %d)" % tuple(xy)
    src = [("ore", "Рудная жила", m["ore"], 1), ("ore", "Глубокая жила", f["ore"], 2),
           ("wood", "Древесина", f["wood"], 1), ("wood", "Старая сосна", f["pine"], 2),
           ("cloth", "Лён", m["cloth"], 1), ("cloth", "Шёлк", f["silk"], 2),
           ("fish", "Рыбалка", m["fish"], 1), ("fish", "Рыбалка", f["fish"], 2),
           ("herb", "Лечебные травы", m["herb"], 1),
           ("chest", "Скрытый тайник", f["chest"], 1), ("chest", "Скрытый тайник", m["chest"], 1),
           ("workshop", "Мастерская Горна", (931, 976), 1),
           ("cave", "Вход в пещеру", f["cave"], 1), ("exit", "Выход из пещеры", cv["exit"], 1),
           ("camp", "Пристань", f["camp"], 1),
           ("spring", "Родник", m["spring"], 1), ("shrine", "Камень удачи", f["shrine"], 1)]
    rows = ",\n\t".join('["%s", "%s", %s%s]' % (k, n, V(xy), ", %d" % t if t > 1 else "") for k, n, xy, t in src)
    cr = p["cave_rect"]
    return f"""extends RefCounted
## Сгенерировано tools/art/regions.py — не править руками, перегенерировать.

const CAMPS := {{"ford": Vector2(1020, 1005), "east": {V(f["camp"])}}}
const MINE_GATE := {V(f["gate"])}
const CAVE := Rect2({cr[0]}, {cr[1]}, {cr[2]}, {cr[3]})
const CAVE_ENTER := {V(cv["enter"])}
const CAVE_OUT := {V(f["cave_out"])}
const SOURCES := [
\t{rows}
]
const HAZARDS := [
\t["cold", {V(f["cold"])}], ["fire", {V(f["fire"])}], ["poison", {V(f["poison"])}], ["trap", {V(f["trap"])}]
]
"""


def water_mask(regions):
    mask = np.zeros((SIZE[1], SIZE[0]), np.uint8)
    for r in regions:
        mask[r.oy:r.oy + r.h, r.ox:r.ox + r.w] = r.water_mask().astype(np.uint8) * 255
    return Image.fromarray(mask, "L")


def compose(r, props):
    """Земля локации + тени + объекты — для превью и фона меню."""
    pdir = ROOT / "assets" / "custom" / "props"
    shadows = json.loads((pdir / "shadows.json").read_text(encoding="utf-8"))
    img = r.c.image().convert("RGBA")
    cache = {}
    def tex(k):
        if k not in cache:
            path = pdir / f"{k}.png"
            cache[k] = Image.open(path).convert("RGBA") if path.exists() else None
        return cache[k]
    mine = [p for p in props if r.ox - 60 <= p["x"] < r.ox + r.w + 60 and r.oy - 20 <= p["y"] < r.oy + r.h + 120]
    layer = Image.new("RGBA", img.size)
    for suffix in ("_shadow", ""):
        for p in mine:
            if suffix and p["k"] not in shadows:
                continue
            s = tex(p["k"] + suffix)
            if s is not None:
                layer.paste(s, (p["x"] - r.ox - s.width // 2, p["y"] - r.oy - s.height + 3), s)
        img = Image.alpha_composite(img, layer)
        layer = Image.new("RGBA", img.size)
    return img


def main():
    regions, lay, points = build()
    (OUT / "regions").mkdir(parents=True, exist_ok=True)
    for r in regions:
        r.c.image().save(OUT / "regions" / f"{r.id}.png", optimize=True)
    water_mask(regions).save(OUT / "water_mask.png", optimize=True)
    (OUT / "layout.json").write_text(json.dumps(lay, ensure_ascii=False), encoding="utf-8")
    (ROOT / "scripts" / "world_points.gd").write_text(points_gd(points), encoding="utf-8")
    town = next(r for r in regions if r.id == "town")
    compose(town, lay["props"]).crop((360, 150, 1000, 510)).convert("RGB").save(OUT / "menu_bg.png")
    if "--preview" in sys.argv:
        out = Path(sys.argv[sys.argv.index("--preview") + 1])
        out.mkdir(parents=True, exist_ok=True)
        for r in regions:
            compose(r, lay["props"]).convert("RGB").save(out / f"{r.id}.png")
    print("regions", [r.id for r in regions], "props", len(lay["props"]), "rects", len(lay["rects"]),
          "circles", len(lay["circles"]), "exits", len(lay["zones"]["exits"]))


if __name__ == "__main__":
    main()

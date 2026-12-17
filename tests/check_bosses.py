"""Проверка плана боссов: 30 атак у каждого, без повторов, с разными задачами для игрока.
Запуск: python tests/check_bosses.py"""
import collections, itertools, pathlib, re, sys
DOCS = pathlib.Path(__file__).resolve().parent.parent / "docs"
TAGS = "вбок ближе дальше вместе врозь сбить укрыться замереть нести место ритм спасти понять отбить бежать обойти".split()
STOP = set("его него героя герой героев всех друга каждый каждого через пока только один одного одному бить удар потом рядом себя себе место вместе найти атака атаки атаку".split())
bad = []
moves = {}                                  # (босс, номер) -> текст
for name in ("BESTIARY_1_50.md", "BESTIARY_51_100.md"):
    boss = None
    for line in (DOCS / name).read_text(encoding="utf8").splitlines():
        m = re.match(r"### (.+?)(?: `(boss_\w+)`|, \d+ уровень)", line)
        if m:
            boss = m[2] or {"Каменный Голем": "golem", "Колокольный Страж": "warden"}.get(m[1], m[1])
        if boss and re.match(r"\*\*(Атаки|Обычный|Тяжёлый|Звонкий)", line):
            for n, text in re.findall(r"(\d+)\. (.+?)(?=\. \d+\. |\.?$)", line):
                moves[boss, int(n)] = text
tags = collections.defaultdict(list)
boss = None
for line in (DOCS / "BOSS_MOVES.md").read_text(encoding="utf8").splitlines():
    m = re.match(r"### .+? `(boss_\w+)`", line)
    if m:
        boss = m[1]
    if boss and re.match(r"\*\*(Тяжёлый|Звонкий)", line):
        for n, text, tag in re.findall(r"(\d+)\. (.+?) \[(\w+)\]", line):
            moves[boss, int(n)] = text
            tags[boss, (int(n) - 1) // 10].append(tag)
            if tag not in TAGS:
                bad.append(f"{boss} {n}: нет метки {tag}")
bosses = sorted({b for b, _ in moves})
for b in bosses:
    have = sorted(n for x, n in moves if x == b)
    if have != list(range(1, 31)):
        bad.append(f"{b}: атаки {have}")
for key, row in tags.items():
    top, n = collections.Counter(row).most_common(1)[0]
    if n > 3 or len(set(row)) < 6:
        bad.append(f"{key}: «{top}» {n} раз, разных меток {len(set(row))}")
looks = {}                                  # «Как выглядит каждый бой»: у каждого босса своя перемена поля и свой приём
for line in (DOCS / "BOSS_MOVES.md").read_text(encoding="utf8").splitlines():
    m = re.match(r"\| .+? `(\w+)` \| (.+?) \| (.+?) \|$", line)
    if m:
        looks[m[1]] = [{w[:5] for w in re.findall(r"[а-яё]{4,}", c.lower()) if w not in STOP} for c in (m[2], m[3])]
for b in set(bosses) ^ set(looks):
    bad.append(f"{b}: нет строки «Как выглядит бой»")
for a, b in itertools.combinations(looks, 2):
    for i in (0, 1):
        if len(looks[a][i] & looks[b][i]) >= 3:
            bad.append(f"бои похожи: {a} и {b}")
seen = {}
for k, t in moves.items():
    if t.lower() in seen:
        bad.append(f"повтор: {k} и {seen[t.lower()]}: {t}")
    seen[t.lower()] = k
words = {k: {w[:5] for w in re.findall(r"[а-яё]{4,}", t.lower()) if w not in STOP} for k, t in moves.items()}
near = []
for a, b in itertools.combinations(moves, 2):
    if a[0] != b[0] and min(len(words[a]), len(words[b])) >= 2:
        same = len(words[a] & words[b]) / min(len(words[a]), len(words[b]))
        if same >= 0.6 and len(words[a] & words[b]) >= 3:
            near.append((same, a, b))
for s, a, b in sorted(near, reverse=True):
    bad.append(f"похожи на {s:.0%}: {a} «{moves[a]}» и {b} «{moves[b]}»")
count = collections.Counter(t for r in tags.values() for t in r)
print(f"боссов {len(bosses)}, атак {len(moves)}; метки: " + ", ".join(f"{t} {n}" for t, n in count.most_common()))
print("\n".join(bad) if bad else "OK")
sys.exit(bool(bad))

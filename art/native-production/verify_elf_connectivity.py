"""Check native body/appearance silhouettes with four-neighbour connectivity."""
from pathlib import Path
import json
from PIL import Image

ROOT = Path(__file__).resolve().parent


def connected(cell):
    points = {(x, y) for y in range(64) for x in range(64)
              if cell.getpixel((x, y))[3]}
    assert points, "Empty authored pose"
    pending = [next(iter(points))]
    visited = set(pending)
    while pending:
        x, y = pending.pop()
        for neighbour in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if neighbour in points and neighbour not in visited:
                visited.add(neighbour)
                pending.append(neighbour)
    return len(visited) == len(points)


count = 0
paths = sorted((ROOT / "elf-looks/sheets").glob("*.png"))
assert len(paths) == 44, "Expected 22 cases for both appearances"
for path in paths:
    with Image.open(path) as source:
        assert source.size == (2688, 192)
        source = source.convert("RGBA")
        for row in range(3):
            for frame in range(42):
                cell = source.crop((frame * 64, row * 64,
                                    (frame + 1) * 64, (row + 1) * 64))
                assert connected(cell), (path.name, row, frame)
                count += 1
assert count == 5544
result = {"cells": count, "neighbours": 4, "disconnected": 0,
          "scope": "22 appearance cases, both sexes, three views, 42 body poses; no weapons"}
(ROOT / "elf-looks/connectivity.json").write_text(
    json.dumps(result, indent=2) + "\n", encoding="utf-8")
print(f"OK: {count} elf body/look cells connected by four neighbours")

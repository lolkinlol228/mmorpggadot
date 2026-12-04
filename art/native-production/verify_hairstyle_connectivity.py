"""Check the brown-hair full pose sheets; other color sets share their geometry."""
from pathlib import Path
import json
from PIL import Image

ROOT = Path(__file__).resolve().parent
styles = json.loads((ROOT / "hairstyles.json").read_text(encoding="utf-8"))["styles"]
checked = 0
failures = []
for sex in ("male", "female"):
    for style in styles:
        image = Image.open(ROOT / "human-hairstyles" / f"{sex}-{style}.png").convert("RGBA")
        assert image.size == (2688, 192)
        for row in range(3):
            for frame in range(42):
                pixels = image.crop((frame * 64, row * 64, frame * 64 + 64, row * 64 + 64)).load()
                remaining = {(x, y) for y in range(64) for x in range(64) if pixels[x, y][3] >= 128}
                components = []
                while remaining:
                    pending = [remaining.pop()]
                    count = 0
                    while pending:
                        x, y = pending.pop()
                        count += 1
                        for neighbor in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                            if neighbor in remaining:
                                remaining.remove(neighbor)
                                pending.append(neighbor)
                    components.append(count)
                detached = sum(components) - max(components)
                if detached > 3:
                    failures.append((sex, style, row, frame, detached))
                checked += 1
assert not failures, failures
print(f"OK: {checked} full hairstyle pose cells; no detached fragments over 3 pixels")

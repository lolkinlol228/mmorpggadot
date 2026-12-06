"""Preserve total clip timing in GIF's 10ms clock without changing any image pixels."""
from pathlib import Path
import json
from PIL import Image

ROOT = Path(__file__).resolve().parent / "rear-slash-study"
TIMES = json.loads((ROOT / "poses.json").read_text())["frame_ms"]


def set_delays(path, durations):
    data = bytearray(path.read_bytes())
    assert data[:6] in (b"GIF89a", b"GIF87a")
    offset = 13 + (3 * 2 ** ((data[10] & 7) + 1) if data[10] & 128 else 0)
    frame = 0
    while data[offset] != 0x3B:
        kind = data[offset]
        if kind == 0x21:
            label = data[offset + 1]
            if label == 0xF9:
                assert data[offset + 2] == 4 and frame < len(durations)
                data[offset + 4:offset + 6] = int(durations[frame] // 10).to_bytes(2, "little")
                frame += 1
            offset += 2
        elif kind == 0x2C:
            flags = data[offset + 9]
            offset += 10 + (3 * 2 ** ((flags & 7) + 1) if flags & 128 else 0)
            offset += 1  # LZW code size.
        else:
            raise AssertionError((path.name, offset, kind))
        while data[offset]:
            offset += data[offset] + 1
        offset += 1
    assert frame == len(durations)
    path.write_bytes(data)


for sex in ["male", "female"]:
    for mode, speed, hold in [("preview", 1, 800), ("slow-preview", 3, 1000), ("no-smear-preview", 1, 800)]:
        elapsed = previous = 0
        durations = []
        for ms in TIMES:
            elapsed += ms * speed
            rounded = ((elapsed + 5) // 10) * 10
            durations.append(rounded - previous)
            previous = rounded
        durations.append(hold)
        path = ROOT / f"{sex}-{mode}.gif"
        set_delays(path, durations)
        image = Image.open(path)
        assert image.n_frames == 13
        actual = []
        for frame in range(image.n_frames):
            image.seek(frame)
            actual.append(image.info["duration"])
        assert actual == durations and sum(actual) == sum(TIMES) * speed + hold
print("OK: normal/slow GIF totals 400/1200ms plus review hold; image blocks untouched")

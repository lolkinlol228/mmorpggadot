"""Reproduce the saved sole-edge measurement; never manufacture an after capture."""
import json
from pathlib import Path
import sys

root = Path(__file__).parent
stage = sys.argv[1] if len(sys.argv) > 1 else "before"
assert stage in ("before", "after")
trace = json.loads((root / f"{stage}-trace.json").read_text())
result = {}
for race in ("human", "elf"):
    for row, direction in enumerate(("down", "up")):
        samples = [s for s in trace if s["race"] == race and s["row"] == row]
        segments, active, wraps = [], [], []
        def finish():
            if not active:
                return
            ys = [s["sole_y"] for s in active]
            local = [s["sole_local_y"] for s in active]
            segments.append({"ticks": [active[0]["tick"], active[-1]["tick"]],
                             "samples": len(active), "range_px": max(ys)-min(ys),
                             "net_px": ys[-1]-ys[0],
                             "local_sole_range_px": max(local)-min(local)})
            active.clear()
        for previous, current in zip(samples, samples[1:]):
            if previous["column"] == 9 and current["column"] == 2:
                wraps.append({"tick": current["tick"],
                              "delta_y": current["sole_y"]-previous["sole_y"]})
        for sample in samples:
            if sample["contact"]:
                active.append(sample)
            else:
                finish()
        finish()
        result[f"{race}-{direction}"] = {"contact_segments": segments,
                                         "wrap_7_to_0": wraps}
(root / f"{stage}-measurements.json").write_text(
    json.dumps(result, indent=2) + "\n", encoding="utf-8")
for key, value in result.items():
    complete = [s for s in value["contact_segments"] if s["samples"] == 9]
    print(f"{key}: complete support intervals={len(complete)}; "
          f"edge drift={[s['net_px'] for s in complete]}; "
          f"wrap={[s['delta_y'] for s in value['wrap_7_to_0']]}")

"""Сохраняет все фигурки рядом: python art/direction/kin/build.py"""
from pathlib import Path

import foes
import folk
import town

if __name__ == "__main__":
    out = Path(__file__).parent / "png"
    out.mkdir(exist_ok=True)
    for sheet in (folk, town, foes):
        for name, draw in sheet.ALL.items():
            draw().save(out / f"{name}.png", optimize=True)

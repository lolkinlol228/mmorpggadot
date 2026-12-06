# Native battle hammer

Existing item ID: hammer. No new item, race, action, balance or combat duration.
Eight independently authored glyph drawings are in hammer_drawings.py and
hammer-views.json. The native head has separate lit top/front/dark end planes;
its wrapped wooden handle has a warmer, lower-contrast ramp. Grip positions are
explicit and verified against leather pixels. There is no raster rotation,
mirroring, generated picture, downsampling or pose replacement.

Editable source: hammer-views.aseprite, eight named view layers. Roundtrip.png
matches views.png byte-for-byte. Six native 32px inventory rarity icons are
installed via the existing Items.icon/DrawnIcons path. Only metal changes with
rarity; wood is preserved. Geometry and pixel density stay fixed.
Pack_native_hammer fits 540 complete bindings to the existing human/elf grips,
with no clipped source pixels. Their existing heavy/chop poses and 340ms timing
are retained, and guard equals the last recovery key. The old procedural ground
arc is suppressed for this native weapon. The two named relic hammer variants
still use their prior complete renderer until their own artwork is ready.

Capture_native_hammer runs the ordinary game and production CharBaker, without
texture overrides. Four captures cover human/elf, male/female normal and slow
arrangements, all three views, 8 walk + 8 run + 6 strike keys and return to idle.
All four completed without SCRIPT ERROR/ERROR. Native key/metal previews and
actual game-scale captures were inspected; no claim that a video was watched.
Review_native_hammer builds 216-frame/3600ms GIFs preserving the 60Hz clock.

Test_native_hammer verifies native grips, Aseprite RGBA, all six live item icons,
normal attack timing/directions/return and explicit relic fallback. Native human,
elf, pose, extended-motion, art (4462 checks), gifts (250), gift-adventure and market
(54) regressions passed. Verify_hammer_baseline compared 24 complete sheets for
all previously fitted sword/axe/dagger/relic blades, both races/sexes: every pixel
is identical to 99ebb5e. The Python wrapper recreates the temporary baseline code
from that commit and removes it after checking; no old art or production module
is reintroduced. Human/elf source pose files and body assets were not changed.

References examined: project shading-and-form guidance; Pedro Medeiros/Saint11
Metal tutorial https://github.com/saint11/Saint11Tutorials/blob/master/Metal.gif
(CC-BY 4.0, https://github.com/saint11/Saint11Tutorials). First diagram frame was
visually inspected, not a claim of watching all 48 GIF frames. Applied distinct
metal/wood ramps, sharp sparse highlights, consistent screen lighting. No diagram
pixels or assets copied into the game; temporary reference inspection removed.

Build: hammer_drawings.py -> render_native_hammer.py -> assemble_native_hammer.lua
(Aseprite batch) -> pack_native_hammer.py -> Godot import/runtime tests/capture.
The human/elf pack scripts also regenerate the hammer bindings after their grips.
Files: above source/build/review scripts; scripts/native_{human,elf}_baker.gd
(new family only); assets/custom/native_{human,elf}/*weapon-hammer.png; six
assets/custom/redesign/items/hammer_r*.png; tests/test_native_hammer.gd and the
existing unsupported-family expectation in test_native_human.gd; progress.json.
Unrelated project.godot, tools/, layout and fire/wind are preserved. No push.

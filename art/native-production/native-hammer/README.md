# Native battle hammer

Existing item IDs: hammer, bell_hammer, mountain_hammer. No new item, race, action, balance or combat duration.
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
arc is suppressed for this native weapon. The two existing relic variants now have their own materials, engraved marks and
bronze rim geometry, including their own inventory icons and runtime weapon layers.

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

## Existing relic variants completed

Hammer-relics.json specifies native material/detail overlays on the shared forged
construction. Bell hammer uses bronze, an etched bell and a rolled lip; mountain
hammer uses a matte stone ramp and a restrained inset rune. These are existing
items, not new entities/actions. Each variant has eight native views and an editable
Aseprite source with an exact RGBA roundtrip. Relic hue/material stays intrinsic;
ordinary rarity tint is not allowed to destroy its identity. No bloom or floating
world decal was added. The generic unrated hammer icon now also uses the new art.
All generated relic silhouettes have a single four-connected component, including
the lip details; no detached decorative pixels are accepted.

Total family pack: 24 source views, 1620 complete human/elf bindings, three existing
item IDs. Four additional ordinary-scene relic captures cover all views and both
appearances. Bell is on the normal local review row, mountain on the slow remote
row; the swapped run exchanges male/female. Normal 340ms timing for every variant
is separately tested. This is not an exhaustive Cartesian visual approval.
Final captures completed without SCRIPT ERROR/ERROR. Inspectable native material
previews and actual engine key frames were viewed; no full-video viewing claim.
The final test_native_hammer covers all three item identities, live icons, existing
look/equipment composition, all directions/phases, exact guard and source grip.
The final 24-sheet comparison to 99ebb5e still passes. All nine runtime regressions
(native hammer/human/elf/pose/extended motion/art/gifts/gift-adventure/market) pass.

Additional source/build files: hammer-relics.json, render_hammer_relics.py,
assemble_hammer_relics.lua; native-hammer/{bell_hammer,mountain_hammer}/ sources.
Runtime additions are only the two corresponding held-weapon layers per appearance
in native_human/native_elf and existing relic item icon replacements. Character body
assets, source poses and host rules/stats are unchanged. Other races still use the
complete previous renderer until their own body fitting is done. Other weapon
families, races, tools, enemies and items remain open in the overall art task.

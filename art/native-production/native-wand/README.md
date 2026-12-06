# Existing basic wand

Existing item ID: wand. Eight independent native pixel drawings, six 32px rarity
icons and 540 human/elf equipment bindings. Source: wand_drawings.py and
wand-views.json; editable source: wand-views.aseprite. Aseprite roundtrip is exact
RGBA. No generated/downsampled picture, raster rotation, mirrored drawing or
translated limb cutout. Every weapon silhouette is connected; grip pixels and
packing bounds are verified. Wood remains unchanged with rarity; only setting
and gem use the existing rarity accent.

Production CharBaker now fits this wand to both human/elf appearances. Existing
six pointing/stab body keys are reused for bolt, with their timing weights
normalized to the unchanged 220ms action. This is equipment fitting, not a newly
drawn casting body animation. Existing stance, hair, eyes, clothes, boots and
headgear layers remain separate. Other races and unsupported equipment retain
the complete legacy renderer. The subsequent dawn_scepter subdirectory adds that existing relic with its own
separate setting, palette and icons; it is never substituted with a basic wand.

Four ordinary-game captures cover both races, both sex/speed permutations,
three native views, walk/run, all six pointing keys and exact stance return.
Each capture also fires an actual host basic attack through c_shot_fly into the
ordinary client projectile renderer: holy, speed 420, unchanged mechanics.
This local host check is not a two-person network playtest. Normal and slow
controller playback was captured; static game-scale/key images were inspected.
No claim of watching every frame of a video. GIFs preserve 216 frames/3600ms.

Checks: test_native_wand, native_hammer, native_human, native_elf, native_pose,
extended_motion, art, gifts, gift_adventure and market all passed without
SCRIPT ERROR/ERROR. verify_wand_baseline compares all pixels of 36 existing melee
appearance sheets against 44dfe47. No existing body, pose or hammer assets changed.

Reference examined: Pedro Medeiros/Saint11 gems diagram, first frame visually
inspected (not the entire 44-frame animation):
https://github.com/saint11/Saint11Tutorials/blob/master/gems.gif
CC-BY 4.0: https://github.com/saint11/Saint11Tutorials
Applied distinct facet values, one controlled main highlight and separation
between warm handle, muted mount and cool crystal. No reference pixels copied.
Style: retain project native density, clustered pixels, screen-consistent light,
no baked glow covering faces/text, no unrelated particle or casting action.

Build: wand_drawings.py -> render_native_wand.py -> assemble_native_wand.lua
(Aseprite batch) -> pack_native_wand.py -> Godot import/tests/capture.
Runtime human/elf pack scripts regenerate these layers alongside existing gear.
Remaining ranged items, races, enemies and tools are tracked in progress.json.

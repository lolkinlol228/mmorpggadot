# Existing basic staff

Existing item ID staff. Eight independently drawn native glyph views and six
32px inventory rarity icons. Unlike the short wand, the staff has a long matte
wooden shaft, a wrapped middle grip, a ferrule and a cool crystal clasp. Source
staff_drawings.py / staff-views.json; eight-layer staff-views.aseprite roundtrip
matches views.png RGBA. All drawings are connected; the diagonal inventory view
fits at its native density (no reduction). Rarity accents affect only metal and
crystal; the wood/wrap stays unchanged. No generated picture, mirror/rotation,
translated limb cutout or source body modification.

Production human/elf layers preserve both appearances, their own bodies, heads,
hair, clothes, boots and headgear. 540 complete bindings fit the existing grips
without clipped pixels. Existing six pointing body keys and their weight order
are used for the existing bolt action, normalized to the unchanged 220ms. This
is fitting a long weapon, not a newly authored body casting choreography. The subsequent soul_lantern subdirectory fits the existing named relic with
its separate steel cage, violet material and icon identity. Other unsupported equipment/races retain that fallback.

Four ordinary game captures use the production CharBaker and PlayerView, no
texture override. Both normal/slow sex arrangements, human/elf, three authored
views, all 8 walk / 8 run / 6 pointing keys and stance return are captured.
Real host basic_attack reaches c_shot_fly/client projectile: existing arcane/380.
No two-human network playtest claimed. Game-scale stills and native keys were
visually inspected; full controller playback captured, not a claim to watching
every video frame. GIFs preserve 216 frames / 3600ms.

Tests passed: native_staff, native_wand, native_dawn_scepter, native_hammer,
native_human, native_elf, native_pose, extended_motion, art, gifts,
gift_adventure, market. verify_staff_baseline checks all pixels of 44 previously
fitted appearance sheets against bee3e6d. Prior body and weapon assets unchanged.

Original artist references: Pedro Medeiros/Saint11 Wood and Silhouette diagrams:
https://github.com/saint11/Saint11Tutorials/blob/master/Wood.gif
https://github.com/saint11/Saint11Tutorials/blob/master/Silhouette.gif
License CC-BY 4.0: https://github.com/saint11/Saint11Tutorials
First diagram frames inspected (41/63 frame GIFs, not full playback). Applied
large identifiable silhouette, upper-left screen light, restrained longitudinal
wood clusters and material separation. No diagram art copied into the game.
Temporary downloaded references removed. Project palette and density retained.

Build: staff_drawings.py -> render_native_staff.py -> assemble_native_staff.lua
(Aseprite batch) -> pack_native_staff.py -> Godot import/tests/capture.
Native runtime human/elf pack scripts regenerate these equipment layers.

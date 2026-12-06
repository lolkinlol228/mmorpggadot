# Existing Dawn Scepter

Existing item ID: dawn_scepter; no new weapon or mechanics. Shares the already
fitted literal wrapped shaft/grips with the basic wand. Eight separately drawn
native setting diagrams replace its small cool crystal with a golden forked
setting and amber facets. The source diagrams are dawn_scepter_drawings.py and
dawn-scepter-views.json; editable eight-layer Aseprite source and exact-RGBA
roundtrip are included. All silhouettes are connected. No raster rotation,
mirroring, limb transformation, generated picture or downsampling.

Six inventory rarity paths retain this named relic's fixed material identity,
matching the production weapon palette. Human/elf, both appearances, retain
separate body/head/hair/clothes/boots/headwear layers. Existing six pointing
body keys are fitted, not newly drawn; bolt duration remains 220ms. Unsupported
races/equipment retain their complete old renderer. Completed hammers and other
melee assets are untouched.

Four ordinary-scene captures cover both races and both normal/slow sex
arrangements, all three authored views, all walk/run/pointing phases and ready
return. Real host basic_attack reaches the ordinary client projectile renderer:
arcane, speed 380, unchanged. This exact existing named-item behavior differs
from basic wand holy/420 and was deliberately preserved. No two-human network
playtest is claimed. Static native and in-game keys were inspected; controller
playback captured, not a claim that every video frame was watched.

Tests: native_dawn_scepter, native_wand, native_hammer, native_human, native_elf,
native_pose, extended_motion, art, gifts, gift_adventure, market passed.
The icon check compares visible RGBA and alpha: Godot's existing alpha-border
import fills RGB beneath fully transparent pixels, so transparent RGB bytes
are not an artwork change. Existing import settings are retained.
verify_dawn_baseline checks complete RGBA of 40 previously fitted appearances,
including basic wand, against 4163414. Existing body/pose/hammer source assets
were not changed. Numeric checks are not a claim of artistic approval.

References/material rules continue the basic wand work: Saint11 gems diagram,
first frame inspected, https://github.com/saint11/Saint11Tutorials/blob/master/gems.gif
(CC-BY 4.0). Distinct warm gold socket / amber facets / matte wrapped wood,
controlled sparse highlights, no bloom drawn across characters or labels.
No reference pixels or characters copied. Project density/light/anchors remain.

Build: dawn_scepter_drawings.py -> render_native_wand.py --dawn ->
assemble_dawn_scepter.lua (Aseprite batch) -> pack_native_wand.build(item=
'dawn_scepter'). Human/elf pack scripts also regenerate this existing relic.
Capture/review_native_wand accept --dawn, --elf and --swap.

# Existing Soul Lantern

Existing item ID soul_lantern, retaining the existing staff/bolt mechanics.
Eight separately authored steel cage settings and violet glass/light replace
only the basic staff head region. The literal wooden shaft and grip positions
are preserved. Source soul_lantern_drawings.py / soul-lantern-views.json;
editable eight-view soul-lantern-views.aseprite and exact RGBA roundtrip included.
All native silhouettes remain connected and fit runtime bindings unclipped.
The diagonal icon fits 32px natively: no shrinking. All six rarity icon paths
and weapon grades preserve this named relic's fixed steel/violet identity.
No new glow overlay, external bloom, animated flame, gameplay or item ID.

Production CharBaker fits human and elf, both appearances, existing clothing,
boots, headwear, hair and face customization. Existing six pointing body poses
are reused, not newly redrawn: the bolt action is still 220ms. Unsupported
races/equipment retain their complete prior renderer. No prior source body,
pose, hammer, wand or staff image was edited.

Four ordinary-game captures use the actual production CharBaker/PlayerView,
including both normal/slow appearance arrangements, three native views, every
8 walk / 8 run / 6 pointing key and stance return. Each fires a real host basic
attack through c_shot_fly into the usual client projectile renderer: arcane,
speed 380, unchanged. This is local host validation, not two-human network QA.
Native art and game-scale key images were inspected. Controller playback is
captured; no claim that every video frame was watched. GIFs: 216 frames/3600ms.

All thirteen runtime regression scripts passed: native_soul_lantern,
native_staff, native_wand, native_dawn_scepter, native_hammer, native_human,
native_elf, native_pose, extended_motion, art, gifts, gift_adventure, market.
verify_lantern_baseline checks all pixels of 48 prior appearance sheets against
7abc5af, including the completed basic staff. Numeric checks do not certify
artistic approval. Transparent icon RGB padding from existing Godot import is
excluded from visible-pixel comparisons; visible RGBA/alpha are checked.

References: prior staff Wood/Silhouette diagrams and Saint11's Metal diagram,
https://github.com/saint11/Saint11Tutorials/blob/master/Metal.gif
CC-BY 4.0: https://github.com/saint11/Saint11Tutorials
First Metal diagram frame inspected (48-frame GIF, not full playback). Applied
cold desaturated steel ribs, sparse high-contrast highlights, a restrained
violet inner cluster and warm matte wood. No tutorial pixels or assets copied.
Temporary reference files removed. Screen light/density match existing assets.

Build: soul_lantern_drawings.py -> render_native_staff.py --lantern ->
assemble_soul_lantern.lua (Aseprite batch) -> pack_native_staff.build(item=
'soul_lantern'). Human/elf pack scripts regenerate both existing staff items.
Capture/review_native_staff accept --lantern, --elf, --swap.

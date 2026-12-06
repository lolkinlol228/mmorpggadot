# Extended human motion atlas

This is an integration source, not a complete production customization replacement.
The original 42-column master remains reproducible and unchanged. This 48-column,
80px-cell atlas preserves its baseline indices, replaces the rear slash with the
12-key descending cut (18–23, 42–47), and includes armed ready/walk/run/block views.
Transparent padding preserves native pixel density and the foot pivot (40,54).
Both appearances are included. Front/side retain the existing six authored keys;
this pass inspects them, but does not claim to have newly redrawn them.

`pack_human_motion.py` copies exact source pixels. `animation.json` supplies
per-direction columns and timing. `NativePose.bind_layout` attaches that layout;
PlayerView uses it, freezes attack direction and avoids doubling an embedded
sword sweep. Legacy 42×48 and authored 42×64 sheets retain their old behaviour.

The rear source is 400ms. Live combat remains 240ms: timing weights are normalized,
not used to change host balance. `capture_human_motion.gd` exercises the real
PlayerView in a running Godot game with an isolated neutral review backdrop.
Top two rows are normal combat speed; bottom two are 3× slow. Columns are front,
rear, side; male/female are the two rows within each speed group.
`review_human_motion.py` makes a 156-frame / 2600ms GIF, preserving the captured
60Hz clock through GIF 10ms quantization. The capture drives `_process(1/60)`
explicitly to produce deterministic review frames; it is not a wall-clock video.

Validation: test_extended_motion, test_native_pose and test_art pass. Both real
Godot capture runs completed with no SCRIPT ERROR, including all 12 rear keys.
Key strips were visually inspected at integer enlargement and the complete game
scale capture was inspected. These checks are not a claim that a full animation
video was watched or that the user approved the result.

The main CharBaker still uses the production multilayer assets. Do not install
this fixed armor/sword source as a universal skin: doing so would drop equipment,
hair, race and rarity choices. Remaining work is native multilayer fitting and
production-baker installation, the remaining agreed views/races/gear and enemies.
Editable descending-cut sources remain in ../rear-slash-study/*.aseprite and
poses.json; baseline action layers remain in their human-* source directories.

Reference mechanics: Slynyrd Pixelblog 58 (body before gear, action phases),
Sakurai attack-animation transcript (guard/windup/contact/follow-through/recovery).
Exact sources and honest access details are in ../rear-slash-study/references.json.
No borrowed character pixels, raster limb rotations, interpolation or downsampling.

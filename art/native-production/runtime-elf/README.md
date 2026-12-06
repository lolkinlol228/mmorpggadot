# Production elf integration

CharBaker now selects NativeElf for the fitted elf body/equipment combinations.
The human baker and human runtime assets are unchanged. Elf body proportions,
leg poses and head anchor (0,-1) come from the existing elf sources; no human body
substitution, resizing, raster limb rotation or new animation choreography.

The current elf sword source has six keys in each view. It remains its own clip;
it is not the twelve-key human rear descending-cut study. Earlier rear drafts were rejected for coordination. This integration follows
the latest instruction to preserve the current elf assets, without loading older
versions from Git or any rejected art directories. Numeric clearance is not
treated as visual approval.
Reference/source revision: existing elf-slash source at this checkout, including
its short-arc corrections; pixel comparisons below explicitly bind this version.
This is preservation/integration of current artwork, not a claim of new user art
approval or a repair certified solely by clearance/count tests.

Body is fitted to four material outfits, with separate skin, boots and garment
masks. Robe hem uses the existing native garment drawing registered to the elf's
unchanged belt/boot line. All permitted elf hair/colour/eye/mark/skin IDs remain;
pale is its own ramp. Native ears and covered hair respect headgear. Item IDs,
stats, forge properties and host combat timing remain unchanged.
Shared appearance/weapon/boot drawings remain shared resources; body/leg layers
and runtime cache are separate from the human. Unsupported combinations retain
the whole previous renderer until their corresponding native art is fitted.

Test_native_elf checks all 252 original bare-weapon armor pose cells byte for byte,
plus exact original equipped run and sword frames for both appearances. It checks
visible fingers at every walk/run/sword grip, guard/recovery equality, all axis
directions, the complete eight-key walk/run indices, existing option IDs, pale,
rarities and headgear not freezing another body over the live action.

Capture_runtime_elf starts the ordinary game and uses production CharBaker output,
without overriding actor textures. It drives actual PlayerView at 60Hz through
idle -> walk -> run -> stop -> sword -> idle. First row is direct local position;
second row uses remote target interpolation and a slow review strike. Each actor
shows all 8 walk / 8 run / 6 sword keys. A second run swaps male/female rows, so both
appearances are captured at normal and slow strike speed. This is controlled
controller playback, not a claim of live network traffic or collision navigation.
Both final captures completed with no SCRIPT ERROR/ERROR; game-scale captures and
key views were inspected. No claim that a video tutorial/playback was watched.
Review_runtime_elf makes 216-frame / 3600ms GIFs without changing sprite pixels.

References consulted for review mechanics (not copied pixels):
https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation
Public article read: separate anticipation/contact/follow-through/recovery,
weapon-dependent timing and returning to the idle position. Retained the project's
own 240ms timing rather than adopting the tutorial's 400ms example.
https://pixelart.school/learn/pixel-art-anticipation
Roman Gurbanov public lesson read: anticipation, easing and readable secondary
motion. No added perpetual cloth/wind animation; this task preserves existing art.

Remaining agreed work continues in progress.json. No push.

Source lineage: 44c55b6 introduced the confined elf cut; current rear source also
contains the later 6d14b4e arm/grip changes. This integration uses HEAD exactly
(SHA256 f0684a360bb999befab4ead299a978399c4e799ebc62b0e54bcf45f8a97991e2),
not a reset to the earlier commit. No source pose files were edited in this pass.

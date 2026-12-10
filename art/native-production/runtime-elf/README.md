Актуальная корректировка ранних поз: `../correction-audit/validation.md`.
Игровые записи текущего прохода находятся в `../correction-audit/`; старые GIF
ниже относятся к прежним контрольным точкам. Лицо и текущие 36/60 px сохранены.

---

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

## Axe/dagger and final transition checks

The production elf now also uses the existing native axe/dagger views, including
Shadow Fang, fitted to its own recorded grips. Pack_runtime_elf_melee verifies
504 complete weapon bindings with no rotation, resizing or clipping. Source
walk/run/attack anatomy remains unchanged; six-key chop/stab images also compare
literally with the existing equipped elf source for both appearances and all views.
Idle matches the relevant final recovery key exactly. Combat durations stay
340ms for axe / 160ms for dagger. Native basic attacks suppress the old procedural
ground-circle arc; ability effects are unchanged. The human implementation/assets
were not edited. Bare native profession hand anchors are tested separately.

Both melee scene captures (normal male/slow female and the swapped arrangement)
show all 8 walk, 8 run and 6 attack phases per actor, then return to idle. The final
captures after arc removal completed without SCRIPT ERROR/ERROR. Review GIFs:
melee-playback.gif and melee-swapped-playback.gif. Captures use target interpolation
for the remote review row; the separate host/guest test below exercises real RPCs.

Coverage of appearance is each existing option ID separately, every hair-colour
ID, all hairstyle/colour resource pairs, and mixed scene examples; not an exhaustive
render of every possible combination. Headgear does not paint a frozen body over
the action, fingers remain visible at the authored weapon grips, and reference
body/foot/head pixels are unchanged. Passing tests is not a new user art approval.

Final network smoke: two fresh named heroes joined via the normal host/join menu
path on isolated port 24719, with user://autotest saves. Host was male/light elf;
guest was female/pale elf with white braid/violet eyes/leafmark. Their saved race,
sex and tone were independently verified by verify_runtime_elf_coop.gd.
[host] игрок вошёл: NativeElfHost (peer 1), предметов: 1
[host] игрок вошёл: NativeElfGuest (peer 1186914259), предметов: 1
[client] в мире: игроков 2, врагов 87
[autotest] NativeElfGuest кладёт в обмен: Клинок Бездны #114
[autotest] NativeElfHost: saved elf appearance verified, sex m, skin light
[autotest] NativeElfGuest: saved elf appearance verified, sex f, skin pale
Host/guest stderr was empty; no SCRIPT ERROR/ERROR in the final run.

Final regressions passed: test_native_elf, test_native_human, test_native_pose,
test_extended_motion, test_art (4462 checks), test_gifts (250 gifts),
test_gift_adventure and test_market (54 checks). No check-only result is used.
The existing goal tool still reported usageLimited; no resume operation is exposed
by the available goal tools. This did not prevent the completed work in chat, but
automatic goal continuation still requires the app's manual Resume control.

Files for this integration:
- scripts/char_baker.gd and scripts/native_elf_baker.gd: production selection/composition.
- assets/custom/native_elf/: own body/masks, face/ears, held weapons and layout metadata.
- art/native-production/pack_runtime_elf.py and pack_runtime_elf_melee.py: reproducible packs.
- art/native-production/capture_runtime_elf.gd, review_runtime_elf.py and verify_runtime_elf_coop.gd: scene playback, previews and saved-coop appearance verification.
- tests/test_native_elf.gd: source equality, options, grips, transitions and item families.
- tests/test_native_human.gd: existing fallback expectation updated when elf integration was installed.
- art/native-production/README.md, progress.json and runtime-elf/: status/evidence/previews.
No human source drawings, human runtime module/assets, tools/, layout.json, gifts,
host combat balance or the existing unrelated project.godot changes were edited.

> REJECTED by the user: articulated cutout motion and flat weapon batch.
> Do not use these animations or weapons for production. The accepted static
> reference has been frozen separately in art/walk-keyframes/source/.
> Active work and full remaining scope: art/native-production/progress.json.

# Selected character: animation batch 1

The user selected option 1 (grounded) and accepted its original side view.
`source/approved-base.png` freezes that exact sheet, including its original
faces. The later `character-study` and `grounded-refine` face experiments
were rejected and are not inputs here.

## Delivered

- Two human character appearances, three directions, 42 frames each.
- Idle, 8-frame walk, 8-frame run, 6-frame slash/chop/stab, use, hurt, block.
- Eight new hand-authored native weapon grids in weapons.json: sword, axe,
  hammer, dagger, bow, staff, wand, abyss blade. 24x24 cells, binary alpha.
- Matching weapon overlays for all 252 character poses per weapon.
- Editable heroes.aseprite timeline with direction layers, separate optional
  weapon layers, nine animation tags, and per-frame timing.
- GIF previews and real-town screenshots. Background is preview-only.

## Construction and limitations

The accepted raster is reused at its existing native pixel size; no new
image generation or downsampling. Limbs are articulated at shoulders,
elbows, hips and knees with nearest-neighbour native raster sampling.
The head translates by whole pixels and is not rotated or repainted.
These are articulated animation drafts, not individually repainted final
keyframes. Idle intentionally holds the chosen standing drawing.

48x48 cell, foot pivot (24,38). Atlas columns match scripts/hero_pose.gd.
Rows are male down/up/right, then female down/up/right. Left mirrors right.
JSON records exact timing; GIF timing is quantized to 10ms by its format.
Weapon origins are recorded in equip.gd. The body source retains its original
palette and alpha; new weapon sprites use hard pixel edges.

## Runtime status

NOT installed into char_baker.gd. The runtime supports seven races, body
slots, hairstyles and equipment tiers; replacing that with one fixed armour
sheet would remove customization. Racial heads, clothes, armour layers,
remaining characters and enemies still need production work and review.
The preview cycles are played only in this art harness. The production
movement/attack state machine, balance, environment wind and fire are untouched.

## Rebuild and verification

Run from project root with Godot 4.7.2 / Aseprite CLI:

1. Godot --headless --path . --script art/grounded-animation/build.gd -- --autotest
2. Aseprite -b --noinapp --script art/grounded-animation/weapons.lua
3. Godot --headless --path . --script art/grounded-animation/equip.gd -- --autotest
4. Aseprite -b --noinapp --script art/grounded-animation/assemble.lua
5. Godot --headless --path . --script art/grounded-animation/verify.gd -- --autotest
6. Godot --path . --script art/grounded-animation/context.gd -- --autotest --day --background

The verification checks all 252 occupied frames, original standing artwork,
intact face pixels, no horizontal limb clipping, distinct walk poses and
matching weapon atlas dimensions / binary alpha. It does not certify art
quality, animation readability or complete runtime integration.

Export previews with Aseprite -b --noinapp --tag walk native/preview.aseprite
--scale 4 --save-as native/walk.gif (similarly run/slash/chop/stab).

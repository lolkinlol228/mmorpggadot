# Rear slash: whole-pose 12-key study

Native 80x80 cells, pivot (40,54); added transparent registration padding keeps the accepted figure at exactly the same pixel scale. Each key stores a complete body grid in poses.json. The approved head is a fixed literal reference layer. No raster limb translations, rotations, tween rig or image downsampling.

The source action has 12 keys / 400ms. Normal review adds an 800ms ready hold; slow review uses 1200ms / a 1000ms hold. A tapered filled blade smear appears in two fast keys; body/head are always crisp. GIF delays are error-diffused onto its 10ms clock without editing image blocks by retime_study_previews.py. Source PNG/Aseprite timing and pixels remain canonical.

Rendering: render_rear_slash_study.gd, assemble_rear_slash_study.lua, verify_rear_slash_study.gd. capture_rear_slash_study.gd plays real AnimatedSprite2D frames in the town: normal and 3x-slow, both appearances. All twelve keys were observed at each speed. validation.json records connectivity, head and sole checks.

This is a separate motion study. It is not installed into the 42-key master or the production character baker. Earlier six-key rear drafts demonstrated clearance but were rejected for pose coordination. Do not mark them as visually approved based on numeric tests. Next integration needs a separate variable-length attack clip with its own cell/pivot/timing, preserving the existing master layout and customization.

## Stance/arm revision

The two feet are no longer frozen in parallel. The lead foot stays planted; the rear heel rolls and rises through contact, then settles. The forearm is constructed around the elbow/wrist rather than positioned to fit a blade endpoint. Three construction key maps are recorded in poses.json; construction-keys.png shows ready/load/contact. Source heads and figure scale remain exact.

References used for construction: Michael Hampton gesture/weight-bearing notes (https://www.proko.com/course-lesson/what-you-need-to-know-about-gesture), Skallagrim footwork/grip/cutting reference (https://www.youtube.com/watch?v=vQOYdl334V4), and Pedro Medeiros top-down attack diagram on page 8 (https://cdn-learn.adafruit.com/downloads/pdf/makecode-arcade-pixel-animation.pdf#page=8). These guide pose mechanics, not sprite copying.

## Descending cut revision

The prior rising-blade motion was replaced with a loaded raised windup, a fast descending diagonal cut, low follow-through and a distinct recovery arc. Two tapered filled sweep keys carry the fast blade motion, with a no-smear preview for inspecting the pose itself. Only the loaded rear windup uses behind-head projection; the head pixels are still literal and the active blade stays clear. The source study uses 400ms; production combat timings were not changed. References and what was actually examined are recorded in references.json.

Current comparisons: descending-cut-normal.gif, descending-cut-slow.gif, descending-cut-clean.gif. Older stance-revised GIFs are historical studies, not the current result.

The smear is rooted at the actual hand grip and sweeps the blade sector, not a circle around the body. Aseprite and Game playback are checked both with and without that effect. The gameplay renderer/balance is unchanged; the 400ms source study remains separate from the production 42-key master.

# Native character study

Unapproved static front pose. Not installed into the runtime character baker.
48x48 canvas, 37px figure, feet at y38. Native hand-authored pixel grid;
no generated raster, resampling or smoothing. 19 visible colours.

Sources: hero.json and native/hero.aseprite (body/head layers).
create_aseprite.lua builds the editable Aseprite document from the grid.
export.gd checks binary alpha, dimensions and a connected silhouette.
context.gd captures the draft beside existing art in the real town.
Run Godot scripts with --autotest to isolate saves.

Pending: side/back poses, anatomy and face review at game scale,
expressions, equipment fit, races and animation. These are not approved
by the static export checks.

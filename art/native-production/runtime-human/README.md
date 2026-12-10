Актуальная корректировка ранних поз: `../correction-audit/validation.md`.
Игровые записи текущего прохода находятся в `../correction-audit/`; старые GIF
ниже относятся к прежним контрольным точкам. Лицо и текущие 36/60 px сохранены.

---

# Production human integration

The ordinary CharBaker now selects NativeHuman for human characters with the
currently fitted body/feet/head items and swords (including both relic blades).
It composes appearance, body, skin/material/boot masks, weapon, fingers and headgear.
Both sexes and all currently permitted human appearance option IDs are supported.
Unsupported races/weapons/offhands retain the complete existing renderer; no slots
or character IDs are discarded. Remaining race/weapon art is still open work.

The rear descending-cut grids, front/side slash keys and the other previously
authored native states are not redrawn by this integration. The armed ready pose
matches the start/end of the strike. Run uses the independently drawn armed arm;
walking grips and finger masks use their authored semantic hand, not a layer guess.
Additional rear keys keep the existing 42-column action indices intact.
Gameplay strike duration remains 240ms; the 400ms source uses normalized weights.
Six rarity palettes are material variations, not six newly drawn anatomies.
The four outfits retain their native torso/sleeve designs; rear outfit colours
follow the whole descending-cut body grid and robe uses the registered native hem.

`pack_runtime_human.py` installs the reproducible layer pack into
assets/custom/native_human; it never reads rejected art or scales/rotates limbs.
`native_human_baker.gd` assembles the selected variants at runtime. Profession
work uses the bare native body and the authored grip instead of the legacy grip.
Dash trails preserve the frozen attack row for extended rear columns.

`capture_runtime_human.gd -- --autotest --day` captures the ordinary game scene
using actual CharBaker results; there is no sheet override or neutral backdrop.
Top two rows: normal 240ms strike, bottom two: 720ms slow review; columns: front,
rear, side. Both appearances have different skins, hair, clothes and headgear.
The deterministic 60Hz capture includes guard -> windup -> hit -> recovery -> guard.
All 12 rear keys occurred at both speeds. Key strips and game-scale captures were
inspected; these checks do not imply user approval or a claim of watching a video.

Validation: test_native_human covers production PlayerView, all human option IDs,
gear slot changes, rarity image changes, cache identity, relic identity, headgear
not painting a frozen body, direction locking/return and dash trail row.
Test_native_pose, test_extended_motion and test_art (4462 checks) also pass.
The art regression now reads actual cell sizes instead of assuming every atlas
is 48px; its legacy timing assertions explicitly use an unchanged legacy race.

Two distinct fresh heroes also joined through the normal host/guest path on an
isolated port, with saves in user://autotest. The first smoke attempt accidentally
reused the saved name and did not establish a two-player session; only the repeated
run with NativeHost / NativeGuest is counted. No SCRIPT ERROR/ERROR in that run.
Selected log evidence:
[host] игрок вошёл: NativeHost (peer 1), предметов: 1
[host] игрок вошёл: NativeGuest (peer 1042870415), предметов: 1
[client] в мире: игроков 2, врагов 87
[autotest] хост уронил Клинок Бездны под ноги гостю
[autotest] NativeGuest кладёт в обмен: Клинок Бездны #110

Reference mechanics and access details remain in rear-slash-study/references.json.
This integration is not completion of the remaining races, ranged/other weapon
families, tools, enemies and item redraws in progress.json. No push.

## Next integrated melee families

Native axe and dagger views (including Shadow Fang) are now also selected by the
production human baker. The existing independently drawn chop/stab poses are kept.
`pack_runtime_melee.py` fits 576 weapon cells to authored grips without rotating
or scaling raster parts, and verifies complete weapon coverage at every binding.
Idle uses each family's actual recovery pose, so the last attack key and guard are
pixel-identical. Human faces/outfits no longer fall back on equipping these weapons.
Normal timings remain axe 340ms / dagger 160ms; slow review triples only the review
clock. `capture_runtime_human.gd -- --autotest --day --melee` exercises all three
views in the ordinary scene. Six rear keys occurred per weapon/appearance/speed.
`melee-playback.gif` and `melee-keys.png` are the resulting playback/key inspection.

One melee capture reported 4 ObjectDB objects / 2 resources retained at shutdown,
with no SCRIPT ERROR. A verbose repeat completed cleanly; the intermittent teardown
cause is not established and is not claimed fixed. Unit regressions pass. The
normal two-fresh-hero host/guest scenario was repeated after the melee changes.
Remaining families/races retain the old full renderer until their native layers
are ready. This is still not completion of the full art task.

# Performance work — handover for code review

Living notes for `plans/performance.md`. P1 and P2 landed. This pass did archipelago Step 1, then P3.

## Status

| Step | State |
|---|---|
| Handover | kept here |
| Backup, fixture, Godot | done |
| Golden 60-tick numbers (pre-P1 code) | recorded |
| Model hashes (pre-P2 code) | recorded |
| P1 economy and carriers | landed; judged |
| P2 model builder | landed; hashes and suites checked |
| Climbing removed; carrier walks on `AStarGrid2D` | landed; suites re-run |
| DESIGN.md | P1/P2 and no-climb A* written |
| Checker | A* re-check done; notes below |
| Archipelago Step 1 | landed; suites re-run; checker judged |
| P3 chunk rebuilds | landed; suites re-run; checker judged |
| DESIGN.md | Step 1 and P3 written |
| P4 graphics | landed; look checked at zoom 20, 40, 60 |
| P4 zoomed-out picture question | still open; Sharp stays the default |
| P5 save and panel hitches | landed; suites and pictures checked |
| P6 | not started |
| Put into the main work tree | done; harbour, villas and grown models kept |

## Brief

- Goal of the plan: 60 fps and no frame over ~33 ms at 1920×1080. This session does P1 and P2.
- P1: look up buildings instead of scanning them; cache field claims; cover services per tile; carrier paths with a cache that drops only when a tile on or near the path changes.
- P2: make each primitive shape once in `scripts/models/base.gd` and scale it; vertices, normals, colours and UVs stay identical.
- Balance stays the same. Golden numbers from pre-P1 code, then the same 60 ticks after the change.
- Do not touch `data/gamerules.cfg`, `main.gd`, HUD files, model scripts, or `models.gd`'s dispatcher.
- Do not use the live autosave (`game_name_placeholder\autosave.json`, 3 buildings). The measured town is the 838-building copy.
- No commit unless asked.

## Files

**P1 owns:** `scripts/economy.gd`, `scripts/world.gd`, `scripts/logistics.gd`, `scripts/save_game.gd` (`gen` bump and walk-grid drop at the end of `restore`), `tests/test_logistics.gd`, `tests/test_balance.gd`, `tests/test_modules.gd` (`gen` bump after painting forest; farm-move claim check).

**P2 owns:** `scripts/models/base.gd` (Builder primitives only), `tests/test_models.gd`.

**Backup:** `_backup/p1p2/` of the P1/P2 files before either step edited.

**Town fixtures:**
- 838 buildings: `tests/fixtures/town_838.json` (copy in `_backup/fixtures/`)
- 1,956 buildings: `tests/fixtures/town_stress.json` (grown from the 838 town with seed 11; copy in `_backup/fixtures/`)

**Godot:** `C:\Users\lucas\Desktop\game_name_placeholder\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path <worktree> --quit-after 900 --script res://tests/test_X.gd`

The worktree has no `tools/godot`. Import of `.godot` was run once.

## Golden numbers (pre-P1 code, headless, economy.tick only, 60 ticks)

Recorded 2026-12-22 before any P1 edit. Full state strings in `_backup/golden/`.

| Town | Buildings | Tick mean / median / max / first (ms) | Gold after 60 ticks | Residents | State hash |
|---|---|---|---|---|---|
| 838 | 838 | 42.98 / 41.77 / 53.44 / 40.40 | 626940.154756 | 1135.000000 | 1503068824 |
| stress | 1956 | 1057.82 / 1034.71 / 1250.68 / 1022.04 | 617319.559756 | 3096.000000 | 2265355907 |

838 state: `gold 626940.154756 residents 1135.000000 | 0={bread:14.754000,charcoal:99.000000,chitons:17.798000,clay:97.000000,copper:0.000000,copper_ore:99.000000,fish:88.040000,flax:0.000000,flour:0.000000,grain:0.000000,hides:100.000000,limestone:100.000000,linen:11.000000,oil:0.000000,olives:64.305000,poros:100.000000,pottery:65.641000,sails:53.000000,statues:0.000000,tools:60.000000,wine:0.000000,wood:92.000000} 1={} 2={fish:20.000000,poros:60.000000,wood:30.000000} 3={} 5={} 6={} 7={} | 3779356356`

Stress state: `gold 617319.559756 residents 3096.000000 | 0={bread:11.214000,charcoal:99.000000,chitons:14.258000,clay:83.000000,copper:0.000000,copper_ore:99.000000,fish:83.160000,flax:0.000000,flour:0.000000,grain:0.000000,hides:100.000000,limestone:93.000000,linen:11.000000,oil:0.000000,olives:59.505000,poros:100.000000,pottery:63.361000,sails:53.000000,statues:0.000000,tools:60.000000,wine:0.000000,wood:80.000000} 1={bread:0.000000,chitons:0.000000,fish:0.000000,oil:0.000000,olives:0.000000,pottery:0.000000,statues:0.000000,wine:0.000000} 2={bread:0.000000,chitons:0.000000,fish:16.180000,oil:0.000000,olives:0.000000,poros:60.000000,pottery:0.000000,statues:0.000000,wine:0.000000,wood:30.000000} 3={} 5={bread:0.000000,chitons:0.000000,fish:0.000000,oil:0.000000,olives:0.000000,pottery:0.000000,statues:0.000000,wine:0.000000} 6={bread:0.000000,chitons:0.000000,fish:0.000000,oil:0.000000,olives:0.000000,pottery:0.000000,statues:0.000000,wine:0.000000} 7={bread:0.000000,chitons:0.000000,fish:0.000000,oil:0.000000,olives:0.000000,pottery:0.000000,statues:0.000000,wine:0.000000} | 736320198`

The 838 tick times match the plan's 32–55 ms. The stress town is slower than the plan's 530–640 ms at 1,946 buildings (this run: 1,058 ms mean). Compare after P1 against these recorded numbers, not the plan's earlier measurement.

## After P1 (headless, economy.tick only, 60 ticks)

Latest re-run 2026-12-22 after climbing was removed and carrier walks moved to `AStarGrid2D`. Golden hashes still match: `Economy.tick` does not walk carriers.

| Town | Tick mean / worst (ms) | First tick after a build | Gold | Residents | Hashes |
|---|---|---|---|---|---|
| 838 | 3.42 / 7.02 | 8.52 ms | 626940.154756 | 1135.000000 | match |
| stress | 13.76 / 26.11 | not timed | 617319.559756 | 3096.000000 | match |

Earlier the same day, before those two follow-up fixes: 838 mean 2.47 / worst 5.04, first tick 5.94; stress mean 10.21 / worst 19.35. Times move a few ms between runs. Plan budgets: tick ≤ 8 ms (838) and ≤ 20 ms (1,956); first tick after a build ≤ 16 ms.

Plan budgets: tick ≤ 8 ms (838) and ≤ 20 ms (1,956); first tick after a build ≤ 16 ms; `test_balance` asserts 838 worst tick ≤ 30 ms. Stress tick is printed, not asserted.

## Model hashes (pre-P2 code, headless)

(Since 2026-12-28 the test compares with a tolerance and reads `tests/fixtures/model_shapes.txt`; the hashes are gone.)

Full table then: `tests/fixtures/model_hashes.txt` (copy also in `_backup/golden/model_hashes.txt`). Hash covers positions, normals, colours and UVs of every surface. Rows with `surfaces 0` are fields, roads and trees: they have no building mesh.

House tier 2 variant 0 and 3 share hash `3225556572`. House tier 3 variant 0 and 3 share hash `190169650`. That is the pre-P2 code, not a recording error.

After P2, `test_models` checked 70 hashes, all match.

## What changed

### P1 — economy and carriers

`scripts/world.gd`:
- `gen` bumps in `add`, `move`, `remove_at`. `fill` and `generate` drop the walk grids.
- `ensure_index` rebuilds type/island lists, depots, shops, warehouse counts, field owners, one-pass claims, and service coverage when `gen` moved.
- `claim` returns the cached tiles for a standing producer. A preview while placing uses the reserved extras of producers already standing.
- One-pass claims match the old walk: a producer keeps its owned fields in radius, then nearest extras. Later producers see `tiles - owned`, counting fields even after the farm has moved away. Test in `tests/test_modules.gd`.
- `depot_near` reads the island's depots.
- `walk_path` uses one `AStarGrid2D` per island. Height adds nothing: `weight_scale` is `walk_time / ROAD_TIME`. Water and other islands are solid. Diagonals use `DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE`, matching `_route`: a corner may be cut when one side is open. `HEURISTIC_OCTILE`.
- A changed tile updates that one grid point. `fill`, `generate` and same-map restore drop the grids.
- Roads still use `_route` and still cannot cross a cliff. Soldiers still cannot cross cliffs.

`scripts/economy.gd`:
- `capacity` uses `warehouse_count`. `in_reach` uses coverage for services and `of_type` otherwise.
- `tick` calls `ensure_index`. House growth and tax share one `_house_tick`. Service needs are remembered per house until `gen` moves.

`scripts/logistics.gd`:
- Path cache per (depot, workshop). Dropped when a path tile changes, a road or path is laid in the ends' box plus 4, or either end is gone.
- At most one new path per frame. A pair with no path yet waits, nearest first. A carrier already walking keeps the old path.
- `_dispatch` looks at indexed depots and shops.

`scripts/save_game.gd`:
- `world.gen += 1` at the end of `restore`, because field owners are set after the last `add`.
- `world._drop_walk_grids()` after that. Loading a save of the same map skips `generate`, so the walk grids would otherwise keep the last game's terrain. Test: `tests/test_logistics.gd` `_restore_walk`.

`tests/test_balance.gd`: 60-tick golden check on both fixtures.
`tests/test_modules.gd`: paints forest by hand, then `w.gen += 1` so claims rebuild. Also checks that a younger farm keeps unowned fields after the older farm moves away.
`tests/test_logistics.gd`: `_walk_times` compares 200 sampled walks with a no-climb `_route`. `_restore_walk` compares a same-map restore with a fresh load.

Backup of the A* switch: `_backup/astar/` (`world.gd`, `test_logistics.gd`, `DESIGN.md`).

### P2 — model builder

`scripts/models/base.gd`:
- One unit `BoxMesh`. `box` and `slab` scale those vertices, then apply the usual transform. Scale is kept off the basis because Godot's box normals are not perfectly axis-aligned; a scaled basis moved normals and UVs and would have broken the hashes.
- Cylinders and prisms cache arrays by the sized shape. Their vertices are not always a bit-exact scale of a unit mesh.
- Balls cache a unit sphere by segments and rings, then scale vertices by radius. Squash stays in the transform, as before.
- `add()` caches arrays for a `PrimitiveMesh` the model scripts still build themselves, keyed by class and shape.
- No FAST flag.

`tests/test_models.gd` checks the 70 recorded hashes, then the old grown-model limits.

## Checks

Re-run in this session after climbing was removed and walks moved to `AStarGrid2D`:

- `test_logistics` 0. Walk: 200 pairs, 0 trip mismatches. Path mean 0.16 ms, worst 0.59 ms. Dispatch with nothing changed 0.20 ms. Restore-walk check passed.
- First A* try used `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES` as the plan named it. That forbids cutting a corner even when one side is open, so 6 of 200 walks were longer and dearer than `_route`. Switched to `AT_LEAST_ONE_WALKABLE`.
- `test_balance`: golden hashes match. 3 failures, same as pre-P1 backup: tier-2 people 364, tier-3 people 841, half wine net +238.6 vs full +122.4.
- `test_modules` 0. `test_production` 0. `test_roads` 0. `test_loading` 0. `test_m1` `m2` `m3` `m6` `m7` `m8` 0. `test_town` `rules` `sandbox` `army` `ships` `shipyard` 0.
- `test_m8` printed a leak of 2 ObjectDB instances and still exited 0. Not traced.
- P2 hashes were not re-run after the A* switch. Model scripts were not touched.
- Rendering time, save-load time, and the 20 ms / 2.5 s P2 budgets were not measured.
- Suites not run this pass: `test_bar`, `test_ui`, `test_menu`, `test_camera`, `test_trees`, `test_land`, `test_models`, `test_houses`, `test_grown`, `test_icons`.
- Checker re-ran logistics, balance, modules, roads, loading, production. Same pass/fail. Checker walk: 200 pairs, 0 mismatches, path mean 0.15 ms, worst 0.48 ms, dispatch 0.18 ms. Checker golden: 838 mean 4.78 / worst 11.39; stress mean 13.97 / worst 26.47. Gold and residents match. No hash FAIL lines. Checker confirmed `road_path` still blocks cliffs, and `test_modules` still has no road up a sheer cliff.
- Checker noted two test gaps, not product bugs: `_walk_times` skips a pair when either path is empty, and it does not assert the 3 ms / 2 ms limits. This run still compared 200 pairs.

## Done vs plan

| P1 done-when | Result |
|---|---|
| Same 60-tick numbers, both towns | yes |
| Tick ≤ 8 ms (838) and ≤ 20 ms (1,956) | yes: 3.42 / 13.76 mean on the latest run |
| First tick after a build ≤ 16 ms (838) | yes: 8.52 ms |
| Dispatch ≤ 2 ms when nothing changed | yes: 0.20 ms |
| New carrier path ≤ 3 ms | yes: mean 0.16 ms, worst 0.59 ms |
| Walks cost only tile walking time | yes: 200 pairs, 0 mismatches |
| Road beside one of two routes drops only that path | yes |
| All listed suites pass | yes, except the 3 old `test_balance` failures |

| P2 done-when | Result |
|---|---|
| Hashes unchanged | yes |
| One model ≤ 25 ms with rendering | not measured |
| Town loads ≤ 2.5 s with rendering | not measured |

## Risks and open points

- Direct terrain edits that skip `add` / `move` / `remove_at` / `restore` leave claims and walk grids stale until `gen` moves. Debug gallery in `main.gd` clears forest that way; P1 does not own `main.gd`. After gallery `place`, `gen` moves and claims rebuild; walk cells of cleared tiles that were not built on stay stale.
- Carrier routes can change from the old climb search: a cheaper hill or cliff is now allowed. Trip time still uses `walk_time` only, as before.
- `test_modules` now bumps `gen` after painting forest. Other tests that paint terrain by hand need the same.
- Uncached tree claims made `test_modules` pass without a `gen` bump, and stress ticks jumped to ~163 ms. Reverted. Claims stay cached on `gen`.
- `_store_walk_cell` writes solid and `weight_scale` on the island grid.
- Path cache and `_pid` live on the running `Logistics` / `World`. Restore rebuilds buildings; old path keys drop when `changed` fires on the new `add`s.
- Other sessions are editing camera, settings, grown models. P2 stayed in Builder primitives.
- P4 question (Sharp / Finer / Auto) is still open.
- Stress tick of ~1 s was the baseline; after P1 it is ~10 ms mean.

## Review notes

### P2

- Hashes match. The look of the models is unchanged at the mesh level.
- Headless first-build is only a little faster. Agora is still ~190 ms on this re-run. The plan's gain is with rendering, where each new primitive used to upload a buffer. That was not measured this session.
- Model scripts in `kit.gd`, `houses.gd`, `rustic.gd` and `war.gd` still allocate their own `CylinderMesh` / `PrismMesh` / `SphereMesh` and pass them to `add()`. The cache in `add()` reuses arrays when the same shape repeats. First unique size still builds a mesh. Changing those scripts was out of P2's file list.
- `_scaled_arrays` copies and scales box and ball vertices on every call. Cached arrays are not mutated (`duplicate()` then replace the vertex array).
- Cylinder cache grows with every distinct radius/height/segment count seen in a session. Fine for this game's model set.
- Test hashes live in `tests/fixtures/`, not under gitignored `_backup/`.

### P1

- Golden numbers match, so the caches did not change the 60-tick economy.
- Climbing was removed on 2026-12-22 (user: "remove the climbing", "switch to the astar pathfinding"). Per-tile weights are now exact, so walks use `AStarGrid2D`.
- `_route` with a Callable is still in `world.gd` for `road_path` and for the walk-time check in `test_logistics`.
- Godot's `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES` is stricter than `_route`. The walk grids use `AT_LEAST_ONE_WALKABLE`.
- Claim preview while placing uses reserved extras of standing producers, matching the old walk. A placement overlay was not screenshotted.
- Checker found that the first one-pass claim counted only owned fields still in radius. After a farm moved away, a younger neighbour could lose unowned tiles the old code left it. The one-pass now reserves `tiles - owned` as the old walk did. `test_modules` covers that move.
- The three old `test_balance` failures are older than P1. Confirmed on `_backup/p1p2`.
- Restore now drops walk grids. Without that, loading an earlier save of the same map kept grass/path costs on tiles that were forest again.
- Path cache drops a road in the box round the path's two ends plus 4 tiles, as the plan asked. A shortcut that leaves that box does not drop the cache. The two-route test uses a straight pair.

## Archipelago Step 1

Backup: `_backup/step1/`.

- `scripts/sea.gd`: `AStarGrid2D`, `DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES`, `HEURISTIC_EUCLIDEAN`, `cell_size` = tile size. Flood fill from the four corners marks a tile when it is queued. Inland lakes stay out. `has()` and `tiles` replace `ids`.
- `scripts/sea.gd` straighten: same corners as the old far-end scan. A coarse sample every 4.8 units (a multiple of the 0.3 clear step) rejects a blocked run before `clear()`. 200 sampled routes matched that scan exactly.
- A first gallop in `Tile.straighten` was faster and matched the Thera–Yushan length, but 4 of 200 routes were more than 0.5% off, one by 2.17%. `Tile.straighten` is the old scan again, so soldier marches stay the same. Sea routes use the coarse reject in `sea.gd`.
- `scripts/deep.gd`, `scripts/army.gd`, and the four debug views in `main.gd` use `sea.has` / `sea.tiles`.
- `scripts/save_game.gd`: VERSION 6, terrain as ZSTD + base64. Version 5 character-string terrain still loads. Restore still bumps `gen` and drops the walk grids.
- `scripts/land.gd`: `top` from a max loop.

Measured headless, seed 42, 502×135, docks (83, 102) to (438, 83):

| | Result | Budget |
|---|---|---|
| Sea tiles | 42,676 | |
| Graph (`Sea.new` alone) | mean 47.1 ms, worst 48.4 ms on five builds | ≤ 100 ms |
| Route | mean 11.9 ms, worst 12.1 ms on eight runs | ≤ 20 ms |
| Route length | 604.37, same as the old straighten of the grid path | ±0.5% |
| Old code, same docks | graph 301 ms, route 107 ms, length 578.84 from tile centres of the old path | |

`World.generate` on this map took 985 ms. A clock started before generate and stopped after `Sea.new` reads about 1,044 ms. That is not the graph budget.

One earlier warm run had route mean 21.6 ms. The plan's budget is for a cool laptop.

Suites re-run with 0 failures: ships, m3, m7, m8, town, loading, army, land. `test_m7` checks that the fast straighten picks the same corners as the old scan. `test_land` and `test_m3` check packed terrain and a version 5 string.

Checker re-ran the twelve listed suites, all exit 0. Checker route: mean 11.19 ms, worst 11.94 ms, same corners as `Tile.straighten` on the Thera–Yushan pair. Checker graph time of 961.89 ms started the clock before `w.generate`; remeasured `Sea.new` alone is 47 ms.

## P3

Backup: `_backup/p3/`, including `shots/`.

- `scripts/main.gd`: `_on_changed` remembers the changed tiles per dirty chunk. `_process` rebuilds one chunk a frame, nearest the camera first. Ground `land.resettle` is unchanged. The second's parts run on later frames, and a hitch flushes them before the next economy tick. `_update_workers` also updates the signs. Debug `--views` waits until dirty chunks are rebuilt.
- `scripts/crops.gd`: sown batches kept per tile. A change resows tiles within 2. A grove is sown whole. Placing or pulling down a farm, or clearing a tile, resows the groves in that chunk.
- `scripts/terrain_chunk.gd`: `rebuild(changed)`. `TREE_MID` stays 130.
- Tests: `test_trees` compares a cached resow with a full sow, including the grove gate. `test_land` waits for one-chunk-per-frame rebuilds and checks nearest first.

`test_trees` print, this remeasure: rebuild after a small change 4.33 ms, 5.11 ms, 4.16 ms. Cached sow 1.56–1.80 ms. Checker: 5.22 ms. Earlier cooler run 5.2 ms; warmer runs 5.7, 7.2 and 13.1 ms. The plan's rebuild budget is ≤ 5 ms. Cooler runs sit on that line; a warm laptop goes over. The leftover cost is the chunk still walking its wild batches. Build-frame time with rendering, and the once-a-second frame, were not measured; that is P6.

Pictures in `_backup/p3/shots/`: olive groves show walls, a gap in the wall, and trees; wheat reads as a gold field; `fresh_sample_0.png` shows a grove with its wall, young trees beside huts, a lumber camp, a road, and water. `fresh_vines_0.png` shows vine rows on stakes beside trees and a road. The `--olives --fields` and `--grain --fields` shots did not keep the same camera framing as `before_*.png`, so they were judged by eye, not by a pixel match. `fresh_olives.png` matches `after_olives.png`; the same for grain and the sample.

Suites re-run with 0 failures: trees, land, roads, ui, camera, m3, m7, town. Checker re-ran those and the Step 1 suites; all exit 0. Checker confirmed one dirty chunk per frame, nearest first, `TREE_MID` 130, and the once-a-second order.

## Into the main tree

The finished work was copied into `C:\Users\lucas\Desktop\game_name_placeholder`. Backup of the files that already differed: `_backup/into_main/`.

Kept from the main tree: harbour half in the water (`snap_quay`, `berths`, `gate`, `refit_harbour`, `to_dock`), villas, grown models, paving colours, and no tufts under houses. `plans/performance.md` on main was left as the other session wrote it, including the diagonal-speed note. The √2 trip-time change itself was not part of this work and was not added.

Copied as-is (main had not edited them): `economy.gd`, `logistics.gd`, `deep.gd`, `models/base.gd`, the listed tests, and the town fixtures.

Merged by hand: `world.gd`, `sea.gd`, `save_game.gd`, `army.gd`, `land.gd`, `crops.gd`, `terrain_chunk.gd`, `main.gd`, `DESIGN.md`, interpret skill, `test_army.gd`, `test_m7.gd`, `test_models.gd`.

Suites on main with 0 failures: logistics, modules, ships, m3, m7, m8, town, loading, army, land, trees, roads, ui, camera, grown, houses, villas, villa_game, models, m1, shipyard, menu. `test_m8` still leaks 2 ObjectDB instances and exits 0.

`test_balance` on main: the three old failures only (364 people, 841 people, half wine). 838-town gold 626940.154756, residents 1135, tick mean 2.50 ms, worst 5.42 ms, first tick after a build 7.21 ms. Stress tick mean 16.43 ms, worst 30.04 ms. Golden hashes matched.

`test_models` first failed 27 hash and surface checks: the fixture was from the other tree's older meshes. Hashes were recorded again from the models now on main. After that, 70 hashes and the grown-model checks passed.

Pictures in `_backup/into_main/shots/`: olive grove with walls and trees; wheat as a gold field; harbour with the house on land and the pier in the water; town at zoom 40 with no missing chunks.

## P4

Backup: `_backup/p4/`, including `shots/`.

- `project.godot`: `driver/depth_prepass/enable=false`. **Undone the same day: the outline pass needs the pre-pass, the grass filled with fragments. Do not switch it off again; `tests/test_camera.gd` checks it.**
- `scripts/terrain_chunk.gd`: `TREE_MID` 120. The plan asked for 90. At 1920×1080 the lens is 97 units from the focus at zoom 20 and 113 at zoom 40, so 90 switched the near trees to the middle mesh in both views. Crops at those zooms went back to the before look at 120. Zoom 60 is already past 120, as it was past the old 130.
- `scripts/camera_rig.gd`: `CameraRig.away` is `lens_distance()`, written in `_apply()`.
- `scripts/worker.gd`: `_process` returns when `CameraRig.away > 200`, the mesh hide distance. Zoom 145 is 200 units; zoom 160 is 213.
- `scripts/settings.gd`: Shadows text is "Crisp shadows take more graphics memory." `far_detail` stays Sharp.

Suites: camera, menu, ui, trees, land, 0 failures. `test_menu` failed once while the user's Godot window shared `user://settings.cfg`, then passed alone.

Pictures: `_backup/p4/shots/before_z20.png`, `before_z40.png`, `before_z60.png`, and the matching after shots. Depth pre-pass off left outlines and shadows. `after_z20` and `after_z40` with `TREE_MID` 90 are kept as `after_z20.png` and `after_z40.png`; the landed look is `after120_z20.png`, `after120_z40.png`, `after120_z60.png`.

## P5

Backup: `_backup/p5/`.

- `scripts/save_game.gd`: field owners from an index built once. `write` stays synchronous. `write_soon` packs on the main thread and writes JSON on a worker. `read`, `head`, and `all` wait for that write. Packed stock, supply, and cargo are copies. `restore` still calls `world.stand_outposts()`.
- `scripts/main.gd`: autosave takes `_head` on one frame and packs on the next. `save_game`, `load_game`, `leave`, and `_take_up` settle a write in flight. `photo` resizes with bilinear. Outpost work in this file was left alone.
- `scripts/storage_panel.gd`: cells are built while the panel is closed. The click fills numbers. Warehouse docks are kept until `World.gen` moves. Nets match `ProductionScreen.ledger`. The closed panel does not recompute those nets every frame.
- `scripts/production_screen.gd`: opening the screen keeps the rows. The footer is built once.
- `scripts/game_menu.gd`: save heads and pictures cached by path and modified time. The first two saves are read when the page opens; one more follows each frame.

Suites with 0 failures: menu, ui, production, loading, m3, m6, bar. `test_m3` still loads a version 5 save.

Rendered check on `tests/fixtures/town_838.json` at 1920×1080: warehouse click after the cells were ready, 12.1–13.3 ms. Closed storage `_process` about 0.05 ms. Pictures in `_backup/p5/checker/`: production, storage, save, load, settings, harbour.

## Still open

- P6 and archipelago Step 2 were not started.
- P5 landed. On the 838-building town with rendering, selecting a warehouse after the storage cells were ready took 12–13 ms. Autosave picture and pack frames were under 25 ms in the earlier headless and rendered checks. Opening production, storage, and the menu pages stayed under 50 ms.
- The zoomed-out picture choice (Finer / Auto / keep Sharp) is still open. Sharp stays the default.
- P4 GPU budgets on the 838-building town were not measured. The sample-town shots are not that town.
- Rendering budgets, save-load wall time, and the once-a-second frame with rendering were not measured.
- Chunk rebuild after a small change sits on the 5 ms line (4.2–5.2 ms cool, higher when warm).
- `test_m8` still prints a leak of 2 ObjectDB instances and exits 0.
- P4 is not committed.

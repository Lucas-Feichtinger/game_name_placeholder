# Plan: a smooth game (60 fps, no hitches)

Goal: a steady 60 fps, and no frame over ~33 ms in normal play. This is on this laptop at 1920×1080, on today's fixed map, and with the archipelago's Medium map in mind (plans/archipelago.md).

Numbers marked **[M]** were measured with rendering on this machine. **[E]** marks estimates, each with what it rests on. All the times are in ms.

---

## 0. In short

**The main causes:**

1. **Once a second the economy freezes the game, and it gets worse with every building.** The economy tick takes **32–55 ms** in the user's own town (838 buildings). It takes **214–226 ms** at 1,379 buildings and **530–640 ms** at 1,946 [M]. Each house searches every building on the map, and each workshop does the same for its fields and its harbour.
   - Cached lookups in a scratch copy cut it to **6.6 ms** and **28.8 ms**, and the results stayed identical [M].
2. **Every build, demolition or painted road costs 25–90 ms frames** [M]. A building redraws the plants and crops of 1 to 4 whole terrain chunks, at 13–17 ms each [M].
3. **The first building of each kind or look takes 100–235 ms to make** [M], and so does a house moving up to a new tier. Loading a save makes all of them, which takes **5.4–6.8 s** of the 5.7–7.7 s load [M].
   - The cause is in the model builder: every box or cylinder makes a new Godot primitive mesh. Each mesh sends its own buffer to the graphics card.
   - Caching the box shapes cut 63 models from 6.3 s to 1.2 s, and the vertices came out identical [M].
4. **Zoomed out, the graphics card can't hold 60 fps.**
   - At zoom 63 and further, the default "Sharp" picture renders all 1920×1080 pixels. The 3D picture then takes **18.6–23 ms** on the graphics card at zoom 160, and 12.8–18 ms at zoom 320 [M].
   - "Finer" (2×2 pixels) takes 11.5 ms and 8.2 ms [M].
   - Turning off Godot's depth pre-pass saved **2.7–2.9 ms** in alternating runs (−12 to −20%). It looked the same on a close crop [M].
5. **Smaller hitches:**
   - carriers looking for a path: 11–20 ms in play, up to 114 ms for one long path [M]
   - the autosave: 103–121 ms, plus 17 ms for its picture [M]
   - selecting a harbour: 78 ms [M]
   - opening the production screen: 60 + 41 ms [M]
   - opening the save page: 35 + 138 ms [M]
   - long sea routes: 150 ms, already planned in archipelago Step 1 [M]

**Measured, and changing them gains nothing, so they get no work:**
- shadow map size: 2048, 4096 and 8192 cost the same [M] (no longer true, see `performance-late-game.md`: 4096 saves 2 to 7 ms)
- a tighter shadow range [M]
- cheaper outline maths [M]
- the plants setting [M]
- the ground redraw's texture upload, so archipelago Step 5b stays cut [M]

**Steps in order:**
- **P1** economy and carriers
- **P2** model builder (P1 and P2 can run side by side)
- **P3** chunk rebuilds and the once-a-second block
- **P4** graphics: pre-pass, tree distances, idle figures
- **P5** save and panel hitches
- **P6** check with rendering

Archipelago Step 1 (sea routes and save packing) fits between P2 and P3.

**One question for the user:** the zoomed-out picture. Should it be Sharp (as now, about 40–50 fps zoomed out on this laptop), Finer by default (60 fps), or Auto? See 6.

---

## 1. How it was measured

- **Machine:**
  - Ryzen AI 7 350 with Radeon 860M (integrated, shares memory)
  - Windows 11, Godot 4.8 Vulkan Forward+, screen 1920×1200 at 60 Hz
  - game window 1920×1080, V-Sync off, no frame limit
- **Where:** a copy of the project in my scratchpad, with its own user folder, so the user's saves and settings were never touched.
  - **Town:** a copy of the user's current autosave: 838 buildings, 150 houses, 225 working figures, 85 minutes played.
  - **Stress towns:** the same town, with 339 or 644 more buildings placed by script on every Greek island (1,379 and 1,946 buildings).
  - **Medium:** the archipelago stand-in (4 large, 6 medium, 10 small islands), empty.
- **Per frame:**
  - frame time: start to start
  - script time: first node to last node
  - graphics card and render CPU time of the 3D picture: `viewport_set_measure_render_time` on the camera's SubViewport
  - draw calls (seen and shadow), triangles, memory
- **Per part:** timing laps in a copy of `main._process`, `_take_up` and `TerrainChunk.rebuild`, plus direct calls of each piece.
- **Two traps:**
  - Keys typed into other windows moved the test camera, until the window was set to not take focus.
  - The graphics card is **10–30% slower once the laptop is warm**: the same view measured 10.9 ms in one run and 14.7 ms in another.
  - So graphics settings were only compared within one run, or in alternating runs (A B A B).
- **Defaults used:**
  - Picture when zoomed out: Sharp
  - Shadows: Crisp (8192)
  - Outlines on, all plants
  - Pixels up close: Normal. This is the same as the new "Grow" setting from zoom 32 out.

---

## 2. Measurements

### 2.1 Frames by zoom, game running (5 s each) [M]

| Zoom | Picture (px, size) | **User's town**: frame mean / p99 / worst, frames > 33 ms | 3D on the graphics card | Draws seen / shadow, triangles | Empty fixed map: 3D on the graphics card | **Medium, empty**: 3D on the graphics card | Stress town (1,379): 3D on the graphics card |
|---|---|---|---|---|---|---|---|
| 8 | 3, 642×362 | 5.9 / 18 / 51, 5 | 3.3 | 33 / 452, 1.8 M | 2.4 | 3.8 | 4.1 (Grow: 162×92) |
| 60 | 2, 962×542 | 13.3 / 53 / 64, 5 | 11.4 | 423 / 857, 5.1 M | 7.3 | 9.4 | 19.0 |
| 160 | 1, 1922×1082 | 21.4 / 74 / 76, 11 | 18.6 | 567 / 748, 5.3 M | 16.8 | 20.4 | 26.7 |
| 320 | 1, 1922×1082 | 15.2 / 65 / 69, 8 | 12.8 | 956 / 976, 3.7 M | 10.5 | 14.3 | 20.1 |
| 620 | 1, 1922×1082 | 10.6 / 62 / 65, 5 | 8.2 | 798 / 795, 2.4 M | 5.5 | 7.9 (1,294 / 1,291 draws) | 16.2 |

- **Script time** is 2–4 ms a frame in the user's town and 10–14 ms in the stress town.
- **The once-a-second block** takes 39–59 ms in the user's town and 224–247 ms in the stress town.
- **Render CPU** (culling and draw calls) is 1.4–2.9 ms. On Medium at zoom 620 it is 3.0–3.8 ms.
- **Memory:**

| | Static | Video |
|---|---|---|
| User's town | 258 MB | 287 MB |
| Stress town (1,379) | 281 MB | 313 MB |
| Medium, empty | 500 MB | 274 MB |

- **The shadow map:** 8192² at 16 bits is about 128 MiB of video memory, and 4096² is 32 MiB [E: from the format].

### 2.2 The graphics card, setting by setting (user's town, paused, one run) [M]

3D time on the graphics card:

| Case | zoom 60 | 160 | 320 | 620 |
|---|---|---|---|---|
| Defaults | 10.9 | 18.8 | 13.0 | 8.3 |
| Shadows off | 8.2 | 16.4 | 11.0 | 6.8 |
| Shadows 2048 / 4096 | 10.3 / 10.8 | 18.2 / 18.4 | 12.4 / 13.0 | 7.8 / 8.0 |
| Outlines off | 9.5 | 13.4 | 9.8 | 6.2 |
| Picture zoomed out: Finer (px 2) | — | 11.5 | 8.2 | 5.6 |
| Picture zoomed out: Pixelated (px 3) | 9.9 | 10.0 | 7.3 | 5.0 |
| Pixels up close: Small (540) | **19.3** (px 1 from zoom 42) | 18.8 | 13.1 | 8.4 |
| Plants: few | 11.6 | 18.6 | 12.8 | 8.2 |
| Preset "Fast" / "Balanced" | 9.2 / 11.1 | 9.8 / 11.4 | 6.6 / 7.5 | 4.7 / 5.0 |

**What the extra runs showed:**

- **What the time is spent on** (zoom 60 / 160, things hidden one group at a time):

| Hidden | Time saved |
|---|---|
| Buildings and figures | 4.1 / 6.0 ms |
| Trees, plants and rocks | 3.9 / 5.3 ms |
| What is left (ground, sea, rivers, outline) | 4.6 / 10 ms |

  - Zoomed in, the triangles cost most. At zoom 60, a 2.25× smaller picture saved only 1 ms.
  - Zoomed out, the pixels cost most. At zoom 160, going from px 1 to px 2 saved 7.3 ms.
- **The outline pass** costs about 2 ms at px 2 and 3–5 ms at px 1. Cheaper maths in the shader (linear depth, fewer normal reads) saved nothing measurable. The cost is the screen copy and the normal buffer.
- **Shadows** cost 2.4–2.7 ms (1.5–2 ms at zoom 320 and 620), whatever the map size. The cost is drawing the casters (2.4–2.7 M triangles in the shadow pass).
  - Fitting the shadow range tightly to the ground (raising the near plane, cutting the far end) changed shadow draws from 856 to 831 and the time not at all.
- **Depth pre-pass off** (`rendering/driver/depth_prepass/enable=false`), alternating runs:

| | Pre-pass off | Pre-pass on | Saved |
|---|---|---|---|
| Zoom 60 | 10.6, 11.7, 12.0, 11.9 | 14.2, 14.7, 14.2, 14.7 | −2.9 ms |
| Zoom 160 | 21.0, 20.5, 20.3, 19.9 | 23.9, 23.7, 20.9, 24.0 | −2.7 ms |

  - A 4× crop of the same houses shows the same outlines, ridge highlights and shadows.
  - A pixel diff across runs only shows the animated water, crowns and crops.
- **Near trees** switch to their 140-triangle version at 90 units instead of 130. That saved 0.7–1.1 ms at zoom 60 and 0.2 ms at zoom 40, and nothing further out. Crops at zoom 40 look the same.
- **Working figures:** freezing the 230 figures' animation saved 1.8–2.5 ms of script time a frame.

### 2.3 Hitches (user's town) [M]

| What | Cost | How often |
|---|---|---|
| Once-a-second block | 39–59 ms: economy 32–55, `update_stats` 1.3–2.8, workers and signs 0.7–1.4, army 0.5–0.7 | every second |
| Carrier dispatch | 11–20 ms spikes in play, 97 ms in one call. `walk_path` takes 0.5–114 ms for 3–70 tiles (GDScript A*) | every 0.5 s |
| Building or removing: the frames after | 25–90 ms. A chunk rebuild takes 13–17 ms for one chunk and 27–78 ms for two; the ground redraw takes 1.8–4.0 ms | each build |
| ... one chunk rebuild, by part | crops (`Crops.sow`) 8.4, young trees 2.5, wild filter 1.7, bridges 0.6, buffers 0.3 | |
| Painting a road of 1–7 tiles | frames of 28–75 ms (chunks 13–64 ms) | each tile while dragging |
| Placing a building whose model isn't made yet | 9–141 ms (a potter: 128 and 141 ms) | first of each kind, look or tier |
| Autosave | 103–121 ms: packing 84, JSON 4.4, writing 1.1, plus the picture 17–18 ms | every 5 min |
| Selecting a house / farm / harbour | 21 / 16 / **78** ms: the storage panel 49, `update_stats` 12.8, the area overlay 6.1, the panel 2.1. The next frame takes 31–41 ms | each click |
| The selection panel's once-a-second refresh | 0.14–0.31 ms | every second |
| Opening the building menu / storage | 0.3 / 12 ms | |
| Opening the production screen | 60 ms + a 41 ms frame | |
| Opening the save / load / settings page | 35 / 34 / 53 ms, then frames of 138 / 56 / 84 ms (the menu picture, then each save's picture) | |
| Longest sea route (Thera → Yushan) | 150 ms | each departure that far |
| A pirate appearing | one 16.6 ms tick | now and then |
| Loading a save, first time | 5.7–7.7 s: **models 5.4–6.8 s**, chunks 0.41–0.46, restore 0.08–0.10, ground 0.08–0.09 | |
| Loading again / new game | 0.58 s / 0.36 s | |
| Opening the game | 4.4–4.9 s | |
| Ground redraw each frame (no chunk) | today 2.7–3.0 ms of CPU, with no upload cost that shows. Medium: 5.7–6.0 ms of CPU, and the frame grows by 2.3–2.9 ms | each build |

- **Not measured:** the hover card. It is laid out again only when what it shows changes. P6 watches it in play.

### 2.4 How it grows [M]

| Buildings (houses, workshops) | Economy tick | `depot_near` for all workshops | Dispatch | All field claims |
|---|---|---|---|---|
| 838 (150, 44) | 32–55 | 3.0 | 97 | 6.3 |
| 1,379 (381, 142) | 214–226 | 40 | 48 | 39 |
| 1,946 (588, 229) | 530–640 | 98 | 95 | 102 |

- **The cost is quadratic:** 2.3× the buildings cost 12× the time. A late game on the Medium map with ~3,000 buildings would freeze for **over a second, every second** [E: the curve above].
- **With cached lookups** (scratch prototype, same 60-tick results) [M]:

| Buildings | Mean | Median | First tick after a change |
|---|---|---|---|
| 838 | 6.6 | 6.1 | 24.8 |
| 1,946 | 28.8 | 25.4 | 147 |

  - What is left at 1,946 buildings: house growth 9.1, house tax 7.2 (both ask "is a temple in reach?" again), production 4.2, sorting buildings 3.2.
- **Figures:** each one costs ~9 µs a frame (230 figures: 1.8–2.5 ms [M]; 565: ~5 ms [E]).
- **Trees and plants on today's map** [M]: 9,885 trees, each in three versions; 20,328 low plants; 4,461 cliff pieces; 2,384 stone chips; 9,634 shrubs and blocks. Their cost depends on what is in view, not on the town.

---

## 3. Causes ranked by measured ms

| # | Cause | Measured | Fix | Effort | Expected gain | Step |
|---|---|---|---|---|---|---|
| 1 | Economy scans every building per house and per workshop | 32–55 ms/s (838), 530–640 (1,946) | Cached lookups, invalidated when buildings change; services covered per tile; fields claimed in one pass | medium | 6–8 ms (838), ≤ 16 (1,946) [prototype: 6.6 / 28.8] | P1 |
| 2 | Chunk rebuilds after a change | 13–17 ms per chunk, 1–4 chunks, frames 25–90 | One chunk per frame, nearest first; crops cached per tile | medium | build frames ≤ 25 ms [E] | P3 |
| 3 | Model builder sends a buffer per box | 100 ms a model with rendering (18 headless); load 5.4–6.8 s; placing 128–141 ms | Make each primitive shape once and scale it | small | 20 ms a model [M]; load ~1.5 s [E] | P2 |
| 4 | Full-resolution picture at zoom ≥ 63 | 18.6–23 ms on the graphics card at 160 | User's choice (6) | tiny | −7 ms at 160, −5 at 320 [M] | P4 |
| 5 | Depth pre-pass draws everything twice | +2.7–2.9 ms on the graphics card | Project setting off | tiny | −2.7 to −2.9 ms [M] | P4 |
| 6 | Carrier paths in GDScript A*, every 0.5 s | 11–20 ms spikes, up to 114 ms | Index depots and hubs; `AStarGrid2D` per island; cache paths per (depot, workshop), dropped only when a tile on or near them changes | medium | ≤ 1 ms when nothing changed [E]; after a change see P1 | P1 |
| 7 | Autosave | 103–121 + 17 ms | Field owners by index (P5); terrain packed (archipelago Step 1); JSON and writing on a thread | small | ≤ 40 ms on the main thread [E] | P5 + arch. 1 |
| 8 | Selecting a harbour | 78 ms | The storage panel keeps its rows | small | ≤ 16 ms [E] | P5 |
| 9 | Long sea routes | 150 ms | **archipelago Step 1** (galloping straighten, `AStarGrid2D`) | — | 12–17 ms [M there] | arch. 1 |
| 10 | Menu pages, production screen | 35–60 ms + frames of 41–138 ms | Pictures of saves cached; menu picture resized cheaper; production screen refreshes its numbers | small–medium | frames ≤ 50 ms [E] | P5 |
| 11 | Figures animate when too far away to see | 1.8–2.5 ms/frame (230), ~5 (565) [E] | Skip the animation when the camera is past their visibility range | tiny | −2 to −5 ms of script time at zoom ≥ 150 [E] | P4 |
| 12 | Near trees in view at zoom 40–60 | ~1 ms | Near band 130 → 90 | tiny | −0.7 to −1.1 ms [M] | P4 |
| — | Shadow map size, tight shadow range, outline maths, plants setting, Land in chunks | no measurable gain | none | — | — | cut |

---

## 4. The fixes

### F1. Economy and carriers: look things up instead of scanning (P1)

- **Where it is slow:**
  - `Economy.in_reach` loops all buildings, for every house and service need, twice a tick (`_grow` and `house_tax`).
  - `World.claim` loops all buildings for a workshop's fields. Then it asks every older workshop for its own area, and is called 2–3 times per workshop per tick.
  - `World.depot_near` and `Economy.capacity` loop all buildings.
  - `Logistics._dispatch` loops all buildings for each depot, working out `world.hub` each time, then runs `walk_path`.
- **The change:**
  - `World` counts its changes (`gen`, bumped in `add`, `move`, `remove_at` and at the end of `SaveGame.restore`, which sets the fields' owners after its last `add`).
  - Buildings are indexed by type and island (hubs included), rebuilt when `gen` moved.
  - `in_reach`, `capacity` and `depot_near` read the index.
  - `claim` results are cached per workshop until `gen` moves, all workshops of a kind in **one ordered pass** with a field-owner index. That removes the 147 ms first tick at 1,946 buildings: today each claim re-walks the older workshops.
  - Service coverage per tile is built once per `gen` ("which temples, agoras, baths reach this tile"). With need_met asked once per house and need, this halves the house-growth and tax time.
  - `_dispatch` keeps a count of carriers per depot and looks only at workshops with goods waiting.
  - **Carrier paths: `AStarGrid2D` plus a path cache** (user, 2026-12-22: "set it once for a workplace with a road connected and only redraw it when needed", "add astargrid2d to the plan").
    - **The grid.** One `AStarGrid2D` per island covers the island's bounding rectangle.
      - It uses `DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE`: today's `_route` refuses a diagonal only when **both** side tiles are blocked. `ONLY_IF_NO_OBSTACLES` would refuse it when either one is, which would change paths along every coast. It also uses `HEURISTIC_OCTILE`; it is admissible, because the cheapest tile (a road) has weight 1.
      - The default step cost (distance × the target's `weight_scale`) matches today's: the tile's walking time, ×1.4142 on a diagonal.
      - Today's `walk_path` gives up after 6,000 searched tiles. The native grid has no such limit, so a few far pairs that find no path today will find one. This matters only for the reference check.
      - Water and other islands' tiles are solid.
      - Each tile's `weight_scale` is `walk_time(tile) / ROAD_TIME`.
      - It is built once per island, on starting or loading a game. A changed tile updates only that one point; the grid is never rebuilt. It uses the same native-grid approach as archipelago Step 1 (sea routes), so the two steps share their helper.
    - **No climbing cost** (user, 2026-12-22: "remove the climbing"). Today `walk_path` adds 0.5 per level of height difference and 4 per level up a cliff. That goes: a step costs only the tile's walking time, so the per-tile `weight_scale` is exact.
      - Walking speed never used height (`_walk` uses `walk_time` only), so this changes only which way carriers go: straighter over hills and up cliffs.
      - Expect test_logistics and test_balance to show small changes in trip times. Record new reference numbers from the no-climb version, not from today's code.
    - **The cache, per (depot, workshop) pair** rather than per workshop, because a workshop can be served by several depots, and the nearest free one is the one that goes. A path is worked out the first time a carrier needs it, and kept.
    - **When a cached path is thrown away** (both kinds of change come through `World.changed(tiles)`):
      - a tile it runs over changes: a road or path laid or removed, or a building placed or pulled down on it.
      - a road or path is laid or removed **inside the path's box**: the rectangle round its two ends, plus 4 tiles. Otherwise a new shortcut road beside the old route would never be used.
      - the depot or the workshop is moved or removed.
      - Anything else built elsewhere on the island leaves cached paths alone.
    - **Never freeze:**
      - A carrier whose path was thrown away keeps walking the old one.
      - At most one new path is worked out per frame, nearest pending first.
      - A carrier with no path yet waits a frame or two.
    - If P6 still sees a dispatch frame over 33 ms, which is unlikely with the native grid, paths move to a worker thread.
- **Balance:** the economy part (indexes and caches) changes nothing. The prototype gave the same gold, residents, progress, status and stock after 60 ticks, in both the user's town and the 1,946-building town [M].
  - Carrier trips change a little: once because the climbing cost goes (the user's decision), and again because `AStarGrid2D` breaks ties between equally cheap paths differently from `_route`. A diagonal step's walk time ignores the √2 (see the note under P1), so two equally cheap paths can take different times. So:
    - the economy part is checked for **identical** numbers against today's code, with carriers off or with their paths fixed;
    - the carrier part is checked for trip times **within 3%** of the no-climb `_route` over 200 sampled pairs, and for gold and stock within 1% after 60 ticks.
- **Risk:** a cache that misses a change.
  - The places that change buildings or terrain are `World.add`, `move`, `remove_at`, `refit_harbour` (new, 2026-12-22: it moves old saves' harbours, called from `SaveGame.restore`), `SaveGame.restore` itself, and the debug code at main.gd ~2260, which writes terrain without `changed`. All of them must bump `gen`, and the walking grid must take the tiles from `changed`. Simplest: bump `gen` and update the grid in one handler on `World.changed`, and make the debug code emit `changed` too.
  - `check_move` takes tiles out of `occupant` and puts them back without `changed`. That is fine as long as nothing reads the cache in between; keep it that way.
  - The test compares against numbers recorded before the change.

### F2. Model builder: each primitive shape once (P2)

- **Where it is slow:** `Builder.box`, `slab`, `cyl`, `ball` and `roof` (scripts/models/base.gd) each make a new `BoxMesh`, `CylinderMesh` and so on. They then call `get_mesh_arrays()`. With a real renderer, that sends each primitive's mesh to the graphics card.
  - A tier-2 house takes 164 ms with rendering against 10 ms headless [M].
- **The change:** keep one unit box and scale it by `size` in the transform; the existing normal maths (`nb`) already handles the scale. Keep the arrays of cylinders, balls and prisms by their shape (segments, rings, top/bottom ratio).
  - The prototype did boxes and slabs only: 63 models from 6.3 s to 1.23 s, with no vertex moved [M]. With the rest done too, a little faster still [E].
- **What it fixes:**
  - a save loads in ~1.5 s instead of 5.7–7.7 s [E: 5.4–6.8 s of models ÷ 5]
  - no 100+ ms frame for a new look or tier
  - houses moving up stop freezing
- **Risk:** none for the look, as long as the shapes stay identical. The test compares positions, normals, colours and UVs of every model before and after.
  - base.gd is shared by the art sessions: one writer at a time.

### F3. Chunk rebuilds: spread them, and stop sowing what didn't change (P3)

- **Now:** `main._on_changed` marks the chunk of every changed tile, plus up to 4 neighbouring chunks (trees next door), and `_process` rebuilds all of them in the same frame.
  - Each rebuild sows the crops of all 1,024 tiles again (8.4 ms of the 13.5).
- **The change:**
  - (a) `_process` rebuilds **one dirty chunk per frame**, the one nearest the camera first. The trees of a far chunk appear a few frames late, which can't be seen.
  - (b) `Crops.sow` results are kept per tile and sown again only for tiles within 2 of a change. A grove is sown whole, because its gate depends on the whole grove. `TerrainChunk.rebuild` is told which tiles changed.
  - Then a rebuild takes ~4–5 ms [E: 13.5 minus most of the 8.4 ms of sowing], and a build frame takes the GPU time plus ~8 ms.
- **Ground redraw:** it stays as it is. It is 2.7–3.0 ms today and 5.7–6.0 ms on Medium, with no upload cost that shows [M]. So **archipelago Step 5b (Land in chunks) stays cut.**

### F4. The graphics card (P4)

- **UNDONE 2026-12-22, do not repeat: it breaks the outline pass (DESIGN.md, Graphics).** **Depth pre-pass off:** one line in project.godot, `rendering/driver/depth_prepass/enable=false`. It saves 2.7–2.9 ms [M] and looks the same on a crop.
  - P6 checks crops at zoom 20, 40 and 60 against pictures taken before, comparing outlines, roof ridges and shadow edges.
- **Tree near band:** `TerrainChunk.TREE_MID` goes from 130 to 90. It saves 0.7–1.1 ms at zoom 60 [M]. Landed as 120 on 2026-12-22: 90 switched the near trees to the middle mesh at zoom 20 and at the starting zoom 40.
- **Figures far away:** the camera says where it is (a static on `CameraRig`). `Worker._process` returns at once when the figures are hidden anyway: their meshes end at 200 units, which is past zoom ~145. It saves 1.8–2.5 ms of script time [M: freezing them]; at 565 figures, ~5 ms [E].
- **Zoomed-out picture:** the user decides (6).
  - If "Finer" becomes the default, only `ROWS["far_detail"]["first"]` changes.
  - If "Auto", the camera picks the coarser step while the last 2 s of 3D frames averaged over 14 ms. It goes back when they drop under 9 ms. It changes at most once every 10 s, so the picture doesn't flicker between pixel sizes.
- **Kept as they are, by measurement:** Crisp shadows (8192): their GPU cost is the same as Simple's. The outline (part of the look). The plants setting.
  - The shadow row's text ("Crisp shadows need more work than simple ones") is wrong by these numbers: they differ only in memory (~128 against ~32 MiB [E]). Suggested text: "Crisp shadows take more graphics memory."

### F5. Save and panels (P5)

- **Autosave:**
  - `SaveGame.pack` finds each field's farm with `buildings.map(...).find(true)`, a lambda over all buildings per field. Use an index built once per save instead [E: most of the ~40 ms that isn't terrain].
  - The terrain string is packed in archipelago Step 1 (do that first: it owns save_game.gd).
  - The JSON and the write (5.5 ms) go to a `WorkerThreadPool` task, because nothing touches the packed dictionary after packing.
  - The picture is taken a frame before the packing.
  - About 20 ms in each of two frames [E].
- **Selecting a harbour:** `StoragePanel.follow` → `_set_open` builds the panel again (49 ms). Keep its rows and fill in the numbers.
- **The production screen:** build it once per island and update its numbers (the selection panel's `_live` pattern).
- **The menu:**
  - the menu picture (960×540, Lanczos) is resized bilinear or shown as is;
  - the save list keeps each save's picture by path and time, and reads the first ones visible first.

### Spreading work over frames

- **Needed:**
  - chunk rebuilds (F3: one per frame)
  - new carrier paths (F1: one per dispatch)
  - the autosave (F5: picture, then pack, then a thread)
- **The once-a-second block:** after F1 it is ~8 ms in the user's town and ~16 ms at 1,946 buildings [E from the prototype].
  - Also run its other parts (`update_stats`, `_update_workers` and signs, army) in the 2nd, 3rd and 4th frame of the second, not all in the first. That takes 2.5–4.9 ms off the spike [M: the parts], for a few lines in main.gd.
- **Not needed:** splitting the economy tick itself. Its biggest part is the home island, so splitting by island doesn't help, and after F1 it fits. P6 decides with the Medium late-game numbers.

### Settings

- No new rows are needed for any fix.
- The only possible change is to the existing "Picture when zoomed out" row: a different `first`, or a new `[-1, "Auto"]` choice, depending on the answer to 6.
- No new keys, so `GameMenu.KEYS` is unchanged.
- The user's own saved "Pixels up close: Small" (540) costs +8.4 ms at zoom 60 [M]. The new `pixel_look` row (another session's work) starts from Grow, so the old choice no longer applies.

---

## 5. Budgets (1920×1080, this laptop, cool)

| What | Now [M] | Budget | After the steps [E] |
|---|---|---|---|
| 3D on the graphics card, user's town, zoom 60 | 10.9–14.7 | ≤ 12 | ~8–11 (pre-pass −2.9, trees −1) |
| ... zoom 160 / 320 / 620, Sharp | 18.6–23 / 12.8–18 / 8.2–9.7 | ≤ 14 | ~16–20 / ~10–15 / ~6–7: **zoom 160 Sharp still over** |
| ... zoom 160 / 320, Finer | 11.5 / 8.2 | ≤ 14 | ~9 / ~6 |
| ... Medium map, empty, zoom 160 / 320 / 620 | 20.4 / 14.3 / 7.9 | ≤ 14 (Finer) | ~11 / ~8 / ~6 with Finer and the pre-pass off |
| Script time per frame, user's town / 1,946 buildings | 2–4 / 10–14 | ≤ 4 / ≤ 6 | ~2 / ~5 (figures skipped far out, spikes gone) |
| Once-a-second block, user's town / 1,946 buildings | 39–59 / 530–640 | ≤ 10 / ≤ 20 | ~6 / ~14 |
| Frames over 33 ms in 10 s of play | 11 | 0 | 0 |
| Frame after a build, demolition or road tile | 25–90 | ≤ 25 | ~18–22 |
| First building of a new look or tier | 128–141 | ≤ 33 | ~25 |
| Carrier dispatch, no change since the last one / first after a change | 11–20 / up to 114 | ≤ 2 / ≤ 33 | ~1 / ≤ 3 (`AStarGrid2D` [E]; a thread if more) |
| Autosave (main thread) | 120–139 | ≤ 40, in two frames | ~20 + ~20 |
| Selecting anything | 7–78 | ≤ 16 | ~10 |
| Opening a screen or menu page (worst frame) | 41–138 | ≤ 50 | ~30 |
| Longest sea route | 150 | ≤ 20 | 12–17 [M, archipelago Step 1] |
| Loading a save (user's town) | 5.7–7.7 s | ≤ 2.5 s | ~1.5 s |
| Opening the game | 4.4–4.9 s | ≤ 6 s | unchanged |
| Memory, static / video (user's town) | 258 / 287 MB | ≤ 500 / ≤ 1,024 MB | unchanged |

The graphics card budget is 14 ms, not 16.7: render CPU is 1.4–3.8 ms and the laptop runs 10–30% slower when warm.

---

## 6. Question for the user

**The picture when zoomed out.**

- **Today:** "Sharp" (the default and the user's choice) renders every screen pixel from zoom 63 out. On this laptop that is about 40–50 fps at zoom 160 in the current town (frames of 20–25 ms), and it gets slower as the town grows. The fixes in P4 bring it to ~16–20 ms on the graphics card, still short of 60 fps.
- **The options:**
  - **(a) Finer by default:** 2×2 pixels far out, ~9 ms after P4, a steady 60 fps. Sharp stays a choice for stronger cards. Recommended.
  - **(b) Auto:** Sharp while the card keeps up, Finer when it doesn't. The pixel size then changes now and then while playing.
  - **(c) Keep Sharp:** about 45–55 fps far out after P4.
- The "Best" preset keeps Sharp in every case.

---

## 7. Work split

- **Order:** P1 and P2 side by side, then archipelago Step 1 (it owns sea.gd, tile.gd, save_game.gd and 4 debug views in main.gd), then P3, P4, P5 and P6, one after the other.
- **One writer per file.** main.gd is touched by archipelago Step 1, P3 and P5, in that order. P4 stays out of it.
- camera_rig.gd and settings.gd are being changed by another session right now (the "Grow" pixel look). P4 waits until that is done.
- **Before each step:** copy its files to `_backup/`.
- **Golden numbers:** P1 records them with today's code before anything changes.

### P1: economy and carriers (builder, high)

- **Owns:**
  - economy.gd
  - world.gd: `gen`, the index, `depot_near`, `claim` with its one-pass cache and the owner index, the per-island `AStarGrid2D` walking grids kept up to date in `changed`, and `walk_path` on them
  - logistics.gd (also the diagonal walking speed)
  - save_game.gd: one line, bumping `gen` at the end of `restore`, because it sets the fields' owners after the last `World.add`. Do it before archipelago Step 1 takes the file, or hand the line to that step.
  - tests: test_logistics, and test_balance gets a new check: load a fixed town and tick it 60 times. Compare gold, residents, progress, status and stock with numbers recorded from today's code. Check a tick stays under 30 ms (3–4× the expected time, so a slower machine passes).
- **Doesn't touch:** main.gd, the HUD files, data/gamerules.cfg.
- **Done when:**
  - the economy part: the same 60-tick numbers as today's code, with carriers off or their paths fixed, on the user's town and on a 1,946-building town
  - the carrier part: within 3% of the no-climb `_route` (make that reference first, by changing only the climbing line), as set out under Balance in F1
  - an economy tick ≤ 8 ms (user's town) and ≤ 20 ms (1,946), measured headless
  - the first tick after a build ≤ 16 ms in the user's town
  - a dispatch ≤ 2 ms when nothing changed
  - a new carrier path ≤ 3 ms, even across a whole island [E]
  - placing a building or a road tile drops only the paths it touches (tested: one road tile laid next to one of two routes drops that one and keeps the other)
  - all suites pass
- **Diagonal walking speed** (user, 2026-12-22: "yes fix the diagonal speed in step 1"): `Logistics._walk` takes `walk_time` × 1.4142 for a diagonal step. Today it takes plain `walk_time`, so carriers cross diagonals about 41% too fast. Path cost and trip time then agree.
  - The carrier reference check (F1, Balance) is recorded **with** this fix and the climbing cost taken out, both one-line changes made before the rest of P1. The 3% and 1% checks are then against that reference.
  - test_balance is run before and after these two lines; the change in gold a minute for the user's town goes into the report. The rules sheet is not touched.
  - The walking figures (`main._place_carriers`) follow `at` along the path, so they slow down with it; nothing else changes.
- **Tests:** test_balance, test_logistics, test_production, test_m1, m2, m3, m6, m7, m8, test_town, test_rules, test_sandbox, test_army, test_ships, test_shipyard, test_loading.

### P2: the model builder (builder or artist, medium; at the same time as P1)

- **Owns:** scripts/models/base.gd (Builder primitives only) and tests/test_models.gd.
  - Add: every model's positions, normals, colours and UVs equal those from before. Record a hash per model and tier with today's code first.
- **Doesn't touch:** the model scripts themselves, or models.gd's dispatcher.
- **Done when:**
  - the hashes are unchanged
  - one model takes ≤ 25 ms with rendering (100 today)
  - the user's town loads in ≤ 2.5 s with rendering (5.7–7.7 today)
- **Tests:** test_models, test_houses, test_grown, test_loading, test_icons.

### Archipelago Step 1 (as planned there)

Sea routes, the sea graph and the save's terrain packing. It removes the 150 ms route and the 16.6 ms pirate tick.

### P3: chunk rebuilds and the once-a-second block (builder, high)

- **Owns:**
  - terrain_chunk.gd: `rebuild(changed tiles)`, crops kept per tile
  - crops.gd: sowing per tile
  - main.gd: `_on_changed` passes the tiles; `_process` rebuilds one chunk per frame, nearest first; the second's other parts go into later frames
  - tests: test_trees, test_land
- **Done when:**
  - with rendering, in the user's town at zoom 60, frames after building or removing a house or potter, and while painting a 20-tile road, stay ≤ 25 ms
  - a chunk rebuild ≤ 5 ms
  - the once-a-second frame ≤ 12 ms (after P1)
  - pictures of fields, groves (with their gates), vines and forests next to new buildings match pictures taken before
- **Tests:** test_trees, test_land, test_roads, test_m3, test_m7, test_town, test_ui, test_camera.

### P4: graphics (builder, medium; after P3 and after the other session's camera work)

- **Owns:**
  - (undone) project.godot: depth pre-pass off
  - terrain_chunk.gd: `TREE_MID` 90
  - worker.gd: skip when far
  - camera_rig.gd: a static for the distance; and if the user picks Auto, the step choice
  - settings.gd: the shadow row's text; `far_detail` as decided
- **Done when, with rendering, in the user's town:**
  - 3D on the graphics card ≤ 12 ms at zoom 60
  - ≤ 14 ms at zoom 160 and 320 with the picture the user picked (or measured and reported, if Sharp is kept)
  - all compared in alternating runs against the code before
  - crops at zoom 20, 40 and 60 show the same outlines, ridges and shadows
- **Tests:** test_camera, test_menu, test_ui, test_trees, test_land.

### P5: save and panel hitches (builder, medium; after archipelago Step 1 and P3)

- **Owns:**
  - save_game.gd: the owner index, JSON and writing on a thread
  - main.gd: autosave in two frames; `_head` picture first
  - storage_panel.gd: rows kept
  - production_screen.gd: built once, numbers refreshed
  - game_menu.gd: save pictures cached, a cheaper menu picture
- **Done when:**
  - the autosave takes ≤ 25 ms in any one frame
  - selecting a harbour ≤ 16 ms
  - opening the production screen, storage or a menu page: no frame over 50 ms
  - saves still load, both the newest and the v5 ones
- **Tests:** test_menu, test_ui, test_production, test_loading, test_m3, test_m6, test_bar.

### P6: check (checker, medium; with rendering, one game window at a time)

- **The measuring script:** the same method as section 1, in a scratch `tests/_scratch_perf.gd`, deleted afterwards. No benchmark goes into the game.
  - The window is set to not take focus, and the camera is locked.
  - The method: frame start to start, per-viewport GPU time, draw calls and triangles; V-Sync off.
- **The cases:**
  - the user's town, the 1,946-building town and Medium (once the archipelago exists)
  - frames at zoom 8, 60, 160, 320 and 620: mean, 99th percentile, worst, and frames over 33 ms during 10 s of play
  - placing and removing houses and workshops; painting a 20-tile road
  - selecting each kind; opening every screen and menu page
  - an autosave, a load, a new game
  - the hover card and the selection panel during 30 s of moving the mouse over a busy town
- **Compare** against the budgets in 5. Graphics numbers are compared only in alternating runs.
- **Pictures:** crops at zoom 20, 40 and 60, before and after P4.

---

## 8. Risks

1. **The graphics card's speed drifts 10–30% with heat.** A single run can show or hide a 3 ms change, so every graphics claim here comes from one run or from alternating runs. P6 must do the same.
2. **The depth pre-pass off has only been checked on crops of one town.** Scenes with much overlap (a dense forest seen low) could get slower. P6 measures the forest at zoom 20–40 as well.
3. **The economy caches must catch every change.** All building and terrain changes go through 4 functions, and the golden-number test guards it.
4. **The first path after a change** can still take 25–35 ms after the faster `_route` [E]. The fallback, paths on a thread, is planned but not costed in detail.
5. **Other sessions are editing** the model scripts, camera_rig.gd and settings.gd now. P2 touches only the Builder's primitives. P4 waits.
6. **The user's town is one town.** A town of different buildings (east, soldiers, many ships) may show other costs. The stress towns cover size, not variety.

Not measured: the hover card in play, a first launch's shader compiling (the scratch copy had to build its own shader cache), and 1280×720.

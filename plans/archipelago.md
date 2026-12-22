# Plan: the Greek archipelago (DESIGN.md 3.1)

**BUILT on 2026-12-22**, see DESIGN.md 3.1 for what came out. Different from this plan: the Deep is gone, clay is a fertility, the open questions in 6.2 follow the recommendations. Since then the map is square, the large islands lie in a chosen shape and all sizes grew. One map of each shape: `plans/archipelago-map.png`.

Written by the solver on 2026-12-22 and revised the same day after the user's answers. Map size now sets the island count. It plans the build and builds nothing. No game file was changed.

**How it was measured.** All timings are headless runs of Godot 4.8 on this machine (Ryzen AI 7 350, 16 threads, 14.8 GB RAM, Radeon 860M sharing that RAM). They ran on a copy of the project in the scratchpad: the same game code, plus timing prints. "Memory" means `OS.get_static_memory_usage()`.

The new map doesn't exist yet, so it was measured with a **stand-in**:
- The islands are the old hand-made plans sized to the class ranges: Naxos for large; Kythos and Melos for medium; Anafi and Skyros for small.
- Thera is placed in the western third, with a minimum gap of 20 tiles between coasts.
- The 2 Jade isles sit east of the Deep.
- The counts are the user's map sizes, on top of Thera:
  - Small = 4 large, 3 medium, 8 small
  - Medium = 4 large, 6 medium, 10 small
  - Large = 6 large, 5 medium, 10 small

The scripts are in `C:\Users\lucas\AppData\Local\Temp\claude\s\306357014733\scratchpad\proj\tests\_scratch_*.gd`. The stand-in layout is `_scratch_layout.gd`, with the arguments `--counts=4,6,10 --gap=20 --home=0.3`. The scratchpad can be cleared, so copy what you need.

Labels used below: **[M]** measured, **[E]** estimated.

---

## 1. Current architecture (what the change touches)

**Islands and plans**
- `World.ISLANDS` (world.gd:15) has 8 fixed dicts: `name, center` (plane units), `radius, region, fertility` and an optional `owner`. Skyros is `"pirates"` and Thera is `"player"`.
- `World.generate(seed, cols, rows)` (world.gd:135) copies the list, then `IslandMaker.make`.
- `World.fill()` (world.gd:108) makes the test island "Testos", which has every fertility except flax.
- `IslandMaker.PLANS` (island_maker.gd:28) has one hand-made plan per island name. It is looked up by name in `_island` (227) and `_rivers` (525). Its pieces are `bays, capes, cliffs, high, peaks, towers, rivers, open, size`. The harbour is the head of `bays[0]` (249).
- `make()` (194) works in this order:
  1. It sets up 10 float fields covering the whole map.
  2. `_island` runs per island over its reach box.
  3. `_fill_ponds` and `_tidy` run over the whole map.
  4. `_tiles` reads the whole map into the tile dictionaries.
  5. `_rivers` runs per island, each river routed by `World._route` with a GDScript cost callable.

**Tile storage** (world.gd:30, `# shortcut:`)
- Dictionaries keyed by `Vector2i`:
  - `terrain` holds every tile, open sea included.
  - `level`, `shelf` and `island` hold land only.
  - `water`, `stacks` and `occupant` are small.
- The `fields` are dense float arrays.

**The fine surface (land.gd)**
- 4×4 heights per tile over the whole map: `natural`, `heights` and `banks`.
- GPU maps: `height_map` and `bank_map` (fine), `shore_map` (2 per tile), and `cover_map` and `tile_map` (1 per tile).
- Every build goes through `resettle` → `_show()`, which uploads the whole height, cover and tile textures again.

**Drawing.** main.gd:130 makes a `TerrainChunk` (32×32 tiles) only where there is land. `Wild.grow` runs per chunk on threads. All chunks share one land material. The sea is one plane, and its shader reads `shore_map` and `bank_map`. `RiverView` draws one ribbon per river.

**Sea routes (sea.gd)**
- `AStar2D` has one point per open-sea tile, found by flood fill from the four corners. `ids` maps tiles to point ids.
- `route()` = the point path + `Tile.straighten`, which tries every later point from each point (n² `clear` checks).
- Callers:
  - main.gd: `_sail`, `order_ship` and the debug views (`sea.ids` at 2158, 2318, 2427, 2445)
  - deep.gd:78–112
  - army.gd:351–467
  - tests: ships, m3, m7, town, loading, army
- Ship speed is `Ship.SPEED = 7` units/s, a constant in ship.gd:9.

**The Deep.** `World.deep_rect()` is hard-coded as `Rect2(410, 0, 125, H)` (world.gd:437).

**Saves (save_game.gd)**
- `pack` stores `seed, cols, rows`, the terrain as one character per tile (row-major), and `owners` per island index.
- main.gd generates the map once in `_ready` (main.gd:92) from `MAP_SEED/MAP_COLS/MAP_ROWS`:
  - `load_game` refuses any other map (main.gd:1944).
  - `new_game` restarts from `_fresh` on the same map (main.gd:1955).
  - Nothing rebuilds the chunks, Land, Sea or rivers for another map.

**UI that shows islands**
- `hud.update_stats` (hud.gd:373), `HoverCard.island()` (593) and `ground()` (405), `SettlePanel` (settle_panel.gd:64, icons through `HoverCard.GROWS.get(f, f)`), and `game_menu._new_game` (306, the Normal and Sandbox cards).
- Flax already works in all of these: the good `flax` and `assets/icons/flax.png` both exist.

**Hard-coded islands**
- Thera = 0: `economy.isle(0)` start wood (economy.gd:70), `harbours[0]` for the camera (main.gd:231, 1960), and the tests.
- main.gd debug views: Lianhua = 3 (2139) and Melos = 5 (2316).
- Tests:
  - Naxos = 1 (test_m3:23)
  - Kythos = 2 (test_m6:131)
  - Skyros = 6 (test_army:72)
  - Melos = 5 (test_town:193)
  - x 410–535 and fixed docks (test_m7:26–34)
- `army.garrison()` (army.gd:307) puts a stockade on every island held by pirates.

Since the game keeps opening on this fixed 8-island map, all of these stay valid for the tests that start the game.

**Baseline.** test_land, m3, m6, m7, m8, army, ships, town, ui and menu all pass today with 0 failures [M].

---

## 2. Scale and speed

### 2.1 Measurements with today's code [M]

| | Today: 502×135 | Small: 919×259 | **Medium: 985×284** | Large: 1,037×304 |
|---|---|---|---|---|
| Tiles / land tiles (Jade isles included) | 67,770 / 25,094 | 238,021 / 41,052 | **279,740 / 46,592** | 315,248 / 53,558 |
| Greek buildable tiles | 14,837 | 28,514 | **33,747** | 39,611 |
| **Game start (`_ready`)** | **5.4–5.8 s, 195 MB** | 10.3 s, 401 MB | **11.1 s, 446 MB** | 12.7 s, 487 MB |
| · making the map | 1.5 s | 2.6 s | 2.4 s | 3.2 s |
| · sea route graph (AStar2D) | 0.35–0.44 s, 36 MB | 1.9 s, 162 MB | **2.6–2.8 s, 179 MB** | 2.6–2.8 s, 193 MB |
| · Land (fine surface) | 0.77 s, 17 MB | 2.1 s, 56 MB | 2.5–2.7 s, 72 MB | 2.8 s, 79 MB |
| · Wild / chunk nodes | 0.38 / 0.43 s | 0.6 / 0.7 s | 0.66 / 0.74 s | 0.78 / 0.83 s |
| Longest sea route (to Yushan), today's code | **127–148 ms**, 582 units | — | **0.7–1.0 s**, 1,113 units | **0.44–0.47 s**, 1,170 units |
| · of that the path itself | 7 ms | — | 17–23 ms | 28–31 ms |
| · pulled straight by galloping instead | 11–19 ms | — | 27–44 ms | 25–29 ms |
| · grid path (`AStarGrid2D`) + galloping | 13–17 ms | — | 36–54 ms | 34–39 ms |
| Grid sea graph instead of AStar2D | 72 ms with its flood fill, 6 MB | — | grid 0.09 s, 19 MB; with its flood fill ~0.3–0.4 s [E] | grid 0.08 s, 20 MB |
| Ground redraw after one house (CPU) | 1.4 ms | 3 ms | 6 ms | 4 ms |
| · height texture uploaded with it | 4.3 MB | 15.2 MB | **17.9 MB** | 20.2 MB |
| Save pack (an autosave hitch) | 35 ms | 136 ms | **194–235 ms** (terrain 179–203) | 185–194 ms |
| · terrain packed and compressed | 8 ms, 9 KB | — | **38 ms, 22 KB** (read back 128 ms) | 35 ms, 25 KB |
| Headless frame (game logic) | 6.7 ms | 6.9 ms | 6.7 ms | 6.7 ms |

**Land in view at once** (worst view):

| Zoom | Today: land tiles / chunks | Medium | Large |
|---|---|---|---|
| 320 | 16,966 / 36 | 16,597 / 40 | 18,812 / 41 |
| 620 (farthest) | 24,753 / 51 | 28,925 / 81 | 30,299 / 92 |

Zoom 60 and 160 are the same as today within ±10%.

**Sea between islands** (coast to coast, tiles: min / median / max):
- today: 7 / 8 / 14
- Small: 34 / 39 / 52
- Medium: 34 / 37 / 48
- Large: 29 / 38 / 48

**Sailing time from Thera's bay** at 7 units/s:

| Map | Farthest Greek island | Lianhua | Yushan |
|---|---|---|---|
| Today | — | — | 582 units, **83 s** (the farthest island) |
| Small | 707 units, 101 s | 912 units, 130 s | — |
| Medium | 770 units, 110 s | 995 units, 142 s | 1,113 units, 159 s |
| Large | 859 units, 123 s | 1,052 units, 150 s | 1,170 units, 167 s |

**Making islands one at a time** [M, from the first pass]:
- One island alone on its own small map costs 180 ms (large), 25–30 ms (medium) or 13–18 ms (small).
- Island by island on 16 threads gives the same result as one after another.
- Buildable land grows as R^2.1. The same plan and radius over 8 seeds spread only 4–11%.

**Calibration for town room** [M]: flat, low tiles within 30 tiles of the harbour bay. Thera has 2,044 and Naxos 840.

### 2.2 What must change, and why (only what a measured number calls for)

| Change | Keep? | Evidence |
|---|---|---|
| **Galloping `Tile.straighten`**: look at +1, +2, +4 … then halve back. Used by ships and by marching soldiers. | **Keep, needed.** | The longest route takes 0.7–1.0 s at Medium (a frozen frame each time a ship sets out). **Even today's map takes 127–148 ms.** Galloping takes it to 11–44 ms with lengths within 1%. Keep `clear()` at its 0.3-unit step: a half-tile step was 2.5× faster but cut a corner in one measured route. |
| **Sea on `AStarGrid2D`** (one solid flag per tile), with `Sea.has(h)` replacing `ids.has` at about 15 places | **Keep, needed.** | The graph alone takes 2.6–2.8 s and 179–193 MB. That puts a new game at 11–13 s, over the 10 s budget. The grid takes ~0.3–0.4 s with its flood fill (the grid alone 0.08–0.09 s [M]) and 20 MB. On today's map it takes 72 ms instead of 0.35–0.44 s. |
| **Terrain packed and compressed in the save** (save_game.gd only; the old string still reads) | **Keep, needed.** | The autosave hitch is 194–235 ms at Medium and Large, against a budget of 80 ms. Packing takes the terrain from 179–203 ms to 35–38 ms. |
| Land: `top` from a max instead of sorting every height | Optional, cheap insurance: one line, ~0.1–0.2 s off each start | — |
| ~~Terrain as a packed array everywhere~~ | **Cut.** | The dictionary costs ~22–25 MB and ~0.3 s at these sizes, and breaks no budget. The save hitch is fixed in the save alone. |
| ~~Land in chunks with per-chunk height textures~~ | **Cut, unless Step 5 shows a hitch.** | Land takes 2.5–2.8 s, which fits the start budget. A build's CPU redraw is 4–6 ms. Not measured: the 18–20 MB texture upload per build, which can't be measured headless. If a rendered build or road-painting frame goes over 50 ms in Step 5, do Step 5b. |
| ~~Threaded or lazy drawing~~ | **Cut.** | Wild and the chunk nodes together take 1.4–1.6 s. At zoom 60, 160 and 320 the same land is in view as today. |

Making each island alone on its own small map and stamping it into the big one stays. That is not for speed but because it is how the generator measures, checks and resizes each island (section 3). It is also faster than the stand-in's whole-map `make`.

### 2.3 Budgets (Medium map, 1920×1080, this machine)

| What | Today [M] | Medium / Large, today's code [M] | Budget | After Step 1 [E] |
|---|---|---|---|---|
| Opening the game (fixed map, unchanged) | 5.4–5.8 s | — | ≤ 6 s | ~5 s (the grid sea saves ~0.3 s) |
| New game on a generated map | — | 11.1 / 12.7 s | **≤ 10 s** behind a "Shaping the islands…" cover | ~8 / ~9 s: sea −2.1 s, islands made in parallel −0.9 to −1.6 s |
| Loading a generated save | — | the same | ≤ 10 s | ~8.5 / ~9.5 s |
| Memory, static | 195 MB | 446 / 487 MB | **≤ 500 MB** | ~290 / ~320 MB |
| Frame at zoom 60 / 160 / 320 | not measured with rendering | — | ≤ 16.7 ms | as today: the same land in view [M] |
| Frame at zoom 620 | not measured | — | ≥ 40 fps | 1.6–1.8× today's chunks in view: measure in Step 5 |
| Building or painting a road (frame) | — | 4–6 ms CPU + an 18–20 MB upload | **no frame over 50 ms** | measure in Step 5 |
| Longest sea route | 127–148 ms | 0.44–1.0 s | ≤ 50 ms | 34–54 ms [M, grid + galloping] |
| Autosave pack | 35 ms | 194–235 ms | ≤ 80 ms | ~50–70 ms (a measured part swapped in) |

---

## 3. Generator design

### 3.1 Shape: one plan per island, assembled from pieces

`IslandMaker` stays the shaper. A generated island carries its plan in `isle["plan"]`, in the same format as `PLANS`. `_island` and `_rivers` read `isle.get("plan", PLANS[name])`, which is a two-line change. Thera, Lianhua and Yushan keep their hand-made plans.

The new `scripts/archipelago.gd` makes each plan from an **archetype**. The archetypes are drawn from the 8 hand-made plans, which are the reference for "natural". Each piece gets ranges, and Variety scales how far the pieces stray:

| Class | Archetypes (weights) | Pieces (plan units: shares of the coast radius) |
|---|---|---|
| Large (main islands) | Highland, like Naxos (3) · Twin bays, like Thera (3) · Crescent, a drowned crater (1) · Long ridge (2, needs `stretch`, step 2b) | 1–3 bays; **bay 0 = harbour**: radius 0.30–0.40, depth 0.38–0.50. 2–4 capes ≥ 35° from any bay. 1–2 cliff stretches of 40–160°, kept ≥ 45° from bays. Plateau set back from the harbour (bay angle +180° ± 60°, 0.15–0.35 out), half-size 0.40–0.75, 2–3 ramps, one facing the town. Upland on it 60% of the time. 1–3 mountain ranges, the main one 9–14 high. 0–2 rivers to bay 0 or 1. **Town plain** (`open`): 0.25–0.40 inland from bay 0, radius 0.30–0.40 |
| Medium | Low and gentle, like Melos (2) · Crater, like Kythos (1) · Small plateau (2) | 1–2 bays, 2 capes, 1–2 cliff stretches, a plateau or knoll, one range of 4.5–8, a stream 30% of the time, one plain |
| Small | Fortress, like Skyros: cliffs all round, one beach (1) · Rock with a plain, like Anafi (2) | 1 bay, 2 capes, one long cliff stretch (130–300°), a plateau over most of it, a peak of 5.5–7, no river, one small plain |

**Step 2b (optional, after the user has seen pictures):** `stretch: [factor, angle]` for long islands. It needs one plan-to-world helper, used at about 6 places in `_island` and `_rivers`.

### 3.2 Hitting the buildable range: measure and resize

1. Pick a target size in the class range (rules sheet × Island size). Variety moves it around the middle of the range: Low = ⅓ of the spread, Normal = the class range, High = 1.5×.
2. Guess the radius from the archetype's tiles-per-R² number. Calibrated [M]: Naxos 0.392, Kythos 0.50, Melos 0.56, Skyros 0.59, Anafi 0.49.
3. Shape the island alone on a small `World` of its own. Count its buildable tiles.
4. If it is more than ±4% off, multiply R by √(target / got) and shape it again, at most 3 times. The result must lie inside the class range.
5. **Acceptance checks**, moved out of `test_land._islands` into one shared function, `IslandMaker.problems(w, i) -> Array[String]`, which the generator and test_land both use:
   - a harbour at bay 0 with a dock that reaches open sea
   - a fishery spot, a beach and rock
   - a mountain of level 8 or more, and a plateau to build on (large and medium)
   - more than 75% of the land buildable
   - **main-island rule (large):** at least `town_room` (1,200) flat, low tiles within 30 tiles of the bay

   On failure the island gets a fresh plan, at most 6 tries. After that it falls back to its archetype's base plan.

All islands run on `WorkerThreadPool`. Each has its own World, so nothing is written from two threads.

### 3.3 Placement, the Deep and the east

1. **Region:** total area = Σ π(r + gap/2)² / 0.5, about 2:1 wide. `r` is each island's real land radius, known once it has been shaped. The region is never shorter than Thera plus a margin.
2. **Thera** goes in the **western third**, at mid height (decided).
3. **Large islands first, as spread out as possible:** for each, the best of 24 candidates that keeps the gap. Then medium, then small, at random spots that keep `r_i + r_j + gap × U(1, 1.8)` and stay off the map's edge.
4. If an island finds no spot, the region grows by 5% and placement starts again. This is deterministic.
5. **Stamp** each small World into the big one:
   - fields by the max rule, as today
   - terrain, level, shelf, island, water and stacks
   - rivers, summits and the harbour moved by the offset

   The whole-map `_fill_ponds`, `_tidy` and `_tiles` passes are not needed on a generated map.
6. **The Deep and the Jade isles** follow the Greek part, laid out as today: `World.deep_x` = the Greek width. The Deep is 125 units wide and the Jade band 268. Lianhua and Yushan keep their offsets and are centred in height. `deep_rect()` becomes `Rect2(deep_x, 0, 125, H)`, and `deep_x` is 410 on the fixed map.

Measured with the stand-in at gap 20: maps of 919–1,037 × 259–304 tiles, median open water 37–39 tiles, the longest trip 101–167 s (2.1).

### 3.4 Names and determinism

- **Names:** a pool of 60+ ancient names in archipelago.gd (Paros, Andros, Ios, Siphnos, Seriphos, Keos, Kythnos, Tenos, Delos, Syros, Amorgos, Pholegandros, Sikinos, Kimolos, Astypalaia, Leros, Patmos, Kos, Nisyros, Syme, Samos, Ikaros, Chios, Lesbos, Lemnos, Thasos, Skiathos, Peparethos, Aigina, Salamis, Kythera, Gyaros, Ithaka, Zakynthos, Naxos, Melos, Skyros, Anaphe, Kythos …). Shuffled by the seed and used once each. Thera, Lianhua and Yushan are not in it.
- **Determinism:**
  - Plan dice per island come from `seed*31 + index*101`, as today. Placement and fertilities each have their own RNG.
  - `Archipelago.VERSION` goes into the save; a save made by another version of the maker is refused.
- **Island order:** 0 = Thera, then the generated islands (large, medium, small), then Lianhua and Yushan.

---

## 4. Fertilities

**Flax becomes a fertility** in three places:
- buildings.json `"flax"` gets `"fertility": "flax"`.
- Thera's fixed entry gets `"flax"`.
- The Testos test island gets `"flax"`.

The UI needs nothing.

**Sandbox ignores fertility** (decided): one check in `main._build_problem`.

**The roll**, after placement:

| Class | Crops | Ores and specials |
|---|---|---|
| Thera | grain, olives, flax | copper (fixed) |
| Large | 2 of grain, olives and flax, shuffled. A 3rd with chance `extra_crop` (Scarce 0 · Normal 0.5 · Rich 1): the missing staple, grapes or wool | never |
| Medium | 1–2 crops (two with chance 0.25 / 0.5 / 0.75 by Fertile land), weighted grapes 3, wool 3, olives 1, grain 1, flax 1 | half get 1 ore (copper, tin or marble); the others murex |
| Small | grapes or wool with chance 0.5 | 1 ore (2 with chance 0.25); murex with chance 0.35 |

**Near home.** The non-large islands within `near_home` of Thera's bay are sorted by distance:
- the nearest gets **marble**
- the next gets **copper**
- the rest inside the ring get no ore (murex instead)

So other ore islands lie away from home. If fewer than 2 islands lie inside the ring, the 2 nearest non-large islands are used.

**The guarantee** (decided): every Greek fertility is on the map at least once, on any map size. Those are grain, olives, flax, grapes, wool, murex, copper, tin and marble.
- Thera covers grain, olives, flax and copper by itself.
- Then up to 20 re-rolls, then a **repair**: the missing kind goes to the best fitting island of an allowed class. A small island may hold 2 ores.
- The repair means the guarantee always holds, even on the Small map: 3 medium + 8 small islands have ~11 ore slots for 3 ores.
- The guarantee is so small that it holds at every Variety. Variety only changes sizes and shapes (6.2).

---

## 5. Settings and saves

**The rules sheet.** Append this section after reading the file fresh; never rewrite the file.

```
[islands]   ; the Greek archipelago that New game makes (DESIGN 3.1). Thera is hand-made and stays as it is.
large = [4, 4, 6]              ; Map size Small, Medium, Large: large islands besides Thera
medium = [3, 6, 5]
small = [8, 10, 10]
large_tiles = [2800, 4200]     ; buildable tiles at Normal island size
medium_tiles = [1000, 1800]
small_tiles = [300, 700]
size = [0.75, 1.0, 1.3]        ; Island size: Smaller, Normal, Larger
spread = [0.33, 1.0, 1.5]      ; Variety: how far sizes and shapes stray from the middle of their range
extra_crop = [0.0, 0.5, 1.0]   ; Fertile land: chance a large island gets a third crop
two_crops = [0.25, 0.5, 0.75]  ; Fertile land: chance a medium island grows two crops
gap = 20                       ; tiles of open sea at least between two coasts
sea_spread = 1.8               ; how much wider than that the sea usually is
near_home = 500                ; a short sail: units from Thera's bay (about 70 s)
town_room = 1200               ; flat low tiles by a large island's harbour bay
```

**The New game page** (`GameMenu._new_game`), above the Normal and Sandbox cards:
- **Map:** a number field plus a text button "Roll".
- **Map size**, **Island size**, **Fertile land** and **Variety**, made with the existing `_choice()` helper.
- **Fixed islands vs a generated map.** The fixed islands are today's map. The game opens on it and Start restarts it as today. A generated map is a seed and choices.
  - Whether the fixed islands get their own choice on the page (the Map size row, or a "Same islands as now" card) is open question 6.2.2.
- Card icons shrink from 128 to 72 so the page fits 1280×720.
- Each row gets a sentence in `data/texts.json` (`ui`) and a hover card.
- The picks live in a static var for the session, not in `Settings`.

**Starting**
- **Opening the game is unchanged:** `_ready` makes the fixed 8-island map, as today (decided).
- `Main.new_game(sandbox, map)`:
  - the map that is running → today's quick restart from `_fresh`
  - otherwise → set `World.next = {map, sandbox}`, then `get_tree().reload_current_scene()`
- `_ready` reads `World.next` (empty = the fixed map), shows "Shaping the islands…" for two frames, and makes the map.
- `load_game` on a save from another map sets `World.next = {load: path}` and reloads. `_ready` puts the save on the map **before** the chunk nodes are made, so they are not built twice.
- The static caches (materials, meshes, theme) survive a reload safely.

**In the save**
- `pack` adds `"map": {seed, size, island_size, fertile, variety, maker: Archipelago.VERSION}`, or `{}` for the fixed map.
- The terrain is written packed and compressed, and the old character string is still read. `VERSION` becomes 6.

**Old saves (version 5)** load onto the fixed map, which stays anyway (decided). Skyros' saved owner, `"pirates"`, comes back with them.

**Tests that start the game** keep getting the fixed map without any change, since that is what the game opens on.

---

## 6. Risks and open questions

### 6.1 Risks

1. **Islands that don't look natural.** This is the biggest quality risk.
   - Mitigation: archetypes from the hand-made plans, variation only within their ranges, and checks that throw out failed plans.
   - The checker shows 2 seeds × 2 large, 2 medium and 2 small islands next to Thera, at zoom 60, 160 and 320, before Step 3.
2. **The redraw upload.** A build or a painted road uploads an 18–20 MB height texture, 4.3 MB today. It can't be measured headless. Step 5 measures it; Step 5b is the fix.
3. **Zoom 620:** 1.6–1.8× today's chunks are in view [M]. Levers: draw distances of low plants and rocks (`SEEN`, `TREE_FAR`), or `MAX_DIST`.
4. **Longer trips** (the longest goes from 83 s to 159–167 s) slow down supplying colonies. The approved gold balance is per island and is not touched.
5. **Thread safety.** Each island has its own World; the stamp runs on the main thread.
6. **Main-island checks failing often** costs generation time. The size scatter is measured to be small (4–11%), the tries are capped, and the test reports how often the fallback is used.
7. **Flax off Thera.** The flax farm grows anywhere today. Tests and saves that build flax off Thera will hit "has no flax".
   - Testos gets flax.
   - Old saves load anyway: `world.add` does no checks.

### 6.2 Questions still open

1. **What Fertile land does to ores.** DESIGN 3.1 still says "ores at least on 3 · 4 · 6 islands", but the new guarantee is "every fertility at least once". *Recommendation:* Fertile land changes crops only (a large island's third crop, a medium island's second crop). Ores follow the class table. The guarantee is "at least once", plus the near-home marble and copper.
2. **Where the fixed 8 islands appear on the New game page.** *Recommendation:* a "Same islands as now" choice in the Map size row. It means the fixed map, which is fast and the same as today's Start. Without it, the player could never start the fixed map again after playing a generated one.
3. **Variety at High** (decided: "as recommended"). The recommendation loosened the guarantees at High, but they are now only "at least once". *Recommendation:* the guarantees hold at every Variety; Variety changes sizes and shapes only.

---

## 7. Work split

There is one writer per file. **main.gd** goes 1 → 3 → 4. **hud.gd, hover_card.gd and selection_panel.gd** are not touched. Before each step, copy the files it owns into `_backup/`.

**Run in every step.** All suites from the interpret skill: sandbox, m1, m2, m3, m6, m7, m8, modules, roads, logistics, camera, production, ships, army, land, bar, icons, houses, trees, rules, menu, town and ui. Balance runs in the background.

The suites that touch islands: land, m3, m6, m7, m8, army, ships, town, ui, menu, bar, loading, shipyard and trees.

### Step 1: routes, the sea graph, the save (builder, medium; small, alone)

**Owns:**
- tile.gd: galloping `straighten`
- sea.gd: `AStarGrid2D` over the same corner flood fill; `has(h)` in place of `ids`
- deep.gd and army.gd: `sea.ids`
- main.gd: the 4 debug views that use `sea.ids`
- save_game.gd: terrain packed + ZSTD + base64, the old string still read
- land.gd: `top` from a max (optional, one line)
- tests: ships, m3, m7, m8, town, loading, army (`sea.ids`); land and m3 (save checks)

**Done when:**
- on the fixed map, routes are as long as before (±0.5%)
- Thera → Yushan takes ≤ 20 ms (148 ms today)
- the sea graph builds in ≤ 100 ms (0.35–0.44 s today)
- a v5 save still loads
- all suites pass

### Step 2: the archipelago maker (builder, high)

**Owns:**
- **new scripts/archipelago.gd**: archetypes, plans, the resize loop, placement, stamp, fertilities, names
- island_maker.gd: plan from the island, `problems()`, the small-World helper
- world.gd: `make_map(map)`, `deep_x`, `map`; the fixed `ISLANDS` without Skyros' pirates and with Thera's flax; Testos' flax
- data/buildings.json: flax `fertility`
- data/gamerules.cfg: **append** `[islands]`
- **new tests/test_archipelago.gd**
- tests:
  - land: `_islands` also on 3 generated seeds
  - army: sets Skyros to pirates itself before `garrison`
  - m7: Deep from `deep_rect()`

**Done when** test_archipelago passes over 20 seeds at Medium and 5 seeds for every other choice:
- the right counts per class
- every size inside its class range
- every island passes `problems()`, including town room on large islands
- coasts ≥ `gap` apart; median 1.2–2.2× the gap
- every harbour reachable by sea from Thera's
- every fertility present, and marble and copper islands near home
- ores never on large islands
- names unique; the same seed gives the same map
- Medium made in ≤ 3 s (a generous limit, so the test doesn't fail on timing noise)

The checker's pictures (6.1, risk 1) come before Step 3.

### Step 2b (optional): long islands

Owns island_maker.gd: `stretch`. Done when the user has seen the pictures and is happy with them.

### Step 3: New game, loading and saves (builder, high)

**Owns:**
- main.gd:
  - `World.next` in `_ready`
  - `new_game(sandbox, map)`
  - `load_game` going through a reload
  - the "Shaping the islands…" cover
  - camera and debug views using `deep_rect()` and island names
- save_game.gd: `map`, VERSION 6
- game_menu.gd: the `_new_game` rows
- data/texts.json: the new sentences
- tests:
  - menu: the rows; Start with a seed makes that map; save on a generated map → New game → Load brings it back; a v5 save loads
  - ui: the New game page fits 1280×720 with no overlap

**Done when:**
- opening the game is unchanged
- a new game makes the chosen map in ≤ 10 s, and loading takes ≤ 10 s, measured in the running game
- memory ≤ 500 MB
- all suites pass

### Step 4: the decided extras (builder, medium)

**Owns:**
- signs.gd: island names and fertility icons on the sea when zoomed out past about 200
- main.gd: sandbox ignores fertility
- world.gd: `home := 0`, used by new code instead of a bare 0

**Done when:** pictures at zoom 200, 320 and 620; test_sandbox and ui pass.

### Step 5: check (checker, medium)

- All suites.
- Pictures of Thera and generated islands (2 seeds) at zoom 60, 160 and 320, at 1920×1080 and 1280×720.
- **Frame times with rendering:**
  - at zoom 60, 160, 320 and 620
  - while placing houses and painting a 20-tile road on a Medium map
- New game and load times and memory, against 2.3.

### Step 5b (only if Step 5 measures a frame over 50 ms while building)

Land in chunks: one height texture per terrain chunk, and `resettle` uploading only the chunks it touched. Owns land.gd, terrain_chunk.gd and shaders/land.gdshader, plus test_land (`snapshot()` in place of `heights ==`).

### Afterwards (main session)

DESIGN.md 3.1 still has these lines from before the user's answers:
- the class table's counts 20/15/15
- "Home 5,500–6,500"
- "95,000 tiles, 5×"
- the old guarantees
- Fertile land's ore numbers
- "Tile storage must become packed arrays", which the measurements don't support

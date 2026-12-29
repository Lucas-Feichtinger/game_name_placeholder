# Plutus: Game Design Document

**The name is Plutus** (user, 2026-12-23), after the Greek god of wealth. It is `config/name` in `project.godot`; the home screen and the window take it from there. Players' saves and settings stay in the folder they were always in, `Godot/app_userdata/game_name_placeholder` (`custom_user_dir_name`): change that and everybody's saves are gone from the game. The project folder keeps its old name too.

> Living document. Decisions marked **Open** are not settled yet.

## 1. Vision

A pixel-art strategy game set in a mythic ancient world. You grow island cities through production chains and population tiers (like *Anno*), trade across one large sea between the Greek west and a Chinese-inspired east, and defend or expand with real-time squad battles (like *Bannerlord* or *Total War*).

**Pillars**
1. **Interdependence.** No island and no region can supply everything itself. Trade is required, not optional.
2. **The economy pays for war.** Every soldier, ship and weapon comes from a production chain.
3. **A readable world.** Mild pixel art: clearly pixel art, but every building, good and unit is easy to tell apart at a glance.
4. **Grounded myth.** The gods act through favour, blessings and disasters. Monsters are rare, memorable events.

## 2. Setting

- **West: the Greek isles** (~500 BC flavour). City-states, temples, the agora, triremes.
- **East: the Jade isles**, inspired by ancient China (Warring States flavour): rice terraces, silk, bronze bells, pagoda shrines, crossbows.
- Historically the two never met directly. This world is semi-fictional, so they do.
- **Between them: open sea,** no wider than between any two islands. The Deep, a stretch of its own with pirates and the Kraken, is gone (user, 2026-12-22: "this should also remove the deep").

## 3. World and map

- **One continuous map**, roughly west to east: Greek isles, then the Jade isles.
- **Grid (2026-12-18): square tiles with diagonals**, 1.6 units a side. That is about the old hexes' area, so islands and buildings kept their size; until then the map was pointy-top hexes.
  - Every tile has 8 neighbours. Roads, carriers, soldiers and ships move diagonally; a diagonal step costs √2 and may not squeeze between two blocked tiles.
  - Distances are measured straight (rounded), so reaches, field areas and service ranges are round patches of tiles.
  - The map is 502 × 135 tiles (the same 803 × 216 units of sea). The camera turns in 90° steps.
- **Landscape** (reworked 2026-12-18; user: "the landscape should be free from the square pattern, i want connected textures", "higher terrain as well as lower terrain and some harbor areas", "cliffs and mountains", "plateus rivers and such to make it feel natural"). The tiles are still there for the rules, but nothing in the picture follows them.
  - **Every island has a hand-made plan** (`IslandMaker.PLANS`): its bays, capes, stretches of cliff coast, plateaus with their ramps, mountain ranges, rivers and open plains. Noise bends and roughens the plan, so it looks grown. The same seed always gives the same map.
  - **Harbour bays.** Each island has at least one sheltered bay with a sand beach, low ground behind it and an open mouth to the sea. Harbours, shipwrights and fisheries need a **low shore** (level 0–1); on top of a sea cliff the game says "The cliffs are too high here: build where the shore is low". While placing it, a harbour moves up to the water (within two tiles of the mouse) and turns its quay to it by itself; its pier runs straight out until the water is deep enough.
  - **Heights.** One level is 0.55 units. The plain rises gently from the beach; a **plateau** stands 4 levels over it, and on the big islands an **upland** 5 levels higher again. Their edges are limestone cliffs, with wide ramps where the plan leaves the way up. Mountains climb to 38 levels.
  - **Mountains are pointy:** ranges of sharp summits with flat, slanting faces that all dip the same way, broad and light toward the sun, steep and dark behind. Small rocky knolls stand about in the plains, with stone for quarries. The eastern isles have limestone pillars, as along the Li river.
  - **Cliffs** are columns and blocks of pale limestone standing in the face, with fallen blocks at the foot and boulders in the surf. Off the cliff coasts a few sea stacks stand in the water; ships sail round them. By a quarry the cliff shows freshly cut stone instead.
  - **Rivers** well up between boulders in the high ground, fall over the plateau edges in white water, wind across the plain and widen to the bay. Reeds, oleanders and greener grass follow them. No tile next to a river has water on it.
  - **Bridges:** a road may cross a river wherever the banks are low. A stone road crosses on arches with a parapet, a dirt path on a wooden footbridge. A bridge tile costs the same as a road tile; the route finder counts it as 4 tiles, so roads cross where it is quick. No road starts in a river, climbs a waterfall or runs through a gorge.
  - **What grows** follows the land: pine, holm oak and cypress woods, fir woods by the mountains; lone olive trees and cypresses in the open; broom in yellow flower, maquis and thyme; golden grass on dry and high ground, greener meadows by the water; drifts of poppies, camomile and other flowers, one kind to a drift.
  - **Trees** (2026-12-20, "i like the trees"): `scripts/trees.gd`, loaded with `preload`. Nine kinds in 3 or 4 forms each, the last a young tree: pine, holm oak, cypress, olive, oriental plane, white poplar, Greek fir, strawberry tree, almond in blossom.
    - **Where:** pine, oak and cypress in the woods, fir on the mountains and in the woods at their foot, plane and poplar by the rivers, strawberry trees and young trees along the edge of a wood, olive, cypress and now and then an almond in the open. At most 2 trees to a forest tile. Which form, shade and turn a tree has follows from its place (`Wild.tree`).
    - **Low trees:** within two tiles of a building and one of a road only young trees stand, so they hide nothing (`TerrainChunk._keep_low`). They grow back when the building goes; trees felled for it do not.
    - **Three versions** for the distance, from zoom 60 and 205 on: 600, 140 and 24 triangles at most.
    - **Wind:** crowns sway in whole picture pixels (`sway` in `world.gdshader`, only on the trees' own material).
    - **Yards:** `Models._tree`, `_cypress` and `_olive_tree` put the same trees into a building's mesh as a part of its own (`Trees.into`).
  - Roads cannot climb a cliff; carriers can. A carrier's route counts only each tile's walking time, with no extra cost for climbing (user, 2026-12-22: "remove the climbing"; built in performance step 1). A diagonal step takes √2 times as long as a straight one (user, 2026-12-22). No building may straddle a cliff, or ground of 3+ levels between neighbouring tiles ("Too steep").
  - Buildings can go anywhere on land except mountains, cliff faces and rivers. The ground is drawn to their plot, and the building **leans with the hill**, by half the slope and at most 10°, so it looks built uphill. What stands at the water stays level. When it is pulled down, the hill comes back.
  - **People** (new 2026-12-23, user: "create new models for people, soldiers and war machines on the map, with animations, weapons and blood"; `scripts/figures.gd`, `rig.gd`, `worker.gd`): figures with elbows and knees, 0.64 tall.
    - **Greeks:** seven looks (exomis, apron, peplos with a bun, himation and beard, traveller's hat and cloak, headscarf, bare to the waist). **Jade isles:** four (straw hat and robe, topknot, long robe with a bun, bare to the waist). Clothes, skin and hair vary by building.
    - **Movement:** the poses are worked out once and kept in a texture; the graphics card bends the meshes (`shaders/figure.gdshader`). A figure is one mesh and runs no script. All of it hangs on `Rig.clock`, so a pause stops everybody.
    - **Rim:** a dark line one picture pixel wide (`figure_rim.gdshader`), gone from about zoom 30 outwards, where it would swallow them.
- **Fertility per island:** each island can grow only some crops (olives here, grapes there). Some resources exist only in one region (tin and silver in the west, silk and jade in the east).
- **Performance:** only visible chunks are drawn. Off-screen buildings are simulated as numbers only (no walking workers or animations).
  - **Lookups, not scans (2026-12-22).** `World.gen` moves whenever a building, its tiles or a field owner changes, and at the end of `SaveGame.restore`. Buildings are indexed by island and type. Field claims are made in one ordered pass per kind and kept until `gen` moves. Service reach is marked per tile. The economy tick of the 838-building town fell from about 43 ms to about 3.5 ms, with the same gold, residents and stock after 60 ticks.
  - **Carrier paths (2026-12-22).** Walking uses one `AStarGrid2D` per island. A step costs only the tile's walking time: roads stay quick, forest and rock stay slow, and height adds nothing (user: "remove the climbing", "switch to the astar pathfinding"). A diagonal may pass a corner when at least one side is open, and may not squeeze between two blocked tiles. A path is kept per (depot, workshop) and thrown away when a tile on it changes, a road or path is laid in the box round its ends plus 4 tiles, or either end moves. At most one new path is worked out per frame. Loading a save of the same map rebuilds those grids from the restored terrain.
  - **Model primitives (2026-12-22).** `Builder` keeps one unit box and scales its vertices; cylinders, prisms and balls keep their mesh arrays by shape. Positions, normals, colours and UVs stay the same. Scale stays off the transform because Godot's box normals are not perfectly axis-aligned.
  - **Sea routes (2026-12-22).** The open sea is one `AStarGrid2D`. A diagonal may pass only when both side tiles are sea, as before. The route is pulled straight with the same corners as the old scan from the far end: a coarse sample every 4.8 units rejects a blocked run, then the 0.3-unit check decides. On the fixed map the graph builds in about 47 ms and the Thera–Yushan route in about 12 ms, at the same length as that scan. Inland lakes stay out of the sea. Ships still go round a quay, a pier or a jetty.
  - **Chunks and the second (2026-12-22).** After a build, one dirty terrain chunk is rebuilt each frame, the one nearest the camera first. Crops are kept per tile and sown again only within 2 tiles of a change. A grove is sown whole, because its gate depends on the whole grove. The economy still ticks on the first frame of each second; stats, then workers and signs, then the army, the Deep and the shipyard follow on the next frames. A hitch finishes the leftover parts before the next tick.
  - **Graphics (2026-12-22).** The depth pre-pass **stays on**: switched off it saved about 2.8 ms, but the outline pass reads the normals it writes, and close up it drew ridge lines and speckled boxes all over the grass and darkened flowers and bushes (user, 14:40: "i have theese fragments when zooming in"). Trees switch to the middle version at 120 units, about zoom 50: the plan's 90 made the near trees coarse at zoom 20 and at the starting zoom 40, and 120 keeps those views on the near trees. Figures stop animating once the lens is past 200 units, the same distance at which their meshes already hide. The Shadows row says Crisp takes more graphics memory. Sharp stays the zoomed-out default until that choice is made.
  - **Saves and panels (2026-12-22).** Autosave takes the picture on one frame, packs on the next, and writes the JSON on a worker. A load, a manual save, or quitting waits for that write. Field owners are packed from an index built once. The storage panel builds its cells while it is closed, so selecting a warehouse on the 838-building town stays under 16 ms. The production screen and the save list keep their rows and pictures, and only the numbers move. Save pictures are resized with bilinear filtering. Version 6 and version 5 saves still load.
  - **Late game (2026-12-28; user: "even in a late game scenario players wont experience stuttering or lag").** 13 fixes with the same rules and numbers as before: sea routes and soldiers' ways are remembered until something is built, the once-a-second work goes over sorted lists, the autosave is packed by a worker, model scripts are compiled while loading, plants follow their ground one frame later, signs and animals only near the view. Whoever changes `terrain` in a running game does it with `World._turn()`. Measured with `python tests/speed.py`; the suite `speed` counts the work done. Numbers, causes and what is left: `plans/performance-late-game.md`. Escorts sail on along the way they have, with at most one long search a second among all ships (user, 2026-12-28: "add the escort fix"): fights come out about the same, but an escort is far behind its ship 8% of the time instead of 5%.

### 3.1 The Greek archipelago (built 2026-12-22)

**As built:** `scripts/archipelago.gd` makes the map, New game asks for it, `World.map` holds the choices and saves keep them.
- **New game** (game menu): Islands (new ones · as now · the first eight), a map number to type or roll, Shape, Map size, Island size, Fertile land, Variety. The eight hand-made islands are one of the choices ("The first eight"). Since 2026-12-23 it is a row of steps, see Home screen.
- **The map is square** (user, 2026-12-22: "it should be more of a square with big islands in a shape selectable from the creation"). **Shape** is how the large islands lie, Thera among them: Ring · Crescent (open to the east, Thera in the middle of the bow) · Star (Thera in the middle) · Chain (corner to corner) · Scattered · Center (user, 2026-12-22: "add a center option": all large ones close together in the middle, the others round them). The medium and small ones fill the sea between. The Jade isles have the east of the map, see 3.2. Medium is about 650 to 700 tiles a side.
- **Sizes** (user, same message: "large islands should be as big as thera", medium "between the current medium size and the old large size", small "between the current small size and the old medium"): large 7,000–8,600 buildable tiles, medium 1,900–3,000, small 700–1,200. These replace the numbers in the spec below. Lianhua and Yushan keep theirs (4,517 and 2,509).
- **Each island is made alone** on a small world on a thread: plan, shape, measure, resize until its buildable tiles fit its class, then checked (`IslandMaker.problems`: harbour, beach, fishery, mountain, plateau, town room). After 6 failed plans it takes a hand-made one. Then it is set into the sea.
- **Shapes:** highland, twin bays, crescent, long, gentle, fortress, rock. A plan can be drawn out (`stretch`), bent and frayed more than the hand-made ones. Thera is tile for tile the old one.
- **Clay** (user, 2026-12-22: "clay should not be on every island"): only clay islands have pits. Melos on the fixed map. On a new map the smaller island nearest to Thera has clay, the next nearest marble, and a few others clay too. Pits already standing elsewhere keep working and can be moved.
- **Flax** is a fertility: on the fixed map only Thera has it.
- **Kythera's fort** lies on the seaward side of Thera. The Jade isles follow in the east, across an ordinary stretch of sea.
- **Sandbox** ignores fertility. **Names** with what grows there stand over the islands from zoom 200 on (`scripts/isle_names.gd`).
- Measured in the running game: a new Medium map in about 10 s with 520 MB (the goals were 10 s and 500 MB); the most there can be, Large with Larger islands, 15 s and 700 MB. Frames far out take as long as on the fixed map.
- Numbers: `[islands]` in the rules sheet. If islands ever come out differently, raise `Archipelago.VERSION`: saves of the older ones are then refused.
- Tests: `test_archipelago` (5 maps with different choices; start, save, load, change of map). Picture: `--map seed,size,island size,fertile,variety,shape`.

**The spec it follows:**

User, 2026-12-22: "at least 20 different large islands, 15 medium sized islands and 15 small ones (for the greek side)", "a certain randomness but not too much", "settings to change this", "fertilities for tier 1 on the big islands like wheat, olives and flax, ores should be separate".

**Decided (user, 2026-12-22):**
- **Thera stays** as the hand-made home island, at its current size, and keeps its copper. "Home" in the tables below means Thera: grain, olives, flax and copper.
- **All the other islands are free to settle.** No island is held by pirates, so Skyros loses its pirates. 
- **The Jade isles stay** as they are for now. (They got others round them on 2026-12-23, see 3.2.)
- **Longer sailing:** the open sea between islands is wider than the minimum gap, so sailing out is a real trip.
- The **solver** agent plans the build first.
- **Map size sets the island count** (user, 2026-12-22). This replaces the "20 large, 15 medium, 15 small" above. Counts are on top of Thera:

  | Map size | Large | Medium | Small | Total |
  |---|---|---|---|---|
  | Small | 4 | 3 | 8 | 15 |
  | **Medium** | 4 | 6 | 10 | 20 |
  | Large | 6 | 5 | 10 | 21 |

- **Every fertility is on the map at least once**, on any map size: grain, olives, flax, grapes, wool, murex, copper, tin and marble. This replaces the guarantees below that call for "at least 4" or "at least 10".
- **The fixed map stays** (the 8 hand-made islands), as one of the choices of New game. Generated maps come only from New game.
- **The other open questions follow the plan's recommendations** (`plans/archipelago.md` 6.2): Thera in the western third, at its current size; old saves keep loading; island names and fertility icons on the sea when zoomed far out; a `home` index for later; Variety Low, Normal and High as recommended; sandbox ignores fertility.
- **Every large island is a main island** (user: "large islands should be all main islands in the finished game"): each has a good harbour bay and room for a full town, as Thera does. Crops: 2 of grain, olives and flax and sometimes one more (user: "not graind olvies and flax always, maybe 2 of the 3 and one other random sometimes").

**Today, for scale** (seed 42): Thera 7,803 buildable tiles · Naxos 3,705 · Kythos 1,130 · Melos 987 · Skyros 767 · Anafi 445. The map is 502 × 135 tiles and is made in about 1 s.

**Size classes.** "Buildable" means sand, grass and forest tiles: everywhere a building may stand. Every island also has some rock and cliffs (about 10–15% of its land), so limestone can be quarried everywhere.

| Class | Buildable tiles | Like today's | Shape |
|---|---|---|---|
| Home | Thera as it is (7,803) | Thera | hand-made |
| Large | 7,000–8,600, with at least 1,200 tiles of town room by the harbour bay | Thera | 1–3 bays, a plateau, often an upland, 0–2 rivers, mountains |
| Medium | 1,900–3,000 | between Melos and Naxos | 1–2 bays, a plateau or a knoll, sometimes a stream |
| Small | 700–1,200 | Skyros, Melos | 1 bay, mostly rock and cliffs round a small plain |

How many of each the map gets is set by Map size (the table under "Decided").

Measured on a stand-in map: the Greek side has 28,500 · 33,700 · 39,600 buildable tiles at Small · Medium · Large, against 14,800 today. The map is 919×259 · 985×284 · 1,037×304 tiles, against 502×135 today, with a median of 37–39 tiles of open water between coasts.

**Fertilities.** What grows depends on the class; ores never lie on the large islands.

| Class | Crops | Ores and specials |
|---|---|---|
| Home (Thera) | grain, olives and flax | copper |
| Large | 2 of grain, olives and flax (picked at random), and sometimes (about half) 1 more: the missing staple, grapes or wool | none |
| Medium | 1–2 from grapes, wool, olives, grain and flax (grapes and wool most often) | half of them: 1 of marble, copper or tin; otherwise murex |
| Small | 0–1 from grapes and wool | 1 of copper, tin or marble (sometimes 2); murex on some |

- **Flax becomes a fertility.** Clay too, see "As built".
- **Not fertilities:** limestone (poros) is quarried from any rock, because tier 2 needs it to move up and must never be locked. Wood grows in any forest, and fish live along any coast.
- **Guarantees, on every map size and every setting.** If a roll breaks one of these, it is rolled again and then repaired:
  - **every good for two players** (user, 2026-12-23: "at least enough islands so every player can have the one for each resource"): grain, olives, flax, grapes, wool, murex, clay, copper, tin and marble each on at least two Greek islands, and rice, mulberry, incense, lacquer, jade and tin on at least two Jade isles, so that two players can share the islands out and each has everything on his own. `Archipelago._for_two` deals the islands to two sides and gives a side what it lacks on its poorest island that is not large. Every new map has it, also for one player, since a friend may join later. Maps from before (maker 4 and older) and the first eight islands stay as they were: there clay is only on Melos, and Greek tin only on Kythos.
  - a marble island within a short sail of home, since tier 3 needs it (Thera has copper itself)
- **Ore islands lie away from home**, spread across the archipelago, so getting them means sailing out to them.

**Randomness.** Every new game (and every seed) differs, but only within these limits:

- Counts per class are fixed. Only the settings change them.
- Each island's size is drawn within its class's range.
- Its shape is a plan put together from pieces (bays, capes, cliffs, plateaus, peaks, rivers), with ranges set per class. Noise then roughens the outline, as with today's hand-made plans.
- Its fertilities come from the table above, and the guarantees are enforced.
- Positions are scattered with a minimum gap of open sea, so every island can be sailed round.
- Names are Greek island names (Paros, Andros, Ios, Sifnos ...), each used once.
- The same seed gives the same archipelago.

**New-game settings.** These are steps II and III of New game (see Home screen). They are saved with the game, not in `Settings`, because they belong to one map. Each row's numbers live in a new `[islands]` section of `data/gamerules.cfg`.

| Row | Choices | What it changes |
|---|---|---|
| Map | a random seed, typed or rolled | which archipelago |
| Map size | Small · **Medium** · Large | the island counts in the table above |
| Island size | Smaller · **Normal** · Larger | every class's buildable tiles × 0.75 · 1 · 1.3 |
| Fertile land | Scarce · **Normal** · Rich | the extra crop on a large island: never · about half · always (2 of the 3 staples in every case); crops only, not ores |
| Variety | Low · **Normal** · High | how far sizes and shapes vary: a third of the class ranges · the class ranges · 1.5× them; the guarantees hold at every level |

**What this touched:**
- `World.ISLANDS` and `IslandMaker.PLANS` become generated instead of hand-written.
- The map size goes into the save.
- Speed: measured at these sizes, the tile dictionaries can stay. The plan has three small fixes: a faster sea-route method, the sea graph on Godot's grid pathfinder, and compressed terrain in saves. Budgets: a new game in 10 s or less, 500 MB or less, routes 50 ms or less, the autosave 80 ms or less.
- The full plan is in `plans/archipelago.md`.
- The rest: the settle panel, the HUD island line, the hover cards, tests (`test_land`, `test_m7` and others) and screenshots at zoom 60, 160 and 320.

### 3.2 The Jade archipelago (built 2026-12-23)
User: "Create similar as for the Greek islands a set of islands that the map generator uses". Same machine as 3.1 (`scripts/archipelago.gd`, `_jobs_east`, `_plan_east`), same size classes, same settings.
- **Lianhua and Yushan stay** as they are on every map, as Thera does. Round them lie others that differ from game to game. How many follows Map size:

  | Map size | Large | Medium | Small | Total with the two |
  |---|---|---|---|---|
  | Small | 1 | 1 | 2 | 6 |
  | **Medium** | 2 | 2 | 4 | 10 |
  | Large | 3 | 3 | 5 | 13 |

- **What they are like** (`KINDS_EAST`), dealt out so that no kind comes twice before all have come:
  - **Large:** terraces (a great mountain, land climbing in steps, two rivers) · karst (a wet plain with limestone pillars) · spine (long, one ridge from end to end) · horseshoe (hills round a deep bay).
  - **Medium:** lowland (flat rice land) · volcano (a cone with a crater) · neck (two halves joined by a low strip) · karst.
  - **Small:** pillars (rock teeth round one beach) · sands (flat, long beaches) · islet (a table of rock with a hill).
- **What grows there:** large 2 of rice, incense and mulberry, sometimes one more (the third, or lacquer), no ores. Medium 1 or 2 crops, half of them jade or tin too. Small always jade or tin, half of them incense or lacquer too. Lianhua and Yushan together have everything, so nothing can be missing.
- **Where they lie:** scattered over the east of the map, with as much of its width as they need. The chosen Shape is for the Greek side.
- **Saves** of older maps (`Archipelago.OLDER`) keep their islands: those maps still come out tile for tile. `test_archipelago` checks it.
- Numbers: `jade_large`, `jade_medium`, `jade_small` in `[islands]` of the rules sheet; the other rows there hold for both sides. The fixed map ("The first eight") is unchanged.

## 4. Building

- **Footprints on squares:**

| Size | Tiles | Shape | Buildings |
|---|---|---|---|
| Small | 4 | 2×2 | houses, workshops, farmhouses |
| Harbour | 14 | 4×3 and a pier of 2 | the harbour, the only building that is not a plain rectangle |
| Medium | 6 | 3×2 | agora, shipwright, architects, smelter, foundry, barracks |
| Big | 8 | 4×2 | temple, bathhouse, gymnasium |
| Orchard patch | 2 | 2×1 | olive and vine patches, pastures, the watchtower |
| Field | 1 | 1 | fields and roads |

- **Every building is a full rectangle** (user, 2026-12-18: "no odd numbers"), so there are no 5-tile shapes. Fields and roads are single tiles. The harbour with its pier is the one exception.
- New models fit their plot by themselves. Older ones, laid out before the square tiles, are squeezed onto their rectangle when built (`Models.building`), so nothing sticks into a neighbour's tiles.
- A fishery has its front row of two tiles on the water.
- All buildings rotate in 90° steps (R) and can be mirrored (F), which swaps left and right.
- **While placing**, every tile within 9 of the mouse gets an outline so the grid shows. Built-on tiles are outlined red-brown, roads gold, and water, rock and rivers dark grey.
- Build-menu buttons show only the building's icon (the product badge in the corner was removed 2026-12-18). The round badges over workplaces only show while Alt is held.
- Goods icons are detailed pixel pictures that fill their square (see **Hand-drawn icons** in section 10).
- **Modules (Anno-style):** farms, orchards, vineyards, flax, pastures and lumberjacks need area tiles around them, placed by the player within 6 tiles. Production speed = share of the tiles they want. Grain and flax fields are 1 tile; orchards, vineyards and pastures are 2-tile patches. Lumberjacks count natural forest and planted trees and want 24 tiles. Area tiles are not shared: each producer works the nearest matching tiles not already worked by an older producer of the same kind, and they free up when that one is demolished. The tiles a producer works are shaded inside its radius when it is selected or being placed. After placing a producer the tool switches to its fields.
- Buildings can stand anywhere on free land; roads are optional (later they speed up marching squads). Production buildings need workers from the island's houses.
- **Roads** are laid by clicking a start and an end (dirt path 10 gold, stone road 10 gold + 1 poros per tile; user, 2026-12-22).
- A new game starts with 5000 gold (2026-12-18).
  - The route finds its own way: around buildings, water and mountains, over rivers on a bridge, preferring gentle slopes and existing roads.
  - A preview shows the route and its price. The next leg starts where the last one ended. Esc or right-click stops.
  - Roads are **curves, not rows of tiles**: each is drawn as one winding line through the middles of its tiles, with junctions flowing into each other and an uneven verge. Stone roads are laid with the same pale slabs as the yards (`slab_at`, 2026-12-22); dirt paths are trodden pale in the middle. Dead ends turn toward the building they serve.
- Each house has a **service radius** for markets, shrines and similar buildings.

## 5. Economy

### 5.1 Greek tiers (5)
Tiers 1 to 3 are the three classes of Sparta: **Helots, Perioikoi, Spartiates** (user, 2026-12-20). Tier names keep their capital letter mid-sentence.

| Tier | Needs | Unlocks |
|---|---|---|
| 1. Helots | fish | fishery, lumberjack, farms, roads |
| 2. Perioikoi | fish, bread, wool clothing (later: wine, pottery) | mill, bakery, weaver (they need tier-2 workers) |
| 3. Spartiates | olive oil, bronze tools, theatre | hoplites, trade routes, agora |
| 4. Merchants & philosophers | papyrus, perfume, glassware, gymnasium, **silk** | triremes, library, eastern expeditions |
| 5. Aristocrats | purple cloth, marble statues, silver, festivals, **spices, jade** | wonders, elite troops, great temples |

**As built (tiers 1-3 rework):**

| Tier | Needs | Bonus (not needed to move up) | Next tier costs |
|---|---|---|---|
| 1 Helots | fish, olives, temple in reach | – | wood |
| 2 Perioikoi | bread, linen chitons | statues, agora in reach (+2 residents, +15% taxes) | wood + poros stone |
| 3 Spartiates | bread, chitons, wine, olive oil, bathhouse and gymnasium in reach | agora in reach (+2 residents, +15% taxes), architects' guild in reach (+2 residents) | poros + copper tools |

Tiers 4-5 are unchanged and will be reworked later.

- **Public buildings** (temple, agora, bathhouse, gymnasium, architects' guild) serve every house within 12 tiles on the same island.
- **Building materials:** wood (tier 1), poros stone (tier 2: limestone quarry → stonemason), copper tools (tier 3: wood → charcoal burner → charcoal; copper mine → ore; smelter: ore + charcoal → copper; toolsmith: copper + wood → tools), diagrammata (tier 3: architects' guild, for public buildings: goat farm → hides → parchment maker → parchment → architects).
- **Cloth and ships:** flax field → linen weaver → linen → tailor (chitons) or sailmaker (sails). The shipwright (Naupegeion) builds triremes from gold, wood and sails.

**Planned:**
- **Postponed:** fires that break out in houses and spread, and a **fire watch** in reach that puts them out.

Resources per island: **Thera** grain, olives, copper · **Naxos** wool, grapes, marble · **Kythos** tin, murex. Mines and quarries must stand next to rock: a mountain, or the foot of an inland cliff; mines only on their marked spots (see Mine spots). Placing a quarry or mine **snaps** it to the best spot against the rock (within a tile of the mouse) and turns its cut face or tunnel heap to the rock. A cliff behind a quarry shows freshly cut stone with blocks at its foot.

### 5.2 Jade-isle tiers (3)
**The new start** (user, 2026-12-22): the whole plan is in `plans/jade-isles.md`. Built so far is everything that works with the models and icons there are (user: "start building everything where nothing new like models have to be created"). The bamboo workshop followed the same day. Then (user: "create the workplaces that I planned but don't exist yet") rammed earth, the Hall of Shennong, the wrestling ring, fort, war workshop with its machines, mirror maker and pearl fishery. The junk came last (section on ships).

| Tier | Needs | Unlocks |
|---|---|---|
| 1. Nong (farmers) | rice, salt, incense | paddy, salt works, bamboo cutter and workshop, incense garden and maker, earth pit, rammer's yard; from 300 people the Hall of Shennong |
| 2. Gong (craftsmen) | tier 1's needs, silk, porcelain, shrine, wrestling ring | silk chain, porcelain kiln, shrine, wrestling ring, fort, war workshop, tin mine, foundry, shipyard, stone road |
| 3. Shi (scholars and gentry) | silk, jade, lacquerware, bronze mirrors, pearls, **Greek wine**, **Greek olive oil** | jade mine and carver, lacquer plantation and workshop, mirror maker, pearl fishery |

- **Names** (user, 2026-12-22: "use the classic classes"): Nong, Gong and Shi, the classes of old China, as the Greek tiers carry the words of their time. Older parts of this document still say rice farmers, artisans and nobles.
- Two Jade isles in the east: **Lianhua** (rice, mulberry, incense, tin) and **Yushan** (rice, lacquer, jade, tin). New maps have more, see 3.2.
- **Each side of the sea makes its own way:** `Economy.reached` for the Greek islands, `reached_east` for the Jade isles. Greek Spartiates unlock nothing in the east.
- Tiers are 11-13 internally. Buildings belong to the Greek islands, the Jade isles, or both (roads, harbour, warehouse, shipwright, tin mine, foundry). `unlock_east` and `worker_tier_east` in the rules sheet say where a shared one differs in the east. A building's worker level maps to the local society.
- **No fish and no clay in the east** (user): fishery and clay pit are Greek only.
- **Bamboo poles are the building material** (user: "add a building that converts raw bamboo to a building material the bamboo should be only a good on its own"). Bamboo cutter → raw bamboo → bamboo workshop → poles, one to one. What costs wood in the west costs as many poles there (`World.cost_of`), and nothing is built of raw bamboo: it is only used up by the workshop, the porcelain kiln and the lacquer workshop. Cutter, groves and workshop cost gold only, so nobody gets stuck. A new harbour in the east brings 30 poles (`colony_poles`) for the first houses; the ship needs 10 wood or 10 poles to found it.
- **No woodcutter in the east** (user, 2026-12-23: "yes remove the woodcutter and allow 10 poles"): nothing there needs wood. Those in older saves go on working and can be moved. A pinned woodcutter stands for the bamboo cutter there.
- **Bamboo workshop** (`grown/bambooworks.gd`, the first eastern model in the new style): green canes in a stack at the left front, a long bed of embers with canes turning from green to gold over it, a tall rack of finished poles tied with red cord, a shed of woven bamboo under a reed roof with the splitting bench.
- **From the Greek islands by ship:** clay for porcelain, copper for bronze, wine and oil for nobles.
- **Rammed earth is the second building material**, as poros is in the west: earth pit → loam, + bamboo → rammer's yard → rammed earth. Moving a house up to tier 2 takes 2, a tile of stone road 1, porcelain kiln, foundry, wrestling ring and mirror maker 4, shrine and war workshop 6, the fort 12. `cost_east` in the rules sheet is what a shared building costs there, where more than the wood differs.
- **Hall of Shennong:** `unlock_people = 300` rice farmers living on all Jade isles at once; once reached it stays unlocked and is saved (`Economy.most`). Rice paddies, incense gardens, mulberry farms and lacquer plantations within 12 tiles work 25% faster (`boost`), as far as the hall has its 10 people. Two halls don't add up.
- Chains:
  - paddy + paddy fields → **rice**
  - coast salt works → **salt**
  - incense garden + herb beds → herbs → incense maker → **incense**
  - mulberry farm + bushes → leaves → silkworm house → cocoons → silk weaver → **silk**
  - Greek clay + bamboo → porcelain kiln → **porcelain** (`ceramics` in the files)
  - tin mine (rock) + Greek copper → foundry → **bronze**
  - lacquer plantation + trees → lacquer + bamboo → lacquer workshop → **lacquerware**
  - bronze → mirror maker → **bronze mirrors**; pearl fishery (any eastern coast) → **pearls**
  - jade mine (rock) → jade carver → **jade**
- **Old saves:** eastern fisheries and clay pits are taken away and paid back in full, the bamboo in store becomes poles, and every eastern harbour of the player has at least 30 of them (`SaveGame.settle_east`).
- The Greek gods don't act in the east.
- **The Greek islands got the same care** (2026-12-22; user: "improve the amount of detail to the greek islands as well", "i am missing animals on the main island"), in `scripts/wild_west.gd` and `scripts/wild_things.gd`:
  - **Stone** by island (`WildWest.stone`): limestone with thin beds, rust and lichen; whiter and veined where marble is found; black, red and pale layers with dark sand on Kythos and a few small islands.
  - **Plants:** lavender, rockrose, asphodel, poppies, thistles, acanthus, capers on the cliffs, sea daffodils; fig, Judas tree, date palm and tamarisk; daisies in the grass when one looks closely.
  - **Things:** remains of old temples, driftwood, wrecks, pebbles, sea grass and shells on the beaches.
  - **Animals:** wild goats, hares, boars, tortoises, storks, gulls, an eagle over each large island's summit, dolphins off the coast.
- **Ore veins** (user, 2026-12-22: "add vains for the ores on islands"): the rock of an island shows what is in it. Copper is green and blue in a rusty halo, tin dark with a metal glint, marble white, jade green (`vein()` in `shaders/stone.gdshaderinc`, `Wild.stone_code`). Where there are several, each keeps to its own part of the island. Lumps of marble lie at the foot of the rocks.
- **Mine spots** (user, 2026-12-22: "add spots for mines on the islands, so the mines cannot go anywhere except for limestone and marble"): copper, tin and jade mines stand only on fixed spots, 5 of each ore on a large island, 3 on a medium and 2 on a small one (`mine_spots` in the rules sheet; fewer where there is no room). Limestone and marble quarries still go to any rock. A spot shows as a small trial shaft with a red rag and lumps of its ore; it lies against rock, open to the front, with a way there from the bay. With a mine in hand the free spots of the island light up and the mine jumps to the nearest within 6 tiles; the card counts them. They follow from the map (`World.find_mine_spots`), so saves don't hold them, and mines from before stay where they are. An island without spots of an ore (sandbox, where all land has everything) takes its mines at any rock.
- **Mine signs** (user, 2026-12-22: "add a icon so it is easy to see the mines"): a round sign with its ore in an orange ring floats over every free mine spot. It goes when something is built there (`signs.gd`). Zooming out, the signs fade away from 200 to 240, just as the islands' names with their resources come in (user, 2026-12-23: "hide ore signs when zooming out at the point where the island resources show").
- **Calm shores** (user, 2026-12-22: "beaches get built too swirly"): `IslandMaker._calm` draws the coasts out into long easy lines, without hooks, spits and slits. Saves from before keep their old shores (`World.coast` 1, map maker 2).
- **The land** (2026-12-22; user: "start building the map design for asian islands, they should have asian fauna and flora as well as stone and beach adapted"). East of `Land.east_x`, a line drawn through the Deep, everything natural is different; heights, tiles and building rules are the same, so old saves only look different.
  - **Stone:** blue-grey karst with upright ribs, dark wet and rusty streaks and moss (`karst()` in `shaders/stone.gdshaderinc`). The planned towers and the sea stacks are pillars with round heads and crooked pines on them (`Rocks.KARST`), boulders are round and mossy.
  - **Beach:** pale silver sand, drifts of dark round shingle, shells, fan palms; the sea is a shade greener.
  - **Plants** (`scripts/wild_east.gd`, `scripts/trees.gd`): bamboo groves, camphor, cedar, cloud pine, maple, ginkgo, plum, willow, fan palm; ferns, silver grass, azaleas, iris, lotus on the rivers. An island with jade is highland (pines, cedars, maples), the others lowland (camphor, bamboo).
  - **Animals** (`scripts/fauna.gd`, both sides of the sea): red-crowned cranes by the water, pandas in the bamboo, sika deer, golden monkeys on the highland, golden pheasants, turtles on the beaches, egrets in flight. Only to look at. They keep three tiles' distance from buildings, stand still while the game is paused, and only those near the camera exist.

**Numbers on the Greek scale** (2026-12-22; shipped goods count as there, their cost in the west is not in it). `tests/test_balance.gd` keeps them:

| Well-supplied town | Net gold / min | With something wrong |
|---|---|---|
| 34 farmers' houses (306 people), 3 paddies, 2 salt works, 1 incense chain, bamboo cutter and workshop | +61 | no salt: +12, 2 paddies too many: +11 |
| 24 artisans' and 29 farmers' houses | +578 | no silk: +456 |
| 24 nobles', 10 artisans' and 26 farmers' houses | +1,203 | no lacquerware: +1,059 |

One producer supplies: paddy 13 houses, salt works 26, incense maker 40, silk weaver 40, porcelain kiln 33, jade carver 30, lacquer workshop, mirror maker and pearl fishery 37.

**Planned:** Greek tiers 4-5 want eastern goods (silk, ceramics, incense); eastern spirits or ancestors in place of gods.

### 5.3 Production chains (first draft)
**West**
- grain → mill → bakery → **bread**
- grapes → winepress → **wine** (shipped in amphorae)
- olives → olive press → **olive oil**
  - **Olive fields:** rich dark worked soil (clods, faint furrows, pebbles, straw) with old olive trees in rows. Each tree has a twisted trunk splitting into limbs, branches out to clumps of narrow silver-green leaves, and a few olives.
  - Fields are ringed by dry-stone walls: rough, pointed, uneven rocks heaped without mortar, the odd stone standing on end, with moss, lichen and grass at the foot. Neighbouring fields share one wall, and a plank gate between two rough standing stones faces the farm.
  - Fields, area modules and buildings all follow the slope of the land.
- **Design every building from its job.** List what the trade needs to get its work done, lay those workspaces out first, and let them decide what is built. **Never half house, half workstations** (user, 2026-12-22: "dont make them be half part of houses and half of workstations, i want them to be random but matching the production"; for every model from then on): the arrangement is irregular, different for each building and comes from the production; a trade that needs no house gets none. For example, a sailmaker needs a long table to lay out and sew canvas, a bucket of paint or dye, and an open roof to work under. Each layout is unique to its building, never the shared homestead plan, and it fills every tile of the footprint: the buildings stay ordinary rectangles, placed to use the whole plot, with no centred box.
- **Every building has the new harbour's level of detail, but its own form.** The harbour and the tier 1 buildings are the benchmark for detail, not a template. Each building must say what it is at a glance. Looks follow `references/grape-farm.jpg`, `farm-wheat.jpg`, `warehouse.jpg`, `warehouse1.jpg` and `bakery.jpg`: two-storey houses with a stone ground floor and coloured plaster above, outside stairs, balconies and awnings, tall stone chimneys, arched doors, and courtyard wings.
- **Grain fields** match the olive field's ground: rich, plowed brown soil with pebbles and stone chips. Loose field stones lie along the outer edges, with no wall. Ripe wheat is sown in rows from tip to tip of each tile, each stalk with a nodding bearded ear.
- **Workplaces without a harbour or warehouse within 12 tiles** stop once they hold 5 goods. Placing one there shows a warning, and an idle worker stands at its spot.
  - The looks of the harbour and of all tier 1 and tier 2 buildings are in section 10, **Building forms**. The forms below are the older models that still stand in the game.
  - **Grape farm:** a tall two-storey stone farmhouse with quoins, a steep mossy roof and a chimney, a long low wing with a plank awning, an arched door under a vine, vine rows on wires, a treading vat, crates of grapes and barrels.
  - **Fishery:** its back row stands on the shore, its front row on the water. Placing it snaps it (within two tiles of the mouse) to the nearest spot and turn where exactly its two front tiles are on the sea. Carriers collect from its shore side.
  - **The Jade isles** (2026-12-22; user, 2026-12-22: "tier 1 more thatch and simple. tier 2 more nice with the greenish roofs and a richer look overall"; shared pieces in `scripts/grown_east.gd`, each layout at the top of its file in `scripts/models/grown/`). None is half house, half work:
    - Tier 1, straw, mud and bamboo: rice farm (water steps down through the plot, the store on legs in it), salt works (a ring of pans round a tower of brushwood), bamboo cutter (a clearing in living bamboo), bamboo workshop, incense garden (beds in a ring round an open drying house), incense maker (red and yellow fans between two small roofs).
    - Tier 2, green glazed roofs and red posts: mulberry farm (a covered walk through the trees), silkworm house (one tall louvred house with the work hung round it), silk weaver (a court with silk across it, the loom tower at its corner), porcelain kiln (a dragon kiln climbing across the plot), shrine (a pagoda with a gate and a bell).
    - Later workplaces: earth pit (a small theatre cut into the hill), rammer's yard (a striped wall growing through the plot), Hall of Shennong (straw on red posts, with the winnowing fan, the three-tube seed drill and the horse with a breast strap), wrestling ring, fort (towers of different height round a drill ground), war workshop (a trebuchet going up between two wings), mirror maker (the work goes round a furnace under a pointed roof), pearl fishery (a pavilion on legs over the waterline, raft and diver).
    - Fields (`scripts/grown_crops.gd`, `scripts/crops.gd`): paddies as one sheet of water inside an earth bank, dense bamboo groves, herb beds in one colour a tile, lacquer trees with cut and tapped trunks, mulberry bushes with leaf baskets.
    - Houses have four looks in each of the two tiers. The nobles' house and the jade and lacquer buildings of tier 3 are still the older models: a rendered cottage with red posts, lattice windows and upturned tiled eaves.
  - On the older models every rendered wall (houses, civic buildings, furnaces) gets the damp foot, flaked patches, cracks, eave stain and moss; every gable roof gets antefixes, beam ends, a round ridge, moss and odd tiles. Stone walls get moss at the foot.
  - Yards show the work of the trade: a few clear work places with open ground between them, not every corner filled (user, 2026-12-22: "too cramped with things").
- sheep → weaver → **wool clothing**
- clay pit → potter → **pottery / amphorae**
- copper + **tin** → foundry → **bronze** → tools / weapons / armour
- murex → dye works → **purple cloth**
- marble quarry → sculptor → **statues**
- silver mine → mint → **coins**

**East**
- paddy → **rice**; rice → brewery → **rice wine**
- mulberry → silkworm house → silk weaver → **silk**
- clay + kiln → **ceramics**
- bamboo → paper mill → **paper**
- lacquer tree + wood → workshop → **lacquerware**
- jade mine → carver → **jade**
- incense garden → **incense**; pepper/cinnamon → **spices**

### 5.4 Money
Houses pay taxes when their needs are met. Buildings and troops cost upkeep. A satisfied tier can be upgraded; a starving one shrinks and riots.

**As built in M2**
- Buildings cost gold + **wood** (from lumberjacks next to forest).
- Houses (Greek and Eastern) cost nothing to place.
- A house has base residents, plus a bonus for each need that is supplied. Taxes are paid per resident; the first tier of each society pays double its old rate (1.2 and 1.4 gold per resident per minute).
- The second tier still wants the first tier's goods (Greek: fish and olives; Eastern: rice, salt and incense), with the same resident bonus, so a house that moves up keeps its people and pays more, never less.
- How well a good is supplied changes gradually: when it runs out, or when it arrives, the need takes a minute to go from unmet to met (or back), so residents and taxes don't jump.
- A new house costs 2 wood, in the east 2 bamboo (free in sandbox).
- Wood (bamboo in the east) costs rise with the tier: tier 2 workplaces cost twice the wood they did, tier 3 workplaces 2.5 times, and the later civic buildings (agora, bathhouse, gymnasium, architects, shipwright) 10-18 wood.
- Residents are the workforce of their tier. Production slows when there aren't enough of them, so upgrading every house leaves the tier-1 jobs empty. The "Upgrades on/off" switch controls this.
- One shared island storage (50 per good, +50 per harbour). Warehouses add none, they only send carriers (user, 2026-12-20). Anything over the limit stays, but no more comes in.
- **Carriers (Anno-style):** workplaces keep what they make, up to 5 of each good (`Economy.HOLD`), then stop ("Waiting for a carrier").
  - Harbours (3 carriers) and inland warehouses (2 carriers) send carriers to the workplaces within 12 tiles, fullest first. A carrier walks there, takes up to 4 goods and carries them home into storage.
  - Walking is quicker on roads (0.3 s per tile) than over meadow (0.7 s), and slow through forest, rivers, mountains and other buildings.
  - A workplace with no harbour or warehouse in reach says so and fills up.
  - Inputs for workshops still come straight from storage. Wagons come later.
- **Harbour** (the main dock): where ships dock and trade. Its look is in section 10; how it finds its place in the water is under **The harbour stands half in the water** there.
- **Warehouse** (inland, 4 tiles, 150 gold + 4 wood): for collecting goods far from the coast.

## 6. Trade

**As built:** routes have 2-4 harbour stops, visited in order. Every stop has its own plan of what is unloaded and loaded there (see "The trading screen" below). Game speed: pause (Space), 1×, 2×, 4×. Autosave every 5 real minutes of play (a setting) to a separate file; F9 loads whichever save is newest.

**Routes you can read (2026-12-22)**
- **On the sea:** from zoom 85 on, and at any zoom while the trading screen is open, every stretch between two harbours is a line with the goods that go along it, there above the line and back below. The picked ship's route is gold, one with a problem red (`scripts/lanes.gd`).
- **Harbours don't warn of missing goods** (user, 2026-12-23: "harbours show problems, when the population is missing a good, remove that"). What an island lacks is in the production ledger, the storage, the houses' needs and the tips of the trading screen (`scripts/supply.gd`); a workshop without its ingredients still has its own red !.
- **Worth trading:** under the ships on the trading screen, up to 5 goods one island has too much of and another lacks. A click plans it for a ship that calls at both or has no route.
- **Several ships on one route:** "+ Ship". They share stops and plans, so a change counts for all.
- **No buying or selling yet** (user, 2026-12-22: "no buying yet"): Kythera and other peoples do not trade for now.

- **Trade routes:** ships loop between your own harbours with load/unload rules.
- **AI traders and rival cities:** buy and sell at prices that rise and fall with supply.
- **East–west route:** long and profitable.

**Ship control (2026-12-17)**
- **Right-click to sail.** With one of your ships selected, right-click the sea and it sails to exactly that spot; right-click a harbour and it ties up at the quay. The order replaces its route and any escort, and it anchors on arrival until it gets a new order or **Resume route**. **Drop anchor** stops it where it is. With a building tool in hand, right-click still cancels the tool.
- **Free movement.** Ships are not tied to tile centres. A route is found over the sea tiles and then pulled straight wherever open water allows, keeping a little room off the coast. Ships stop on the exact spot, easing in over the last stretch. Trade routes, chases and escorts all use the same routing.
- **Several ships** (user, 2026-12-20): drag a box with the left button over ships to select them; touching a ship is enough, Shift adds more, pirates are never picked, and soldiers in the box go first. Right-click sends them all, spread out round the spot. The panel, its route and its buttons are about the first ship; if it sinks, the next takes its place. Screenshot: `--fleet`.
- **On the water:** each selected ship has a gold ring, its course is dotted across the water, and a pulsing terracotta ring marks a right-click destination. Enemy ships get a red ring.
- **Ship panel** (user, 2026-12-21: "more intuitive with only necessairy things"): picture, name, what it is doing, the hold, its route on one line, and the orders that make sense right now. The hull shows only once it is damaged; speed, attack and what the kind is for are on the card of the picture. The route line opens the trading screen; only a warship's patrol still folds out of it.
- **Saved:** the free position, the order and the name. `tests/test_ships.gd` checks the routing, exact arrival, anchoring and the save.

**As built in M3**
- Three islands: **Thera** (home, grows grain), **Naxos** (grows wool), **Kythos** (small, no crops). Storage, workers and needs are per island; building wood comes from the island you build on. Gold is shared.
- Harbours must be at the coast and cost only gold, so a new island can be started and then supplied by ship.
- Ships (300 gold + 12 wood) are built at a harbour. A route has 2 stops (A, B); each good is set to "A to B", "B to A" or not carried. 40 cargo, 2 s loading per stop. Ships only use water connected to the open sea.
- Save/load: F5 writes the quick save (`user://save.json`), F9 loads the newest save; the game menu keeps as many more as wanted (`user://saves/`, named by date). A save is two lines: a head (place, people, gold, tier, time played, a small JPG) that the list reads, then the game. Saves from before there were heads are one line and still load. Saves from before the new islands (version 4 and older) can't be loaded: their buildings would stand in the sea or on a cliff.

### 6.x Ship holds, Anno style (2026-12-17)
- A hold is made of **slots of 40** (user, 2026-12-21: "ships should be able to take 40 cargo aboard"; before that 20). A trireme carries 120, a gaulos 240, a war trireme 40. A good takes as many slots as it needs (50 fish = 2 slots), and a squad of soldiers takes one slot. The number is `slot` under `[ships]` in the rules sheet.

| Ship | Slots | Hull | Speed | Cost | Unlock |
|---|---|---|---|---|---|
| Trireme | 3 | | | | |
| Gaulos (round merchant ship) | 6 | 160 | 0.85 | 600 gold, 16 wood, 8 sails, 2 tools | tier 3 |
| Junk (Jade isles only) | 8 | 180 | 0.8 | 700 gold, 24 poles | eastern tier 2 |
| War trireme | 1 | | | | |

- **A heavy load slows a ship** (user, 2026-12-25: "ships should become slower when loaded too much"): up to half its hold it sails at full speed, from there on slower and slower, a full one at 65% (`light` and `full_speed` under `[ships]`). Goods count by amount, a squad as a full slot, so a war trireme with soldiers aboard is slow. The Telchines' ships aren't slowed. The ship's panel shows its speed in percent, and it lies deeper in the water.
- **Building ships takes time** (user, 2026-12-21: "this should not be instant"; `scripts/shipyard.gd`):
  - **Each side builds its own ships** (2026-12-22): a shipwright on the Jade isles builds only the junk, one on the Greek islands everything else. Ships sail and trade everywhere.
  - **What ships look like** (user, 2026-12-24: "i want ships to get new models, they should be nicely detailed. showing for example on their model if troops are on board and they should be bigger so they are easily visible"): about 6 units long, twice as long as before (`scripts/ship_models.gd`, the Telchines' own is `models/telchines_ship.gd`). `scripts/ship_view.gd` shows what a ship is doing: under way the sail is set and braced so that one sees it, the oars row and there is white water; at anchor the sail is rolled up. On deck lies what it carries, a pile for every slot of a good; a squad aboard is three of its men with their shields on the rail, a machine is under a cloth. Stripes, sail and pennant have the player's colour. Beside a pier it lies a little further out than its tile, so that its bow stays clear of the quay (looks only).
  - A trireme takes 1:30, a war trireme 2:30, a gaulos 3:00, a junk 3:30 with all 20 workers; with half of them twice as long, with none nothing moves, and the yard gets its red !. The times are under `[ships]` in the rules sheet.
  - An order is paid at once. A yard takes up to four and works them off one after the other. Its panel shows the ship on the slip with its time, and those that wait; ✕ takes one back and the whole price with it, and so does pulling the yard down.
  - **Work and queue** (2026-12-23): shipwright, barracks, fort and war workshop show alike what they make: a well with picture, name, time and bar for what is in work, and under the heading "Queue" a row of small numbered pictures for what waits. A click on one takes it out and pays its whole price back (`SelectionPanel._in_work`, `_waiting`, `Army.cancel`).
  - **No ship is walled in** (2026-12-23): a quay or pier built where a ship lies moves the ship to open water beside it (`Fleet.free_ships`, asked after loading and whenever something was built). Ships go round the other player's harbours too. `tests/test_queues.gd`.
  - The ship grows on the slip: keel, ribs, planks, deck and mast (`scripts/slip.gd`, laid at `Slip.AT` in the shipwright's model, so a new model of the yard has to leave room there). An empty slip means nothing is ordered.
  - A finished ship lies in the water by the yard, the news line says so, and V goes to it. Orders are saved and move with the building. In sandbox a ship is there at once.
  - `tests/test_shipyard.gd`. Screenshot: `--show shipwright --slip 0.6 [--bare]`.
- **Loading by hand** (user, 2026-12-21: "make it easier to use the storage panel for transfering goods to the ships"): the storage panel is where ships are loaded. It opens by itself when a selected ship lies at one of your quays, or when you click the harbour it lies at, and closes when the ship sails.
  - The ship's hold stands on top, the goods of the island below, only those that can go aboard. Click a good to load it, a slot to unload it. A click moves 5, 20, 40 (a slot) or all; **Unload all** empties the hold.
  - Several ships at the quay stand side by side to pick from. Opened with I, the panel is the storage as ever, with the ships' names to click.
  - The hold is shown in one place only: here while loading, otherwise in the ship's panel. Closed by hand it stays closed, and the ship's panel gets a button to open it again.
  - A ship that only calls at a harbour on its route is left alone: routes load and unload by themselves.
- **The trading screen** (user, 2026-12-22: "the storage should display the products and the player can choose to load and unload them at this place, if multiple stops are planned, the player can plan each stop with its own in and out", "in a separate trading view"; `scripts/trade_screen.gd`): T, its button in the bottom bar, or the route line in a ship's panel.
  - Left the trading ships, with what is wrong with their route in red. Right the route of the picked one: its harbours in order, each with small pictures of what comes ashore (↓) and goes aboard (↑). Harbours are picked from a list, nothing is clicked in the world.
  - For the picked harbour: what lies in storage there (a click loads a slot, 40, another click one more), **Unload here** (all of a good or a part) and **Load here** (an amount, and how much the island always **keeps**), in steps of 5. Goods that only pass by stand there to be unloaded with a click. The bar shows how full the hold is when the ship leaves; what doesn't fit is red.
  - With two stops, what is loaded at one is unloaded at the other without being told. With more, the player says where.
  - At a stop: first ashore, then aboard. A ship doesn't wait for a full load. What finds no room ashore stays aboard, is not loaded a second time, and is reported.
  - A new route waits for **Set sail**. Changes to one that is under way count from the next harbour on. **Pause** anchors the ship, **Clear route** asks first.
  - Old saves: "all there is" became whole slots, shared among the goods loaded at the same stop, and nothing is kept back.
  - The plan is in `Ship.plans`, `Ship.forecast` works out the hold along the way, `Economy.trade` carries it out. `tests/test_trading.gd`. Screenshot: `--trade [stop]`.
  - Not built: several ships sharing one route, and suggestions of what is worth trading (`tasks/trading/TASK.md`).
  - `tests/test_loading.gd` plays through it. Screenshot: `--quay [number of ships]`.

### 6.6 Buying and selling with others (user, 2026-12-24: "work on the trading"; plan: `plans/trading.md`)
- **A place of others is a stop on a route** like a harbour of one's own (`scripts/market.gd`): what the ship unloads there is sold, what it loads is bought. The trading screen shows what is for sale and what they buy, with prices, and what one visit brings. A click on something they buy plans it at both ends.
- **Fair price** of a good: twice what its makers cost in upkeep, all that goes into it included (`Market.fair`). Numbers: [trade] and [kythera] in the rules sheet.
- **Kythera** sells armour and copper and buys food, wine, oil, clothes and pottery. It pays 60% of the fair price when it has none, half of that when it is full, and charges 140% and more. So a surplus pays, but no town lives off it, and the other player is always the better partner. Its store (40 of each) is one for both players; the host's computer keeps it.
- **Friends:** 12,000 gold traded with Kythera makes prices a tenth better and lets one hire **Spartans** (the ship at the pier, a button in its panel): stronger than hoplites, 5,000 gold, the next squad after 10 minutes. No people of ours serve in them.
- **The other player's harbours** open when both click "Open trade" (top left). **Your market** (trading screen) says for each good: sell all over so much, buy up to so much, the price from 50% to 200% of the fair one. The other sees only that, never the storage.
- **The owner's computer settles a visit** (`Market.settle`): goods and gold change hands there in one go, then the visitor is told. If the line is cut, what was not answered did not happen. Ships sail past places that are shut.
- **War comes with a warning** of 2 minutes (`war_warning`), so that traders can get away; harbours close at once. In sandbox everything is free, trade too.

## 7. Gods (grounded mythology)

> **Parked (user, 2026-12-21: "remove the gods favors for now").** `Economy.GODS_ON = false`: the gods never wake, temples take no offerings and are only the houses' need, and nothing is faster, slower or taxed differently; no favour shows in the HUD, panels or cards. To bring it back, set `GODS_ON` to true and give the temple its old text in `data/texts.json` ("You dedicate it to a god, who wants offerings and helps you in return."). The rules below describe it switched on.

- **Favour** per god comes from temples and offerings (goods).
- Example blessings: **Poseidon** calm seas and faster ships · **Demeter** bigger harvests · **Athena** faster research and upgrades · **Ares** battle morale · **Hermes** better prices · **Hephaestus** faster foundries.
- **Neglect** leads to disasters: storms, plague, failed harvests, fires.
- **Oracle of Delphi:** prophecies act as quests with rewards.
- **Rare mythic events:** the Kraken on the Deep, the Minotaur's island, a Cyclops guarding a quarry. Each is a boss encounter, not a recruitable unit.
- **East (Open):** a parallel system, e.g. the Dragon King of the sea (Longwang), ancestor shrines and harvest spirits.
- **Heroes** are human: named commanders with traits and abilities who lead armies.

**As built in M6**
- Gods wake up the first time a tier-3 house (Spartiates) exists. Favour starts at 50, falls by 2 per minute, and rises by 2 for each offering (one every 20 s per supplied temple).
- A temple is dedicated to one god (Demeter: bread, Poseidon: fish, Athena: olive oil, Hephaestus: pottery) and takes its offerings from its island's storage.
- Favour 60+ gives a **blessing**: +25% speed in the god's domain (Athena: +20% taxes; Poseidon: also ship speed). Below 15 brings **wrath**: half speed (Athena: −20% taxes).
- Shortcut: wrath is a steady penalty for now; storms, plague and fires as real events come later.

## 8. Battles

### 8.1 Land
- Real-time, seen from above. The player gives orders to **squads**, not to single soldiers.
- **Battles happen on the same map, with no separate battle scene and no loading.** Squads march across the island, and fights happen wherever armies meet: in fields, on roads, between houses. The economy keeps running during a fight.
- Orders: move, attack, hold, formation (line, wedge, phalanx, loose), charge, retreat.
- Morale: the people at home give their soldiers strength. Nobody runs (user, 2026-12-23). Flanks and the rear matter.
- Outcome feeds back into the map: territory, captured goods, lost troops.

**Greek units:** hoplites (phalanx), peltasts (javelins), archers, slingers, light cavalry, later heavy cavalry and heroes.
**Eastern units:** crossbowmen, halberdiers (ji), swordsmen, chariots, cavalry archers.

**How a battle looks** (2026-12-23, user: "battles should feel real"; `scripts/squad.gd`, `battle_fx.gd`, `war_rigs.gd`). `Army` alone decides who wins and how fast, as before; this shows it:
- **Every man finds a foe of his own.** The lines open up, men strike in two ways each at their own time, parry with sparks, are hurt, are knocked down and get up. When a squad loses a man, he falls to the next blow or arrow that reaches him (at the latest after about a second), in one of four ways.
- **The fallen stay** for 50 seconds, 90 at most, with their weapons, then sink into the ground. The winners cheer only when no enemy is left within 22 (user, 2026-12-23: "if a fight goes on a unit will stop to cheer?"); until then they go for the next one, also for men of another squad who come at them.
- **Blood** (setting "Blood", on at first; without it dust and sparks only): drops fly from wounds, a pool spreads under the fallen.
- **Arrows fly in arcs and stick**, also from watchtowers and stockades. Men storm a building from outside its wall, and splinters fly.
- **War machines** roll on turning wheels with their crew. The crossbow draws its bows and shoots a bolt; the crew of the trebuchet hauls on the ropes, the arm swings over and a stone flies. Lost, they break down and lie there.
- **Soldiers are drawn a fifth bigger than townspeople and in front of grass and flowers** (user: "they still hide too much behind props like grass, can they get a small outline or get a bit bigger?"). Houses, trees and rocks still hide them.
- **Friend and foe by colour:** yours wear red (hoplites and archers) or jade and red (the Jade isles), the Telchines black and bone white. Archers wear leather armour over light tunics (user: "archers look a bit boring just brown and green").
- 240 men fighting take about 2 ms a frame (`tests/test_battle.gd`).

**How long a fight lasts** (user, 2026-12-23: "i want the fights to play out at least 50% longer", then "remove the routing"): since nobody runs any more, a fight goes to the last man, and `pace` = 0.75 in `[battle]` of the rules sheet slows all damage on land, from walls and at sea (`Squad.blow`). Raiders loot as much slower. Measured without morale in seven set fights: 2 to 3.7 times as long as before. Hoplites against guards 31 seconds instead of 15, four squads against four 35 instead of 12. The same side wins, with more losses. The panels show the damage that is really done.

**Orders and formations** (2026-12-23, user: "start with formations and orders. for this a battle menu should be on the bottom right so the player can interact with the squads selected and give them orders"; `Army.command`, `form_up`, `line_up`, `edge`; `Squad.FORMS`; numbers in `[battle]` of the rules sheet, `tests/test_orders.gd`).
- **The battle menu** (`scripts/battle_menu.gd`) stands bottom right while soldiers of yours are picked: a card for every squad (click: only this one, Shift: leave it out), five orders, four formations, Hold fire. Everything has a key (group "Soldiers") and a hover card. The building menu steps aside. In Sandbox "Practice fight" lands about as many squads of Telchines as are picked, with a straight way to them where there is one.
- **Orders:**
  - Charge: at the nearest enemy within 40, faster. After a run-up of 3.5 units the first 2.7 seconds hit harder and three men are thrown over.
  - Hold: they stay and look the way they were set; they strike only at what is in reach.
  - At will: they go for whom they see. What they do without orders.
  - Follow: behind another squad.
  - Fall back: 12 units away from the enemy, then hold, turned to him.
- **Drawing the line:** the right button held and dragged shows every man's place before the squads go. Left to right looks up the screen. Close fighters share the line, archers stand behind, machines behind those; a short line is deeper. A plain right click sends them side by side.
- **Position beats numbers:** a blow in the side does 1.5 times the damage, in the back 2 times. A squad that fights looks at its own foe, so one pins and another flanks.
- **Formations:**

| | Good | Bad |
|---|---|---|
| Line | room for everybody | |
| Shield wall (needs shields) | front: 0.6 of blows, 0.4 of arrows, stops a charge | slow, strikes softer, open at the sides |
| Loose order | 0.45 of arrows, a little faster | 1.25 of blows up close |
| Wedge | its charge hits 1.35 harder and breaks a wall | 1.3 more from the side |

- They work while the game is paused, and are saved. Pirates fight at will in a line so far.
- **Not built yet:** cavalry, swordsmen, unit groups (tasks/battles/TASK.md).

**Morale** (user, 2026-12-23: "remove the routing and make morale give them a small buff when fighting. But morale should come from the people living in the town"; `Economy.content`, `Army._spirits`, `Squad.spirit`, `tests/test_morale.gd`). The first version, where squads lost heart and ran, is gone.
- **Where it comes from:** the people of the island the squad was raised on: how much of what they need they have, each person counted once, extras like the bakery left out. 0 where nobody lives.
- **What it does:** soldiers strike up to 15% harder (`morale_buff`). It never makes them weaker. Pirates have none; the other player's men have that of their own town.
- The squad's panel shows it as a bar with what it adds ("+12% hits").

### 8.2 Sea (later)
Trireme ramming, boarding and archers. Smaller in scope than land battles.

**As built** (`scripts/sea_fights.gd`; the Deep with its roaming pirates and the Kraken was taken out on 2026-12-22):
- The enemy ships are those of the Telchines (8.7) and, in war, the other player's. The Kraken's model is kept for later.
- **Triremes can't fight back.** A ship that sinks loses its cargo.
- The **war trireme** (shipwright: 700 gold, 12 wood, 6 sails, 4 copper tools) chases enemies within 18, fights at range 7, then goes back to its job. That job is a **patrol route** (the same stops as a trade route) or **escorting** one of your ships.
- Ships repair while they load at a harbour.
- A sunk enemy ship pays a bounty. Beaten soldiers pay nothing (user, 2026-12-23: "defeating an army shouldnt give gold"); the old stockade of the Telchines still gives 400 gold when it falls.
- Combat is simple for now: hull points and damage per second. Ramming, boarding and archers come later.

### 8.3 Recruiting
Troops cost goods and population: hoplites need bronze armour + weapons + Spartiates. Losing soldiers hurts your economy.

**As built in tier 3 (2026-12-17):**

| Squad | Men | HP/man | Attack/s | Reach | Armour | Cost | Serving | Upkeep | Training |
|---|---|---|---|---|---|---|---|---|---|
| Hoplites | 8 | 30 | 12 | close (1.7) | stops 35% | 120 gold, 8 armour | 8 Spartiates | 40 gold/min | 30 s |
| Archers | 8 | 18 | 8 | 9 | — | 80 gold, 8 bows | 8 Perioikoi | 30 gold/min | 25 s |
| Warriors (Jade isles) | 6 | 20 | 7 | close | stops 10% | 60 gold, 4 poles | 6 artisans | 20 gold/min | 20 s |
| Crossbow cart | 6 | 14 | 8 | 11 | — | 150 gold, 6 poles, 2 bronze | 6 artisans | 35 gold/min | 45 s |
| Trebuchet | 6 | 14 | 2, on buildings 10 | 14 | — | 250 gold, 10 poles, 4 bronze | 6 artisans | 45 gold/min | 60 s |
| Raiders (Telchines) | 6 | 25 | 9 | close | — | — | — | — | none |
| Guards (Telchines) | 8 | 28 | 10 | close | — | — | — | — | none |

- **Buildings (Army tab):**
  - Barracks: 6 tiles, a drill yard, tier 3. Trains one squad at a time. Wounded squads near it heal 1.5 HP per man per second.
  - Fort (Jade isles, tier 2): trains warriors and heals like the barracks. War workshop (Jade isles, tier 2): builds the two machines. They roll at half the speed, their crew round them, and take two slots of a ship (`scripts/grown_machines.gd`, `at`, `walls`, `slots` in `Squad.KINDS`).
  - Armoury: bronze + hides → armour, 4 Spartiates.
  - Bowyer: wood + hides → bows, 3 Perioikoi.
  - Watchtower: 2 tiles, 2 Perioikoi. Shoots raiders within 9 for 6/s.
- **Soldiers come out of the workforce.** Each squad's men are counted out of their tier's residents on their home island for as long as it lives (`Economy.drafted`). A big army empties workshops.
- **Orders:**
  - Click a squad, or drag a box round several (Shift adds or drops one).
  - Right-click the ground to march: free movement, string-pulled over the tiles and never across water.
  - Right-click an enemy squad or the stockade to attack it, or your ship to go aboard.
  - Squads fight whatever comes within reach on their own. Men fall one by one as HP drops; a squad at 0 is gone.
- **Ships carry squads:** each squad takes one hold slot. "Land troops" puts them on the nearest shore within reach. A ship that sinks drowns everyone aboard.
- **No island is held by pirates on a new game any more** (2026-12-22; older saves keep theirs). What is built for it: pirates hold an island behind a stockade (900 walls, its archers shoot 7/s within 8) with two squads of guards. Taking it pays 400 gold, and the island becomes free to settle.
- **Raids on harbours are gone** (user, 2026-12-24: "they only are on the sea no raiding players"). See the Telchines, 8.7.
- Saved: squads with their HP, home, post and the ship they're aboard; the stockade's walls.

### 8.4 Colonies (2026-12-17)
- Islands start **unsettled**. The one you started on is yours (Thera, unless another was picked), all others are free. You build only on your own islands (sandbox: anywhere, and building there claims it).
- **Founding:** sail a ship with **10 wood or 10 bamboo poles** in its hold (with both aboard it takes what they build with on that island) to a free island's coast, and the **settling screen** opens (2026-12-20, see Interface): take the harbour from it and place it on the coast within 16 of the ship. The gold comes from the treasury, the wood or the poles from the ship. The island is yours from then on.
- **Giving an island up** (user, 2026-12-23: "destroying the harbour leads to losing the island, a popup should ask the player if he is sure"): whoever pulls down the last harbour of an island loses it. Buildings, people and stores are gone, it is free for anyone to settle, ships and soldiers stay. A popup (`scripts/ask_panel.gd`) names what goes and asks first; the game waits behind it, except with two players. With a second harbour on the island nothing is asked. The only island can't be given up (in sandbox it can).
- New islands: Melos (south; grapes, olives, clay), Skyros (north; marble, copper, wool) and Anafi (north-west; olives, murex).

### 8.5 Two players
(user, 2026-12-23: "two people settling different islands", "just connect via IP address"; the groundwork, `scripts/net.gd`, plan and open questions in `plans/multiplayer.md`)
- **Home screen, Multiplayer:** open a new or saved game, or join a friend by address. A running game can be opened from the game menu. Over the internet both use Hamachi, Radmin VPN or Tailscale; the game shows the addresses of this computer.
- **Each player picks their starting island** (user, 2026-12-23: "let each player pick their starting island"). The host clicks it on the chart in New game, also when playing alone; Thera is what is picked at first, and free if another is taken. The one who joins gets the host's chart after Join, with what grows on each island, and picks a free one, once. If it was settled in the meantime, they pick again.
- **What can be picked:** large and medium Greek islands. Small ones only when no other is free. A starting island grows its own crops and all that Thera grows, and both start with the same gold and goods.
- **Each computer runs its own player's side** and shows the other's. The host sets islands and rules and keeps both games in his save; a friend who comes back gets his town back.
- **Peace at first.** Either can declare war, peace takes both. In war soldiers, warships and watchtowers strike the other's soldiers and ships. Walls, towers and harbours can be broken and islands taken, see 8.6.
- **Colours** (user, 2026-12-23: "add color selection to the multiplayer"): red, blue, green, purple, orange or teal (`Net.COLOURS`), chosen on the page Multiplayer. If both want the same, the guest gets the next one and is told. Islands on the small map, the stripe over an island's name, soldiers and the other's bars show it. Red is what soldiers wear anyway, and what a single player has. The panel at the top left says who they are, how many people they have, and holds the war button.
- Speed and pause are shared, and menus don't stop the game.

### 8.6 Walls, towers and taking an island (built 2026-12-23)
User: "yes i like the attack plan. But the fortification should cost 500 gold 12 wood 10 poros and 4 tools", "add harbour defense towers normal walls and towers, but they should have a different look than the neutral fort we built", "its not greek against asia, its a combined play". `scripts/conquest.gd`, `scripts/grown_walls.gd`, numbers in `[harbour_fort]`, `[wall]`, `[gate]`, `[watchtower]`, `[harbourtower]`; tests `conquest`, `walls`, `multiplayer`.

| | Cost | Stands | Shoots |
|---|---|---|---|
| Fortified harbour (button in the harbour's panel) | 500 gold, 12 wood, 10 poros, 4 tools | 900 | 8 a second, 8 units, soldiers and ships |
| City wall, a tile | 10 gold, 1 poros | 400 | |
| City gate | 60 gold, 4 wood, 2 poros | 500 | |
| Tower (was the watchtower, now one tile) | 250 gold, 8 wood, 6 poros | 700 | 6 a second, 9 units, soldiers and ships |
| Harbour tower (2x2, coast, tier 3) | 450 gold, 10 wood, 12 poros, 2 tools | 900 | ships first: 14 a second, 14 units; soldiers 6, 9 units |

On the Jade isles poles and rammed earth stand in for wood and poros. Damage goes times `pace`.
- **Look:** Greek ones of pale cut stone with a white covered walk under coral tiles, blue shutters, ochre cloth. Jade ones of rammed earth, white and red, under green tiles. The Spartan fort stays the only one in brick with crimson.
- **Drawing a wall:** click, click, as a road, along the longer way and round one corner. Where a road passes comes a gate by itself. A gate or a tower can take the place of a wall piece.
- **Who passes:** one's own people and soldiers only the gates; the enemy nothing. Who is shut out goes for the nearest piece and breaks it, also pirates.
- **Breaking:** soldiers do 0.4 of their damage to walls, ships and war machines all of it. A broken wall or tower is gone; a harbour's walls lie broken and are mended. All are mended (8 a second) after 10 quiet seconds.
- **Taking an island:** its main harbour (the fortified one, else the first) decides. With the walls broken and no defender within 8 units, the attacker's soldiers fill a bar: 60 seconds, 120 if it was fortified. A defender in the ring stops it, with no attacker there it goes back. Then town, people and stores change hands whole; the harbour's walls are in ruins.
- **The two islands the players began on can't be taken yet:** that comes with the fort as the point to take, and the way back (`plans/multiplayer.md`).

### 8.7 Neutral places: lighthouse, shipwrecks, Telchines (built 2026-12-24)
User: "I want more neutral objectives on the map", "defeating it will give you goods. While it is up pirates will roam the sea", "can we change pirates to something a little more diving into mythology?", "they only are on the sea no raiding players. options in the game settings should be there to make them stronger or weaker". Plan: `plans/neutral-places.md`; `scripts/places.gd`, `scripts/telchines.gd`, numbers in `[places]` and `[telchines]`; tests `places`, `telchines`.

- **Sites:** new maps (maker 6) have small rocks of their own (`World.SITES`), where soldiers can land but nobody builds or settles. Older maps have none, so no Telchines either; shipwrecks come everywhere.
- **Old lighthouse** (1, 1 or 2 by map size): soldiers of one side alone within 8 units for 60 seconds take it. Its fire burns and all ships of its holder sail 15% faster; two don't add up. It stays theirs without a guard; another player can take it only in war.
- **Shipwrecks:** about every 15 minutes, once somebody has a ship, at most 2, gone after 10 minutes. 10 to 20 of one good, sooner one the player is short of, for the first ship within 4 units. A ship on a route takes it only if the route unloads that good.
- **The Telchines,** sea demons and smiths of the Greek islands, replace the pirates. Their lair is a forge on a rock with walls, archers and guards. From the first Spartiates on (sandbox: at once) their ships roam, rob trading ships and sink none. A robbed ship is spared for 5 minutes and its route goes on. They keep 14 units away from every harbour and never land. A sunk ship pays 150 gold and is replaced after 5 minutes.
- **Beating the lair** ends all their ships. Copper, tools and bronze lie on the beach, plus everything stolen from the winner, for any of the winner's ships to fetch. After 30 minutes they return, with a warning 2 minutes before and one guard squad more each time (3 more at most); goods still on the beach are lost.
- **Strength,** chosen for a new game and by the host in the game menu, kept in the save. Normal is the default, None in sandbox. A change counts for new ships at once and for the lair at its next return.

| | None | Weak | Normal | Strong |
|---|---|---|---|---|
| Ships on a Small, Medium, Large map | 0 | 1, 1, 2 | 1, 2, 3 | 2, 3, 4 |
| Health and blows | | x0.7 | x1 | x1.4 |
| Stolen from a ship at most | | 10 | 20 | 30 |
| Guard squads at first | 0 | 1 | 2 | 3 |
| Walls | | 600 | 900 | 1300 |
| Goods for beating them | | 30 | 40 | 60 |

- **Two players:** the host's computer decides about sites, wrecks and Telchines; both see the same.
- **Look:** the lighthouse a bare grey stepped tower with the stair outside (`grown/lighthouse.gd`); the lair six-sided black pillars round a sea cave, a forge before a giant scallop, a rampart of stolen ship parts (`grown/telchines_lair.gd`); warriors with dogs' or seals' heads, tridents and hammers, never in a player's colour; black ships with a bronze hound's head (`models/telchines_ship.gd`); the wreck broken in two (`models/shipwreck.gd`).
- **After the check on screen (2026-12-28; user: "continue with the 5 fixes"):** once the walls break, the gate lies in splinters before the gap, the oars are down and the ram is off its stump (`breach()` in the lair's model). Signs for every good stand over the piles on the beach. On the small map the lair's sign lies over its guards, and signs at the edge stay whole. The old stockade on Skyros has a bronze trident and hounds' heads instead of a black flag and skulls. Warriors are black and bone white, a pair no player's colour has.
- **How far the lighthouse and the lair lie from each player may differ** (user, 2026-12-28: "ignore the lighthouse placement. The map can be advantagious"): a map may favour one side.
- The code still says "pirates", "guards" and "raiders" so that old saves load.

## 9. Progression

Start on one Greek island → grow tiers → settle more islands → reach tier 4 → send an expedition east → found the first Jade-isle colony → link both regions with trade → face rivals and the Kraken. **Open:** win condition (sandbox, campaign, scenarios).

## 10. Art direction

- **3D pixel art** (since December 2026, after the reference pictures in `references/`). This replaces the earlier low-poly look.
  - The world is drawn in 3D into a small picture, about 340 rows. That picture is shown enlarged by a whole number with no smoothing.
  - **Zooming out, the pixels get finer** (2026-12-19, "i dont want it to get too pixelated"). Up to about zoom 55 (the game starts at 40) they keep their size. Further out they shrink step by step until one game pixel is one screen pixel: at 1080p 3×3, 2×2 from about zoom 55, 1×1 from about 110 (`CameraRig.SHARPEN_FROM`). So a house keeps about the same number of pixels until it is three times as far away, and beyond that it is as sharp as the screen can show. At 4K they stop at 2×2 (`MOST_ROWS`). The window always shows the same stretch of land whatever the pixel size, so nothing jumps at a step. How far it goes is a setting.
  - What is drawn per picture pixel has to stand this: lines and outlines are one pixel thin, and fine patterns fade out by world units per pixel, not by zoom (the sea's dither, wave crests and glints).
  - **Zooming in, the pixels grow a little** (setting "Fine", the first choice since 2026-12-23; user: "the battles look a bit too pixelated close up", he picked it from three pictures): `CameraRig.GROW_LITTLE`. "Coarse" is the older Grow: a model keeps the look it has at the starting zoom. The sea's dither, caustic sparkle and sun glints fade as those pixels grow (`CameraRig.pixel_grow`, `pixel_grow` in the sea shader): at the closest zoom each dither cell would otherwise sit on the screen as a block. The starting zoom keeps the old dither. `tests/test_camera.gd` and `tests/test_menu.gd` check that the sea is told how far the pixels have grown.
  - The orthographic camera is pitched 40° and turns in 90° steps. It snaps to whole pixels, so pixels never swim.
  - Toon light comes in three hard steps: a warm afternoon sun, cool blue shade and hard shadows.
  - Shadows (2026-12-17): the sun stands 36° high, so everything casts a long, crisp shadow. Sun 1.4 against a cool ambient of 0.4 (a6b4e6), so the shade is about half as bright as sunlit ground. Shadow map 4096 (user, 2026-12-25; 8192 is "Crisp" in the settings), no fade, bias 0.01, normal bias 0.3 (the default normal bias wiped every shadow off the ground).
  - **The camera sees only as deep as the picture goes** (`CameraRig._apply`, 2026-12-23, user: "low and medium shaders look buggy with just lines running diagonally"). The engine spreads the shadow map over everything between the camera's near and far; for a camera without perspective it ignores the light's own range. With 4000 units of it the ground had stripes on Fast and Balanced, and houses hardly any shadow. Now all levels are crisp. Nothing in the world may stand higher than `HIGHEST` (36).
  - Outlines come from the depth and normal buffers: a dark line on solid silhouettes, a light line on ridges and corners, and a soft line around tree crowns.
  - One material (`shaders/world.gdshader`) covers models and plants. The pixel textures are made in code (`pixel_art.gd`) at 16 texels per world unit: plaster, masonry, barrel roof tiles, planks, thatch, grass, sand, rock, cliff, cobbles, dirt, field, marble and flagstones.
  - Trees are grown meshes covered with small leaf sprays (`scripts/trees.gd`, see **Trees**). Low plants (bushes, grass tufts, flowers, vines) are sprite cards.
  - **The sea** is drawn on its own grid of 8 pixels per unit:
    - Depth bands meet in ordered dithering, from water over pale sand through turquoise and teal to navy, with slow patches far out. The bed is uneven: shoals reach out from the coasts and channels cut in, so the colours don't lie round an island like rings; none out at sea, where they would look like land (2026-12-22). The dither, the caustic sparkle and the sun glints fade when Grow makes the picture pixels large, so close water stays in bands and does not break into blocks (2026-12-22).
    - In the shallows you see rippled sand, dark meadows of seagrass and moving caustic light.
    - At the shore a lace of foam laps up and runs back, and broken waves roll in, none as long as the bay. Where a river runs out there is no foam.
    - Gusts of wind run over the open water: darker, with more crests, and paler calm lanes between them.
    - Cliffs, piers and ships throw their shadows on the water, lighter than on land.
    - Out at sea, thin broken lines of light drift where swells meet, with the odd sun glint. These lines fade out when zoomed far out.
  - Rivers have their own flowing shader: thin lines of current, white waterfalls, and a mouth that takes on the colours of the bay.
  - **Clouds and wind** (2026-12-22, user: "start working on shader improvements"): shadows of clouds drift over land, houses and sea, in four steps of shade, drawn in the last pass over the picture (`shaders/outline.gdshader`), with a setting to switch them off. Gusts run through grass, flowers and crops, which bow by whole picture pixels (`bend` in `world.gdshader`). No cost could be measured on the laptop's graphics.
  - **Smoke and steam** (2026-12-22, user: "start the next round of shader improvements"): puffs rise from kilns, chimneys, hearths and vats and drift down the same wind (`scripts/smoke.gd`, `shaders/smoke.gdshader`). A model names the places with `b.vent(place, kind)`: wood, coal (darker, higher), steam (white), hearth (small). It smokes only while the workshop works or somebody lives in the house, and fades in and out. No smoke is modelled any more.
  - **No light in the windows** (2026-12-22): the sun never sets here, and lit windows by day look wrong. Only worth it with evenings, which would be a decision of its own.
  - **The ground is painted, not tiled** (`shaders/land.gdshader`), pixel for pixel on the picture's own grid:
    - Meadow lies in flat dabs of colour with ragged grassy borders, from lush green by the water over straw and gold to bare earth, with tufts of tall grass. Colours are written as they should look in full sun.
    - Sand, wet sand and foam follow the shore; needle litter lies under the woods; scree and bare earth lie round the rocks; gravel lies along the rivers.
    - Ground at the foot of a cliff lies in its shade, whichever way it faces, and the edge above catches the light. The gusts that bow the plants run through the painted grass too. Stone that stands in the sea has a dark, weedy, wet foot (`wet_foot` in `stone.gdshaderinc`) (2026-12-22).
    - Everything steep is bedded limestone with cracks along the beds (`shaders/stone.gdshaderinc`), the same stone as the loose rocks, which are blocks cut by random planes with all their beds tilted one way (`scripts/rocks.gd`).
    - The references for all this are `references/detail guideline.jpg` (dabs of colour, broom, reeds), `rocky-area.jpg` (rocks), `landscape.jpg`, `landscape-3.jpg` and `landscape1.jpg` (village road, olives and golden grass, sea cliffs).
    - **Plots have rounded, frayed outlines** (`shaders/worked.gdshaderinc`): yards, paving and fields of several tiles run together into one shape. Crops stand in rows that run on across the tiles and stop at that outline, and the olive groves' dry-stone wall follows it round, with one gate on the farm's side.
  - Mood: cozy, old and sunlit, with fine pixels that leave room for detail.
- **Specs for all new models** (user, 2026-12-21: "look like the trees do, not too detailed with gradient colors", "each building should fill the space of squares", "each building should be unique with props"): `tasks/modelling/`, with the style, the reusable functions, an entry for every building and all of the land. Tier 1, tier 2, the villas and Kythera are built (2026-12-22); the fields and land, the other tier 3 buildings, ships, people and the east are still to come, and the board in `TASK.md` keeps the state. Where they differ from what follows here, the specs count.
- **New models, one file each** (2026-12-22): `Models.building` uses `scripts/models/grown/<model>.gd` when it exists (its `build(b, tier, variant, far)`), otherwise the old model; new models are not squeezed onto their plot, they fit it by themselves. The first is the woodcutter camp (`lumberjack.gd`), its work places in a ring round the fire, each turned toward it, with open ground between them (user, 2026-12-22: "too cramped", "not everything straight, a circular pattern"): the tent with the red blanket (back), a pile of trunks (back right), the high saw frame (left), the chopping block (front) and a stack of split wood (right). `_turned` builds a part at the origin and turns it into place. `tests/test_models.gd` checks triangles, specks, the lightest tone, staying on the plot, cover per tile and that a model comes out the same twice.
- **Models are grown the way the trees are** (2026-12-21, "all models for the game should be built this way"): many small faces, each with its own facing so the light takes one step, coloured from a ramp, from the pieces in `scripts/grown_kit.gd`. A coarser set of those triangles is kept for shadows far away.
- **The tier 1 buildings are the standard for all models** (user, 2026-12-22: "delete the old models and start fresh", "done same as the new harbour"): `scripts/models/grown/` holds one file for each (harbour, storehouse, temple, fishery, olivehut, lumberjack, house1 with four looks), built from `scripts/grown_kit.gd` (pieces) and `scripts/grown_parts.gd` (walls, arches, roofs, goods). The old `scripts/grown.gd` and the sculpted huts are gone.
- **The tier 2 houses** (2026-12-22, `scripts/models/grown/house2.gd`, plan approved by the user): the family's money shows in the house, not in clutter round it: two full floors, painted wall bands, brick arches, pale columns, slabs, one special thing each. A house keeps its look when it upgrades: yard house to courtyard house, flat-roofed to terrace, tall to balcony, farmer's to merchant's.
- **Tier 3 houses join into villas** (user, 2026-12-22: "the houses should connect and become a large connected villa with a courtyard and a more luxurious style"). Up to four, 2x2, edge to edge and on about one height (`World.join_villas`, key `villa` on the house, saved). Only the look joins: people, needs, tax and upgrades stay with each house. The first house of a villa carries the model of the whole (`Models.villa`, `scripts/models/grown/house3.gd`, drawn from the edges of its plan), all stand on one plane (`Land.plot_plane`), and the villa faces the front whichever way its houses were turned. Tiers 4 and 5 stay in the villa and have no look of their own yet; `scripts/models/houses.gd` is gone.
- **The tier 2 workplaces** (2026-12-22): all 13 drawn anew in `scripts/models/grown/`, with shared things in `scripts/grown_things.gd`. Each has one big thing to know it by from afar, two or three smaller ones and open ground. Their old models are gone from `scripts/models/`.
- **The last 27 workplaces and public buildings** (2026-12-23, user: "Start working on the old buildings (27 workshops)"): farms, presses, mines, metalworks, crafts, barracks, armourer, bowyer, bathhouse, gymnasium, the pirates' stockade and four of the Jade isles, each a file in `scripts/models/grown/` with its arrangement at the top. No two share a plan, and the work is what one sees first (the lever press, the lying statue in the quarry, the round fold, the arc of stretched skins). Of the old models only the third-tier house of the Jade isles is left (`scripts/models/east.gd`); `Models.building` only loads files from `grown/`. Shared things are at the end of `scripts/grown_things.gd` (vat, anvil, bellows, wheel, mine mouth, statue, armour, sheep, palm).
- **Walls have something to show** (2026-12-23, user: "adding a bit more detail to walls, for example the warehouse has a boring wall"): plastered walls with a foot of field stone get corner stones, a course under the eaves, damp over the foot and places where the plaster is off the bricks (`GrownParts.worn`). The smooth houses of the rich don't.
- **Kythera, the Spartans' fort** (user, 2026-12-22: "it should be very small just holding the fort no buildable tiles, this should be a free trader, where the player can buy armor and troops (spartans) dont implement the spartans for now only build the design"): a rock of about 15 x 12 tiles between Thera, Naxos and Melos, filled by one model, `scripts/models/grown/spartan_fort.gd`. **Only the look is there; the trade in armour and the Spartans themselves are still to come.**
  - Such islands are listed in `World.OUTPOSTS`, not among `islands`: nobody settles them, nothing can be built on them, ships sail round. `IslandMaker._outpost` raises the rock. Saves from before get it too (`World.stand_outposts`). A ship can lie on either side of its pier.
  - Brick has its own surface now (`PixelArt.Surf.BRICK`). Dark red roofs, crimson and bronze are the Spartans' colours.
  - The archipelago plan has Kythera in its pool of names: take it out there, and let the generated map keep room for the outposts.
- **Fields from afar** (2026-12-22, user: "moving in and out with the camera makes the fields bug"): all crops go at once at one zoom (`TerrainChunk.CROP_END`), never block by block, and their colour is painted on the ground before that (`CROP_PAINT`, `crop_paint` in the land shader). It hangs on the camera's distance, not on the size of the pixels. `tests/test_camera.gd` checks that no field ever lies bare.
- **Pixels when zooming out** (user, 2026-12-22: "there is this zoom, where everything looks too clean"): they get finer later, at zoom 55 and 110 in a 1080p window (`CameraRig.SHARPEN_FROM`), so a thing keeps about 7 to 20 pixels per unit. The sea's noise uses whole numbers only (`corner` in `sea.gdshader`): with `sin` some graphics cards cut the shallows along straight lines.
- **Polishing the buildings** (user, 2026-12-24: "yes work on that polishing"), houses first: tiers 1 and 2 have ten shapes instead of eight (the garden house and the stair house, richer as pool house and gallery house), chimneys, flower boxes, a used roof terrace. In the shared parts (`grown_parts.gd`), so on every building: tiles that were mended in another tone, round tile ends along the eaves, bars in the windows, battens on the shutters, bands and a step at the doors. Then (2026-12-25) the harbour (a crane, goods waiting on the quay, a stall), the temple (figures in the gable, gilded shields, garlands, a painted floor round the altar, a second statue) and bakery, sailmaker, stonemason, warehouse, goat farm; the other workshops were looked at and left. Then the big ones (user, 2026-12-25: "continue with the next set of houses ... or buildings"): bathhouse (ribbed domes, dolphins in the pool), gymnasium, agora, architects, shipwright, barracks, smelter. And last (user, 2026-12-25: "what are some buildings still not updated? do them now") all the rest: the Jade isles (tile ends and mended places on their roofs, hoops on round thatch, lanterns, tents in the fort), their tier 3 house new (a mansion and a library, the last old model), the tier 3 villas, every small workshop: animals, stacks and baskets of what they make.
- **Tier 1 roofs are brown** (user, 2026-12-25: "can we make the tier 1 houses all have brown tones as roof tiles so they stand out better?"): five shades of brown clay, straw stays straw; tier 2 has five reds and no brown (`Models.BROWN_ROOFS`).
- **The harbour stands half in the water** (2026-12-22): 4x3 tiles and a pier of two (`"quay"` in buildings.json: `edge` tiles may be land or water, `sea` tiles must be water). `World.snap_quay` finds its place, `World.berths` where ships lie, `Sea` leads them round what is built on the water, `World.gate` is where people on foot get to a building, `World.refit_harbour` turns harbours of older saves into new ones.
- **Stone ground is one pattern of pale slabs** for yards and stone roads (2026-12-22: "too much contrast ... more subtle, blending in with stone paths"): `slab_at` in shaders/worked.gdshaderinc.
- Every building shows **at least one worker** animated by its job (chopping, hammering, digging, harvesting, stirring, carrying, praying...).
  - **Model files:** `scripts/models.gd` (class Models: the `building()` dispatcher, mirroring, decor/ship/rowboat/pier) extends `scripts/models/kit.gd` (helpers shared by more than one group), which extends `base.gd` (palette, material, `surface()`, Builder). A new model is one file in `scripts/models/grown/`.
- UI: smooth parchment panels with thin charcoal frames (see **Interface**), Inter for text, Cinzel for headings. Goods and buildings have pixel-art icons (`assets/icons/`).
- West: white marble, terracotta roofs, olive greens, Aegean blues.
- **Greek houses:** tiers 1 and 2 have four looks each, chosen by position; a house keeps the number of its look when it moves up. Tier 3 houses join into villas. Tiers 4 and 5 look like tier 3 until they get a look of their own. See **Building forms**.
- East: red lacquer, dark wood, jade green, misty greys.
- Units about 16–24 px tall, with clear silhouettes and region colours.

### Full storage (2026-12-18)
Carriers don't fetch a good whose island storage is full. The workplace then fills up and says "Storage full of <good> (<cap>): use some, ship it away or build another harbour" (a red ! problem), not "Waiting for a carrier".

### Tier 2 locks and hidden tiers (2026-12-18)
- Stone road, shipwright, flax field, limestone quarry and clay pit unlock with tier 2; the tin mine with tier 3 (tin only goes into bronze), though tier-1 people work them. (Sheep farm and marble quarry moved to tier 3 on 2026-12-18, see below.) Tier 1 has only the dirt path, house, harbour, warehouse, temple, fishery, olive grove and woodcutter camp. Safe because the tier 1→2 upgrade costs only gold and wood; poros is first needed for 2→3.
- The build menu shows only the tier numerals already reached (I at the start; II appears once a house is upgraded to tier 2, and so on). In sandbox, all are shown.

### Two road kinds (2026-12-18)
| | Cost per tile | Carrier time per tile |
|---|---|---|
| Open grass | - | 0.7 s |
| Dirt path (`path`) | 10 gold | 0.45 s |
| Stone road (`road`) | 10 gold + 1 poros | 0.3 s |

Drawing a stone road over a dirt path paves it (full stone price per tile). Both kinds join each other and count as road everywhere (`World.ROADS`). Icons: `assets/icons/path.png`, `assets/icons/road.png`.

### Hand-drawn icons (2026-12-18)
Every icon in the game is a PNG in `assets/icons/`; none is drawn in code any more (2026-12-18, user: "bring every icon up to this standard"). `scripts/art.gd` finds them and fits them to the size they are drawn at.

| What | File name | Example |
|---|---|---|
| Buildings, fields and pastures | shown name in lower case, `_` for spaces, no apostrophe, without the Greek name in brackets; then the id | `olive_grove.png`, `harbor.png`, `architects_guild.png`, `vine_rows.png` |
| Goods and gold | the good | `grain.png`, `gold.png` |
| People by tier | `person1` to `person5`; the Jade isles `person11` to `person13` | `person4.png` |
| Gods, soldiers, ships | `god_`, `squad_`, `ship_` and the kind | `god_athena.png`, `squad_hoplites.png`, `ship_kraken.png` |
| Signs of the bottom bar | `sign_` and the tool | `sign_demolish.png` |
| Markers over buildings | a problem, ready to move up, the disc behind a good | `warn.png`, `up.png`, `badge.png` |

**Nothing is cut off** (user, 2026-12-20: "Some of the icons are cut off"): a picture is square, 64 wide or up to 76 where it needs the room, and has its dark outline all the way round. `test_icons.gd` checks the edges.

A building id that is also a good (flax) only takes the shown name, so `flax.png` stays the good. `jadehouse.png` is the house of the Jade isles. The lumberjack is shown as "Woodcutter camp". A building without a picture gets its model photographed at the start, so a new one can be added before it is painted.

- **Style:** 64×64 pixels, one dark rim, 4 to 7 tones per colour, light from the top left, boxes and fields seen at 2:1 from above. The colours are shared (`tools/icons/pal.py`), so marble, oak or terracotta look the same on every icon.
- **Buildings show the work:** farms are a slice of their land or the animal, workshops show the tool with the piece being made. **Goods show the thing itself** and fill the square. **Fields and pastures** are a square slice of land with what grows or grazes on it.
- **People** are heads and shoulders in their tier's colours, looking into the light:

| Tier | Who |
|---|---|
| I | a bearded fisher in a straw petasos and a blue tunic off one shoulder |
| II | a craftswoman, hair up under a gold band, terracotta and green |
| III | a citizen with black curls, a white himation over green |
| IV | a bald philosopher with a long grey beard, purple over white |
| V | an aristocrat with a golden laurel, purple over gold |
| Jade isles I, II, III | a rice farmer under a conical hat; a shaven monk in orange with beads; a noble with a topknot and a gold pin |

- **Gods are their signs, not faces,** so they don't look like people at 22 pixels: Demeter's horn of plenty, Poseidon's trident in the waves, Athena's owl, Hephaestus' hammer and tongs before a fire.
- **Soldiers and ships** tell friend from foe by colour: hoplites and the war trireme are red with a gold lambda, the Telchines have skin black as a seal's, dogs' or seals' heads and pale whalebone, which no player has (2026-12-28), and sail black hulls grown over with shells.
- **Similar goods differ in outline, not only in colour:**

| Goods | How they differ |
|---|---|
| Limestone, poros, marble | raw lumps; three dressed honey blocks; one sawn white block with grey veins |
| Copper ore, copper, tin, bronze | brown rock with green and bright metal; a hide-shaped ingot; stacked round cakes; bars |
| Linen, chitons, sails, purple, silk, wool | a tied stack; a belted garment; a sail on its yard; a purple bolt with gold borders; three coloured bolts; a fleece with a spindle |
| Hides, parchment, diagrammata | a goatskin; two rolled sheets; a temple plan with a compass |
| Clay, pottery, ceramics | a slab with a hand pressed into it; a painted amphora and cup; a blue-and-white vase |
| Wine, oil | a jar with a filled cup; a jug pouring gold into a dish |
| Loam, rammed earth, mirrors, pearls | a heap with a spade; two striped blocks; a shining face before a green back; an open oyster |
| Jade stone, jade | a boulder cut open; a carved ring on a red cord |

- **Sharp at any size:** `Art.icon(name, px)` scales a picture down to twice the size it is drawn at, so nothing breaks up at the 22 pixels of the storage panel, and doubles its pixels when it is drawn larger than 64. Exported games carry the PNGs too.
- **Where they come from:** `tools/icons/` has the scripts that paint them and a short README. Editing a PNG by hand works just as well. `tests/test_icons.gd` checks that every good, building, field, person, god, squad, ship, sign and marker has its own picture.
- **The window's picture** (`assets/icon.png`): the temple on a blue field in a gold ring.

### Building forms (2026-12-22)
The harbour and all tier 1 and tier 2 buildings, one file each in `scripts/models/grown/`. Each has one big thing to know it by, two or three smaller ones, and open ground. The header of each file describes it in full.

| Building | Form at a glance |
|---|---|
| Harbour | big house with an arcade, balcony and a hoist loft in the roof; a tile roof on columns over the goods; open quay of pale slabs with a stone wall to the sea; timber pier |
| Warehouse | tall store, white below and ochre above on beam ends, hoist beam at the loft door; open shed with bales; sunken storage jars, a cart of straw |
| Temple | gable to the front, four columns on three steps, frieze in blue and red; beside it the walled holy place with altar, bronze statue and two cypresses |
| Fishery | white hut with a blue door, tall drying rack, timber deck on piles with a net, traps and a basket of fish |
| Olive grove | big old olive tree with cloths under it, small fieldstone store, crushing basin with two stones, beam press with hanging weights |
| Woodcutter | no house: tent with a red blanket, pile of trunks, high saw frame, chopping block and split wood, in a ring round the fire |
| Tier 1 houses | yard house with porch and clay oven · flat-roofed house with a roof terrace · tall house with a vine arbour · farmer's house of field stone with an open stable |
| Tier 2 houses | courtyard house with columns and a basin · terrace house · balcony house over open arches · merchant's house with a shop and striped awning |
| Agora | long stoa on columns, round tholos, bronze statue on steps, three stalls under striped awnings |
| Shipwright | loft with a red-striped sail, the slip with trestles and pulley (the ship on it grows with the work), pitch over its fire, bent ribs |
| Grain farm | big ochre barn with a wide arch full of straw, threshing floor with an ox and sledge, sheaves |
| Mill | tall white granary with a hoist, the hourglass mill with its mule in full view, flour sacks, sieving table |
| Bakery | coral upper floor over a pale one with an arched gate, tall chimney, glowing oven under a shingle roof, loaves for sale |
| Flax farm | low fieldstone cottage, long retting pool, rows of flax set up to dry |
| Linen weaver | wide hall open to the front with three upright looms, lengths of white linen on lines |
| Tailor | two-floor house with dressed figures at the shop door, cutting table under a tiled porch, clothes of every dye on a line |
| Sail maker | board loft on a stone ground floor, a mast with a great sail and a red emblem half painted, long sewing table |
| Clay pit | broad steps in a bank of red earth, a bucket on a long pole, bricks and balls of clay drying in rows |
| Potter | domed clay kiln with a glowing stoke hole, open workshop with the wheel, vases for sale, one as tall as a man |
| Limestone quarry | high steps of pale stone against the rock, three-legged crane, ox before a sledge, finished blocks |
| Stonemason | open hall on pale columns, an arch half built on its wooden frame, column drum, crane |

### Older workshop forms (2026-12-18)
The models not redone yet (most of tier 3, tier 4 and the east). Each is laid out on its square plot around its own work steps; none uses the old cottage, lean-to and yard template any more.

| Building | Form at a glance |
|---|---|
| Wine press | raised treading vat with a worker in it, long lever beam from a stone pier with a hung stone, jars sunk along the front |
| Oil press | mule turning the stone crusher, screw press in an open shed, three stepped settling tanks |
| Dyeworks | stone bench of three copper vats over fires, tall chimney, a frame of long coloured cloths, rinsing trough |
| Parchment maker | lime pits, scraping beam, two rows of skins laced into drying frames |
| Sculptor | marble portico, a figure emerging from its block in a scaffold, statue on a plinth, herm |
| Toolsmith | smithy with a tall chimney, open forge with bellows, anvil and quench trough, grindstone, tool rack |
| Sheep farm | round dry-stone fold with the flock, shearing bench, wool bales |
| Goat farm | flat-roofed shed with goats on the roof, rock outcrop, pen, cheese rack |
| Charcoal burner | smoking turf mound, opened black mound, bark A-frame hut, billets |
| Murex dyers | whitewashed cube house, great shell heap, lead vat under a reed shade |
| Copper mine | adit in the hill with rails, ore sorting table, washing sluice, green tailings |
| Tin mine | timbered shaft with a windlass, spoil heap, round buddle |
| Marble quarry | stepped cut benches across the back, wedge slots, block on a sledge, tripod |
| Jade mine | rock face with bamboo scaffold and ladders, boulder on a sledge, washing trough, small pavilion |
| Paddy farm | thatched house on stilts, seedling bed, sheaves on a bamboo rack, water buffalo |
| Bamboo cutter | standing bamboo, canes on trestles, bundles, splitting bench, bamboo-walled hut |
| Incense herbs | four raised beds in four colours, drying pavilion of hanging bunches |
| Lacquer grove | scored lacquer trees with cups, straining frame, sealed jars |
| Mulberry farm | pollarded mulberries with a ladder, sorting table of leaves |
| Salt works | six pans from brine to white salt, sea channel, boiling shed with a chimney |
| Porcelain kiln | long dragon kiln climbing the plot, ware drying on boards, saggars |
| Incense maker | foot-worked pounding lever, rolling table, sticks fanned out in round racks |
| Lacquer works | lathe pavilion, brushing table, racks of red and black ware |
| Silkworm house | open hall of stacked round trays, leaf chopping block, cocoons, stove |
| Silk weaver | drawloom pavilion, hot basin and reeling wheel, skeins on a line |
| Jade carver | treadle lapidary wheel under a pavilion, sawn boulders, finished pieces |

Debug view: `--gallery id1,id2,... [--gzoom 10]` shows up to 8 buildings side by side (with `--gzoom`, a close look at the first two).

## 11. Technology

- **Engine:** Godot 4 (latest stable), GDScript.
- **Data-driven:** goods, buildings, tiers, units and gods are defined in data files, not hard-coded, so content can grow without new code.
- **Simulation:** a fixed economy tick (e.g. once per second), separate from drawing.
- **Map:** 502 × 135 square tiles. Simulation (World, Economy, Sea, saves) knows nothing about drawing; `main.gd` builds the 3D view from it. From plan to picture:
  - `IslandMaker` turns the plans into a few smooth fields (distance to the coast, plateaus, ramps, woods, wetness...) and a list of mountain summits. `IslandMaker.surface()` is the one formula for the height of the land; World reads its rules (terrain, level, shelf) off the tile middles.
  - `Land` works the same formula out four times finer, cuts the rivers in and levels the plots. Everything that stands or walks asks `TerrainChunk.height_at()`, so the picture and the rules agree. It also keeps the maps the shaders read: heights, distance to the shore and to rivers, what grows, what is built and how roads link.
  - `TerrainChunk` draws a block of 32 × 32 tiles: one shared grid bent by the height map, and everything on it as instances: `Wild` (rocks and plants, worked out once from the place alone), `Crops` (fields) and `Bridges`. `RiverView` draws the water in the rivers. Further out, trees are drawn in simpler versions and small things drop out.
  - Debug: `-- --screenshot out.png --views "x,z,zoom[,quarter turns];Naxos:40;@farm:15" [--lay "road,x,z,x,z;house,x,z"] [--sample x,z] [--hud]` takes pictures of bare places in seconds (an island's name is its harbour bay, `@type` the last building of a type).
- **Battles:** squads and soldiers live on the world map itself, with land pathfinding over tiles and free movement within them.
- **Saves:** from M3 onward. Version 6 writes the terrain packed and compressed. A version 5 save, with one character per tile, still loads.

## 12. Milestones

> Battles (M4, M5) are **postponed** by choice; the economy milestones come first.

| # | Milestone | Proves |
|---|---|---|
| M1 | Island, camera (scroll/zoom), placing and rotating buildings, roads | building feels good |
| M2 | Tier 1–2 economy: 3 chains, houses, needs, taxes, UI | the economic loop works |
| M3 | Ships, second island, trade route, save/load | trade |
| M4 | Battle prototype on the island map: squads, orders, morale, basic enemy AI (test armies spawned by button) | combat is fun |
| M5 | Link battles to the map: recruit from goods, results change the map | one game, not two |
| M6 | Greek tiers 3–5, gods and favour | depth |
| M7 | The Deep and the Jade isles: 3 tiers, east–west route (**done**) | the second region |
| M8 | Rival AI, heroes, Kraken and mythic events, sea battles (**pirates, Kraken, warships done**) | the full loop |

The way from here to a release, in six stages: `plans/finished-game.md` (2026-12-22, a proposal).

## 13. Open questions

- Win condition / campaign vs sandbox
- Eastern spiritual system
- Multiplayer: two players since 2026-12-23, see 8.5 and `plans/multiplayer.md`

## Sandbox mode
- The **Sandbox** button in the top bar makes everything free: buildings, roads, ships and house upgrades cost nothing, and there is no upkeep. Taxes still come in. Nothing is locked. The setting is saved with the game.

## Unlocking by population tier
- A building unlocks once any house on your islands has reached its tier. The highest tier reached is remembered, so tearing down houses doesn't lock buildings again.
- **Which tier a building needs:**
  - its `unlock` in data/gamerules.cfg (every building has one written out there)
  - otherwise its workers' tier
  - otherwise the lowest tier that wants it as a service (agora 2, bathhouse and gymnasium 3)
  - otherwise tier 1
  - Fields unlock with their farm.
- Locked build buttons are greyed out, with the unlocking tier's figure in the corner.

## Interface

**Look: parchment with charcoal** (user, 2026-12-20: "it should look clean modern and not so pixelated", "Not the icons, the ui elements", then "I like the parchment version with a little bit of charcoal decoration added"). It replaced the dark pottery look with its pixel friezes and bronze shields.
- **Panels:** smooth, flat and nearly solid, round corners, a thin charcoal frame, a soft shadow. Big panels have a second, finer line inside that steps back at the corners round a small square. That is the only ornament.
- **Icons stay pixel art**, exactly as painted. Only what is round them is smooth.
- **Text:** headings in Cinzel, everything else in Inter; soft text for what explains, strong text for names and numbers. No capitals for emphasis.
- **One meaning to a colour:** charcoal is what is picked, green is fine, red is missing or a problem.
- **Colours are a palette** (`UiTheme.PALETTES`), picked in the settings (Screen → Colour of the panels): parchment (first), charcoal or terracotta, no others (user, 2026-12-20). A saved colour that no longer exists becomes parchment. `UiTheme.paint()` loads one; `repaint_hud()` in `main.gd` builds a new Hud with it, open on the same things. Never write a colour into a panel: use INK, SOFT, GOOD_INK, BAD_INK, CHOSEN, WELL, LINE.
- **Pieces** come from `scripts/ui_theme.gd`: panel, well, headline, fact, meter, pill, cap (a key), badge, primary (the button that matters on a page).

**One card explains everything** (`scripts/hover_card.gd`): buildings, fields, goods, people, gods, gold, the island, ships, soldiers, tools, every button without words.
- It always looks the same: picture, name, the old Greek word small beside it, one sentence, then numbers with icons. What is missing is red. A key that does the same stands at the right.
- It comes when the mouse has rested 0.14 s, the next one at once, and refreshes while it is open. It stands beside the panel it belongs to (`card_side`), never over it.
- To explain a control: `hud.card.on(control, func(): return {...})`. The head of the script lists what the Dictionary can hold. No `tooltip_text`.
- **Building:** goods in and out, cost, upkeep, workers (red if too few are free), fields, ground and whether the island has what it needs, carriers or reach, what it gives the people around it, its god, and who unlocks it.
- **Good:** how much there is, made and used a minute, who makes it, who wants it, and workshops with a problem.
- **People:** their needs, how well each is met and what it brings (extras apart under "Nice to have"), how many live and work here, what one pays, what moving up costs, what they unlock.
- **Hovering buildings in the world** shows no card; click one for its panel.

**Descriptions** are all in `data/texts.json`: one sentence for each building, field, good, kind of people, ship and button, with the names of goods. They say what a thing is for, in plain words, at most 125 letters, without numbers that the rules sheet can change. A new building or good needs one; `tests/test_ui.gd` checks.

**What is selected** (`scripts/selection_panel.gd`), at the right edge under the corner:
- **Workshop:** what it makes now and could make, how it stands in two words, and if something is wrong, what to do about it ("Thera needs 14 more Helots. Build houses for them."). Bars for workers, fields, each input and the goods to collect; upkeep and god; a button for its field.
- **House:** what it pays, its people, its needs two in a row, the extras, and Move up (U) with its cost.
- Temple, barracks, shipwright, harbour and warehouse, public buildings, watchtower, fields, stockade, ships and squads have their own. What can be done there is a wide button with a picture, a name and its cost; it is dimmed while it can't be done, and its card says why.
- Numbers and bars move in place once a second (`_live`); the panel is only laid out again when its buttons change (`_key`). In a small window it scrolls instead of growing into the bottom bar.

**Layout:**
- **Top bar:** one slim bar in the middle: badge with the highest tier, the island and what it has, gold and its change a minute, the people of each tier, the gods once they are awake. In a window too narrow for it and the corner it moves left and closer together.
  - **People** (user, 2026-12-20): **people on the island / people needed for work**, for each tier with either. 8 / 5 means 3 are free for more workshops; 8 / 12 in red means 4 too few, so build houses.
- **Corner, top right:** pause and the speeds, Sandbox, Menu.
- **Left edge:** problems and houses ready to move up, each with its number. They are only there while there are some; a click goes to the next one.
- **Bottom bar** (`scripts/bottom_bar.gd`): a solid block with the building materials in the middle, and a floating wing on each side (user, 2026-12-20: "more solid (little outline), it should go down to the bottom of the screen and be a little taller than the others with a border on top"). The block stays in the middle of the screen as far as the wings leave room. From left to right:
  - Build (B), Production (P), Storage (I).
  - **Pinned buildings:** six slots, five filled at the start (house, dirt path, stone road, warehouse, woodcutter camp). Right-click a building in the menu to pin or unpin it, right-click a pin to free its slot, or drag. Pins are kept in `user://ui.cfg`, not in the save.
  - **Building materials:** every good that buildings in this region cost, with the amount in storage (red at 0), each in a thin outline, wider in a wide window. A click takes the building that makes it in hand.
  - **Tools:** Select (Esc), Demolish (X), Move (M), Upgrade (U), Copy (C).
  - The next ship (V), the next squad (G).
  - The signs are painted pictures like all the others (`sign_*.png`).
- **Building menu:** over the bottom bar, opened with B or its button.
  - **Left:** the tiers as numerals I to V (I to III in the east), each with a line in its people's colour, their face and how many live here. Tiers not reached yet are hidden. `NUMERALS` in `bottom_bar.gd` switches them to Greek letters (Α Β Γ Δ Ε).
  - **Right:** the buildings that tier unlocks, two rows at most, grouped by a small gap. No tier title, group names or key hints (user, 2026-12-20: "reduce unnecessary writings and fillers"). The menu is as wide as the fullest tier shown needs, so the numerals stay put when the tier changes.
  - It steps aside while a tool or building is in use or the storage or production list is open, and comes back afterwards. Esc drops the tool first, then closes the menu.
  - Keys 1 to 9 pick from the open menu, or from the pins when it is closed; the number sits on a small charcoal tab at the corner of the button, never as a light halo that eats into the picture. Tab goes to the next tier.
- **The line over the bar** says what is in hand and its keys, and, as soon as the mouse is somewhere it can't go, why not, in red (`why_not` in `build_preview.gd`). News shows there for seven seconds.
- **Moving buildings** is free, on the same island, and keeps people, goods and progress. Roads, the harbour and pirate buildings can't be moved.
- `tests/test_bar.gd` plays through all of this. Screenshots: `--menu N` opens the menu at a tier (0 closes it), `--tool <id>` takes a tool or building in hand.
- **Building icons:** hand-drawn pictures of each building's work, not of the whole building (see **Hand-drawn icons** in section 10). They nearly fill their buttons; the hotkey number has an outline so it reads over them.
- **UI size:** the HUD is laid out for 1280×720. Up to 1080p it keeps that size, so storage, a selected building and the bars have room beside each other (user, 2026-12-23: "a normal screen size has not enough space for everything"; it was 1.17× there, which the setting Large still gives). On bigger windows it grows slowly (1.22× at 1440p, 1.67× at 4K), so panels keep roughly the same physical size and leave more of the island in view. Smaller windows still shrink it. A setting makes it smaller or bigger (0.85 to 1.3), but never so big that less than 1200×684 is left to lay it out in (`HUD_ROOM`), so in a small window Large and Huge come out alike.
- `tests/test_ui.gd` checks the words, the contrast of every palette, all cards and panels, that nothing lies over anything else in four window sizes, and changing the colours.

**Home screen** (user, 2026-12-23: "add a main screen the game enters into, where you can have a nice new game setup stepper to configure your game settings. the home screen should have a nice image background with a banner like buttons row in the middle"; `scenes/home.tscn`, `scripts/home.gd`):
- **The game opens here.** Behind it a picture of a harbour town on Thera, taken from the game itself (`assets/home.webp`), drifting slowly. Down the middle, from top to bottom, a parchment banner between two Greek key borders ("make the banner from top to bottom"), with the game's name on it as the project settings call it.
- **On the banner:** Continue (the newest save that can be loaded, with its town and time), New game, Load game, Settings, Quit, below each other. Without saves Continue and Load are not there. Load and Settings are the pages of the game menu.
- **The chart is true** once the islands chosen are shaped, a few seconds after the last choice, in the background (`Archipelago.begin`, `chart`). Until then it is a sketch, which can't be clicked because it puts some islands elsewhere. The game takes the shaped islands over, so starting doesn't take longer.
- **New game in five steps** (`scripts/game_setup.gd`): I Islands (new ones or the first eight), II Map (number, shape, size), III Land (island size, crops, variety), IV Rules, V Ready with everything on one page. Next, Back, Enter and Esc walk through them, a click on a step jumps there. The first eight leave out II and III.
- **The chart beside it** (`scripts/map_sketch.gd`) changes with every choice. It is a sketch from `Archipelago.sketch()`: number, size and shape are right, a small island may end up elsewhere.
- **New rules to pick:** starting gold (`gold_small`, `gold`, `gold_large` in the rules sheet: 2500, 5000, 10000) and how strong the Telchines are (8.7). In sandbox the gold doesn't matter.
- The game menu's Home screen leads back here, saving first or not. While a map is being made the same picture shows, with "Shaping the islands" or "Loading your town" on the banner.
- With arguments for the game (`--screenshot`, `--map` ...) the home screen steps aside at once. `tests/test_home.gd` plays through it.

**Game menu (Esc, or Menu in the corner; `scripts/game_menu.gd`, 2026-12-19):**
- **Esc closes one thing at a time:** the production screen, the storage panel, the road or tool in hand, the selection, the building menu. With nothing left to close it opens the game menu; there, Esc goes straight back to the game.
- The game stands still while it is open, the HUD is away, and no key reaches the game (F11 does). It goes on at the speed it had.
- **Left:** Continue, Save game, Load game, New game, Settings, Home screen, Quit game. **Right:** the page.
  - **First page:** a picture of what was on the screen, highest tier, gold, people by tier, time played, when the game was last saved (in red after ten minutes, or if never).
  - **Save and load:** every save with its picture, date, time played, tier, people and gold, newest first. Any number of them. Overwrite, load and delete sit on each; saves of older versions are listed but can only be deleted.
  - **New game:** the same steps as on the home screen, with "These islands" as a third choice: start over where you are. Start asks once more if there is something to lose.
  - **Controls** (a page of the settings, user 2026-12-23: "move controls to settings", "add changing of controls to the game"): every key and what it does. A click on a key waits for a new one; Esc leaves it. If another action had the key, the two swap, so nothing is ever without one, and the page says so. "Reset keys" brings back the first ones. Fixed are the mouse, Esc, Shift, 1 to 9 and the arrow keys (which always move the view too).
  - The keys live in `scripts/keys.gd` (`Keys.ACTIONS`) and are kept in `user://settings.cfg` under `[keys]`. A new key goes in there; code asks `Keys.hit`, `Keys.held` or `Keys.word`, and `data/texts.json` names the action, never the letter, so cards and hints always show the player's own key. The camera keys go by their place on the keyboard, the others by what is printed on them.
  - **Quit:** save and quit, or quit. Closing the window opens this page if there is something to lose; closing it again quits.
- **Nothing is lost by one click:** whatever can't be undone asks "Sure?" on its button and needs a second click within three seconds. It doesn't ask when the game was saved in the last minute or nothing is built.
- **Settings** (`scripts/settings.gd`, kept in `user://settings.cfg`, not in the save) take effect at once. On the settings pages the world round the panel stays bright and the mouse still zooms and drags it; on the other pages, and over the panel, the wheel does nothing to the world. A setting is one row in `Settings.ROWS` (page, name, a line about it, choices, the first pick) and one line in `Settings.apply()`.
  - **Graphics:** quality (Fast, Balanced, Best: sets the ones that cost speed at once), picture when zoomed out (Pixelated, Finer, Sharp), pixels up close (Grow, the default: zooming in makes them bigger so everything keeps its look, user 2026-12-22; or Small, Normal, Big, one size on the screen; saved as `pixel_look`), shadows (Off, Simple, Good, Crisp), grass and flowers (Few, Half, All; trees and fields always stay), dark outlines. The foot of the page shows the frames per second right now.
  - **Screen:** window or full screen (F11), size of the panels, colour of the panels, V-Sync, frame limit, show FPS.
  - **Game:** camera speed, zoom speed, autosave (2, 5, 10 minutes or off).
- `tests/test_menu.gd` plays through it. Screenshots: `--game-menu first|save|load|new|settings|controls|quit`.

**Production screen (P, or its button in the bottom bar):** a ledger of the island in view.
- **Groups** (user, 2026-12-20): All, I to V (the tiers reached in this region) and Materials (wood, poros, tools, diagrammata). A group lists its goods first, then under "What goes into it" everything needed to make them, also goods nobody makes yet. It works them out from the rules and recipes, so new goods appear by themselves. Screenshots: `--production --group N` (-1: materials).
- **Rows (All):** one per good it makes, uses or stores, in three groups: residents' needs, building materials and workshop goods. Goods with a negative net come first, in a red row.
- **Columns, per minute:**
  - **Made:** what its workshops make at the speed they work right now, with the ingredients they get (user, 2026-12-23: "if a production like bread fails at flour, dont show a total + to bread"). It goes down the whole chain: no grain, no flour, no bread. The number is red when an ingredient is short, and the good's card says which one. Stock over 5 counts as if used up over 5 minutes, so goods brought by ship count and the numbers sink slowly when they run out.
  - **Used:** what the houses eat plus what other workshops use as inputs at their full speed, so the good that is missing shows the minus.
  - **Change:** made minus used.
  - **Workshops:** how many make it, with a red ! if one of them has a problem.
  - **In storage.**
- **Steady numbers:** rates come from the buildings, not from carriers arriving, so they don't jump. A workshop's speed is its staffing × the fields or forest in its area × its god's favour (`Economy.speed`), the same number production itself uses. Any bonus or penalty moves the screen at once.
- **Hover a row** for the good's card, with the split between houses and workshops.
- **Foot:** the island's taxes, its upkeep and what is left.
- **Pins** (user, 2026-12-23: "I want to be able to pin production from islands"): the pin at the end of a row puts the good of this island at the top left (`scripts/pins_panel.gd`): picture, island, change a minute, a red ! if its workshops have trouble. It stays there whichever island is in view. A click goes to the island and opens its ledger, a right click takes the pin out. Up to 8, saved with the game; a lost island takes its pins along. Screenshot: `--production --pins`.
- The rows keep their order while it is open; only the numbers move.
- **Click a row** to close the ledger and go to the next workshop making that good. Esc or P closes it.

**Goods wait at the workshop.** Each finished cycle's goods stay in the building, up to 5 of each, until a carrier picks them up. At 5 / 5 the workshop stops and says it's waiting for a carrier.
- The building's panel shows a bar with the count (0 / 5 to 5 / 5).
- With Alt held, the badge over the building shows five coins that fill in gold. A problem or upgrade marker sits under the badge, not on it.
- **Signs over buildings** (`scripts/signs.gd`: the red !, the green arrow, the badges of Alt) are drawn over the finished picture, so they are whole and sharp at every zoom. Zooming out they shrink much more slowly than the town and never below 16 units (badges 25) (user, 2026-12-20: "the upgrade and alt icon dont scale with zooming out, they should get a bit bigger"). Very far out only as many are shown as have room side by side, problems first.
- `tests/test_production.gd` checks the rates, the hold and the stall.
- **Camera zoom:** eases over a few frames, evenly at every height. The ground point under the mouse stays put while zooming in and out.
- **No minimap:** that is a design decision, not something still to build.

- **Storage** (2026-12-20, `scripts/storage_panel.gd`): in the **bottom right corner**, opened by its own button in the bottom bar (I) or by clicking a warehouse or harbour (user, 2026-12-20). Opened by a click on a building, it closes when something else is selected; opened by the button, it stays. The building menu and the settling screen make room for it, it makes room for a tool in hand, and it moves left if the panel of the selected building reaches down to it. Three groups, as on the production screen (residents' needs, building materials, workshop goods). Each good has a cell with its amount, a bar for how full its store is, and the change per minute ("full" when nothing more fits). Goods nobody can make, use or has yet stay away. Hovering a cell shows the good's card left of the panel, a click takes the building that makes it. With a ship at the quay it is also where ships are loaded (see "Loading by hand" in section 6).
- **Settling screen** (2026-12-20, `scripts/settle_panel.gd`): stands where the building menu otherwise does, with the harbour to take and place, what grows on the island, the cost, and in red what is missing. It opens at the start of a game until the first harbour stands, and whenever the selected ship lies off a free island. B, Esc or ✕ go on to the building menu. The harbour leaves the hand once it is placed.
- **Several houses at once** (2026-12-20): press, drag and let go with a house in hand. It lays out a block of up to 8 by 8 side by side; green ones will be built, red ones don't fit or can't be paid for. The hint says how many, for how much, and what keeps the rest. Right click or Esc drops the block, a plain click builds one.
- `tests/test_town.gd` plays through the people at the top, the storage, settling and the houses. Screenshots: `--start`, `--block`, `--storage [--depot]`, `--colony`.

**Small map** (user, 2026-12-23: "add a minimap on the bottom left, with islands and mark islands with a color a player has settled"; `scripts/minimap.gd`, `shaders/minimap.gdshader`, test `minimap`): bottom left over the bar, above the building menu where the two would meet. All islands from the start; settled ones in the colour of their player with a bright edge, the others as the land is. Squares are harbours, dots ships, diamonds soldiers (pirates black); a ring beats round a harbour that is fought for; the white frame is what the camera sees. Click or drag to go there; the card names the island and who holds it. Settings, Game: Small map on or off. The land is worked out once, a few rows a frame, and the colours are laid over it by the shader.

## Problems and upgrades
- **Problem markers:** a red ! floats over every building with a problem: a workplace that isn't working (short of workers, waiting for an input or a carrier, no depot in reach, too few fields), or a temple with no god or no offerings. The ! at the left edge counts them, lists them on its card, and goes to the next one when clicked.
- **Manual upgrades:** a house whose required needs are all met and that is full becomes ready to move up a tier. It doesn't move up by itself.
  - A green arrow floats over each ready house. The arrow at the left edge counts and cycles through them.
  - Select a ready house and press **U** or its Move up button. Moving up costs 4 gold plus the tier's materials.
  - In sandbox, any house can move up at any time for free, ready or not.
  - The house panel says what is still missing.
- The old Upgrades on/off toggle is gone.
- **Icons:** poros (dressed honey-coloured blocks) and limestone (rough cream-white quarry stone) have separate icons.

## Economy balance
Every tier is balanced the same way. `tests/test_balance.gd` checks the numbers and prints, for every tier, how many full houses one producer supplies.

**Formulas** (per house, per minute):
- **Residents:** base, plus each need's bonus × how well that need is met (0..1).
- **Taxes:** residents × the tier's tax × (1 + the sum of each need's tax bonus × how well it is met).
- **Consumption:** residents × each good's per_min.
- **How well a good need is met:** a running average of what fraction of demand storage covered, with a 20-second time constant, because goods arrive in lumps. It is part of the save, so a loaded town goes on as it was (2026-12-20).

**Rules for every tier:**
1. **Ratios:** each producer supplies a round number of full houses. Tier 1: 1 fishery and 1 olive grove for 8 houses each.
2. **Each producer pays its way, barely:** the residents and taxes it adds to its houses are a little more than its upkeep. Overbuilding producers loses money and underbuilding leaves gold on the table, so ratios are worth managing.
3. **Supplied towns win:** a fully supplied town makes a modest profit, under 40% over its upkeep, and clearly more than bare houses. Bare houses roughly break even once warehouses and lumberjacks are paid for.

**Tier 1, Helots:**

| | |
|---|---|
| Residents | 5 per house: base 2, fish +1, olives +2 |
| Tax | 0.4 gold/min per resident: a full house pays 2 with no needs met (user, 2026-12-18) |
| Fish | +50% tax (+1 gold/min for a full house), 0.06 per resident/min |
| Olives | +50% tax (+1 gold/min for a full house), 0.04 per resident/min |
| Temple | +100% tax (+2 gold/min for a full house), no residents (still needed to move up) |
| Fishery | 3 fish/min, upkeep 15 |
| Olive grove | 2 olives/min (one every 30 s), upkeep 20 |
| Full house | 5 residents, pays at most 6 gold/min (2 + 1 fish + 1 olives + 2 temple) |

Every production building's upkeep was raised by 5 gold/min on 2026-12-18 (user). Tier 1 still nets +12.8 gold/min on 106 upkeep; the tier-2 and tier-3 base taxes were raised the same day (1.5 → 1.95, 1.6 → 2.0) so their reference towns stay about 20% over upkeep.

**Tier 1 ratios:** 1 fishery per 10 houses, 1 olive grove per 10 houses (eating was cut by 20% on 2026-12-17, and the tax trimmed to match on 2026-12-18).

**Tier 1 reference town:** 20 houses, 2 fisheries, 2 olive groves, a temple, a lumberjack, a warehouse and the harbour.

| Town | Net gold/min |
|---|---|
| Reference town | +12.8 (upkeep 106, 12%) |
| Bare houses | -10.0 |

**Tier 2, Perioikoi (villas):**

| | |
|---|---|
| Residents | 8 per villa: base 2, fish +1, olives +1, bread +2, chitons +2 |
| Optional extras | statues +1 (tax +35%), agora +1 (tax +10%) |
| Tax | 1.95 gold/min per resident (was 1.5; raised 2026-12-18 to pay for the +5 upkeep: a full tier-2 town nets +134 on 646 upkeep, +21%) |
| Tax bonuses | fish +5%, olives +5%, bread +40%, chitons +30% |
| Consumption per resident/min | fish 0.075, olives 0.0333, bread 0.031, chitons 0.031, statues 0.016 |

**Tier 2 ratios:**
- 1 fishery per 5 villas
- 1 olive grove per 7.5 villas
- 1 bread chain (grain farm → mill → bakery, 55 upkeep) per 8 villas
- 1 chiton chain (flax → weaver → tailor, 50 upkeep) per 8 villas

Each producer or chain earns about 1.3× its upkeep. A full villa pays about 21.6 gold/min.

**Workers matter from tier 2 on.** The farms, flax fields, fisheries and groves need tier 1 workers. A villa town therefore keeps tier 1 houses, and those houses also need their own fish and olives.

**Tier 2 reference town:** 24 villas and 20 tier 1 houses, with 7 fisheries, 5 olive groves, 3 bread chains, 3 chiton chains, a temple, a lumberjack and a warehouse. It makes about +129 gold/min on 491 upkeep (about 26%).
- **Without the third bread chain:** profit drops.
- **With a fourth chiton chain:** it loses about its 50 upkeep, and more if its tier 1 workers aren't there, because short-staffed fisheries starve the town of fish.

**Tier 3, Spartiates (2026-12-18):**

| | |
|---|---|
| Residents | 13 per house: base 4, bread +1, chitons +1, wine +2, oil +2, bathhouse +2, gymnasium +1 |
| Optional extras | statues +1 (tax +20%), agora +1 (tax +10%) |
| Tax | 2.0 gold/min per resident (was 1.6; raised 2026-12-18 for the +5 upkeep: a full tier-3 town nets +348 on 1746 upkeep, +20%) |
| Tax bonuses | bread +5%, chitons +5%, wine +30%, oil +20%, bathhouse +10%, gymnasium +5% |
| Consumption per resident/min | bread 0.0192, chitons 0.0192, wine 0.0256, oil 0.0256, statues 0.009 |

**Tier 3 ratios:**
- 1 bread chain per 8 houses
- 1 chiton chain per 8 houses
- 1 wine chain (vineyard → winepress, 40 upkeep) per 6 houses
- 1 oil chain (olive grove → olive press, 40 upkeep) per 6 houses
- 1 bathhouse and 1 gymnasium for every house within their reach of 12

**Tier 3 reference town:** 24 Spartiate houses, 30 villas and 30 tier 1 houses, who staff the workshops. It has 9 fisheries, 11 olive groves, 7 bread chains, 7 chiton chains, 4 wine chains, 4 oil presses, a bathhouse and a gymnasium.
- **Full supply:** about +304 gold/min on 1371 upkeep (22%), with 701 people (on square tiles).
- **Half the wine:** about +265.

Armour and bows (the army's goods) are outside the town balance. A squad costs its upkeep and the workers it takes from their jobs.

## Balance approved (user, 2026-12-20)
"The balancing is very good right now", because the surplus pays for building costs. This replaces the 15-25% profit goal and the older tier tables above; `data/gamerules.cfg` holds the real numbers. Supplied towns in `tests/test_balance.gd`:

**Test towns are sized from the rules sheet** (2026-12-22): `sized()` in the test gives every good the houses need its producers, with 10% to spare, and enough lower-tier houses to staff them. Then it expects every house full, apart from the optional needs. The exact-gold reference towns at the end of the test compare only while the sheet's hash is the recorded one (`RULES_HASH`); after an edit they print the new numbers to record.

**Tier 2 needs pottery and the agora** (user, 2026-12-22: "make pottery and agora required to move up from t2"). In the rules sheet `[tier2.pottery]` and `[tier2.agora]` are no longer optional: a Perioikoi house is ready at 13 residents, with fish, olives, bread, chitons, clay pots and an agora in reach all met. Clay pit, potter and agora all unlock at tier 2, so nothing it needs is locked. Tier 3 keeps the agora as a bonus. In the test town (24 villas, sized from the sheet with a clay pit, a potter and an agora) tier 2 makes +412 gold a minute (it was +318), because clay pots pay 6 gold and the agora 3 per house.

**Workshops the neighbours like** (user, 2026-12-22: "buildings like the bakery and the pottery to give buffs to the houses. these buffs should be optional and increase income an people a little bit like 1 and 1 for each house"). A bakery or a potter within 8 tiles (`reach` in the rules sheet, which may now set reach for any building) is an optional service need of Greek tiers 2–5: +1 resident and +1 gold a minute for every house in reach. It is not needed to move up. The workshop counts only while it works: staffed, and not waiting for flour or clay (review, 2026-12-22). A house is ready to move up only once every need it can't do without is met: bonuses fill it up but never stand in for a missing need.
- **Seen while placing** (user, 2026-12-22: "when placing down a baker houses should show that they are getting a buff"): with a bakery, potter, temple, agora, bathhouse or anything else that serves houses in hand, the houses it would help turn green and carry a sign with the people and gold they get; the hint counts them. Houses that have one near already, or whose tier gets nothing from it, stay as they are (`Economy.would_help`).
- **House panel:** "Nice to have" is now one row of pictures, faded while a need isn't met and lit while it is, each with its card. Bars for them made tier-3 houses too tall at 1280×720.
- **Workshop panel:** a workshop with a reach shows how many houses are in it and one "Gives" line for all the tiers that get the same thing.

**Tier-2 chains cost less to run** (user, 2026-12-22: "fix the tier 2 to make more money, take away a bit of the production chains gold"). Upkeep: grain farm 25 → 20, mill 50 → 40, bakery 60 → 45, weaver 40 → 35, tailor 40 → 35. In the 24-villa test town the bread chain then earns +43 a minute over its upkeep (it was +8), and the chiton chain +92 (it was +82).

| Town (from `sized`) | Net gold / min | One chain fewer or more |
|---|---|---|
| 30 tier-1 houses, 1 fishery, 2 groves | +48 | no fishery: +25 |
| 24 villas and 29 tier-1 houses, 1 bread and 1 chiton chain | +412 with pottery and the agora | measured before those two (+318 then): no bread +276, one more chiton chain +219 |
| 24 Spartiate houses, 8 villas, 30 tier-1 houses, 1 chain of each | +867 (was +822) | one wine chain fewer: +629 |

- **Stone:** 1 limestone quarry (3 a minute) supplies 2 stonemasons, each using 1.5 limestone and making 1.5 poros a minute (user, 2026-12-20).

**Everything after unlocking poros uses some** (user, 2026-12-23: "everything uses too little poros, everything after unlocking it should use some"). Before, it piled up to the storage limit unused. Not in it: limestone quarry and stonemason (they make the first poros), fields, and the Jade isles, which build with rammed earth. Prices the user had set stay: sailmaker 4, stone road and wall 1 a tile, gate 2, tower 6, harbour tower 12, fortified harbour 10, copper smelter and toolsmith 8.

| Poros | Buildings |
|---|---|
| 2 | flax field, clay pit, goat farm |
| 3 | grain farm, weaver, tailor, vineyard, charcoal burner, marble quarry, tin mine, sheep farm, murex fishery |
| 4 | mill, bakery, potter, shipwright, parchment maker, copper mine, bowyer |
| 5 | winepress, olive press |
| 6 | sculptor |
| 8 | agora, architects' guild, bronze foundry, armourer, dye works |
| 12 to 18 | barracks 12, bathhouse 14, gymnasium 18 |
| 2 each | a house moving up to tier 3, 4 or 5 |

One of each tier-2 building comes to 41 poros (16 before), 27 minutes of one stonemason. So quarry and stonemason come first; a colony brings a few poros on its ship. The player of `test_player.gd` reaches the Spartiates after 68 minutes (65 before).

**Tier-3 workshops cost copper tools** (user, 2026-12-23: "every workshop in tier 3 should use copper tools as well"): vineyard, goat farm, marble quarry and tin mine 1; winepress, olive press, parchment maker, architects' guild, sculptor, bronze foundry, armourer and bowyer 2. Not the four that make the tools, or nobody could build the first one. One of each comes to 20 tools, 27 minutes of one toolsmith. So the tools come first in tier 3; eight Spartiate houses on bread and chitons staff smelter and toolsmith.

**The tools chain makes a quarter less** (user, 2026-12-23: "the tools produce too fast"): charcoal burner and copper mine 1.5 a minute (was 2), smelter and toolsmith 0.75 (was 1). One charcoal burner and one mine still supply 2 smelters, and one smelter a toolsmith. Bronze gets less copper with it. Upkeep and workers are as before.

**Workers of Greek tier 3** (user, 2026-12-23: "check the worker number for tier 2 and 3 for each building"): tier 2 was right, 15 to 25 each. In tier 3 thirteen workplaces still had 2 to 5, from before the houses grew. Now: goat farm, charcoal burner, parchment maker, bowyer 15 · vineyard, winepress, olive press, architects' guild, sculptor 20 · marble quarry, tin mine, armourer 25 · bronze foundry 30. Copper mine 25, smelter 30 and toolsmith 25 stay; so do the crews of towers (2 and 4).

**Ships and troops cost upkeep** (user, 2026-12-23: "Troops should cost upkeep as well as ships"), gold a minute, at anchor and in peace too, nothing in sandbox: trireme 25, gaulos 45, junk 50, war trireme 60 (`[ships]`) · warriors 20, archers 30, crossbow cart 35, hoplites 40, trebuchet 45 a squad (`[troops]`; before 6 to 14). The card of the gold shows both sums.

## Rules sheet (2026-12-18)
- **Every number the player may tweak is in `data/gamerules.cfg`**: start gold and wood, each tier (residents, tax per resident, upgrade cost), each need (`per_house`, `residents`, `tax`, `optional`, `service`), and each building (`unlock`, `cost`, `upkeep`, `workers`, `worker_tier`, `seconds`, `uses`, `makes`, `fields`, `field_radius`). Edit, save, restart. `buildings.json` keeps only looks, footprint and ground; `tiers.json` is gone. World.rules() reads the sheet line by line, because it is edited by hand (2026-12-19, after a comma went missing twice): a comma left out between two goods and a decimal comma (0,3) are put right, and any other line that makes no sense is named in a message box, instead of a game that doesn't start. Numbers come back as floats, as JSON gave them.
- Tests read prices from the sheet instead of hard-coding them, so tweaking it doesn't break them.
- **Consumption is per house**, however many people live in it. Tier 1: 0.2 fish and 0.13 olives a minute per house (was 0.3 and 0.2): one fishery or grove feeds about 15 houses.
- **Taxes:** residents x the tier's tax, plus a flat amount of gold for each need met (tier 1: fish +1, olives +1, temple +2). Cards show "+1 gold", not "+50% tax".
- **Fields belong to their farm:** a field or patch (not trees, see "Trees are forest") is owned by the newest producer of its kind in reach that still wants fields (saved as "owner"). A producer works its own fields first, then unowned ones (natural forest, fields of a torn-down farm). A new farm placed right beside an old one keeps its own.
- **Tier 2** opens linen (flax, weaver) and stone (limestone quarry, stonemason) at once. Everything else of tier 2 costs poros, so it shows grey until there is stone: build buttons are grey whenever the island in view can't pay (darker with a lock when locked). Tier 2 wants **clay pots** (pottery). They were a bonus until 2026-12-22; now tier 2 needs them, and an agora in reach, to move up (see "Tier 2 needs pottery and the agora").
- **Tier 3** unlocks the charcoal burner, vineyard, winepress, olive press, the diagrammata chain (goat farm, parchment maker, architects' guild), copper mine, sculptor and marble quarry; statues are a tier-3 bonus.
- **Tier 4** unlocks the sheep farm, murex fishery and dye works (user, 2026-12-20). Olive press and diagrammata moved from tier 2 to 3 the same day; Athena's offering of oil can therefore only be made from tier 3.
- **Tier 2 menu order** (user, 2026-12-18): Linen → Stone (with the stone road) → Food → Sails & ships → Town (agora) → Pottery last. Set in BottomBar.ORDER; hotkeys and the tier card's "Unlocks" follow it. Buildings it doesn't name still show by category.
- **Tier 3 menu order** (user, 2026-12-20): Wine & oil → Tools → Plans (goats, parchment, architects) → Baths & gymnasium → Statues → Bronze → Army. What Spartiates need first, then what moving up needs, then bonuses, then later tiers' goods.

## After the code review (2026-12-22)
Six reviewers read all of the code; the list and what became of it is in `tasks/code-review-2026-12-22.md`.
- **Saves** are written beside the old file and swapped in only when complete. Cut-off or damaged ones are refused. Squads in training are saved.
- **Production makes what the panels show:** the rest of a round carries over, but nothing is banked while a workshop waits for inputs, workers or a carrier.
- **In debt**, whatever costs no gold can still be built.
- **A moved field** gets its farm anew.
- **People:** idle figures sleep, and figures out of the picture are not animated. Carriers keep walking everywhere.
- **Controls:** dragging ends with its tool. A ship whose next stop is changed turns at once. Loading a game empties the hand.
- **F9** loads the newest save that can be read and says if it skipped one. The autosave also counts while paused, but not in the game menu.
- **While paused** the top bar, an open storage and the build menu still follow the camera from island to island.
- **Ledger:** rows only change places when it is opened or a good changes its heading. Storage and ledger share one calculation (`ProductionScreen.ledger`); `Fleet.quays()` (`fleet.gd`) is the one place that knows where ships lie.
- **Far versions of models:** buildings keep their full shape in the picture at every zoom; only their shadows get simpler, past zoom 110. Grain gets simpler from about zoom 140. The engine's own switching point was tried and broke up cloths, signs and chimneys at zoom 40.
- **Ground and grass:** close buildings are settled into the ground in one fixed order, and thinned grass is chosen by where it stands, so building nearby or loading changes neither.
- **Code:** `main.gd` holds the scene, input, tools, clock, building and saves. Its parts hold a reference to it (`game`): `fleet.gd` (ships, orders, routes, quays, colonies), `build_preview.gd` (ghost, reach and outlines while placing) and `debug_views.gd` (the `--screenshot` pictures).
- **Tests** run through `python tests/run.py`, each suite with its own empty player folder.

## Building the game to share (2026-12-20)
- `build.bat` makes both: `build/Plutus.zip` (Windows) and `build/Plutus_mac.zip` (Mac, Apple chips from macOS 13 and Intel from macOS 11).
- Both need a file from Godot's official 4.8 export templates in `tools/godot/`: `windows_release_x86_64.exe` (2026-12-22; before that the editor program itself was handed out) and `macos.zip`. The Windows template is not signed, so Windows may warn on the first start.
- The Mac build is signed ad hoc, not by Apple, so on the first start macOS blocks it: System Settings → Privacy & Security → Open Anyway.
- Anything several threads share (tree forms, noises) is made in `Wild.prepare` before they start; making the tree forms inside the threads is the likely cause of an occasional crash at the start.

**Houses all different** (user, 2026-12-22: "i still would like the randomness of the tier 1 and two houses increased. a city full with them looks pretty boring"):
- Greek tiers 1 and 2 have **ten shapes** each (`house1.gd`, `house2.gd`), each with **three yards** (tree, oven, well, wood, vegetables, jars ...). The Jade isles' tiers 1 and 2 keep their four shapes.
- **Six dresses** (`Models._dyes`) paint roof, walls, doors, cloth and straw in other colours, and every other house is turned over left to right. That makes 96 looks per tier.
- `Models.look_at` picks by the tile, so a town looks the same after loading; next to each other two houses rarely have the same shape. A house keeps its number when it moves up.

**Trees are forest, not a field** (user, 2026-12-25: "building something on top of trees removes them. And placing trees with a woodcutter just adds back trees to that square not a separate field"):
- Anything built on trees, wild or planted, removes them for good; pulled down again it leaves meadow. `World.woods` remembers planted and cleared tiles, saves keep it.
- **Plant trees** turns a tile near a woodcutter camp into forest. It belongs to nobody, can't be selected, counts for whichever camp works it, and looks like the woods around it. Planted trees in older saves become forest when loaded. In multiplayer the other player sees planted trees too (protocol 8).

**City walls and towers** (user, 2026-12-25: "yes do that", to finishing the buildings still undone): stretches of wall come in four looks (bare, a cloth, ivy, a shield with a torch) picked by the tile (`main.fort_look`), with corbels, a stone foot and mended blocks. Gates have a frame, iron bands and torches. Towers and harbour towers carry cloths, shields and torches. Greek: ochre and blue under red tiles; Jade isles: red lacquer and silk under green tiles.

**Fields and pastures have things standing on them** (user, 2026-12-25: "yes do that"; models in `grown_crops.gd`, placed by `crops.gd`): pastures have a wattle fence with now and then a hurdle lifted out, flocks that look up, graze or lie, troughs and haycocks. Grain and flax have cleared spots with drying sheaves, grain now and then a scarecrow, vines baskets of grapes, paddies a heron or a scarecrow in a straw hat. The five herbs each have their own shape. Lacquer trees turn red, so they don't look like mulberries. Dirt paths have faint ruts; the stone road stays as subtle as the user wanted it.

**The Telchines' stockade** carries their signs: a great shell over the gate, sea-green fire, shields of the robbed along the front, tridents, drying fish and spoils in the yard.

**Build menu pictures** (2026-12-25): all buildings were photographed from their finished models and laid beside the drawn pictures. Shrunk to 42 pixels most models look alike (red roof, small yard), while the drawn ones show the work, so the drawn ones stay. New pictures for the two houses (brown tiles, thatch) were rejected (user, 2026-12-25: "the new icons are not good"), so the older ones are back until the user picks others: show new pictures before putting them in.

**Buildings go up with a sound** (user, 2026-12-26: "boom, and it should be like a placement on the ground ... And then some building like rising up with nails and hammers"; sounds picked on 2026-12-27, "perfect this i like"):
- `scripts/raising.gd`: a new building lands with a boom and dust and grows at each of three hammer strokes and the last knock (0.51, 0.70, 0.87, 1.15 s). All sounds share that beat and are at most 2 seconds long. None is sped up.
- House and warehouse: planks. Workshops: saw. Asian houses and workshops: bamboo. Stone, mines, ovens, walls and towers: stone. Temple, harbour and other big ones: temple. A block of houses, or a house within 3 seconds of the last one: the short one. A moved building sounds and rises like the short one, for the boom alone was marked No (user, 2026-12-28).
- The other player's buildings make no sound. Settings, page Game: Sound (Off, Quiet, Normal, Loud).
- Sources in `assets/sounds/README.md`; all CC0.

**Everything else that is heard** (user, 2026-12-28: "Define everything that needs a sound like ships, battefields", then "I selected keep on the ones i liked"): `scripts/sounds.gd` holds the table of sounds, their loudness and how many of one kind play at once.
- Quieter with distance from where the camera looks and with the zoom; nothing on the map is heard beyond zoom 210, the surroundings only nearer than 85.
- Battle: single blows, cries, bows, machines over the noise of the whole fight and the tread of marching squads (bronze or light). Still no cheering.
- Ships: loading, launching, ramming, hits, fire, breaking up. Oars and rivers wait: the first oars "are too light, they sound like a small rowing boat. the river sound is way too heavy" (user, 2026-12-28).
- Town: laying fields, roads and trees, pulling down, opening and closing screens, a new tier or island. Wind, cicadas (west), crickets (east), surf, animals and workshops up close.
- Marked No, so silent until something better is found: buttons, "not allowed", gold, a house moving up, soldiers or ship ready, under attack, hits on the body, children, birds in the forest. Music is not chosen yet.
- Settings, page Game: Surroundings has a loudness of its own.

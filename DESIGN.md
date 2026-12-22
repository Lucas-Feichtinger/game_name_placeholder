# Game Design Document (working title: *game_name_placeholder*)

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
- **Between them: the Deep**, open sea with pirates, storms and the Kraken.

## 3. World and map

- **One continuous map**, roughly west to east: Greek isles, the Deep, then the Jade isles.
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
  - Roads cannot climb a cliff; carriers can. A carrier's route counts only each tile's walking time, with no extra cost for climbing (user, 2026-12-22: "remove the climbing"; built in performance step 1). A diagonal step takes √2 times as long as a straight one (user, 2026-12-22; today carriers cross diagonals 41% too fast). No building may straddle a cliff, or ground of 3+ levels between neighbouring tiles ("Too steep").
  - Buildings can go anywhere on land except mountains, cliff faces and rivers. The ground is drawn to their plot, and the building **leans with the hill**, by half the slope and at most 10°, so it looks built uphill. What stands at the water stays level. When it is pulled down, the hill comes back.
  - **People** are small Greek figures, about five heads tall:
    - **Body:** a chiton with a flared skirt (knee length, or ankle length with a bun and headband), a belt at the waist, and on some a himation draped over the left shoulder.
    - **Limbs:** slim bare arms ending at hip height, and slim legs in sandals.
    - **Head:** the face shows, with eyes and a nose. The hair is a cap over the top and back; some have a beard.
    - **Variety:** skin, tunic, cloak and hair vary by building.
    - **Joints:** arms swing at the shoulder, legs at the hip, and the body bends at the hip.
    - **Movement:** walkers stride with swinging arms and a step bob. Two-handed jobs use both arms, and carriers bring sacks home on the shoulder, steadied with a raised hand.
- **Fertility per island:** each island can grow only some crops (olives here, grapes there). Some resources exist only in one region (tin and silver in the west, silk and jade in the east).
- **Navigation:** minimap, plus "jump to region" buttons, because the map is large.
- **Performance:** only visible chunks are drawn. Off-screen buildings are simulated as numbers only (no walking workers or animations).
  - **Lookups, not scans (2026-12-22).** `World.gen` moves whenever a building, its tiles or a field owner changes, and at the end of `SaveGame.restore`. Buildings are indexed by island and type. Field claims are made in one ordered pass per kind and kept until `gen` moves. Service reach is marked per tile. The economy tick of the 838-building town fell from about 43 ms to about 3.5 ms, with the same gold, residents and stock after 60 ticks.
  - **Carrier paths (2026-12-22).** Walking uses one `AStarGrid2D` per island. A step costs only the tile's walking time: roads stay quick, forest and rock stay slow, and height adds nothing (user: "remove the climbing", "switch to the astar pathfinding"). A diagonal may pass a corner when at least one side is open, and may not squeeze between two blocked tiles. A path is kept per (depot, workshop) and thrown away when a tile on it changes, a road or path is laid in the box round its ends plus 4 tiles, or either end moves. At most one new path is worked out per frame. Loading a save of the same map rebuilds those grids from the restored terrain.
  - **Model primitives (2026-12-22).** `Builder` keeps one unit box and scales its vertices; cylinders, prisms and balls keep their mesh arrays by shape. Positions, normals, colours and UVs stay the same. Scale stays off the transform because Godot's box normals are not perfectly axis-aligned.
  - **Sea routes (2026-12-22).** The open sea is one `AStarGrid2D`. A diagonal may pass only when both side tiles are sea, as before. The route is pulled straight with the same corners as the old scan from the far end: a coarse sample every 4.8 units rejects a blocked run, then the 0.3-unit check decides. On the fixed map the graph builds in about 47 ms and the Thera–Yushan route in about 12 ms, at the same length as that scan. Inland lakes stay out of the sea. Ships still go round a quay, a pier or a jetty.
  - **Chunks and the second (2026-12-22).** After a build, one dirty terrain chunk is rebuilt each frame, the one nearest the camera first. Crops are kept per tile and sown again only within 2 tiles of a change. A grove is sown whole, because its gate depends on the whole grove. The economy still ticks on the first frame of each second; stats, then workers and signs, then the army, the Deep and the shipyard follow on the next frames. A hitch finishes the leftover parts before the next tick.
  - **Graphics (2026-12-22).** The depth pre-pass **stays on**: switched off it saved about 2.8 ms, but the outline pass reads the normals it writes, and close up it drew ridge lines and speckled boxes all over the grass and darkened flowers and bushes (user, 14:40: "i have theese fragments when zooming in"). Trees switch to the middle version at 120 units, about zoom 50: the plan's 90 made the near trees coarse at zoom 20 and at the starting zoom 40, and 120 keeps those views on the near trees. Figures stop animating once the lens is past 200 units, the same distance at which their meshes already hide. The Shadows row says Crisp takes more graphics memory. Sharp stays the zoomed-out default until that choice is made.
  - **Saves and panels (2026-12-22).** Autosave takes the picture on one frame, packs on the next, and writes the JSON on a worker. A load, a manual save, or quitting waits for that write. Field owners are packed from an index built once. The storage panel builds its cells while it is closed, so selecting a warehouse on the 838-building town stays under 16 ms. The production screen and the save list keep their rows and pictures, and only the numbers move. Save pictures are resized with bilinear filtering. Version 6 and version 5 saves still load.

### 3.1 The Greek archipelago (spec, draft 2026-12-22, not built yet)

User, 2026-12-22: "at least 20 different large islands, 15 medium sized islands and 15 small ones (for the greek side)", "a certain randomness but not too much", "settings to change this", "fertilities for tier 1 on the big islands like wheat, olives and flax, ores should be separate".

**Decided (user, 2026-12-22):**
- **Thera stays** as the hand-made home island, at its current size, and keeps its copper. "Home" in the tables below means Thera: grain, olives, flax and copper.
- **All the other islands are free to settle.** No island is held by pirates, so Skyros loses its pirates. Pirate ships on the Deep are not covered by this.
- **The Jade isles stay** as they are for now.
- **Longer sailing:** the open sea between islands is wider than the minimum gap, so sailing out is a real trip.
- The **solver** agent plans the build first.
- **Map size sets the island count** (user, 2026-12-22). This replaces the "20 large, 15 medium, 15 small" above. Counts are on top of Thera:

  | Map size | Large | Medium | Small | Total |
  |---|---|---|---|---|
  | Small | 4 | 3 | 8 | 15 |
  | **Medium** | 4 | 6 | 10 | 20 |
  | Large | 6 | 5 | 10 | 21 |

- **Every fertility is on the map at least once**, on any map size: grain, olives, flax, grapes, wool, murex, copper, tin and marble. This replaces the guarantees below that call for "at least 4" or "at least 10".
- **The game opens on the same fixed map as before** (the 8 hand-made islands). Generated maps come only from New game.
- **The other open questions follow the plan's recommendations** (`plans/archipelago.md` 6.2): Thera in the western third, at its current size; old saves keep loading; island names and fertility icons on the sea when zoomed far out; a `home` index for later; Variety Low, Normal and High as recommended; sandbox ignores fertility.
- **Every large island is a main island** (user: "large islands should be all main islands in the finished game"): each has a good harbour bay and room for a full town, as Thera does. Crops: 2 of grain, olives and flax and sometimes one more (user: "not graind olvies and flax always, maybe 2 of the 3 and one other random sometimes").

**Today, for scale** (seed 42): Thera 7,803 buildable tiles · Naxos 3,705 · Kythos 1,130 · Melos 987 · Skyros 767 · Anafi 445. The map is 502 × 135 tiles and is made in about 1 s.

**Size classes.** "Buildable" means sand, grass and forest tiles: everywhere a building may stand. Every island also has some rock and cliffs (about 10–15% of its land), so limestone can be quarried everywhere.

| Class | Buildable tiles | Like today's | Shape |
|---|---|---|---|
| Home | Thera as it is (7,803) | Thera | hand-made |
| Large | 2,800–4,200, with at least 1,200 tiles of town room by the harbour bay | Naxos | 1–3 bays, a plateau, often an upland, 0–2 rivers, mountains |
| Medium | 1,000–1,800 | Kythos, Melos | 1–2 bays, a plateau or a knoll, sometimes a stream |
| Small | 300–700 | Anafi, Skyros | 1 bay, mostly rock and cliffs round a small plain |

How many of each the map gets is set by Map size (the table under "Decided").

Measured on a stand-in map: the Greek side has 28,500 · 33,700 · 39,600 buildable tiles at Small · Medium · Large, against 14,800 today. The map is 919×259 · 985×284 · 1,037×304 tiles, against 502×135 today, with a median of 37–39 tiles of open water between coasts.

**Fertilities.** What grows depends on the class; ores never lie on the large islands.

| Class | Crops | Ores and specials |
|---|---|---|
| Home (Thera) | grain, olives and flax | copper |
| Large | 2 of grain, olives and flax (picked at random), and sometimes (about half) 1 more: the missing staple, grapes or wool | none |
| Medium | 1–2 from grapes, wool, olives, grain and flax (grapes and wool most often) | half of them: 1 of marble, copper or tin; otherwise murex |
| Small | 0–1 from grapes and wool | 1 of copper, tin or marble (sometimes 2); murex on some |

- **Flax becomes a fertility.** Today a flax farm grows anywhere. Clay stays as it is, possible anywhere, because tier 2 needs pots.
- **Not fertilities:** limestone (poros) is quarried from any rock, because tier 2 needs it to move up and must never be locked. Wood grows in any forest, and fish live along any coast.
- **Guarantees, on every map size and every setting.** If a roll breaks one of these, it is rolled again and then repaired:
  - every Greek fertility on at least one island: grain, olives, flax, grapes, wool, murex, copper, tin and marble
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

**New-game settings.** These go on the "New game" page above the Normal and Sandbox cards. They are saved with the game, not in `Settings`, because they belong to one map. Each row's numbers live in a new `[islands]` section of `data/gamerules.cfg`.

| Row | Choices | What it changes |
|---|---|---|
| Map | a random seed, typed or rolled | which archipelago |
| Map size | Small · **Medium** · Large | the island counts in the table above |
| Island size | Smaller · **Normal** · Larger | every class's buildable tiles × 0.75 · 1 · 1.3 |
| Fertile land | Scarce · **Normal** · Rich | the extra crop on a large island: never · about half · always (2 of the 3 staples in every case); crops only, not ores |
| Variety | Low · **Normal** · High | how far sizes and shapes vary: a third of the class ranges · the class ranges · 1.5× them; the guarantees hold at every level |

**What this touches** (for the build, after the open questions are settled):
- `World.ISLANDS` and `IslandMaker.PLANS` become generated instead of hand-written.
- The map size goes into the save.
- Speed: measured at these sizes, the tile dictionaries can stay. The plan has three small fixes: a faster sea-route method, the sea graph on Godot's grid pathfinder, and compressed terrain in saves. Budgets: a new game in 10 s or less, 500 MB or less, routes 50 ms or less, the autosave 80 ms or less.
- The full plan is in `plans/archipelago.md`.
- The rest: the settle panel, the HUD island line, the hover cards, tests (`test_land`, `test_m7` and others) and screenshots at zoom 60, 160 and 320.

## 4. Building

- **Footprints on squares:**

| Size | Tiles | Shape | Buildings |
|---|---|---|---|
| Small | 4 | 2×2 | houses, workshops, farmhouses |
| Harbour | 6 | 3×2 | the harbour |
| Medium | 6 | 3×2 | agora, shipwright, architects, smelter, foundry, barracks |
| Big | 8 | 4×2 | temple, bathhouse, gymnasium |
| Orchard patch | 2 | 2×1 | olive and vine patches, pastures, the watchtower |
| Field | 1 | 1 | fields and roads |

- **Every building is a full rectangle** (user, 2026-12-18: "no odd numbers"), so there are no 5-tile shapes. Fields and roads are single tiles.
- Models laid out for the old hex plots are squeezed onto their rectangle when built: each axis only as far as it needs (2×2 workshops lose about 20% of their depth), then shifted inside. Nothing sticks into a neighbour's tiles.
- A fishery has its front row of two tiles on the water.
- All buildings rotate in 90° steps (R) and can be mirrored (F), which swaps left and right.
- **While placing**, every hex within 9 of the mouse gets an outline so the grid shows. Built-on hexes are outlined red-brown, roads gold, and water, rock and rivers dark grey.
- Build-menu buttons show only the building's icon (the product badge in the corner was removed 2026-12-18). The round badges over workplaces only show while Alt is held.
- Goods icons are detailed pixel pictures that fill their square (see **Hand-drawn icons** in section 10).
- **Modules (Anno-style):** farms, orchards, vineyards, flax, pastures and lumberjacks need area tiles around them, placed by the player within 6 hexes. Production speed = share of the tiles they want. Grain and flax fields are 1 hex; orchards, vineyards and pastures are 2-hex patches. Lumberjacks count natural forest and planted trees and want 24 hexes. Area hexes are not shared: each producer works the nearest matching hexes not already worked by an older producer of the same kind, and they free up when that one is demolished. The hexes a producer works are shaded inside its radius when it is selected or being placed. After placing a producer the tool switches to its fields.
- Buildings can stand anywhere on free land; roads are optional (later they speed up marching squads). Production buildings need workers from the island's houses.
- **Roads** are laid by clicking a start and an end (dirt path 1 gold, stone road 5 gold + 1 poros per hex).
- A new game starts with 5000 gold (2026-12-18).
  - The route finds its own way: around buildings, water and mountains, over rivers on a bridge, preferring gentle slopes and existing roads.
  - A preview shows the route and its price. The next leg starts where the last one ended. Esc or right-click stops.
  - Roads are **curves, not rows of tiles**: each is drawn as one winding line through the middles of its tiles, with junctions flowing into each other and an uneven verge. Stone roads are laid with cobbles of every size, whole stones at the edge and earth and grass in the joints; dirt paths are trodden pale in the middle. Dead ends turn toward the building they serve.
- Each house has a **service radius** for markets, shrines and similar buildings.
- Prototype of placement and rotation: the hex demo built during planning.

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

- **Public buildings** (temple, agora, bathhouse, gymnasium, architects' guild) serve every house within 6 hexes on the same island.
- **Building materials:** wood (tier 1), poros stone (tier 2: limestone quarry → stonemason), copper tools (tier 3: wood → charcoal burner → charcoal; copper mine → ore; smelter: ore + charcoal → copper; toolsmith: copper + wood → tools), diagrammata (tier 3: architects' guild, for public buildings: goat farm → hides → parchment maker → parchment → architects).
- **Cloth and ships:** flax field → linen weaver → linen → tailor (chitons) or sailmaker (sails). The shipwright (Naupegeion) builds triremes from gold, wood and sails.

**Planned:**
- **Postponed:** fires that break out in houses and spread, and a **fire watch** in reach that puts them out.

Resources per island: **Thera** grain, olives, copper · **Naxos** wool, grapes, marble · **Kythos** tin, murex. Mines and quarries must stand next to rock: a mountain, or the foot of an inland cliff. Placing a quarry or mine **snaps** it to the best spot against the rock (within a hex of the mouse) and turns its cut face or tunnel heap to the rock. A cliff behind a quarry shows freshly cut stone with blocks at its foot.

### 5.2 Jade-isle tiers (3)
| Tier | Needs | Unlocks |
|---|---|---|
| 1. Rice farmers & fishers | rice, fish, salt | paddies, bamboo, salt works |
| 2. Artisans & monks | silk clothing, ceramics, incense | silk chain, shrines, crossbowmen |
| 3. Nobles & scholars | jade, lacquerware, **Greek wine**, **Greek olive oil** | elite troops, palace |

**As built in M7:**
- Two Jade isles east of the Deep (a wide stretch of open sea): **Lianhua** (rice, mulberry, incense) and **Yushan** (rice, lacquer, jade).
- Eastern houses start as rice farmers (tiers 11-13 internally). Buildings belong to the Greek islands, the Jade isles, or both (roads, warehouse, shipwright, fishery, lumberjack, clay pit). A building's worker level maps to the local society, so an eastern fishery employs rice farmers.
- The first eastern houses cost **wood shipped from the west**; after that the eastern material is **bamboo** (bamboo cutter with bamboo groves). Artisans move up with bamboo + ceramics.
- Chains:
  - paddy + paddy fields → **rice**
  - coast salt works → **salt**
  - mulberry farm + bushes → leaves → silkworm house → cocoons → silk weaver → **silk**
  - clay + bamboo → porcelain kiln → **ceramics**
  - incense garden + herb beds → herbs → incense maker → **incense**
  - lacquer plantation + trees → lacquer + bamboo → lacquer workshop → **lacquerware**
  - jade mine (rock) → jade carver → **jade**
- The shrine (pagoda) is the artisans' public building. Nobles want jade, lacquerware, silk, **Greek wine and Greek olive oil**, which is the reason to run the east-west route.
- The Greek gods don't act in the east.

**Planned:** Greek tiers 4-5 want eastern goods (silk, ceramics, incense); eastern spirits or ancestors in place of gods; the Deep gets its Kraken in M8.

### 5.3 Production chains (first draft)
**West**
- grain → mill → bakery → **bread**
- grapes → winepress → **wine** (shipped in amphorae)
- olives → olive press → **olive oil**
  - **Olive grove look** (2026-12-21): a fieldstone store at the back left, thatch of separate straw strands, and the crushing yard in front of it. A ring of stones round a dark basin, a millstone on a beam, barrels, baskets, two amphorae, a hoe and one old olive tree. Not the old cottage and lean-to.
  - **Olive fields:** rich dark worked soil (clods, faint furrows, pebbles, straw) with old olive trees in rows. Each tree has a twisted trunk splitting into limbs, branches out to clumps of narrow silver-green leaves, and a few olives.
  - Fields are ringed by dry-stone walls: rough, pointed, uneven rocks heaped without mortar, the odd stone standing on end, with moss, lichen and grass at the foot. Neighbouring fields share one wall, and a plank gate between two rough standing stones faces the farm.
  - Fields, area modules and buildings all follow the slope of the land.
- **Design every building from its job.** List what the trade needs to get its work done, lay those workspaces out first, and build the house around them. For example, a sailmaker needs a long table to lay out and sew canvas, a bucket of paint or dye, and an open roof to work under. Each layout is unique to its building, never the shared homestead plan, and it fills every hex of the footprint: the buildings stay ordinary rectangles, placed to use the whole plot, with no centred box.
- **Every building has the new harbour's level of detail, but its own form.** The harbour and the tier 1 buildings are the benchmark for detail, not a template. Each building must say what it is at a glance. Looks follow `references/grape-farm.jpg`, `farm-wheat.jpg`, `warehouse.jpg`, `warehouse1.jpg` and `bakery.jpg`: two-storey houses with a stone ground floor and coloured plaster above, outside stairs, balconies and awnings, tall stone chimneys, arched doors, and courtyard wings.
- **Grain fields** match the olive field's ground: rich, plowed brown soil with pebbles and stone chips. Loose field stones lie along the outer edges, with no wall. Ripe wheat is sown in rows from tip to tip of each hex, each stalk with a nodding bearded ear.
- **Workplaces without a harbour or warehouse within 12 hexes** stop once they hold 4 goods. Placing one there shows a warning, and an idle worker stands at its spot.
  - **Logging camp** (2026-12-22): no house. Back left, a canvas tent open toward the path, a bed with a red blanket, a pack and a jar, and a kettle on a tripod over a fire in front of the mouth. Back right, three rows of long trunks between stakes, turned so the length shows and the cut ends still face the path. Front left, a narrow saw gantry 1.1 high, set forward of the tent so it is not a floor under the canvas: a fat trunk across it, a two-man saw facing the path, sawdust, wedges and a mallet. Front right, a chopping block with an axe left in it, a wall of split wood, planks drying, and the chopper in front of the block. A sledge with a trunk at the front left, a coil of rope, and three stumps. The red blanket is the one bright colour.
  - **Mill:** a mule mill open to the sky as at Pompeii. An hourglass millstone with a mule harnessed to the beam, walking its worn ring inside a stone kerb, plus a small grain store, flour sacks, a sieve and a cart.
  - **Grape farm:** a tall two-storey stone farmhouse with quoins, a steep mossy roof and a chimney, a long low wing with a plank awning, an arched door under a vine, vine rows on wires, a treading vat, crates of grapes and barrels.
  - **Bakery:** a stone ground floor with an arched door and a pink plaster upper floor, outside stairs to a porch, a round stone oven chimney, a shingled lean-to over the glowing oven with shelves of loaves, an oleander and a cypress.
  - **Grain farm:** an L-shaped farmstead with a tall barn (big arched door, stone chimney) and a stable wing, a vine pergola over a table, and a threshing floor.
  - **Warehouse:** a whitewashed stone ground floor and a terracotta upper storey jutting out on joists, a balcony, outside stairs, lanterns, crates, barrels, bales and a cart.
  - **Weaver:** a long whitewashed weaving shed whose whole front opens onto the yard between timber posts. Its roof is highest at the front so the looms inside stay in view: three upright warp-weighted looms with cream, blue and terracotta cloth, warp threads and rows of clay weights, and the weaver at work between them. Skeins hang on the back wall; the yard has a table of folded cloth, bolts, baskets of fleece and a cloth line.
  - **Tier 1 houses** come in four layouts, picked at random by position (a hash of the tile, so the same house always looks the same). The houses are sculpted models (see **Sculpted houses** in section 10), 1.5 to 2.4 units long, on a plot of 3.2 × 3.2; each has its own shape, roof and shutter colour:
    1. **The stone hut:** field stones with squared corner stones, a steep reed roof held down by ropes with hanging stones, poles crossed over the gables, blue shutters, a plank door in the east gable with garlic beside it, a stone bench, ivy. Round it a paved yard with a small well inside a low wall, a fig tree, an open stable with the donkey, a kitchen garden.
    2. **The mud house:** soft clay walls with a whitewashed rim round every opening, green door and shutters, a lamp in a niche. A flat thatch on round beams, held down by poles, with figs drying on a mat and a broken jar for a chimney. A low store room leans on the west side with a ladder up to the roofs, a clay bread oven on the east. Before it a wide paved place, a bench, a little tree, bushes, an herb bed.
    3. **The big stone house:** its right third is a storey higher with the gable to the front: field stones below, whitewash above a ring of beams, a ladder up to the loft with its sacks. Red door and shutters, a vine with grapes over the door. Its front yard lies inside a low stone wall, with a wooden arch for the gate, a path, a tree, jars and a vegetable bed.
    4. **The hut of the hen yard:** an old kind, long with a round west end. A steep, low roof on a ring of posts, a tied sheaf on top, a porch on two trunks with a goat's skull over it, the door ajar. Before it the henhouse in a woven run, a hay rick, a woodpile, laundry.
  - **Fishery:** stands half on the shore, half on the water: a whitewashed cottage with nets drying on poles and a fish rack on its two shore hexes, and a plank jetty on piles over its two water hexes, with baskets of the catch and a rowboat moored alongside at sea level. Placing it snaps it (within two hexes of the mouse) to the nearest spot and turn where exactly its two water hexes are on the sea. Carriers collect from its shore hex.
  - **Potter:** an open mud-rendered shed (the same open-front shed as the weaver) with the potter at the wheel and a pot rising on it, a water tub and a shelf of fresh pots; a mud-brick domed kiln on the right hex with its stoke hole glowing, smoke at the vent and firewood beside it; drying shelves of pale greenware on the left; a clay settling pit, finished black-figure jars and a heap of broken sherds in the yard.
  - Workplaces above tier 1 still use the shared plan until they are grown the same way: cottage on the back and left tiles, lean-to on the right, the trade's work in the yard on the front. Farms are mud-rendered, town workshops whitewashed; sheep, goat and charcoal homesteads are thatched. Eastern ones use a rendered cottage with red posts, lattice windows and upturned tiled eaves.
  - Every rendered wall (houses, civic buildings, furnaces) gets the damp foot, flaked patches, cracks, eave stain and moss; every gable roof gets antefixes, beam ends, a round ridge, moss and odd tiles. Stone walls get moss at the foot.
  - Yards are full of the work: threshing floor, grape vat, flax stooks, wattle pens with sheep and goats, clay pit with drying bricks, looms, presses, dye vats, a forge and anvil, woodpiles and a chopping block, a smoking charcoal mound, a timbered adit with an ore cart, a stepped quarry face with a lifting tripod, an upturned boat and drying racks.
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
- The second tier still wants the first tier's goods (Greek: fish and olives; Eastern: fish and salt), with the same resident bonus, so a house that moves up keeps its people and pays more, never less.
- How well a good is supplied changes gradually: when it runs out, or when it arrives, the need takes a minute to go from unmet to met (or back), so residents and taxes don't jump.
- A new house costs 2 wood, in the east too, where the first wood is shipped from the west (free in sandbox).
- Wood (bamboo in the east) costs rise with the tier: tier 2 workplaces cost twice the wood they did, tier 3 workplaces 2.5 times, and the later civic buildings (agora, bathhouse, gymnasium, architects, shipwright) 10-18 wood.
- Residents are the workforce of their tier. Production slows when there aren't enough of them, so upgrading every house leaves the tier-1 jobs empty. The "Upgrades on/off" switch controls this.
- One shared island storage (50 per good, +50 per harbour). Warehouses add none, they only send carriers (user, 2026-12-20). Anything over the limit stays, but no more comes in.
- **Carriers (Anno-style):** workplaces keep what they make, up to 4 of each good, then stop ("Waiting for a carrier").
  - Harbours (3 carriers) and inland warehouses (2 carriers) send carriers to the workplaces within 12 hexes, fullest first. A carrier walks there, takes up to 4 goods and carries them home into storage.
  - Walking is quicker on roads (0.3 s per hex) than over meadow (0.7 s), and slow through forest, rivers, mountains and other buildings.
  - A workplace with no harbour or warehouse in reach says so and fills up.
  - Inputs for workshops still come straight from storage. Wagons come later.
- **Harbour** (the main dock): where ships dock and trade. A limestone stoa with a colonnade and tiled roof on a flagstone quay, with amphorae, sacks, crates, a wooden crane, mooring stones, an olive tree and a cypress. A stone pier with a lamp runs out to where the ships tie up. While placing it, it turns its quay to the sea by itself.
- **Warehouse** (inland, 4 hexes, 150 gold + 4 wood): see the warehouse look above, for collecting goods far from the coast.

## 6. Trade

**As built:** routes have 2-4 harbour stops, visited in order. Each good gets a load stop and an unload stop (1→3 etc.). Game speed: pause (Space), 1×, 2×, 4×. Autosave every 5 real minutes of play (a setting) to a separate file; F9 loads whichever save is newest.

- **Trade routes:** ships loop between your own harbours with load/unload rules.
- **AI traders and rival cities:** buy and sell at prices that rise and fall with supply.
- **East–west route** across the Deep: long, profitable, dangerous. Escorts and Poseidon's favour help.

**Ship control (2026-12-17)**
- **Right-click to sail.** With one of your ships selected, right-click the sea and it sails to exactly that spot; right-click a harbour and it ties up at the quay. The order replaces its route and any escort, and it anchors on arrival until it gets a new order or **Resume route**. **Drop anchor** stops it where it is. With a building tool in hand, right-click still cancels the tool.
- **Free movement.** Ships are not tied to hex centres. A route is found over the sea hexes and then pulled straight wherever open water allows, keeping a little room off the coast. Ships stop on the exact spot, easing in over the last stretch. Trade routes, chases and escorts all use the same routing.
- **Several ships** (user, 2026-12-20): drag a box with the left button over ships to select them; touching a ship is enough, Shift adds more, pirates are never picked, and soldiers in the box go first. Right-click sends them all, spread out round the spot. The panel, its route and its buttons are about the first ship; if it sinks, the next takes its place. Screenshot: `--fleet`.
- **On the water:** each selected ship has a gold ring, its course is dotted across the water, and a pulsing terracotta ring marks a right-click destination. Enemy ships get a red ring.
- **Ship panel** (user, 2026-12-21: "more intuitive with only necessairy things"): picture, name, what it is doing, the hold, its route on one line, and the orders that make sense right now. The hull shows only once it is damaged; speed, attack and what the kind is for are on the card of the picture. The route editor folds out of the route line until the trading screen replaces it (`tasks/trading/TASK.md`).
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
| War trireme | 1 | | | | |

- **Building ships takes time** (user, 2026-12-21: "this should not be instant"; `scripts/shipyard.gd`):
  - A trireme takes 1:30, a war trireme 2:30, a gaulos 3:00 with all 20 workers; with half of them twice as long, with none nothing moves, and the yard gets its red !. The times are under `[ships]` in the rules sheet.
  - An order is paid at once. A yard takes up to four and works them off one after the other. Its panel shows the ship on the slip with its time, and those that wait; ✕ takes one back and the whole price with it, and so does pulling the yard down.
  - The ship grows on the slip: keel, ribs, planks, deck and mast (`scripts/slip.gd`, laid at `Slip.AT` in the shipwright's model, so a new model of the yard has to leave room there). An empty slip means nothing is ordered.
  - A finished ship lies in the water by the yard, the news line says so, and V goes to it. Orders are saved and move with the building. In sandbox a ship is there at once.
  - `tests/test_shipyard.gd`. Screenshot: `--show shipwright --slip 0.6 [--bare]`.
- **Loading by hand** (user, 2026-12-21: "make it easier to use the storage panel for transfering goods to the ships"): the storage panel is where ships are loaded. It opens by itself when a selected ship lies at one of your quays, or when you click the harbour it lies at, and closes when the ship sails.
  - The ship's hold stands on top, the goods of the island below, only those that can go aboard. Click a good to load it, a slot to unload it. A click moves 5, 20, 40 (a slot) or all; **Unload all** empties the hold.
  - Several ships at the quay stand side by side to pick from. Opened with I, the panel is the storage as ever, with the ships' names to click.
  - The hold is shown in one place only: here while loading, otherwise in the ship's panel. Closed by hand it stays closed, and the ship's panel gets a button to open it again.
  - A ship that only calls at a harbour on its route is left alone: routes load and unload by themselves.
  - `tests/test_loading.gd` plays through it. Screenshot: `--quay [number of ships]`.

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
- Morale: squads break and flee. Flanks and the rear matter.
- Outcome feeds back into the map: territory, captured goods, lost troops.

**Greek units:** hoplites (phalanx), peltasts (javelins), archers, slingers, light cavalry, later heavy cavalry and heroes.
**Eastern units:** crossbowmen, halberdiers (ji), swordsmen, chariots, cavalry archers.

### 8.2 Sea (later)
Trireme ramming, boarding and archers. Smaller in scope than land battles.

**As built in M8 (first part: the Deep):**
- **Pirates** appear on deep water in the Deep: on average every 90 s, at most two at once, and they sail off after 4 minutes. Poseidon's blessing halves how often they come; his wrath doubles it.
- **The Kraken** can rise after 20 minutes of play, about once every 10 minutes after that, and dives after 5 minutes. It has 900 hull, hits hard, and moves slowly.
- Enemies hunt only in the Deep and up to 30 units beyond it, so coastal routes are safe.
- **Triremes can't fight back.** A ship that sinks loses its cargo.
- The **war trireme** (shipwright: 700 gold, 12 wood, 6 sails, 4 copper tools) chases enemies within 18, fights at range 7, then goes back to its job. That job is a **patrol route** (the same stops as a trade route) or **escorting** one of your ships.
- Ships repair while they load at a harbour.
- Bounties: pirates 150 gold, the Kraken 2000 gold (+15 favour with Poseidon).
- Combat is simple for now: hull points and damage per second. Ramming, boarding and archers come later.
- Pirates and the Kraken are not saved; the Deep fills up again after loading.

### 8.3 Recruiting
Troops cost goods and population: hoplites need bronze armour + weapons + Spartiates. Losing soldiers hurts your economy.

**As built in tier 3 (2026-12-17):**

| Squad | Men | HP/man | Attack/s | Reach | Armour | Cost | Serving | Upkeep | Training |
|---|---|---|---|---|---|---|---|---|---|
| Hoplites | 8 | 30 | 12 | close (1.7) | stops 35% | 120 gold, 8 armour | 8 Spartiates | 12 gold/min | 30 s |
| Archers | 8 | 18 | 8 | 9 | — | 80 gold, 8 bows | 8 Perioikoi | 8 gold/min | 25 s |
| Raiders (pirates) | 6 | 25 | 9 | close | — | — | — | — | bounty 60 |
| Guards (pirates) | 8 | 28 | 10 | close | — | — | — | — | bounty 80 |

- **Buildings (Army tab):**
  - Barracks: 6 hexes, a drill yard, tier 3. Trains one squad at a time. Wounded squads near it heal 1.5 HP per man per second.
  - Armoury: bronze + hides → armour, 4 Spartiates.
  - Bowyer: wood + hides → bows, 3 Perioikoi.
  - Watchtower: 2 hexes, 2 Perioikoi. Shoots raiders within 9 for 6/s.
- **Soldiers come out of the workforce.** Each squad's men are counted out of their tier's residents on their home island for as long as it lives (`Economy.drafted`). A big army empties workshops.
- **Orders:**
  - Click a squad, or drag a box round several (Shift adds or drops one).
  - Right-click the ground to march: free movement, string-pulled over the hexes and never across water.
  - Right-click an enemy squad or the stockade to attack it, or your ship to go aboard.
  - Squads fight whatever comes within reach on their own. Men fall one by one as HP drops; a squad at 0 is gone.
- **Ships carry squads:** each squad takes one hold slot. "Land troops" puts them on the nearest shore within reach. A ship that sinks drowns everyone aboard.
- **Pirates hold Skyros** behind a stockade (900 walls, its archers shoot 7/s within 8) with two squads of guards. Taking it pays 400 gold, and Skyros becomes free to settle.
- **Raids:** now and then a raider ship lands a band at one of your harbours. They loot 2 goods/s up to 30, then sail off. Kill them on land, or sink the ship with a warship.
- Saved: squads with their HP, home, post and the ship they're aboard; the stockade's walls. Raids in progress aren't saved.

### 8.4 Colonies (2026-12-17)
- Islands start **unsettled**. Thera is yours, Skyros is held by pirates. You build only on your own islands (sandbox: anywhere, and building there claims it).
- **Founding:** sail a ship with **10 wood** in its hold to a free island's coast, and the **settling screen** opens (2026-12-20, see Interface): take the harbour from it and place it on the coast within 16 of the ship. The gold comes from the treasury and the wood from the ship. The island is yours from then on.
- New islands: Melos (south; grapes, olives, clay), Skyros (north; marble, copper, wool; pirates) and Anafi (north-west; olives, murex).

## 9. Progression

Start on one Greek island → grow tiers → settle more islands → reach tier 4 → send an expedition east → found the first Jade-isle colony → link both regions with trade → face rivals and the Kraken. **Open:** win condition (sandbox, campaign, scenarios).

## 10. Art direction

- **3D pixel art** (since December 2026, after the reference pictures in `references/`). This replaces the earlier low-poly look.
  - The world is drawn in 3D into a small picture, about 340 rows. That picture is shown enlarged by a whole number with no smoothing.
  - **Zooming out, the pixels get finer** (2026-12-19, "i dont want it to get too pixelated"). Up to zoom 42 (`CameraRig.SHARPEN_FROM`; the game starts at 40) they keep their size. Further out they shrink step by step until one game pixel is one screen pixel: at 1080p 3×3, then 2×2, then 1×1. So a house keeps about the same number of pixels until it is three times as far away, and beyond that it is as sharp as the screen can show. At 4K they stop at 2×2 (`MOST_ROWS`). The window always shows the same stretch of land whatever the pixel size, so nothing jumps at a step. How far it goes is a setting.
  - What is drawn per picture pixel has to stand this: lines and outlines are one pixel thin, and fine patterns fade out by world units per pixel, not by zoom (the sea's dither, wave crests and glints).
  - **Zooming in, Grow makes the pixels bigger** so a model keeps the look it has at the starting zoom. The sea's dither, caustic sparkle and sun glints fade as those pixels grow (`CameraRig.pixel_grow`, `pixel_grow` in the sea shader): at the closest zoom each dither cell would otherwise sit on the screen as a block. The starting zoom keeps the old dither. `tests/test_camera.gd` and `tests/test_menu.gd` check that the sea is told how far the pixels have grown.
  - The orthographic camera is pitched 40° and turns in 90° steps. It snaps to whole pixels, so pixels never swim.
  - Toon light comes in three hard steps: a warm afternoon sun, cool blue shade and hard shadows.
  - Shadows (2026-12-17): the sun stands 36° high, so everything casts a long, crisp shadow. Sun 1.4 against a cool ambient of 0.4 (a6b4e6), so the shade is about half as bright as sunlit ground. Shadow map 8192, no fade, bias 0.01, normal bias 0.3 (the default normal bias wiped every shadow off the ground).
  - Outlines come from the depth and normal buffers: a dark line on solid silhouettes, a light line on ridges and corners, and a soft line around tree crowns.
  - One material (`shaders/world.gdshader`) covers models and plants. The pixel textures are made in code (`pixel_art.gd`) at 16 texels per world unit: plaster, masonry, barrel roof tiles, planks, thatch, grass, sand, rock, cliff, cobbles, dirt, field, marble and flagstones.
  - Sculpted models have their own material (`shaders/painted.gdshader`), see **Sculpted houses**.
  - Plants are camera-facing sprite cards: pine, oak and olive crowns, cypresses, bushes, grass tufts, flowers and vines.
  - **The sea** is drawn on its own grid of 8 pixels per unit:
    - Depth bands meet in ordered dithering, from water over pale sand through turquoise and teal to navy, with slow patches far out. The dither, the caustic sparkle and the sun glints fade when Grow makes the picture pixels large, so close water stays in bands and does not break into blocks (2026-12-22).
    - In the shallows you see rippled sand and moving caustic light.
    - At the shore there is a foam line, a wet sheen, and waves rolling in and breaking.
    - Out at sea, thin broken lines of light drift where swells meet, with the odd sun glint. These lines fade out when zoomed far out.
  - Rivers have their own flowing shader, with white waterfalls.
  - **The ground is painted, not tiled** (`shaders/land.gdshader`), pixel for pixel on the picture's own grid:
    - Meadow lies in flat dabs of colour with ragged grassy borders, from lush green by the water over straw and gold to bare earth, with tufts of tall grass. Colours are written as they should look in full sun.
    - Sand, wet sand and foam follow the shore; needle litter lies under the woods; scree and bare earth lie round the rocks; gravel lies along the rivers.
    - Everything steep is bedded limestone with cracks along the beds (`shaders/stone.gdshaderinc`), the same stone as the loose rocks, which are blocks cut by random planes with all their beds tilted one way (`scripts/rocks.gd`).
    - The references for all this are `references/detail guideline.jpg` (dabs of colour, broom, reeds), `rocky-area.jpg` (rocks), `landscape.jpg`, `landscape-3.jpg` and `landscape1.jpg` (village road, olives and golden grass, sea cliffs).
    - **Plots have rounded, frayed outlines** (`shaders/worked.gdshaderinc`): yards, paving and fields of several tiles run together into one shape. Crops stand in rows that run on across the tiles and stop at that outline, and the olive groves' dry-stone wall follows it round, with one gate on the farm's side.
  - Mood: cozy, old and sunlit, with fine pixels that leave room for detail.
- **Specs for all new models** (user, 2026-12-21: "look like the trees do, not too detailed with gradient colors", "each building should fill the space of squares", "each building should be unique with props"): `tasks/modelling/`, with the style, the reusable functions, an entry for every building and all of the land. Not built yet; where they differ from what follows here, the specs count.
- **New models, one file each** (2026-12-22): `Models.building` uses `scripts/models/grown/<model>.gd` when it exists (its `build(b, tier, variant, far)`), otherwise the old model; new models are not squeezed onto their plot, they fit it by themselves. The first is the woodcutter camp (`lumberjack.gd`), its work places in a ring round the fire, each turned toward it, with open ground between them (user, 2026-12-22: "too cramped", "not everything straight, a circular pattern"): the tent with the red blanket (back), a pile of trunks (back right), the high saw frame (left), the chopping block (front) and a stack of split wood (right). `_turned` builds a part at the origin and turns it into place. `tests/test_models.gd` checks triangles, specks, the lightest tone, staying on the plot, cover per tile and that a model comes out the same twice.
- **Models are grown the way the trees are** (2026-12-21, "all models for the game should be built this way"). Tier 1 workplaces and the yards round the tier 1 huts are `scripts/grown.gd`, from the pieces in `scripts/grown_kit.gd`: many small faces, each with its own facing so the light takes one step, coloured from a ramp by how sunny the spot is. A roof is single tiles or straw strands, a wall is a coat of render with smaller patches over it, and wood and stone are tubes and blocks. A coarser set of those triangles is kept for far away. The four tier 1 huts themselves stay the sculpted models. The older buildings are still the primitive meshes in `scripts/models/` until they are grown the same way.
- **The tier 1 buildings are the standard for all models** (user, 2026-12-22: "delete the old models and start fresh", "done same as the new harbour"): `scripts/models/grown/` holds one file for each (harbour, storehouse, temple, fishery, olivehut, lumberjack, house1 with four looks), built from `scripts/grown_kit.gd` (pieces) and `scripts/grown_parts.gd` (walls, arches, roofs, goods). The old `scripts/grown.gd` and the sculpted huts are gone.
- **The tier 2 houses** (2026-12-22, `scripts/models/grown/house2.gd`, plan approved by the user): the family's money shows in the house, not in clutter round it: two full floors, painted wall bands, brick arches, pale columns, slabs, one special thing each. A house keeps its look when it upgrades: yard house to courtyard house, flat-roofed to terrace, tall to balcony, farmer's to merchant's.
- **Tier 3 houses join into villas** (user, 2026-12-22: "the houses should connect and become a large connected villa with a courtyard and a more luxurious style"). Up to four, 2x2, edge to edge and on about one height (`World.join_villas`, key `villa` on the house, saved). Only the look joins: people, needs, tax and upgrades stay with each house. The first house of a villa carries the model of the whole (`Models.villa`, `scripts/models/grown/house3.gd`, drawn from the edges of its plan), all stand on one plane (`Land.plot_plane`), and the villa faces the front whichever way its houses were turned. Tiers 4 and 5 stay in the villa and have no look of their own yet; `scripts/models/houses.gd` is gone.
- **The tier 2 workplaces** (2026-12-22): all 13 drawn anew in `scripts/models/grown/`, with shared things in `scripts/grown_things.gd`. Each has one big thing to know it by from afar, two or three smaller ones and open ground. Their old models are gone from `scripts/models/`.
- **Kythera, the Spartans' fort** (user, 2026-12-22: "it should be very small just holding the fort no buildable tiles, this should be a free trader, where the player can buy armor and troops (spartans) dont implement the spartans for now only build the design"): a rock of about 15 x 12 tiles between Thera, Naxos and Melos, filled by one model, `scripts/models/grown/spartan_fort.gd`. **Only the look is there; the trade in armour and the Spartans themselves are still to come.**
  - Such islands are listed in `World.OUTPOSTS`, not among `islands`: nobody settles them, nothing can be built on them, ships sail round. `IslandMaker._outpost` raises the rock. Saves from before get it too (`World.stand_outposts`). A ship can lie on either side of its pier.
  - Brick has its own surface now (`PixelArt.Surf.BRICK`). Dark red roofs, crimson and bronze are the Spartans' colours.
  - The archipelago plan has Kythera in its pool of names: take it out there, and let the generated map keep room for the outposts.
- **Fields from afar** (2026-12-22, user: "moving in and out with the camera makes the fields bug"): all crops go at once at one zoom (`TerrainChunk.CROP_END`), never block by block, and their colour is painted on the ground before that (`CROP_PAINT`, `crop_paint` in the land shader). It hangs on the camera's distance, not on the size of the pixels. `tests/test_camera.gd` checks that no field ever lies bare.
- **Pixels when zooming out** (user, 2026-12-22: "there is this zoom, where everything looks too clean"): they get finer later, at zoom 55 and 110 instead of 42 and 63 in a 1080p window (`CameraRig.SHARPEN_FROM`), so a thing keeps about 7 to 20 pixels per unit. The sea's noise uses whole numbers only (`corner` in `sea.gdshader`): with `sin` some graphics cards cut the shallows along straight lines.
- **The harbour stands half in the water** (2026-12-22): 4x3 tiles and a pier of two (`"quay"` in buildings.json: `edge` tiles may be land or water, `sea` tiles must be water). `World.snap_quay` finds its place, `World.berths` where ships lie, `Sea` leads them round what is built on the water, `World.gate` is where people on foot get to a building, `World.refit_harbour` turns harbours of older saves into new ones.
- **Stone ground is one pattern of pale slabs** for yards and stone roads (2026-12-22: "too much contrast ... more subtle, blending in with stone paths"): `slab_at` in shaders/worked.gdshaderinc.
- Every building shows **at least one worker** animated by its job (chopping, hammering, digging, harvesting, stirring, carrying, praying...).
  - **Model files:** `scripts/models.gd` (class Models: the `building()` dispatcher, mirroring, decor/ship/rowboat/pier) extends `scripts/models/kit.gd` (helpers shared by more than one group), which extends `base.gd` (palette, material, `surface()`, Builder). Each group has its own script extending the kit: `houses`, `civic` (harbour, temple, agora, warehouse...), `war`, `rustic` (farms and old workshops), `town` (square-plot workshops), `country` (farms, mines, quarries), `east` (the Jade isles). A helper used by a second group moves to the kit.
- UI: light translucent panels, rounded corners, soft shadows, Inter type, terracotta accent; Cinzel only for island names. Goods and buildings have pixel-art icons (`assets/icons/`).
- West: white marble, terracotta roofs, olive greens, Aegean blues.
- **Greek houses** have five tiers and three variants each, chosen by position. Variants mirror the layout and change the walls (whitewash, cream, honey stone), the shutters (blue, sage, ochre) and the flowers.
  - Tier 1: four rustic houses under thatch, each its own shape (see **Tier 1 houses** in section 5 and **Sculpted houses** below).
  - Tier 2: a whitewashed farmhouse with a walled yard, a fig tree and amphorae.
  - Tiers 3–5: the reference house. It has a stepped upper floor, a pergola terrace with a vine, outside stairs, flower boxes and climbers. Tier 4 adds a columned porch, tier 5 cypresses, a statue and an awning.
  - Every house shares the same details: a stone plinth and corners, tiled gable roofs with ridge caps and beam ends, stone sills and lintels, and a worn doorstep.
  - Houses stand on a "garden" ground that blends into the meadow.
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
| Dirt path (`path`) | 1 gold | 0.45 s |
| Stone road (`road`) | 5 gold + 1 poros | 0.3 s |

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
- **Soldiers and ships** tell friend from foe by colour: hoplites and the war trireme are red with a gold lambda, pirates wear headscarves and sail under black flags.
- **Similar goods differ in outline, not only in colour:**

| Goods | How they differ |
|---|---|
| Limestone, poros, marble | raw lumps; three dressed honey blocks; one sawn white block with grey veins |
| Copper ore, copper, tin, bronze | brown rock with green and bright metal; a hide-shaped ingot; stacked round cakes; bars |
| Linen, chitons, sails, purple, silk, wool | a tied stack; a belted garment; a sail on its yard; a purple bolt with gold borders; three coloured bolts; a fleece with a spindle |
| Hides, parchment, diagrammata | a goatskin; two rolled sheets; a temple plan with a compass |
| Clay, pottery, ceramics | a slab with a hand pressed into it; a painted amphora and cup; a blue-and-white vase |
| Wine, oil | a jar with a filled cup; a jug pouring gold into a dish |
| Jade stone, jade | a boulder cut open; a carved ring on a red cord |

- **Sharp at any size:** `Art.icon(name, px)` scales a picture down to twice the size it is drawn at, so nothing breaks up at the 22 pixels of the storage panel, and doubles its pixels when it is drawn larger than 64. Exported games carry the PNGs too.
- **Where they come from:** `tools/icons/` has the scripts that paint them and a short README. Editing a PNG by hand works just as well. `tests/test_icons.gd` checks that every good, building, field, person, god, squad, ship, sign and marker has its own picture.
- **The window's picture** (`assets/icon.png`): the temple on a blue field in a gold ring.

### Sculpted houses (2026-12-19)
The four tier 1 houses are the first models in the look of the hand-drawn icons: every stone, bundle of straw and plank is shaped, then painted with the icons' kind of colours. They are real 3D: they turn, throw shadows and look right from all four sides.

- **Where:** `assets/models/house1_0.res` to `house1_3.res`, one file each (triangles, simpler versions for far away, painted skin). `Models._add_sculpted` sets one into a building's mesh beside the parts still built in code (the yards).
- **How they are made:** `tools/houses/` (short README there). A house is written as solid shapes in C++ (`h1.cpp` to `h4.cpp`, shared stuff like thatch, field stones, clay, doors in `stuff.h`), 64 texels to a world unit. `bake.py` turns it into about 7,000 triangles and a skin, `pack.gd` into the file for the game.
- **The skin holds no colours** but what each spot is made of: which of 24 colour ramps, how light a tone, how much open sky it sees, which way it faces. `shaders/painted.gdshader` picks one of the ramp's seven colours from that and the sun, so shade has its own warm hue, and every picture pixel is one clean colour at every zoom.
- **Sizes against people** (0.52 units tall): doors 0.57, walls 0.75 to 0.85, field stones 0.12 to 0.2, roofs up to 1.9.
- **Rules they follow:** own silhouette each; tier 1 is rustic, so thatch, field stones, clay and rough timber, no tiles or marble; whatever leads up leads somewhere (ladders to a roof with figs, to a loft with sacks); moss is olive, not bright green, and sparse.
- `tests/test_houses.gd` checks that all four stay on their plot, turn and mirror properly, have their simpler versions, and leave the way clear for whoever sweeps the yard.

### Workshop forms (2026-12-18)
Each workshop and raw producer is laid out on its square plot around its own work steps; none uses the old cottage, lean-to and yard template any more.

| Building | Form at a glance |
|---|---|
| Wine press | raised treading vat with a worker in it, long lever beam from a stone pier with a hung stone, jars sunk along the front |
| Oil press | mule turning the stone crusher, screw press in an open shed, three stepped settling tanks |
| Sail maker | long loft down the left, sail laid out on a long table, finished sail hanging from a mast frame |
| Tailor | two-floor town house with a balcony of cloth, striped awning over the cutting table, dressed figure, garment rail |
| Dyeworks | stone bench of three copper vats over fires, tall chimney, a frame of long coloured cloths, rinsing trough |
| Parchment maker | lime pits, scraping beam, two rows of skins laced into drying frames |
| Stonemason | bankers in the open, thatched shelter of squared blocks, shear-legs crane, column drums |
| Sculptor | marble portico, a figure emerging from its block in a scaffold, statue on a plinth, herm |
| Toolsmith | smithy with a tall chimney, open forge with bellows, anvil and quench trough, grindstone, tool rack |
| Flax farm | stooks, retting pond with bundles under stones, flax brake, heckle |
| Sheep farm | round dry-stone fold with the flock, shearing bench, wool bales |
| Goat farm | flat-roofed shed with goats on the roof, rock outcrop, pen, cheese rack |
| Clay pit | stepped red pit with a ladder, puddling trough, drying rows of clay blocks |
| Charcoal burner | smoking turf mound, opened black mound, bark A-frame hut, billets |
| Murex dyers | whitewashed cube house, great shell heap, lead vat under a reed shade |
| Copper mine | adit in the hill with rails, ore sorting table, washing sluice, green tailings |
| Tin mine | timbered shaft with a windlass, spoil heap, round buddle |
| Marble quarry | stepped cut benches across the back, wedge slots, block on a sledge, tripod |
| Stone quarry | cut face on the left, round lime kiln with fire and smoke, heaps of burnt lime |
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
- **Battles:** squads and soldiers live on the world map itself, with land pathfinding over hexes and free movement within them.
- **Saves:** from M3 onward. Version 6 writes the terrain packed and compressed. A version 5 save, with one character per tile, still loads.

## 12. Milestones

> Battles (M4, M5) are **postponed** by choice; the economy milestones come first.

| # | Milestone | Proves |
|---|---|---|
| M1 | Hex island, camera (scroll/zoom), placing and rotating buildings, roads | building feels good |
| M2 | Tier 1–2 economy: 3 chains, houses, needs, taxes, UI | the economic loop works |
| M3 | Ships, second island, trade route, save/load | trade |
| M4 | Battle prototype on the island map: squads, orders, morale, basic enemy AI (test armies spawned by button) | combat is fun |
| M5 | Link battles to the map: recruit from goods, results change the map | one game, not two |
| M6 | Greek tiers 3–5, gods and favour | depth |
| M7 | The Deep and the Jade isles: 3 tiers, east–west route (**done**) | the second region |
| M8 | Rival AI, heroes, Kraken and mythic events, sea battles (**pirates, Kraken, warships done**) | the full loop |

## 13. Open questions

- Working title
- Win condition / campaign vs sandbox
- Eastern spiritual system
- Multiplayer (assume **no**)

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
- **The line over the bar** says what is in hand and its keys, and, as soon as the mouse is somewhere it can't go, why not, in red (`why_not` in `main.gd`). News shows there for seven seconds.
- **Moving buildings** is free, on the same island, and keeps people, goods and progress. Roads, the harbour and pirate buildings can't be moved.
- `tests/test_bar.gd` plays through all of this. Screenshots: `--menu N` opens the menu at a tier (0 closes it), `--tool <id>` takes a tool or building in hand.
- **Building icons:** hand-drawn pictures of each building's work, not of the whole building (see **Hand-drawn icons** in section 10). They nearly fill their buttons; the hotkey number has an outline so it reads over them.
- **UI size:** the HUD is laid out for 1280×720. On bigger windows it grows only a third as fast as the window (1.17× at 1080p, 1.67× at 4K), so panels keep roughly the same physical size and leave more of the island in view. Smaller windows still shrink it. A setting makes it smaller or bigger (0.85 to 1.3), but never so big that less than 1200×684 is left to lay it out in (`HUD_ROOM`), so in a small window Large and Huge come out alike.
- `tests/test_ui.gd` checks the words, the contrast of every palette, all cards and panels, that nothing lies over anything else in four window sizes, and changing the colours.

**Game menu (Esc, or Menu in the corner; `scripts/game_menu.gd`, 2026-12-19):**
- **Esc closes one thing at a time:** the production screen, the storage panel, the road or tool in hand, the selection, the building menu. With nothing left to close it opens the game menu; there, Esc goes straight back to the game.
- The game stands still while it is open, the HUD is away, and no key reaches the game (F11 does). It goes on at the speed it had.
- **Left:** Continue, Save game, Load game, New game, Settings, Controls, Quit game. **Right:** the page.
  - **First page:** a picture of what was on the screen, highest tier, gold, people by tier, time played, when the game was last saved (in red after ten minutes, or if never).
  - **Save and load:** every save with its picture, date, time played, tier, people and gold, newest first. Any number of them. Overwrite, load and delete sit on each; saves of older versions are listed but can only be deleted.
  - **New game:** the same islands from the start, normal or sandbox.
  - **Controls:** every key. A new key goes into `GameMenu.KEYS` too.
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
  - **Made:** what its workshops make at the speed they work right now.
  - **Used:** what the houses eat plus what other workshops use as inputs.
  - **Change:** made minus used.
  - **Workshops:** how many make it, with a red ! if one of them has a problem.
  - **In storage.**
- **Steady numbers:** rates come from the buildings, not from carriers arriving, so they don't jump. A workshop's speed is its staffing × the fields or forest in its area × its god's favour (`Economy.speed`), the same number production itself uses. Any bonus or penalty moves the screen at once.
- **Hover a row** for the good's card, with the split between houses and workshops.
- **Foot:** the island's taxes, its upkeep and what is left.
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

## Tier 2 villas
Perioikoi live in villas that fill all four hexes of the plot:
- **Back hex:** the family house, in one of three forms:
  - **Two storeys:** an upper floor on one end and a side terrace on the other, reached by an outside stair.
  - **Roof terrace:** a single storey whose whole flat roof is a terrace to walk on, reached by the outside stair. It has a parapet all round, a vine pergola over a table and stools, potted plants and a washing line.
  - **Long villa:** no upper floor. A deep gabled main wing runs across the back, with a lower gabled wing at one side and a tall chimney.
- **Portico:** a row of marble columns under a tiled lean-to, running along the front of the house.
- **Garden:** each house form has its own kind of garden, laid out differently, not just with a different fountain:
  - **Two storeys, formal parterre:** a paved cross with four flower beds of clipped box round a tiered fountain. A spring house (krene) on one side has a bronze lion head pouring into a marble basin and a runnel to the garden. A citrus row with a marble bench is on the other side. At the front: a vine pergola over a table, and amphorae.
  - **Roof terrace, kitchen garden (kepos):** a gravel walk with a long pool and a statue between myrtle hedges. On one side: beds of cabbages, onions and beans on canes, a marble wellhead with its bucket, and a fig. On the other: lavender, thyme, sage and rosemary beds, straw beehives, and pomegranate trees. At the front: baskets of the day's pickings, a hoe and a bench.
  - **Long villa, wild grove:** stepping stones wind to an irregular lily pond, fed by a rill from a rock grotto with ferns. A plane tree shades a curved marble bench. Laurels stand round a small altar, with wildflowers through the grass. At the front: a whitewashed dovecote with doves, and a herm.
- **Front:** every villa has a paved walk to a pillared gate, with low walls and cypresses at the corners.
- **Looks:** each house form has its own colour (whitewash, cream, honey stone) and its own garden. The roof terrace villa is mirrored.

## Balance approved (user, 2026-12-20)
"The balancing is very good right now", because the surplus pays for building costs. This replaces the 15-25% profit goal and the older tier tables above; `data/gamerules.cfg` holds the real numbers. Supplied towns in `tests/test_balance.gd`:

**Test towns are sized from the rules sheet** (2026-12-22): `sized()` in the test gives every good the houses need its producers, with 10% to spare, and enough lower-tier houses to staff them. Then it expects every house full, apart from the optional needs. The exact-gold reference towns at the end of the test compare only while the sheet's hash is the recorded one (`RULES_HASH`); after an edit they print the new numbers to record.

**Tier 2 needs pottery and the agora** (user, 2026-12-22: "make pottery and agora required to move up from t2"). In the rules sheet `[tier2.pottery]` and `[tier2.agora]` are no longer optional: a Perioikoi house is ready at 13 residents, with fish, olives, bread, chitons, clay pots and an agora in reach all met. Clay pit, potter and agora all unlock at tier 2, so nothing it needs is locked. Tier 3 keeps the agora as a bonus. In the test town (24 villas, sized from the sheet with a clay pit, a potter and an agora) tier 2 makes +412 gold a minute (it was +318), because clay pots pay 6 gold and the agora 3 per house.

**Workshops the neighbours like** (user, 2026-12-22: "buildings like the bakery and the pottery to give buffs to the houses. these buffs should be optional and increase income an people a little bit like 1 and 1 for each house"). A bakery or a potter within 8 tiles (`reach` in the rules sheet, which may now set reach for any building) is an optional service need of Greek tiers 2–5: +1 resident and +1 gold a minute for every house in reach. It is not needed to move up. The workshop counts only while it works: staffed, and not waiting for flour or clay (review, 2026-12-22). A house is ready to move up only once every need it can't do without is met: bonuses fill it up but never stand in for a missing need.
- **House panel:** "Nice to have" is now one row of pictures, faded while a need isn't met and lit while it is, each with its card. Bars for them made tier-3 houses too tall at 1280×720.
- **Workshop panel:** a workshop with a reach shows how many houses are in it and one "Gives" line for all the tiers that get the same thing.

**Tier-2 chains cost less to run** (user, 2026-12-22: "fix the tier 2 to make more money, take away a bit of the production chains gold"). Upkeep: grain farm 25 → 20, mill 50 → 40, bakery 60 → 45, weaver 40 → 35, tailor 40 → 35. In the 24-villa test town the bread chain then earns +43 a minute over its upkeep (it was +8), and the chiton chain +92 (it was +82).

| Town (from `sized`) | Net gold / min | One chain fewer or more |
|---|---|---|
| 30 tier-1 houses, 1 fishery, 2 groves | +48 | no fishery: +25 |
| 24 villas and 29 tier-1 houses, 1 bread and 1 chiton chain | +318 (was +273) | no bread: +276; one more chiton chain: +219 |
| 24 Spartiate houses, 8 villas, 30 tier-1 houses, 1 chain of each | +867 (was +822) | one wine chain fewer: +629 |

- **Stone:** 1 limestone quarry (3 a minute) supplies 2 stonemasons, each using 1.5 limestone and making 1.5 poros a minute (user, 2026-12-20).

## Rules sheet (2026-12-18)
- **Every number the player may tweak is in `data/gamerules.cfg`**: start gold and wood, each tier (residents, tax per resident, upgrade cost), each need (`per_house`, `residents`, `tax`, `optional`, `service`), and each building (`unlock`, `cost`, `upkeep`, `workers`, `worker_tier`, `seconds`, `uses`, `makes`, `fields`, `field_radius`). Edit, save, restart. `buildings.json` keeps only looks, footprint and ground; `tiers.json` is gone. World.rules() reads the sheet line by line, because it is edited by hand (2026-12-19, after a comma went missing twice): a comma left out between two goods and a decimal comma (0,3) are put right, and any other line that makes no sense is named in a message box, instead of a game that doesn't start. Numbers come back as floats, as JSON gave them.
- Tests read prices from the sheet instead of hard-coding them, so tweaking it doesn't break them.
- **Consumption is per house**, however many people live in it. Tier 1: 0.2 fish and 0.13 olives a minute per house (was 0.3 and 0.2): one fishery or grove feeds about 15 houses.
- **Taxes:** residents x the tier's tax, plus a flat amount of gold for each need met (tier 1: fish +1, olives +1, temple +2). Cards show "+1 gold", not "+50% tax".
- **Fields belong to their farm:** a field, patch or planted tree is owned by the newest producer of its kind in reach that still wants fields (saved as "owner"). A producer works its own fields first, then unowned ones (natural forest, fields of a torn-down farm). A new farm placed right beside an old one keeps its own.
- **Tier 2** opens linen (flax, weaver) and stone (limestone quarry, stonemason) at once. Grain farm, mill and bakery cost 2 poros each, so they show grey until there is stone: build buttons are grey whenever the island in view can't pay (darker with a lock when locked). Tier 2 wants **clay pots** (pottery). They were a bonus until 2026-12-22; now tier 2 needs them, and an agora in reach, to move up (see "Tier 2 needs pottery and the agora").
- **Tier 3** unlocks the charcoal burner, vineyard, winepress, olive press, the diagrammata chain (goat farm, parchment maker, architects' guild), copper mine, sculptor and marble quarry; statues are a tier-3 bonus.
- **Tier 4** unlocks the sheep farm, murex fishery and dye works (user, 2026-12-20). Olive press and diagrammata moved from tier 2 to 3 the same day; Athena's offering of oil can therefore only be made from tier 3.
- **Tier 2 menu order** (user, 2026-12-18): Linen → Stone (with the stone road) → Food → Sails & ships → Town (agora) → Pottery last. Set in BottomBar.ORDER; hotkeys and the tier card's "Unlocks" follow it. Buildings it doesn't name still show by category.
- **Tier 3 menu order** (user, 2026-12-20): Wine & oil → Tools → Plans (goats, parchment, architects) → Baths & gymnasium → Statues → Bronze → Army. What Spartiates need first, then what moving up needs, then bonuses, then later tiers' goods.

## Building the game to share (2026-12-20)
- `build.bat` makes both: `build/game_name_placeholder.zip` (Windows) and `build/game_name_placeholder_mac.zip` (Mac, Apple chips from macOS 13 and Intel from macOS 11).
- The Mac build needs `macos.zip` from Godot's official 4.8 export templates in `tools/godot/`. It is signed ad hoc, not by Apple, so on the first start macOS blocks it: System Settings → Privacy & Security → Open Anyway.
- Anything several threads share (tree forms, noises) is made in `Wild.prepare` before they start; making the tree forms inside the threads is the likely cause of an occasional crash at the start.

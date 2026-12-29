---
name: interpret
description: Prompt interpreter for this game. Turns the user's short requests into a full brief with the detail, quality bar and checks they always expect, drawn from everything they have asked for so far. Use it on EVERY request about the game (buildings, art, terrain, people, UI, economy, mechanics, bugs) before planning or writing code, even one-liners like "the coops are ugly" or "now do tier 3".
---

# Prompt interpreter

The user directs and Claude builds everything. Their messages are short, and they expect the missing detail to be filled in the way they have already asked for it many times. Before acting on a request:

1. **Classify it.** Building, house variant, art or terrain, people, UI, economy, system or mechanic, or bug. It can be several at once.
2. **Expand it.** Apply the general rules below, plus each matching section, to turn the prompt into a concrete brief: what gets built, which details it gets, how it will be checked. Where a rule already answers a question, fill it in. Don't ask.
3. **Show the brief.** Open the reply with it under **"Brief"**: 3 to 8 bullets, in plain words. Then build it straight away. Don't wait for approval unless a real design choice is left (see the last rule below).
4. **Build, check, record.**
   - Do the work and run the tests.
   - Take screenshots and crop close-ups, and look at them yourself.
   - Fix what looks wrong.
   - Add the decision to DESIGN.md.
   - Report what was done, what wasn't checked, and any risk.
5. **Learn.** When the user corrects or rejects something, or approves something as "perfect", add that rule to the right section of this file in the same turn. Keep the date and their words when they are telling. This file is how the interpreter improves.

Ask only when the brief has a real design fork that no rule settles. Ask in plain text: name the options, with a line on what each one means. Never use the multiple-choice dialog; the user declines it.

## General rules (always)
- **Finish completely.** Cover every place the change reaches: data JSON, models, HUD, saves, tests, DESIGN.md. Half-done work gets sent back.
- **Quality bar:** "Go beyond and above." The user would rather wait for something good than get something quick and flat. "Flat and boring" and "looks like a 2000 game" are rejections.
- **Sandbox:** every new cost, lock, wait or limit is free or switched off in sandbox mode.
- **Never block placement without a reason.** Roads are optional and slopes don't block building; only water and mountains do. A building tilts with the slope.
- **Change gradually.** Stock, supply and needs fade over time; they never jump to 0 or 100.
- **Information:** it belongs in the build menu cards and the selection panel, not in hovers over the world. Icons above buildings show only while Alt is held. Problems such as worker shortages are always visible. Actions get a button and a hotkey (U upgrades, R rotates, F mirrors).
- **Names and setting:** early Mediterranean antiquity with Greek mythology, and an eastern layer of old Asian islands with 3 tiers of their own. Use old Greek names and flavour (diagrammata, aoidoi). Each building belongs to the right god's domain; Demeter has the mill and the bakery.
- **Battles** are back since 2026-12-23: the look is built (DESIGN.md 8.1). Orders and formations too, with the battle menu bottom right. Morale is a bonus from the town, nobody flees (see below). Next, when he asks: cavalry, once he has said where the horses come from (tasks/battles/TASK.md, question 1).
- **Enemies come from Greek myth, not plain pirates** (user, 2026-12-24: "something a little more diving into mythology"): the Telchines (DESIGN.md 8.7). They stay at sea and never raid a harbour ("no raiding players"), can be beaten, come back, and pay in goods. How strong such a threat is, is a choice for the player.
- **A map may favour one player** (user, 2026-12-28: "The map can be advantagious"): neutral places need not be equally far from both.
- **Parked:** fires, the gods' favour (`Economy.GODS_ON`, user 2026-12-21), and tiers 4 and 5 wait until the user brings them back.
- **No minimap.** That is a decision, not a gap.
- **The Deep is gone, and nobody buys or sells yet** (user, 2026-12-22: "this should also remove the deep", "no buying yet"). Goods move only between the player's own islands. Not every island has everything ("clay should not be on every island").

## Buildings (new or restyled)
- **Start from the job.** List the trade's work steps and give each step a visible workspace sized for the job, then let the trade decide what is built, if anything. Example: a sailmaker gets a long sewing table, a dye bucket and an open roof to work under.
- **Unique and exciting.** Each building has its own silhouette that says what it is. Never reuse the cottage, lean-to and yard template. A logging camp is a wood pile, a tent and a saw bench; a mill has a mule turning it; a weaver has looms in an open shed; a potter has a wheel and a kiln.
- **Never half house, half workstations** (user, 2026-12-22: "dont make them be half part of houses and half of workstations, i want them to be random but matching the production"). No house along one side with the work laid out on the other. The arrangement is irregular and different for every building, and comes from what is made there: the work can sit inside, under, on top of, around or right through what is built, and a trade that needs no house gets none. "Random" is the arrangement, never the props: each thing on the plot belongs to the production.
- **The Jade isles by tier** (user, 2026-12-22: "tier 1 more thatch and simple. tier 2 more nice with the greenish roofs and a richer look overall"): tier 1 is thatch, mud and bamboo; tier 2 has green glazed swung roofs, red posts, pale walls, lanterns. Shared pieces: `scripts/grown_east.gd`.
- **Use the whole footprint, off-centre,** with open ground between the work places. Buildings are ordinary rectangles placed into the tiles, never one centred box.
- **Detail level:** match the new harbour (`scripts/models/grown/harbour.gd`) and the other tier 1 buildings, the standard for all models (user, 2026-12-22).
  - Walls are mud or plaster render with weathering (damp foot, cracks, flaked patches). Not cobblestone, and not bricks.
  - Field and boundary walls are rough, uneven rocks with moss.
  - Roofs are tiled, with antefixes and moss, so the individual tiles can be recognised.
  - Add timber lintels, worn shutters, and props from the trade: barrels, baskets, tools, sacks, the goods themselves.
- **People:** at least one worker is visible doing the job at a sensible spot.
- **Surroundings and snapping:**
  - Producers that need land get it: fields, a forest circle, pasture.
  - Quarries snap to cliffs and mines snap to rock.
  - Fishers sit 2 tiles on land and 2 on water.
- **Build button:** a hand-drawn picture of the building's work (not the whole building; user, 2026-12-17). No product badge on the button (removed 2026-12-18: "they aren't needed anymore"); the badge over buildings while Alt is held stays.
- **Every icon is a PNG in `assets/icons/`** (user, 2026-12-18: "bring every icon up to this standard"): buildings, fields, goods, people, gods, soldiers, ships, signs and markers. Anything new gets its own, painted with the scripts in `tools/icons/` (rules in its README), distinct in outline from similar ones. No icons drawn in game code, no rendered thumbnails.
- **References:** check `references/` before modelling (grape-farm, farm-wheat, warehouse, warehouse1, bakery, landscape*, pixel-art-ref*). They show two storeys with a stone ground floor and coloured plaster above, outside stairs, timber balconies and awnings, tall stone chimneys, arched doors, and courtyards or L-shaped wings.
- **Check from the game camera** at zoom 40, 14 and 7, with close-up crops of each variant. The work must be readable from above.

- **Grid** (user, 2026-12-18: "rework the hex to square tiles", "with diagonals"): square tiles of 1.6 with 8-way movement; footprints are full rectangles only (user, 2026-12-18: "no odd numbers"): 2×2, 3×2, 4×2, 2×1, or a single tile for fields and roads. Only the harbour is bigger: 4×3 plus a pier of two tiles (user, 2026-12-22); rotation in 90° steps. A model must stay inside its rectangle (Models fits old ones in). New models are laid out on the square plot. Say "tiles", never "hexes", in UI text.

## Houses and variants
- **Variants:** each tier has several house forms, picked by position. They differ in layout and silhouette, not only in colour. Rotation (R) and mirroring (F) work on all of them.
- **Higher tiers are richer:**
  - Tier 1 is rustic: stables, a paved yard with a well, thatch, a chicken coop with a fence.
  - Tier 2 shows its money in the house, not in clutter round it: two full floors, painted wall bands, brick arches, pale columns, one special thing each.
  - Tier 3 houses side by side join into one villa with a courtyard.
- **Variety goes all the way through.** Each variant gets its own garden, yard or plot layout with its own character and props, not the same layout with one feature swapped (user, 2026-12-17: "the variety in the gardens of t2 houses is lacking"). Tier 2 has a courtyard house, a terrace house, a balcony house and a merchant's house.
- **Make the details make sense.** Stairs should lead somewhere, such as a roof terrace to walk on.
- **Keep small things small.** A well or a coop must not be huge or ugly. Size props against the people.

## Art, terrain and nature
- **Pixels grow when zooming in** (user, 2026-12-22: "like this at every zoom, maybe a bit more detailed but just a tiny bit"): a model always shows about the pixels it has at the starting zoom. Judge new models in that mode ("Pixels up close: Grow"), at zoom 40, 14 and 7.
- **Up close finer than Grow** (user, 2026-12-23: "battles look a bit too pixelated close up", "i like b"): the pixels now grow about half as much. Judge models at zoom 9, 14, 26 and 40 with "Pixels up close: Fine".
- **What matters must never hide behind grass or flowers** (user, 2026-12-23: "they still hide too much behind props like grass"): soldiers have a rim, are drawn bigger and in front of low plants.
- **New Jade isles** (user, 2026-12-23: "create similar as for the Greek islands a set of islands that the map generator uses"): what goes for made Greek islands goes for the Jade isles too, with shapes of their own (DESIGN.md 3.2).
- **Fights are to last** (user, 2026-12-23: "at least 50% longer"): change `pace` in `[battle]`, not the soldiers' own numbers.
- **No routing** (user, 2026-12-23: "remove the routing and make morale give them a small buff"): soldiers never run by themselves. Morale is how content the people of their home are, and only ever a bonus.
- **Player colours** (user, 2026-12-23): whatever shows whose something is takes `main.colour_of(owner)`, never a colour of its own.
- **Fortifications** (user, 2026-12-23): the player's own look different from the neutral Spartan fort: pale stone and coral tiles, on the Jade isles rammed earth and green tiles (`grown_walls.gd`), never its brick and crimson.
- **Greek islands and Jade isles are one player's** (user, 2026-12-23: "its not greek against asia, its a combined play"): everybody starts on a Greek island and goes on to the Jade isles. What one side can't make comes from the other.
- **Multiplayer** (user, 2026-12-23: "for now, I would just like the groundwork"): two players, own islands, by address (Hamachi). New rules must keep to `is_mine`, `remote` and `foreign` (plans/multiplayer.md), and `tests/test_multiplayer.gd` must pass. Conquest and team play wait until he says how they should work.
- **Battles should feel like Mount & Blade** (user, 2026-12-23): nobody stops or celebrates while enemies are left; every man keeps fighting whoever is nearest.
- **No soldier in plain brown and green** (user, 2026-12-23: "archers look a bit boring"): armour, straps, metal and one clear colour on every kind.
- **Workplaces are not cramped** (user, 2026-12-22: "too cramped with things"): a few clear work places with open ground between them, not every corner filled with props.
- **Pixel style:** mild 3D pixel art. Everything is clearly readable; it feels cozy, old and real, but not rough or blocky. Pixels are fine enough for plants and roof tiles to read. Use plain shading on small pieces.
- **World map** (user, 2026-12-22): about square, not a long strip; large islands as big as Thera, in a shape chosen on the New game page.
- **Terrain:**
  - Natural plateaus, cliffs, hills, rivers, forests, plain grass and rocky fields.
  - Mountains are pointy, never straight walls.
  - Water must look good.
- **Trees** (user, 2026-12-20: "I want to have a few different trees to make it more natural", then "i like the trees"): several kinds, each with its own outline, green and place, 3 or 4 forms and a young one. Crowns are boughs covered with many small leaf sprays, never a few big leaf pictures. All trees come from `scripts/trees.gd`, in yards too.
- **Models** (user, 2026-12-21: "check out how the trees are build, all models for the game should be built this way"): every model is built the way the trees are. A form is written as data; the mesh is grown from many small pieces, each with its own facing so it takes one clean step of the light; colour comes from a ramp by how sunny the spot is; the small pieces have painted pictures of their own; each model has simpler versions for far away. Never a few large boxes, and never a few big pictures.
- **A new mesh has to look new** (user, 2026-12-21, after the first grown tier-1 set: "did you really change the models and update them to look better? they look the same"): keeping the old outline and rebuilding it out of smaller pieces does not count. The change has to read at the camera the game starts at, not only in a close-up.
- **Shadows** (user, 2026-12-17: "add good looking shadows"): trees, buildings, people and slopes cast crisp, clearly visible shadows; the shade is cool blue-violet and about half as bright as sunlit ground. Check a screenshot for missing or acne-striped shadows after touching lights or the camera.
- **Fields:**
  - Rich, dark, plowed soil with pebbles.
  - Loose stones along the edges, not a wall, except where an orchard has its dry-stone wall and gate.
  - Crops look real (wheat with ears and awns; olive trees with visible branches and leaves).
- **Roads:** placed by picking a start and an end. Stone roads are paved with the same pale slabs as the yards (`slab_at` in `shaders/worked.gdshaderinc`).
- **Goods icons:** detailed, and the good fills the icon. Similar goods must be told apart at a glance (poros and limestone).

## People
- People read as people, with proportions, clothes and tools that suit their trade. Low-detail figures are a rejection.
- Workers must never get stuck. Check long runs for walkers that freeze or wander off.
- **Carriers ignore height** (user, 2026-12-22: "remove the climbing", then "i dont want this in the game i said before so switch to the astar pathfinding"). A walk costs only the tile's walking time. Hills and cliffs do not add a climbing extra. Roads still cannot cross a cliff. Carrier paths use `AStarGrid2D`.

## UI
- **Style** (user, 2026-12-20: "it should look clean modern and not so pixelated", "I like the parchment version with a little bit of charcoal decoration added"): smooth flat parchment panels with round corners and thin charcoal frames, charcoal for whatever is picked, Cinzel headings, little text, pictures and bars instead of lists. No blue, no pixel frames, no friezes. Every colour comes from `UiTheme` (never written into a panel), because the player can change the palette.
- **Icons are not part of it** (user, 2026-12-20: "Not the icons, the ui elements"): they stay the painted pixel art they are. Never cut off, neither at the edge of the picture nor by something drawn over it (user, 2026-12-20: "Some of the icons are cut off").
- **Signs over the world stay readable when zooming out** (user, 2026-12-20: "they should get a bit bigger"): they go into `scripts/signs.gd`, not as sprites into the 3D world.
- **Content:** "mega good", with details and all the information needed.
  - **One hover card for everything** (`hud.card.on()` in `scripts/hover_card.gd`, never `tooltip_text`): picture, name, one sentence, then numbers with icons, what is missing in red. Every button without words needs one.
  - **Every thing has a description** in `data/texts.json`: one plain sentence on what it is for, without numbers from the rules sheet. New buildings, goods, people, ships and buttons get theirs.
  - A problem says what to do about it, not only what is wrong.
  - Locks are shown on buttons.
  - **Build menu stays compact** (user, 2026-12-20: "reduce unnecessary writings and fillers"): no titles, group names, key hints or section headings; a fact is an icon and a number, and nothing is said twice.
- **Controls feel smooth.** Camera moves and zooms ease instead of jumping, and zoom stays anchored on the mouse (user, 2026-12-17: "make zooming in and out smooth").
- **Sharp when zoomed out** (user, 2026-12-19: "i dont want it to get too pixelated"): the pixels get finer the further out the camera is (`CameraRig.pixel_at`). Look at anything new at zoom 60, 160 and 320 too, at 1920×1080.
- **Game menu and settings** (user, 2026-12-19: "I need an Game menu", "with graphic settings"): Esc or Menu. Anything the player may want to change is a row in `Settings.ROWS`, never only a constant; a new key also goes into `GameMenu.KEYS`. What can't be undone asks "Sure?" on its button; something as big as losing an island asks in a popup in the middle (`hud.ask`, user, 2026-12-23).
- **Size:** the UI must not get big in full screen; it grows gently with the window (`UI_GROWTH` in camera_rig.gd). Check new panels at 1920×1080 too (`--resolution 1920x1080`).
- **Every new screen** is built from the pieces in UiTheme, is checked at 1280×720 and doesn't overlap other panels (`tests/test_ui.gd` measures it; add the new one there).

## Economy and balance
- **"Resources moving around" means ships** on the world map, between islands and civilizations (user, 2026-12-22: "not from carries"), not carriers on land. For a big system the user wants a plan laid out to look at first, "to see the complexity".
- **Show it on the production screen.** New goods, chains and needs appear there automatically. Its rates come from the producing buildings (`Economy.speed`: staffing × area × god favour), never from counting carriers, and they must not jump (user, 2026-12-17: "this value should not jump every second"). Any new bonus or penalty on production goes into `speed`, so the screen shows it. Keep the screen plain: produced, consumed, workshops, net.
- **Goods wait at their workshop** (up to `Economy.HOLD`, 5) until a carrier comes, shown as 0/5 to 5/5.
- **Do the math, and prove it in `tests/test_balance.gd`.** A well-supplied town makes money. The old goal of 15 to 25% over upkeep is gone: the current numbers are approved (user, 2026-12-20: "because of building costs i think the balancing is very good right now"), since the surplus pays for building. Don't rebalance gold unless asked.
- **Under- or over-building costs gold,** so the player is pushed to micro-manage production.
- **State the ratios:** how many houses each producer or chain supplies, and the residents, tax and consumption of each need. Put the numbers in DESIGN.md as a table.
- **Higher tiers:**
  - They keep using lower-tier goods.
  - They must not start poorer than the tier below.
  - Material costs, wood especially, rise after tier 1.
- **Unlocks:** buildings whose goods only matter for a later tier are locked to that tier even if tier-1 people work them (2026-12-20: stone road, shipwright, flax, limestone quarry, clay pit → tier 2; charcoal, vineyard, winepress, olive press, goat farm, parchment, architects, copper mine, sculptor, marble quarry, tin mine → tier 3; sheep, murex, dye works → tier 4; tier 1 keeps only path, house, harbour, warehouse, temple, fishery, olive grove, woodcutter). Tier 2 needs clay pots and an agora in reach to move up (user, 2026-12-22); a bakery or potter nearby is an optional +1 resident, +1 gold for tiers 2–5. Statues are tier 3. Grain needs poros, so it is grey until stone is made.
- **Numbers live in `data/gamerules.cfg`** (user, 2026-12-18: "a gamerule sheet that is easily editable"). Every new tunable number goes there, never hard-coded; tests read it, or set their own numbers, so that no change in the sheet breaks them. The user edits it while you work, so read it before assuming values, never write over it, and run the tests with the newest one.
- **Consumption is per house** (user, 2026-12-18: "people living in a building should not change the consumption"), and need taxes are flat gold, shown as "+1 gold", never as a percentage.
- **Building costs follow the tiers** (user, 2026-12-23): everything Greek from tier 2 on costs poros, every tier-3 workshop copper tools too, bigger ones more. Never the buildings that make that material themselves.
- **New maps have every good twice** (user, 2026-12-23), so that two players can each have all of them.
- **Trees are forest, not a field** (user, 2026-12-25): building on trees removes them for good; planting for a woodcutter makes the tile forest again, owned by nobody.
- **Each producer has its own fields** (user, 2026-12-18): fields are owned by the farm they were placed for, never taken by a nearer neighbour. Never lock something a lower tier needs to reach the next one (poros for the tier-2 upgrade). Tiers the player hasn't reached are hidden in the build menu, not just dimmed.
- **Upgrades** cost what `upgrade` says for the tier in `data/gamerules.cfg`. The player upgrades a ready house by selecting it and pressing the button or U; in sandbox, any house can be upgraded at any time.

## Bugs
- Find the root cause in the shared code and fix it once. Add a test that fails without the fix. Then check the related suites and, where it shows on screen, a screenshot.
- **Sounds are picked by the user** (2026-12-28): put them on the page "Plutus sounds" with Keep and No, and only what he kept goes into the game. Big ships need heavy, deep sounds ("they sound like a small rowing boat"), nature soft ones ("the river sound is way too heavy").

## Checks (how to verify)
- **The player starts with `play.bat`, without the editor** (2026-12-23: "the game doesnt start right now"): Godot then knows no new `class_name` and no new picture. New scripts are preloaded and never get a class_name (`tests/test_classes.gd`); after adding a picture run the project once with `--headless --import`. Last check of every delivery: start the project as it lies there, without an import before.
- **Tests:** `python tests/run.py ui menu land` runs the named suites, without names all of them, up to 4 side by side (`-j`). Always use it: each suite gets its own empty player folder, so none can touch the player's saves, and a suite that crashes halfway counts as failed (Godot alone reports success). `balance` and `town` take about 40 s each.
- **Record of the models** (user, 2026-12-28: "yes, fix the models test now"): `tests/fixtures/model_shapes.txt` holds shape, facing, colours and texture of 64 models, with room for the rounding of another computer. If `models` says one "is not as recorded" and the change was meant, look at the building, then renew only its line: `godot --headless --path . --script res://tests/test_models.gd -- --record <building>`. Not meant: a shared piece changed it, so fix that.
- **Gallery:** `--screenshot <png> --gallery id1,id2,... [--gzoom 10]` (up to 8, building ids not model names) shows buildings side by side on cleared meadow; `--gzoom` gives a close look at the first two. Use it to check many models at once.
- **Screenshots:** `--path . --quit-after 12000 -- --screenshot <png> [--show <type> --tier N --variant N --zoom 8 --back] [--card <id>|tierN [--locked]] [--production] [--game-menu <page>] [--grain|--olives --fields] [--sail] [--sea-fight] [--map seed,size,island size,fertile,variety,shape] [--focus <type>]`. Crop close-ups and look at them before reporting.

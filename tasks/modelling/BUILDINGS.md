# The buildings

One entry each. Read yours, and glance at its neighbours so that yours stays different.

**How to read an entry**

- Heading: model name (the file) · building · plot · tier.
- **Outline:** what can be told at zoom 40.
- **Tiles:** what stands where. Letters as in `KIT.md`: the back row first, the front row last. A mass over two tiles is written "A+B". Every letter is in use.
- **Only here:** the signature, built in the model's own file.
- **Props**, **Accent** (one or two things in that colour), **Worker** (what he does; the animation is fixed in `buildings.json`).
- **Check:** what the test allows.

Walls, roofs and props come from the kit. Where nothing is said about plants: one tree or two bushes in the outer corners.

---

# Tier 1

**Done on 2026-12-22, all in `scripts/models/grown/`, and the standard for every building after them** (user: "done same as the new harbour"). The layouts are described at the top of each file: `harbour.gd`, `storehouse.gd`, `temple.gd`, `fishery.gd`, `olivehut.gd`, `house1.gd` (four looks), `lumberjack.gd`. Their shared walls, roofs and goods are in `scripts/grown_parts.gd`: use those, don't draw your own. The entries below for tiers 2 and up were written before; where they ask for a full plot or grey paving, the user's words of 2026-12-22 in STYLE.md win.

---

# Tier 2

### house, tier 2 · done on 2026-12-22

`scripts/models/grown/house2.gd`, planned with the user: courtyard house, terrace house, balcony house, merchant's house. A house keeps the number of its look when it moves up a tier, so look N of tier 3 has to be the same family as look N here.

### the 13 workplaces · done on 2026-12-22

`agora`, `shipwright`, `barn`, `mill`, `bakery`, `flaxhut`, `weaver`, `tailor`, `sailmaker`, `clayshed`, `potter`, `limequarry`, `stonemason`, each in `scripts/models/grown/`, its layout at the top of its file. What they share beside walls and roofs (ox, mule, stall, loom, table, vase, stook, tunic, tripod, open hall) is in `scripts/grown_things.gd`. The rule they follow: one big thing to know it by, two or three smaller ones, open ground.

---

# Tier 3

### house, tier 3 · done on 2026-12-22

`scripts/models/grown/house3.gd`: tier 3 houses side by side join into one villa of up to four (`World.join_villas`), with a courtyard. Tiers 4 and 5 stay in the villa and look the same until the user gives them a look of their own.

### vinehut · Vineyard · 2x2 · tier 3

- **Outline:** a tall narrow stone house, a long low wing beside it. See `references/grape-farm.jpg`.
- **Tiles:** B the house, field stone, two storeys, steep roof, vine up its front. A the wing, lower, big barrels in its open front. C the treading vat, a stone round of 1.2, purple inside, a frame with ropes to hold on to. D two short rows of vines on wires, crates of grapes at their end.
- **Only here:** the treading vat. **Accent:** purple. **Worker:** harvests, at the vines.
- **Props:** crates, baskets for the back, a cart with a barrel.

### winepress · Winepress · 2x2 · tier 3

- **Outline:** a huge lever beam sticking out of an open hall.
- **Tiles:** A+B an open hall, tiled, on six posts; in it the press: a beam 2.6 long, hinged in the back wall, weighed down by a hanging stone at its end. C a row of big storage jars sunk to their shoulders in the ground. D a cellar entrance: a mound with a stone arch and steps going down, barrels before it.
- **Only here:** beam and stone. **Accent:** red-purple juice. **Worker:** stirs, at the collecting basin.
- **Props:** amphorae in a rack, a jug and cups on a barrel, funnel, straw baskets.

### olivepress · Olive press · 2x2 · tier 3

- **Outline:** a round stone house with a cone roof.
- **Tiles:** A+(half of B) the round house, 1.8 across, straw cone. Rest of B a screw press under a small roof, a tower of round mats in it. C three settling basins, each lower than the one before, green-gold oil running through. D amphorae in three rows in a sand bed, a small counter with lamps.
- **Only here:** the three stepped basins. **Accent:** golden green oil. **Worker:** stirs, at the middle basin.
- **Props:** round mats in piles, oil lamps, dipper, a donkey.

### goathut · Goat farm · 2x2 · tier 3

- **Outline:** a rock with goats standing on it.
- **Tiles:** A a stone hut built against the rock, turf roof, a goat on it. B the rock, 1.1 high, ledges, two goats. C a milking stand and a cheese press under a reed roof. D a wattle pen, hay rack, four goats.
- **Only here:** goats on rock and roof. **Accent:** red ribbon and bell of the lead goat. **Worker:** carries, a pail.
- **Props:** cheeses on a hanging board, pails, trough, hides over the fence.

### parchmenter · Parchment maker · 2x2 · tier 3

- **Outline:** five upright frames with stretched, glowing hides.
- **Tiles:** A a narrow two-storey house, louvred drying loft on top. B a lime pit with a hide on a pole, a beam to scrape on. C+D the frames: two rows on a paved place, the sun shining through the hides, different sizes.
- **Only here:** the frames. **Accent:** warm yellow light through the skin. **Worker:** scrapes at a frame.
- **Props:** half-moon knife, rolls in a basket, tub, table with cut sheets.

### architects · Architects' guild · 3x2 · tier 3

- **Outline:** a marble hall with a big wooden model of a temple in front.
- **Tiles:** A+B the hall: six columns in front, wide steps, drawings on the wall behind. C a round reading room with a dome and a hole in its top. D a real crane, small, holding a column drum. E the model on a table 1.3 wide, people-high, half its roof off. F a drawing floor: marble with lines of a plan cut in, a big wooden compass standing on it.
- **Only here:** the model and the giant compass. **Accent:** blue ink. **Worker:** writes, before the model.
- **Props:** scroll racks, stools, three column capitals (Doric, Ionic, Corinthian) in a row.

### kiln · Charcoal burner · 2x2 · tier 3

- **Outline:** two black smoking domes.
- **Tiles:** B a big mound of earth and turf, 1.3 high, smoke from its top, ladder on it. C a second one, open, half built: the logs stand on end in a ring. A a pointed bark hut, a bench. D black sacks and heaps of coal, a barrow, a rake.
- **Only here:** closed and open mound side by side. **Accent:** a red glow in two vent holes. **Worker:** digs, at the big mound.
- **Props:** log stack, water butt, long poker.

### coppermine · Copper mine · 2x2 · tier 3

- **Outline:** a timbered mouth in a green-stained heap.
- **Tiles:** **B lies against the rock.** B the mouth: heavy timbers, dark inside, green veins in the stone round it. A a wheel with a rope over a shaft, 1.6 high. C rails of planks running out, a cart with green ore. D a washing table with running water, heaps of ore, a shed for tools.
- **Only here:** the rope wheel. **Accent:** green ore. **Worker:** digs, beside the mouth.
- **Props:** lamps, picks, baskets, pit props stacked.

### smelter · Copper smelter · 3x2 · tier 3

- **Outline:** a row of three furnaces, one very tall chimney.
- **Tiles:** A+B the furnace house: thick clay walls, three glowing arches to the front, a shingle roof with gaps for smoke. C the chimney, 3.0 high, stone at its foot, clay above. D ore store in three wooden bays, coal and ore. E the casting floor: ingots shaped like ox hides, some still glowing. F two big bellows on a frame, a man-high water wheel beside them in a stone channel.
- **Only here:** ox-hide ingots and the row of arches. **Accent:** glow, copper red. **Worker:** hammers, at the ingots.
- **Props:** tongs, ladles, slag heap, barrow, water tub.

### toolsmith · Toolsmith · 2x2 · tier 3

- **Outline:** a deep porch with a glowing forge, tools hanging all along the eave.
- **Tiles:** A+B a stone workshop with a wide open porch on timber posts, the forge under a hood in the middle, chimney at the right end. C the anvil on a stump, a grindstone with treadle. D the sale: a rack with scythes, axes, saws, a ploughshare on a stand.
- **Only here:** the wall of tools. **Accent:** glow. **Worker:** hammers, at the anvil.
- **Props:** bellows, quench tub, coal basket, horseshoes, a broken cart waiting.

### quarry · Marble quarry · 2x2 · tier 3

- **Outline:** a gleaming white wall with a half-freed column lying in it.
- **Tiles:** **B lies against the cliff.** B+A the face, 1.7 high, in two big benches, white with grey veins, a rope saw working through it. C a rough statue lying on its back, half cut out (as on Naxos). D a loading ramp, a block on a low wagon with solid wheels.
- **Only here:** the lying statue. **Accent:** white marble (may be up to v 0.97). **Worker:** digs, on the lower bench.
- **Props:** levers, wedges, a water jar for the saw, sun sail on poles.

### sculptor · Sculptor · 2x2 · tier 3

- **Outline:** a giant half-finished statue in a scaffold.
- **Tiles:** A+C a studio with one side open and a high roof window, plaster models on shelves. B the giant: 2.3 high, the upper half a finished hero, the lower half rough block, scaffold and ladder round it. D the garden of finished works: a horse's head, a bust, a youth, on bases between clipped hedges.
- **Only here:** the half-finished giant. **Accent:** painted parts, blue and red (Greek statues were coloured). **Worker:** hammers, at the giant's knee.
- **Props:** chisels on a bench, chips, bowls of colour.

### tinmine · Tin mine · 2x2 · tier 3

- **Outline:** a tower of beams with a stepped wooden flume running down.
- **Tiles:** **B lies against the rock.** B a low mouth in grey rock. A a headframe of crossed beams, 2.0 high, a bucket on a chain. D+C the flume: a channel on trestles falling from right to left, water in it, into three settling tubs.
- **Only here:** the flume. **Accent:** silver-grey ore. **Worker:** digs, at the tubs.
- **Props:** sieves, sacks of sand, a miner's hut roof of turf, lamp.

### foundry · Bronze foundry · 3x2 · tier 3

Must not look like the smelter, as it does today.

- **Outline:** a round furnace tower with a gallery, a crucible hanging before it.
- **Tiles:** B the furnace: a round tower, 2.4 high, iron bands, a gallery with stairs, glow at its foot. A a store with two wide doors: copper left, tin right, so one sees what goes in. C a polishing porch: helmets, bowls, a mirror. D the moulds: clay moulds in a sand pit. E the pour: a crucible in a swinging frame over a mould. F a finished bronze bull on rollers.
- **Only here:** the swinging crucible and the bronze bull. **Accent:** polished bronze. **Worker:** hammers, at a mould.
- **Props:** tongs, coal, broken old bronze in a basket, bell.

### barracks · Barracks · 3x2 · tier 3

- **Outline:** a square of low red-roofed rooms round a sand yard, a gate tower.
- **Tiles:** A+B+C a long row of rooms with a porch, bunks behind the doors. D the gate tower, two storeys, red banner. E the yard: sand, a ring, three wooden posts dressed as enemies. F racks of spears and shields, a trophy: a helmet and armour on a post.
- **Only here:** straw enemies and the trophy. **Accent:** red banners with a gold lambda. **Worker:** waves (drills), in E.
- **Props:** shields with emblems, benches, a big cauldron (black broth), drum.

### armoury · Armourer · 2x2 · tier 3

- **Outline:** a row of gleaming cuirasses and helmets on stands.
- **Tiles:** A the forge, a stone cube with a hip roof and a fat chimney. B the fitting porch with two columns, a mirror. C+D the display: six stands in two rows with cuirass, helmet and greaves, a great round shield 0.9 across on a frame, being painted.
- **Only here:** the armour on parade. **Accent:** bronze and red crests. **Worker:** hammers a helmet on a post.
- **Props:** leather straps on a rack, a barrel of scales, hammer row.

### bowyer · Bowyer · 2x2 · tier 3

- **Outline:** a shooting lane with round straw targets.
- **Tiles:** A a slim timbered house, staves leaning all along its wall. C the bench under an awning, a half-bent bow in the clamp. B+D the lane, running from the front to the back: three targets on stands before a bank of earth, arrows in them.
- **Only here:** the lane. **Accent:** red and white targets. **Worker:** stirs the glue pot, at C.
- **Props:** arrows in tall jars, bundles of feathers, horns, a goose.

### watchtower · Watchtower · 2x1 · tier 3

- **Outline:** a slim tower with a fire basket, the tallest thing in town.
- **Tiles:** A the tower, 3.0 high, stone below, plaster above, an open platform with a red roof on four posts, a beacon in an iron basket on its corner. B a guard room with a flat roof, stairs over it into the tower, a bell on a frame.
- **Only here:** the beacon. **Accent:** glow, red flag. **Worker:** waves, before the door.
- **Props:** spear rack, wood stack, water jar, horn on a hook.

### stockade · Pirate stockade · 3x2 · enemies

- **Outline:** a wall of sharpened trunks, a black flag, a ship's hull made into a house.
- **Tiles:** A a lookout on four crooked legs, ladder. B the captain's house: a ship's stern set upright on land, windows glowing. C a palm-thatched den. D the gate: two trunks, a skull of an ox, a drawbridge. E loot under a stolen sail: chests, amphorae, a statue lying about. F a fire with a spit, a cage.
- The palisade runs round all six tiles, 0.8 high, higher at the corners, open only at D.
- **Only here:** the ship's stern as a house. **Accent:** black and dark red cloth. No worker.

### bathhouse · Bathhouse · 4x2 · tier 3

- **Outline:** three domes in a row, steam above, a long blue pool before them.
- **Tiles:** A the hot room, a dome with round glass holes, fire door at its side. B the warm room, a bigger dome. C the changing hall with a gable and four columns. D a palm and lemon garden. E+F+G the open pool, steps in, a colonnade behind it, two stone lions pouring water. H a wood store and the boiler, a chimney.
- **Only here:** domes and pool. **Accent:** turquoise water, mosaic edge. **Worker:** carries towels, at the pool.
- **Props:** benches, oil jars, towels in a rack, sandals in a row.
- **Check:** water counts as covered.

### gymnasium · Gymnasium · 4x2 · tier 3

- **Outline:** a running track round a colonnaded court.
- **Tiles:** A+B+C+D a long colonnade across the back, two storeys in the middle, blue wall behind the columns. E the wrestling ring: sand in a stone square. F+G the track's end: a curved row of seats, lanes in red sand, a starting beam. H the garden of victors: two statues with wreaths, a poplar.
- **Only here:** lanes and starting beam. **Accent:** red sand, blue wall. **Worker:** exercises, in F.
- **Props:** discus, jumping weights, javelins in a stand, oil jars, a hoop.

---

# Later tiers

### house, tier 4 · 2x2 · four forms

Marble edges, a porch of columns, blue-tiled pools. **0** a temple-fronted house, wings left and right, a mosaic court. **1** a house on a high terrace with an orangery below. **2** two houses joined by a bridge over a garden. **3** a round hall with a dome, a crescent of columns before it. Each fills A to D as its own whole.

### house, tier 5 · 2x2 · four forms

Up to 3.0 high, gold and purple. **0** a palace of three stepped terraces with hanging gardens. **1** a palace with two towers and a gate of lions. **2** a water palace: channels, four fountains, a pavilion in the middle. **3** a hall of caryatids with a golden roof edge. Each fills A to D as its own whole.

### sheepfold · Sheep farm · 2x2 · tier 4

- **Outline:** a round stone fold full of white backs.
- **Tiles:** A a long low house, straw, wool drying on its fence. B a shearing floor under a big plane tree, a half-shorn sheep. C+D the fold: a round wall 1.7 across, seven sheep, a gate, the dog lying in it.
- **Only here:** the round fold. **Accent:** a black sheep. **Worker:** carries wool, by the tree.
- **Props:** wool sacks, shears, water trough, crook on the wall.

### murexhut · Murex fishery · 2x2 · tier 4

- **Outline:** stone tanks in steps, hills of white shells.
- **Tiles:** A a hut on a stone base, a shell-covered roof ridge. B a shell midden, 0.8 high, a plank way up. C two sea tanks, purple shimmer, crab pots hung on a pole over them. D a crushing block, vats with lids, a small boat pulled up.
- **Only here:** the hill of shells. **Accent:** purple. **Worker:** carries pots, by the tanks.

### dyeworks · Dye works · 2x2 · tier 4

- **Outline:** round vats like a paint box, long purple cloths high above.
- **Tiles:** A a two-storey house with a drying tower on it. B+D high poles, 2.0, with lengths of purple, violet and red hanging down. C six round vats sunk into a stone platform, each another colour.
- **Only here:** the paint box of vats. **Accent:** purple. **Worker:** stirs a vat.
- **Props:** paddles, shells, scales for the dye, bolts in white and purple.

---

# The Jade isles

Red posts, slate-blue swung roofs, raked gravel, bamboo. No Greek amphorae, columns or red clay roofs.

### jadehouse · House · 2x2 · tiers 11, 12, 13

**11, farmer.** A+B a hall on stilts under thick thatch, a veranda along its front. C a vegetable bed, bamboo fence. D a duck pond, a drying rack for rice. Accent: red paper charms.
**12, townsman.** A+B a hall with a swung slate roof. C a side wing at a right angle. D a court: raked gravel, three stones, a clipped pine, a moon gate at the front. Accent: green door.
**13, official.** B a two-storey tower hall, roofs in two tiers. A a gallery. C a lotus pond with a zigzag bridge. D a pavilion, a scholar's rock. Accent: gold ridge.

### shrine · Shrine · 3x2 · tier 12

- **Outline:** a pagoda of three roofs, a red gate before it.
- **Tiles:** B the pagoda, 3.2 high. A a bell in an open pavilion. C an old pine on props. D a stone basin with ladles, lanterns. E the way: stepping stones, two stone lions, the red gate at the front edge, a big incense burner in the middle. F a wall of wooden wishes, a small fox shrine.
- **Only here:** pagoda and gate. **Accent:** red and gold. **Worker:** prays, at the burner.

### paddyhut · Rice paddy · 2x2 · tier 11

- **Outline:** a store on tall stilts between two terraces of water.
- **Tiles:** A the rice store on stilts, 1.7 high, thatch, ladder. B a small paddy terrace held by a stone edge, green rows. C a foot-worked water wheel that lifts water. D a drying floor: rice on mats in golden squares, a buffalo resting.
- **Only here:** the treadle wheel. **Accent:** fresh green. **Worker:** harvests, by the mats.

### saltpans · Salt works · 2x2 · tier 11

- **Outline:** white cones of salt in shining squares.
- **Tiles:** A+B behind: a boiling house, long and low, bamboo walls, steam through its ridge; at its right end a tower of brushwood that brine drips through, 1.8 high. C two pans with raised edges and six cones of salt, 0.45 high. D a third pan with a rake standing in it, salt baskets in a stack, a small wind wheel that lifts the water.
- **Only here:** the brush tower. **Accent:** white salt (may be up to v 0.97). **Worker:** digs salt, in C.
- **Check:** water with an edge counts as covered.

### bamboohut · Bamboo cutter · 2x2 · tier 11

- **Outline:** bundles of long green poles standing up like a tent.
- **Tiles:** A a grove of living bamboo, 2.2 high. B an open hut of bamboo, leaf roof. C the splitting frame, long poles through it. D poles leaning together in a cone, 1.8 high, a raft of bamboo ready to go.
- **Only here:** the cone of poles. **Accent:** green. **Worker:** chops, at C.
- **Props:** baskets half woven, saw, a panda nobody has invited, small, in the grove.

### incensehut · Incense garden · 2x2 · tier 11

- **Outline:** a round garden of colours, cut by paths.
- **Tiles:** A a small octagonal drying house, slate roof. B a frame with bundles of herbs hanging in rows. C+D the garden: a ring of eight beds (violet, yellow, silver, green) round a stone lantern.
- **Only here:** the round garden. **Accent:** violet. **Worker:** harvests, among the beds.

### mulberryhut · Mulberry farm · 2x2 · tier 11

- **Outline:** three clipped round trees on a terrace, ladders in them.
- **Tiles:** A a farmhouse with a deep thatch and a round window. B+D two terraces with three mulberry trees, 1.4 high, ladders. C a leaf-chopping table, big flat baskets of leaves in a rack.
- **Only here:** flat baskets in a high rack. **Accent:** dark red berries. **Worker:** harvests, at a tree.

### jademine · Jade mine · 2x2 · tier 11

- **Outline:** a green-shining cave under a red gate.
- **Tiles:** **B lies against the rock.** B a cave mouth framed in red beams, green light inside. A a hoist with a big basket. C a stream over stones, a washing place, green pebbles. D a huge raw jade boulder on a sledge, ropes, a small shrine to the mountain.
- **Only here:** the raw boulder. **Accent:** jade. **Worker:** digs, by the cave.

### porcelainkiln · Porcelain kiln · 2x2 · tier 12

- **Outline:** a dragon kiln: a long hump climbing up a bank.
- **Tiles:** A+C the kiln, 2.8 long, rising from front to back in five chambers, holes glowing along its side, a chimney at the top, a slim roof over it on posts. B the painters' hall, open, blue and white vases on shelves. D white bowls drying on boards, a jar as tall as a person.
- **Only here:** the climbing kiln. **Accent:** cobalt on white. **Worker:** stirs glaze, at D.

### incensemaker · Incense maker · 2x2 · tier 12

- **Outline:** fans of red sticks drying in the sun like flowers.
- **Tiles:** A+B a hall with a double roof, thin smoke from a hanging coil in its open middle. C+D the yard: ten bundles of sticks spread into red and yellow fans on the ground, a mortar with a long treadle at the side.
- **Only here:** the fans. **Accent:** red and yellow. **Worker:** stirs, at the mortar.
- **Check:** the fans are 0.3 high.

### lacquerhut · Lacquer plantation · 2x2 · tier 12

- **Outline:** straight trunks with dark cuts and little cups.
- **Tiles:** B+D four lacquer trees, 1.7 high, bare trunks with V-shaped cuts and shell cups. A a low hut, dark wood, straining cloths twisted between poles. C sealed jars in a shaded rack, a stirring tub.
- **Only here:** cut trunks with cups. **Accent:** black-red sap. **Worker:** harvests, at a tree.

### lacquerworks · Lacquer workshop · 2x2 · tier 12

- **Outline:** a black and red hall, bright red bowls in towers.
- **Tiles:** A+B the hall, black posts, red doors standing open, a dark drying cupboard inside. C a painting table, low, on a mat, a folding screen half gilded. D towers of bowls and trays, a big red chest with gold cranes.
- **Only here:** the folding screen. **Accent:** red, gold. **Worker:** stirs, at the pot of lacquer.

### silkworms · Silkworm house · 2x2 · tier 12

- **Outline:** a tall house with three rows of louvres and a raised ridge.
- **Tiles:** A+B the house, three storeys, warm light behind the louvres. C racks of round trays with white worms and leaves, under a roof. D frames of straw full of cocoons, white and yellow; a cauldron for boiling them, a reel.
- **Only here:** trays and cocoon frames. **Accent:** pale yellow cocoons. **Worker:** stirs, at the cauldron.

### silkweaver · Silk weaver · 2x2 · tier 12

- **Outline:** a very high loom tower with silk flowing out of its window.
- **Tiles:** B the draw-loom house, 2.5 high, a boy sitting up in the frame, seen through the open front. A a lower wing with skeins in all colours on its wall. C+D a long wash and drying line: silk ribbons 2.4 long, blue, green, gold, waving over a stream with stepping stones.
- **Only here:** the high loom. **Accent:** silk in three colours. **Worker:** at the loom's foot.

### jadecarver · Jade carver · 2x2 · tier 12

- **Outline:** a round moon door, a great green disc on a stand.
- **Tiles:** A+C a workshop in an L, white walls, a moon door, a row of grinding wheels with treadles behind it. B a small garden with a crooked pine and a rock. D the great disc, jade, 1.0 across, on a dark stand, a half-carved horse beside it.
- **Only here:** disc and moon door. **Accent:** jade. **Worker:** hammers, at the horse.

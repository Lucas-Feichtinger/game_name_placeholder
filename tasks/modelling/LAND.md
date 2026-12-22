# Fields, land, animals, people, ships

The same style as the buildings (`STYLE.md`): few, clear shapes, dark at the foot, light at the top, five tones. The difference: these things stand on the map **thousands of times**, so their triangles count double.

**How they get onto the map stays as it is.** `scripts/crops.gd` plants the fields in rows, `scripts/wild.gd` the wild land, each thing being one mesh drawn many times. New models only replace the meshes. A modelling agent writes `scripts/models/grown/<name>.gd` with the same `build()` as a building (`far` 0, 1, 2; `variant` for the form) and nothing else. Spacing and mixing belong to the main session, which does it once per wave.

**The loader:** `Models.decor(kind)` looks for the new file first, as `Models.building` does, and asks for the form.

Common rules:
- Several **forms** of each thing, the number stands in the table. With one form only, a field looks printed.
- Fields fill **their whole tile** up to the rounded outline, like buildings: no bald edges.
- A field must be told from its neighbour at zoom 40 **by its colour**, at zoom 14 by its plant.
- Tones come from the place on the plant and a little chance, never from the tile, or the grid shows.
- Everything that grows sways a little, in whole picture pixels, as the trees do: use the trees' material.

## Fields

Size: height × width of one piece. Triangles: near / middle / far.

| Name | Field | Forms | Size | Triangles | How it looks | Colour from afar |
|---|---|---|---|---|---|---|
| `wheat` | grain field | 4 | 0.45 × 0.55 | 60 / 16 / 4 | A clump: a dark green-brown foot, 7 to 9 broad blades, 5 heavy ears leaning one way. A row reads as one wave | gold |
| `flax` | flax field | 3 | 0.4 × 0.35 | 40 / 12 / 4 | Slim blue-green clumps, a cloud of sky-blue flowers on top | blue on green |
| `vine` | vine rows | 3 | 0.65 × 1.2 | 140 / 36 / 8 | Two posts, a wire, a gnarled stem, three leaf masses, dark grapes hanging below | mid green with purple |
| olive trees | grove | from `Trees` | | | Stay as they are. New: a picking cloth here and there, `rock` walls with broader stones | silver green |
| `trees` | planted forest | from `Trees` | | | Stay. New: a stump and a young tree in a stick cage | dark green |
| `rice` | paddy field | 3 | 0.35 × 0.3 | 30 / 10 / 4 | Fresh tufts standing in water, light tips; along the edge an earth bank 0.12 high | bright green, shining |
| `bamboo` | bamboo grove | 4 | 1.9 × 0.6 | 120 / 30 / 8 | 4 canes with rings, bending outwards, leaf fans in the upper half | yellow-green |
| `herb` | herb beds | 5 | 0.3 × 0.35 | 40 / 12 / 4 | Low domes: lavender, saffron, silver, mint, red. One kind to a bed | patches of colour |
| `lacquertree` | lacquer trees | 3 | 1.4 × 0.9 | 260 / 70 / 16 | A bare trunk with three dark cuts and a cup, a flat crown of 4 boughs | grey-green with red |
| `mulberry` | mulberry bushes | 3 | 0.8 × 0.8 | 160 / 44 / 10 | Round, clipped, big light leaves, red berries | light green |
| `sheep`, `goat` | pastures | 4 poses | 0.35 × 0.5 | 110 / 30 / 8 | Standing, grazing, lying, a young one. Sheep: one fleece lump, dark face and legs. Goat: angular, horns, brown, black and white | white, brown dots |

**Things on the edge of fields,** a few for each field, never a full row: `scarecrow` (1 per 12 tiles of grain), `stook` (sheaves in a cone), `boundary` (a stone with a painted band), `fence_end` (three posts and a rail), `trough`, `hay_rick` on pastures, `beehive` by herbs and flax, `basket_full` in vineyards. 40 to 120 triangles each.

**Soil** is painted by `shaders/land.gdshader`. Wanted there (main session, not a modelling agent): furrows in two broad tones, light ridge and dark furrow, 0.27 apart, following the rows; no pebbles under 0.1.

## Wild plants

Today they are flat pictures that turn to the camera. The user likes the trees because they aren't: they are lumps with a dark inside, covered with sprays. The bushes get the same.

| Name | Forms | Height | Triangles | How it looks |
|---|---|---|---|---|
| `broom` | 3 | 0.7 | 90 / 24 / 6 | Two or three boughs, upright, gold flowers on the light side only |
| `scrub` | 4 | 0.6 | 90 / 24 / 6 | Dark round cushions, one bough with red new leaves |
| `oleander` | 3 | 0.9 | 110 / 28 / 6 | Fans of long leaves, pink or white on top; only by water |
| `thyme` | 3 | 0.2 | 40 / 12 / 4 | Flat cushions, violet on the light side |
| `reeds` | 3 | 0.8 | 60 / 16 / 4 | Blades in three heights, brown heads, leaning together |
| `clump` (tall grass) | 4 | 0.5 | 36 / 10 / 4 | 6 to 8 broad blades from one foot, dark below, straw above |
| `tuft` (short grass) | 3 | 0.2 | 12 / 6 / 0 | Three blades |
| `bloom` | 5 | 0.25 | 24 / 8 / 0 | One kind each: poppy, camomile, anemone, crocus, asphodel. Heads at least 0.08 wide |
| `fern`, `agave`, `cactus fig` | 2 each | 0.5 | 70 / 20 / 6 | New: ferns in shade, the others on dry rock |
| `log_fallen`, `stump` | 2 each | 0.2 | 50 / 14 / 4 | New: in woods, a mushroom, moss on the shaded side |

Thinner than today where they stand between buildings: at zoom 40 the tall grass is a carpet of specks that drowns small models. **Tall grass at most every second tile,** in drifts with bare ground between them.

## Rocks, cliffs, mountains, shore

The rocks (`scripts/rocks.gd`) are already few, broad faces with a gradient. They stay the pattern for everything hard.

| Name | Now | What changes |
|---|---|---|
| `slab`, `block` | good | Keep. Lightest tone down to v 0.92 |
| `cliff` | many thin columns | Fewer, broader columns (0.5 to 0.9), top edge light, foot dark and blue; a ledge with grass or a bush every third piece |
| `spire` | good | Keep |
| `chips` | specks at zoom 40 | Three stones of 0.2 to 0.35 in place of many small ones |
| mountains | faceted surface | Three bands: violet-grey foot, warm middle, pale top; pointed, as he wants them |
| `shell_bank`, `driftwood`, `seaweed` | not there | New, on the beach, 40 triangles, rare |
| `reef` | not there | New, flat rocks just under the water by cliffs |

## Roads, walls, bridges

| Name | What it is | Triangles |
|---|---|---|
| Stone road, dirt path | Painted on the ground. Wanted: stones of 0.3 to 0.45 in three tones, edge stones a little higher, path as two worn tracks with grass between. Main session | |
| `milestone`, `road_lamp`, `road_bench`, `shrine_small` | New: beside stone roads, one every 10 to 15 tiles, never on a crossing | 60 to 120 |
| `drywall0` to `3` | Broad stones, two courses, light on top, an ivy lump on one of them | 80 / 24 / 6 |
| `gate` | Two standing stones, a gate of four planks | 70 / 20 / 6 |
| Bridges (`scripts/bridges.gd`) | Stone: one arch, broad wedge stones, a parapet, a flower pot. Wood: crooked posts, planks of 0.3, rope rail | 260 / 70 / 16 a span |
| `pier` | A stone mole of big blocks, light top, green foot, bollards, a lamp | 220 / 60 / 14 |

## Ships

Bow toward +x, water line at y = 0. Length 3.0 to 3.6. The hull is made as in `scripts/slip.gd` (skin between keel and rail, planks as pieces), so that the ship in the water is the one that grew on the slip.

| Name | Outline | Triangles |
|---|---|---|
| `trade` (trireme) | Slim, curled stern, one white sail with a red stripe, a row of oars on each side as one comb, a tent at the stern | 1,000 / 260 / 60 |
| `gaulos` | Round and fat, high stern with a goose's neck, a broad cream sail, amphorae on deck | 1,000 / 260 / 60 |
| `warship` | Long and low, bronze ram, red sail with a gold lambda, shields along the rail | 1,100 / 280 / 60 |
| `pirate`, `raider` | Black hull, patched black sail, skull of a goat at the bow; the raider with ladders on deck | 1,000 / 260 / 60 |
| `kraken` | Head of 1.6 with two glowing eyes, seven arms in arcs, light suckers, violet to blue-black | 1,400 / 360 / 80 |
| `rowboat` | A small boat, blue inside, net and oars | 160 / 44 / 10 |

The sails are `sheet`s with a belly, not boards.

## People and animals that move

`scripts/worker.gd` builds a figure of parts that turn at the joints. **Parts, joints and movements stay,** only their shapes are new. Do it as one task by one agent, not one per trade.

- 0.5 tall, big head (a quarter of the height), so that a person can be read at zoom 14. At zoom 40 a person is 5 pixels high: there the colour of the tunic is all that counts, so it must stand out from the ground.
- Body one tapered shape, dark hem, light shoulders; arms and legs one piece each; hair or hat one lump.
- Tool at least 0.3 long and 0.05 thick.
- Tunics by class: Helots undyed and brown, Perioikoi blue and green, Spartiates red. Jade isles: indigo farmers, grey and jade townsmen, red officials.
- At most 160 triangles a person, 40 from zoom 60 on.
- Carriers: the load on the shoulder in the colour of the good.
- `mule` with cart, `dog`, `cat`, `hen` walking about: later, only if the fields and houses are done.

## Order

`wheat` is one of the three models of stage 1. The rest is wave 3 (this list from top to bottom, roads in wave 1), ships and people wave 6, everything eastern wave 7.

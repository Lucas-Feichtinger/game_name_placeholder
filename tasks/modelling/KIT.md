# The reusable functions

The kit is `scripts/grown_kit.gd`, called `K` in every model. This file says what is in it when it is done. **Built so far (2026-12-22),** at the end of that file: `mass`, `shade`, `piece`, `block`, `beam`, `cyl` (a round body along any axis), `drum`, `lump`, `rock`, `heap`, `sheet`, `face_round`, `trunk`, `fire`, `tool` ("axe", "saw"), and the ramps EARTH, SACK, GRAIN, METAL (the table's IRON: the old `IRON` is one colour still used by `grown.gd`), GLOW, RED, HOLE (the table's DARK). STONE, WOOD, BARK and CLOTH have the new tones. The rest of this file is still to be built; the last column says what becomes of today's version.

- `keep`: stays as it is.
- `change`: same name, new inside (bigger pieces, the gradient of `STYLE.md`).
- `new`: to be written.

## Measures and terms

- One tile is 1.6. A model is built round (0, 0, 0), the middle of its plot, standing on y = 0. **+z is the front,** toward the camera; +x is right. All sizes are full sizes.
- Tiles are named from the back left, row by row:

```
2x1:  A B      2x2:  A B      3x2:  A B C      4x2:  A B C D
                     C D            D E F            E F G H
```

- `at`: a place on the ground. `xf`: a place with a turn; its origin is the **middle of the foot**, unless it says otherwise.
- `ramp`: five tones, dark to light.
- `salt`: any whole number; another one gives another chance. Everything random comes from `K.rnd(i, salt)`, never from `randf()`: a model has to come out the same every time.
- **`Mass`**: a low and a high end. Everything drawn with it is shaded between the two.

## 1. What a model file looks like

`scripts/models/grown/<model>.gd`. The names are those in `BUILDINGS.md`.

```gdscript
extends RefCounted
## Mill: a mule turns the stone, grain is hoisted into the granary.

const K := preload("res://scripts/grown_kit.gd")


## far: 0 near, 1 middle, 2 far. tier and variant matter for houses only.
static func build(b: Models.Builder, tier: int, variant: int, far: int) -> void:
	_granary(b, far)
	_millstone(b, far)
	if far == 2:
		return
	_yard(b, far)
	b.spot = K.tile(b, "C") + Vector3(0.4, 0, -0.3)   # where the worker stands
```

- One function for each mass, called after what it is.
- Not in the file: materials, shaders, loading pictures, names of other models.

**The loader** (in `Models.building`, stage 0): if `scripts/models/grown/<model>.gd` exists, it is called three times, for far 0, 1 and 2, and the three meshes become one with its simpler versions. Otherwise the old model is used. `b.plot` tells the size of the plot. `b.fit()` is not used for new models: they have to fit by themselves. Mirroring (F) works as before.

How to join the three: all corners in one list, the near version drawn by its own index list, the other two handed over as the mesh's `lods`. Today `_far_versions()` makes them by itself from the near one; that stays as the way out if the hand-made ones don't switch cleanly.

## 2. Colour

| Function | What it does | Now |
|---|---|---|
| `mass(low: float, high: float) -> Mass` | A gradient from y = low to y = high | new |
| `shade(ramp, m: Mass, y: float, up: float, salt: int, jitter := 0.2) -> Color` | The formula in `STYLE.md`. Every other function uses it | new |
| `rnd(i, salt) -> float` | 0 to 1, always the same for the same numbers | keep |
| `tone()`, `sunny()` | The old way of colouring; counts the sun twice | goes, once `grown.gd` is replaced |

### Ramps

Dark to light. Those marked * replace a ramp of today whose lightest tones burn out or whose dark is just grey.

| Name | Tones | For |
|---|---|---|
| `PLASTER`* | 8d7a68 b39c7c d2bd95 dfcda3 ead9b2 | whitewash, warm |
| `LIME` | 85828f aca79f cbc4b2 dcd6c2 e9e4d2 | cool whitewash, villas |
| `OCHRE` | 7a5140 a6714a c99455 dcae69 e8c583 | ochre render |
| `ROSE` | 7d4d50 a86c60 c98a73 d9a388 e6ba9e | pink render: bakery, houses |
| `MUD`* | 6b5450 8d6d57 af8a66 c7a478 d9bb8c | clay render |
| `STONE`* | 6a6670 8b857f aaa08c bdb094 cfc3a4 | field stone, millstone |
| `MARBLE`* | 8f8d9b b7b3b4 d3cec3 e2ddcf ebe7da | marble |
| `LIMESTONE` | 7f7568 a3957c c3b390 d6c7a1 e3d6b1 | cut limestone |
| `SLATE` | 3b4556 4d5b6e 607186 768a9c 8fa3b0 | eastern roofs |
| `TILE`* | 6b2f33 94402f b9573a cc6c44 dc8656 | clay roofs |
| `THATCH`* | 6b5440 8f7046 b18e50 c9a75e dbbd74 | straw |
| `REED` | 5e5644 7c7050 998a5c b1a26c c5b880 | reed, baskets |
| `SHINGLE` | 453a3c 62504a 80685a 9a806c b09681 | plank and shingle roofs |
| `WOOD`* | 41302f 5f4433 82603f a47f52 c49f6a | timber |
| `BARK` | 3a2f33 54423a 6e5745 887055 a08768 | logs |
| `LACQUER` | 4a1c26 76242a a3302c bd4836 d06a48 | red posts, eastern |
| `BAMBOO` | 4b5a34 6a7c40 8c9a4e aab35e c6c878 | bamboo |
| `CLAY`* | 5e3034 86452f a95e3e c1784d d49464 | jars, kilns |
| `EARTH` | 4a3636 634a3c 7f6048 987658 af8d6b | dug earth, soil |
| `CLOTH`* | 7f7680 a69a8c c5b79c d6c9ab e4d8bb | linen, sails, tents |
| `SACK` | 8c7c66 b3a07c d0be94 dac79a e6d4a8 | sacks, flour |
| `HIDE` | 4a3a38 664e42 836650 9f8062 b99a78 | mule, leather |
| `FLEECE` | 807a86 a8a29f c9c2b4 dad4c3 e6e1d1 | sheep, wool |
| `GRAIN` | 7c5a34 a57d3a c69c45 d9b559 e8cb76 | grain, straw, hay |
| `BRONZE` | 5a3a2e 86582f b27d38 cf9c4a e4bc6a | bronze, gold leaf |
| `IRON`* | 3a3d4a 505460 6a6e76 868a8e a2a5a4 | tools, bars |
| `GLOW` | a83a24 d0562a ec7c30 f2a044 f4c062 | embers; not shaded by light |
| `WATER` | 1f4f63 2f7383 4a97a0 74b6b2 a4d0c2 | basins, vats |
| `LEAF`, `LEAF_DARK` | from `Trees.KINDS["plane"]` and `["oak"]` | hedges, vines, beds |

Accents, three tones each, for doors, cloth and flowers: `BLUE` 2f4f78 4a76a0 7ba3bf · `RED` 7c2a30 b23c34 d0604a · `PURPLE` 45264f 6f3a78 9a5f9c · `GREEN` 2f5a48 4b8264 7fae84 · `YELLOW` a8742c d29a3a e8bf62.
`DARK` 33272b is the inside of openings: never pure black.

## 3. Basic shapes

All shaded, all closed enough that nobody looks inside. `m` is the Mass; if it is left out, the shape is its own.

| Function | What it makes | Triangles | Now |
|---|---|---|---|
| `piece(b, p: Array, col, facing: Vector3)` | One face of four corners, with the direction it takes the light from. Everything else is made of it | 2 | new; replaces `face`, `quad` |
| `block(b, xf, size, ramp, salt, m := null)` | A box; sides lean up a little to the light. No underside | 10 | change (`slab`) |
| `beam(b, from, to, thick, ramp, salt)` | A timber, pole, rope, leg | 10 | change (`tube`, `post`) |
| `drum(b, at, r0, r1, h, ramp, salt, top := null, sides := 9)` | A round body, from r0 at its foot to r1 at its top; `top` closes it in that tone or fill | 18 to 40 | new; replaces `tube` for barrels, columns, kilns |
| `dome(b, at, size, ramp, salt)` | A half ball, uneven: kiln, oven, heap, hay rick | 42 | new |
| `lump(b, at, size, ramp, salt)` | A soft shape on the ground: sack, sheep, pile of wool | 36 | new; replaces `stone` for soft things |
| `rock(b, at, size, salt, ramp := STONE)` | A field stone, 5 to 7 broad faces | 12 | change (`stone`) |
| `heap(b, at, r, h, ramp, salt)` | A mound with a flat, frayed foot: grain, ore, clay, salt | 24 | new |
| `sheet(b, corners: Array, sag, ramp, salt)` | Cloth hung between points, with folds: awning, sail, washing, hides | 16 | new |
| `ring(b, at, r, ramp, salt, high := 0.12)` | A kerb of stones: well, fire, threshing floor | 100 | new |
| `floor(b, xf, size, ramp, salt)` | Flagstones or planks of 0.35 to 0.5, 0.04 high | 10 each | change (`paving`) |

## 4. Parts of buildings

Openings are lists: `[x, foot, width, height, kind]`, x from the middle of that wall; kind is `"door"`, `"arch"`, `"window"`, `"shutters"` or `"hole"`.

| Function | What it makes | Triangles | Now |
|---|---|---|---|
| `wall(b, xf, w, h, ramp, salt, openings := [], m := null)` | One side: pieces of 0.34 × 0.26, edges a little shifted, openings with frame and lintel | 2 per piece, 14 per opening | built (`grown_parts.gd`) |
| `room(b, xf, size: Vector3, ramp, salt, sides := {})` | Four walls. `sides`: `{"front": [openings], "right": ..., "back": ..., "left": ...}`; `"front": null` leaves it open and gives two posts and a beam | 60 to 140 | built (`grown_parts.gd`) |
| `storey(b, xf, size, ramp, salt, sides, on: float)` | A room on top of another; sticks out 0.08 on beam ends | as room | new |
| `gable(b, xf, size: Vector2, foot, rise, kind, salt)` | A roof with its ridge along x and its two gables. Courses of 0.24 × 0.3, overlapping by a fifth, a closed sheet below so no gap shows, a ridge of caps. kind: `"tile"`, `"thatch"`, `"reed"`, `"shingle"` | 120 to 220 | built (`grown_parts.gd`) |
| `hip(b, xf, size, foot, rise, kind, salt)` | A roof falling to all four sides | 160 | new |
| `lean_to(b, xf, size, high, low, kind, salt)` | A roof with one slope on posts: sheds, porches | 60 | new |
| `swung(b, xf, size, foot, rise, salt, tiers := 1)` | The eastern roof: slate, corners swung up, ridge ornaments | 180 | new |
| `tent(b, xf, size, ramp, salt)` | A ridge tent, open to the front | 60 | new; from `grown.gd` lumberjack |
| `chimney(b, at, h, ramp, salt)` | Square, with a cap | 30 | new |
| `column(b, at, h, ramp := MARBLE, salt := 0)` | Base, shaft, capital | 40 | new |
| `colonnade(b, from, to, n, h, ramp, salt)` | A row of columns with its beam | 40 each | new |
| `steps(b, xf, w, h, n, ramp, salt)` | Stairs of blocks; also outside stairs with a side wall | 10 each | new |
| `balcony(b, xf, w, d, salt)` | Planks on beams with a rail | 60 | new |
| `pergola(b, xf, size, h, plant, salt)` | Posts, laths, vine or roses over them; grapes if asked | 160 | new |
| `awning(b, xf, w, d, colour, salt)` | Striped cloth on two poles | 40 | new |
| `yard_wall(b, points, h, ramp, salt)` | A low wall along these points, broad stones | 14 per 0.35 | built (`grown_parts.gd`) |
| `fence(b, points, kind, salt)` | `"wattle"`, `"rail"` or `"bamboo"` | 12 per 0.4 | new |
| `basin(b, at, size, ramp, salt)` | Stone edge, water inside; round if both sizes are equal | 50 | new |

## 5. Props

Each stands on `at`, turned by `yaw`, and has a size `s` (1 is right beside a person). A model's **signature** is not in here: it belongs into its own file.

| Function | Triangles | Now |
|---|---|---|
| `sack(b, at, s, salt, fill := null)`, open at the top if filled | 36 | change |
| `sacks(b, at, n, salt)`, a pile leaning together | 36 each | new |
| `barrel(b, at, s, salt, fill := null)` | 40 | change |
| `crate(b, at, yaw, s, salt, fill := null)` | 30 | change |
| `basket(b, at, s, salt, fill)` | 40 | change |
| `amphora(b, at, s, salt, lying := false)`; `amphorae(b, at, n, salt)`, a row in a rack | 45 | change, new |
| `jar(b, at, s, ramp, salt)`, a big storage jar | 45 | new |
| `table(b, at, yaw, size, salt)`, `bench(b, at, yaw, w, salt)` | 50, 30 | new |
| `shelf(b, xf, w, h, rows, salt)`, `hold(xf, k)` gives the places on it | 40 | new |
| `rack(b, from, to, h, salt)`, a pole on two forks, to hang things on | 30 | new |
| `cart(b, at, yaw, salt, load := null)`, two wheels, shafts on the ground | 200 | new |
| `barrow(b, at, yaw, salt, load := null)` | 60 | new |
| `ladder(b, from, to, salt)` | 60 | new |
| `log_stack(b, xf, w, rows, salt)`, `planks(b, xf, n, salt)` | 20 per log, 10 | change (`log`), new |
| `trough(b, at, yaw, salt, fill)`, `tub(b, at, s, salt, fill)` | 40 | new |
| `fire(b, at, s, salt)`, embers, logs, a ring of stones | 60 | new |
| `hearth(b, xf, salt)`, a glowing arch with a stone hood | 70 | new |
| `well(b, at, salt)`, ring, posts, bucket | 130 | change (from `grown.gd`) |
| `lantern(b, at, h, salt, east := false)` | 30 | new |
| `tool(b, from, to, kind, salt)`: `"hoe"`, `"axe"`, `"hammer"`, `"rake"`, `"shovel"`, `"saw"` | 24 | new |
| `washing(b, from, to, colours, salt)` | 50 | change (from `grown.gd`) |
| `statue(b, at, h, ramp, salt, pose := 0)`, on a base | 160 | new |

## 6. Plants and animals

| Function | Triangles | Now |
|---|---|---|
| `Trees.into(b, kind, form, at, tall)`: pine, oak, cypress, olive, plane, poplar, fir, strawberry, almond | 140 to 600; use the middle version for trees under 1.5 | keep |
| `bush(b, at, s, kind := "oak")` | 100 | change: fewer sprays |
| `bed(b, xf, size, plant, salt)`: `"cabbage"`, `"herbs"`, `"flowers"`, `"onions"` in rows | 60 | new |
| `hedge(b, from, to, h, salt)`, clipped | 40 per 0.5 | new |
| `climber(b, xf, size, salt, flowers := null)`, a vine or roses up a wall | 60 | new |
| `pot(b, at, s, salt, flower)` | 40 | new |
| `mule(b, at, yaw, salt, harness := false)`; also `ox`, `donkey` | 190 | new, from the trial |
| `sheep`, `goat`, `pig(b, at, yaw, salt)` | 110 | new |
| `hen`, `dove`, `cat(b, at, yaw, salt)` | 30 | new |

Animals here stand still. Those on the pastures are in `LAND.md`.

## 7. Laying out the plot

| Function | What it does | Now |
|---|---|---|
| `tile(b, letter) -> Vector3` | The middle of a tile, "A" to "H" | new |
| `over(b, letters, inset := 0.1) -> Rect2` | The rectangle that several tiles make: `over(b, "AB")` is the back row | new |
| `corner(b, which) -> Vector3` | An outer corner, 0.3 inside: "back_left", "front_right" ... | new |
| `along(from, to, n) -> Array` | n places in a row, a little uneven | new |
| `ring_of(at, r, n) -> Array` | n places round a point | new |

## 8. Checks

`tests/test_models.gd -- <model>` (without a name: all new ones). For every tier and variant:

| Check | Limit |
|---|---|
| Triangles, near, middle, far | the table in `STYLE.md` |
| Specks: triangles smaller than 0.006 | under 35% (the trial 29%, today's bakery 84%) |
| Every tile covered above 0.12, in cells of 0.2 | at least 55%, whole plot 65% |
| Stays on its plot | 0.05 inside the edge; branches and roof edges 0.1 beyond |
| Lightest tone used | v at most 0.92, except marble edges and salt |
| Gradient: mean brightness of the lowest third against the highest third of all wall and roof pieces | highest at least 15% lighter (the trial's wall: 24%) |
| `b.spot` | on the plot, 0.25 free around it, a way of 0.4 from the front |
| Outline, seen from the camera, near against middle and far | at least 92% and 85% the same |
| Same result when built twice | corner by corner |
| Mirrored | builds, faces look outwards |

**Entries may allow exceptions** (a flat salt pan can't be 55% covered). They say so with "Check:"; the list of exceptions stands at the top of the test.

**Pictures:** `--path . --quit-after 12000 -- --screenshot <file>.png --lay "<building>,118,110,0;<building>,124,110,1" --views "121,112,40;121,112,14;118,110,7"`. It takes seconds, needs no town, and lays each building on the nearest free place. The last number in `--lay` is the turn. Look at turns 0 to 3 once, and at the old model beside it (`git stash` is not needed: move your file away for a moment).

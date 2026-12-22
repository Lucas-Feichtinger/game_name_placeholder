# How a model looks

**In one line: a few big, clear shapes, each shaded from dark at its foot to light at its top, standing close together on a full plot, with a handful of props that say what is done here.**

Look at `before_after.png` first.

**Corrected by the user on 2026-12-22, after the woodcutter camp** (`scripts/models/grown/lumberjack.gd`, the model to judge by now):
- **The pixel look comes from the pixels, not from detail.** He showed the camp at the starting zoom and said "like this at every zoom, maybe a bit more detailed but just a tiny bit so you can make out what everything in the camp is". The game now keeps a picture pixel the same size in the world when zooming in (`CameraRig.GROW_FROM`, setting "Pixels up close: Grow"). So build for about 0.06 units to a pixel: every thing must be made out at that size, and nothing smaller is worth modelling.
- **Not cramped:** "the camp is still too cramped with things". A few work places with open, bare ground between them beat a full plot. The 55% and 65% below are replaced: every tile has its work place, but how much is covered depends on the trade (the camp: 31 to 71% a tile).
- **The harbour is the standard** ("done same as the new harbour"): pale plaster walls on a foot of field stone, brick-red arches and window caps, red tile roofs in rows, brown timber, a few large goods, open ground. Look it up in old Greece first, then plan the layout, then build.
- **No grey stones with dark joints on the ground** ("too much contrast"): yards and stone roads share one pattern of pale slabs (`slab_at` in `shaders/worked.gdshaderinc`).
- **Never half house, half workstations** (user, 2026-12-22: "dont make them be half part of houses and half of workstations, i want them to be random but matching the production"). It holds for every model built from now on and goes before the tiles in `BUILDINGS.md`. See "The arrangement" below.
- Thin things vanish: nothing under 0.045 thick; things lying on a deck or a yard need a tone clearly lighter or darker than it.
- Smooth, flat, single-colour shapes read as low-poly, "not a pixel style". Pieces may and should carry the pixel textures of their stuff (`K.surface_of`), as leaf sprays carry their leaves.

## What makes the trees good

| In a tree | In a model |
|---|---|
| 4 to 7 boughs make the outline | 3 to 5 **masses** make the outline: whatever the trade needs, such as a kiln, a stack, a hall, a crane, a tree; a house only if it needs one |
| Each bough has a dark inside | Each mass is closed or has a dark core, so gaps look deep |
| Sprays of 0.25 to 0.4 cover it | **Pieces** of 0.25 to 0.4 cover it |
| Five tones; the height in the crown decides half | Five tones; the height **in the mass** decides half |
| Every spray faces away from its bough | Every piece leans a little away from the middle of its mass |
| Uneven, never random noise | Edges shifted by up to 0.035, tones by up to half a step |
| Three versions by distance | Three versions by distance |

## Sizes

The camera looks down at 40° from the front. A person is 0.5 tall, a tile 1.6 wide, a door 0.36 × 0.55.

| Zoom | One picture pixel | What can be seen |
|---|---|---|
| 40 (the game starts here) | 0.077 | masses, roofs, a door, props from 0.25 |
| 14 | 0.027 | pieces, small props |
| 7 | 0.013 | everything |

- **Piece:** 0.25 to 0.4 on walls and roofs. Never under 0.12, except a handle, a rope or an eye.
- **Prop:** at least 0.25 in one direction, or it is left out. Rather three big sacks than nine small ones.
- **Thin things** (poles, beams, ropes, legs): at least 0.06 thick, 0.035 for a rope.
- **Heights:** wall of one storey 0.7 to 0.8, two storeys 1.4 to 1.5. Ridge of the main house 1.5 to 2.3. Landmarks (tower, smelter chimney, tier 5 house) up to 3.0. Yard walls 0.25 to 0.35.

## Colour: the gradient

Every material is a **ramp** of five tones, dark to light. Which one a piece gets:

```
light = 0.10 + 0.50 * tall + 0.28 * (up * 0.5 + 0.5) + (random - 0.5) * jitter
tone  = ramp[floor(light * 5)]
```

- `tall`: 0 at the foot of **this mass**, 1 at its top. A roof is a mass of its own: dark at the eave, light at the ridge.
- `up`: how far the piece faces up: 1 a floor, 0 a wall. For **both** sides of a roof use 0.2.
- `jitter`: walls 0.20, roofs 0.34, stone 0.30, wood 0.15, crops and leaves 0.44.

**The sun is not part of it.** The game's light darkens the side away from it by itself. The kit's `sunny()` of today counts it a second time, which makes shaded sides look dead. In the trial the shaded side of the roof is still too dark: there the pieces should face further up, so that they take one step of light more. Stage 0 finds the right amount.

Rules, all learned in the trial:

- **The lightest tone stays under 92% brightness** (`Color.v <= 0.92`). Sunlit tops burn out to plain white above that. Pure white is for marble edges, salt and doves only; embers (`GLOW`) may go to 96%.
- **Dark leans to blue or violet, light to yellow.** Never the same colour just darker.
- **Neighbouring masses differ:** a warm wall beside grey stone, a red roof beside a straw one.
- **One accent colour per building,** on one or two things (named in its entry), so it is found again among others.
- **Three to five materials** in a model, no more.
- ~~No painted textures on pieces~~ (overruled 2026-12-22, see the top): pieces get the pixel texture of their stuff. Leaves come from `Trees`.

## Shape

- **Big first.** The main mass covers at least a third of the plot. At zoom 40 the outline alone must say what it is: round millstone, tall chimney, ribs of a ship, looms under a high open front.
- **Turned to the player.** The camera sees roofs and fronts (the +z side). What happens there stands open to the front or on top. A building may be turned in the game, so the other sides are finished too, only simpler.
- **What is low stands in front, what is tall at the back.** Nothing above 0.4 stands in front of the main work. In the trial the cart hides half the mule: that is the mistake to avoid.
- **Straight to the grid or turned by up to 12°,** walls slightly out of true. Nothing round is a perfect circle.
- **Real.** Stairs lead somewhere, roofs rest on something, a person fits through the door and to the work.

## The arrangement

Not a house on one half and work places on the other, and not one plan used again. Before building, write down the steps of the trade, then pick the arrangement that suits **this** trade and that no neighbour in the building menu has. For example:

- **No house at all:** the work in the open round one big thing (kiln, rock, press), at most a sail or a small roof over it.
- **All under one roof:** a big open hall, the work seen between its posts.
- **Work on and in the building:** on the roof, on a gallery, down a stair, against its walls.
- **Built round the work:** walls or sheds on three sides, or a ring, the work in the middle.
- **A line:** the goods travel through the plot from step to step, straight, bent or downhill.
- **Scattered:** two or three small shelters of different size and turn, set unevenly, work between them.

The list is a start, not a set to choose from in turn. Uneven is wanted: different sizes, distances and angles (up to the 12° above). Every thing still has its reason in the production; nothing is there only to fill a spot.

## Filling the plot

The rule he gave: use **all** squares, not three of six.

- (Replaced on 2026-12-22, see the top.) Every tile is at least **55%** covered by things higher than 0.12, the whole plot at least **65%**. (The trial: 59 to 88% per tile.) Paving and flat ground don't count.
- Every tile has a mass or a workplace of its own. "Yard" alone is not enough: a yard has a stack, a bench, a pen, a tree.
- **Never the same recipe:** not "house at the back, props in front" in two neighbours of the building menu. The entries in `BUILDINGS.md` say what each one needs; where things stand is decided as in "The arrangement".
- Leave **one path of 0.4** from the front edge to the worker and to the door.
- The ground under a plot is painted with rounded corners. Put a bush, a stone or a stack into the outer corners, nothing thin.
- Keep 0.05 inside the edge all round. Only branches and roof edges may reach 0.1 beyond.

## Detail: enough, not too much

| Has it | How many |
|---|---|
| Masses | 3 to 5 |
| Signature: the one thing only this building has | 1, big |
| Props of the trade | 4 to 7 kinds |
| Things for life (jar, bench, cat, washing, a pot of flowers) | 1 or 2 |
| Plants | 1 tree or 2 to 3 bushes |

Leave out: single nails, cracks, moss dots, hinges, rows of tiny things, door planks finer than 0.09.

## Triangles

| Plot | Near | Middle (from about zoom 60) | Far (from about zoom 205) |
|---|---|---|---|
| 1 tile or a piece of field | 150 | 40 | 8 |
| 2 tiles | 1,200 | 300 | 60 |
| 4 tiles | 2,000 | 450 | 90 |
| 6 tiles | 2,800 | 650 | 130 |
| 8 tiles | 3,500 | 800 | 160 |

Trees in the yard count. The far version is the masses only: walls as one box, roof as two faces, in the average tone.

## Greek and eastern

| | Greek islands | Jade isles |
|---|---|---|
| Walls | whitewash, ochre and clay render, field stone | pale render between dark red posts |
| Roofs | red clay in broad courses, straw, reed | tier 1 thick straw; tier 2 and up green glazed tiles, corners swung up (`scripts/grown_east.gd`) |
| Wood | sun-bleached brown | red lacquer, black, bamboo |
| Yard | paving, amphorae, olive, vine, fig | raked gravel, low fences, bamboo, lantern, pine |
| Accents | terracotta, Aegean blue, ochre | jade green, gold, red |

**Tiers get richer, not fuller:** tier 1 straw, field stone, bare wood. Tier 2 whitewash, red roofs, blue doors. Tier 3 columns, second storey, water. Tiers 4 and 5 marble, statues, purple and gold.

## Before you say it is done

Look at your pictures and answer honestly:

1. Zoom 40: does it say what it is, without its name?
2. Is every tile in use? Is there a hole anywhere?
3. Can you see the gradient on walls and roof, dark below, light above?
4. Is anything burnt out to white, or dead black?
5. Does something hide the main work?
6. Would you mistake it for another building of the wave? Can the plot be cut in two, house here and work there? Then arrange it anew.
7. Beside a tree: does it look as if the same hand made it?
8. Is there anything you could leave out without losing something? Then do.

# Sculpted houses

These files make the four tier 1 houses in `assets/models/`. The game only reads the finished `.res` files; nothing here runs in the game.

| File | What it is |
|---|---|
| `h1.cpp` to `h4.cpp` | one house each: the stone hut, the mud house, the big stone house, the hut of the hen yard |
| `stuff.h` | what they are built of: thatch, field stones, clay, timber, doors, windows, leaves, and how each is painted |
| `sdf.h` | solid shapes and noise, the same as for the icons |
| `engine.h` | shows a house as the game's camera sees it, and hands its surface to `bake.py` |
| `ramps.py` | the 24 colour ramps, seven tones each, dark to light |
| `bake.py` | shape → about 7,000 triangles, and a skin that says for each spot: ramp, tone, open sky, facing |
| `pack.gd` | the result → `assets/models/house1_N.res`, with simpler versions for far away |
| `make.sh` | all of it in one go |

**Measures:** 64 units here are one world unit (a tile is 1.6). y is up, the front faces +z, the ground is y = 0; walls reach 8 below it for slopes. People are 33 tall, doors 36, walls 45 to 55.

**To change a house:** edit its `.cpp`, run `make.sh h3`, look at `./h3 preview out` first (three seconds a picture). Where it stands on its plot is `HUT_AT` in `scripts/models.gd`, the yard round it is `Models._hut`.

**To add one:** copy a `.cpp`, name its `LO` and `HI` corners, add a line to `make.sh`, and call `Models._add_sculpted` for it.

Needs g++, Python with numpy, scipy, scikit-image, Pillow, fast-simplification and xatlas, and Godot 4.8.

**Rules:** each has its own silhouette. Thin things are at least 2 thick, or they get lost between pixels. Tone steps are painted by what a thing is (grain, joints, wear); light and shade come from the sun in the game, so never paint a lit side.

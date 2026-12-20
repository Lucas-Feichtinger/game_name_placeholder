# Task: better trees

**DONE on 2026-12-20. Nothing left to do here.** The trees are built, planted and described in `DESIGN.md` ("Trees"). The rest of this file is kept only as a record.

## Start here

1. Read `.claude/skills/interpret/SKILL.md`. It says how the user works and what he expects, and it applies to everything you do here. He directs and plays, and does not know the files: talk to him in plain words and show him pictures.
2. Look at `today_and_trial.png` in this folder. Left: the trees of today. Right: a quick trial of the method described below. Only the pines are new in it.
3. Look at these pictures in `references/`:

| Picture | What to take from it |
|---|---|
| `e12241327373bce1a9e363b7ae34ff74.jpg` | The target for pines: branching trunk, wide crown of tiny leaf pixels in five olive greens, light on top, dark below |
| `pixel-art-ref.jpg` | How light sits on leaf clumps: bright tops, dark gaps, ragged edges |
| `pixel-art-ref-1.jpg` | Crowns from above, as in the game: lit from the upper left, deep shade between them |
| `landscape-3.jpg`, `game-feel.jpg` | Olive trees: twisted trunks, loose silver-green crowns |
| `bakery.jpg` | A cypress: a full, ragged flame |
| `rocky-area.jpg` | Small pines on rock, trunks visible |

## What is wrong today

- A crown is 11 or 12 large leaf pictures that turn to the camera. Each has one normal, so each is one flat tone. The ones facing away from the sun go almost black. A forest becomes one green mat.
- There is one mesh per kind, copied about 13,600 times (6,290 oaks, 5,417 pines, 1,942 cypresses). Only size and turn differ.
- A cypress is two smooth pictures. Pine and oak trunks are straight sticks.
- A pine is no taller than a small house. Nothing moves in the wind.
- Beyond zoom 265 a tree is three big leaves. The olive tree has 564 triangles and no lighter version at all.

## What to build

### Kinds and forms

Heights are as they stand in the game. A tile is 1.6 wide, a person 0.5 tall, a tier 1 house 1.3 to 2.0.

| Kind | Forms | Height | Look |
|---|---|---|---|
| Pine | umbrella, leaning, two trunks, young | 1.9 to 2.7 | Reddish bare trunk for over half the height, limbs that fork, flat wide crown of 5 to 7 boughs with gaps. Warm mid green |
| Oak (holm oak) | round, broad with several trunks, young | 1.5 to 2.1 | Dense round crown close to the ground, small round leaves. The darkest, bluish green |
| Cypress | slim, broad and shaggy, a pair, young | 2.2 to 3.2 | Flame shape from the ground up, ragged outline, upright streaks, one side lit. Deep green |
| Olive | old with a split trunk, wide, leaning, young | 1.3 to 1.9 | Thick twisted grey-brown trunk, 3 to 5 loose puffs with sky between them, silver green, a few dark olives |

Young forms are 1.2 high at most. In a grove the olive trees stand only 1.2 apart (`Crops._rows`), so there they must stay narrower than that, and the tilled soil between the rows must show.

### Crowns

This worked in the trial:

1. Set a lump for every bough: a middle, a radius, a height.
2. Give each lump a dark inside (two low cones, 12 triangles), so gaps look deep.
3. Cover the lump with about 24 small leaf sprays, 0.2 to 0.35 wide, unevenly placed and sized. Each has its own normal, pointing away from the lump. Every spray then takes one clean light step, which is what makes it look painted.
4. Take the colour from a ramp of five greens by how sunny the spot is, plus some chance. Shade shifts towards blue and light towards yellow; don't just darken one green.

### Everything else

- **Trunks:** bark, forks and limbs that can be seen under the crown from the game's camera (40° from above).
- **Forests:** fewer trees than now, because the crowns are wider (the trial plants up to 2 per tile instead of 3). Every tree a slightly different green. Young trees and scrub along the edge.
- **Beside houses and roads:** a tree within one tile of a building or road stands as the young form, so it hides nothing. When the building goes, the tall tree comes back. `TerrainChunk.rebuild()` is the place for it: when something is built or cleared, `main.gd` already has the land redrawn up to two tiles around it.
- **Distance:** three versions of each tree. Close up to about zoom 90, middle to about zoom 265, far beyond that. They share outline and colours, so no change can be seen while zooming. One far version per kind is enough for all its forms.
- **Wind:** crowns sway a little, in whole picture pixels, each bough slightly out of step. `CameraRig` already knows the size of a picture pixel (`px_world`, for the outline shader). Trunks and everything else that uses the same material stand still. It must not shimmer.
- **Yards:** `_tree`, `_cypress` and `_olive_tree` in `scripts/models.gd` are called from about 30 places in the building models. Give them the new look and keep their parameters, so every yard gets it at once.

**Not part of this task:** bamboo, lacquer and mulberry trees, shrubs, flowers, icons, and any game numbers.

## Where things are

| What | Where |
|---|---|
| Tree meshes | `Models.decor()` in `scripts/models.gd`: `pine`, `oak`, `cypress`, `olive`, and `pine_far`, `oak_far`, `cypress_far` |
| Leaf pictures | `PixelArt.Card` and `_card()` in `scripts/pixel_art.gd`, 16 × 16 each |
| Shader | `shaders/world.gdshader`: turns the cards to the camera, light in hard steps |
| What nature plants | `Wild._plants()` and `Wild._tree()` in `scripts/wild.gd` |
| Olive groves, trees a woodcutter plants | `Crops._work()` in `scripts/crops.gd` |
| Drawing, distances, clearing | `scripts/terrain_chunk.gd`: `rebuild()`, `_show()`, `TREE_FAR`, `FAR_TREES`, `FELLED` |
| Sun | `scripts/main.gd`: front left, 36° above the horizon |

## The trial

`trial_pine.patch` holds it: one pine form in three versions (600, 216 and 24 triangles). It applies with `git apply` to the files as they were on 2026-12-20. Use it as a start or only as an example. What is still wrong with it:

- There is only one form, and it looks a little like a broadleaf tree. Make the crown flatter, with wider gaps between the boughs and needles instead of round leaves.
- At zoom 12 the holes in the sprays look like pepper. Paint three or four different sprays, with ragged edges and hardly any holes inside.
- The lightest green is too yellow and jumps out when zoomed out.
- The sunny and the shady side of a bough hardly differ.
- `terrain_chunk.gd` checks for the name `pine`. Make it work for every kind.

An earlier round also showed two things to avoid: sprays placed evenly look like fish scales, and three of the larger trees per tile melt into one carpet.

## Limits

- **Per tree:** 600 triangles close up, 200 in the middle, 24 far away.
- **Whole picture:** 3 million triangles at any zoom. Measured at 1920×1080, looking at `82,158`:

| Zoom | 12 | 26 | 60 | 100 | 160 | 260 | 320 | 600 |
|---|---|---|---|---|---|---|---|---|
| Today, in millions | 0.75 | 0.79 | 1.41 | 1.68 | 2.27 | 1.77 | 1.47 | 0.45 |
| Trial, pines only | 1.22 | 1.15 | 1.89 | 2.00 | 2.57 | 1.86 | 1.53 | 0.54 |

## Traps

- **New scripts:** `play.bat` starts the game without the editor, so a new `class_name` is unknown and the game does not start. Use `const Trees := preload("res://scripts/trees.gd")` instead, or run Godot once with `--headless --path . --import`. A file of its own for the trees is a good idea: `models.gd` is long, and others work in it.
- **Leaf pictures:** a card's number is packed into the colour's alpha and can be 20 at most. 0 to 15 are taken. For more than five new ones, raise the `20.0` in both `pixel_art.gd` and `world.gdshader`.
- **Chance:** `Wild` draws from one random stream per tile. Pick forms and tints with `Wild.pick(tile, salt)`, not with new calls to `r`. Then rocks and flowers stay where they are, and a forest looks the same after loading.
- **Names:** `rebuild()` strips digits from the end of a name, so `pine0` to `pine3` work there. `_show()` does not strip them when it looks in `FAR_TREES`. The name `tree` must stay, because the pictures for the build menu ask for it.
- **Distances:** `visibility_range` counts from the camera, which stands 80 + 0.83 × zoom away. So 155 means zoom 90 and 300 means zoom 265.
- **Line endings:** keep those of each file. Most are CRLF, `wild.gd` is LF.
- **Others work in this folder too.** Read a file again right before you change it. Never write `data/gamerules.cfg`; the user edits it himself.
- **Tests** that touch saves put them back, but don't run them while the game is open, and run `test_land` and `test_menu` one after the other.

## Order of work

1. Finish the pine: all forms, all three versions.
2. **Stop and show the user** old and new side by side at zoom 12, 26 and 160, and once with the camera turned. Go on when he likes it.
3. Oak, cypress, olive.
4. Forest edges, young trees beside buildings and roads, yards, wind.
5. Tests, documents, report.

## How to look at it

From the game folder, on Windows:

```
tools\godot\Godot_v4.8-stable_win64_console.exe --path . --resolution 1920x1080 --quit-after 12000 -- --screenshot C:\temp\trees.png --views "112,174,12;112,174,26;112,174,26,1;104,178,60;99,164,160;99,164,320" --lay "house,107,170,0"
```

- A view is `x,z,zoom` or `x,z,zoom,quarter turns`. The pictures are saved as `trees_0.png`, `trees_1.png` and so on; the folder has to exist. These views show the same forest and house as `today_and_trial.png`.
- The run prints `prims`, the number of triangles, for the last view only. To measure, give one view, such as `--views "82,158,160"`.
- Olive grove: `--sample 99,164 --views "105,161,16"`.
- Trees in yards: `--screenshot C:\temp\yards.png --gallery warehouse,olivegrove,bakery,winepress`, without `--views`. Use ids from `data/buildings.json`; an unknown one hangs.
- On Linux without a screen, put `xvfb-run -a -s "-screen 0 1920x1080x24"` in front and add `--rendering-driver vulkan` (Mesa's lavapipe). A run takes about a minute.

## Done when

- [ ] At zoom 26 every tree in a forest can be told from its neighbour, and neighbours don't look like copies.
- [ ] At zoom 60 the four kinds can be told apart by outline and colour. At zoom 160 a forest has light and shade.
- [ ] Trees look right from all four sides, and at 1280×720 as well as 1920×1080.
- [ ] Nothing jumps while zooming past 90 and 265.
- [ ] A house and a road placed inside a forest can be seen completely from all four sides.
- [ ] Clearing a forest, planting trees, and saving and loading work as before.
- [ ] All limits are kept.
- [ ] A new `tests/test_trees.gd` checks: every kind has all its forms in three versions, triangles and heights stay within the limits, the same tile always grows the same tree, and a tree beside a house is low and grows tall again when the house is gone.
- [ ] All other test suites pass (list in `SKILL.md`; the balance test may be skipped).
- [ ] The old tree code is gone.
- [ ] `DESIGN.md` is up to date ("What grows", and the sentence that trees turn into a few big leaves far out). `SKILL.md` has the new test in its list, and a rule for trees in the user's own words once he has approved them.
- [ ] The user has a short report in plain words, with pictures, saying what was not checked (such as the speed on his PC) and that he has to restart the game.

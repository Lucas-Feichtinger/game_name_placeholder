# Task: new models for everything

The user asked for this on 2026-12-21, for the specs only. In his words:

> I want all models for buildings, landscape and fields and all other things too look like the trees do, not too detailed with gradient colors and ofc 3. You should write specs for future Modelling, as well as reusable functions so i can run many agents to model at the same time. Each building should take fill the space of squares on the map so its not only using 3 out of 6. detail should be there but not too much. each building should be unique with props according to the building, so for example the mill with the mule and stone as well as a storage and other details. Please write only the specs for now

**Started on 2026-12-22 with the woodcutter camp** (user: "start working on the woodcutter workshops"); see the board. "3" is read as 3D. What he said is fixed; **(default)** marks a suggestion that holds unless he says otherwise.

## What is in this folder

| File | What for | Who reads it |
|---|---|---|
| `TASK.md` | Order of the work, how many agents work side by side | the main session |
| `STYLE.md` | How a model looks: shapes, colour, size, limits | every agent, whole |
| `KIT.md` | The reusable functions, what a model file looks like, the checks | every agent, whole |
| `BUILDINGS.md` | One entry for each building: what stands on which tile | an agent reads **its own entry** |
| `LAND.md` | Fields, plants, rocks, roads, animals, people, ships | an agent reads **its own entry** |
| `before_after.png` | Left the mill of today, right a trial in the new style. Same plot, same camera; below at the zoom the game starts with | everyone |
| `trial_close.png`, `trial_mill.gd` | The trial close up, and its throwaway code. Take the method from it, not the code | the kit's builder |

## Why the last try failed

The first rebuilt tier 1 buildings came back with "did you really change the models? they look the same". Measured on 2026-12-21:

- **Pieces too small to see.** At the starting zoom (40) one picture pixel is 0.08 wide. A roof tile was 0.12, a straw 0.06, a wall patch 0.16. About 80% of all triangles were specks.
- **No gradient.** In a tree, half of a leaf's colour comes from how high it sits **in its own crown**. In `grown_kit.gd` height hardly counts, so every wall is one noisy tone.
- **Empty tiles.** 42 of 59 building types leave at least one of their tiles less than 40% covered. The shipwright uses 11 to 22% of three of its six tiles, the salt works 2 and 3% of two of its four.
- **Same outline.** One small house and a yard of little things, again and again.

The trial fixes all four with half the triangles (1,696 instead of 3,324).

## Order of the work

Nobody models before stage 1 is approved: the last failure came from building many before he had seen one.

**Stage 0: the kit. One agent, alone.**
1. Build `scripts/grown_kit.gd` as described in `KIT.md`, the loader in `scripts/models.gd`, and `tests/test_models.gd`.
2. Prove two things in the running game that the trial left open: the hand-made versions for middle and far, and a shaded roof side that isn't dead.
3. Then the kit is **frozen**: see "Changing the kit" below.

**Stage 1: three models to judge by. One agent each.**
The **mill** (his own example), the **shipwright** (six tiles, today the emptiest) and the **grain field**. Show him one picture of all three beside trees at zoom 40 and one at zoom 14. **Wait for his yes.** What he corrects goes into `STYLE.md` before anything else is built.

**Stage 2: everything else, in waves.** What the player sees first comes first. All models of a wave can be built at the same time.

| Wave | Models |
|---|---|
| 1. Start of the game | house tier 1 (4 forms), harbour, storehouse, temple, fishery, olivehut, lumberjack; roads |
| 2. Tier 2 | house tier 2 (4), agora, barn, bakery, flaxhut, weaver, tailor, sailmaker, clayshed, potter, limequarry, stonemason |
| 3. Land | the other fields, bushes and flowers, rocks, animals |
| 4. Tier 3, goods | house tier 3 (4), vinehut, winepress, olivepress, goathut, parchmenter, architects, kiln, coppermine, smelter, toolsmith |
| 5. Tier 3, city and army | bathhouse, gymnasium, quarry, sculptor, tinmine, foundry, barracks, armoury, bowyer, watchtower, stockade |
| 6. Sea and people | ships, rowboat, pier, bridges; the walkers |
| 7. East | jadehouse (3 tiers), shrine, paddyhut, bamboohut, saltpans, incensehut, mulberryhut, jademine, porcelainkiln, incensemaker, lacquerhut, lacquerworks, silkworms, silkweaver, jadecarver |
| 8. Later tiers | house tiers 4 and 5, sheepfold, murexhut, dyeworks |

After every wave: one picture of the whole wave side by side for him, then the next.

**The four tier 1 houses** are rebuilt (`scripts/models/grown/house1.gd`); the old sculpted huts and their scripts are gone.

## Many agents at once

**One model, one file, one agent.** Every model lives in `scripts/models/grown/<model>.gd`. The loader finds it by its name, so nobody has to touch a shared file to add one. As long as the file isn't there, the old model shows.

| Who | May write |
|---|---|
| Modelling agent | its own `scripts/models/grown/<model>.gd`, its pictures in `tasks/modelling/shots/<model>_*.png`, its report `tasks/modelling/reports/<model>.md` |
| Main session | everything else: the kit, `models.gd`, `crops.gd`, `wild.gd`, tests, `DESIGN.md`, the board below |

- **How many:** start with 3. If they don't get in each other's way, 6. The limit is the computer, not the files: every agent starts the game for its pictures. `CLAUDE.md` says 3 at most; the user asked for many here, so this file goes first for modelling.
- **Pictures:** only one agent at a time runs the game with a window. Whoever does writes its name into `tasks/modelling/shots/BUSY` and removes it afterwards; a BUSY older than 5 minutes doesn't count. Tests without a window can run side by side.
- **Not in git yet:** commit before each wave.
- **No agent starts another one.**

### Changing the kit

A modelling agent never edits `grown_kit.gd`. If something is missing, it writes the function into **its own file** and lists it in its report under "For the kit". After the wave the main session moves what two or more models need into the kit and runs `tests/test_models.gd` on all of them.

### What an agent is told

> Model **<model>** for this Godot game. Read `tasks/modelling/STYLE.md` and `KIT.md`, and the entry **<model>** in `tasks/modelling/BUILDINGS.md` (or `LAND.md`). Look at `before_after.png` and `trial_close.png` in that folder and at the references the entry names. Write only `scripts/models/grown/<model>.gd`. Choose the arrangement first ("The arrangement" in `STYLE.md`): never a house on one half and work places on the other; say in your report which one you chose and why it suits the trade. Place the big masses first and look at them at zoom 40 before you add any prop. Finished means: `tests/test_models.gd -- <model>` passes, and you have looked at your pictures at zoom 40, 14 and 7 and gone through the list at the end of `STYLE.md`. Report in `tasks/modelling/reports/<model>.md`: what you made, the picture paths, what you are not happy with, and "For the kit". Start no other agents and change no other file.

### What the main session checks

1. The test, and that no other file was changed.
2. The zoom 40 picture: can you tell what it is without its name?
3. Side by side with the rest of the wave: no two with the same outline, same arrangement, same roof and same colours, and none that is half house, half work places.
4. Send it back with the one thing to change, at most twice; then hand it to `solver` with what was tried.

## The board

The main session keeps it. States: open, building, to check, sent back, done.

| Model | Agent | State | Note |
|---|---|---|---|
| kit | main session | building | 2026-12-22: the colour (`mass`, `shade`), `piece`, `block`, `beam`, `cyl`, `drum`, `lump`, `rock`, `heap`, `sheet`, `face_round`, `trunk`, `fire`, `tool` (axe, saw), the loader in `Models.building` and `tests/test_models.gd`. Walls, roofs and most props still to come. Middle and far versions are still made from the near one |
| lumberjack | main session | done 2026-12-22 |
| harbour, storehouse, temple, fishery, olivehut, house1 (4 looks), stone roads and yards | main session | done | 2026-12-22, wave 1 complete; pictures sent to the user |
| house2 (4 looks) | main session | done | 2026-12-22, plan approved by the user |
| house3 (villas of 1 to 4 houses) | main session | done | 2026-12-22, his idea; `tests/test_villas.gd`, `tests/test_villa_game.gd` |
| Kythera, the Spartans' fort (`grown/spartan_fort.gd`, its island in `World.OUTPOSTS`) | main session | done | 2026-12-22; look only, trade and troops come later; `tests/test_outposts.gd` |
| the 13 tier 2 workplaces | main session | done | 2026-12-22, wave 2 complete |
| the Jade isles, tiers 1 and 2: jadehouse (8 looks), paddyhut, saltpans, bamboohut, incensehut, incensemaker, mulberryhut, silkworms, silkweaver, porcelainkiln, shrine | main session | to check | 2026-12-22, picture `jade_isles.png` |
| the Jade isles, the later workplaces: earthpit, rammersyard, shennong, jiaodi, fort, warworkshop, mirrormaker, pearlfishery; the five eastern fields; warriors, crossbow cart, trebuchet | main session | to check | 2026-12-22, picture `jade_workplaces.png`; `tests/test_jadework.gd` |
| the land of the Jade isles: 9 trees, 4 plants, karst pillars, round boulders, 6 animals and egrets | main session | to check | 2026-12-22, picture `jade_land.png`; `tests/test_eastland.gd` |
| the last 27: waves 4, 5, 8 and the rest of the Jade isles | main session | to check | 2026-12-23, picture `last_27.png`; still old: only the Jade house of tier 13 |
| wheat | | open | stage 1 |

## Done when

- Every model in `BUILDINGS.md` and `LAND.md` has its file, and the old functions in `scripts/models/` are gone.
- `tests/test_models.gd` passes for all of them; so do the older tests.
- A town of 60 buildings draws at least as fast as before. Average triangles for a building today: 3,591.
- `DESIGN.md` describes the new way in place of the old, and his corrections are in the interpret skill.

# Late-game speed: what made it stutter, and the patches

Measured on 2026-12-25 on this laptop (Radeon 860M, mains power, 1920x1080, default settings). All times are in ms unless something else is said.
The patches are in `_backup/2026-12-25-speed/`, made against the project as it was that day at 12:11. All of them are **in the project since 2026-12-28**, 20 after the user agreed to it. The files from before are in `_backup/2026-12-25-speed/before/`.

## In short

- **The stutters came from scripts, not from the picture.** Once a second the game did 80 to 150 ms of work in one frame, and in a fight 1 to 2.5 **seconds**. The patches take most of that away.
- **The rules are untouched.** Money, goods, ships and squads are the same to the last digit after 15 game minutes on both maps, and after a fight of 40 squads.
- **The look is untouched, but for one thing the user agreed to:** the shadow map has 4096 dots instead of 8192. Everything else is the same to the pixel.
- **Both budgets (no frame over 33 ms, 60 fps in the middle) are not met everywhere yet.** See "What is left".
- **One decision is open**, see "For the user to decide".

## The scene

A generated Medium map (756x756, 1,873 buildings on 6 of 31 islands) and a Large one (901x901, 1,833 buildings). Both have Greek and Jade towns in all tiers with their real models, walls, 28 ships (some with escorts), 23 squads, 43 to 50 carriers, places, and Telchines on Strong with their lair.

## Before and after

Before = the project as it was at 12:11. After = with patches 01 to 14, without 20. Large: 2 runs before, 1 after. Medium: 1 before, 2 after, so its numbers are less certain. On mains, no other game open.

Frame times, before > after:

| Large map | middle | 99 % under | worst |
|---|---|---|---|
| Watching at zoom 14 | 11.3 > 9.5 | 96 > 53 | 114 > 72 |
| Watching at zoom 40 | 19.1 > 18.5 | 102 > 49 | 116 > 50 |
| Watching at zoom 63 | 24.1 > 23.4 | 90 > 54 | 100 > 55 |
| Watching at zoom 160 | 34.5 > 33.5 | 102 > 58 | 110 > 59 |
| Fight, 20 squads against 20 | 19.8 > 15.6 | 2312 > 46 | 2394 > 56 |
| The fight begins | 18.8 > 15.6 | 2297 > 171 | 2297 > 171 |
| Path of 20 tiles | 26.6 > 18.8 | 321 > 165 | 321 > 165 |
| Autosave | 18.9 > 18.6 | 127 > 34 | 127 > 34 |
| Opening production | 19.1 > 18.6 | 94 > 99 | 94 > 99 |
| Opening trade | 29.9 > 19.2 | 128 > 100 | 128 > 100 |

| Medium map | middle | 99 % under | worst |
|---|---|---|---|
| Watching at zoom 14 | 9.5 > 8.6 | 129 > 31 | 145 > 90 |
| Watching at zoom 40 | 15.0 > 17.8 | 131 > 81 | 134 > 86 |
| Watching at zoom 160 | 38.6 > 34.2 | 112 > 75 | 119 > 85 |
| Fight, 20 squads against 20 | 25.3 > 25.3 | 1918 > 47 | 2493 > 61 |
| Autosave | 22.8 > 24.6 | 94 > 39 | 94 > 39 |

### Memory

Growth over a long game was not measured. After loading: 748 MB, 742 MB before.

## The causes, the biggest first

| Cause | What it cost | Patch |
|---|---|---|
| Squads in a fight looked for their way anew every second, also to goals nobody can reach. Those searches ran into the limit of 8,000 tiles: 26 of 197 searches took 17.5 of 19.3 s | frames of 1.1 to 3.8 s (headless) | 08 |
| Ships looked for sea routes over the whole map, the same ones again and again. Escorts do it every second | 80 to 190 ms a second | 01, 20 |
| The once-a-second work walked over every building for each question, and worked out each house by itself | economy 16, army 14 ms on top | 03 |
| Autosave: the land and all tiles were packed on the main thread | 72 to 95 ms | 04 |
| The road preview looked for a way at every step of the mouse, and once more for the click | up to 150 to 210 ms | 09 |
| The first building of a kind compiled its model's script during the game | 50 to 70 ms, harbour 231 | 05 |
| Building redrew the ground and its plants in one frame | 35 ms on a full piece of land | 06 |
| Signs, animals, routes and the small map were worked out in full every frame | 1 to 3 ms a frame | 07 |
| The closed storage panel was built anew right after a jump to another town | 20 to 40 ms | 13 |
| The shadow map of 8192 dots | 2 to 7 ms of graphics card time a frame | 12 |

## The patches, in the order to apply them

From the project's folder: `git apply --whitespace=nowarn _backup/2026-12-25-speed/<patch>`. All of them apply cleanly in this order to the project of 12:11.

| Patch | What it does | Touches | Risk |
|---|---|---|---|
| 01 sea routes | Straight runs over open water need no search, known routes are kept until something is built in the water, the blocked spot is tried first. | `sea.gd`: `route`, `clear`, `_straighten`, `_go_round` | small: 2,674 port pairs on both maps are the same |
| 03 the second | Lists of buildings by island and kind from the index; houses that are alike are summed once. | `world.gd` `ensure_index`, `of_type`; `economy.gd` `tick`, `_tick_isle`, `_house_tick`, `_consume`; `army.gd` `tick`, `_heal`, `_walls`, `_nearest_foe`; `fleet.gd` `stands` | middle: much code, but the same numbers |
| 04 autosave | The land is kept as bytes as well, and the worker that writes the file now packs it too. | `save_game.gd` `pack`, `write_soon`, new `_take`, `_plain`; `world.gd` `_fell`, `plant`, new `kinds`, `_turn`; `main.gd` `_ready`, `_take_up` | middle: **whoever changes `terrain` in a running game must do it with `World._turn()`** |
| 05 model scripts | Compiled while loading and kept. | `models.gd` new `file`, `prepare`; `main.gd` `_ready` | small |
| 06 building | The plants of a piece of land come one frame after its ground. | `terrain_chunk.gd` `rebuild`; `main.gd` `_process`; `test_land.gd` | small: plants are one frame late |
| 07 every frame | Signs only for what is in view, animals only near the camera, routes and small map redrawn every few frames, the tile under the mouse looked up once. | `signs.gd` `_draw`; `fauna.gd` `_process`; `lanes.gd` `_draw`; `minimap.gd`; `main.gd` `_process` | small: 6,434 signs in 160 views are the same; dots on the small map move up to 4 frames late |
| 08 soldiers' ways | Each tile is looked up once, answers are kept until something is built, goals behind water are seen at once. | `world.gd` `march_route`, `can_march`, new `_march`, `_way`, `_look_for_way`, `_survey`, `_is_cut_off` | middle: a new search, but 812 ways and roads on both maps are the same as before |
| 09 roads | The road tool uses the same search. | `world.gd` `road_path` | as 08; 677 roads are the same |
| 10 marks | The marks under picked squads ask for four heights a piece, not six. | `battle_marks.gd` `_quad` | none |
| 11 loading | Carriers, animals and Telchines ships are made while loading, the walking grids once instead of twice. | `main.gd` `_ready`; `models.gd` `prepare`; `figures.gd`, `fauna.gd` new `prepare` | small |
| 12 shadows | Shadow map of 4096 dots at first. "Crisp" (8192) stays a choice in Settings > Graphics > Shadows. | `settings.gd` `ROWS`, `QUALITY`, `_apply_world`; `test_menu.gd` | small, visible: see the pictures |
| 13 storage panel | While it is closed, it is built anew only in calm frames. | `storage_panel.gd` `_process`; `main.gd` new `is_busy` | small |
| 14 measuring | `tests/speed.py`, `tests/speed/`, and the suite `tests/test_speed.gd`. | new files only | none |
| **20 escorts** | Escorts sail on along the way they have instead of searching every second. | `sea_fights.gd` `tick`, `_think`; `sea.gd` new `follow` | single fights can end differently, see "Escorts" |

There is no patch 02: it became 20.

## Same game as before?

- **Economy:** 15 game minutes at x3 with Telchines, old against new: no difference, on both maps.
- **Fight:** 90 s with 40 squads, all their places, hit points and ways: none differs.
- **Ways and roads:** 402 on Medium and 410 on Large, none differs.
- **Picture:** old and new at zoom 14, 40 and 63: no pixel differs. At 160 and 320 only two ships do, which rock with the real clock. For this the people had to be given a fixed pose (they take theirs from a number that changes with each start).
- **Suites:** in the project on 2026-12-28, 55 of 56 pass. `models` fails on 18 outdated entries, the same as without the patches (the test was fixed later that day).
- `test_speed` counts the work done (searches, sums, signs, animals), not the time, so it says the same on every computer.

## Escorts (patch 20)

An earlier Medium run with it had 33 instead of 81 ms (99 %) at zoom 40 and 40 instead of 83 at zoom 63. It is not measured again with the final version. What it does to the game, 8 runs of 20 game minutes each way on Medium, Telchines on Strong (2026-12-28):

| Sum of 8 runs | Without | With |
|---|---|---|
| Telchines ships sunk | 36 | 38 |
| Own warships lost | 6 | 4 |
| Own traders lost | 0 | 0 |
| Bounty, gold | 5400 | 5700 |
| Robberies | 95 | 91 |
| Escort more than 12 units behind | 5 % of the time | 8 % |

Only the last row is more than the spread between runs: it was higher in all 8 pairs.

## For the user to decide

- **Picture when zoomed far out.** "Finer" instead of "Sharp" saves about 12 of 32 ms at zoom 160.

## What is left

- Zoom 160 stays at about 30 fps: the graphics card is the limit.
- Opening production or trade: about 100 ms. The first moment of a fight and a 20-tile path: about 170 ms.
- Sending a ship far off: 70 to 80 ms.
- A game that starts from an older version keeps the player's own choice of shadows; only Crisp, the first choice of then, becomes Good.

## How to measure again

```
python tests/speed.py                         Medium map, every part, about 6 minutes, in the game's window
python tests/speed.py large zoom,fight        Large map, only these parts
python tests/speed.py medium zoom -n 3        three times, the table shows the middle run
python tests/speed.py medium zoom -o old.txt  keep the result; compare two with --compare old.txt new.txt
python tests/speed.py --profile               which functions take the time
python tests/run.py speed                     the suite that counts the work
```

- The town is made once and kept in the temp folder; `--fresh` makes a new one. The player's own saves are never touched.
- Only on mains power, with no other game open. On battery the graphics card is slower and the numbers are worth nothing; each result says which it was.
- Runs of the same version differ by up to 30 % in graphics card time. Alternate old and new, and take at least two of each.

## Corrections to older plans

- `performance.md` says the shadow map's size costs nothing. That is not so any more: 8192 instead of 4096 dots costs 3.9 / 7.1 / 6.6 / 4.7 / 2.2 ms at zoom 14 / 40 / 63 / 160 / 320 (alternated within one run, on mains).

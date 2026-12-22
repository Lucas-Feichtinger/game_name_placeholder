# Code review of the whole codebase, 2026-12-22 (commit ecbd118)

Six read-only reviewers, one area each. **All of it was fixed the same day**, with a test for nearly every bug, except:
- **25** Far versions reach the engine now, but looked wrong at zoom 40. Buildings stay in full; only their shadows get simpler past zoom 110. A real gain needs separate far shapes.
- **29** A harbour in hand near the coast still has single slow frames of about 50 ms, cause not found.
- **E** `house_tax` / `_house_tick` and the fort's own helpers stay double: merging them would cost speed or change the model.
- `test_play` hung once in a scratch copy and never again in more than 90 runs; `tests/run.py` now prints the last lines of a suite that hangs.

Line numbers below are those of commit ecbd118; ships now live in `fleet.gd`, the placing preview in `build_preview.gd`, the debug pictures in `debug_views.gd`.
 **✓** = the main session also read the cause in the code; the rest rests on the reviewer's own check. Not done: pictures, frame rate with rendering.

## A. Losing work or buildings
1. ✓ **Demolish sticks on.** `main.gd` `_unhandled_input`, `set_tool`: `painting` is not cleared when a drag is cancelled with Esc or right-click, so the next demolish/upgrade tears down or upgrades what the mouse passes. Fix: clear it in `set_tool()` and on every left release; clear `drag_from` there too (selection box sticks the same way).
2. ✓ **Saves are written over the old file.** `save_game.gd` `_spill`. Fix: write to `.tmp`, check, rename. F9 should go on to the next readable save (`main.gd` `load_game`); a damaged file is reported as "older version".
3. ✓ **Tests can lose the player's files.** `test_land.gd` deletes `save.json`/`autosave.json` and puts them back only at its end; also gives them a new date, so they become "newest". Same pattern with `settings.cfg`/`ui.cfg` in `test_ui`, `test_menu`, `test_bar`. Fix: tests use their own paths.
4. **A crashed test reports success** (exit code 0 through `--quit-after`). Fix: one runner that wants exit 0, a "0 failure(s)" line and no "SCRIPT ERROR"; name it in SKILL.md and checker.md.
5. ✓ **Squads in training vanish on load**, price included. `save_game.gd` `pack`, `main.gd` `_take_up`.
6. Autosave does not count while paused (`main.gd` `_process`) ✓.

## B. Wrong behaviour
7. ✓ **Raid never ends when its ship is sunk while the raiders are ashore.** `army.gd` `_raids`: `var ship: Ship = r["ship"]` fails on the freed ship; no more raids until a load. Fix: untyped, plus `is_instance_valid`.
8. ✓ **Changing the stop a ship is sailing to** trades with the new harbour from the old one. `main.gd` `_set_stop`.
9. ✓ **In debt nothing can be built, not even what costs no gold.** `economy.gd` `cost_problem_of`.
10. ✓ **A field moved to another farm works for nobody.** `world.gd` `move` keeps the old owner.
11. ✓ **Workshops make about 3% less than shown** (15 s ones 6%): the rest of a round is dropped. `economy.gd`, the `progress` lines. Fix raises real output: rerun `test_balance`.
12. ✓ Raid and Kraken clocks are not reset by new game or load (`army.time`, `deep.time`).
13. While paused the HUD does not follow the camera to another island (`main.gd`, `hud.update_stats`).
14. ✓ Ledger keeps goods under an old heading (`production_screen.gd` `_same_list`).
15. ✓ Ledger errors on tab IV/V when moving to the Jade isles (`_fill_tabs`, `shown_tiers`).
16. ✓ Esc closes the ledger, but the build menu stays away and the button lit (`main.gd` KEY_ESCAPE; use `production.toggle()`).
17. ✓ Island figures (tax, upkeep, people) freeze when its last building goes (`economy.gd` `tick`).
18. After new game or load while paused the old income stays (`save_game.gd` `restore`).
19. Small: price colours on panel buttons go stale (`selection_panel.gd` 203-224); ✓ temple panel shows no reach or gift (`_temple`); ✓ gods still on goods cards (`hover_card.gd` 461); "Load and unload" dead while the ledger is open; deleting a save always says "Deleted." (`game_menu.gd` 332); old highlight after F9; stop/escort tool survives its ship; Q turns the view on AZERTY; a save with damaged terrain is not refused.

## C. How it looks
20. ✓ **Rivers turn to noise the longer the game runs.** `river.gdshader` `speed` differs per pixel and is multiplied by time. Fix: one speed per lane.
21. ✓ Stone texture has an unpainted black stripe (`pixel_art.gd` `_masonry`: 64 rows, 12 × 5 painted). Shrine worst.
22. ✓ Yard ground stays on the water side of a harbour after new game/load (`land.gd` `reset`).
23. ✓ Tilted parts of old models sit in the wrong place (`_fb` with a rotation that also turns the place): pirate longhouse `war.gd` 319-321, sculptor `town.gd` 204, parchment maker 167-186, sheep farm `country.gd` 54, tin mine 251-253. (✓ for the longhouse only.)
24. Fast/Balanced grass jumps across a 32×32 block at each build (`world.gdshader` 40). Olive groves over a block border get two gates or none (`crops.gd` `_due`). Bushes and rocks beside a building keep their old height (`terrain_chunk.gd` 219-244). Ground between close buildings depends on settling order (`land.gd`). Four old workers stand in props (bathhouse, incense maker, copper mine, lacquer grove).

## D. Speed
25. ✓ **Far versions of buildings never reach the engine**: no index list in `base.gd` `commit()`. `_mirror` in `models.gd` must change with it. `test_grown` and `test_houses` only read the `lods` note. Check pictures: they were never seen.
26. ✓ **Loading a 1,956-building town: 5.2 s in `restore()`**, 0.66 s at 838. `world.gd` `add` runs `field_owner` per field, then the saved owner replaces it.
27. Economy tick 24-26 ms in the 1,956 town (5-6 ms at 838), 10.6 ms of it ✓ `_working_near`.
28. Dotted course of a selected ship is rebuilt every frame: 7.1 ms for a long one (`main.gd` `_draw_ship_marks`).
29. Laying fields: 4.5 ms per tile moved with 1 farm near, 26 ms with 12 (`_refresh_preview`). Harbour in hand: 17.6 ms, worst 49.
30. ✓ Models of one look are stored up to 4 times (8 mirrored): `variant` in the key, used only by house tiers 1-2 (`models.gd` `building`).
31. Idle and off-screen figures animate every frame: 1.8 ms per 1,000 idle (`worker.gd` `_process`).
32. ✓ `build.bat` ships the Godot editor program as the Windows game instead of the release template.

## E. Clean-up
- Unused: `grown_kit.gd` 41-336 and 358-371 except `rnd` and `bush` (~290 lines); `civic.gd` `_warehouse`, `_temple`; ✓ `tools/houses/` and `shaders/painted.gdshader`; `Economy._grow`, `World.buildings_on`, `Land.shore_at`, `main.moored_at`, `Hud.people_text`, `army.gd` 246 `b["shooting"]`, `spartan_fort.gd` 660.
- Double: quay helpers in `storage_panel.gd` and `main.gd`; `StoragePanel._nets` and `ProductionScreen.ledger`; helpers in `harbour.gd` and `spartan_fort.gd` that repeat `grown_parts.gd`.
- Split `main.gd`: debug pictures (2260-2785), ships and colonies (1089-1549), placing preview (1767-1962).
- Missing tests: cut-off save, trade ship's full loop, loading with ships and troops aboard, sunk raid ship, field moved to another farm, `Land.reset` paint, shown rate against goods made.

# Task: battles

The user asked for this on 2026-12-20. In his words:

> ships should be able to take soldiers aboard, like fill up the inventory for normal ships but war ships have extra slots. The battles should play similar to bannerlords or total war. tactics play a crucial role, like flanking or damage types spears vs horse, bow vs spear, horse vs bow and swords vs siege units and spears. As well as armor types later on. each unit should have 6 soldiers. We need the soldier types as well. Create units with animations with focus on good looking battle scenes.

What he said is fixed. Everything marked **(default)** is a suggestion: build it that way unless he says otherwise.

**2026-12-23: Stage 1, the look, is built** (DESIGN.md 8.1, `figures.gd`, `squad.gd`, `battle_fx.gd`, `war_rigs.gd`), with blood, which he asked for. **Orders, formations, flanks and charges** are built too (DESIGN.md 8.1, `battle_menu.gd`, `battle_marks.gd`, `[battle]` in the rules sheet). **Morale and fleeing** followed the same day (`tests/test_morale.gd`); question 2 below was built as suggested: who flees survives. Still open: 6 men, damage table, tiredness, cavalry and the other types, ships, the enemy's tactics.

## Start here

1. Read `.claude/skills/interpret/SKILL.md` and `CLAUDE.md`. The skill lists battles as "Parked": he has now brought them back, so take that word out. He directs and plays and does not know the files. Talk to him in plain words and show him pictures.
2. Read `DESIGN.md` section 8. Battles happen **on the island map, in real time, with no separate battle scene and no loading**, while the economy keeps running.
3. Look at `today.png` in this folder, then at `scripts/army.gd`, `squad.gd`, `worker.gd` (soldiers), `ship.gd`, and `tests/test_army.gd`.
4. This is a big system: plan first, then build it in the stages below. Commit or back up before each stage.

## What is there today

Build on this, don't start over:

- Barracks train hoplites and archers (8 men each) for gold, armour or bows, and people. Soldiers are missing from the workforce while they live, and cost upkeep.
- Squads are picked by click or box, march by right-click, attack, heal near a barracks, and are saved.
- A squad fills one hold slot of a ship, boards by right-click on the ship, and lands on the nearest shore.
- Pirates raid harbours and hold Skyros behind a stockade.

What is wrong with it:

- **No tactics.** A fight is damage per second against one pool of hit points. The rules know no facing, flank, morale, formation, charge or damage type.
- **Too coarse.** `Army.tick()` runs once per game second. Charges and flanking need about 10 steps a second.
- **It looks stiff.** Men stand 0.3 apart and melt into one block, all do the same movement, nobody has an opponent, no arrows fly. `today.png` shows it (a test with 30 squads put close together, at zoom 12 and 26).
- **It won't scale.** Each man is 15 nodes, moved one by one in script.

## Soldier types

Every unit has **6 soldiers**: 6 men, 6 riders, or one machine with a crew of 6. Each type must be recognisable by its outline alone at zoom 32.

| Type | Class | Look | Role | People and cost (default) |
|---|---|---|---|---|
| Hoplites | Spear | Bronze helmet with crest, round shield, long spear, red | Hold the line, stop horses | Spartiates; armour |
| Machairophoroi | Sword | Short curved sword, smaller shield, no crest, fast on foot | Break spear lines from the side, kill siege crews | Perioikoi; bronze, armour |
| Toxotai | Bow | Pointed cap, bow, quiver | Wear down slow spears from afar, weak up close | Perioikoi; bows |
| Hippeis | Horse | Rider with javelin and cloak, horses in several coats | Charge archers, flanks and the rear | Spartiates; horses, armour |
| Krios | Siege | Battering ram under a hide roof, 6 men pushing | Breaks gates, walls and stockades | Perioikoi; wood, tools, hides |
| Lithobolos | Siege | Stone thrower, crew loads and winds it | Hits walls and tight formations from very far, slow | Perioikoi; wood, tools, sails |

- Horses need a new good and a **horse farm** with its own pasture, model, icon and workers **(default)**. No other new goods.
- Pirates need the same classes with their own look (spear, sword, bow), or the tactics mean nothing against them.
- Later, not now: javelin throwers, eastern units, heroes.

## Who beats whom

He fixed the first four lines. The last line and all multipliers are starting values for the balance test **(default)**.

| Strong | Against | Damage |
|---|---|---|
| Spear | Horse | × 2, and a charge into the front of a standing spear line hurts the riders |
| Bow | Spear | × 1.5 |
| Horse | Bow | × 2 |
| Sword | Siege, spear | × 2 and × 1.5 |
| Horse | Sword | × 1.25, only while charging |

- **Siege** does full damage to walls and buildings and little to loose soldiers. Other units barely scratch walls.
- **Armour types come later.** Prepare for them only this far: every attack has a damage type, every unit has an armour type (all "normal" for now), and one table in the rules sheet joins the two. Don't build the armour system.

## Tactics

Position must be able to beat numbers.

- **Facing:** the rules know where a unit looks. A hit from the side does × 1.5, from behind × 2, and shields only protect the front. Turning takes time.
- **Charge:** speed on impact adds damage and knocks men down. It needs a run-up, so cavalry that stays in a melee loses its edge and should pull out and charge again.
- **Formations (default):** line, shield wall (slow, safe from the front and from arrows), loose (good against arrows and stones, bad against horses), wedge (cavalry).
- **Morale (dropped by the user, 2026-12-23: "remove the routing"; now a small bonus from the town, DESIGN.md 8.1):** falls with losses, hits from the side or rear, and friends fleeing nearby; rises with friends close by and a won fight. At the bottom the unit runs. It can rally if nobody chases it.
- **Tiredness:** running and fighting tire a unit, rest restores it.
- **Ground:** high ground helps archers and chargers; woods slow horses and stop arrows; cliffs, rivers, bridges and narrow passes already exist and should matter.
- **No hidden rules:** the panel says in two or three words what is happening ("Flanked", "Charging", "Tired", "Out of reach").

## Controls

As in Total War, but light enough for a city builder.

- Right-click marches or attacks. **Right-drag draws the line**: where it stands, how wide, and which way it faces, with a preview of every man's place.
- Double right-click runs. Shift adds waypoints.
- Orders also work **while the game is paused**. Add half speed next to 1×, 2× and 4× **(default)**.
- Buttons and keys for formation, hold ground, fire at will, charge, retreat. Ctrl + number makes a group. No clash with the keys in `GameMenu.KEYS`; add the new ones there.
- With soldiers selected, **unit cards** stand over the bottom bar in place of the building menu: picture, men left, morale, what it is doing.
- A banner over each unit shows its class and side. It belongs in `scripts/signs.gd`, so it stays readable when zooming out.
- Follow the UI rules in the skill: parchment and charcoal, hover cards, sentences in `data/texts.json`.

## Ships

- **Normal ships:** soldiers fill the same hold slots as goods. Infantry and archers take 1 slot, cavalry and siege 2 **(default)**.
- **War triremes:** extra slots for soldiers only, next to the hold: 4 **(default)**. Goods never go there.
- The ship panel shows both as rows of slots with the unit's picture. Clicking a unit lands it; one button lands all.
- A trade route keeps running with soldiers aboard and only uses the slots that are free.
- Men on board can be seen on deck. They climb aboard and jump ashore one after another; nobody pops in or out.
- Ramming and boarding enemy ships is not part of this task.

## How it must look

This matters as much as the rules. A screenshot of any fight should look like a scene, not like blocks on a board.

- **Men, not blocks.** Wider spacing, uneven ranks, small differences in height, colour, shield and helmet. Each man finds an opponent, steps up to him and fights him.
- **Animations per class:** idle (shifting weight, looking round), walk, run, fighting stance, at least 2 attacks, block, hit, knocked down, dying (at least 3 ways), fleeing, cheering after a win. Horses: stand, walk, gallop, rear up, fall. Archers: draw, aim, loose. Siege: push, swing, load, throw.
- **Nothing in step:** every man has his own timing. The weapon lands when the damage does.
- **The battlefield:** arrows fly in an arc and stick in shields and the ground, dust under hooves, sparks on bronze, splinters from walls, trampled grass, fallen men and shields that lie there for a while. No blood or gore **(default)**.
- **Pixel style:** the people's proportions, the shadows and the outline of the game. It must read at zoom 12, 26 and 60 at 1920×1080.
- **Speed:** 40 units (240 men) fighting at once with no visible drop. Draw men as instances with the animation in the shader or baked into a texture, not as 15 nodes each. Measure before and after, and say on which machine.

## Stages

Stop after each one, show pictures, and say what he can try. Go on when he agrees.

1. **The look.** One hoplite, one swordsman, one archer and one rider with their animations, and a staged clash of 4 units. Only pictures and a scene to watch. He decides about the style here, before everything is built on it.
2. **The rules.** 6 men, 10 steps a second, facing, the damage table, charge, morale, formations, with tests.
3. **The controls.** Drawing the line, orders while paused, unit cards, banners. And a **Test battle** button in Sandbox: pick both armies, place them, watch or play. This is how he tries everything.
4. **All types.** Cavalry with the horse farm, swords, siege, recruiting, icons, texts.
5. **Ships.** Slots, deck, landing.
6. **The enemy.** Pirates use the rules: archers behind the line, flanking, pulling back when beaten. The stockade becomes a real siege. Raids get stronger with the town.
7. **Balance, speed, notes.**

## Done means

- `tests/test_army.gd`, or a new `tests/test_battle.gd`, proves over 100 simulated fights each:
  - The strong class wins at least 9 of 10 duels against the one it beats, at equal cost.
  - The same unit loses a fight from the front and wins it from behind.
  - Three units that flank beat four that just walk forward, at least 8 times in 10.
- No man freezes, wanders off or stands in a wall or in water.
- All unit numbers live in `data/gamerules.cfg` with short comments, in a new section. Only add to that file: he edits it himself.
- Old saves load; squads of 8 become 6. A fight in progress survives saving.
- Everything is free and unlocked in Sandbox.
- The gold balance he approved does not change. Suggest changes, don't make them.
- Every new unit, good and building has its own icon, description, model and button.
- All suites pass, `DESIGN.md` section 8 is rewritten, his new rules are in the skill with his words and the date.

## Ask him first

In plain text, only these:

1. Are horses from a new horse farm fine, or should cavalry simply cost gold?
2. When a fight is lost, are the soldiers dead for good, or do some come home wounded? (Suggested: fleeing men survive.)
3. Should battles only be against pirates for now, or is a rival city coming soon?

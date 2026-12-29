# From here to a finished game (plan, 2026-12-22)

User, 2026-12-22: "plan the next steps for the game towards a finished product". Nothing here is started; he gives the go stage by stage. (default) = Claude's proposal, waiting for his word.

## 1. Where the game stands
| Part | State |
|---|---|
| Building, roads, carriers, storage, production screen | works |
| Greek tiers 1–3, Jade isles tiers 1–3 | play; the eastern numbers are only proven in tests |
| Generated maps, settling, ships, shared routes | work; no long game has been played on a generated map |
| Greek tiers 4–5 | numbers and houses exist, but no content of their own; parked |
| Fighting | simple squads, a pirate stockade and raids; the real battles are planned in `tasks/battles/TASK.md`, not built |
| Gods, buying and selling, rivals | parked or not there |
| Models | 28 workplaces still have the old look (list in section 4), tier 13 houses too |
| Sound and music | **none at all** |
| Home screen, first steps, a goal to play for | **none**: the game opens in a running town |
| Name | **Plutus** (2026-12-23) |

So the building game is far along. What is missing is a beginning, an end, a threat, and sound.

## 2. What "finished" means (default)
- A player who has never seen it starts from a home screen, learns the first ten minutes from the game itself, and knows what to aim for.
- One game lasts about 8 to 15 hours, has an end that feels earned, and can go on after it.
- Three Greek and three eastern tiers, one real enemy, one trading partner. **Tiers 4 and 5 and the gods come after the first release**, as an update: they add length, not a new kind of play.
- Every building in the new style; sound and music everywhere.
- Runs at 60 frames a second on an ordinary laptop, survives long games, and its saves outlive updates.

## 3. The stages
Each ends with something he can play. The order puts what could change the design first, and what only polishes it last.

### Stage 1: The two towns hold together
1. DONE All tests green again, everything committed.
2. DONE The **four-town test** (`shipping-tier-2.md`, section 6): four full tier 2 towns for 30 minutes, and one route taken away has to show on the red !. `tests/test_four_towns.gd`: 30 minutes, nothing missing, about +1,950 gold a minute; without the clay ship the red ! comes 6 minutes before the clay is gone.
3. DONE A test player that starts from nothing on a generated map and builds up to tier 3 and to the east. It gives the time each tier takes and finds dead ends. `tests/test_player.gd`, five maps on 2026-12-22, no dead end. Minutes at normal speed: first Perioikoi 11, trireme 52-62, clay island 54-65, first Spartiates 66-74, Jade isles 72-89, first artisans 93-111, an artisan house with everything 118-135. It doesn't play on through Greek tier 3.
4. DONE The **junk** (new model), the last piece of the eastern tier 2.
5. Copper for the east: today bronze there waits for Greek tier 3. Decide whether that stays. **Recommended: it stays.** First Spartiates take 66-74 minutes. From landing on the Jade isles to an artisan house with everything takes about 46, and a player can't land before the first trireme at 52-62, so even one who sails east at once has Spartiates before the artisans are ready for war machines. (The test player itself waits for Spartiates before it sails, and it never digs copper.) OPEN: the user decides.

**Done when** he has played from the first harbour to eastern tier 2 without getting stuck or bored.

### Stage 2: A beginning and an end
1. **Home screen** (his list, item 3): Continue, New game, Load, Settings, Quit over a living town.
2. **First steps:** a small card with one task at a time (harbour, houses, fish, temple...), each pointing at its button; can be switched off.
3. **Goals:** a row of milestones, each paying a little gold, leading to the end (decision A).
4. **Sound:** clicks, placing, sea and wind by zoom, a sound for each kind of work, warnings; 5 or 6 pieces of music for west and east; volume rows in the settings.
5. Event messages one can click to go there.

**Done when** 3 to 5 people who don't know the game play it for an hour without help. This is the **first version to hand out**, and what they say may change everything after it.

### Stage 3: Battles
The seven stages of `tasks/battles/TASK.md`, unchanged: look, rules, controls with a test battle button, all types, ships, the enemy, balance. The largest block of work and the biggest risk; its first two stages show early whether it is fun.

**Done when** taking the pirate stockade is a fight one plans, and a raid is worth walls and soldiers.

### Stage 4: Somebody else in the world
1. **Kythera trades:** buying and selling as a stop on a route (planned in `shipping-tier-2.md`, section 4; parked until he says so).
2. **One rival** (decision B): settles islands, sends ships, trades or fights.
3. Its strength follows a difficulty choice on the New game page.

### Stage 5: One look
1. The 28 old workplaces, in the order a player meets them.
2. Tier 13 houses, the junk's harbour life, soldiers and ships in the battle style.
3. A look at every screen at three window sizes.

This can run beside stages 1 to 4, a few buildings at a time, because each model has its own file.

### Stage 6: Release
1. **Name**, logo, icon.
2. **Speed** on a weak computer: a "Low" picture that holds 60 frames, start of a new map under 10 s, a 500-house town.
3. **Long games:** 20 hours simulated, memory steady, old saves load.
4. **Keys** the player can change, colours that also work for the colour-blind, texts ready for a second language.
5. **Clean build:** the AI bridge add-on left out, credits and font licences in, the Windows and Mac files signed (this costs money, Apple's account yearly).
6. Store page with pictures and a trailer, a demo made of Greek tiers 1 and 2, then early access or the full release (decision C).

### After the release
Greek tiers 4 and 5 with eastern goods, the gods' favour, a wonder for each side, more Jade isles, the Kraken and other rare events, a campaign.

## 4. Old models still to replace (28)
- **Greek tier 3:** charcoal burner, vineyard, winepress, olive press, goat farm, parchment maker, architects' guild, copper mine, smelter, toolsmith, bathhouse, gymnasium, marble quarry, sculptor.
- **Both sides:** tin mine, foundry.
- **Army:** barracks, armoury, bowyer, watchtower, pirate stockade.
- **East, tier 3:** jade mine, jade carver, lacquer plantation, lacquer workshop.
- **Greek tier 4, last:** sheep farm, murex fishery, dye works.

## 5. Decisions for the user
| | Question | Proposal |
|---|---|---|
| A | How does a game end? | Build a great work on each side of the sea, with goods from both. "Won", then play on. Sandbox stays without an end. |
| B | Who is the enemy? | Pirates first, then one rival city. This also answers question 3 in the battle task. |
| C | How does it come out? | A free test version after stage 2, a paid early version after stage 4, the full one after stage 6. |
| D | Tiers 4 and 5 and the gods | After the release. |

**None of them holds up stage 1.** A is needed before stage 2, B before stage 3 is finished, C before stage 6.

## 6. What could go wrong
- **Battles** may not be fun, or may slow a big town down: hence a test battle early, and no new content before it is decided.
- **Too much at once:** every new good needs a model, icons, texts, numbers and tests. No new goods before the release except what is listed here.
- **Nobody else has played it.** All balance so far rests on calculations and one player. Stage 2 is there to change that.
- **Sound and music** can't be painted by script like the icons: they have to be bought, commissioned or taken from free collections, and the licence kept with each.

# Finishing tier 2: how the islands ship goods (plan, 2026-12-22)

User, 2026-12-22: "start compiling a plan on how resources should move around", "not from carries but on the world map between islands and civilizations", "a layed out plan for finishing everything in tier 2 how islands will ship goods between to see the complexity". **Step 1 is built** (DESIGN.md 6). His answers (2026-12-22): "clay should not be on every island", "no buying yet". (default) = my choice, stands unless the user says otherwise.

## 1. What is wrong today
- **Thera can make every Greek tier 2 good by itself:** grain and olives grow there; flax, clay and limestone can be had on any Greek island. So no Greek island has to ship anything to another.
- **The only sea route tier 2 needs is clay to the Jade isles.** The ship comes back empty: nobody in the west wants silk or porcelain before tiers 4 and 5, which are parked.
- **Bronze is tier 2 in the east, but its copper is Greek tier 3.** An eastern player waits for the west.
- **Kythera** stands on the map as a free trader and trades nothing.

## 2. The finished network
Four full tier 2 towns, each of the size `tests/test_balance.gd` uses (24 houses of tier 2; 34 of tier 1 in the west, 29 in the east), and Melos digging clay. Amounts are a minute.

| Route | Carries | Round trip | Used up |
|---|---|---|---|
| Melos → Thera → Naxos → Melos | clay to Thera and to Naxos; olives and bread from Thera to Naxos | 29 s | clay 1.44 + 1.44, olives 4.35, bread 1.2 |
| Melos ⇄ Lianhua | clay out; the ships come back empty until somebody buys silk and porcelain | 88 s | clay 2.88 (two kilns, for both isles) |
| Lianhua ⇄ Yushan | silk, porcelain, incense out; from tier 3 jade and lacquer back | 52 s | silk 1.2, porcelain 1.44, incense 2.65 |
| Thera ⇄ Lianhua | copper for the war machines, dug on Thera from tier 3 | 104 s | about 14 copper for 3 crossbow carts and 2 trebuchets |

- Sailing times: measured on today's map at a trireme's speed between the nearest good landing places, 2 s a stop. A harbour elsewhere on the island is farther. The generated archipelago will have wider water.
- **Why Naxos needs Thera:** it has no grain and no olives. **Why Yushan needs Lianhua:** no mulberry and no incense.
- **Clay:** 5.76 a minute in all, two pits (6 a minute, 50 Helots, so about 10 fed tier 1 houses on Melos, which has olives and fish of its own).

**How complex it gets**

| Step | Routes | Goods at sea |
|---|---|---|
| Thera alone | 1 | clay |
| + Lianhua | 2 | clay |
| + Naxos | 2 (Thera's route gets a third stop) | clay, olives, bread |
| + Yushan | 3 | + silk, porcelain, incense: 6 |
| + bronze | 4 | + copper: 7 |

- **Ships are never the bottleneck:** all routes together use up under 17 goods a minute, and one trireme on the shortest route could carry far more. One ship a route is enough. The difficulty is noticing what is missing where, and planning the stops.
- **Storage is the clock.** An island with one harbour holds 100 of a good, so Naxos' olives last 23 minutes when a ship fails, Lianhua's clay 35.
- So the work goes into **seeing** routes and their problems, not into more ships.

## 3. Changes to the rules
- **Clay is a fertility (built).** Only clay islands have pits: Melos today, at least one island on every generated map. This changes "Clay stays as it is, possible anywhere" (DESIGN.md 3.1). It can't lock anybody out: reaching Melos takes a shipwright (300 gold, 16 wood), a trireme (300 gold, 10 wood, 4 sails) and a harbour (300 gold, 10 wood), all of it without clay. Pits already standing elsewhere keep working.
- **Limestone stays everywhere:** moving up costs poros.
- **Flax becomes a fertility with the archipelago,** as decided; Thera has it. Then a second Greek town may need chitons by ship as well.

## 4. Civilizations: PARKED ("no buying yet")
**Kythera first (its model exists).** A trading post is a stop on a route like one of your harbours: what you unload there is sold, what you load is bought. The trading screen needs no second way of working.

| | Goods | Price (default) |
|---|---|---|
| Sells | copper, armour | twice what making it costs in upkeep: copper 345, armour 490 |
| Buys (needs his yes) | silk, porcelain | silk 90, porcelain 80 when it has none, half that when its store is full |

- **Its store:** room for 40 of each good; it uses 2 a minute of what it bought. So a surplus pays, but no town can live off selling one thing. No price to buy at is ever below one to sell at, so nobody gets rich carrying goods in circles.
- **Copper there is dear on purpose:** 14 copper cost 4,830 gold, about nine minutes of a full eastern town. Making it on Thera in tier 3 costs half.
- Spartan troops come with the battles, as he said.
- **Later, not tier 2:** foreign merchants that call at your harbours by themselves, and a second people with a harbour of its own, such as Egypt with papyrus and glass, which tier 4 is meant to need.

## 5. Order of work
Each step can be played by itself.

| Step | What | New art |
|---|---|---|
| 1. DONE Routes you can read | routes drawn on the sea with their goods when zoomed out; "running out in 6 minutes" and stuck routes on the red !; "Worth trading"; several ships on one route; the clay rule. The four towns above run in `tests/test_four_towns.gd` | none |
| 2. Rammed earth | earth pit, rammer's yard, costs (`jade-isles.md` 3b) | 2 buildings, 2 goods |
| 3. The artisans' town | jiaodi ring as a need; new models for mulberry farm, silkworm house, silk weaver, porcelain kiln, shrine | 6 buildings |
| (parked) Kythera trades | posts as stops, prices, its card and its page in the trading screen | none |
| 5. DONE The junk | 8 slots, a little slower, built in the east | 1 ship |
| 6. Bronze and war | tin mine and foundry redrawn, war workshop, fort, warriors, crossbow cart, trebuchet | 4 buildings, 3 squads |

The Hall of Shennong ends tier 1 and can go before step 2.

**What changes underneath:** a stop is a harbour building with an island today (`Ship.stops`, `Economy.trade`). A post has neither, so it needs a stand-in with a store and prices; saves need its store. The line on the sea can use the lanes `Sea.route` already finds.

## 6. Done when
- The four towns run for 30 minutes in the test with nothing missing, and one route taken away shows up in time on the red !.
- Setting up all the routes from nothing is possible in the trading screen alone.
- Every tier 2 building has a model in the new style.

# The Jade isles, new start (plan, 2026-12-22)

**Built on 2026-12-22:** everything that needs no new model or icon (user). Progress per region, the new needs and tiers, incense in tier 1, no fish or clay in the east, bamboo in place of wood, the first bamboo, tin and bronze on the isles, the numbers of all three tiers, old saves, tests. Then the **bamboo workshop and the poles**, with their model and icons. DESIGN.md 5.2 has it as it is. Later that day the models of everything in tiers 1 and 2 that can be built (`tasks/modelling/jade_isles.png`).
Then the eight missing workplaces with their goods, squads, icons and models: earth pit, rammer's yard, Hall of Shennong, wrestling ring, fort, war workshop, mirror maker, pearl fishery; and new models for the eastern fields.
Then the land itself: karst, silver beaches, eastern plants and animals on Lianhua and Yushan (DESIGN.md 5.2).
**More islands:** built 2026-12-23, DESIGN.md 3.2.

**Not built:** new models for tier 3 (jade, lacquer, the nobles' house).

User, 2026-12-22: "the building materials there should be bamboo, bamboo is then worked into a buildable material so the raw bamboo isnt used for building", "the first tier supplies to be rice, salt and incense", "at the end of tier 1 there should be a building that kind of embraces their farming feats", "This building should give a buff to nearby farms. It should unlock after 300 settling of the first tier", "everything not mentioned should be moved back a tier". Then: "remove fish from asia", "asia should grow in islands later on so dont consider that now". Then: "for tier 2 they want shrines, and wrestling jiaodi, they want silk porcelain so greek islands must supply clay. They have ship building for big ships that carry more but are a little slower. they have war machines like crossbows that can move and trebuchets. they require bronze to build. they have a fort where warriors can be trained. they should not be very powerful though". Then: "there should be tin on the islands, for tier 3 bronze mirrors should be made and fisherys for pearls should be in t3".

Marked **(user)** = asked for. **(default)** = my choice, stands unless the user says otherwise.

## 1. Tiers
| Tier | People | Needs | Before |
|---|---|---|---|
| 1 | Rice farmers | rice, salt, incense **(user)** | rice, fish, salt |
| 2 | Artisans & monks | tier 1's needs + silk, porcelain, a shrine and a jiaodi ring in reach **(user)** | rice, fish, salt, silk, ceramics, incense, shrine |
| 3 | Nobles & scholars | silk, jade, lacquerware, **bronze mirrors, pearls (user)**, Greek wine, Greek olive oil | without mirrors and pearls |

- **It stays at three tiers.** An earlier draft had four, because everything unnamed moved back. Now that silk, porcelain and the shrine are named for tier 2, a tier between them and the nobles would be empty.
- "Silk porcelain" is read as two goods, silk and porcelain. The good called "ceramics" today is shown as porcelain.
- **Moving up (default):** 1→2 costs 2 poles; 2→3 costs 4 gold, 4 poles and 2 porcelain.

## 2. Buildings
| Tier | Buildings |
|---|---|
| 1 | house, harbour, warehouse, dirt path, bamboo cutter, **bamboo workshop** (new), rice paddy, salt works, incense garden, **incense maker** (was 2) |
| 1, from 300 people | **Hall of Shennong** (new, section 4) |
| 2 | mulberry farm (was 1), silkworm house, silk weaver, porcelain kiln, shrine, **jiaodi ring** (new), shipyard, **war workshop** (new), **fort** (new), **tin mine and foundry** (now in the east too), stone road (the woodcutter went on 2026-12-23) |
| 3 | jade mine (was 1), jade carver (was 2), lacquer plantation (was 2), lacquer workshop (was 2), **mirror maker** (new), **pearl fishery** (new) |

- **What stays in tier 1 although it wasn't named (default):** house, harbour, warehouse and path, as nobody can settle without them; the bamboo cutter and the incense garden, as they feed what was named.
- **Workers (default):** farms, mines and the tier 1 workshops employ rice farmers, everything else artisans.
- **No fish and no clay in the east (user):** the fishery and the clay pit can only be built on the Greek islands.
- Shared buildings (woodcutter, stone road, shipyard, tin mine, foundry) keep their Greek tier in the west. The woodcutter is tier 1 there and 2 here, tin mine and foundry are 3 there and 2 here, so they need a second value: `unlock_east` in `gamerules.cfg`.

**The jiaodi ring** (3×2): jiaodi is old Chinese wrestling, in which the fighters are said to have worn horns and butted each other. A round ring of sand, two wrestlers with horned headgear circling and grappling, a big drum with its drummer, benches with spectators under a bamboo roof, banners. It reaches houses within 12 tiles, like the shrine **(default)**.

**Tin, bronze and mirrors**
- **Tin (user)** is found on both Jade isles **(default)**, beside what they have today. The mine stands at the rock, like the Greek one.
- copper + tin → foundry → **bronze** → mirror maker → **bronze mirrors**. The copper comes from the Greek islands, as the isles have none **(default)**. Tin mine and foundry are tier 2 **(default)**, because the war machines of that tier need bronze; the mirror maker is tier 3 **(user)**.
- **Mirror maker** (2×2): 1 bronze → 1 mirror **(default)**. Round clay moulds in rows, a small casting furnace, a polisher at his stand, finished mirrors on a rack: the back with a relief, the front flashing in the sun.

**The pearl fishery (user, tier 3)** (2×2, two tiles on the shore, two on the water, like the Greek fishery). Divers with a rope round the waist go down from a raft and bring up baskets of oysters; on the shore a table where they are opened, a heap of shining shells, pearls sorted in bowls by size. It makes pearls, no fish. Works on any coast of the Jade isles **(default)**.

**What the Greek islands supply:**

| Good | For | Greek tier needed |
|---|---|---|
| clay | porcelain kiln: 1 clay + 1 bamboo → 1 porcelain | 2 |
| copper | bronze, with the tin of the isles | 3 |
| wine, olive oil | nobles | 3 |

A tier 2 town therefore depends on a clay route. The kiln's panel says "Ship clay from the Greek islands" when it runs dry, and silk and porcelain go back the other way.

## 3. Bamboo
bamboo grove → bamboo cutter → **bamboo** → bamboo workshop → **bamboo poles**

- **Bamboo poles** are the building material: split, straightened over a fire and smoked against rot. Every eastern cost that says `bamboo` today says poles. Raw bamboo is never a cost; the porcelain kiln and lacquer workshop still use it up in their work.
- **Workshop (default):** 1 bamboo → 1 pole in 30 s, 15 rice farmers, 20 upkeep.
- **Never stuck (default):** cutter, groves and workshop cost only gold.
- **The first houses:** today an eastern house costs 2 wood from the west. It will cost 2 poles **(user: the material is bamboo)**, but a new island has none. So a ship still brings 10 wood for the harbour, and a harbour founded in the east starts with 30 poles in store **(default)**: enough for about 6 houses, a paddy and salt works.
- **Icons:** raw bamboo green with leaves, poles golden, smooth and tied with rope, so they can't be mixed up. The poles take the place of wood in the middle of the bottom bar.

## 3b. Rammed earth, the building material of tier 2
User, 2026-12-22: "yes add rammed earth to the plan". It is to the east what poros is to the Greek islands.

earth pit → **loam** → rammer's yard (+ raw bamboo for the frames) → **rammed earth**

| Building | Tier | Works like | Numbers (default) |
|---|---|---|---|
| Earth pit (2×2) | 1 | no fertility needed, stands on any open ground | 150 gold, 4 poles; 40 upkeep, 15 farmers; 3 loam a minute |
| Rammer's yard (2×2) | 1 | 1 loam + 1 bamboo → 1 rammed earth | 300 gold, 8 poles; 50 upkeep, 20 farmers; 1.5 a minute |

- **Both are tier 1**, worked by farmers: moving a house up to tier 2 costs rammed earth, so they must be there before the first artisan.
- **Costs with it (agreed):**

| What | Poles | Rammed earth |
|---|---|---|
| Moving a house up to tier 2 | 2 | 2 |
| Stone road, a tile | - | 1, in place of poros |
| Porcelain kiln, foundry | 8 | 4 |
| Shrine | 8 | 6 |
| Fort | 10 | 12 |

- The silk buildings stay at poles only, so silk can start before there is much earth.
- **Tier 3** builds with poles, rammed earth and porcelain; perhaps grey roof tiles later.
- **Looks:** the pit is a stepped cut in yellow-brown loam with baskets on carrying poles. In the yard, men pound in rhythm between bamboo frames while a wall grows in visible stripes; finished blocks stand under mats. **Icons:** loam as a loose heap in a basket, rammed earth as a striped block, so they differ from clay and poros.
- **Old saves:** nothing to change, but a started tier 2 town needs the two buildings before it can move more houses up.

## 4. Hall of Shennong
Named after Shennong, the Divine Farmer who taught people the plough **(default name)**. It shows the three inventions the user named, and all three have to be readable from the starting zoom:

| Invention | On the plot (3×2) |
|---|---|
| Multi-tube seed drill (2nd century BC) | a strip of brown earth with even green rows, the drill with its three tubes at the end of them |
| Rotary winnowing fan (2nd century BC) | a big wooden drum with a crank and a hopper, chaff flying out at one side, clean grain in a basket; the worker turns the crank |
| Breast-strap harness (4th century BC) | a horse with the strap across its chest before a cart loaded high with sacks |

Behind them an open hall with a swung slate roof and red posts, charts of the seasons on its back wall.

- **Unlock (user):** 300 people of the first tier. Counted **(default)** over all Jade isles together, living there at the same time. Once reached it stays unlocked, also when houses move up. The locked button shows "212 / 300". Free in sandbox.
- **Buff (user: farms nearby):** +25% speed for every farm with fields within 12 tiles: rice, incense garden, mulberry, lacquer **(default)**. Not salt, bamboo or mines. Two halls don't add up. The hall counts only while it is staffed.
- **Cost (default):** 400 gold, 12 poles, 25 upkeep, 10 rice farmers. With 4 farms in reach it breaks even against building one more farm; from 5 on it pays, and it saves land and people.
- It works through `Economy.speed`, so panels and the production screen show it by themselves. A farm's panel gets a line "Hall of Shennong +25%", and placing the hall shades the farms it would reach.

## 5. Numbers for tier 1 (first draft)
The eastern numbers are from before the Greek balance was approved (a paddy employs 3 people, a Greek farm 15 to 20), so tier 1 is set anew on the Greek scale.

| | Rice | Salt | Incense |
|---|---|---|---|
| Used per house a minute | 0.15 | 0.075 | 0.05 |
| Extra residents / gold per house | +3 / +1.5 | +2 / +2 | +2 / +2.5 |
| Made by | paddy: 2 a minute, 20 people, 25 upkeep | salt works: 2 a minute, 15 people, 20 upkeep | garden and maker: 2 a minute, 15 + 20 people, 25 + 30 upkeep |
| Houses one supplies | 13 | 26 | 40 |

A full house has 2 + 7 = 9 people and pays 0.3 per head + 6 = 8.7 gold a minute.

**The town that unlocks the hall:** 34 full houses = 306 people. It needs 3 paddies, 2 salt works, 1 garden, 1 incense maker, 1 cutter, 1 bamboo workshop, a harbour and a warehouse.
- Income 296, upkeep 235: **+61 gold a minute** (the Greek tier 1 test town makes +48).
- 155 of the 306 people have work; the rest are there for tier 2's farms.

Tiers 2 and 3 get their numbers the same way, when they are built, with the clay a town needs a minute and how many ships that takes. `tests/test_balance.gd` then checks eastern towns like the Greek ones; it leaves the east out today.

## 6. Ships, war machines and the fort (tier 2)
**The junk (user: big ships that carry more but are a little slower).** Built in the eastern shipyard, which builds only this ship **(default)**.

| Ship | Hold slots | Speed | Hull | Cost |
|---|---|---|---|---|
| Trireme (today) | 3 | 1.0 | 100 | 300 gold, 10 wood, 4 sails |
| Gaulos (today, Greek tier 3) | 6 | 0.85 | 160 | 600 gold, 16 wood, 8 sails, 2 tools |
| **Junk** (default) | **8** | **0.8** | 180 | 700 gold, 24 poles |

No sailcloth: its ribbed sails are bamboo matting. It can't fight. A slot holds 40, so one trip brings up to 320 clay.

**Fort and war workshop.** The fort (4×2) has a rammed-earth wall, a gate tower and a drill yard; it trains warriors and heals squads near it. The war workshop (3×2) builds the machines, with a half-finished trebuchet standing in its yard.

| Squad | Crew | HP | Attack a second | Reach | Cost (default) |
|---|---|---|---|---|---|
| Warriors (ji halberds) | 6 | 6 × 20 | 7 | close | 60 gold, 4 poles |
| Crossbow cart | 6 | 6 × 14 | 8 | 11 | 150 gold, 6 poles, 2 bronze |
| Trebuchet | 6 | 6 × 14 | 10 on walls and buildings, 2 on soldiers | 14 | 250 gold, 10 poles, 4 bronze |
| *Hoplites (today)* | 8 | 8 × 30, stops 35% | 12 | close | 120 gold, 8 armour |
| *Archers (today)* | 8 | 8 × 18 | 8 | 9 | 80 gold, 8 bows |

- **Not very powerful (user):** warriors lose clearly against hoplites, but are cheap. The machines hit from far and are helpless up close.
- **They move (user):** both roll on wheels, pulled by their crew, at half the walking speed, and must stop to shoot. The trebuchet is pulled down by ropes, as the old Chinese ones were.
- **Bronze (user)** is needed for the machines only. It is cast on the isles from their own tin and Greek copper (section 2).
- A trebuchet needs about 90 s for the 900 walls of the pirate stockade, and stands outside its reach of 8.
- A machine takes 2 hold slots, warriors take 1, as `tasks/battles/TASK.md` has it.
- The men are artisans and are missing from the workshops while they serve, as in the west.
- **Built on today's simple fighting rules.** The big battle task (facing, morale, formations) isn't part of this. Its classes later: warriors = spear, crossbow cart = bow, trebuchet = siege.

## 7. What has to change underneath
- **Progress per region.** `Economy.reached` is one number for both sides: a player with Greek tier 3 has everything in the east unlocked on arrival, and would never see the new start. Each region gets its own. Old saves take it from the houses that stand. Raids go on following the Greek one.
- **A people condition for unlocking:** `unlock_people = 300` beside `unlock` in `gamerules.cfg`, so that any building can use it.
- **Tin on Lianhua and Yushan:** a new fertility for both, also in games already started. Mines need a rock, so the test checks that both isles have a free spot for one.
- **Ships and squads by region:** a shipyard and a fort offer only what belongs to their side. Squads get their own damage against walls, and machines stop to shoot.
- **Old saves:** eastern fisheries and clay pits are taken away and their cost paid back **(default)**. Houses keep their tier. Raw bamboo in store is turned into poles one to one. New save version, older ones still load.

## 8. Order of work
1. **Rules:** progress per region, the people condition, `unlock_east`, the new needs, saves, tests.
2. **Tier 1:** bamboo workshop and poles, first materials, the numbers of section 5, icons and texts.
3. **Hall of Shennong:** rules, buff, panel lines, then its model.
4. **Tier 1 models** in the new style, one picture for the user first: rice farmer's house, paddy, salt works, bamboo cutter, bamboo workshop, incense garden, incense maker.
5. **Tier 2, the town:** silk, porcelain on Greek clay, shrine, jiaodi ring, numbers and models.
6. **Tier 2, ships and war:** tin and bronze, junk, fort, war workshop, warriors, machines.
7. **Tier 3:** jade, lacquer, mirrors, pearls, numbers and models.

After steps 1 to 3 the new start can be played, with the old models still standing in where new ones are missing.

**Not part of this plan (user):** the islands. Asia gets more of them later; until then Lianhua and Yushan stay as they are and only gain tin.

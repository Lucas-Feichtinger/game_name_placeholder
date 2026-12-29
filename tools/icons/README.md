# Icon painters

These scripts paint the PNGs (64×64 or a little more) in `assets/icons/` and the window's picture (`assets/icon.png`). Change one here, run `./make.sh <set>`, then copy the picture from `out/` to `assets/icons/`. A PNG edited by hand in Aseprite is just as good: the game only reads the PNG. Drawn earlier, without a script here: fishery, olive grove, grain, flour and flax.

- `pal.py`: the colour ramps, 4 to 7 tones each, dark to light. Every icon uses only these.
- `sdf.h`: solid shapes (boxes, jars, rocks, tubes), seen from above at 2:1 like the crates and lit from the top left. One unit is one pixel.
- `body.h`, `faces.py`: heads and shoulders for people and soldiers, and the eyes and mouths set pixel by pixel.
- `kit.py`: turns the shapes into clean pixels (one tone per pixel, one dark rim, lit edges) and draws the flat things (cloth, leaves, fish, plans).

| Set | Paints |
|---|---|
| `roads_harbour_wood`, `quarry_temple_bread` | dirt path, stone road, harbour, warehouse, woodcutter camp; limestone quarry, bread (and the temple of before) |
| `house_temple` | the Greek house and the temple, as they stand in the game |
| `t2_*`, `t3_*` | the buildings of tiers II and III, the Jade isles |
| `bamboo_works` | bamboo workshop, bamboo poles |
| `jade_workplaces` | the Jade isles' later workplaces, their goods (loam, rammed earth, mirrors, pearls) and squads (warriors, crossbow cart, trebuchet) |
| `fields` | fields, pastures, groves, and the Telchines' stockade |
| `places` | the places out at sea: the lighthouse (lit) and the lair of the Telchines |
| `goods_*` | goods and the gold coins |
| `people`, `soldiers`, `gods` | the eight kinds of people, the four kinds of soldiers (the Telchines are `squad_guards` and `squad_raiders`), the gods' signs |
| `ships` | the ships (the Telchines' are `ship_pirate` and `ship_raider`), the Kraken, the shipwreck |
| `signs_flat` | the white flag over a squad that runs, the pin of the production ledger |
| `signs`, `window` | the bottom bar's signs, the problem and upgrade markers, the badge; the window's picture |

Rules for a new icon: it fills the 64×64 square (the canvas has 4 pixels more on every side, and the picture gets up to 76 wide if something reaches over, so nothing is cut off), shows the work (building) or the thing itself (good), reads at 22 pixels, and has a different outline from anything similar, not just another colour.

# Neutral places: lighthouse, shipwrecks, Telchines (plan, 2026-12-24)

User, 2026-12-24: "I want more neutral objectives on the map", "i like the shipwreck, and old lighthouse like you proposed. I want to have a pirate lair, the player can defeat but will respawn. defeating it will give you goods. While it is up pirates will roam the sea", then the Telchines instead of pirates, "but, they only are on the sea no raiding players. options in the game settings should be there to make them stronger or weaker".

No new goods. All numbers below are first drafts and go into `data/gamerules.cfg`. Every island that can be settled stays free.

## Shared: a site
- A small rock of its own, like Kythera (`World.OUTPOSTS`, `world.posts`): in no list of islands, nobody settles or builds there. New: soldiers can be landed on it, walk on it and go aboard again.
- The model stands on the north part; the south is a flat, open beach where ships can come close.
- The map maker places them: Small 1 lighthouse, Medium 1, Large 2; one lair on every map. In open sea on the Greek side or between the two sides, not next to a starting island, about equally far from both players' starts (only roughly: a map may favour one side, user 2026-12-28). Same seed, same map. Maps and saves made before (`map.maker`) stay exactly as they were, without sites.
- Small map: an icon, for held places in the owner's colour (`main.colour_of`). Hover card: what it gives, who holds it, how to win it.

### Contract between model and game
`scripts/models/grown/<model>.gd`, front to the south (+z), origin in the middle of the rock at ground height, in units (a tile is 1.6). Rock: half = (9.6, 8.0). Everything built lies in x -7..7, z -6..1.5; the ground south of that stays clear.
- `const BUILT: Array[Rect2]`: ground nobody can walk on (x, z).
- lighthouse: `const FIRE: Vector3`, where the fire burns. The model itself is unlit.
- lair: `const FIRE: Vector3` (the forge) and `const LOOT: Vector3` (where the goods lie). The model without its fire must also do as the deserted lair.

## 1. Old lighthouse
- Soldiers of one player alone within 8 units for 60 seconds: it is theirs, the fire burns. No defenders at first.
- All ships of the holder sail 15% faster. Two lighthouses don't add up.
- It stays theirs without a guard. The other player can take it only in war, and only with no defender in the ring.
- Works in sandbox. Saved.

## 2. Shipwrecks
- About every 15 minutes a wreck drifts somewhere in open sea, at most 2 at once, and goes under after 10 minutes. News, a mark on the small map, a click goes there.
- The first player's ship within 4 units that has room takes the cargo: 10 to 20 of one good, sooner one that the player has little of and that their tier already uses. What doesn't fit stays.
- Starts once a player has a ship.

## 3. Telchines
Sea demons, smiths and sorcerers of the Greek islands. They take the place of the pirates everywhere the player sees them. **They never land at anybody's harbour: the raids go.**
- **Lair:** a walled forge in a sea cave, with walls, archers and guards, from the start of the game.
- **Ships:** roam the sea while the lair stands, from the first Spartiates on (as raids did). They chase trading ships and take goods out of the hold, then turn away and leave that ship alone for 5 minutes. They never sink a trading ship. They fight warships that attack them. Sunk: a bounty as now, a new one after 5 minutes.
- **Beaten:** all their ships go under, and the goods lie on the beach: metal goods (copper, tools, bronze) plus everything stolen from the player who beat them. Ships fetch them from the beach.
- **Return:** after 30 minutes, with a warning 2 minutes before. One squad more each time, up to 3 more. Goods still lying there are gone then.

| | None | Weak | Normal | Strong |
|---|---|---|---|---|
| Ships on a Small, Medium, Large map | 0 | 1, 1, 2 | 1, 2, 3 | 2, 3, 4 |
| Health and blows of ships and guards | | x0.7 | x1 | x1.4 |
| Stolen from a ship at most | | 10 | 20 | 30 |
| Guard squads at first | 0 | 1 | 2 | 3 |
| Walls | | 600 | 900 | 1300 |
| Goods for beating them | | 30 | 40 | 60 |

- **The choice** is a row on the New game page in place of "Pirates", and can be changed later in the running game's menu; it is part of the save. With two players only the host sets it. A change counts for new ships at once and for the lair from its next return; None sends all away at once.
- Old saves: "peaceful" becomes None, else Normal. Without a lair on the map there are no Telchines ships, and no raids either.
- **Two players:** the host's computer runs the sites, wrecks and Telchines, and both see the same ones.

## Order
1. Sites in the map maker, lighthouse, shipwrecks (builder); lighthouse model (artist).
2. Lair model, then the Telchines' warriors, ship and icons (artist).
3. Telchines' rules, the choice, raids out (builder).
4. Check, pictures, DESIGN.md.

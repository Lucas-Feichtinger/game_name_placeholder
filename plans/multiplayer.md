# Two players

User, 2026-12-23: "two people settling different islands", "just connect via IP address", "for now, I would just like the groundwork to be done". Conquest and playing as one team are ideas for later, "not a task".

## How it works (built)

- **Each computer runs its own player's towns, ships and soldiers and shows the other's.** `scripts/net.gd` carries what changes. So nothing a player does waits for the line, and a slow Hamachi connection only makes the *other's* ships and soldiers a moment late.
- **The host** (who opens the game) chooses islands and rules, wins when both claim one island in the same moment, and keeps both games in his save.
- **Where they start:** `World.home` is the host's island, `World.second` the guest's. A guest who is new is asked first (`"where"`, `"pick"`), then sent the game. Both numbers are in the saves.
- **What the other owns:** `World.foreign` (buildings: in `occupant` and in the picture, never in `buildings`, so no rule runs them), `Ship.remote`, `Squad.remote`. Island owner `"rival"`; each computer calls itself `"player"`.
- **Blows:** the striker says how hard he strikes, the other's computer counts it (formation, side, armour, morale) and says what is left. Only in war. It starts in peace; one can declare war alone, peace takes both.
- **Coming and going:** a friend can join a running game any time. When he leaves, his town stands still there. When he joins again he gets his game back from the host (sent every 40 s and on leaving).
- **Both need the same version:** the rules sheet and `buildings.json` are compared, then the shape of the islands.
- **Shared:** speed and pause (either may set them), sandbox (the host). The game goes on while a menu is open.
- Port 24565 (UDP). `tests/test_multiplayer.gd` plays it with two copies of the game.

## Not yet

| What | Open question for the user |
|---|---|
| Conquest: taking an island by force, and the way back | Proposal below, waiting for his yes |
| Trading ships and goods between the players | A fixed price, or offers? |
| Pirates seen by both | Each has his own raids now; the other doesn't see them |
| Team, separate towns | War switched off, shared sight, gifts |
| Team, one town | Both give orders to the same town. Needs orders sent to one computer that runs it; the biggest change |
| More than two | `net.gd` knows one other; `foreign` and `rival` would get a player number |
| Without Hamachi | UPnP or a relay server |

## Conquest and the way back (proposal, 2026-12-23, not built)

User, 2026-12-23: "I dont know what a good objective might be to take an island by force from another player but after that i would like to have a rebound method that allows the other player to make a move, so it isnt a complete snowball".

User, 2026-12-23, 19:39: "in general the main island should take longer because it has fortifications like walls and towers. But a secondairy or third island the player only settles for materials will be unfortified as well as without any fort (i would like that to be the point of recruitment) on the main island the fort could as well be the point to take to get the island. Maybe making new islands have a fort upgrade for the harbour that is not too expensive so it can be done early and the harbour becomes the point to defend, so a assault from sea and land is possible"

**One rule: the strongest point decides.** Whoever holds it takes the island: the fort if there is one, otherwise the harbour. Holding: the walls there are broken, no defender is left in the ring, and the bar fills. Houses and workshops stay whole.

| Island | Point to take | What stands in the way | Bar (proposal) |
|---|---|---|---|
| Only a harbour | harbour | nothing | 1 minute |
| Fortified harbour | harbour | its walls and archers, against ships and soldiers | 2 minutes |
| With a fort (the main island) | fort | landing, town walls and towers, then the fort itself | 3 to 5 minutes, by how content the people are (`Economy.content`) |

- **Fortified harbour:** an upgrade of the harbour on the spot, cheap and early (tier 1; about 250 gold and 12 wood, 12 poles in the east). A palisade or low wall and two archer towers; they shoot at ships and soldiers. Can be repaired.
- **Fort:** where soldiers are recruited, on both sides of the sea. In the west it takes the place of the barracks (standing barracks become forts); the Spartan fort's model gives the look. In the east it is there already. It gets walls, archers and a gate.
- **Walls and towers for the town:** drawn like a road, with gates where roads pass. Only the main island will need them.
- **From sea and land:** warships can shoot at the harbour's walls (new), soldiers and machines come from the land. Lost harbour on an island with a fort: not lost, but cut off, no ship can load there.
- **Machines:** trebuchets do 10 a second on walls. They are built on the Jade isles and shipped wherever they are needed.

**The way back:**
1. **Occupied, not owned, for 10 minutes.** The winner gets half the taxes and can't build there. The old owner takes it back in half the time, and sees a countdown.
2. **Refugees.** A quarter of the people and goods get away to the loser's next island, and a free squad of militia rises there.
3. **Truce.** For those 10 minutes the winner can't attack the loser's other islands. The loser can attack.
4. **Unrest.** Every occupied or conquered island needs soldiers of the winner on it, one squad more for each further island, or the people throw him out. This is what stops the snowball in the long run.
5. **The main island can be taken** like any other with a fort. Who has other islands plays on from there; who has none gets a ship with settlers and some gold and starts again on a free island. (Proposal, waiting for his yes.)

**Order of work:** 1. fortified harbour, warships against walls, taking an island at the harbour: **built 2026-12-23**, with city walls, gates, towers and the harbour tower (DESIGN.md 8.6). 2. The way back. 3. The fort in the west as the place to recruit and the point to take.

**Both sides belong to one player** (user, 2026-12-23: "its not greek against asia, its a combined play, if the player starts its always on a greek island and then he progresses to the jade isles"): so trebuchets from the Jade isles serve against walls anywhere, and the west needs no ram. Who starts again starts on a Greek island.

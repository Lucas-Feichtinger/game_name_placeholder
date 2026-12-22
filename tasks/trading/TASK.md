# Task: the trading screen

The user asked for this to be planned on 2026-12-21. In his words:

> A trading screen for setting up trading routes between islands should be planned as well

**Partly built on 2026-12-22,** when he asked for it anew: "the storage should display the products and the player can choose to load and unload them at this place, if multiple stops are planned, the player can plan each stop with its own in and out". What it does stands in `DESIGN.md`, "The trading screen"; `built.png` shows it. It differs from the plan below: a route belongs to one ship, and the storage of the harbour lies open beside the plan.

**Left from this plan, waits for his go:** routes as things of their own with several ships, "Worth trading", a route's problems on the red ! at the left edge, and the time there and back. Loading ships by hand and the shorter ship panel, from the same message, are done (`DESIGN.md`, "Loading by hand"). Everything marked **(default)** is a suggestion: build it that way unless he says otherwise.

## Start here

1. Read `.claude/skills/interpret/SKILL.md`. He directs and plays and does not know the files: talk in plain words and show pictures.
2. Look at `screen.png` in this folder: the planned screen, laid out with the real pieces of `UiTheme`. Its numbers are examples.
3. Read `scripts/ship.gd` (stops, transfers), `Economy.trade`, the route part of `scripts/main.gd` (`route_ok`, `_sail`, `_on_ship_arrived`, `_set_stop`), `_route` in `scripts/selection_panel.gd`, and `scripts/production_screen.gd` for how a big screen is built.

## What is there today

Every ship has a route of its own, set in its panel: 2 to 4 harbours, and for each good from which stop to which it goes. What is wrong with it:

- **No amounts.** A ship takes all there is of a good, down to nothing, so an island can lose the wood or fish it needs itself.
- **The first good fills the hold,** and the others stay behind.
- **What finds no room ashore stays aboard** and blocks its slot, and nobody is told.
- **One ship, one route.** A second ship has to be set up all over again.
- **No overview:** which routes there are, whether they work, and what would be worth carrying.

## The screen

Opened with a button in the bottom bar beside Storage, with **T**, and from the route line in a ship's panel. As big as the production screen; opening one closes the other. Esc or T closes it.

**Left: the routes.** One button each: its islands, the goods as icons, how many ships, and one line on how it goes: "All well", or what is wrong in red.

**Left, below: Worth trading.** What one island has too much of and another lacks, worked out from `ProductionScreen.ledger`, the biggest gap first, five at most. **Add** puts it on a route between the two islands, or makes one.

**Right: the picked route.**
- A card for each harbour, in the order they are visited:
  - **Brings ashore:** what was taken aboard elsewhere for this island.
  - **Takes aboard:** each good with an amount (− and +, in steps of 5) and **keep**: how much always stays on the island.
  - How full the hold is when the ship leaves. Goods that no longer fit are red.
- **Another harbour on the way,** up to four.
- **Ships on this route** and what each is doing. **+ Ship** lists your other ships, idle ones first.
- How long the way there and back takes. Pause, and Delete, which asks "Sure?".

Nothing has to be clicked in the world: harbours are picked from a list of your islands.

## Rules

- **A route stands on its own (default):** it has a name, stops and any number of ships. A ship is on one route or none. Warships keep their patrol as it is now.
- **At a stop:** first ashore, then aboard. A ship takes the amount set, or less if there is less, and never below what is to be kept. It doesn't wait for a full load **(default)**.
- **No room ashore:** the rest stays aboard, the slot is not filled again, and the route says so in red.
- **A good brought ashore at a stop** goes to the next stop that wants it. In the first version each good is brought to one harbour.
- **Right-click** on the sea still takes a ship off its route for a while; "Resume route" sends it back.
- **From when (default):** as soon as you have harbours on two islands. The table in `DESIGN.md` 5.1 lists trade routes under tier 3, but nothing locks them today.
- **Between your own islands only.** Buying and selling for gold with merchants or other cities is a later task.

## Sailing times, for the balance

From Thera at a trireme's speed, one way, measured on the map as it is: Melos 26 s, Skyros 30 s, Naxos 33 s, Kythos 34 s, Anafi 38 s, Yushan 49 s, Lianhua 52 s. A stop takes 2 s. One trireme between Thera and Naxos makes the round in about 70 s, so with its 120 goods it carries up to about 100 a minute each way. That is far more than an island makes, so ships will hardly ever be the bottleneck. If trade is to feel like an effort, longer loading would do it (a slot takes 40 because he asked for it on 2026-12-21). Ask before changing either.

## Stages

1. **Routes as things of their own:** a small class (stops, amounts, keep, ships), `Economy.trade` following it, saves. Old saves: each ship with a route gets one of its own, "all there is" becomes a slot (40) a good, keep 0. Tests first.
2. **The screen:** list, stop cards, ships. Its sentences go into `data/texts.json`, its key into `GameMenu.KEYS`, its icon is painted with `tools/icons/`.
3. **The ship's panel:** the route editor goes; one line with the route opens the screen.
4. **Worth trading,** and problems of routes on the red ! at the left edge.

## Done when

- `tests/test_trading.gd` passes: amounts and keep hold, nothing is lost or made, two ships share a route, a full store and a demolished harbour are reported, saves old and new load.
- `test_ui.gd` lays the screen out in all its window sizes and colours.
- A route between two islands is set up from nothing in under ten clicks.
- Screenshots at 1280×720 and 1920×1080 have been looked at.

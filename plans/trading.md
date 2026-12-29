# Trading with the other player and with neutrals (plan, 2026-12-24)

User: "I want you to make a plan how the trading with other people will work, as well as neutrals", then "work on the trading". Where it differs from section 4 of `shipping-tier-2.md`, this counts. (default) = my choice, stands unless the user says otherwise.

| Step | What | State |
|---|---|---|
| 1. Kythera | a stop on a route: what is unloaded there is sold, what is loaded is bought; its store fills and empties, prices move; Spartans for hire | DONE 2026-12-24 |
| 2. Markets between players | each good: sell above so much, buy up to so much, own price from half to double the fair one; the visitor sees only that | DONE 2026-12-24 |
| 3. Open trade, closed, war | both must want trade; war comes with 2 minutes' warning and closes the harbours at once | DONE 2026-12-24 |
| 4. Gifts and one-off offers | "30 wine for 10 armour": the other clicks yes or no | open |
| 5. A merchant island in the east, a travelling merchant | sells silk, porcelain and the like; the merchant calls at harbours by himself | open |

(default) Spartans stay for good, a squad at a time, the next after 10 minutes, for both players together. (default) Kythera can't be taken. Attacking the ships of neutrals: comes with step 5, there are none yet.

The rules are in DESIGN.md 6.6, the numbers in `data/gamerules.cfg` under [trade] and [kythera], the code in `scripts/market.gd`.

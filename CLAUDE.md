# Working on this game

The interpret skill (`.claude/skills/interpret/SKILL.md`) says what the user wants and how to check it. This file says who does the work.

If you are a subagent, skip this file: do your own part and start no other agents.

## Who does what

The main session talks to the user, writes the brief, splits the work, writes `DESIGN.md` and judges the result. The user asked for this setup on 2026-12-20, so these agents may be started without asking.

| Work | Agent | Effort |
|---|---|---|
| Find or read something across many files | Explore (built in) | its own |
| A number, a text, one small change | do it yourself; `tweaker` only for several at once | low |
| Tests and screenshots of finished work | `checker` | medium |
| Mechanics, UI, saves, ordinary bugs | `builder` | high |
| Buildings, trees, terrain, people, icons | `artist` | high |
| Crashes, random bugs, speed, balance maths, plans for big systems | `solver` | xhigh |

## When

- **Small request: no agents.** Each one starts cold and has to read everything again. Use them when the work has separate parts, is long, or would fill this session with output.
- **Normal order:** brief, then `builder` or `artist`, then `checker`, then fix what it found, then report.
- **Big system** (fighting, trade): `solver` plans first, the user decides the open questions, then builders.
- Start with the lowest effort that fits. If an agent fails twice at the same thing, hand it to `solver` with what was tried.

## Side by side

- The project is under git, but much work stays uncommitted for a while and all agents share one working copy. **Every file has one writer at a time.** Name the files each agent owns in its prompt.
- New models have one file each, `scripts/models/grown/<model>.gd`, so agents can model different buildings at once. The shared pieces (`scripts/grown_kit.gd`, `grown_parts.gd`, `grown_things.gd`), the older group files in `scripts/models/` and the dispatcher in `scripts/models.gd` go one at a time.
- `scripts/main.gd`, `ui_theme.gd`, `hud.gd`, `hover_card.gd`, `selection_panel.gd` and `bottom_bar.gd` are touched by almost everything: work that needs the same one goes one after the other.
- At most 3 agents at once, and one that runs the game with a picture. Before a big change, put a copy of the files it touches in `_backup/`.
- The user and other sessions edit too. Read a file fresh before changing it, above all `data/gamerules.cfg`.

## What an agent needs in its prompt

The brief, the files it owns, what it must not touch, the numbers or pictures to match, and how to tell that it is done. Afterwards look at the pictures and the failing lines yourself; don't just pass on its report.

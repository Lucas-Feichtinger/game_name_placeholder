## Finding and reading code

- **Game code (`.gd`, `.gdshader`): grep, then read only that part.** Grep `func <name>` (or the const or signal name), then Read with `offset`/`limit` around the hit. Never read a file over ~600 lines whole (`main.gd`, `models` scripts, `selection_panel.gd`, `world.gd`, `bottom_bar.gd`...); grep `^func \|^static func \|^class \|^# ---` first for its outline.
- **CodeGraph covers only `tools/`** (the C++ and Python art scripts): it cannot read GDScript, so it knows nothing of `scripts/`. Use `codegraph explore` there and skip it for game code. Its prompt hook is switched off for this project (guard in `~/.claude/settings.json`). After big changes in `tools/`, run `codegraph sync`.

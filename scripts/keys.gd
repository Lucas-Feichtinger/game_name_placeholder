extends RefCounted
## Which key does what. The player changes them on the Controls page of the settings (user, 2026-12-23: "add changing of
## controls to the game"); they are kept in the settings file. Everything that reads a key or shows one asks here.
## Use it with `const Keys := preload("res://scripts/keys.gd")`.

## action -> group on the page, what it is called there, its key at first. "place": it is the place of the key on the
## keyboard that counts and not what is printed on it, as for W A S D.
const ACTIONS := {
	"turn": {"group": "Building", "name": "Turn, Shift: back", "first": KEY_R},
	"mirror": {"group": "Building", "name": "Mirror", "first": KEY_F},
	"build": {"group": "Building", "name": "Building menu", "first": KEY_B},
	"tier": {"group": "Building", "name": "Next tier", "first": KEY_TAB},
	"move": {"group": "Building", "name": "Move a building", "first": KEY_M},
	"copy": {"group": "Building", "name": "Copy a building", "first": KEY_C},
	"upgrade": {"group": "Building", "name": "Upgrade a house", "first": KEY_U},
	"demolish": {"group": "Building", "name": "Demolish", "first": KEY_X},
	"view_up": {"group": "Camera", "name": "Up", "first": KEY_W, "place": true},
	"view_left": {"group": "Camera", "name": "Left", "first": KEY_A, "place": true},
	"view_down": {"group": "Camera", "name": "Down", "first": KEY_S, "place": true},
	"view_right": {"group": "Camera", "name": "Right", "first": KEY_D, "place": true},
	"turn_left": {"group": "Camera", "name": "Turn left", "first": KEY_Q, "place": true},
	"turn_right": {"group": "Camera", "name": "Turn right", "first": KEY_E, "place": true},
	"pause": {"group": "Game", "name": "Pause", "first": KEY_SPACE},
	"production": {"group": "Game", "name": "Production", "first": KEY_P},
	"storage": {"group": "Game", "name": "Storage", "first": KEY_I},
	"trade": {"group": "Game", "name": "Trade", "first": KEY_T},
	"goods": {"group": "Game", "name": "Hold: what is made", "first": KEY_ALT},
	"ships": {"group": "Game", "name": "Next ship", "first": KEY_V},
	"soldiers": {"group": "Game", "name": "Next squad", "first": KEY_G},
	"order_charge": {"group": "Soldiers", "name": "Charge", "first": KEY_J},
	"order_hold": {"group": "Soldiers", "name": "Hold the ground", "first": KEY_H},
	"order_free": {"group": "Soldiers", "name": "Fight at will", "first": KEY_L},
	"order_follow": {"group": "Soldiers", "name": "Follow a squad", "first": KEY_N},
	"order_back": {"group": "Soldiers", "name": "Fall back", "first": KEY_Y},
	"order_fire": {"group": "Soldiers", "name": "Hold fire", "first": KEY_O},
	"form_line": {"group": "Soldiers", "name": "Line", "first": KEY_F1},
	"form_wall": {"group": "Soldiers", "name": "Shield wall", "first": KEY_F2},
	"form_loose": {"group": "Soldiers", "name": "Loose order", "first": KEY_F3},
	"form_wedge": {"group": "Soldiers", "name": "Wedge", "first": KEY_F4},
	"quick_save": {"group": "Game", "name": "Quick save", "first": KEY_F5},
	"quick_load": {"group": "Game", "name": "Load the newest", "first": KEY_F9},
	"full_screen": {"group": "Game", "name": "Full screen", "first": KEY_F11},
}
## What always stays as it is, by group: [key, what it does].
const FIXED := {
	"Building": [["1 to 9", "Pick a building"]],
	"Mouse": [["Left", "Build or select"], ["Drag", "Several at once"], ["Right", "Cancel; soldiers: march"], ["Right drag", "Draw their line"], ["Middle", "Drag the view"], ["Wheel", "Zoom"]],
	"Game": [["Esc", "Close, game menu"]],
}
## No action can have these: they have a fixed use, or belong to the system.
const TAKEN := [KEY_NONE, KEY_UNKNOWN, KEY_ESCAPE, KEY_SHIFT, KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK, KEY_PRINT,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

static var _own := {}  # action -> the key the player gave it


static func code(id: String) -> Key:
	return _own.get(id, ACTIONS[id]["first"])


## Whether a key press is the one for an action.
static func hit(id: String, e: InputEventKey) -> bool:
	return code(id) == _code_in(id, e)


## The action a key press stands for, or "".
static func action(e: InputEventKey) -> String:
	for id: String in ACTIONS:
		if hit(id, e):
			return id
	return ""


static func held(id: String) -> bool:
	return Input.is_physical_key_pressed(code(id)) if ACTIONS[id].has("place") else Input.is_key_pressed(code(id))


## The name of an action's key, as it is printed on the player's own keyboard.
static func word(id: String) -> String:
	return _name(_printed(code(id)) if ACTIONS[id].has("place") else code(id))


static func _name(k: Key) -> String:
	if k > KEY_SPACE and k < KEY_SPECIAL:  # letters and signs as they are printed: Ö, [ and not BracketLeft
		return char(k)
	var s := OS.get_keycode_string(k)
	return {"Escape": "Esc", "PageUp": "Page up", "PageDown": "Page down", "Backspace": "Back"}.get(s, s.replace("Kp ", "Num "))


## Gives an action the key that was pressed. One that had it gets the old key of this one, so nothing is ever left
## without. Returns {"why": why not} or {"other": that action, or ""}.
static func give(id: String, e: InputEventKey) -> Dictionary:
	var k := _code_in(id, e)
	if k in TAKEN or e.keycode in TAKEN:
		return {"why": "%s can't be used: it has a fixed use." % _name(e.keycode) if _name(e.keycode) else "That key can't be used."}
	var other := ""
	for o: String in ACTIONS:
		if o != id and hit(o, e):
			other = o
	if other:
		var old := code(id)
		var here: bool = ACTIONS[id].has("place")
		var there: bool = ACTIONS[other].has("place")
		_own[other] = old if here == there else _printed(old) if here else _place(old)
	_own[id] = k
	return {"other": other}


static func changed() -> bool:
	return ACTIONS.keys().any(func(id: String) -> bool: return code(id) != ACTIONS[id]["first"])


static func reset() -> void:
	_own.clear()


## From and to the settings file.
static func read(cfg: ConfigFile) -> void:
	_own.clear()
	for id: String in ACTIONS:
		var v: Variant = cfg.get_value("keys", id, 0)
		if v is int and v not in TAKEN:
			_own[id] = v as Key
	var seen := {}
	for id: String in ACTIONS:  # two on one key, or a file somebody spoiled: as at first
		var k := _printed(code(id)) if ACTIONS[id].has("place") else code(id)
		if seen.has(k):
			_own.clear()
			return
		seen[k] = true


static func write(cfg: ConfigFile) -> void:
	for id: String in ACTIONS:
		if code(id) != ACTIONS[id]["first"]:
			cfg.set_value("keys", id, int(code(id)))


static func _code_in(id: String, e: InputEventKey) -> Key:
	return (e.physical_keycode if e.physical_keycode else e.keycode) if ACTIONS[id].has("place") else e.keycode


## What is printed on the key at a place of the keyboard.
static func _printed(place: Key) -> Key:
	var k := KEY_NONE if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(place)
	return k if k else place


## The place of a key by what is printed on it.
static func _place(printed: Key) -> Key:
	for k in range(KEY_SPACE, KEY_ASCIITILDE + 1):
		if _printed(k as Key) == printed:
			return k as Key
	return printed

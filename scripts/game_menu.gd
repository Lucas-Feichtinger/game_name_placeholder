class_name GameMenu
extends Control
## The game menu (Esc, or Menu in the top right corner): carry on, save, load, start over, settings, controls, quit.
## The game stands still while it is open. The left side lists the pages, the right side shows one. On the settings
## pages the world round the panel stays bright and the mouse still zooms and drags it, so a change can be judged
## at once.

const ENTRIES := {"save": "Save game", "load": "Load game", "new": "New game", "settings": "Settings", "controls": "Controls"}
const SIZE := Vector2(900, 564)
const SHADE := Color(0.05, 0.045, 0.04, 0.55)
const SURE_FOR := 3.0  # seconds a button waits for the second click
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const KEYS := {
	"Building": [["Left click", "Build, or select what stands there"], ["Drag", "With a house in hand: several at once; with empty hands: pick soldiers or ships"], ["R · Shift R", "Turn it right or left"], ["F", "Mirror it"],
		["1 to 9", "Pick from the open menu, or your pins"], ["B", "Open or close the building menu"], ["Tab", "The next tier"],
		["M", "Move a building"], ["C", "Copy a building"], ["U", "Upgrade a house"], ["X", "Demolish"],
		["Right click", "Cancel; in the building menu: pin"]],
	"Camera": [["W A S D", "Move, the arrow keys too"], ["Middle mouse", "Hold and drag to move"], ["Mouse wheel", "Zoom"], ["Q · E", "Turn the camera"]],
	"Game": [["Space", "Pause"], ["P", "Production: what the island makes and uses"], ["I", "Storage: what the island has"], ["T", "Trade: what your ships carry where"], ["Alt", "Hold: what each building makes"],
		["V · G", "The next ship, the next squad"], ["F5", "Quick save"], ["F9", "Load the newest save"], ["F11", "Full screen or window"],
		["Esc", "Close what is open, then this menu"]],
}

const MAP_ROWS := [
	["shape", "Shape", "How the large islands lie in the sea.", ["Ring", "Crescent", "Star", "Chain", "Scattered"]],  # the choices for a new map: key, name, what it does, the three choices (numbers in [islands] of the rules sheet)
	["size", "Map size", "How many Greek islands there are besides Thera.", ["Small", "Medium", "Large"]],
	["island_size", "Island size", "How much room there is to build on each.", ["Smaller", "Normal", "Larger"]],
	["fertile", "Fertile land", "How many crops grow on an island.", ["Scarce", "Normal", "Rich"]],
	["variety", "Variety", "How much the islands differ in size and shape.", ["Low", "Normal", "High"]],
]

static var choice := {"which": "new", "seed": -1, "size": 1, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0}  # as last picked
static var ALWAYS := func() -> bool: return true

var game: Node
var page := ""  # "" is the first page, else one of ENTRIES or "quit"
var _tab: String = Settings.PAGES[0]
var _speed := 1.0  # what the game goes back to
var _photo: Image  # the world as it was when the menu opened
var _note := ""    # shown once at the foot of the page
var _note_bad := false
var _shade := ColorRect.new()
var _panel := PanelContainer.new()
var _title := UiTheme.title("", 22)
var _body := VBoxContainer.new()
var _buttons := {}
var _rate: Label  # how fast the game draws right now, on the graphics page
var _wait := 0.0
var _shots := {}  # path -> {stamp, head, tex}: a save's picture, kept until the file changes
var _save_box: VBoxContainer  # the list still filling in
var _save_wait: Array = []    # saves not yet shown: the first visible ones come first
var _save_saving := false
const SAVE_FIRST := 2


func _process(dt: float) -> void:
	_wait -= dt
	if visible and _wait <= 0.0 and is_instance_valid(_rate):
		_wait = 0.5
		_rate.text = "%d FPS now" % int(Engine.get_frames_per_second())
	if visible and not _save_wait.is_empty():
		_pump_saves(1)


func setup(g: Node) -> void:
	game = g
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = SHADE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = SIZE
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_panel.add_theme_stylebox_override("panel", UiTheme.panel(20, true))
	add_child(_panel)
	for c: Control in [_shade, _panel]:
		c.mouse_force_pass_scroll_events = false  # else the wheel would zoom the world behind the menu
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 16)
	_panel.add_child(halves)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.custom_minimum_size.x = 208
	halves.add_child(list)
	var name_ := UiTheme.title("Game menu", 22)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_.custom_minimum_size.y = 34
	list.add_child(name_)
	list.add_child(_entry("Continue", close))
	for id: String in ENTRIES:
		_buttons[id] = _entry(ENTRIES[id], show_page.bind(id))
		_buttons[id].toggle_mode = true
		list.add_child(_buttons[id])
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(gap)
	_buttons["quit"] = _entry("Quit game", show_page.bind("quit"))
	_buttons["quit"].toggle_mode = true
	list.add_child(_buttons["quit"])

	halves.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(right)
	var head := HBoxContainer.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(_title)
	head.custom_minimum_size.y = 34
	var shut := UiTheme.shut(close)
	_explain(shut, "Back to the game", "", "Esc")
	head.add_child(shut)
	right.add_child(head)
	_body.add_theme_constant_override("separation", 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)


func open(at := "") -> void:
	if not visible:
		_speed = game.speed
		game.set_speed(0.0)
		game.hold()
		game.rig.locked = true
		_photo = game.photo(Vector2i(960, 540))
		visible = true
		game.hud.play.visible = false
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.12)
	show_page(at)


## A new Hud in other colours (see repaint_hud in main.gd) opens the menu where the old one had it.
func take_over(old: GameMenu) -> void:
	_tab = old._tab
	_speed = old._speed
	_photo = old._photo
	visible = true
	game.hud.play.visible = false
	show_page(old.page)


func close() -> void:
	if not visible:
		return
	visible = false
	game.hud.play.visible = true
	Settings.write()
	game.rig.locked = false
	game.set_speed(_speed)


func show_page(id: String) -> void:
	page = id
	_save_wait.clear()
	_save_box = null
	for k: String in _buttons:
		_buttons[k].set_pressed_no_signal(k == id)
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var seen := id == "settings"  # the world is what is being set: leave it bright and let the mouse through
	_shade.color = Color(SHADE, 0.0) if seen else SHADE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE if seen else Control.MOUSE_FILTER_STOP
	_title.text = {"": game.about()["title"], "quit": "Quit game"}.get(id, ENTRIES.get(id, ""))
	match id:
		"":
			_town()
		"save", "load":
			_saves(id == "save")
		"new":
			_new_game()
		"settings":
			_settings()
		"controls":
			_controls()
		"quit":
			_quit()
	if _note:
		_body.add_child(UiTheme.small(_note, UiTheme.BAD_INK if _note_bad else UiTheme.GOOD_INK))
		_note = ""


# --- pages -----------------------------------------------------------------

## The first page: how the town stands, with a picture of what was on the screen.
func _town() -> void:
	var a: Dictionary = game.about()
	_body.add_child(_view())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var badge := UiTheme.badge(56)
	badge.get_node("Numeral").text = UiTheme.ROMAN[clampi(a["tier"] % 10, 0, 6)]
	_explain(badge, "Your highest tier of houses")
	row.add_child(badge)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 14)
	chips.add_child(UiTheme.fact("gold", UiTheme.thousands(a["gold"]), "gold"))
	var tiers: Dictionary = game.people()
	for t: int in tiers:
		chips.add_child(UiTheme.fact("person%d" % t, UiTheme.thousands(tiers[t])))
	if tiers.is_empty():
		chips.add_child(UiTheme.small("Nobody lives here yet"))
	col.add_child(chips)
	var facts := "Played %s" % _length(a["played"])
	if game.economy.sandbox:
		facts += "  ·  sandbox, everything is free"
	col.add_child(UiTheme.small(facts))
	col.add_child(_last_saved())


## The list of saves: to write over one or add one, or to pick up the game from one.
func _saves(saving: bool) -> void:
	var paths := SaveGame.all()
	if saving:
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		top.add_child(_framed(ImageTexture.create_from_image(_photo) if _photo else null, Vector2(128, 72)))
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var now := Label.new()
		now.text = "The game as it is now"
		col.add_child(now)
		col.add_child(_last_saved())
		top.add_child(col)
		var b := _button("Save as a new one", func() -> void: _save_to(SaveGame.fresh_path()))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(160, 40)
		top.add_child(UiTheme.primary(b))
		_body.add_child(top)
		_body.add_child(HSeparator.new())
		paths = paths.filter(func(p: String) -> bool: return p != SaveGame.AUTOSAVE_PATH)  # that one is the game's own
	if paths.is_empty():
		_body.add_child(UiTheme.small("No saves yet." if saving else "No saves yet. The game saves by itself every few minutes, and you can save any time with F5."))
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var edge := MarginContainer.new()
	edge.add_theme_constant_override("margin_right", 8)
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(edge)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	edge.add_child(rows)
	_save_box = rows
	_save_saving = saving
	_save_wait = paths
	_pump_saves(SAVE_FIRST)


## Adds the next saves to the list. The first visible ones are read when the page opens; the rest follow.
func _pump_saves(n: int) -> void:
	if _save_box == null or not is_instance_valid(_save_box):
		_save_wait.clear()
		return
	while n > 0 and not _save_wait.is_empty():
		_save_box.add_child(_save_row(_save_wait.pop_front(), _save_saving))
		n -= 1


## The head and picture of a save, kept by path and modified time.
func _shot(path: String) -> Dictionary:
	var stamp := FileAccess.get_modified_time(path)
	var had: Dictionary = _shots.get(path, {})
	if int(had.get("stamp", -1)) == stamp:
		return had
	var d := SaveGame.head(path)
	var pic: Texture2D = null
	if d.get("picture", ""):
		var img := Image.new()
		if img.load_jpg_from_buffer(Marshalls.base64_to_raw(d["picture"])) == OK:
			pic = ImageTexture.create_from_image(img)
	had = {"stamp": stamp, "head": d, "tex": pic}
	_shots[path] = had
	return had


func _save_row(path: String, saving: bool) -> Control:
	var shot := _shot(path)
	var d: Dictionary = shot["head"]
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 7))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	frame.add_child(row)
	row.add_child(_framed(shot["tex"], Vector2(128, 72)))
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_: String = {SaveGame.PATH: "Quick save", SaveGame.AUTOSAVE_PATH: "Autosave"}.get(path, d.get("title", "Save"))
	if path in [SaveGame.PATH, SaveGame.AUTOSAVE_PATH] and d.get("title", ""):
		name_ += "  ·  " + d["title"]
	col.add_child(UiTheme.title(name_, 16))
	var when := _when(d["time"])
	if d.get("played", 0.0) > 0.0:
		when += "  ·  played " + _length(d["played"])
	if d.get("sandbox", false):
		when += "  ·  sandbox"
	col.add_child(UiTheme.small(when))
	if d["ok"]:
		var chips := HBoxContainer.new()
		chips.add_theme_constant_override("separation", 12)
		chips.add_child(UiTheme.fact("person%d" % clampi(int(d.get("tier", 1)), 1, 5), UiTheme.thousands(d.get("people", 0))))
		chips.add_child(UiTheme.fact("gold", UiTheme.thousands(d.get("gold", 0))))
		col.add_child(chips)
		var go := _button("Overwrite" if saving else "Load", Callable())
		go.custom_minimum_size = Vector2(110, 36)
		_twice(go, func() -> void:
			if saving:
				_save_to(path)
			else:
				_load_from(path), ALWAYS if saving else game.at_stake)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if saving:
			_explain(go, "Overwrite", "Replaces this save with the game as it is now.")
		else:
			_explain(go, "Load", "Goes on from here. What you did since you last saved is lost.")
		row.add_child(go)
	else:
		col.add_child(UiTheme.small("Damaged: it can't be loaded" if d.get("version") == null or SaveGame._readable(d["version"]) else "From an older version of the game: it can't be loaded any more", UiTheme.BAD_INK))
	var bin := _button("✕", Callable())
	bin.custom_minimum_size = Vector2(36, 36)
	bin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_explain(bin, "Delete this save")
	_twice(bin, func() -> void:
		var err := DirAccess.remove_absolute(path)
		_shots.erase(path)
		_say("Could not delete it: " + error_string(err) if err else "", "Deleted.")
		show_page(page), ALWAYS)
	row.add_child(bin)
	return frame


func _new_game() -> void:
	var c := choice
	if c["seed"] < 0:
		c["seed"] = randi_range(1, 99999)
	var which := [["new", "New ones"], ["now", "As now"]]
	if game.world.map:
		which.append(["first", "The first eight"])
	elif c["which"] == "first":
		c["which"] = "now"
	var pick := func(v: Variant, key: String) -> void: c[key] = v
	_body.add_child(_choice("Islands", {"new": "Thera and an archipelago nobody has seen yet.", "now": "Start over on the islands you have now.", "first": "The eight islands the game opens on."}[c["which"]],
		which, c["which"], pick.bind("which"), false, "new"))
	if c["which"] == "new":
		var row_ := _choice("Map", "The same number and choices always give the same islands.", [], null, pick, false, "new")
		var field := LineEdit.new()
		field.text = str(c["seed"])
		field.max_length = 9
		for look: String in ["normal", "focus"]:
			field.add_theme_stylebox_override(look, UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 6, UiTheme.FRAME if look == "focus" else UiTheme.LINE))
		field.add_theme_color_override("font_color", UiTheme.INK)
		field.add_theme_color_override("caret_color", UiTheme.INK)
		field.custom_minimum_size = Vector2(120, 32)
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.text_changed.connect(func(t: String) -> void: c["seed"] = absi(t.to_int()))
		row_.add_child(field)
		row_.add_child(_button("Roll", func() -> void:
			c["seed"] = randi_range(1, 99999)
			show_page.call_deferred("new")))
		_body.add_child(row_)
		for r: Array in MAP_ROWS:
			_body.add_child(_choice(r[1], r[2], range(r[3].size()).map(func(k: int) -> Array: return [k, r[3][k]]), c[r[0]], pick.bind(r[0]), false, "new"))
	_body.add_child(_last_saved())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_body.add_child(row)
	for free_: bool in [false, true]:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 14))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		card.add_child(col)
		var top := UiTheme.row(10)
		col.add_child(top)
		top.add_child(UiTheme.icon("temple" if free_ else "gold", 56))
		var words := UiTheme.column(2)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(words)
		words.add_child(UiTheme.title("Sandbox" if free_ else "Normal", 17))
		var about := UiTheme.small("Everything is free and nothing has to be unlocked." if free_ else "Buildings cost gold and goods, and your people want to be fed.")
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.custom_minimum_size.y = 34
		words.add_child(about)
		var b := _button("Start", Callable())
		b.custom_minimum_size.y = 38
		UiTheme.primary(b)
		_twice(b, func() -> void:
			close()
			var map: Dictionary = game.world.map
			if c["which"] == "first":
				map = {}
			elif c["which"] == "new":
				map = World.map_of({"seed": c["seed"], "size": c["size"], "island_size": c["island_size"], "fertile": c["fertile"], "variety": c["variety"], "shape": c["shape"]})
				c["seed"] = -1  # another one next time
			game.new_game(free_, map), game.at_stake)
		col.add_child(b)
		row.add_child(card)


func _settings() -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	_body.add_child(tabs)
	for name_: String in Settings.PAGES:
		var b := _button(name_, func() -> void:
			_tab = name_
			show_page("settings"))
		b.toggle_mode = true
		b.button_pressed = name_ == _tab
		b.custom_minimum_size = Vector2(104, 34)
		tabs.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(gap)
	var first := _button("Reset all", Callable())
	_explain(first, "All settings as they were at first")
	_twice(first, func() -> void:
		Settings.reset()
		_changed(), ALWAYS)
	tabs.add_child(first)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	_body.add_child(rows)
	if _tab == "Graphics":
		rows.add_child(_choice("Quality", "Sets everything below that costs speed.", Settings.QUALITY.keys().map(func(n: String) -> Array: return [n, n]), Settings.quality(),
			func(n: String) -> void: Settings.pick_quality(n)))
		rows.add_child(HSeparator.new())
	for key: String in Settings.ROWS:
		var r: Dictionary = Settings.ROWS[key]
		if r["page"] == _tab:
			rows.add_child(_choice(r["name"], r["about"], r["choices"], Settings.of(key), func(v: Variant) -> void: Settings.pick(key, v), key == "panels"))
	if _tab == "Graphics":
		var foot := HBoxContainer.new()
		foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		var hint := UiTheme.small("Zoom and drag the world beside this panel with the mouse to see what a setting does.")
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(hint)
		_rate = UiTheme.small("", UiTheme.INK)
		foot.add_child(_rate)
		_body.add_child(foot)


## A setting on one line: its name and what it does, and its choices as a row of buttons; colours as fields of them.
func _choice(name_: String, about: String, choices: Array, now: Variant, set_: Callable, colours := false, on := "settings") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := Label.new()
	l.text = name_
	col.add_child(l)
	var small := UiTheme.small(about)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(small)
	row.add_child(col)
	var set_of := HBoxContainer.new()
	set_of.add_theme_constant_override("separation", 3)
	set_of.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c: Array in choices:
		var b := _button(c[1], func() -> void:
			set_.call(c[0])
			if on == "settings":
				_changed()
			else:
				show_page.call_deferred(on))
		b.toggle_mode = true
		b.button_pressed = typeof(now) == typeof(c[0]) and now == c[0]
		b.custom_minimum_size = Vector2(72 if choices.size() > 3 else 84, 32)
		if colours:
			_swatch(b, c[0], c[1])
		set_of.add_child(b)
	row.add_child(set_of)
	return row


## A colour to pick: the panel it gives, with a spot of what is picked on it.
func _swatch(b: Button, name_: String, says: String) -> void:
	var p: Dictionary = UiTheme.PALETTES[name_]
	b.text = ""
	b.custom_minimum_size.x = 44
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := UiTheme.box(Color(p["panel"]), UiTheme.ROUND_IN, 0, UiTheme.INK if state != "normal" else UiTheme.veil(0.4))
		if state.ends_with("pressed"):
			s.set_border_width_all(3)
		b.add_theme_stylebox_override(state, s)
	var spot := Panel.new()
	spot.add_theme_stylebox_override("panel", UiTheme.box(Color(p["chosen"]), 6, 0))
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.position = Vector2(16, 10)
	spot.size = Vector2(12, 12)
	b.add_child(spot)
	_explain(b, says)


func _changed() -> void:
	Settings.write()
	Settings.apply(game)
	if is_queued_for_deletion():  # other colours: a new Hud has taken over
		return
	show_page.call_deferred("settings")  # not while the button that was clicked still handles its click


func _controls() -> void:
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 22)
	_body.add_child(halves)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for c: VBoxContainer in [left, right]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 7)
		halves.add_child(c)
	for group: String in KEYS:
		var col := left if group == "Building" else right
		col.add_child(UiTheme.title(group, 15))
		for k: Array in KEYS[group]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var cap := PanelContainer.new()
			var box := UiTheme.box(UiTheme.veil(0.05), 5, 3, Color(UiTheme.FRAME, 0.6))
			box.border_width_bottom = 2
			cap.add_theme_stylebox_override("panel", box)
			cap.custom_minimum_size.x = 92
			cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var key := UiTheme.small(k[0], UiTheme.INK)
			key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cap.add_child(key)
			row.add_child(cap)
			var what := UiTheme.small(k[1])
			what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(what)
			col.add_child(row)
	_body.add_child(UiTheme.small("Farms, groves, pastures and woodcutters need their fields or forest around them."))


func _quit() -> void:
	_body.add_child(_view())
	_body.add_child(_text("Save your town before you go?"))
	_body.add_child(_last_saved())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	var save := _button("Save and quit", func() -> void:
		var err: String = game.save_game(SaveGame.fresh_path())
		if err:
			_say(err)
			show_page("quit")
		else:
			game.leave())
	var go := _button("Quit without saving", game.leave)
	UiTheme.primary(save)
	for b: Button in [save, go]:
		b.custom_minimum_size = Vector2(180, 42)
		row.add_child(b)


# --- saving and loading ------------------------------------------------------

## What to show at the foot of the next page: what went wrong, or else `good`.
func _say(err: String, good := "") -> void:
	_note = err if err else good
	_note_bad = err != ""


func _save_to(path: String) -> void:
	var err: String = game.save_game(path)
	_shots.erase(path)
	_say(err, "Saved.")
	show_page("save")


func _load_from(path: String) -> void:
	SaveGame.wait_write()
	close()
	game.load_game(path)


# --- pieces ------------------------------------------------------------------

func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## A page in the list on the left.
func _entry(text: String, cb: Callable) -> Button:
	var b := _button(text, cb)
	b.custom_minimum_size.y = 42
	b.add_theme_font_override("font", UiTheme.TITLE_FONT)
	b.add_theme_font_size_override("font_size", 16)
	return b


## A button that does something for good: the first click asks, a second one within a few seconds does it. `ask` says
## whether there is anything to ask about.
func _twice(b: Button, act: Callable, ask: Callable) -> void:
	var text := b.text
	b.pressed.connect(func() -> void:
		if b.has_meta("sure") or not ask.call():
			act.call_deferred()
			return
		var was := {}  # a button of its own colours gets them back
		for k in ["font_color", "font_hover_color"]:
			was[k] = b.get_theme_color(k) if b.has_theme_color_override(k) else null
		var ask_in := UiTheme.BAD_INK if was["font_color"] == null else UiTheme.ON_CHOSEN
		b.set_meta("sure", true)
		b.text = "Sure?" if text.length() > 1 else "Sure"
		for k: String in was:
			b.add_theme_color_override(k, ask_in)
		get_tree().create_timer(SURE_FOR).timeout.connect(func() -> void:
			if is_instance_valid(b):
				b.remove_meta("sure")
				b.text = text
				for k: String in was:
					if was[k] == null:
						b.remove_theme_color_override(k)
					else:
						b.add_theme_color_override(k, was[k])))


func _text(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## What a button does, on the card that explains everything else too.
func _explain(c: Control, name_: String, says := "", key := "") -> void:
	game.hud.card.on(c, func() -> Dictionary: return Hud.HoverCard.plain(name_, says, key))


## What was on the screen when the menu opened, as large as the page has room for.
func _view() -> Control:
	var f := _framed(ImageTexture.create_from_image(_photo) if _photo else null, Vector2(0, 200))
	f.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return f


## A picture with round corners in a thin frame; a plain field where there is none.
func _framed(tex: Texture2D, box: Vector2) -> Control:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.PANEL.lerp(UiTheme.INK, 0.15), 1.0), UiTheme.ROUND_IN, 0))  # solid: it is the mask of the picture
	f.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t := UiTheme.picture(tex, box)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	f.add_child(t)
	return f


func _last_saved() -> Label:
	var s: float = game.unsaved()
	if s == INF:
		return UiTheme.small("Not saved yet", UiTheme.BAD_INK)
	return UiTheme.small("Last saved " + ("just now" if s < 60.0 else _length(s) + " ago"), UiTheme.SOFT if s < 600.0 else UiTheme.BAD_INK)


static func _length(seconds: float) -> String:
	var m := int(seconds / 60.0)
	return "%d min" % m if m < 60 else "%d h %d min" % [m / 60, m % 60]


## A moment as "today, 17:46" or "18 Dec, 21:05", in the player's own time.
static func _when(unix: int) -> String:
	var bias: int = Time.get_time_zone_from_system()["bias"] * 60
	var t := Time.get_datetime_dict_from_unix_time(unix + bias)
	var now := int(Time.get_unix_time_from_system()) + bias
	var days := now / 86400 - (unix + bias) / 86400
	var day: String = "today" if days == 0 else "yesterday" if days == 1 else "%d %s" % [t["day"], MONTHS[t["month"] - 1]]
	if t["year"] != Time.get_datetime_dict_from_unix_time(now)["year"]:
		day += " %d" % t["year"]
	return "%s, %02d:%02d" % [day, t["hour"], t["minute"]]

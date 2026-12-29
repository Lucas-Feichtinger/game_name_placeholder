extends PanelContainer
## Setting up a new game in steps: which islands, how they lie, what the land gives, the rules, and a last look (user,
## 2026-12-23: "a nice new game setup stepper to configure your game settings"). The chart on the right follows every
## choice. Used on the home screen and in the game menu, which put it up and say what happens on Start.
## Use it with `const GameSetup := preload("res://scripts/game_setup.gd")`.

const MapSketch := preload("res://scripts/map_sketch.gd")
const Telchines := preload("res://scripts/telchines.gd")
const SIZE := Vector2(980, 590)
const STEPS := ["Islands", "Map", "Land", "Rules", "Ready"]
const SAYS := ["Which islands do you want to settle?", "How do they lie in the sea?", "What is the land like?", "How do you want to play?", "Your new game"]
## the choices for a new map: key, step, name, what it does, the choices (numbers in [islands] of the rules sheet)
const MAP_ROWS := [
	["shape", 1, "Shape", "How the large islands lie.", ["Ring", "Crescent", "Star", "Chain", "Scattered", "Center"]],
	["size", 1, "Map size", "How many Greek islands there are besides Thera.", ["Small", "Medium", "Large"]],
	["island_size", 2, "Island size", "How much room there is to build on each.", ["Smaller", "Normal", "Larger"]],
	["fertile", 2, "Fertile land", "How many crops grow on an island.", ["Scarce", "Normal", "Rich"]],
	["variety", 2, "Variety", "How much the islands differ in size and shape.", ["Low", "Normal", "High"]],
]
const PURSE := ["Small", "Normal", "Large"]
const PURSE_KEYS := ["gold_small", "gold", "gold_large"]  # in [start] of the rules sheet

static var choice := {"which": "new", "seed": -1, "size": 1, "island_size": 1, "fertile": 1, "variety": 1, "shape": 0, "home": 0, "sandbox": false, "purse": 1, "telchines": -1}  # as last picked; -1: as usual

var step := 0
var world: World          # the game that is running, null on the home screen
var on_start: Callable    # gets what World.next and new_game need: {map, sandbox, gold, telchines, home}
var on_leave: Callable
var at_stake := func() -> bool: return false  # whether Start has something to ask about
var next_button: Button
var back_button: Button
var shut_button: Button
var _marks: Array[Button] = []
var _lines: Array[ColorRect] = []
var _question := UiTheme.title("", 20)
var _body := UiTheme.column(16)
var _chart := MapSketch.new()
var _under := UiTheme.small("")
var _drawn := []  # what the chart shows
var _wait := 0.0  # until the islands chosen are shaped: not at every click on the way


func _init() -> void:
	custom_minimum_size = SIZE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", UiTheme.panel(24, true))
	mouse_force_pass_scroll_events = false
	var all := UiTheme.column(14)
	add_child(all)

	var head := UiTheme.row(0)
	all.add_child(head)
	var gap := UiTheme.spacer()  # as wide as the button at the other end, so that the steps stand in the middle
	gap.size_flags_horizontal = Control.SIZE_FILL
	gap.custom_minimum_size.x = 30
	head.add_child(gap)
	head.add_child(UiTheme.spacer())
	for k in STEPS.size():
		if k:
			var line := ColorRect.new()
			line.custom_minimum_size = Vector2(44, 2)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			head.add_child(line)
			_lines.append(line)
		var b := UiTheme.button("%s  %s" % [UiTheme.ROMAN[k + 1], STEPS[k]], go_to.bind(k))
		b.add_theme_font_override("font", UiTheme.TITLE_FONT)
		b.add_theme_font_size_override("font_size", 15)
		b.custom_minimum_size = Vector2(118, 36)
		b.toggle_mode = true
		head.add_child(b)
		_marks.append(b)
	head.add_child(UiTheme.spacer())
	shut_button = UiTheme.shut(leave)
	head.add_child(shut_button)
	all.add_child(UiTheme.rule())

	var halves := UiTheme.row(26)
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(halves)
	var left := UiTheme.column(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(left)
	left.add_child(_question)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_body)
	var right := UiTheme.column(6)
	halves.add_child(right)
	_chart.custom_minimum_size = Vector2(330, 330)
	_chart.picking = true
	_chart.chosen.connect(func(i: int) -> void: _pick("home", i))
	right.add_child(_chart)
	_under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_under.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_under.custom_minimum_size.x = 330
	right.add_child(_under)

	var foot := UiTheme.row(10)
	all.add_child(foot)
	back_button = UiTheme.button("Back", back)
	next_button = UiTheme.primary(UiTheme.button("Next", next))
	for b: Button in [back_button, next_button]:
		b.custom_minimum_size = Vector2(150, 42)
		b.add_theme_font_size_override("font_size", 15)
	foot.add_child(back_button)
	foot.add_child(UiTheme.spacer())
	foot.add_child(next_button)


## Opens on the first step. `w`: the game that is running, if there is one.
func open(w: World = null) -> void:
	world = w
	if choice["seed"] < 0:
		choice["seed"] = randi_range(1, 99999)
		choice["home"] = 0
	if choice["which"] == "now" and w == null:
		choice["which"] = "new"
		choice["home"] = 0
	step = 0
	visible = true
	show_step()


func leave() -> void:
	visible = false
	World.Archipelago.stop()
	on_leave.call()


## Whether a step has anything to ask: the islands that are already made leave out the two about making them.
func counts(k: int) -> bool:
	return choice["which"] == "new" or k not in [1, 2]


func go_to(k: int) -> void:
	if counts(k):
		step = k
	show_step()


func back() -> void:
	if step == 0:
		leave()
		return
	step -= 1
	while not counts(step):
		step -= 1
	show_step()


func next() -> void:
	if step == STEPS.size() - 1:
		_start()
		return
	step += 1
	while not counts(step):
		step += 1
	show_step()


func show_step() -> void:
	for k in STEPS.size():
		_marks[k].set_pressed_no_signal(k == step)
		_marks[k].disabled = not counts(k)
		if k:
			_lines[k - 1].color = UiTheme.CHOSEN if k <= step else UiTheme.LINE
	_question.text = SAYS[step]
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match step:
		0: _islands()
		1, 2: _map_rows()
		3: _rules()
		4: _ready_page()
	back_button.text = "Cancel" if step == 0 else "Back"
	next_button.text = "Start game" if step == STEPS.size() - 1 else "Next"
	next_button.remove_meta("sure")
	_draw_chart()


# --- steps ---------------------------------------------------------------------

func _islands() -> void:
	var of := [["new", "New islands", "Thera, Greek islands and Jade isles nobody has seen yet. You choose how they lie and what grows there.", "ship_trade"],
		["first", "The first eight", "The islands made by hand: Thera, five Greek islands round it, and the two Jade isles far to the east.", "temple"]]
	if world:
		of.append(["now", "These islands", "Start over on the islands of the game you are playing.", "ship_warship"])
	for o: Array in of:
		_body.add_child(_card(o[1], o[2], o[3], choice["which"] == o[0], _pick.bind("which", o[0])))


func _map_rows() -> void:
	if step == 1:
		var row := _row("Map number", "The same number and choices always give the same islands.")
		var field := LineEdit.new()
		field.text = str(choice["seed"])
		field.max_length = 9
		for look: String in ["normal", "focus"]:
			field.add_theme_stylebox_override(look, UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 6, UiTheme.FRAME if look == "focus" else UiTheme.LINE))
		field.add_theme_color_override("font_color", UiTheme.INK)
		field.add_theme_color_override("caret_color", UiTheme.INK)
		field.custom_minimum_size = Vector2(110, 36)
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.text_changed.connect(func(t: String) -> void:
			choice["seed"] = absi(t.to_int())
			choice["home"] = 0
			_draw_chart())
		var line: HBoxContainer = row.get_node("Choices")
		line.add_child(field)
		var roll := UiTheme.button("Roll", func() -> void: _pick("seed", randi_range(1, 99999)))
		roll.custom_minimum_size = Vector2(80, 36)
		line.add_child(roll)
		_body.add_child(row)
	for r: Array in MAP_ROWS:
		if r[1] != step:
			continue
		var row := _row(r[2], r[3], r[0] == "shape")
		for k in r[4].size():
			row.get_node("Choices").add_child(_shape(k, r[4][k]) if r[0] == "shape" else _option(r[4][k], choice[r[0]] == k, _pick.bind(r[0], k)))
		_body.add_child(row)


func _rules() -> void:
	_body.add_child(_card("Normal", "Buildings cost gold and goods, and your people want to be fed.", "gold", not choice["sandbox"], _pick.bind("sandbox", false)))
	_body.add_child(_card("Sandbox", "Everything is free and nothing has to be unlocked.", "temple", choice["sandbox"], _pick.bind("sandbox", true)))
	var purse := _row("Starting gold", "What your settlers bring along.")
	for k in PURSE.size():
		var b := _option(UiTheme.thousands(_gold(k)), choice["purse"] == k, _pick.bind("purse", k))
		b.icon = Art.icon("gold", 20)
		b.disabled = choice["sandbox"]
		purse.get_node("Choices").add_child(b)
	purse.modulate.a = 0.45 if choice["sandbox"] else 1.0  # no gold there
	_body.add_child(purse)
	var sea := _row("Telchines", "Sea demons whose ships rob trading ships, but never come near a harbour." if _has_lair() else "Sea demons who rob trading ships. They have no lair on these islands.", true)
	for k in Telchines.LEVELS.size():
		var b := _option(Telchines.LEVELS[k], _level() == k and _has_lair(), _pick.bind("telchines", k))
		b.disabled = not _has_lair()
		sea.get_node("Choices").add_child(b)
	sea.modulate.a = 1.0 if _has_lair() else 0.45
	_body.add_child(sea)


## How strong the Telchines will be: as picked, else as usual.
static func _level() -> int:
	return choice["telchines"] if choice["telchines"] >= 0 else Telchines.usual(choice["sandbox"])


## Whether the islands picked have a rock for their lair.
func _has_lair() -> bool:
	return choice["which"] == "new" or (choice["which"] == "now" and world.posts.any(func(o: Dictionary) -> bool: return o.get("kind") == "lair"))


## Everything picked, on one page; a click on a line goes back to its step.
func _ready_page() -> void:
	var c := choice
	var lines := [["Islands", {"new": "New islands", "first": "The first eight", "now": "These islands"}[c["which"]], 0]]
	if c["which"] == "new":
		lines.append(["Map", "Number %d  ·  %s  ·  %s" % [c["seed"], MAP_ROWS[0][4][c["shape"]], MAP_ROWS[1][4][c["size"]].to_lower() + " map"], 1])
		lines.append(["Land", "Size: %s  ·  crops: %s  ·  variety: %s" % [MAP_ROWS[2][4][c["island_size"]].to_lower(), MAP_ROWS[3][4][c["fertile"]].to_lower(), MAP_ROWS[4][4][c["variety"]].to_lower()], 2])
	lines.append(["Start", "%s  ·  %s island" % [home_name(), ["large", "medium", "small"][_chart.chart["isles"][c["home"]]["class"]]], -1])
	lines.append(["Rules", ("Sandbox, everything is free" if c["sandbox"] else "Normal  ·  %s gold" % UiTheme.thousands(_gold(c["purse"]))) + ("  ·  Telchines: %s" % Telchines.LEVELS[_level()].to_lower() if _has_lair() else ""), 3])
	for l: Array in lines:
		var b := UiTheme.button("", go_to.bind(l[2]) if l[2] >= 0 else Callable())
		b.custom_minimum_size.y = 52
		var row := UiTheme.row(14)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		var name_ := UiTheme.title(l[0], 15)
		name_.custom_minimum_size.x = 84
		row.add_child(name_)
		var says := UiTheme.label(l[1])
		says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(says)
		row.add_child(UiTheme.small("Change" if l[2] >= 0 else "Click on the chart"))
		for x: Control in [name_, says, row.get_child(2)]:
			x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_body.add_child(b)
	if c["which"] == "new":
		_body.add_child(UiTheme.small("Making new islands takes a few seconds."))


# --- what a click does -----------------------------------------------------------

func _pick(key: String, v: Variant) -> void:
	choice[key] = v
	if key in ["which", "seed", "size"]:  # other islands
		choice["home"] = 0
	show_step.call_deferred()  # not while the button that was clicked still handles its click


## What the choices add up to, for World.next.
static func picked(now := {}) -> Dictionary:
	var c := choice
	var map := {}
	if c["which"] == "new":
		map = World.map_of({"seed": c["seed"], "size": c["size"], "island_size": c["island_size"], "fertile": c["fertile"], "variety": c["variety"], "shape": c["shape"]})
	elif c["which"] == "now":
		map = now
	return {"map": map, "sandbox": c["sandbox"], "gold": _gold(c["purse"]), "telchines": _level(), "home": c["home"]}


static func _gold(k: int) -> int:
	return int(World.rules().get_value("start", PURSE_KEYS[k], 5000))


## The game that is running goes: the first click asks, if there is something to lose.
func _start() -> void:
	if at_stake.call() and not next_button.has_meta("sure"):
		next_button.set_meta("sure", true)
		next_button.text = "Give up this game?"
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if is_instance_valid(self) and next_button.has_meta("sure") and step == STEPS.size() - 1:
				next_button.remove_meta("sure")
				next_button.text = "Start game")
		return
	var out := picked(world.map if world else {})
	if choice["which"] == "new":
		choice["seed"] = -1  # another one next time
		choice["home"] = 0
	visible = false
	on_start.call(out)


func _draw_chart() -> void:
	var c := choice
	var now := [c["which"]] + (MAP_ROWS.map(func(r: Array) -> int: return c[r[0]]) + [c["seed"]] if c["which"] == "new" else [])
	if now == _drawn:
		_show_home()
		return
	_drawn = now
	_wait = 0.4
	_chart.picking = c["which"] != "new"  # the sketch puts some islands elsewhere: only the true chart can be clicked
	match c["which"]:
		"new": _chart.show_map(World.Archipelago.sketch(picked()["map"]))
		"first": _chart.show_map(MapSketch.fixed())
		"now": _chart.show_map(MapSketch.of_world(world))
	_show_home()


## The islands chosen are shaped in the background; then the true chart takes the place of the sketch. The game that starts
## takes them as they are.
func _process(dt: float) -> void:
	if not visible or choice["which"] != "new" or _chart.picking:
		return
	_wait -= dt
	if _wait > 0.0:
		return
	var map: Dictionary = picked()["map"]
	var c := World.Archipelago.chart(map)
	if c:
		_chart.show_map(c)
		_chart.picking = true
		_show_home()
	elif not World.Archipelago.is_making(map):
		World.Archipelago.begin(map)


func _exit_tree() -> void:
	if not World.Archipelago.is_making(World.next.get("map", {})) and World.Archipelago.chart(World.next.get("map", {})).is_empty():
		World.Archipelago.stop()


## Where the town begins: the dot on the chart and what is said below it.
func _show_home() -> void:
	_chart.home = choice["home"] if _chart.picking else -1
	_chart.queue_redraw()
	if not _chart.picking:
		_under.text = "Roughly how the islands will lie. The true chart is being drawn, then you can pick the island to start on."
		return
	_under.text = "You start on %s. Click another island with a dot to start there." % home_name()


func home_name() -> String:
	return _chart.chart["isles"][choice["home"]]["name"]


# --- pieces ------------------------------------------------------------------------

## A big choice: a picture, a name and a sentence.
func _card(name_: String, says: String, pic: String, on: bool, act: Callable) -> Button:
	var b := UiTheme.button("", act)
	b.name = name_.to_pascal_case()
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size.y = 84
	var row := UiTheme.row(16)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.add_child(UiTheme.icon(pic, 52))
	var col := UiTheme.column(3)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var t := UiTheme.title(name_, 17)
	var p := UiTheme.label(says, UiTheme.SOFT, 13)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if on:
		t.add_theme_color_override("font_color", UiTheme.ON_CHOSEN)
		p.add_theme_color_override("font_color", Color(UiTheme.ON_CHOSEN, 0.8))
	col.add_child(t)
	col.add_child(p)
	return b


## A line with a name, what it does, and room for its choices ("Choices"), beside or under it.
func _row(name_: String, about: String, under := false) -> Control:
	var row: BoxContainer = UiTheme.column(8) if under else UiTheme.row(12)
	var col := UiTheme.column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(UiTheme.label(name_, UiTheme.INK, 15))
	var small := UiTheme.small(about)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(small)
	row.add_child(col)
	var line := UiTheme.row(5)
	line.name = "Choices"
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row


func _option(text: String, on: bool, act: Callable) -> Button:
	var b := UiTheme.button(text, act)
	b.toggle_mode = true
	b.button_pressed = on
	b.custom_minimum_size = Vector2(88, 36)
	return b


## The button of a shape, with a picture of it.
func _shape(k: int, name_: String) -> Button:
	var on: bool = choice["shape"] == k
	var b := _option("", on, _pick.bind("shape", k))
	b.name = name_
	b.custom_minimum_size = Vector2(90, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UiTheme.column(2)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var mark := MapSketch.Mark.new()
	mark.shape = World.Archipelago.SHAPES[k]
	mark.ink = UiTheme.ON_CHOSEN if on else UiTheme.INK
	mark.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mark)
	var l := UiTheme.label(name_, mark.ink, 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return b

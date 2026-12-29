class_name BottomBar
extends Control
## The bar along the bottom: what opens a screen, the pinned buildings, the building materials, the tools, and the way
## to ships and soldiers. Over it opens the building menu: the tiers as numerals on the left, the buildings their
## people unlock on the right.

const NUMERALS := ["", "I", "II", "III", "IV", "V"]  # for true Greek numerals: ["", "Α", "Β", "Γ", "Δ", "Ε"]
const TOOLS := ["", "demolish", "move", "upgrade", "copy"]  # their names, words and keys are in data/texts.json
const SIGNS := {"": "select"}  # tools whose sign and words have another name
const ROBES := {1: Color("5c85cc"), 2: Color("cf6a3a"), 3: Color("62985a"), 4: Color("a44c88"), 5: Color("f0bc48"),
	11: Color("94704e"), 12: Color("ea902e"), 13: Color("c43424")}  # tier -> the colour its people wear
const SLOTS := 6
const DEFAULT_PINS := ["house", "path", "road", "storehouse", "lumberjack", ""]
const SETTINGS := "user://ui.cfg"
const BUTTON := 46.0
const MENU_BUTTON := 52.0
const GROUP_GAP := 12.0    # between the groups of the menu
const ONE_ROW := 500.0     # what fits into this stays in one row
const STOCK_OVER := 10.0   # how far the materials rise over the wings
const STOCK_WIDE := [58.0, 88.0]  # one material, in a narrow window and in a wide one

var game: Node
var hud: Hud
var tier := 1     # the tier open in the menu (1-5; the east shows its own people under the same numerals)
var open := true  # wanted open; it steps aside while a tool is in use, so the island can be seen
var pins: Array = DEFAULT_PINS.duplicate()
var menu := PanelContainer.new()
var settle := SettlePanel.new()  # takes the menu's place while there is an island to settle
var row := HBoxContainer.new()    # the whole bar: a wing, the materials, a wing
var stock := PanelContainer.new()  # the materials: a solid block on the bottom edge of the screen, taller than the wings
var numerals := {}      # tier -> Button
var pin_buttons := {}   # building id -> Button, the filled pin slots
var tool_buttons := {}  # tool id -> Button
var _keys := {"menu": [], "pins": []}  # the little hotkey numbers, shown on whichever the number keys pick from
var _numerals_row := HBoxContainer.new()
var _groups := HFlowContainer.new()
var _pin_row := HBoxContainer.new()
var _goods_row := HBoxContainer.new()
var _goods := {}        # good -> Label
var _doors := {}        # sign -> Button: what opens a screen or goes to a ship or squad
var _region := ""
var _tiers := 0         # how many tiers the menu was laid out for


func setup(g: Node, h: Hud) -> void:
	game = g
	hud = h
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load_pins()
	_bar()
	_menu()


# --- what is where (no nodes needed, so the tests can ask) ----------------------

## Tiers whose menu runs in the order the player builds things, group by group (user, 2026-12-18). Others go by category.
const ORDER := {
	2: [["Linen", ["flax", "weaver", "tailor"]], ["Stone", ["stonequarry", "stonemason", "road"]],
		["Food", ["farm", "mill", "bakery"]], ["Sails & ships", ["sailmaker", "shipwright"]],
		["Town", ["agora"]], ["Pottery", ["claypit", "potter"]], ["Defence", ["wall", "gate", "watchtower"]]],
	3: [["Wine & oil", ["vineyard", "winepress", "olivepress"]], ["Tools", ["charcoal", "coppermine", "smelter", "toolsmith"]],
		["Plans", ["goats", "parchment", "architects"]], ["Baths & gymnasium", ["bathhouse", "gymnasium"]], ["Statues", ["quarry", "sculptor"]],
		["Bronze", ["tinmine", "foundry"]],
		["Army", ["barracks", "armoury", "bowyer", "harbourtower"]]],
}


## The build menu of a tier in a region: [[heading, [ids]], ...]. Buildings the ORDER doesn't name (or names for
## another tier, after a change in gamerules.cfg) still show, by category, after it.
static func groups_of(world: World, economy: Economy, region: String, t: int) -> Array:
	var open := func(id: String) -> bool:
		var d: Dictionary = world.types.get(id, {})
		return d.has("category") and d.get("region", "west") in ["any", region] and economy.unlock_tier(id, region) == t
	var out := []
	var placed := {}
	for g in ORDER.get(t, []):
		var ids: Array = g[1].filter(open)
		for id in ids:
			placed[id] = true
		if ids:
			out.append([g[0], ids])
	for c in Hud.CATEGORIES:
		var ids: Array = world.types.keys().filter(func(id): return world.types[id].get("category") == c and not placed.has(id) and open.call(id))
		if ids:
			out.append([Hud.CATEGORIES[c], ids])
	return out


## The buildings a tier's people unlock in a region, in menu order (hotkeys 1-9 follow it).
static func tools_of(world: World, economy: Economy, region: String, t: int) -> Array:
	var out := []
	for g in groups_of(world, economy, region, t):
		out.append_array(g[1])
	return out


## The materials buildings in a region cost, in the order of the goods list (gold is in the top bar).
static func materials(world: World, region: String, goods: Array) -> Array:
	var used := {}
	for id in world.types:
		var d: Dictionary = world.types[id]
		if d.has("category") and d.get("region", "west") in ["any", region]:
			for g in world.cost_of(id, region):
				used[g] = true
	return goods.filter(func(g: String) -> bool: return used.has(g))


## The building that makes a good in a region, or "".
static func maker_of(world: World, region: String, good: String) -> String:
	for id in world.types:
		var d: Dictionary = world.types[id]
		if d.has("category") and d.get("region", "west") in ["any", region] and d.get("produce", {}).get("out", {}).has(good):
			return id
	return ""


func region() -> String:
	return game.world.region(game.current_island())


## The building behind number key n (0-based): from the open menu, otherwise from the pins. "" if there is none.
func tool_at(n: int) -> String:
	if open and not settle.visible and not hud.store_panel.visible:
		var ids := tools_of(game.world, game.economy, region(), tier)
		return ids[n] if n < ids.size() else ""
	return _here(pins[n]) if n < pins.size() else ""


## How much of the screen's foot the bar and its menu cover.
func top() -> float:
	return foot() + (menu.size.y + 8.0 if menu.visible else settle.size.y + 8.0 if settle.visible else 0.0)


## How much of the screen's foot the bar alone covers.
func foot() -> float:
	return row.size.y


# --- the bar -------------------------------------------------------------------

func _bar() -> void:
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.anchor_top = 1
	row.anchor_bottom = 1
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	row.set_meta("card_side", SIDE_TOP)
	add_child(row)
	var groups: Array[HBoxContainer] = [UiTheme.row(4), _pin_row, UiTheme.row(4), UiTheme.row(4)]
	_pin_row.add_theme_constant_override("separation", 4)
	_goods_row.add_theme_constant_override("separation", 4)
	_wing([groups[0], groups[1]], SIDE_LEFT)
	stock.add_theme_stylebox_override("panel", UiTheme.block(8, 10, 8))
	stock.custom_minimum_size.y = BUTTON + 14.0 + Hud.GAP + STOCK_OVER
	stock.add_child(_goods_row)
	row.add_child(stock)
	_wing([groups[2], groups[3]], SIDE_RIGHT)
	row.resized.connect(func() -> void: _centre.call_deferred())
	resized.connect(_centre)
	_door("build", toggle_menu, groups[0])
	_door("production", hud.production.toggle, groups[0])
	_door("storage", hud.store_panel.toggle, groups[0])
	_door("trade", hud.trade.toggle, groups[0])
	for id: String in TOOLS:
		var b := _sign(SIGNS.get(id, id), groups[2])
		b.pressed.connect(func() -> void: game.set_tool(id if b.button_pressed else ""))
		tool_buttons[id] = b
	_door("ships", func() -> void: game.next_ship(), groups[3])
	_door("soldiers", func() -> void: game.next_squad(), groups[3])


## The part of the bar on one side of the materials. It floats over the bottom edge and leans on their block.
func _wing(groups: Array, side: int) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.wing(7, side))
	var line := UiTheme.row(8)
	p.add_child(line)
	for box: Control in groups:
		if box != groups[0]:
			line.add_child(UiTheme.divide())
		line.add_child(box)
	var lift := MarginContainer.new()
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.size_flags_vertical = Control.SIZE_SHRINK_END
	lift.add_theme_constant_override("margin_bottom", int(Hud.GAP))
	lift.add_child(p)
	row.add_child(lift)


## Keeps the materials in the middle of the screen as far as the wings leave room, and gives them what width there is.
func _centre() -> void:
	var left: float = row.get_child(0).get_combined_minimum_size().x
	var right: float = row.get_child(2).get_combined_minimum_size().x
	var n := _goods_row.get_child_count()
	if n == 0 or size.x <= 0.0:
		return
	var wide := clampf(floorf((size.x - 2.0 * Hud.GAP - left - right - 16.0 - 4.0 * (n - 1)) / n), STOCK_WIDE[0], STOCK_WIDE[1])
	for b: Control in _goods_row.get_children():
		b.custom_minimum_size.x = wide
	var whole := left + right + 16.0 + wide * n + 4.0 * (n - 1)
	var room := maxf(0.0, (size.x - whole) * 0.5 - Hud.GAP)
	var shift := roundf(clampf((right - left) * 0.5, -room, room))
	row.offset_left = shift - whole * 0.5
	row.offset_right = shift + whole * 0.5


## A button with a painted sign on it.
func _sign(sign_name: String, box: Control) -> Button:
	var b := UiTheme.button("")
	b.custom_minimum_size = Vector2(BUTTON, BUTTON)
	b.toggle_mode = true
	var pic := UiTheme.icon("sign_" + sign_name, 34)
	pic.name = "Sign"
	pic.position = Vector2.ONE * (BUTTON - 34) * 0.5
	b.add_child(pic)
	box.add_child(b)
	hud.card.on(b, func() -> Dictionary: return hud.card.ui(sign_name))
	return b


func _door(sign_name: String, act: Callable, box: Control) -> void:
	var b := _sign(sign_name, box)
	b.pressed.connect(func() -> void:
		act.call()
		_mark())
	_doors[sign_name] = b


## The materials slots: an icon and the amount in storage. A click picks the building that makes it.
func _fill_goods() -> void:
	_clear(_goods_row)
	_goods.clear()
	for g in materials(game.world, region(), game.GOODS):
		var b := UiTheme.button("")
		b.custom_minimum_size = Vector2(STOCK_WIDE[0], BUTTON)
		b.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.WELL, UiTheme.ROUND_IN, 0, UiTheme.veil(0.28)))
		var pic := UiTheme.icon(g, 36)
		pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		pic.offset_left = 4
		pic.offset_right = 40
		pic.offset_top = -18
		pic.offset_bottom = 18
		b.add_child(pic)
		var l := UiTheme.label("", UiTheme.INK, 16)
		l.add_theme_font_override("font", UiTheme.weight(600))
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_left = 42
		l.offset_right = -3
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		_goods[g] = l
		make_good_button(g, b)
		_goods_row.add_child(b)
	_centre.call_deferred()


## A good's button: hovering shows its card, a click picks the building that makes it.
func make_good_button(g: String, b: Button) -> void:
	b.pressed.connect(func() -> void:
		var id := maker_of(game.world, region(), g)
		if id:
			game.set_tool(id))
	hud.card.on(b, func() -> Dictionary: return hud.card.good(g, true))


# --- pins ------------------------------------------------------------------------

## What a pin stands for in the region in view: the Jade isles have their own house, and a
## bamboo cutter for the woodcutter. "" if it can't be built there.
func _here(id: String) -> String:
	if id in ["house", "jadehouse"]:
		return "jadehouse" if region() == "east" else "house"
	if id == "lumberjack" and region() == "east" and "bamboo" not in pins:
		return "bamboo"
	return id if game.world.types.get(id, {}).get("region", "west") in ["any", region()] else ""


func toggle_pin(id: String) -> void:
	for k in pins.size():
		if pins[k] == id or (pins[k] and _here(pins[k]) == id):
			_set_pin(k, "")
			game.message = "%s unpinned" % hud.name_of(id)
			hud.update_info()
			return
	var free := pins.find("")
	if free < 0:
		game.message = "All %d pin slots are full: right-click a pin to free its slot" % SLOTS
	else:
		_set_pin(free, id)
		game.message = "%s pinned" % hud.name_of(id)
	hud.update_info()


func _set_pin(k: int, id: String) -> void:
	pins[k] = id
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("bar", "pins", pins)
	cfg.save(SETTINGS)
	_fill_pins.call_deferred()  # not while the button being replaced still handles its click


func _load_pins() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		var saved = cfg.get_value("bar", "pins", pins)
		if saved is Array:
			for k in mini(saved.size(), SLOTS):
				pins[k] = saved[k] if saved[k] is String and (saved[k] == "" or game.world.types.has(saved[k])) else ""


func _fill_pins() -> void:
	_clear(_pin_row)
	pin_buttons.clear()
	_keys["pins"].clear()
	for k in SLOTS:
		var id := _here(pins[k]) if pins[k] else ""
		var b: Button
		if id:
			b = hud._build_button(id, BUTTON)
			pin_buttons[id] = b
			_number(b, k, BUTTON, "pins")
			b.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
					_set_pin(k, ""))
		else:
			b = Button.new()
			b.custom_minimum_size = Vector2(BUTTON, BUTTON)
			b.focus_mode = Control.FOCUS_NONE
			b.disabled = pins[k] != ""  # pinned, but not for this region
			b.text = "" if b.disabled else "+"
			b.add_theme_color_override("font_color", UiTheme.veil(0.35))
			b.add_theme_font_size_override("font_size", 18)
			var away: String = pins[k]
			hud.card.on(b, func() -> Dictionary: return Hud.HoverCard.plain("%s can't be built in this region" % hud.name_of(away)) if away else hud.card.ui("slot"))
			b.pressed.connect(func() -> void:
				if not menu.visible:
					toggle_menu())
		b.set_drag_forwarding(
			func(_at: Vector2) -> Variant: return _drag(pins[k], b, k) if id else null,
			func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and data.has("pin"),
			func(_at: Vector2, data: Variant) -> void:
				if data["from"] >= 0:  # dragged from another slot: the two change places
					_set_pin(data["from"], pins[k])
				elif data["pin"] in pins:
					_set_pin(pins.find(data["pin"]), "")
				_set_pin(k, data["pin"]))
		_pin_row.add_child(b)
	_mark()


func _drag(id: String, from: Control, slot := -1) -> Dictionary:
	var pic := TextureRect.new()
	pic.texture = game.thumbs.get(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(44, 44)
	pic.size = Vector2(44, 44)
	from.set_drag_preview(pic)
	return {"pin": id, "from": slot}


# --- the building menu -------------------------------------------------------------

func _menu() -> void:
	settle.setup(game, hud)
	for p: Control in [menu, settle]:
		p.anchor_left = 0.5
		p.anchor_right = 0.5
		p.anchor_top = 1
		p.anchor_bottom = 1
		p.grow_horizontal = Control.GROW_DIRECTION_BOTH
		p.grow_vertical = Control.GROW_DIRECTION_BEGIN
		p.set_meta("card_side", SIDE_TOP)
		add_child(p)
	menu.add_theme_stylebox_override("panel", UiTheme.panel(10))
	var whole := UiTheme.row(11)
	menu.add_child(whole)
	_numerals_row.add_theme_constant_override("separation", 4)
	whole.add_child(_numerals_row)
	whole.add_child(UiTheme.divide())
	_groups.add_theme_constant_override("h_separation", int(GROUP_GAP))
	_groups.add_theme_constant_override("v_separation", 4)
	whole.add_child(_groups)


## How wide the building side is: as narrow as the fullest tier shown allows in two rows, so that the numerals stay
## where they are when the tier changes. A tier of few buildings gets one row.
func _menu_width() -> float:
	var most := 0.0
	for t in range(1, shown_tiers() + 1):
		var wide := groups_of(game.world, game.economy, region(), t).map(func(g: Array) -> float: return g[1].size() * (MENU_BUTTON + 3.0) - 3.0)
		var long := func(r: Array) -> float: return r.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + GROUP_GAP * maxi(0, r.size() - 1)
		var best: float = long.call(wide)
		if best > ONE_ROW:
			for k in range(1, wide.size()):  # the first k groups in the first row
				best = minf(best, maxf(long.call(wide.slice(0, k)), long.call(wide.slice(k))))
		most = maxf(most, best)
	return most


## A new Hud in other colours opens on what the old one had open.
func take_over(old: BottomBar) -> void:
	open = old.open
	settle.shut = old.settle.shut
	update()
	show_tier(old.tier)


func toggle_menu() -> void:
	if game._my_squads():
		open = true
		game._select_none()
	elif hud.store_panel.visible:
		open = true
		hud.store_panel.shut()
	elif settle.visible:
		settle.shut = true
		open = true
	elif menu.visible:
		open = false
	else:
		open = true
		if game.tool:
			game.set_tool("")  # the menu steps aside while a tool is in use
	_mark()


func show_tier(t: int) -> void:
	tier = t
	_tiers = shown_tiers()
	for k in numerals:
		numerals[k].set_pressed_no_signal(k == t)
		for part in ["Numeral", "Count"]:
			numerals[k].get_node(part).add_theme_color_override("font_color", UiTheme.ON_CHOSEN if k == t else UiTheme.TITLE if part == "Numeral" else UiTheme.INK)
	_groups.custom_minimum_size.x = _menu_width()
	_clear(_groups)
	hud.buttons.clear()
	_keys["menu"].clear()
	var i := 0
	for g in groups_of(game.world, game.economy, region(), t):  # a gap sets the groups apart
		var box := HBoxContainer.new()
		box.add_theme_constant_override("separation", 3)
		_groups.add_child(box)
		for id: String in g[1]:
			_menu_button(id, i, box)
			i += 1
	if i == 0:
		_groups.add_child(UiTheme.prose("No buildings yet", 420.0))
	_mark()


## One building's button in the menu: hotkey number i, right-click pins it, drag drops it on a pin.
func _menu_button(id: String, i: int, box: HBoxContainer) -> void:
	var b := hud._build_button(id, int(MENU_BUTTON))
	_number(b, i, int(MENU_BUTTON), "menu")
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			toggle_pin(id))
	b.set_drag_forwarding(func(_at: Vector2) -> Variant: return _drag(id, b), Callable(), Callable())
	box.add_child(b)
	hud.buttons[id] = b


func next_tier() -> void:
	if not menu.visible:
		toggle_menu()
		return
	show_tier(tier % shown_tiers() + 1)


## How many tiers the menu shows: those whose people have lived on your islands (all in sandbox).
func shown_tiers() -> int:
	var east := region() == "east"  # not the numerals: they follow the camera to other islands a little later
	var all: int = game.economy.tiers.keys().filter(func(t: int) -> bool: return (t > 10) == east).size()
	return all if game.economy.sandbox else clampi(game.economy.reached_in(region()), 1, all)


## A numeral per tier of the region: a line in the people's colour, the numeral, how many live here.
func _fill_numerals() -> void:
	_clear(_numerals_row)
	numerals.clear()
	var east := region() == "east"
	for key: int in game.economy.tiers:
		if (key > 10) != east:
			continue
		var t: int = key % 10
		var b := UiTheme.button("", func() -> void: show_tier(t))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(50, MENU_BUTTON)
		var strip := Panel.new()
		strip.add_theme_stylebox_override("panel", UiTheme.box(ROBES.get(key, ROBES[1]), 2, 0))
		strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		strip.offset_left = 12
		strip.offset_right = -12
		strip.offset_top = 7
		strip.offset_bottom = 10
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
		var l := UiTheme.title(NUMERALS[t], 18)
		l.name = "Numeral"
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.offset_top = 8
		l.offset_bottom = -22
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		var face := UiTheme.icon("person%d" % key, 18)
		face.name = "Face"
		face.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		face.offset_left = 5
		face.offset_right = 23
		face.offset_top = -22
		face.offset_bottom = -4
		b.add_child(face)
		var n := UiTheme.small("", UiTheme.INK)
		n.name = "Count"
		n.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		n.offset_left = 23
		n.offset_right = -3
		n.offset_top = -22
		n.offset_bottom = -4
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		hud.card.on(b, func() -> Dictionary: return hud.card.people(key))
		_numerals_row.add_child(b)
		numerals[t] = b


# --- updates -----------------------------------------------------------------------

## Once a second, and whenever something was built or paid.
func update() -> void:
	var e: Economy = game.economy
	var i: int = game.current_island()
	if region() != _region:
		_region = region()
		_fill_numerals()
		_fill_goods()
		_fill_pins()
		show_tier(mini(tier, numerals.size()))
	if tier > shown_tiers():
		show_tier(1)
	elif _tiers != shown_tiers():
		show_tier(tier)
	var s: Economy.Isle = e.isle(i)
	for g in _goods:
		var n := int(s.stock.get(g, 0.0))
		_goods[g].text = str(n)
		_goods[g].add_theme_color_override("font_color", UiTheme.INK if n > 0 or e.sandbox else UiTheme.BAD_INK)
	for t in numerals:  # tiers not reached yet stay hidden until a house is upgraded to them
		var people: int = t + 10 if _region == "east" else t
		numerals[t].visible = t <= shown_tiers()
		var reached: bool = e.sandbox or t <= e.reached_in(_region)
		numerals[t].get_node("Numeral").modulate = Color.WHITE if reached else Color(1, 1, 1, 0.4)
		numerals[t].get_node("Face").modulate = Color.WHITE if reached else Color(0.3, 0.27, 0.25)
		numerals[t].get_node("Count").text = str(s.have.get(people, 0)) if reached else "–"
	_doors["ships"].get_node("Sign").modulate.a = 1.0 if game.fleet.own_ships() else 0.35
	_doors["soldiers"].get_node("Sign").modulate.a = 1.0 if game.own_squads() else 0.35
	if settle.refresh():
		_mark()
	_locks()


## Locked buttons are faint and show whose coming unlocks them; ones the island in view can't pay for yet (grain wants
## poros) are half faded.
func _locks() -> void:
	var i: int = game.current_island()
	for set_ in [hud.buttons, pin_buttons]:
		for id in set_:
			var locked: bool = not game.economy.lock_problem(id, region()).is_empty()
			var poor: bool = game.world.types.has(id) and not game.economy.cost_problem(id, i).is_empty()
			set_[id].self_modulate.a = 0.3 if locked else 0.5 if poor else 1.0
			set_[id].get_node("Lock").visible = locked


func set_tool(_id: String) -> void:
	_mark()


## Shows which tool is in use, and the menu unless it has to step aside.
func _mark() -> void:
	var shown: String = "move" if game.moving else game.tool
	for id in tool_buttons:
		tool_buttons[id].set_pressed_no_signal(id == shown)
	for set_ in [hud.buttons, pin_buttons]:
		for id in set_:
			set_[id].set_pressed_no_signal(id == shown)
	settle.refresh()
	var store: bool = hud.store_panel.open and game.tool == ""
	hud.store_panel.visible = store
	settle.visible = game.tool == "" and game._my_squads().is_empty() and not store and not settle.target.is_empty() and not settle.shut and not hud.big_open()
	menu.visible = open and game.tool == "" and game._my_squads().is_empty() and not store and not settle.visible and not hud.big_open()
	var on := {"build": menu.visible, "storage": store, "production": hud.production.visible, "trade": hud.trade.visible}
	for sign_name: String in _doors:
		_doors[sign_name].set_pressed_no_signal(on.get(sign_name, false))
	for l in _keys["menu"]:
		l.visible = menu.visible
	for l in _keys["pins"]:
		l.visible = not open or settle.visible or store
	_locks()
	_seat.call_deferred()


## Sits the menu on top of the bar once both know their size.
func _seat() -> void:
	menu.offset_bottom = -foot() - 8.0
	menu.offset_top = menu.offset_bottom
	settle.offset_bottom = menu.offset_bottom
	settle.offset_top = menu.offset_bottom
	hud.panel.fit()
	hud.update_info()


## The number key of a button, on a small tab at its corner, so that it doesn't look like a hole in the picture.
func _number(b: Button, i: int, px: int, where: String) -> void:
	if i > 8:
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.CHOSEN, 5, 0, UiTheme.PANEL))
	p.custom_minimum_size = Vector2(15, 15)
	p.position = Vector2(px - 13, -2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiTheme.label(str(i + 1), UiTheme.ON_CHOSEN, 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", 0)
	p.add_child(l)
	b.add_child(p)
	_keys[where].append(p)


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

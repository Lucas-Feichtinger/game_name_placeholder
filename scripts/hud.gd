class_name Hud
extends CanvasLayer
## Everything on the screen over the world. Here: the bar at the top, the notices at the left edge, speed and menu in
## the corner, and the line over the bottom bar that says what is being done. The rest has scripts of its own: the
## bottom bar with the building menu (BottomBar), the panel of what is selected (selection_panel.gd), the storage, the
## production list, the game menu, and the one card that explains what the mouse rests on (hover_card.gd).
## Colours and pieces come from UiTheme. The player can change the colours: then main.gd builds a new Hud in this
## one's place (repaint_hud), and take_over() opens on it what was open here.

const Keys := preload("res://scripts/keys.gd")
const CATEGORIES := {"town": "Town", "food": "Food", "cloth": "Cloth", "crafts": "Crafts", "mining": "Stone & metal", "army": "Army"}
const BASICS := ["wood", "poros", "tools", "diagrammata"]  # building materials: the middle of the bottom bar; everything else is in Storage
const HoverCard := preload("res://scripts/hover_card.gd")
const SelectionPanel := preload("res://scripts/selection_panel.gd")
const Texts := preload("res://scripts/texts.gd")
const TradeScreen := preload("res://scripts/trade_screen.gd")
const Net := preload("res://scripts/net.gd")
const BattleMenu := preload("res://scripts/battle_menu.gd")
const Minimap := preload("res://scripts/minimap.gd")
const PinsPanel := preload("res://scripts/pins_panel.gd")
const AskPanel := preload("res://scripts/ask_panel.gd")
const GAP := 10.0          # between the panels and the edge of the screen
const READ_FOR := 7000     # ms a piece of news stays while nothing is in hand

var game: Node  # main.gd
var play := Control.new()   # everything but the game menu, which hides it
var menu := GameMenu.new()  # save, load, settings, quit (Esc)
var ask := AskPanel.new()   # "Are you sure?" before an island is given up
var bar := BottomBar.new()
var store_panel := StoragePanel.new()
var production := ProductionScreen.new()  # the ledger of what an island makes and uses (P)
var trade := TradeScreen.new()  # what each ship takes and brings at every stop (T)
var panel := SelectionPanel.new()
var players := preload("res://scripts/players_panel.gd").new()  # who else plays (net.gd)
var pins := PinsPanel.new()  # goods the player watches, top left
var map := Minimap.new()  # the small map, bottom left
var battle := BattleMenu.new()  # orders and formations for the soldiers that are picked
var card := HoverCard.new()
var buttons := {}  # building id -> Button in the open menu
var fps := Label.new()      # pictures per second, a setting

var top := PanelContainer.new()
var _top_row := UiTheme.row(13)
var corner := PanelContainer.new()
var island_title := UiTheme.title("", 17)
var tier_badge: PanelContainer
var fertility := UiTheme.label("", UiTheme.SOFT, 11)
var gold_label := UiTheme.label("")
var income := UiTheme.label("", UiTheme.SOFT, 11)
var tier_chips := {}  # tier -> [chip, label]
var god_chips := {}
var _people_line := UiTheme.divide()
var _gods_line := UiTheme.divide()
var sandbox_button := Button.new()
var speed_buttons := {}
var problems_button := Button.new()
var ready_button := Button.new()
var drag_box := Panel.new()  # the box drawn while dragging to pick soldiers
var _isle := -1  # whose numbers are shown: this island's ...
var _post := {}  # ... or the name of this outpost
var _lists := {"warn": [], "up": []}  # [[building, what], ...]
var _next := {"warn": 0, "up": 0}

var hint_panel := PanelContainer.new()
var _hint_head := UiTheme.row(10)
var _hint_line := UiTheme.label("", UiTheme.SOFT, 13)
var _hint_news := UiTheme.label("")
var _hint_for := "?"
var _said := ""
var _said_at := 0


func setup(g: Node) -> void:
	game = g
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.build()
	add_child(root)
	play.set_anchors_preset(Control.PRESET_FULL_RECT)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(play)
	card.setup(game, self)
	_top_bar(play)
	_corner(play)
	_notices(play)
	store_panel.setup(game, self)
	play.add_child(store_panel)
	bar.setup(game, self)
	play.add_child(bar)
	panel.setup(game, self)
	play.add_child(panel)
	map.setup(game, self)
	play.add_child(map)
	battle.setup(game, self)
	play.add_child(battle)
	players.setup(game, self)
	play.add_child(players)
	pins.setup(game, self)
	play.add_child(pins)
	_hint(play)
	drag_box.add_theme_stylebox_override("panel", UiTheme.box(Color(1.0, 0.85, 0.3, 0.12), 2, 0, Color(1.0, 0.85, 0.3, 0.9)))
	drag_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_box.visible = false
	play.add_child(drag_box)
	production.setup(game, self)
	play.add_child(production)
	trade.setup(game, self)
	play.add_child(trade)
	ask.setup(game)
	root.add_child(ask)
	menu.setup(game)
	root.add_child(menu)
	root.add_child(card)
	fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	fps.offset_left = -70
	fps.offset_right = -GAP
	fps.offset_top = -26
	fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps.add_theme_color_override("font_color", Color.WHITE)
	fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	fps.add_theme_constant_override("outline_size", 5)
	fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps.visible = false
	root.add_child(fps)
	var tick := Timer.new()
	tick.wait_time = 0.5
	tick.autostart = true
	tick.timeout.connect(func() -> void: fps.text = str(int(Engine.get_frames_per_second())))
	add_child(tick)
	root.resized.connect(_seat)


## A new Hud in other colours opens on what the old one had open.
func take_over(old: Hud) -> void:
	bar.take_over(old.bar)
	store_panel.take_over(old.store_panel)
	production.visible = old.production.visible
	trade.take_over(old.trade)
	panel.route_open = old.panel.route_open
	sandbox_button.set_pressed_no_signal(old.sandbox_button.button_pressed)
	fps.visible = old.fps.visible
	set_speed(game.speed)
	bar.set_tool(game.tool)
	rebuild_actions()
	update_stats()
	update_info()
	if old.menu.visible:
		menu.take_over(old.menu)


## A big screen lies over the middle: the menus at the foot make room for it.
func big_open() -> bool:
	return production.visible or trade.visible


# --- layout ----------------------------------------------------------------

func _chip(icon: String, label: Label) -> HBoxContainer:
	var row := UiTheme.row(6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(UiTheme.icon(icon))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return row


## One slim bar: the highest tier, the island, gold, the people of the island by tier, the gods.
func _top_bar(root: Control) -> void:
	var s := UiTheme.panel(5)
	s.content_margin_left = 7
	s.content_margin_right = 16
	top.add_theme_stylebox_override("panel", s)
	top.position.y = GAP - 2.0
	top.set_meta("card_side", SIDE_BOTTOM)
	root.add_child(top)
	var row := _top_row
	top.add_child(row)
	tier_badge = UiTheme.badge(36)
	row.add_child(tier_badge)
	card.on(tier_badge, _tier_card)
	var name_col := UiTheme.column(-4)
	name_col.alignment = BoxContainer.ALIGNMENT_CENTER
	name_col.add_child(island_title)
	name_col.add_child(fertility)
	row.add_child(name_col)
	card.on(name_col, func() -> Dictionary: return card.island(game.current_island()))
	row.add_child(UiTheme.divide())
	var purse := UiTheme.row(7)
	purse.add_child(UiTheme.icon("gold", 24))
	var sums := UiTheme.column(-4)
	sums.alignment = BoxContainer.ALIGNMENT_CENTER
	sums.custom_minimum_size.x = 62
	sums.add_child(gold_label)
	sums.add_child(income)
	purse.add_child(sums)
	row.add_child(purse)
	card.on(purse, card.gold)
	row.add_child(_people_line)
	for tier: int in game.economy.tiers:  # people living here / needed for work, once there is either
		var l := UiTheme.label("")
		var chip := _chip("person%d" % tier, l)
		chip.visible = false
		tier_chips[tier] = [chip, l]
		row.add_child(chip)
		card.on(chip, func() -> Dictionary: return card.people(tier))
	row.add_child(_gods_line)
	for god: String in game.economy.gods:
		var l := UiTheme.label("")
		var chip := _chip("god_" + god, l)
		god_chips[god] = [chip, l]
		row.add_child(chip)
		card.on(chip, func() -> Dictionary: return card.god(god))


func _tier_card() -> Dictionary:
	var e: Economy = game.economy
	var side: String = game.world.region(game.current_island())
	var t := clampi(e.reached_in(side), 1, 5)
	var numeral: String = UiTheme.ROMAN[t]
	if side == "east":
		t += 10
	var out := HoverCard.plain("Tier %s" % numeral, "How far your people have come on this side of the sea. It decides what you can build.")
	out["rows"] = [["Now", [["person%d" % t, "", e.tiers[t]["name"]]]]]
	if e.tiers.has(t + 1):
		out["rows"].append(["Next", [["person%d" % (t + 1), "", e.tiers[t + 1]["name"]]]])
		out["hint"] = "Meet all needs of a house, then move it up."
	return out


## Game speed and the way to the game menu, in the top right corner.
func _corner(root: Control) -> void:
	corner.add_theme_stylebox_override("panel", UiTheme.panel(5))
	corner.anchor_left = 1
	corner.anchor_right = 1
	corner.offset_left = -GAP
	corner.offset_right = -GAP
	corner.offset_top = GAP - 2.0
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.set_meta("card_side", SIDE_BOTTOM)
	root.add_child(corner)
	var row := UiTheme.row(4)
	corner.add_child(row)
	for v: float in [0.0, 1.0, 2.0, 4.0]:
		var b := UiTheme.button("%d×" % v if v else "❚❚", func() -> void: game.set_speed(v))
		b.toggle_mode = true
		b.button_pressed = v == 1.0
		b.custom_minimum_size = Vector2(35, 36)
		if v == 0.0:
			b.add_theme_font_size_override("font_size", 9)
		row.add_child(b)
		speed_buttons[v] = b
		card.on(b, func() -> Dictionary: return card.ui("speed%d" % v if v else "pause"))
	var line := UiTheme.divide()
	row.add_child(line)
	sandbox_button.toggle_mode = true
	sandbox_button.focus_mode = Control.FOCUS_NONE
	sandbox_button.text = "Sandbox"
	sandbox_button.toggled.connect(func(on: bool) -> void:
		if Net.on() and not Net.here.is_host:
			sandbox_button.set_pressed_no_signal(not on)
			game.message = "Only %s, who opened the game, can switch that" % Net.here.other
			update_info()
			return
		game.economy.sandbox = on
		if Net.on():
			Net.here.tell_rules()
		game.message = "Sandbox on: everything is free" if on else "Sandbox off: costs and upkeep are back"
		update_stats()
		update_details()
		update_info())
	row.add_child(sandbox_button)
	card.on(sandbox_button, func() -> Dictionary: return card.ui("sandbox"))
	var to_menu := UiTheme.button("Menu", func() -> void: menu.open())
	row.add_child(to_menu)
	card.on(to_menu, func() -> Dictionary: return card.ui("menu"))


## Problems and houses ready to move up, at the left edge. Each is only there while there is something to say.
func _notices(root: Control) -> void:
	var col := UiTheme.column(8)
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = GAP
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	col.set_meta("card_side", SIDE_RIGHT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)
	for kind: String in ["warn", "up"]:
		var b: Button = problems_button if kind == "warn" else ready_button
		for state in ["normal", "hover", "pressed"]:
			var s: UiTheme.Ground = UiTheme.panel(5)
			s.field.set_corner_radius_all(20)
			s.content_margin_right = 14
			if state != "normal":
				s.field.bg_color = Color(UiTheme.PANEL.lerp(UiTheme.INK, 0.1), 1.0)
			b.add_theme_stylebox_override(state, s)
		b.icon = Art.icon(kind, 28)
		b.add_theme_constant_override("icon_max_width", 28)
		b.add_theme_constant_override("h_separation", 8)
		b.focus_mode = Control.FOCUS_NONE
		b.visible = false
		b.pressed.connect(func() -> void: _cycle(kind))
		col.add_child(b)
		card.on(b, func() -> Dictionary: return card.notices(kind, _lists[kind]))


## The line over the bottom bar: what is in hand, the keys for it, what is wrong with this spot, and any news.
func _hint(root: Control) -> void:
	hint_panel.add_theme_stylebox_override("panel", UiTheme.panel(8))
	hint_panel.anchor_top = 1
	hint_panel.anchor_bottom = 1
	hint_panel.anchor_left = 0.5
	hint_panel.anchor_right = 0.5
	hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := UiTheme.column(2)
	for c: Control in [_hint_head, _hint_line, _hint_news]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(c)
	for l: Label in [_hint_line, _hint_news]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_news.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hint_news.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			game.look(game.news_from[1], game.rig.dist))
	_hint_head.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(col)
	root.add_child(hint_panel)


## The top bar sits in the middle, or left of the corner where the window is too narrow for both.
func _seat() -> void:
	if not is_inside_tree():
		return
	var wide := play.size.x
	var free := wide - corner.get_combined_minimum_size().x - GAP * 2.0
	for tight: bool in [false, true]:  # five tiers in a narrow window: closer together, without what the island grows
		fertility.visible = not tight
		_top_row.add_theme_constant_override("separation", 6 if tight else 13)
		for c: Array in tier_chips.values() + god_chips.values():
			c[0].add_theme_constant_override("separation", 4 if tight else 6)
		if top.get_combined_minimum_size().x <= free - GAP:
			break
	top.reset_size()
	var x := (wide - top.size.x) * 0.5
	if x + top.size.x > free:
		x = maxf(GAP, (free - top.size.x) * 0.5)
	top.position.x = roundf(x)
	panel.offset_top = corner.position.y + corner.size.y + 8.0
	battle.seat()
	players.seat(panel.offset_top)
	pins.seat()


## A building's button, px wide, with its lock.
func _build_button(id: String, px := 60) -> Button:
	var b := Button.new()
	b.theme_type_variation = "PictureButton"
	b.icon = game.thumbs.get(id)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 0)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(px, px)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = id == game.tool
	b.pressed.connect(func() -> void: game.set_tool(id if b.button_pressed else ""))
	card.on(b, func() -> Dictionary: return card.building(id))
	var lock := UiTheme.icon("person%d" % game.economy.unlocker(id, bar.region()), 22)  # the people who unlock it, on locked buttons
	lock.name = "Lock"
	lock.position = Vector2(2, 2)
	lock.visible = false
	b.add_child(lock)
	return b


# --- words -----------------------------------------------------------------

func name_of(id: String) -> String:
	return game.world.types[id]["name"] if game.world.types.has(id) else Texts.ui(id)[0]


func nice(g: String) -> String:
	return Texts.good_name(g)


func goods_text(d: Dictionary) -> String:
	var parts := PackedStringArray()
	for g in d:
		parts.append("%d %s" % [d[g], g if g == "gold" else nice(g).to_lower()])
	return ", ".join(parts)


# --- updates ---------------------------------------------------------------

func _process(_dt: float) -> void:
	if hint_panel.visible and game.tool == "" and Time.get_ticks_msec() - _said_at > READ_FOR:
		hint_panel.visible = false


func set_tool(id: String) -> void:
	bar.set_tool(id)


func set_speed(v: float) -> void:
	for k in speed_buttons:
		speed_buttons[k].set_pressed_no_signal(k == v)


## The camera has gone to another island: its numbers at once, also while the game is paused.
func follow() -> void:
	if game.current_island() != _isle or _post != _outpost():
		update_stats()


func _outpost() -> Dictionary:
	return game.world.outpost_at(Vector2(game.rig.position.x, game.rig.position.z))


func update_stats() -> void:
	store_panel.tend()
	var e: Economy = game.economy
	var i: int = game.current_island()
	var isl: Dictionary = game.world.islands[i]
	var s: Economy.Isle = e.isle(i)
	island_title.text = isl["name"]
	tier_badge.get_node("Numeral").text = UiTheme.ROMAN[clampi(e.reached_in(game.world.region(i)), 0, 6)]
	fertility.text = ", ".join(PackedStringArray(isl["fertility"])).capitalize() if game.world.is_mine(i) else game.world.owner_text(i).left(1).to_upper() + game.world.owner_text(i).substr(1)
	_isle = i
	_post = _outpost()
	if _post:
		island_title.text = _post["name"]
		fertility.text = _post["about"]
	gold_label.text = UiTheme.thousands(e.gold)
	income.text = ("+" if e.income >= 0.0 else "") + UiTheme.thousands(e.income) + " / min"
	income.add_theme_color_override("font_color", UiTheme.GOOD_INK if e.income >= 0.0 else UiTheme.BAD_INK)
	if store_panel.visible:
		store_panel.refresh()
	pins.refresh()
	for tier: int in tier_chips:
		var here: bool = (tier > 10) == (game.world.region(i) == "east")
		var n: int = s.have.get(tier, 0)
		var jobs: int = s.need.get(tier, 0)
		tier_chips[tier][0].visible = here and (n > 0 or jobs > 0)
		tier_chips[tier][1].text = "%d / %d" % [n, jobs]
		tier_chips[tier][1].add_theme_color_override("font_color", UiTheme.BAD_INK if jobs > n else UiTheme.INK)
	_people_line.visible = tier_chips.values().any(func(c: Array) -> bool: return c[0].visible)
	_gods_line.visible = e.gods_awake
	bar.update()
	_lists = {"warn": [], "up": []}
	for b: Dictionary in game.world.buildings:
		var why := e.problem(b)
		if why:
			_lists["warn"].append([b, panel.standing(b)[0] if game.world.types[b["type"]].has("produce") else why])
		elif b.get("ready", false):
			_lists["up"].append([b, "%s → %s" % [e.tiers[b["tier"]]["name"], e.tiers[b["tier"] + 1]["name"]] if e.tiers.has(b["tier"] + 1) else ""])
	for kind: String in _lists:
		var b: Button = problems_button if kind == "warn" else ready_button
		b.text = str(_lists[kind].size())
		b.visible = not _lists[kind].is_empty()
	for god: String in god_chips:
		var l: Label = god_chips[god][1]
		god_chips[god][0].visible = e.gods_awake  # they are silent until citizens come
		l.text = str(int(e.favour.get(god, 0.0)))
		l.add_theme_color_override("font_color", [UiTheme.BAD_INK, UiTheme.INK, UiTheme.GOOD_INK][e.mood(god) + 1])
	_seat.call_deferred()


func update_info() -> void:
	var tool: String = game.tool
	var key := "%s %s" % [tool, game.moving.is_empty()]
	if key != _hint_for:
		_hint_for = key
		_lay_hint(tool)
	var line := ""
	var bad := false
	if game.house_from != game.NO_HEX:
		line = game.preview.plan_sum
	elif tool != "" and game.preview.why_not:
		line = game.preview.why_not
		bad = true
	elif tool != "":
		line = game.preview.help_said  # what a bakery or temple would do for the houses here
	_hint_line.text = line
	_hint_line.visible = line != ""
	_hint_line.add_theme_color_override("font_color", UiTheme.BAD_INK if bad else UiTheme.SOFT)
	if game.message != _said:
		_said = game.message
		_said_at = Time.get_ticks_msec()
	_hint_news.text = game.message if game.message != line else ""
	var goes: bool = _hint_news.text == game.news_from[0] and game.news_from[1] != Vector2.INF  # it happened somewhere
	if goes:
		_hint_news.text += "  ·  click to go there"
	_hint_news.mouse_filter = Control.MOUSE_FILTER_STOP if goes else Control.MOUSE_FILTER_IGNORE
	_hint_news.visible = _hint_news.text != ""
	_hint_head.visible = tool != ""
	hint_panel.visible = _hint_head.visible or _hint_line.visible or (_hint_news.visible and Time.get_ticks_msec() - _said_at <= READ_FOR)
	hint_panel.offset_bottom = -bar.top() - 8
	hint_panel.offset_top = hint_panel.offset_bottom


## What is in hand, and the keys that go with it.
func _lay_hint(tool: String) -> void:
	for c in _hint_head.get_children():
		_hint_head.remove_child(c)
		c.queue_free()
	if tool == "":
		return
	var keys := []
	var says := ""
	if game.world.types.has(tool):
		_hint_head.add_child(UiTheme.picture(game.thumbs.get(tool), Vector2(28, 28)))
		if tool in World.ROADS or tool == "wall":
			keys = [["Esc", "stops"]]
		elif game.world.types[tool].has("module_of"):
			says = "Hold the button and drag for several"
		else:
			keys = [[Keys.word("turn"), "turns"], [Keys.word("mirror"), "mirrors"]]
			if game.moving:
				says = "Click its new place"
			elif game.world.is_house(tool):
				says = "Drag for several"
	elif tool.begins_with("stop"):
		says = "Click a harbour for the route"
	elif tool == "follow":
		says = "Click the squad they shall follow"
	elif tool == "escort":
		says = "Click one of your ships"
	else:
		_hint_head.add_child(UiTheme.icon("sign_" + tool, 28))
		says = Texts.ui(tool)[1]
	if game.world.types.has(tool) or tool in ["demolish", "move", "upgrade", "copy"]:
		_hint_head.add_child(UiTheme.title(("Move: " if game.moving else "") + name_of(tool).get_slice(" (", 0), 16))
	for k: Array in keys:
		var pair := UiTheme.row(5)
		pair.add_child(UiTheme.cap(k[0]))
		pair.add_child(UiTheme.small(k[1]))
		_hint_head.add_child(pair)
	if says:
		var l := UiTheme.small(says)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_hint_head.add_child(l)


func show_drag(r: Rect2) -> void:
	drag_box.visible = r.size.length() > 10.0
	drag_box.position = r.position
	drag_box.size = r.size


## The panel of what is selected: its numbers ...
func update_details() -> void:
	battle.refresh()
	panel.refresh()


## ... and all of it, after the selection changed.
func rebuild_actions() -> void:
	battle.refresh()
	bar._mark()  # the building menu steps aside for soldiers
	panel.rebuild()


## Goes to the next building with a problem ("warn") or the next house ready to move up ("up").
func _cycle(kind: String) -> void:
	var list: Array = _lists[kind]
	if list.is_empty():
		return
	_next[kind] = (_next[kind] + 1) % list.size()
	game.focus_on(list[_next[kind]][0])

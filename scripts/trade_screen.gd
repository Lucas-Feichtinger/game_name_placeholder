extends PanelContainer
## The trading screen (T, the button in the bottom bar, or the route line of a ship's panel). On the left the player's
## trading ships, on the right the route of the picked one: its harbours in the order they are visited, and for the
## picked harbour what lies in storage there, what the ship brings ashore and what it takes aboard. A click on a good in
## storage takes a slot of it aboard. Nothing has to be clicked in the world. A new route waits for "Set sail"; changes
## to one that is under way count from the next harbour on.
## What a plan is stands in ship.gd (new_plan, forecast), how it is carried out in Economy.trade.
## Use it with `const TradeScreen := preload("res://scripts/trade_screen.gd")`.

const HoverCard := preload("res://scripts/hover_card.gd")
const Texts := preload("res://scripts/texts.gd")
const SIZE := Vector2(1020, 524)
const SHIPS := 226.0   # width of the list of ships
const PLAN := 348.0    # ... and of what goes ashore and aboard
const COLUMNS := 4
const CELL := Vector2(83, 44)
const STEP := 5        # what − and + change
const REFRESH := 0.5
const SURE_FOR := 3000 # ms "Sure?" waits for the second click

var game: Node
var hud: CanvasLayer
var ship: Ship = null
var stop := 0          # the harbour whose plan is shown
var selling := false   # the player's own market is shown, what he offers the other, in place of a route
var isle := -1         # ... on this island
var choosing := ""     # picking a harbour from the list: "change" the shown one, "add" one, "ship": one more ship; "" otherwise
var _ships := UiTheme.column(6)
var _head := UiTheme.row(8)
var _tabs := UiTheme.row(4)
var _body := UiTheme.row(16)
var _store := GridContainer.new()    # these two scroll, so they stay when what is in them is made anew
var _plan := UiTheme.column(5)
var _live: Array[Callable] = []      # what moves without anything being laid out again
var _shown := []
var _cast := []        # Ship.forecast of the ship shown
var _kept := {}        # goods that had a cell since this harbour was picked, so that none slips away under the mouse
var _kept_for := []
var _first := {}       # ... and those that were in store then: they stand in front
var _nets := {}        # good -> how much more or less there will be on that island in a minute
var _sure := 0         # until when a second click on "Clear route" does it
var _wait := 0.0


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = SIZE
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	offset_top = -8
	offset_bottom = -8
	add_theme_stylebox_override("panel", UiTheme.panel(18, true))
	mouse_force_pass_scroll_events = false
	var col := UiTheme.column(8)
	add_child(col)
	var top := UiTheme.row(12)
	top.add_child(UiTheme.title("Trade", 20))
	var sub := UiTheme.small("what your ships carry, buy and sell")
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(sub)
	var close := UiTheme.shut(toggle)
	hud.card.on(close, func() -> Dictionary: return HoverCard.plain("Close", "", "T"))
	top.add_child(close)
	col.add_child(top)
	var both := UiTheme.row(14)
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(both)
	var list := _rolling(_ships)
	list.custom_minimum_size.x = SHIPS
	list.size_flags_horizontal = Control.SIZE_FILL
	both.add_child(list)
	both.add_child(UiTheme.divide())
	var right := UiTheme.column(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(right)
	right.add_child(_head)
	right.add_child(_tabs)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)
	_store.columns = COLUMNS
	_store.add_theme_constant_override("h_separation", 4)
	_store.add_theme_constant_override("v_separation", 4)
	visibility_changed.connect(func() -> void: hud.panel.rebuild())  # it lies under this one


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:  # they are out of the tree while no harbour is shown
		for c: Control in [_store, _plan]:
			if is_instance_valid(c) and not c.is_inside_tree() and c.get_parent() == null:
				c.free()


func toggle() -> void:
	if visible:
		visible = false
		hud.bar._mark()
	else:
		open(game.fleet.selected_ship if is_instance_valid(game.fleet.selected_ship) else ship)


## Opens on this ship, or on the first one if it is none that trades.
func open(s: Variant) -> void:
	if game.tool:
		game.set_tool("")
	hud.store_panel.shut()
	hud.production.visible = false
	visible = true
	pick(s if s in fleet_list() else null)
	hud.bar._mark()


## A new Hud: the same thing open as in the old one.
func take_over(old: Control) -> void:
	ship = old.ship
	stop = old.stop
	selling = old.selling
	isle = old.isle
	choosing = old.choosing
	visible = old.visible
	if visible:
		refresh()


## Ships on the same route stand together.
func fleet_list() -> Array:
	var out := []
	for s: Ship in game.fleet.ships:
		if not s.is_enemy() and s.kind != "warship" and s not in out:
			out.append_array(game.fleet.mates(s))
	return out


func pick(s: Ship) -> void:
	selling = false
	ship = s
	stop = 0
	choosing = ""
	_sure = 0
	refresh()


## What the player offers on his own islands.
func pick_market() -> void:
	selling = true
	choosing = ""
	refresh()


func pick_stop(k: int) -> void:
	stop = k
	choosing = ""
	refresh()


## The harbours a ship can call at.
func harbours() -> Array:
	return game.fleet.quays().map(func(q: Array) -> Dictionary: return q[0]).filter(func(b: Dictionary) -> bool: return game.world.is_mine(b["island"])) + game.market.places()


## Whether the stop shown is a place of others, where goods are bought and sold.
func _at_market() -> bool:
	return _stands(stop) and ship.stops[stop].has("market")


## Its island; with a number where that has several.
func harbour_name(b: Dictionary) -> String:
	if not game.fleet.stands(b):
		return "Choose"
	if b.has("market"):
		return game.market.name_of(b)
	var beside := harbours().filter(func(o: Dictionary) -> bool: return o["island"] == b["island"])
	var says: String = game.world.islands[b["island"]]["name"]
	return says if beside.size() < 2 else "%s %d" % [says, beside.find_custom(func(o: Dictionary) -> bool: return is_same(o, b)) + 1]


## A harbour from the list: for the stop shown, or as one more.
func choose(b: Dictionary) -> void:
	if choosing == "add":
		game.fleet.add_stop(ship, b)
		stop = ship.stops.size() - 1
	else:
		game.fleet.plan_stop(ship, stop, b)
		if not _stands(1 - stop) and ship.stops.size() == 2:  # straight on to the other end
			stop = 1 - stop
	choosing = ""
	refresh()


# --- what stands on it ---------------------------------------------------------------

func _process(dt: float) -> void:
	_wait -= dt
	if visible and _wait <= 0.0:
		_wait = REFRESH
		refresh()


func _stands(k: int) -> bool:
	return k < ship.stops.size() and game.fleet.stands(ship.stops[k])


func refresh() -> void:
	var list := fleet_list()
	if not is_instance_valid(ship) or ship not in list:
		ship = list[0] if list else null
		stop = 0
		choosing = ""
	if ship:
		stop = mini(stop, ship.stops.size() - 1)
		_cast = ship.forecast()
	if _sure and Time.get_ticks_msec() > _sure:
		_sure = 0
	var tips: Array = game.supply.tips().map(func(tip: Dictionary) -> Array: return [tip["good"], tip["from"], tip["to"], game.supply.carrier(tip)])
	var now := [ship, tips, list.map(func(s: Ship) -> Array: return [s, s.title, _carried(s), game.fleet.mates(s).size()]), game.world.gen, stop, choosing, _sure]
	if ship:
		now.append_array([ship.plans.duplicate(true), ship.stops.map(func(b: Dictionary) -> Array: return b.get("tiles", [])), game.fleet.route_ok(ship), game.fleet.on_route(ship), _goods()])
	selling = selling and game.world.second >= 0
	var mine: Array = game.supply.own()
	if isle not in mine:
		isle = mine[0] if mine else -1
	now.append_array([selling, isle, game.world.second, game.market.board(isle).duplicate(true) if selling and isle >= 0 else {}])
	if ship and _at_market():
		var there: Dictionary = game.market.shown(ship.stops[stop])
		now.append_array([game.market.shut(ship.stops[stop]), there["buys"].duplicate(true), there["sells"].duplicate(true)])
	if now != _shown:
		_shown = now
		_live.clear()
		_fill_ships(list)
		_fill_head()
		_fill_tabs()
		_fill_body()
	for f in _live:
		f.call()


## The goods a route takes aboard anywhere.
func _carried(s: Ship) -> Array:
	var out := {}
	for p: Dictionary in s.plans:
		out.merge(p["aboard"])
	return out.keys()


## The goods with a cell: what the island has, makes or uses, and what the plan names.
func _goods() -> Array:
	if not _stands(stop):
		return []
	if _at_market():
		var for_sale: Dictionary = game.market.shown(ship.stops[stop])["sells"]
		return game.GOODS.filter(func(g: String) -> bool: return for_sale.has(g) or ship.plans[stop]["aboard"].has(g))
	var i: int = ship.stops[stop]["island"]
	if _kept_for != [ship, stop, i]:
		_kept_for = [ship, stop, i]
		_kept.clear()
		_first.clear()
		for g: String in game.GOODS:
			if game.economy.isle(i).stock.get(g, 0.0) >= 1.0 or ship.plans[stop]["aboard"].has(g):
				_first[g] = true
	var ledger := ProductionScreen.ledger(game.economy, game.world, i)
	_nets.clear()
	for g: String in ledger:
		_kept[g] = true
		_nets[g] = ledger[g]["net"]
	var shown: Array = game.GOODS.filter(func(g: String) -> bool: return _kept.has(g) or ship.plans[stop]["aboard"].has(g))
	return shown.filter(func(g: String) -> bool: return _first.has(g)) + shown.filter(func(g: String) -> bool: return not _first.has(g))


func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _rolling(inside: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inside)
	return s


## A label that gives way: cut off with dots instead of pushing the others out.
func _yielding(text: String, color: Color, px := 13) -> Label:
	var l := UiTheme.label(text, color, px)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A row over the whole of a button that lets the clicks through.
func _on_button(b: Button, gap: int) -> HBoxContainer:
	var line := UiTheme.row(gap)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	return line


func _fill_ships(list: Array) -> void:
	_clear(_ships)
	if game.world.second >= 0:
		var b := UiTheme.button("Your market", pick_market)
		b.toggle_mode = true
		b.set_pressed_no_signal(selling)
		b.custom_minimum_size.y = 36
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Your market", "What %s can buy and sell at your harbours, and for how much." % game.world.rival))
		_ships.add_child(b)
	if list.is_empty():
		_ships.add_child(UiTheme.prose("You have no trading ships yet. A shipwright builds them.", SHIPS - 12.0))
	for s: Ship in list:
		var on := s == ship and not selling
		var b := UiTheme.button("", pick.bind(s))
		b.toggle_mode = true
		b.set_pressed_no_signal(on)
		b.custom_minimum_size.y = 54
		var line := _on_button(b, 7)
		var pic := UiTheme.icon("ship_" + s.kind, 32)
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(pic)
		var words := UiTheme.column(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(words)
		var name_ := UiTheme.row(3)
		name_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(name_)
		name_.add_child(_yielding(s.title, UiTheme.ON_CHOSEN if on else UiTheme.INK, 14))
		for g: String in _carried(s).slice(0, 4):
			name_.add_child(UiTheme.icon(g, 18))
		var how := _yielding("", UiTheme.SOFT, 11)
		words.add_child(how)
		_live.append(func() -> void:
			var wrong: String = game.fleet.route_problem(s)
			how.text = wrong if wrong else game.fleet.ship_status(s)
			how.add_theme_color_override("font_color", Color(UiTheme.ON_CHOSEN, 0.8) if on else UiTheme.BAD_INK if wrong and wrong != "No route yet" else UiTheme.SOFT))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(s.title, how.text + "."))
		_ships.add_child(b)
	_fill_tips()


## What is worth trading: one island has too much of it, another too little, and no ship brings it.
func _fill_tips() -> void:
	var tips: Array = game.supply.tips()
	if tips.is_empty():
		return
	_ships.add_child(UiTheme.section("Worth trading"))
	for tip: Dictionary in tips:
		var by: Ship = game.supply.carrier(tip)
		var from: String = game.world.islands[tip["from"]]["name"]
		var to: String = game.world.islands[tip["to"]]["name"]
		var b := UiTheme.button("", take_tip.bind(tip))
		b.custom_minimum_size.y = 36
		b.disabled = by == null
		var line := _on_button(b, 6)
		line.add_child(UiTheme.icon(tip["good"], 24))
		line.add_child(_yielding("%s → %s" % [from, to], UiTheme.INK if by else UiTheme.SOFT, 13))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(Texts.good_name(tip["good"]),
			"%s lacks it and %s makes more than it uses. %s" % [to, from, "A click plans it for %s." % by.title if by else "No ship is free for it: a shipwright builds more."]))
		_ships.add_child(b)


func take_tip(tip: Dictionary) -> void:
	var s: Ship = game.supply.take(tip)
	if s:
		pick(s)


## The ship, what is wrong with its route or what it is doing, and what sends it off.
func _fill_head() -> void:
	_clear(_head)
	if selling:
		_head.custom_minimum_size.y = 34
		_head.add_child(UiTheme.title("Your market", 17))
		var says := _yielding("%s sees only what you offer here" % game.world.rival if game.world.trading else "Open trade with %s first: the button is at the top left" % game.world.rival, UiTheme.SOFT if game.world.trading else UiTheme.BAD_INK, 12)
		says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_head.add_child(says)
		return
	if ship == null:
		return
	_head.custom_minimum_size.y = 34
	_head.add_child(UiTheme.title(ship.title, 17))
	var others: int = game.fleet.mates(ship).size() - 1
	if others:
		var with := UiTheme.label("and %d more" % others, UiTheme.INK, 13)
		with.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_head.add_child(with)
	var how := _yielding("", UiTheme.SOFT, 12)
	how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(how)
	_live.append(func() -> void:
		var wrong: String = game.fleet.route_problem(ship)
		how.text = wrong if wrong else game.fleet.ship_status(ship)
		how.add_theme_color_override("font_color", UiTheme.BAD_INK if wrong and wrong != "No route yet" else UiTheme.SOFT))
	if game.fleet.on_route(ship):
		var b := UiTheme.button("Pause", func() -> void:
			game.fleet.anchor(ship)
			refresh())
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Pause", "The ship drops anchor where it is and keeps its route."))
		_head.add_child(b)
	elif game.fleet.route_ok(ship):
		var ready: bool = ship.plans.any(func(p: Dictionary) -> bool: return not p["aboard"].is_empty())
		var b := UiTheme.button("Set sail", func() -> void:
			game.fleet.set_sail(ship)
			refresh())
		b.disabled = not ready
		if ready:
			UiTheme.primary(b)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Set sail", "The ship sails its route from now on, round after round." if ready else "Click a good in storage first, so that it has something to carry."))
		_head.add_child(b)
	if game.fleet.route_ok(ship) and fleet_list().size() > others + 1:
		var b := UiTheme.button("+ Ship", func() -> void:
			choosing = "" if choosing == "ship" else "ship"
			refresh())
		b.toggle_mode = true
		b.set_pressed_no_signal(choosing == "ship")
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Another ship", "It sails the same route. What you change on the route counts for all its ships."))
		_head.add_child(b)
	if ship.stops.any(func(b: Dictionary) -> bool: return not b.is_empty()):
		var forget := "Leave route" if others else "Clear route"
		var b := UiTheme.button("Sure?" if _sure else forget, func() -> void:
			if _sure:
				_sure = 0
				game.fleet.clear_route(ship)
				stop = 0
				choosing = ""
			else:
				_sure = Time.get_ticks_msec() + SURE_FOR
			refresh())
		if _sure:
			b.add_theme_color_override("font_color", UiTheme.BAD_INK)
			b.add_theme_color_override("font_hover_color", UiTheme.BAD_INK)
		b.custom_minimum_size.x = 96
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(forget, "This ship leaves, the others sail on." if others else "Forgets the harbours and all that was planned for them. What is aboard stays aboard."))
		_head.add_child(b)


## The harbours in the order they are visited, each with what goes ashore and aboard there.
func _fill_tabs() -> void:
	_clear(_tabs)
	if selling:
		for i: int in game.supply.own():
			var b := UiTheme.button(game.world.islands[i]["name"], func() -> void:
				isle = i
				refresh())
			b.toggle_mode = true
			b.set_pressed_no_signal(i == isle)
			b.custom_minimum_size = Vector2(110, 34)
			_tabs.add_child(b)
		return
	if ship == null:
		return
	for k in ship.stops.size():
		if k:
			var arrow := UiTheme.label("→", UiTheme.SOFT)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_tabs.add_child(arrow)
		var on := k == stop and choosing != "add"
		var b := UiTheme.button("", pick_stop.bind(k))
		b.toggle_mode = true
		b.set_pressed_no_signal(on)
		b.custom_minimum_size = Vector2(120, 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := _on_button(b, 7)
		var n := UiTheme.title(str(k + 1), 18)
		n.add_theme_color_override("font_color", UiTheme.ON_CHOSEN if on else UiTheme.SOFT)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(n)
		var words := UiTheme.column(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(words)
		words.add_child(_yielding(harbour_name(ship.stops[k]), UiTheme.ON_CHOSEN if on else UiTheme.INK if _stands(k) else UiTheme.BAD_INK, 13))
		var goods := UiTheme.row(1)
		goods.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(goods)
		var room := 5 if ship.stops.size() < 3 else 2
		for part: Array in [["ashore", "↓"], ["aboard", "↑"]]:
			var names: Array = ship.plans[k][part[0]].keys()
			if names:
				goods.add_child(_word(part[1], UiTheme.ON_CHOSEN if on else UiTheme.SOFT))
				for g: String in names.slice(0, room):
					goods.add_child(UiTheme.icon(g, 17))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(harbour_name(ship.stops[k]), _in_words(k)))
		_tabs.add_child(b)
	if ship.stops.size() < Ship.MAX_STOPS and game.fleet.route_ok(ship):
		var b := UiTheme.button("+ Harbour", func() -> void:
			choosing = "" if choosing == "add" else "add"
			refresh())
		b.toggle_mode = true
		b.set_pressed_no_signal(choosing == "add")
		b.custom_minimum_size = Vector2(92, 48)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Another harbour", "The ship calls there after the last one, before it begins again. Up to %d." % Ship.MAX_STOPS))
		_tabs.add_child(b)


func _word(text: String, color: Color) -> Label:
	var l := UiTheme.label(text, color, 12)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A stop's plan as a sentence.
func _in_words(k: int) -> String:
	var said := PackedStringArray()
	for part: Array in [["ashore", "Brings ashore"], ["aboard", "Takes aboard"]]:
		var names: Array = ship.plans[k][part[0]].keys().map(func(g: String) -> String: return hud.nice(g).to_lower())
		if names:
			said.append("%s %s." % [part[1], ", ".join(PackedStringArray(names))])
	return " ".join(said) if said else "Nothing planned here yet."


func _fill_body() -> void:
	for c in [_store, _plan]:
		if c.get_parent():
			_clear(c)
	if selling:
		_clear_body()
		_offers()
		return
	if ship == null:
		_clear_body()
		return
	if choosing or not _stands(stop):
		_clear_body()
		_choice()
		return
	if not _body.has_meta("plan"):
		_clear_body()
		_body.set_meta("plan", true)
		for side: Control in [_store, _plan]:
			var col := UiTheme.column(6)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL if side == _store else Control.SIZE_FILL
			if side == _plan:
				col.custom_minimum_size.x = PLAN
			var head := UiTheme.row(6)
			head.name = "Head"
			head.custom_minimum_size.y = 28
			col.add_child(head)
			col.add_child(_rolling(side))
			var foot := UiTheme.row(8)
			foot.name = "Foot"
			col.add_child(foot)
			_body.add_child(col)
	_fill_store()
	_fill_plan()


## Empties the lower half; the two lists that scroll are taken out first and kept.
func _clear_body() -> void:
	for c: Control in [_store, _plan]:
		_clear(c)
		if c.get_parent():
			c.get_parent().remove_child(c)
	_clear(_body)
	_body.remove_meta("plan")


## Which ship joins the route? Those without one first.
func _ship_choice() -> void:
	var col := UiTheme.column(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	col.add_child(UiTheme.section("Which ship joins this route?"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	var free := fleet_list().filter(func(s: Ship) -> bool: return not is_same(s.stops, ship.stops))
	var idle := free.filter(func(s: Ship) -> bool: return not game.fleet.route_ok(s))
	for s: Ship in idle + free.filter(func(o: Ship) -> bool: return o not in idle):
		var b := UiTheme.button(s.title, func() -> void:
			game.fleet.join_route(s, ship)
			choosing = ""
			refresh())
		b.custom_minimum_size = Vector2(150, 44)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(s.title, "It has no route." if s in idle else "It leaves the route it sails now."))
		flow.add_child(b)
	var back := UiTheme.button("Cancel", pick_stop.bind(stop))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(back)


## Which harbour? The ones before and after it on the route can't be it.
func _choice() -> void:
	if choosing == "ship":
		_ship_choice()
		return
	var col := UiTheme.column(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	var adding := choosing == "add"
	var k := ship.stops.size() if adding else stop
	col.add_child(UiTheme.section("Harbour %d: where does it call?" % (k + 1)))
	var all := harbours()
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	var n := ship.stops.size() + (1 if adding else 0)
	var beside := [ship.stops[posmod(k - 1, n)], ship.stops[(k + 1) % n]]
	for h: Dictionary in all:
		var b := UiTheme.button(harbour_name(h), choose.bind(h))
		b.custom_minimum_size = Vector2(150, 44)
		b.disabled = beside.any(func(o: Dictionary) -> bool: return is_same(o, h))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(harbour_name(h), "It calls there just before or after already." if b.disabled else "The ship calls at this harbour." if not h.has("market") else "What it unloads there is sold, what it loads is bought."))
		flow.add_child(b)
	if all.size() < 2:
		col.add_child(UiTheme.prose("A route needs two harbours. Send a ship with %d wood or bamboo poles to a free island and settle it, or build a second harbour." % int(game.fleet.COLONY_LOAD), 460.0))
	if choosing:
		var back := UiTheme.button("Cancel", pick_stop.bind(stop))
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(back)


## What lies in storage at this harbour. A click takes a slot of it aboard.
func _fill_store() -> void:
	var at: Dictionary = ship.stops[stop]
	var i: int = at["island"]
	var head: Control = _body.get_child(0).get_node("Head")
	_clear(head)
	var says := UiTheme.section(("For sale in " if at.has("market") else "Storage on ") + harbour_name(at))
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(says)
	head.add_child(UiTheme.spacer())
	var other := UiTheme.button("Change", func() -> void:
		choosing = "change"
		refresh())
	hud.card.on(other, func() -> Dictionary: return HoverCard.plain("Another harbour here", "The plan for this stop stays as it is."))
	head.add_child(other)
	if ship.stops.size() > 2:
		var off := UiTheme.button("Remove", func() -> void:
			game.fleet.remove_stop(ship, stop)
			refresh())
		hud.card.on(off, func() -> Dictionary: return HoverCard.plain("Remove this stop", "The ship no longer calls here, and the plan for it is gone."))
		head.add_child(off)
	var foot: Control = _body.get_child(0).get_node("Foot")
	_clear(foot)
	if at.has("market"):
		foot.add_child(_wanted(at))
	else:
		foot.add_child(UiTheme.small("Click a good to take %d more aboard." % Ship.SLOT))
	var goods := _goods()
	if goods.is_empty():
		_store.add_child(UiTheme.prose("Nothing is for sale." if at.has("market") else "The storage is empty.", 200.0))
	for g: String in goods:
		_store.add_child(_cell(g, i))


func _cell(g: String, i: int) -> Button:
	var planned: int = ship.plans[stop]["aboard"].get(g, 0)
	var ink: Color = UiTheme.ON_CHOSEN if planned else UiTheme.INK
	var b := UiTheme.button("", func() -> void:
		ship.set_aboard(stop, g, ship.plans[stop]["aboard"].get(g, 0) + Ship.SLOT)
		refresh())
	b.toggle_mode = true
	b.set_pressed_no_signal(planned > 0)
	b.custom_minimum_size = CELL
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := UiTheme.icon(g, 28)
	pic.position = Vector2(4, 8)
	b.add_child(pic)
	var count := UiTheme.label("", ink)
	count.position = Vector2(36, 3)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(count)
	var under := UiTheme.label("", ink, 11)
	under.position = Vector2(36, 22)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(under)
	_live.append(func() -> void:  # planned: how much goes aboard; otherwise what there will be more or less in a minute
		b.set_pressed_no_signal(planned > 0)
		var for_sale: Array = game.market.shown(ship.stops[stop])["sells"].get(g, [0, 0]) if is_instance_valid(ship) and _at_market() else []
		var have: float = for_sale[0] if for_sale else game.economy.isle(i).stock.get(g, 0.0)
		count.text = str(int(have))
		pic.modulate.a = 1.0 if planned or have >= 1.0 else 0.5
		if planned:
			under.text = "↑ %d" % planned
			return
		if for_sale:
			under.text = "%s g" % UiTheme.thousands(for_sale[1])
			under.add_theme_color_override("font_color", UiTheme.SOFT)
			return
		var net: float = _nets.get(g, 0.0)
		under.text = UiTheme.signed(net) if absf(net) >= 0.05 else ""
		under.add_theme_color_override("font_color", UiTheme.GOOD_INK if net > 0.0 else UiTheme.BAD_INK)
		count.add_theme_color_override("font_color", UiTheme.INK if have >= 1.0 else UiTheme.SOFT))
	hud.card.on(b, func() -> Dictionary:
		var c: Dictionary = hud.card.good(g)
		if is_instance_valid(ship) and _at_market():
			var row: Array = game.market.shown(ship.stops[stop])["sells"].get(g, [0, 0])
			return HoverCard.plain(Texts.good_name(g), "%d for sale, %s gold each. A fair price is %s. Click to buy %d %s." % [row[0], UiTheme.thousands(row[1]), UiTheme.thousands(game.market.fair(g)), Ship.SLOT, "more" if planned else "each time"])
		c["hint"] = "Click to take %d more aboard" % Ship.SLOT if planned else "Click to take %d aboard" % Ship.SLOT
		return c)
	return b


## What goes ashore, what goes aboard, and how full the hold is when the ship leaves.
func _fill_plan() -> void:
	var one: Dictionary = _cast[stop]
	var plan: Dictionary = ship.plans[stop]
	var head: Control = _body.get_child(1).get_node("Head")
	_clear(head)
	var market := _at_market()
	var first := UiTheme.section("Sell here" if market else "Unload here")
	first.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(first)
	if market:
		head.add_child(UiTheme.spacer())
		var sum := UiTheme.label("", UiTheme.INK, 13)
		sum.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(sum)
		hud.card.on(sum, func() -> Dictionary: return HoverCard.plain("One visit", "What a visit with this plan brings or costs at the prices of now. Last time: %s gold." % _gold(ship.earned)))
		_live.append(func() -> void:
			var gold := _visit_worth()
			sum.text = "A visit: %s gold" % _gold(gold) if not game.economy.sandbox else "Free in sandbox"
			sum.add_theme_color_override("font_color", UiTheme.GOOD_INK if gold > 0 else UiTheme.BAD_INK if gold < 0 else UiTheme.SOFT))
	for g: String in plan["ashore"]:
		_plan.add_child(_ashore_row(g, one))
	var rest: Array = one["arrive"].keys().filter(func(g: String) -> bool: return not plan["ashore"].has(g) and not plan["aboard"].has(g))
	if rest:
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 4)
		line.add_theme_constant_override("v_separation", 4)
		var says := UiTheme.small("Also aboard, click to unload:")
		says.custom_minimum_size.y = 32
		says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(says)
		for g: String in rest:
			var b := UiTheme.button(str(int(one["arrive"][g])), func() -> void:
				ship.set_ashore(stop, g, Ship.ALL)
				refresh())
			b.icon = Art.icon(g, 22)
			b.custom_minimum_size.y = 32
			hud.card.on(b, func() -> Dictionary: return HoverCard.plain(hud.nice(g), "It stays aboard here. Click to unload it at this harbour."))
			line.add_child(b)
		_plan.add_child(line)
	elif plan["ashore"].is_empty():
		_plan.add_child(UiTheme.prose("Nothing is aboard when the ship gets here. Load something at another harbour first, then choose here what comes off.", PLAN - 14.0, UiTheme.SOFT, 12))
	_plan.add_child(UiTheme.rule())
	_plan.add_child(UiTheme.section("Buy here" if market else "Load here"))
	if plan["aboard"].is_empty():
		_plan.add_child(UiTheme.prose("Click a good that is for sale." if market else "Click a good in storage.", PLAN - 14.0, UiTheme.SOFT, 12))
	for g: String in plan["aboard"]:
		_plan.add_child(_aboard_row(g, one))
	var foot: Control = _body.get_child(1).get_node("Foot")
	_clear(foot)
	var used := 0
	for g: String in one["leave"]:
		used += ceili(one["leave"][g] / float(Ship.SLOT) - 0.001)
	var over: bool = not one["short"].is_empty()
	foot.add_child(UiTheme.small("Hold when it leaves"))
	foot.add_child(UiTheme.meter(used / maxf(1.0, ship.slots()), UiTheme.BAD if over else UiTheme.METER, 80.0))
	foot.add_child(UiTheme.small("%d of %d slots" % [used, ship.slots()], UiTheme.BAD_INK if over else UiTheme.INK))


func _named(g: String) -> HBoxContainer:
	var line := UiTheme.row(4)
	line.custom_minimum_size.y = 30
	line.add_child(UiTheme.icon(g, 24))
	var l := _yielding(hud.nice(g), UiTheme.INK)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(l)
	hud.card.on(line, func() -> Dictionary: return hud.card.good(g))
	return line


## − number +
func _amount(line: Control, text: String, wide: float, color: Color, less: Callable, more: Callable, what: String) -> void:
	for sign_: String in ["−", "", "+"]:
		if sign_ == "":
			var l := UiTheme.label(text, color, 13)
			l.custom_minimum_size.x = wide
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(l)
			continue
		var b := UiTheme.button(sign_, func() -> void:
			(less if sign_ == "−" else more).call()
			refresh())
		b.custom_minimum_size = Vector2(26, 28)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("%d %s" % [STEP, "less" if sign_ == "−" else "more"], what))
		line.add_child(b)


func _drop(line: Control, act: Callable, what: String) -> void:
	var b := UiTheme.button("✕", func() -> void:
		act.call()
		refresh())
	b.custom_minimum_size = Vector2(26, 28)
	b.add_theme_font_size_override("font_size", 11)
	hud.card.on(b, func() -> Dictionary: return HoverCard.plain(what))
	line.add_child(b)


func _ashore_row(g: String, one: Dictionary) -> Control:
	var line := _named(g)
	var n: int = ship.plans[stop]["ashore"][g]
	var most := int(one["arrive"].get(g, 0.0))
	_amount(line, "all" if n == Ship.ALL else str(n), 34.0, UiTheme.INK, func() -> void:
		ship.set_ashore(stop, g, maxi(STEP, (most if n == Ship.ALL else n) - STEP))
	, func() -> void:
		ship.set_ashore(stop, g, Ship.ALL if n == Ship.ALL or n + STEP >= most else n + STEP)
	, "How much of it is unloaded here. What is left goes on to the next harbour.")
	if _at_market():
		_price_tag(line, g, one["off"].get(g, 0.0), false)
	_drop(line, func() -> void: ship.plans[stop]["ashore"].erase(g), "Don't unload it here")
	return line


func _aboard_row(g: String, one: Dictionary) -> Control:
	var line := _named(g)
	var plan: Dictionary = ship.plans[stop]
	var n: int = plan["aboard"][g]
	var keep: int = plan["keep"].get(g, 0)
	_amount(line, str(n), 28.0, UiTheme.BAD_INK if one["short"].has(g) else UiTheme.INK,
		func() -> void: ship.set_aboard(stop, g, n - STEP),
		func() -> void: ship.set_aboard(stop, g, n + STEP),
		"How much of it is loaded here, or less if there is less." if not one["short"].has(g) else "Only %d of it fits into the hold." % int(n - one["short"][g]))
	if _at_market():
		_price_tag(line, g, n, true)
		_drop(line, func() -> void: ship.set_aboard(stop, g, 0), "Don't buy it here")
		return line
	line.add_child(UiTheme.small("keep"))
	line.get_child(-1).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_amount(line, str(keep), 26.0, UiTheme.INK if keep else UiTheme.SOFT,
		func() -> void: ship.set_keep(stop, g, keep - STEP),
		func() -> void: ship.set_keep(stop, g, keep + STEP),
		"How much of it always stays on the island. The ship takes only what is over.")
	_drop(line, func() -> void: ship.set_aboard(stop, g, 0), "Don't load it here")
	return line


# --- places of others -------------------------------------------------------------------

static func _gold(n: int) -> String:
	return ("+" if n > 0 else "−" if n < 0 else "") + UiTheme.thousands(absi(n))


## What the plan for the stop shown brings there now, less what it costs.
func _visit_worth() -> int:
	if not is_instance_valid(ship) or not _at_market():
		return 0
	var at: Dictionary = ship.stops[stop]
	var sum := 0
	var one: Dictionary = _cast[stop]
	for g: String in one["off"]:
		sum += game.market.quote(at, g, one["off"][g], false)
	for g: String in ship.plans[stop]["aboard"]:
		sum -= game.market.quote(at, g, ship.plans[stop]["aboard"][g], true)
	return sum


## Behind a row of the plan: what so much of it brings or costs there, or that nobody wants it.
func _price_tag(line: Control, g: String, n: float, buying: bool) -> void:
	var l := UiTheme.label("", UiTheme.SOFT, 12)
	l.custom_minimum_size.x = 74
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(l)
	_live.append(func() -> void:
		if not is_instance_valid(ship) or not _at_market():
			return
		var known: bool = game.market.shown(ship.stops[stop])["sells" if buying else "buys"].has(g)
		var gold: int = game.market.quote(ship.stops[stop], g, n, buying)
		l.text = ("not sold" if buying else "not wanted") if not known else "" if game.economy.sandbox else _gold(-gold if buying else gold)
		l.add_theme_color_override("font_color", UiTheme.BAD_INK if not known else UiTheme.SOFT if buying else UiTheme.GOOD_INK))


## What a place buys, and for how much. A click plans it: loaded at the stop before, sold here.
func _wanted(at: Dictionary) -> Control:
	var col := UiTheme.column(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var why: String = game.market.shut(at)
	if why:
		col.add_child(UiTheme.small(why + ". Ships sail past until then.", UiTheme.BAD_INK))
	col.add_child(UiTheme.section("They buy"))
	var buys: Dictionary = game.market.shown(at)["buys"]
	if buys.is_empty():
		col.add_child(UiTheme.small("Nothing now."))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	for g: String in game.GOODS:
		if not buys.has(g):
			continue
		var b := UiTheme.button("%s g" % UiTheme.thousands(buys[g][1]), sell_here.bind(g))
		b.icon = Art.icon(g, 22)
		b.custom_minimum_size.y = 32
		if buys[g][0] < 1:
			b.modulate.a = 0.5
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(Texts.good_name(g), "They want %d and pay %s gold for the next one. A fair price is %s. Click to bring %d." % [buys[g][0], UiTheme.thousands(buys[g][1]), UiTheme.thousands(game.market.fair(g)), Ship.SLOT]))
		flow.add_child(b)
	col.add_child(flow)
	return col


## A slot more of a good for the stop shown: taken aboard at the last harbour of ours before it, unless it is aboard already.
func sell_here(g: String) -> void:
	var from := -1
	for k in range(1, ship.stops.size()):
		var j := posmod(stop - k, ship.stops.size())
		if _stands(j) and not ship.stops[j].has("market"):
			from = j
			break
	if from >= 0:
		ship.set_aboard(from, g, ship.plans[from]["aboard"].get(g, 0) + Ship.SLOT)
	ship.set_ashore(stop, g, Ship.ALL)
	refresh()


# --- the player's own market ----------------------------------------------------------------

## Every good with what is offered of it: sold above so much in storage, bought until there is so much, and the price.
func _offers() -> void:
	var list := UiTheme.column(3)
	_body.add_child(_rolling(list))
	if isle < 0:
		list.add_child(UiTheme.prose("You need a harbour first.", 400.0))
		return
	var board: Dictionary = game.market.board(isle)
	var stock: Dictionary = game.economy.isle(isle).stock
	var rank := func(g: String) -> int: return 0 if board.has(g) else 1 if stock.get(g, 0.0) >= 1.0 else 2
	for r in 3:
		var some: Array = game.GOODS.filter(func(g: String) -> bool: return rank.call(g) == r)
		if some:
			list.add_child(UiTheme.section(["On offer", "In storage", "All other goods"][r]))
		for g: String in some:
			list.add_child(_offer_row(g, stock))


func _offer_row(g: String, stock: Dictionary) -> Control:
	var m: RefCounted = game.market
	var o: Dictionary = m.offer(isle, g)
	var line := _named(g)
	var have := UiTheme.label("", UiTheme.SOFT, 13)
	have.custom_minimum_size.x = 40
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	have.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(have)
	_live.append(func() -> void: have.text = str(int(stock.get(g, 0.0))))
	for part: Array in [["above", "Sell", "over", o["above"] >= 0, -1, 50], ["until", "Buy", "up to", o["until"] > 0, 0, 40]]:
		var on: bool = part[3]
		var b := UiTheme.button(part[1], func() -> void:
			m.set_offer(isle, g, part[0], part[4] if on else part[5])
			refresh())
		b.toggle_mode = true
		b.set_pressed_no_signal(on)
		b.custom_minimum_size = Vector2(46, 28)
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(part[1], "Everything over this much in your storage is for sale." if part[0] == "above" else "You buy it from them until so much lies in your storage."))
		line.add_child(b)
		var box := UiTheme.row(4)
		box.custom_minimum_size.x = 132
		line.add_child(box)
		if on:
			box.add_child(UiTheme.small(part[2]))
			box.get_child(-1).size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_amount(box, str(o[part[0]]), 28.0, UiTheme.INK,
				func() -> void: m.set_offer(isle, g, part[0], maxi(0 if part[0] == "above" else STEP, o[part[0]] - STEP)),
				func() -> void: m.set_offer(isle, g, part[0], o[part[0]] + STEP),
				"So much always stays in your storage." if part[0] == "above" else "So much you want to have.")
	var price := UiTheme.row(4)
	price.custom_minimum_size.x = 118
	line.add_child(price)
	if board_has(g):
		_amount(price, "%s g" % UiTheme.thousands(roundi(m.fair(g) * o["price"] / 100.0)), 52.0, UiTheme.INK,
			func() -> void: m.set_offer(isle, g, "price", o["price"] - 10),
			func() -> void: m.set_offer(isle, g, "price", o["price"] + 10),
			"Your price for one, %d%% of the fair one of %s gold." % [o["price"], UiTheme.thousands(m.fair(g))])
	return line


func board_has(g: String) -> bool:
	return game.market.board(isle).has(g)

class_name StoragePanel
extends PanelContainer
## What the island in view has in storage, in three groups. Each good has a cell of its own: how much there is, how
## full its store is, and how much more or less there will be in a minute. Goods nobody can make or has yet stay away.
## With a ship of the player's at the quay it is also where ships are loaded: the ship's hold stands on top, a click on
## a good takes it aboard, a click on a slot of the hold brings it ashore. That starts by itself when the ship or the
## harbour it lies at is selected (tend); without a ship a click on a good takes the building that makes it.
## It sits in the bottom right corner, on the very edge where the bar leaves room beside it (_measure). Its button in the bottom bar (I) or a click on a warehouse or harbour opens it;
## the building menu makes room for it, and it makes room for a tool in hand.

const Sounds := preload("res://scripts/sounds.gd")
const COLUMNS := 5  # leaves room beside it for a good's card, even next to the panel of what is selected
const CELL := Vector2(94, 42)
const CALM := 5  # frames without other work before the closed panel is built anew
const SLIM := 84.0  # a cell of the slimmer one, that fits beside the bar
static var AMOUNTS := [5, 20, Ship.SLOT, 0] if Ship.SLOT > 20 else [5, Ship.SLOT, 0]  # what one click moves; 0: as much as there is and fits
const GROUPS := ["Residents' needs", "Building materials", "Workshop goods"]

var game: Node
var hud: Hud
var cells := {}  # good -> {button, count, net, bar}
var open := false
var ship: Ship = null   # the ship being loaded; null: the storage alone
var quay := {}          # the harbour it lies at
var amount := Ship.SLOT
var _followed := false  # opened by a click on a warehouse or a ship: closes again with it
var _depot := {}        # that warehouse
var _left: Ship = null  # the ship it was closed for by hand: it stays closed until something else is selected
var _kept := {}         # goods that had a cell since the loading began, so that none slips away under the mouse
var _dock := UiTheme.column(6)
var _dock_shown := []
var _room := UiTheme.small("")
var _list := UiTheme.column(5)
var _columns := COLUMNS
var _cell_wide := CELL.x
var _low := false  # it stands beside the bar, not over it
var _shown := []
var _led := {}
var _led_i := -1
var _led_frame := -1
var _led_gen := -1
var _goods := []
var _goods_key := []
var _prep_key := []  # island, buildings and unlocks the closed panel last built its cells for
var _next_key := []  # what it is to be built for
var _calm := 0       # frames without other work since then


func setup(g: Node, h: Hud) -> void:
	game = g
	hud = h
	visible = false
	anchor_left = 1
	anchor_right = 1
	anchor_top = 1
	anchor_bottom = 1
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_theme_stylebox_override("panel", UiTheme.panel(14, true))
	set_meta("card_side", SIDE_LEFT)
	var col := UiTheme.column(8)
	add_child(col)
	var head := UiTheme.row(10)
	head.add_child(UiTheme.title("Storage", 17))
	_room.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_room)
	var close := UiTheme.shut(shut)
	hud.card.on(close, func() -> Dictionary: return Hud.HoverCard.plain("Close", "", "I"))
	head.add_child(close)
	col.add_child(head)
	col.add_child(_dock)
	col.add_child(_list)
	for good: String in game.GOODS:  # warm the pictures so the first open does not hitch
		Art.icon(good, 28)
	hud.panel.resized.connect(_seat)
	resized.connect(_seat)
	visibility_changed.connect(func() -> void:
		if visible:
			refresh())


## Builds the cells while the panel is closed, so a harbour click only fills in the numbers.
func _process(_dt: float) -> void:
	if game == null or game.economy == null or open:
		return
	var key := [game.current_island(), game.world.gen, game.economy.reached, game.economy.reached_east, game.economy.sandbox]
	if key != _prep_key or cells.is_empty():
		_calm = _calm + 1 if key == _next_key and not game.is_busy() else 0
		_next_key = key
		if _calm >= CALM or cells.is_empty():  # nobody sees it yet: not in the frame of a building or of a jump to another island
			_prep_key = key
			refresh()
	game.fleet.quays()


func toggle() -> void:
	if visible:
		shut()
		return
	_left = null
	_set_open(true)
	if game.tool:
		game.set_tool("")
	tend()


func shut() -> void:
	if open:
		_left = game.fleet.selected_ship
		_set_open(false)


## Back to loading the selected ship after it was closed by hand. What keeps the storage shut makes room.
func load_again() -> void:
	_left = null
	if hud.production.visible:
		hud.production.toggle()
	if hud.trade.visible:
		hud.trade.toggle()
	if game.tool:
		game.set_tool("")
	tend()


## A new Hud: the same things open as in the old one.
func take_over(old: StoragePanel) -> void:
	open = old.open
	amount = old.amount
	_followed = old._followed
	_depot = old._depot
	_left = old._left
	ship = old.ship
	quay = old.quay


## The selection changed: a warehouse or harbour of the player's opens the storage, and so does a ship at the quay;
## anything else closes it again.
func follow(b: Dictionary) -> void:
	_left = null
	_depot = b if not b.is_empty() and game.world.types[b["type"]].has("carriers") and game.world.is_mine(b["island"]) else {}
	if _depot:
		if not open:
			_set_open(true)
			_followed = true
	elif _followed and not game.fleet.moored(game.fleet.selected_ship):
		_set_open(false)
	tend()


## Which ship is loaded here, if any: the selected one once it lies at a quay of yours, or else one that lies at the
## selected harbour. Asked every second, as ships come and go.
func tend() -> void:
	if not is_instance_valid(ship):
		ship = null
	var s: Variant = game.fleet.selected_ship
	var next: Ship = null
	if game.fleet.moored(s):
		if s != _left:
			next = s
			if not open and game.tool == "" and not hud.big_open():
				_set_open(true)
				_followed = true
	else:
		_left = null
		if not is_instance_valid(s) and open:
			var there: Array = _moored_here(_depot.get("island", game.current_island()))
			if ship in there:
				next = ship
			elif there and _depot.get("type") == "warehouse":
				next = there[0]
	if not open:
		next = null
	if next == ship:
		return
	_take(next)
	if ship == null and _followed and _depot.is_empty():
		_set_open(false)


func _take(s: Ship) -> void:
	ship = s
	quay = game.fleet.harbour_at(s) if s else {}
	_kept.clear()
	if visible:
		refresh()
	hud.panel.refresh()


## A ship picked at the quay: with a ship selected that one is selected instead, so that its panel fits.
func _pick(s: Ship) -> void:
	if is_instance_valid(game.fleet.selected_ship):
		game.fleet.selected_ship = s
		game._selection_changed()
	else:
		_take(s)


func island() -> int:
	return quay["island"] if ship else game.current_island()


func _moored_here(i: int) -> Array:
	return game.fleet.ships.filter(func(s: Ship) -> bool: return game.fleet.moored(s) and game.fleet.harbour_at(s)["island"] == i)


## The click that opens storage works out the nets once, unless this frame already has them.
func _ready_nets() -> void:
	var i := island()
	var frame := Engine.get_process_frames()
	if _led_i == i and _led_gen == game.world.gen and not _led.is_empty() and _led_frame == frame:
		return
	_led = ProductionScreen.ledger(game.economy, game.world, i)
	_led_i = i
	_led_gen = game.world.gen
	_led_frame = frame


func _set_open(on: bool) -> void:
	if on:
		_ready_nets()
	open = on
	_followed = false
	if not on:
		ship = null
		quay = {}
	if on:
		hud.production.visible = false
		hud.trade.visible = false
	hud.bar._mark()
	hud.panel.refresh()  # a ship's hold is shown here or there


## Into the corner above the bar, or left of the panel of what is selected where that one reaches down to it.
func _seat() -> void:
	_measure()
	var foot := Hud.GAP if _low else hud.bar.foot() + 8.0
	var side := hud.panel
	var beside := side.visible and side.position.y + side.size.y > get_viewport_rect().size.y - foot - size.y - 8.0
	if beside:  # there the bar is in the way
		foot = hud.bar.foot() + 8.0
	offset_right = -Hud.GAP - (side.size.x + 8.0 if beside else 0.0)
	offset_left = offset_right
	offset_bottom = -foot
	offset_top = offset_bottom


## Beside the bar down to the edge of the screen (user, 2026-12-23: "the map and storage are not fully at the bottom")
## with four columns, where the bar leaves that much room; else over the bar with five.
func _measure() -> void:
	var bar: Control = hud.bar.row
	var room := hud.play.size.x - bar.position.x - bar.size.x - Hud.GAP - 8.0
	var rim := get_theme_stylebox("panel").get_minimum_size().x
	var wide := floorf((room - rim - 4.0 * (COLUMNS - 2)) / (COLUMNS - 1))
	_low = wide >= SLIM and (not _dock.visible or _dock.get_combined_minimum_size().x + rim <= room)  # a hold is wider than four columns
	var columns := COLUMNS - 1 if _low else COLUMNS
	var cell := minf(wide, CELL.x) if _low else CELL.x
	if columns == _columns and cell == _cell_wide:
		return
	_columns = columns
	_cell_wide = cell
	_shown = []
	refresh()
	reset_size.call_deferred()


## The goods an island shows, by group: what it has, makes or uses, and what its people could make by now.
static func goods_of(w: World, e: Economy, i: int, all: Array, ledger: Dictionary) -> Array:
	var east := w.region(i) == "east"
	var needs := {}
	for t in e.tiers:
		if (t > 10) == east:
			needs.merge(e.tiers[t]["needs"])
	var building := BottomBar.materials(w, w.region(i), all)
	var out := [[], [], []]
	for g: String in all:
		var maker := BottomBar.maker_of(w, w.region(i), g)
		if ledger.has(g) or (maker and e.lock_problem(maker, w.region(i)).is_empty()):
			out[1 if g in building else 0 if needs.has(g) else 2].append(g)
	return out


func refresh() -> void:
	var e: Economy = game.economy
	if ship and not is_instance_valid(ship):  # sunk since
		ship = null
	var i := island()
	_ready_nets()
	var ledger := _led
	var keys := ledger.keys()
	keys.sort()
	var goods_key := [i, e.reached, e.reached_east, e.sandbox, keys]
	if goods_key != _goods_key:
		_goods_key = goods_key
		_goods = goods_of(game.world, e, i, game.GOODS, ledger)
	var groups: Array = _goods
	if ship:  # only what can go aboard
		for g: String in game.GOODS:
			if e.isle(i).stock.get(g, 0.0) >= 1.0 or ship.cargo.has(g):
				_kept[g] = true
		groups = [game.GOODS.filter(func(g: String) -> bool: return _kept.has(g))]
	_lay_dock(i)
	if groups != _shown:  # one list while loading, three groups otherwise
		_shown = groups
		_fill()
	var cap := e.capacity(i)
	var room := "%s  ·  room for %d of each" % [game.world.islands[i]["name"], cap]
	if _room.text != room:
		_room.text = room
	for g in cells:
		var c: Dictionary = cells[g]
		var have: float = e.isle(i).stock.get(g, 0.0)
		var net: float = ledger.get(g, {}).get("net", 0.0)
		var full := have >= cap
		var count_text := str(int(have))
		if c["count"].text != count_text:
			c["count"].text = count_text
		var ink: Color = UiTheme.INK if have >= 1.0 else UiTheme.BAD_INK if net < -0.005 else UiTheme.SOFT
		if c.get("ink") != ink:
			c["ink"] = ink
			c["count"].add_theme_color_override("font_color", ink)
		var net_text := "" if ship else "full" if full else UiTheme.signed(net) if absf(net) >= 0.05 else ""
		if c["net"].text != net_text:
			c["net"].text = net_text
		var net_ink: Color = UiTheme.INK if full else UiTheme.GOOD_INK if net > 0.0 else UiTheme.BAD_INK
		if c.get("net_ink") != net_ink:
			c["net_ink"] = net_ink
			c["net"].add_theme_color_override("font_color", net_ink)
		var fill := have / maxf(1.0, cap)
		if c["bar"].value != fill:
			c["bar"].value = fill
		var fade := 0.5 if ship and (have < 1.0 or ship.room(g) < 1.0) else 1.0
		if c["button"].modulate.a != fade:
			c["button"].modulate.a = fade
	_seat.call_deferred()


# --- the ship at the quay ----------------------------------------------------------

## The ship on top: its hold, and what a click moves. With several at the quay they stand side by side to pick from.
func _lay_dock(i: int) -> void:
	var there: Array = _moored_here(i)
	var now := [ship, there, amount, ship.cargo.duplicate() if ship else {}, ship.troops.size() if ship else 0]
	if now == _dock_shown:
		return
	_dock_shown = now
	_dock.visible = not there.is_empty()
	for c in _dock.get_children():
		_dock.remove_child(c)
		c.queue_free()
	if there.is_empty():
		return
	var names := HFlowContainer.new()
	names.add_theme_constant_override("h_separation", 4)
	names.add_theme_constant_override("v_separation", 4)
	if ship == null or there.size() > 1:
		for s: Ship in there:
			var b := UiTheme.button(s.title, _pick.bind(s))
			b.icon = Art.icon("ship_" + s.kind, 24)
			b.add_theme_constant_override("icon_max_width", 24)
			b.toggle_mode = true
			b.set_pressed_no_signal(s == ship)
			hud.card.on(b, func() -> Dictionary: return Hud.HoverCard.plain(s.title, "%s at the quay, %d of %d slots taken. Click to load and unload." % [s.stats()["name"], s.used_slots(), s.slots()]))
			names.add_child(b)
	if ship == null:
		_dock.add_child(names)
		return
	var col := UiTheme.column(6)
	_dock.add_child(UiTheme.well(col))
	if there.size() > 1:
		col.add_child(names)
	else:
		names.free()
	var head := UiTheme.row(6)
	if there.size() == 1:
		head.add_child(UiTheme.icon("ship_" + ship.kind, 26))
		head.add_child(UiTheme.title(ship.title, 15))
	head.add_child(UiTheme.spacer())
	var says := UiTheme.small("a click moves")
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(says)
	for n: int in AMOUNTS:
		var b := UiTheme.button(str(n) if n else "All", func() -> void:
			amount = n
			refresh())
		b.toggle_mode = true
		b.set_pressed_no_signal(n == amount)
		b.custom_minimum_size = Vector2(36, 28)
		hud.card.on(b, func() -> Dictionary: return Hud.HoverCard.plain("%d at a time" % n if n else "All at once", "" if n else "As much as there is and as there is room for."))
		head.add_child(b)
	col.add_child(head)
	var line := UiTheme.row(4)
	var hold := hold_slots(hud, ship, 6 if ship.slots() > 3 else 3, 50.0 if ship.slots() > 3 else 92.0, ashore)
	line.add_child(hold)
	line.add_child(UiTheme.spacer())
	var all := UiTheme.button("Unload all", func() -> void:
		for g: String in ship.cargo.keys():
			ashore(g, true))
	all.disabled = ship.cargo.is_empty()
	all.custom_minimum_size.y = 38
	hud.card.on(all, func() -> Dictionary: return Hud.HoverCard.plain("Unload all", "Everything in the hold goes into storage, as far as there is room."))
	line.add_child(all)
	col.add_child(line)


## A hold as slots: goods, soldiers, and what is still empty. `act` is called with the good of the slot clicked; without
## it the slots are only there to look at. The ship's panel shows them too.
static func hold_slots(h: Hud, s: Ship, columns: int, wide: float, act := Callable()) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for g: String in s.cargo:
		var rest: float = s.cargo[g]
		while rest > 0.001:
			var n := minf(rest, Ship.SLOT)
			rest -= n
			grid.add_child(_slot(h, Art.icon(g, 24), str(int(n)), wide, act.bind(g) if act.is_valid() else Callable(), func() -> Dictionary:
				var c: Dictionary = h.card.good(g)
				if act.is_valid():
					c["hint"] = "Click to unload"
				return c))
	for q: Squad in s.troops:
		grid.add_child(_slot(h, Art.icon("squad_" + q.kind, 24), str(q.alive()), wide, Callable(), func() -> Dictionary: return Hud.HoverCard.plain(q.title, "%d men aboard. They take up %s." % [q.alive(), "a slot" if Squad.room(q.kind) == 1 else "%d slots" % Squad.room(q.kind)])))
	for k in s.slots() - s.used_slots():
		grid.add_child(_slot(h, null, "", wide, Callable(), func() -> Dictionary: return Hud.HoverCard.plain("Empty slot", "Room for %d of one good, or a squad." % Ship.SLOT)))
	return grid


static func _slot(h: Hud, pic: Texture2D, text: String, wide: float, act: Callable, says: Callable) -> Button:
	var b := UiTheme.button("", act)
	b.custom_minimum_size = Vector2(wide, 38)
	if not act.is_valid():  # to look at, not a button that is off
		b.disabled = true
		b.add_theme_stylebox_override("disabled", UiTheme.box(UiTheme.WELL if pic else UiTheme.veil(0.035), UiTheme.ROUND_IN, 5, Color(UiTheme.FRAME, 0.0 if pic else 0.25)))
	if pic:
		var r := UiTheme.row(4)
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(UiTheme.picture(pic, Vector2(24, 24)))
		var l := UiTheme.label(text, UiTheme.INK, 13)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(l)
		b.add_child(r)
	h.card.on(b, says)
	return b


func aboard(g: String) -> void:
	if game.economy.hand_load(ship, quay["island"], g, amount if amount else INF) > 0.0:
		Sounds.ui("load")
		_moved()
	elif ship.room(g) < 1.0:
		_moved("The %s is full" % ship.title)


func ashore(g: String, all := false) -> void:
	var i: int = quay["island"]
	if game.economy.hand_unload(ship, i, g, amount if amount and not all else INF) > 0.0:
		Sounds.ui("load")
		_moved()
	else:
		_moved("No room for more %s on %s" % [hud.nice(g).to_lower(), game.world.islands[i]["name"]])


func _moved(news := "") -> void:
	game.message = news
	hud.update_info()
	hud.update_stats()
	hud.update_details()


# --- the goods -----------------------------------------------------------------------

func _fill() -> void:
	cells.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for k in _shown.size():
		if _shown[k].is_empty():
			continue
		if ship == null:
			_list.add_child(UiTheme.section(GROUPS[k]))
		var grid := GridContainer.new()
		grid.columns = _columns
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		_list.add_child(grid)
		for g: String in _shown[k]:
			grid.add_child(_cell(g))


func _cell(g: String) -> Button:
	var b := UiTheme.button("")
	b.custom_minimum_size = Vector2(_cell_wide, CELL.y)
	var pic := UiTheme.icon(g, 28)
	pic.position = Vector2(5, 4)
	b.add_child(pic)
	var count := UiTheme.label("")
	count.position = Vector2(38 if _cell_wide >= CELL.x else 35, 7)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(count)
	var net := UiTheme.label("", UiTheme.SOFT, 11)
	net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	net.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	net.offset_top = 9
	net.offset_right = -6 if _cell_wide >= CELL.x else -4
	net.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(net)
	var bar := UiTheme.meter(0.0, UiTheme.METER)
	bar.custom_minimum_size = Vector2(_cell_wide - 14, 3)
	bar.size = bar.custom_minimum_size
	bar.position = Vector2(7, CELL.y - 7)
	b.add_child(bar)
	b.pressed.connect(func() -> void:
		var id := BottomBar.maker_of(game.world, game.world.region(island()), g)
		if ship:
			aboard(g)
		elif id:
			game.set_tool(id))
	hud.card.on(b, func() -> Dictionary:
		if ship == null:
			return hud.card.good(g, true)
		var c: Dictionary = hud.card.good(g)
		c["hint"] = "Click to load" if ship.room(g) >= 1.0 else "The ship has no room for it"
		return c)
	cells[g] = {"button": b, "count": count, "net": net, "bar": bar}
	return b

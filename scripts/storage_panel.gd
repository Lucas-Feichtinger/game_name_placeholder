class_name StoragePanel
extends PanelContainer
## What the island in view has in storage, in three groups. Each good has a cell of its own: how much there is, how
## full its store is, and how much more or less there will be in a minute. Goods nobody can make or has yet stay away.
## Trading will hang on these cells: `cells` finds a good's.
## It sits in the bottom right corner. Its button in the bottom bar (I) or a click on a warehouse or harbour opens it;
## the building menu makes room for it, and it makes room for a tool in hand.

const COLUMNS := 5  # leaves room beside it for a good's card, even next to the panel of what is selected
const CELL := Vector2(94, 42)
const GROUPS := ["Residents' needs", "Building materials", "Workshop goods"]

var game: Node
var hud: Hud
var cells := {}  # good -> {button, count, net, bar}
var open := false
var _followed := false  # opened by a click on a warehouse: closes again with it
var _room := UiTheme.small("")
var _list := UiTheme.column(5)
var _shown := []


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
	col.add_child(_list)
	visibility_changed.connect(func() -> void:
		if visible:
			refresh())


func toggle() -> void:
	_set_open(not visible)
	if open and game.tool:
		game.set_tool("")


func shut() -> void:
	if open:
		_set_open(false)


## The selection changed: a warehouse or harbour of the player's opens the storage, anything else closes it again.
func follow(b: Dictionary) -> void:
	if not b.is_empty() and game.world.types[b["type"]].has("carriers") and game.world.is_mine(b["island"]):
		if not open:
			_set_open(true)
			_followed = true
	elif _followed:
		_set_open(false)


func _set_open(on: bool) -> void:
	open = on
	_followed = false
	if on:
		hud.production.visible = false
	hud.bar._mark()


## Into the corner above the bar, or left of the panel of what is selected where that one reaches down to it.
func _seat() -> void:
	var foot := hud.bar.foot() + 8.0
	var side := hud.panel
	var beside := side.visible and side.position.y + side.size.y > get_viewport_rect().size.y - foot - size.y - 8.0
	offset_right = -Hud.GAP - (side.size.x + 8.0 if beside else 0.0)
	offset_left = offset_right
	offset_bottom = -foot
	offset_top = offset_bottom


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
		if ledger.has(g) or (maker and e.lock_problem(maker).is_empty()):
			out[1 if g in building else 0 if needs.has(g) else 2].append(g)
	return out


func refresh() -> void:
	var e: Economy = game.economy
	var i: int = game.current_island()
	var ledger := ProductionScreen.ledger(e, game.world, i)
	var groups := goods_of(game.world, e, i, game.GOODS, ledger)
	if groups != _shown:
		_shown = groups
		_fill()
	var cap := e.capacity(i)
	_room.text = "%s  ·  room for %d of each" % [game.world.islands[i]["name"], cap]
	for g in cells:
		var c: Dictionary = cells[g]
		var have: float = e.isle(i).stock.get(g, 0.0)
		var net: float = ledger.get(g, {}).get("net", 0.0)
		var full := have >= cap
		c["count"].text = str(int(have))
		c["count"].add_theme_color_override("font_color", UiTheme.INK if have >= 1.0 else UiTheme.BAD_INK if net < -0.005 else UiTheme.SOFT)
		c["net"].text = "full" if full else UiTheme.signed(net) if absf(net) >= 0.05 else ""
		c["net"].add_theme_color_override("font_color", UiTheme.INK if full else UiTheme.GOOD_INK if net > 0.0 else UiTheme.BAD_INK)
		c["bar"].value = have / maxf(1.0, cap)
	_seat.call_deferred()


func _fill() -> void:
	cells.clear()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for k in GROUPS.size():
		if _shown[k].is_empty():
			continue
		_list.add_child(UiTheme.section(GROUPS[k]))
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		_list.add_child(grid)
		for g: String in _shown[k]:
			grid.add_child(_cell(g))


func _cell(g: String) -> Button:
	var b := UiTheme.button("")
	b.custom_minimum_size = CELL
	var pic := UiTheme.icon(g, 28)
	pic.position = Vector2(5, 4)
	b.add_child(pic)
	var count := UiTheme.label("")
	count.position = Vector2(38, 7)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(count)
	var net := UiTheme.label("", UiTheme.SOFT, 11)
	net.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	net.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	net.offset_top = 9
	net.offset_right = -6
	net.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(net)
	var bar := UiTheme.meter(0.0, UiTheme.METER)
	bar.custom_minimum_size = Vector2(CELL.x - 14, 3)
	bar.size = bar.custom_minimum_size
	bar.position = Vector2(7, CELL.y - 7)
	b.add_child(bar)
	hud.bar.make_good_button(g, b)
	cells[g] = {"button": b, "count": count, "net": net, "bar": bar}
	return b

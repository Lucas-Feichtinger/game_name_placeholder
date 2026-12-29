class_name ProductionScreen
extends PanelContainer
## The production ledger of the island in view (P). Per good: what its workshops produce per minute at the speed
## they work right now (staffing, fields or forest, the gods' favour), what the houses and other workshops
## consume, how many workshops make it, and the net. Rates come from the buildings, so they hold steady.

const COLS := [["Good", 186], ["Made", 100], ["Used", 100], ["Change", 100], ["Workshops", 150], ["In storage", 90]]  # the first three numbers: a minute
const REFRESH := 1.0
const ALL := 0         # the groups to pick from: all goods, a tier (1 to 5), or the building materials
const MATERIALS := -1
const SPARE := 5.0     # stock over this helps the workshops that need it along ...
const LASTS := 5.0     # ... as if it were used up over so many minutes, so that the numbers sink slowly while it runs out

var game: Node
var hud: Hud
var _title := UiTheme.title("", 20)
var picked := ALL
var _tabs := UiTheme.row(4)
var _tab_of := {}  # group -> its button
var _rows := UiTheme.column(2)
var _foot := UiTheme.row(26)
var _wait := 0.0
var _next := {}    # good -> index of the producer the last click went to
var _shown := []   # the island, the group and the goods that have a row now, by heading ...
var _cells := {}   # ... good -> [its button, its labels]
var _makers := {}  # good -> the workshops that make it


func setup(g: Node, h: Hud) -> void:
	game = g
	hud = h
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(800, 520)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	add_theme_stylebox_override("panel", UiTheme.panel(18, true))
	set_meta("card_side", SIDE_RIGHT)
	mouse_force_pass_scroll_events = false
	var col := UiTheme.column(8)
	add_child(col)

	var head := UiTheme.row(12)
	head.add_child(_title)
	var sub := UiTheme.small("a minute, at the speed the workshops have now")
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	var close := UiTheme.shut(toggle)
	hud.card.on(close, func() -> Dictionary: return Hud.HoverCard.plain("Close", "", "P"))
	head.add_child(close)
	col.add_child(head)
	col.add_child(_tabs)

	var labels := UiTheme.row(0)
	for k in COLS.size():
		var l := UiTheme.section(COLS[k][0])
		l.custom_minimum_size.x = COLS[k][1]
		if k:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		labels.add_child(l)
	col.add_child(labels)
	col.add_child(UiTheme.rule())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 320
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	col.add_child(scroll)
	col.add_child(UiTheme.rule())
	col.add_child(_foot)
	for good: String in game.GOODS:  # warm the pictures so the first open does not hitch
		Art.icon(good, 24)
		Art.icon(good, 18)


func toggle() -> void:
	visible = not visible
	if visible:
		hud.store_panel.shut()  # the ledger already lists the stock
		hud.trade.visible = false
		refresh(true)  # rows stay; only the numbers move when the same goods are listed
	hud.bar._mark()


func _process(dt: float) -> void:
	_wait -= dt
	if visible and _wait <= 0.0:
		_wait = REFRESH
		refresh()


## The numbers for every good on island i (also used by the tests): good -> {made, houses, work, makers,
## stalled, waiting, lacks, group, net, stock, short}. made, houses and work are per minute. made is what the workshops get
## the ingredients for (user, 2026-12-23: "if a production like bread fails at flour, dont show a total + to bread"), work
## what they would use at their full speed: so the good that is really missing has the minus. lacks: what holds them back.
static func ledger(e: Economy, w: World, i: int) -> Dictionary:
	var s: Economy.Isle = e.isle(i)
	var out := {}
	var row := func(g: String) -> Dictionary:
		return out.get_or_add(g, {"made": 0.0, "houses": 0.0, "work": 0.0, "makers": [], "stalled": 0, "waiting": 0, "lacks": "", "group": 2})
	var lines := {}  # good -> [[how much a minute, of what, whether it gets to the stores], ...], one for each workshop
	for g in s.stock:
		if s.stock[g] >= 0.5:
			row.call(g)
	for b in w.buildings:
		if b["island"] != i:
			continue
		var def: Dictionary = w.types[b["type"]]
		if w.is_house(b["type"]):
			var td: Dictionary = e.tiers[b.get("tier", 1)]
			for g in td["needs"]:
				if not td["needs"][g].get("service", false):
					var r: Dictionary = row.call(g)
					r["houses"] += td["needs"][g]["per_min"]  # per house, however many live in it
					r["group"] = 0
		elif def.has("produce"):
			var p: Dictionary = def["produce"]
			var per_min: float = 60.0 / p["cycle"] * e.speed(b)
			var stalled: bool = b.get("status", "Working") != "Working" and b.get("status", "") != "Starting"
			var status: String = b.get("status", "")
			var waits: bool = p.get("in", {}).keys().any(func(g: String) -> bool: return status == "Waiting for " + g)
			for g in p["out"]:
				var r: Dictionary = row.call(g)
				lines.get_or_add(g, []).append([p["out"][g] * per_min, p.get("in", {}).keys(), not status.begins_with("No harbour")])
				r["makers"].append(b)
				r["stalled"] += 1 if stalled else 0
				r["waiting"] += 1 if waits else 0
			for g in p.get("in", {}):
				row.call(g)["work"] += p["in"][g] * per_min
	var fed := {}
	for g in lines:
		_feed(g, out, lines, s.stock, fed)
	for g in Hud.BASICS:
		if out.has(g) and out[g]["group"] == 2:
			out[g]["group"] = 1
	for g in out:
		var r: Dictionary = out[g]
		r["net"] = r["made"] - r["houses"] - r["work"]
		r["stock"] = s.stock.get(g, 0.0)
		r["short"] = r["net"] < -0.005
	return out


## Works out what is made of a good with the ingredients there are, those first. Gives how much of it reaches the stores.
static func _feed(g: String, out: Dictionary, lines: Dictionary, stock: Dictionary, fed: Dictionary) -> float:
	if fed.has(g) or not lines.has(g):
		return fed.get(g, 0.0)
	fed[g] = 0.0
	var least := 0.999
	for line: Array in lines[g]:
		var share := 1.0
		for need: String in line[1]:
			var used: float = out[need]["houses"] + out[need]["work"]
			var comes := _feed(need, out, lines, stock, fed) + maxf(0.0, stock.get(need, 0.0) - SPARE) / LASTS
			var part := clampf(comes / used, 0.0, 1.0) if used > 0.0 else 1.0
			share = minf(share, part)
			if part < least:
				least = part
				out[g]["lacks"] = need
		out[g]["made"] += line[0] * share
		if line[2]:
			fed[g] += line[0] * share
	return fed[g]


## What a group lists: [the goods themselves, everything that goes into making them]. For a tier those its people
## want, for MATERIALS what buildings are built with.
static func goods_of(e: Economy, w: World, region: String, group: int, all: Array) -> Array:
	var main := []
	if group == MATERIALS:
		main = BottomBar.materials(w, region, all)
	else:
		var needs: Dictionary = e.tiers[group + (10 if region == "east" else 0)]["needs"]
		main = needs.keys().filter(func(g: String) -> bool: return not needs[g].get("service", false))
	var parts := []
	var open := main.duplicate()
	while open:
		var maker := BottomBar.maker_of(w, region, open.pop_front())
		for g: String in w.types[maker]["produce"].get("in", {}) if maker else {}:
			if g not in main and g not in parts:
				parts.append(g)
				open.append(g)
	return [main, parts]


func pick(group: int) -> void:
	picked = group
	_rows.get_parent().scroll_vertical = 0
	refresh()


## All, the tiers of the region that live here by now, and the building materials.
func _fill_tabs() -> void:
	var east: bool = hud.bar.region() == "east"
	var groups := [ALL] + range(1, hud.bar.shown_tiers() + 1) + [MATERIALS]
	if picked not in groups:
		picked = ALL
	if _tabs.get_meta("made", []) != [east, groups]:
		_tabs.set_meta("made", [east, groups])
		_tab_of.clear()
		for c in _tabs.get_children():
			_tabs.remove_child(c)
			c.queue_free()
		for group: int in groups:
			var b := UiTheme.button({ALL: "All", MATERIALS: "Materials"}.get(group, BottomBar.NUMERALS[maxi(group, 0)]), pick.bind(group))
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(44, 30)
			if group > 0:
				hud.card.on(b, func() -> Dictionary: return hud.card.people(group + (10 if east else 0)))
			_tabs.add_child(b)
			_tab_of[group] = b
	for group: int in _tab_of:
		_tab_of[group].set_pressed_no_signal(group == picked)


## `anew`: just opened, so the rows may also change places.
func refresh(anew := false) -> void:
	_fill_tabs()
	var e: Economy = game.economy
	var i: int = game.current_island()
	var s: Economy.Isle = e.isle(i)
	_title.text = "Production on " + game.world.islands[i]["name"]
	var data := ledger(e, game.world, i)
	var sections := []  # [heading, goods]
	if picked == ALL:
		for group in 3:
			var goods := data.keys().filter(func(g: String) -> bool: return data[g]["group"] == group)
			goods.sort_custom(func(a: String, b: String) -> bool:  # shortfalls first, then by name
				return data[a]["short"] if data[a]["short"] != data[b]["short"] else a < b)
			sections.append([StoragePanel.GROUPS[group], goods])
	else:  # every good of the group, also those nobody makes yet
		var goods := goods_of(e, game.world, game.world.region(i), picked, game.GOODS)
		sections = [["Building materials" if picked == MATERIALS else "What they need", goods[0]], ["What goes into it", goods[1]]]
		var listed := {}
		for g: String in goods[0] + goods[1]:
			listed[g] = data.get(g, {"made": 0.0, "houses": 0.0, "work": 0.0, "makers": [], "stalled": 0, "waiting": 0, "lacks": "", "net": 0.0, "stock": 0.0, "short": false})
		data = listed
	var lists := sections.map(func(part: Array) -> Array: return part[1])
	if _same_list(i, lists, anew):  # the same goods: only the numbers move, so nothing jumps under the mouse
		for g in data:
			_set_row(g, data[g])
	else:
		_shown = [i, picked, lists]
		_cells.clear()
		for c in _rows.get_children():
			_rows.remove_child(c)
			c.queue_free()
		for part: Array in sections:
			if part[1].is_empty():
				continue
			var head := UiTheme.section(part[0])
			head.custom_minimum_size.y = 26
			head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_rows.add_child(head)
			for g: String in part[1]:
				_rows.add_child(_row(g, data[g]))
				_set_row(g, data[g])
	_fill_foot(s, e)


## Whether the rows already show this island and group with the same goods under the same headings. While the ledger is
## open their order doesn't count, so that no row jumps when a good runs short.
func _same_list(i: int, lists: Array, in_order: bool) -> bool:
	if _shown.size() != 3 or _shown[0] != i or _shown[1] != picked or _shown[2].size() != lists.size():
		return false
	if in_order:
		return _shown[2] == lists
	for k in lists.size():
		var had: Array = _shown[2][k]
		if had.size() != lists[k].size() or not lists[k].all(func(g: String) -> bool: return g in had):
			return false
	return true


## Taxes, upkeep and the island's gold a minute: built once, then only the numbers move.
func _fill_foot(s: Economy.Isle, e: Economy) -> void:
	var net := s.tax - s.upkeep
	var facts := [["gold", s.tax, "taxes", 1 if s.tax > 0.0 else 0], ["", -s.upkeep, "upkeep", 0], ["", net, "gold a minute from this island", 1 if net >= 0.0 else -1]]
	if not _foot.has_meta("sandbox") or _foot.get_meta("sandbox") != e.sandbox:
		_foot.set_meta("sandbox", e.sandbox)
		for c in _foot.get_children():
			_foot.remove_child(c)
			c.queue_free()
		for f: Array in facts:
			_foot.add_child(UiTheme.fact(f[0], UiTheme.signed(f[1], 0), f[2], f[3]))
		if e.sandbox:
			_foot.add_child(UiTheme.small("No upkeep in sandbox"))
		return
	for k in facts.size():
		var row: HBoxContainer = _foot.get_child(k)
		var lab: Label = row.get_child(1 if facts[k][0] else 0)
		lab.text = UiTheme.signed(facts[k][1], 0)
		lab.add_theme_color_override("font_color", [UiTheme.BAD_INK, UiTheme.INK, UiTheme.GOOD_INK][facts[k][3] + 1])


## A good's row is a button: a click visits the next workshop making it.
func _row(g: String, r: Dictionary) -> Button:
	var b := UiTheme.button("")
	b.custom_minimum_size.y = 30
	b.pressed.connect(func() -> void:
		var makers: Array = _makers.get(g, [])
		if makers:
			_next[g] = (_next.get(g, -1) + 1) % makers.size()
			toggle()
			game.focus_on(makers[_next[g]]))
	hud.card.on(b, func() -> Dictionary: return hud.card.good(g))
	var line := UiTheme.row(0)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	var name_ := UiTheme.row(8)
	name_.custom_minimum_size.x = COLS[0][1]
	name_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_.add_child(gap)
	name_.add_child(UiTheme.icon(g, 24))
	name_.add_child(UiTheme.label(hud.nice(g)))
	line.add_child(name_)
	var cells := []
	for k in range(1, COLS.size()):
		var l := UiTheme.label("", UiTheme.INK, 13)
		l.custom_minimum_size.x = COLS[k][1]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_FILL
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(l)
		cells.append(l)
	var sign_ := UiTheme.icon("warn", 18)  # over the workshops' number when one of them has a problem
	sign_.name = "Trouble"
	sign_.position = Vector2(-2, 6)
	cells[3].add_child(sign_)
	var pin := UiTheme.button("", func() -> void: hud.pins.toggle(_shown[0], g))  # watch it, top left
	pin.custom_minimum_size = Vector2(26, 26)
	pin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pin.icon = Art.icon("sign_pin", 18)
	pin.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal", "hover", "pressed", "disabled"]:
		pin.add_theme_stylebox_override(state, UiTheme.box(Color(UiTheme.INK, 0.12 if state in ["hover", "pressed"] else 0.0), UiTheme.ROUND_IN, 3))
	pin.set_meta("card_side", SIDE_RIGHT)
	hud.card.on(pin, func() -> Dictionary:
		var there: bool = hud.pins.has(_shown[0], g)
		return Hud.HoverCard.plain("Take the pin out" if there else "Pin it", "" if there else "%d pins are the most. Take one out first." % hud.pins.MOST if hud.pins.full() else "Shows at the top left how it changes, wherever you look."))
	var space := Control.new()
	space.custom_minimum_size.x = 4
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(space)
	line.add_child(pin)
	_cells[g] = [b, cells, pin]
	return b


func _set_row(g: String, r: Dictionary) -> void:
	_makers[g] = r["makers"]
	var b: Button = _cells[g][0]
	if not b.has_meta("short") or b.get_meta("short") != r["short"]:
		b.set_meta("short", r["short"])
		b.add_theme_stylebox_override("normal", UiTheme.box(Color(UiTheme.BAD, 0.13) if r["short"] else Color(0, 0, 0, 0), UiTheme.ROUND_IN, 3))
	var pin: Button = _cells[g][2]
	pin.visible = game.world.is_mine(_shown[0])
	pin.modulate.a = 1.0 if hud.pins.has(_shown[0], g) else 0.32
	var used: float = r["houses"] + r["work"]
	var makers: int = r["makers"].size()
	var net: float = r["net"]
	var stalled: int = r["stalled"]
	var shops := str(makers) if makers else "none"
	var now := [
		["%.2f" % r["made"] if r["made"] > 0.005 else "0" if makers else "–", UiTheme.BAD_INK if r["lacks"] else UiTheme.INK if r["made"] > 0.0 else UiTheme.SOFT],
		["%.2f" % used if used > 0.0 else "–", UiTheme.INK if used > 0.0 else UiTheme.SOFT],
		[UiTheme.signed(net, 2) if absf(net) > 0.005 else "0", UiTheme.GOOD_INK if net > 0.005 else UiTheme.BAD_INK if net < -0.005 else UiTheme.SOFT],
		[shops, UiTheme.BAD_INK if stalled or (makers == 0 and used > 0.0) else UiTheme.INK if makers else UiTheme.SOFT],
		[str(int(r["stock"])), UiTheme.INK if r["stock"] >= 1.0 else UiTheme.SOFT]]
	for k in now.size():
		var l: Label = _cells[g][1][k]
		l.text = now[k][0]
		l.add_theme_color_override("font_color", now[k][1])
	var sign_: Control = _cells[g][1][3].get_node("Trouble")
	sign_.visible = stalled > 0
	sign_.position.x = COLS[4][1] - 24 - 9 * now[3][0].length()

extends PanelContainer
## What is selected, at the right edge: a building, a ship or soldiers. rebuild() lays it out for the selection;
## refresh(), once a second, only moves its numbers and bars (the functions in _live), so nothing flickers under the
## mouse. When the buttons it needs have changed (_key) it is laid out again.

const Sounds := preload("res://scripts/sounds.gd")
const Conquest := preload("res://scripts/conquest.gd")
const Keys := preload("res://scripts/keys.gd")
const Texts := preload("res://scripts/texts.gd")
const Telchines := preload("res://scripts/telchines.gd")
const HoverCard := preload("res://scripts/hover_card.gd")
const ROOM := 288.0  # what a line of it has to itself
const WORD := 64.0

var game: Node
var hud: CanvasLayer
var route_open := false    # a warship's patrol, folded away until asked for
var _body := UiTheme.column(10)
var _scroll := ScrollContainer.new()  # only a ship with its route open in a small window needs it ...
var _edge := MarginContainer.new()    # ... and keeps clear of its bar then
var _live: Array[Callable] = []
var _shown := ""


func setup(g: Node, h: CanvasLayer) -> void:
	game = g
	hud = h
	visible = false
	set_meta("card_side", SIDE_LEFT)
	anchor_left = 1
	anchor_right = 1
	offset_left = -10
	offset_right = -10
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size.x = ROOM + 28.0
	add_theme_stylebox_override("panel", UiTheme.panel(14, true))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edge.add_child(_body)
	_scroll.add_child(_edge)
	add_child(_scroll)
	_body.minimum_size_changed.connect(fit)
	mouse_force_pass_scroll_events = false


func rebuild() -> void:
	_shown = _key()
	_live.clear()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	var was := visible
	visible = _shown != "" and not hud.trade.visible and _squads().size() < 2
	if not visible:
		return
	var squads := _squads()
	if squads:  # several have their cards in the battle menu
		_squad(squads[0])
	elif game.fleet.selected_ship:
		_ship(game.fleet.selected_ship)
	else:
		_building(game.selected)
	for f in _live:
		f.call()
	fit()
	if not was:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.1)


## As tall as what it says, but never down into the bottom bar, or the building menu where that reaches under it.
func fit() -> void:
	if not is_inside_tree():
		return
	var screen := get_viewport_rect().size
	var bar: BottomBar = hud.bar
	var foot := maxf(bar.foot(), hud.battle.top())
	for over: Control in [bar.menu, bar.settle]:
		if over.visible and over.position.x + over.size.x > screen.x - custom_minimum_size.x - Hud.GAP:
			foot = bar.top()
	var tall := _body.get_combined_minimum_size().y
	var most := screen.y - offset_top - foot - 8.0 - 28.0
	var rolls := tall > most
	_scroll.custom_minimum_size.y = minf(tall, most)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if rolls else ScrollContainer.SCROLL_MODE_DISABLED
	_edge.add_theme_constant_override("margin_right", 8 if rolls else 0)
	custom_minimum_size.x = ROOM + (44.0 if rolls else 28.0)
	reset_size.call_deferred()


func refresh() -> void:
	if _key() != _shown:
		rebuild()
		return
	for f in _live:
		f.call()


## What the layout depends on: "" for nothing selected.
func _key() -> String:
	var squads := _squads()
	if squads:
		return "squads %s" % [squads.map(func(s: Squad) -> int: return s.get_instance_id())]
	if game.fleet.selected_ship:
		return "ship %d %d %s" % [game.fleet.selected_ship.get_instance_id(), game.fleet._my_ships().size(), _ship_key(game.fleet.selected_ship)]
	var b: Dictionary = game.selected
	if b.is_empty():
		return ""
	return "%s %s %s %s %s %s" % [b["type"], b["tiles"], b.get("tier", 0), b.get("god", ""), game.economy.sandbox, (game.army.queue_of(b) + Shipyard.orders(b)).map(func(q: Dictionary) -> String: return q["kind"])]


func _squads() -> Array:
	return game.selected_squads.filter(func(s: Variant) -> bool: return is_instance_valid(s) and game.army.squads.has(s))


# --- pieces --------------------------------------------------------------------

func _add(c: Control) -> Control:
	_body.add_child(c)
	return c


## A word, a bar and a number; `now` gives [0..1, text, colour] every second.
func _meter(word: Variant, now: Callable, says := Callable(), into: Control = _body) -> void:
	var r := UiTheme.row(10 if into == _body else 7)
	if word is not String:
		r.add_child(UiTheme.picture(word, Vector2(22, 22)))
	else:
		var w := UiTheme.label(word, UiTheme.SOFT, 13)
		w.custom_minimum_size.x = WORD
		r.add_child(w)
	var bar := UiTheme.meter(0.0, UiTheme.GOOD, 110.0 if into == _body else 58.0)
	r.add_child(bar)
	var l := UiTheme.label("", UiTheme.INK, 14 if into == _body else 13)
	l.custom_minimum_size.x = 56 if into == _body else 36
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(l)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	into.add_child(r)
	if says.is_valid():
		hud.card.on(r, says)
	var first := [true]
	_live.append(func() -> void:
		var v: Array = now.call()
		if first[0]:
			bar.value = v[0]
			first[0] = false
		elif absf(bar.value - v[0]) > 0.0005:  # glides to where it is now
			create_tween().tween_property(bar, "value", v[0], 0.4)
		l.text = v[1]
		UiTheme.tint(bar, v[2]))


static func _by(v: float) -> Color:
	return UiTheme.GOOD if v >= 0.99 else UiTheme.BAD


## A line of text that changes; it goes away while it is empty.
func _says(now: Callable, color := UiTheme.SOFT) -> void:
	var l := UiTheme.prose("", ROOM, color)
	_add(l)
	_live.append(func() -> void:
		l.text = now.call()
		l.visible = l.text != "")


## The big number of a panel: an icon, the number and what it is, and how things stand as a pill.
## `now` gives [number, words, pill, state].
func _figure(icon_: String, now: Callable) -> void:
	var r := UiTheme.row(10)
	r.add_child(UiTheme.icon(icon_, 34))
	var col := UiTheme.column(-2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var big := UiTheme.label("", UiTheme.INK, 18)
	var what := UiTheme.small("")
	col.add_child(big)
	col.add_child(what)
	r.add_child(col)
	var pill := UiTheme.pill("")
	r.add_child(pill)
	_add(UiTheme.well(r))
	_live.append(func() -> void:
		var v: Array = now.call()
		big.text = v[0]
		what.text = v[1]
		UiTheme.set_pill(pill, v[2], v[3]))


## A row of facts at the foot of a panel (see UiTheme.fact).
func _facts(list: Array) -> void:
	var r := HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 16)
	r.add_theme_constant_override("v_separation", 4)
	for f: Array in list:
		r.add_child(UiTheme.fact(f[0], f[1], f[2] if f.size() > 2 else "", f[3] if f.size() > 3 else 0))
	_add(r)


## A word and its facts on one line, as on the cards.
func _line(word: String, facts: Array) -> void:
	_add(HoverCard.line(word, facts, ROOM, WORD))


## A wide button that does something: a picture, what it does, what that costs. `price` gives the list of facts,
## asked every second: what is missing turns red.
func _deed(pic: Texture2D, what: String, price: Callable, act: Callable, says := Callable(), key := "") -> Button:
	var b := UiTheme.button("", act)
	b.custom_minimum_size = Vector2(ROOM, 50)
	var r := UiTheme.row(10)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(r)
	r.add_child(UiTheme.picture(pic, Vector2(40, 40)))
	var col := UiTheme.column(0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(col)
	col.add_child(UiTheme.label(what))
	var costs := UiTheme.row(10)
	costs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(costs)
	_live.append(func() -> void:
		var facts: Array = price.call()
		if costs.get_meta("facts", []) == facts:
			return
		costs.set_meta("facts", facts)
		for c in costs.get_children():
			costs.remove_child(c)
			c.queue_free()
		for f: Array in facts:
			var one := UiTheme.fact(f[0], f[1], f[2], f[3] if f.size() > 3 else 0)
			one.mouse_filter = Control.MOUSE_FILTER_IGNORE
			costs.add_child(one))
	if key:
		r.add_child(UiTheme.cap(key))
	b.add_theme_stylebox_override("pressed", UiTheme.box(UiTheme.HOVER, UiTheme.ROUND_IN, 7, UiTheme.FRAME))  # it acts, it doesn't stay pressed
	if says.is_valid():
		hud.card.on(b, says)
	_add(b)
	return b


func _small_button(text: String, act: Callable, says: String, into: Control) -> Button:
	var b := UiTheme.button(text, act)
	into.add_child(b)
	if says:
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(says))
	return b


func _dim(b: Button, off: bool) -> void:
	b.disabled = off
	b.modulate.a = 0.55 if off else 1.0


# --- buildings -----------------------------------------------------------------

func _building(b: Dictionary) -> void:
	var id: String = b["type"]
	var d: Dictionary = game.world.types[id]
	if b.has("foreign"):  # the other player's: whose it is, no more
		_add(UiTheme.headline(game.thumbs.get(id), (game.economy.tiers[b["tier"]]["name"] if game.world.is_house(id) else d["name"]).get_slice(" (", 0), Texts.building(id), ROOM))
		_line("Built by", [["", game.world.rival, ""]])
		if id == "warehouse":
			_harbour_walls(b)
		elif id in World.FORTS:
			_stands(b)
		return
	if game.world.is_house(id):
		_house(b)
	elif d.has("produce"):
		_workshop(b, d)
	elif id == "temple":
		_temple(b)
		_service(b, d)
	elif Army.trained_at(id):
		_barracks(b)
	else:
		_add(UiTheme.headline(game.thumbs.get(id), d["name"], Texts.building(id), ROOM))
		if id == "shipwright":
			_yard(b)
		elif d.get("enemy", false):
			_stockade(b, d)
		elif d.has("carriers"):
			_depot(b, d)
		elif d.has("module_of"):
			_field(b, d)
		elif d.has("guard"):
			_tower(b, d)
		if id in World.FORTS:
			_stands(b)
		elif d.has("boosts"):
			_hall(b, d)
		elif d.has("reach"):
			_service(b, d)
	if d.get("upkeep", 0) and not d.has("produce") and not game.economy.sandbox:
		_line("Upkeep", [["gold", UiTheme.plain(d["upkeep"]), "a minute"]])


func _workshop(b: Dictionary, d: Dictionary) -> void:
	var e: Economy = game.economy
	var p: Dictionary = d["produce"]
	var made: String = p["out"].keys()[0]
	var full: float = 60.0 / p["cycle"] * p["out"][made]
	_add(UiTheme.headline(game.thumbs.get(b["type"]), d["name"], Texts.building(b["type"]), ROOM))
	_figure(made, func() -> Array:
		var how := standing(b)
		var v := e.speed(b)
		return ["%s / min" % String.num(full * v, 1).pad_decimals(1),
			"of %s possible" % String.num(full, 1).pad_decimals(1) if v < 0.995 else Texts.good_name(made), how[0], how[2]])
	_says(func() -> String: return standing(b)[1], UiTheme.INK)
	var want := int(d["workers"]["count"])
	var t := e.worker_tier(d, b["island"])
	_meter("Workers", func() -> Array:
		var v := e.staffing(b["island"], t)
		return [v, "%d / %d" % [int(want * v + 0.001), want], _by(v)], func() -> Dictionary: return hud.card.people(t))
	if d.has("area"):
		var m: String = d["area"]["module"]
		_meter(HoverCard.FIELD_WORDS.get(m, "Fields"), func() -> Array:
			var a: Vector2i = game.world.area_tiles(b)
			var v := minf(1.0, a.x / float(a.y))
			return [v, "%d / %d" % [a.x, a.y], _by(v)], func() -> Dictionary: return hud.card.building(m))
	if e.boost(b) > 0.0:
		_line("Bonus", [["", "+%d%%" % roundi(e.boost(b) * 100), "from the Hall of Shennong", 1]])
	for g: String in p.get("in", {}):
		_meter(Texts.good_name(g).get_slice(" ", 0), func() -> Array:
			var have: float = e.isle(b["island"]).stock.get(g, 0.0)
			return [have / e.capacity(b["island"]), str(int(have)), UiTheme.METER if have >= p["in"][g] else UiTheme.BAD],
			func() -> Dictionary: return hud.card.good(g))
	_meter("To collect", func() -> Array:
		var n: float = b.get("held", {}).get(made, 0.0)
		return [n / Economy.HOLD, "%d / %d" % [int(n), int(Economy.HOLD)], UiTheme.BAD if n >= Economy.HOLD else UiTheme.METER],
		func() -> Dictionary: return HoverCard.plain("To collect", "Finished goods wait here for a carrier. At %d the work stops until one comes." % int(Economy.HOLD)))
	_add(UiTheme.rule())
	var foot := []
	if d.get("upkeep", 0) and not e.sandbox:
		foot.append(["gold", UiTheme.plain(d["upkeep"]), "upkeep a minute"])
	for god: String in e.gods:
		if Economy.GODS_ON and d.has("domain") and e.gods[god]["domain"] == d["domain"]:
			var m := e.mood(god)
			foot.append(["god_" + god, ["slower", "", "faster"][m + 1], e.gods[god]["name"], m])
	if foot:
		_facts(foot)
	if d.has("area"):
		var field: String = d["area"]["module"]
		_deed(game.thumbs.get(field), hud.name_of(field), func() -> Array: return hud.card.price(game.world.cost_of(field, game.world.region(b["island"])), b["island"]),
			func() -> void: game.set_tool(field), func() -> Dictionary: return hud.card.building(field))
	if d.has("reach"):  # a workshop that also does the houses around it good (bakery, potter)
		_service(b, d)


## How a workshop stands: [a word or two, what to do about it, state].
func standing(b: Dictionary) -> Array:
	var e: Economy = game.economy
	var status: String = b.get("status", "Starting")
	var i: int = b["island"]
	var d: Dictionary = game.world.types[b["type"]]
	if status in ["Working", "Starting"]:
		return [status, "", 1 if status == "Working" else 0]
	if status.begins_with("Short of workers"):
		var t := e.worker_tier(d, i)
		return ["Short of workers", "%s needs %d more %s. Build houses for them." % [game.world.islands[i]["name"],
			e.isle(i).need.get(t, 0) - e.isle(i).have.get(t, 0), e.tiers[t]["name"]], -1]
	if status.begins_with("Needs more forest"):
		return ["Too little forest", "Plant trees around it, or build it deeper in the forest.", -1]
	if status.begins_with("Needs more fields"):
		return ["Too few fields", "With all of them it works at full speed.", -1]
	if status == "Waiting for a carrier":
		return ["Waiting", "The carriers can't keep up. A warehouse nearby brings more of them.", -1]
	if status.begins_with("Waiting for "):
		var good := status.trim_prefix("Waiting for ")
		var tip := "There is none in storage. Make more of it, or bring some by ship."
		if game.world.region(i) == "east" and BottomBar.maker_of(game.world, "east", good).is_empty():
			tip = "Nobody makes it on the Jade isles. Ship some from the Greek islands."
		return ["No %s" % Texts.good_name(good).to_lower(), tip, -1]
	if status.begins_with("No harbour"):
		return ["Out of reach", "No carrier comes this far. Build a warehouse nearby.", -1]
	if status.begins_with("Storage full"):
		return ["Storage full", "There is no room for more. Use some, ship it away or build another harbour.", -1]
	return [status, "", -1]


func _house(b: Dictionary) -> void:
	var e: Economy = game.economy
	var t: int = b["tier"]
	var td: Dictionary = e.tiers[t]
	_add(UiTheme.headline(Art.icon("person%d" % t, 46), td["name"], Texts.people(t), ROOM))
	_figure("gold", func() -> Array: return ["%s / min" % String.num(e.house_tax(b), 1).pad_decimals(1), "in taxes",
		"Ready to move up" if b.get("ready", false) else "", 1])
	_meter("People", func() -> Array:
		var n: float = b.get("residents", 0.0)
		return [n / e.max_residents(t), "%d / %d" % [int(n), int(e.max_residents(t))], UiTheme.METER], func() -> Dictionary: return hud.card.people(t))
	for extra in [false, true]:
		var list: Array = td["needs"].keys().filter(func(g: String) -> bool: return td["needs"][g].get("optional", false) == extra)
		if list.is_empty():
			continue
		_add(UiTheme.section("Nice to have" if extra else "Needs"))
		if extra:  # bonuses: one row of pictures, lit while met, faded while not (each with its card)
			var chips := UiTheme.row(8)
			_add(chips)
			for g: String in list:
				var service: bool = td["needs"][g].get("service", false)
				var pic := UiTheme.picture(game.thumbs.get(g) if service else Art.icon(g, 22), Vector2(26, 26))
				chips.add_child(pic)
				hud.card.on(pic, func() -> Dictionary: return hud.card.building(g) if service else hud.card.good(g))
				_live.append(func() -> void: pic.modulate.a = 0.3 + 0.7 * clampf(e.need_met(b, g), 0.0, 1.0))  # goods can be partly met
			continue
		var pairs := GridContainer.new()
		pairs.columns = 2
		pairs.add_theme_constant_override("h_separation", 16)
		pairs.add_theme_constant_override("v_separation", 8)
		_add(pairs)
		for g: String in list:
			var service: bool = td["needs"][g].get("service", false)
			_meter(game.thumbs.get(g) if service else Art.icon(g, 22), func() -> Array:
				var v := e.need_met(b, g)
				return [v, ("near" if v > 0.0 else "far") if service else "%d%%" % roundi(v * 100), _by(v) if not extra or v >= 0.99 else UiTheme.METER],
				func() -> Dictionary: return hud.card.building(g) if service else hud.card.good(g), pairs)
	if td.has("upgrade"):
		var next: String = e.tiers[t + 1]["name"] if e.tiers.has(t + 1) else "the next tier"
		var up := _deed(Art.icon("up", 40), "Move up", func() -> Array: return hud.card.price(td["upgrade"], b["island"]) if not e.sandbox else [["", "free", "in sandbox", 1]], game.upgrade_selected,
			func() -> Dictionary:
				var why := e.upgrade_problem(b)
				return {"name": "Move up", "says": "It becomes a house of %s." % next, "key": Keys.word("upgrade")} if why.is_empty() else {"name": "Move up", "says": "It becomes a house of %s." % next, "key": Keys.word("upgrade"), "lock": ["", why]}, "U")
		_live.append(func() -> void: _dim(up, not e.upgrade_problem(b).is_empty()))


func _temple(b: Dictionary) -> void:
	var e: Economy = game.economy
	if not Economy.GODS_ON:
		_add(UiTheme.headline(game.thumbs.get("temple"), "Temple", Texts.building("temple"), ROOM))
		return
	if not b.has("god"):
		_add(UiTheme.headline(game.thumbs.get("temple"), "Temple", "Choose the god it honours. The offerings come out of this island's storage.", ROOM))
		for god: String in e.gods:
			var g: Dictionary = e.gods[god]
			_deed(Art.icon("god_" + god, 40), g["name"], func() -> Array: return [[g["offering"], "", "as offering"]], func() -> void: game.dedicate(b, god),
				func() -> Dictionary: return hud.card.god(god))
		return
	var god: String = b["god"]
	var g: Dictionary = e.gods[god]
	var says: Dictionary = hud.card.god(god)
	_add(UiTheme.headline(Art.icon("god_" + god, 46), "Temple of " + g["name"], says["says"], ROOM))
	_meter("Favour", func() -> Array:
		var f: float = e.favour.get(god, 0.0)
		return [f / 100.0 if e.gods_awake else 0.0, str(int(f)) if e.gods_awake else "–", [UiTheme.BAD, UiTheme.METER, UiTheme.GOOD][e.mood(god) + 1]], func() -> Dictionary: return hud.card.god(god))
	_meter(Texts.good_name(g["offering"]), func() -> Array:
		var have: float = e.isle(b["island"]).stock.get(g["offering"], 0.0)
		return [have / e.capacity(b["island"]), str(int(have)), UiTheme.METER if have >= 1.0 else UiTheme.BAD], func() -> Dictionary: return hud.card.good(g["offering"]))
	_says(func() -> String:
		if not e.gods_awake:
			return "The gods are silent until Spartiates live on your islands."
		return ["%s is angry: " % g["name"] + g["wrath"].to_lower() + ".", "From a favour of %d on: " % int(Economy.BLESSED) + g["blessing"].to_lower() + ".",
			"%s is pleased: " % g["name"] + g["blessing"].to_lower() + "."][e.mood(god) + 1], UiTheme.INK)


func _barracks(b: Dictionary) -> void:
	var army: Army = game.army
	var d: Dictionary = game.world.types[b["type"]]
	_add(UiTheme.headline(game.thumbs.get(b["type"]), d["name"], Texts.building(b["type"]), ROOM))
	var mine: int = army.squads.filter(func(s: Squad) -> bool: return s.side == "player").size()
	var row: Array = army.queue_of(b)
	if row:
		var first: Dictionary = row[0]
		var whole: float = Squad.KINDS[first["kind"]]["train"]
		_in_work("Building now" if b["type"] == "warworkshop" else "In training", Art.icon("squad_" + first["kind"], 40), Squad.KINDS[first["kind"]]["name"].get_slice(" (", 0),
			func() -> Array: return [1.0 - first["left"] / whole, UiTheme.clock(maxf(first["left"], 0.0)), true],
			_drop_squad.bind(first))
		_waiting(row.slice(1).map(func(q: Dictionary) -> Array: return ["squad_" + q["kind"], Squad.KINDS[q["kind"]]["name"].get_slice(" (", 0), Squad.KINDS[q["kind"]]["train"], _drop_squad.bind(q)]))
	for kind: String in Army.trained_at(b["type"]):
		var k: Dictionary = Squad.KINDS[kind]
		var btn := _deed(Art.icon("squad_" + kind, 40), k["name"].get_slice(" (", 0), func() -> Array: return hud.card.price(k["cost"], b["island"]), func() -> void:
			game.message = ("Building a %s" if k.has("machine") else "Training %s") % k["name"].get_slice(" (", 0).to_lower() if army.train(b, kind) else army.train_problem(b, kind)
			refresh()
			hud.update_stats()
			hud.update_info(), func() -> Dictionary: return hud.card.squad(kind, army.train_problem(b, kind)))
		_live.append(func() -> void: _dim(btn, not army.train_problem(b, kind).is_empty()))
	if mine:
		_line("Army", [["", str(mine), "squad" if mine == 1 else "squads"]] + ([] if game.economy.sandbox else [["gold", str(int(game.economy.army_upkeep)), "a minute"]]))


func _drop_squad(q: Dictionary) -> void:
	game.army.cancel(q)
	refresh()
	hud.update_stats()


## Where one stands in a list: by what it is, for two orders may say the same.
static func _place_of(list: Array, o: Dictionary) -> int:
	for k in list.size():
		if is_same(list[k], o):
			return k
	return list.size()


## What is being made just now: its picture, name and time over a bar. `how`: [share, time, whether it goes on].
func _in_work(head: String, pic: Texture2D, name_: String, how: Callable, off: Callable) -> void:
	var col := UiTheme.column(5)
	var r := UiTheme.row(10)
	r.add_child(UiTheme.picture(pic, Vector2(40, 40)))
	var says := UiTheme.column(-2)
	says.alignment = BoxContainer.ALIGNMENT_CENTER
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.add_child(UiTheme.small(head))
	says.add_child(UiTheme.label(name_, UiTheme.INK, 15))
	r.add_child(says)
	var time := UiTheme.label("", UiTheme.INK, 14)
	r.add_child(time)
	var shut := UiTheme.shut(off)
	shut.custom_minimum_size = Vector2(24, 24)
	shut.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud.card.on(shut, func() -> Dictionary: return HoverCard.plain("Cancel", "" if game.economy.sandbox else "Its whole price comes back."))
	r.add_child(shut)
	col.add_child(r)
	var bar := UiTheme.meter(how.call()[0], UiTheme.GOOD, ROOM - 20.0)
	col.add_child(bar)
	_add(UiTheme.well(col))
	_live.append(func() -> void:
		var now: Array = how.call()
		time.text = now[1]
		time.add_theme_color_override("font_color", UiTheme.INK if now[2] else UiTheme.BAD_INK)
		create_tween().tween_property(bar, "value", clampf(now[0], 0.0, 1.0), 0.9))


## What waits its turn, apart from what is in work (user, 2026-12-23: "show queued ones differently"): a row of small
## pictures with their number in line. A click takes one out. Each: [icon, name, seconds, what cancels it].
func _waiting(list: Array) -> void:
	if list.is_empty():
		return
	_add(UiTheme.small("Queue"))
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = ROOM
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for k in list.size():
		var q: Array = list[k]
		var b := UiTheme.button("", q[3])
		b.custom_minimum_size = Vector2(42, 42)
		b.add_child(_centred(Art.icon(q[0], 32)))
		var n := UiTheme.label(str(k + 1), UiTheme.SOFT, 10)
		n.position = Vector2(4, 0)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(n)
		b.set_meta("waits", q[1])
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain(q[1], "Number %d in the queue, takes %s. Click to take it out%s." % [k + 1, UiTheme.clock(q[2]), "" if game.economy.sandbox else ", its whole price comes back"]))
		flow.add_child(b)
	_add(flow)


static func _centred(t: Texture2D) -> Control:
	var p := UiTheme.picture(t, Vector2(32, 32))
	p.position = Vector2(5, 6)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## A shipwright: the ship on the slip and how long it still takes, what is ordered after it, and what can be ordered.
func _yard(b: Dictionary) -> void:
	var yard: Shipyard = game.shipyard
	var list := Shipyard.orders(b)
	if list:
		var first: Dictionary = list[0]
		_in_work("On the slip", Art.icon("ship_" + first["kind"], 40), Ship.KINDS[first["kind"]]["name"], func() -> Array:
			var left := yard.eta(b)
			return [Shipyard.done(first), UiTheme.clock(left) if left < INF else "stands still", left < INF],
			func() -> void: game.fleet.cancel_ship(b, _place_of(list, first)))
		_waiting(list.slice(1).map(func(o: Dictionary) -> Array: return ["ship_" + o["kind"], Ship.KINDS[o["kind"]]["name"], o["left"], func() -> void: game.fleet.cancel_ship(b, _place_of(list, o))]))
		_says(func() -> String:
			var v: float = game.economy.speed(b)
			if v >= 0.995:
				return ""
			var t: int = game.economy.worker_tier(game.world.types[b["type"]], b["island"])
			return "Too few workers: they build at %d%% speed. Build houses for %s." % [int(v * 100), game.economy.tiers[t]["name"]], UiTheme.BAD_INK)
	for kind: String in yard.kinds(b):
		var k: Dictionary = Ship.KINDS[kind]
		var btn := _deed(Art.icon("ship_" + kind, 40), k["name"], func() -> Array: return hud.card.price(k["cost"], b["island"]),
			func() -> void: game.fleet.build_ship(b, kind), func() -> Dictionary: return hud.card.ship(kind, yard.problem(b, kind)))
		_live.append(func() -> void: _dim(btn, yard.problem(b, kind) != ""))


func _depot(b: Dictionary, d: Dictionary) -> void:
	var log: Logistics = game.logistics
	if b["type"] == "warehouse":
		_harbour_walls(b)
	_meter("Carriers", func() -> Array:
		var out := log.carriers.filter(func(c: Dictionary) -> bool: return is_same(c["home"], b)).size()
		return [out / float(d["carriers"]), "%d of %d" % [out, int(d["carriers"])], UiTheme.METER],
		func() -> Dictionary: return HoverCard.plain("Carriers on their way", "When all of them are always busy, another warehouse helps."))
	_line("Reach", [["", str(int(d["reach"])), "tiles"]])
	_line("Room", [["", str(game.economy.capacity(b["island"])), "of each good on this island"]])
	if b["type"] == "warehouse" and not Conquest.fortified(b):
		var cost: Dictionary = Conquest.cost(game.world.region(b["island"]))
		var says := "Walls and two towers with archers, against ships and soldiers. Whoever takes an island must break them first."
		var go := _deed(Art.icon("squad_archers", 40), "Fortify", func() -> Array: return hud.card.price(cost, b["island"]) if not game.economy.sandbox else [["", "free", "in sandbox", 1]],
			func() -> void: game.fortify(b),
			func() -> Dictionary:
				var why: String = game.economy.cost_problem_of(cost, b["island"])
				return {"name": "Fortify the harbour", "says": says} if why.is_empty() else {"name": "Fortify the harbour", "says": says, "lock": ["", why]})
		_live.append(func() -> void: _dim(go, not game.economy.cost_problem_of(cost, b["island"]).is_empty()))


## A harbour's walls, and how far it is taken.
func _harbour_walls(b: Dictionary) -> void:
	var theirs := b.has("foreign")
	if Conquest.fortified(b):
		_meter("Walls", func() -> Array: return [game.conquest.strength(b), "broken" if b.get("down", false) else "%d%%" % roundi(game.conquest.strength(b) * 100.0), UiTheme.BAD if b.get("down", false) or theirs else UiTheme.GOOD],
			func() -> Dictionary: return HoverCard.plain("Walls", "Ships and war machines break them, spears and arrows do little. They are mended when nobody attacks."))
		_line("Arrows", [["", UiTheme.plain(Squad.blow(Conquest.guard()["attack"])), "damage a second, %d tiles far" % roundi(Conquest.guard()["range"] / Tile.W)]])
	if game.world.second < 0:
		return  # nobody to take it
	_meter("Held", func() -> Array: return [b.get("siege", 0.0), "%d%%" % roundi(b.get("siege", 0.0) * 100.0), UiTheme.GOOD if theirs else UiTheme.BAD],
		func() -> Dictionary: return HoverCard.plain("Who holds the harbour", "With the walls broken and no defender in the ring, the attacker holds it. When the bar is full, the island is his."))
	if theirs:
		_says(func() -> String:
			if not game.world.war:
				return ""
			if game.conquest.home(b["island"]):
				return "Their main island. It can't be taken yet."
			if not b.get("main", false):
				return "Their main harbour on this island is another one."
			if Conquest.walls(b):
				return "Break the walls: with warships from the sea, or with trebuchets."
			return "Beat the defenders and hold the ring for %d seconds." % int(Conquest.hold(b)), UiTheme.INK)


func _service(b: Dictionary, d: Dictionary) -> void:
	var w: World = game.world
	var row := HoverCard.line("Reach", [["", "0", "houses within %d tiles" % int(d["reach"])]], ROOM, WORD)
	_add(row)
	var l: Label = row.find_children("*", "Label", true, false)[1]
	_live.append(func() -> void:
		var h := w.hub(b)
		l.text = str(w.buildings.filter(func(o: Dictionary) -> bool: return w.is_house(o["type"]) and o["island"] == b["island"] and Tile.distance(w.hub(o), h) <= int(d["reach"])).size()))
	var by_gift := {}  # what it gives -> the tiers it gives that to: one line for tiers that get the same
	for t: int in game.economy.tiers:
		var n: Dictionary = game.economy.tiers[t]["needs"].get(b["type"], {})
		if n.get("service", false) and (t > 10) == (w.region(b["island"]) == "east"):
			by_gift.get_or_add(HoverCard.gives(n), []).append(t)
	for gift: String in by_gift:
		var ts: Array = by_gift[gift]
		var roman := ["", "I", "II", "III", "IV", "V"]
		var who: String = "" if ts.size() == 1 else "tiers %s–%s" % [roman[ts.front() % 10], roman[ts.back() % 10]]
		_line("Gives", [["person%d" % ts.front(), gift, who]])


## The Hall of Shennong: its people, and the farms it helps.
func _hall(b: Dictionary, d: Dictionary) -> void:
	var w: World = game.world
	var t: int = game.economy.worker_tier(d, b["island"])
	_meter("Workers", func() -> Array:
		var v: float = game.economy.staffing(b["island"], t)
		return [v, "%d%%" % roundi(v * 100), _by(v)], func() -> Dictionary: return hud.card.people(t))
	var h := w.hub(b)
	var near: int = w.buildings.filter(func(o: Dictionary) -> bool: return o["type"] in d["boosts"] and o["island"] == b["island"] and Tile.distance(w.hub(o), h) <= int(d["reach"])).size()
	_line("Reach", [["", str(near), "farm%s within %d tiles" % ["" if near == 1 else "s", int(d["reach"])]]])
	_line("Gives", [["", "+%d%%" % roundi(float(d["boost"]) * 100), "faster work on them", 1]])


## How much of a wall, a gate or a tower stands.
func _stands(b: Dictionary) -> void:
	_meter("Stands", func() -> Array: return [game.conquest.strength(b), "%d / %d" % [int(b.get("hp", game.conquest.full(b))), int(game.conquest.full(b))], UiTheme.BAD if b.has("foreign") or game.conquest.strength(b) < 0.5 else UiTheme.GOOD],
		func() -> Dictionary: return HoverCard.plain("How it stands", "Ships and war machines break it, spears and arrows do little. It is mended when nobody attacks."))


func _tower(b: Dictionary, d: Dictionary) -> void:
	var t: int = game.economy.worker_tier(d, b["island"])
	_meter("Workers", func() -> Array:
		var v: float = game.economy.staffing(b["island"], t)
		return [v, "%d%%" % roundi(v * 100), _by(v)], func() -> Dictionary: return hud.card.people(t))
	_line("Arrows", [["", UiTheme.plain(Squad.blow(d["guard"]["attack"])), "damage a second, %d tiles far" % roundi(d["guard"]["range"] / Tile.W)]])
	if d["guard"].has("ships"):
		_line("Ships", [["", UiTheme.plain(Squad.blow(d["guard"]["sea"])), "damage a second, %d tiles far" % roundi(d["guard"]["ships"] / Tile.W)]])


func _field(b: Dictionary, d: Dictionary) -> void:
	var own: bool = b.has("owner") and game.world.buildings.any(func(o: Dictionary) -> bool: return is_same(o, b["owner"]))
	var farm: String = hud.name_of(d["module_of"]).to_lower()
	_add(UiTheme.prose("Worked by a %s." % farm if own else "Worked by the nearest %s that needs it." % farm, ROOM, UiTheme.INK))


func _stockade(b: Dictionary, d: Dictionary) -> void:
	var whole: float = d["guard"]["hp"]
	_meter("Walls", func() -> Array:
		var hp: float = b.get("hp", whole)
		return [hp / whole, "%d / %d" % [maxi(0, int(hp)), int(whole)], UiTheme.BAD])
	_says(func() -> String: return b.get("status", ""), UiTheme.BAD_INK)
	_line("Arrows", [["", UiTheme.plain(Squad.blow(d["guard"]["attack"])), "damage a second, %d tiles far" % roundi(d["guard"]["range"] / Tile.W)]])
	_add(UiTheme.prose("Select soldiers and right-click it to storm it.", ROOM))


# --- ships -----------------------------------------------------------------------

## What the buttons of a ship's panel depend on.
func _ship_key(ship: Ship) -> String:
	return "%s %s %d %d %d %s %s %s %s %s %d %s %s %s %s" % [game.fleet.moored(ship), _loading(ship), game.fleet.colony_island(ship), ship.troops.size(), _near(ship).size(),
		ship.cargo, ship.goto != Vector2.INF, ship.path.is_empty(), game.market.post_at(ship), route_open, ship.stops.size(), ship.escort, game.fleet.route_ok(ship), _hurt(ship),
		[ship.stops.map(func(b: Dictionary) -> Array: return b.get("tiles", [])), ship.plans, not ship.is_enemy() and game.telchines.loot() and game.telchines.reaches(ship)]]


## Whether its hold stands in the storage panel now, to be loaded there: then it isn't shown here as well.
func _loading(ship: Ship) -> bool:
	return hud.store_panel.visible and hud.store_panel.ship == ship


func _hurt(ship: Ship) -> bool:
	return ship.hp < ship.full() - 0.5


func _near(ship: Ship) -> Array:
	return game.army.squads.filter(func(s: Squad) -> bool: return s.side == "player" and s.aboard == null and s.plane_pos().distance_to(ship.plane_pos()) <= Army.BOARD_REACH)


## A ship: what it is doing, what it carries, and what it can do now. How fast and strong its kind is stands on the
## card of its picture; its hull only shows once it is damaged.
func _ship(ship: Ship) -> void:
	var k := ship.stats()
	var foe := ship.is_enemy()
	var head := UiTheme.headline(Art.icon(ship.icon(), 46), "%s (%s)" % [ship.title, k["name"]] if ship.title and not foe else k["name"], "…", ROOM)
	hud.card.on(head, func() -> Dictionary: return hud.card.ship(ship.kind, "", ship.level))
	_add(head)
	var how: Label = head.get_child(1).get_child(1)
	_live.append(func() -> void:
		how.text = game.fleet.ship_status(ship)
		how.add_theme_color_override("font_color", UiTheme.BAD_INK if ship.fighting or foe else UiTheme.SOFT))
	if foe or _hurt(ship):
		_meter("Hull", func() -> Array:
			var v := ship.hp / ship.full()
			return [v, "%d / %d" % [maxi(0, roundi(ship.hp)), roundi(ship.full())], UiTheme.GOOD if v > 0.5 else UiTheme.BAD])
	if ship.remote and not ship.is_wild():
		_line("Sails for", [["", game.world.rival, ""]])
		return
	if foe:
		if ship.kind == "pirate":
			_line("Strength", [["", Telchines.LEVELS[ship.level], ""]])
		_line("Bounty", [["gold", str(int(k["bounty"])), "for sinking it"]])
		return
	if not game.economy.sandbox:
		_line("Upkeep", [["gold", UiTheme.plain(Ship.upkeep(ship.kind)), "a minute"]])
	if ship.slots() > 0:
		var pace := ship.burden()
		var row := HoverCard.line("Speed", [["", "%d%%" % roundi(pace * 100), "heavily loaded" if pace < 0.995 else "", -1 if pace < 0.995 else 0]], ROOM, WORD)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		hud.card.on(row, func() -> Dictionary: return HoverCard.plain("Speed under load", HoverCard.load_rule()))
		_add(row)
	if ship.slots() > 0 and not _loading(ship):
		_add(StoragePanel.hold_slots(hud, ship, 3, floorf((ROOM - 8.0) / 3.0)))
		if game.fleet.moored(ship):
			var b := UiTheme.primary(_small_button("Load and unload", func() -> void:
				hud.store_panel.load_again(), "Opens the storage of this island beside the hold", _body))
			b.custom_minimum_size.y = 36
	if ship.troops:
		var b := _small_button("Land %d squad%s" % [ship.troops.size(), "" if ship.troops.size() == 1 else "s"], func() -> void: game.land_troops(ship), "", _add(UiTheme.row(6)))
		_live.append(func() -> void: _dim(b, game.army.shore(ship) == Vector2i.MAX))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("Puts them ashore on the nearest beach" if not b.disabled else "Sail closer to a shore first"))
	if game.telchines.loot() and game.telchines.reaches(ship):
		var b := UiTheme.primary(_small_button("Fetch the goods on the beach", func() -> void: game.telchines.fetch(ship), "", _body))
		b.custom_minimum_size.y = 36
		_live.append(func() -> void: _dim(b, game.telchines.fits(ship).is_empty()))
		hud.card.on(b, func() -> Dictionary: return HoverCard.plain("What the Telchines made and stole", hud.goods_text(game.telchines.loot()) if not b.disabled else "No room for it in the hold"))
	var near := _near(ship)
	if near and ship.used_slots() < ship.slots():
		_small_button("Take %d squad%s aboard" % [near.size(), "" if near.size() == 1 else "s"], func() -> void:
			game.army.embark(ship, near)
			Sounds.at("planks", ship.position)
			game.selected_squads.clear()
			rebuild(), "They take up a slot each", _add(UiTheme.row(6)))
	var post: String = game.market.post_at(ship)
	if post and game.market.hire_kind(post) and ship.slots() > 0:
		var kind: String = game.market.hire_kind(post)
		var hire := _deed(Art.icon("squad_" + kind, 40), "Hire " + Squad.KINDS[kind]["name"], func() -> Array: return [["gold", UiTheme.thousands(game.market.hire_price(post)), "", 1 if game.economy.gold >= game.market.hire_price(post) else -1]],
			func() -> void: game.market.hire(ship, post), func() -> Dictionary: return hud.card.squad(kind, game.market.hire_problem(ship, post)))
		_live.append(func() -> void: _dim(hire, game.market.hire_problem(ship, post) != ""))
		_says(func() -> String: return game.market.hire_problem(ship, post), UiTheme.SOFT)
	var ci: int = game.fleet.colony_island(ship)
	if ci >= 0 and game.world.owner(ci) == "pirates":
		_add(UiTheme.prose("The Telchines hold %s. Land soldiers and take their stockade, then you can settle it." % game.world.islands[ci]["name"], ROOM, UiTheme.BAD_INK))
	_orders(ship)
	_route(ship)
	var several: int = game.fleet._my_ships().size()
	if several > 1:
		_add(UiTheme.prose("%d ships are selected. Right-click sends them all." % several, ROOM, UiTheme.SOFT, 12))
	elif ship.path.is_empty() and not game.fleet.route_ok(ship) and not ship.escort:  # it has nothing to do: how to send it off
		_add(UiTheme.prose("Right-click the sea to sail there, or a harbour to moor.", ROOM, UiTheme.SOFT, 12))


func _orders(ship: Ship) -> void:
	var r := UiTheme.row(6)
	if ship.goto != Vector2.INF and game.fleet.route_ok(ship):
		_small_button("Resume route", func() -> void: game.fleet.resume_route(ship), "Goes back to its route", r)
	if not ship.path.is_empty():
		_small_button("Drop anchor", func() -> void: game.fleet.anchor(ship), "Stops where it is", r)
	if ship.kind == "warship":
		if ship.escort:
			_small_button("Stop escorting", func() -> void: game.fleet.stop_escort(ship), "", r)
		else:
			_small_button("Escort", func() -> void: game.fleet.pick_escort(), "Then click the ship it should guard", r)
	if r.get_child_count():
		_add(r)
	else:
		r.free()


## The route on one line. A trading ship's opens the trading screen, a warship's folds out its patrol.
func _route(ship: Ship) -> void:
	var patrol := ship.kind == "warship"
	var kind := "Patrol route" if patrol else "Trade route"
	var ok: bool = game.fleet.route_ok(ship)
	var fold := UiTheme.button("", func() -> void:
		if patrol:
			route_open = not route_open
			refresh()
		else:
			hud.trade.open(ship))
	fold.custom_minimum_size.y = 36
	_add(fold)
	var line := UiTheme.row(6)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fold.add_child(line)
	if patrol:
		line.add_child(UiTheme.label("▾" if route_open else "▸", UiTheme.SOFT, 13))
	else:
		line.add_child(UiTheme.icon("sign_trade", 22))
	var where := UiTheme.label(" → ".join(range(ship.stops.size()).map(func(k: int) -> String: return game.fleet.stop_name(ship, k))) if ok else kind if patrol else "Plan a trade route", UiTheme.INK, 13)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	where.clip_text = true
	line.add_child(where)
	var carried := {}
	for p: Dictionary in ship.plans:
		carried.merge(p["aboard"])
	for g: String in carried.keys().slice(0, 4):
		line.add_child(UiTheme.icon(g, 20))
	for c: Control in line.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.card.on(fold, func() -> Dictionary: return HoverCard.plain(kind, "The harbours it sails between by itself." if patrol else "Opens the trading screen: the harbours it calls at, and what it takes and brings at each.", "" if patrol else "T"))
	if not patrol or not route_open:
		return
	var stops := HFlowContainer.new()
	stops.add_theme_constant_override("h_separation", 4)
	stops.add_theme_constant_override("v_separation", 4)
	_add(stops)
	for k in ship.stops.size():
		var b := _small_button("", func() -> void: game.fleet.pick_stop(k), "Click, then click a harbour", stops)
		_live.append(func() -> void: b.text = "%d  %s" % [k + 1, game.fleet.stop_name(ship, k).replace("not set", "choose")])
	if ship.stops.size() < Ship.MAX_STOPS:
		_small_button("+", func() -> void: game.fleet.add_stop(ship), "One more stop", stops)
	if ship.stops.size() > 2:
		_small_button("−", func() -> void: game.fleet.remove_stop(ship), "One stop less", stops)


# --- soldiers --------------------------------------------------------------------

func _squad(s: Squad) -> void:
	var k := s.stats()
	var mine := s.side == "player"
	_add(UiTheme.headline(Art.icon("squad_" + s.kind, 46), "%s (%s)" % [s.title, k["name"].get_slice(" (", 0)] if s.title != k["name"] else k["name"], k["about"], ROOM))
	var pill := UiTheme.pill("")
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_add(pill)
	_live.append(func() -> void:
		var how := ["Standing guard", 0]
		if mine and (s.fighting or s.order != "free" or not s.fire):
			var now: float = game.army.time
			how = [hud.BattleMenu.said(s, now), -1 if now - s.struck_at < 2.0 else 1 if s.shock_until > now or not s.fighting else 0]
		elif s.fighting:
			how = ["Fighting " + (s.target.title if s.target is Squad else "the walls of the lair" if s.target is Dictionary and s.target["type"] == "lair" else "the harbour walls" if s.target is Dictionary and s.target.has("foreign") else "the stockade"), -1]
		elif not s.path.is_empty():
			how = ["Marching" if mine else "On the move", 1 if mine else -1]
		elif mine and s.hp < s.max_hp():
			how = ["Wounded: heals near a barracks or fort", -1]
		UiTheme.set_pill(pill, how[0], how[1]))
	_meter("Strength", func() -> Array:
		var v := s.hp / s.max_hp()
		return [v, "%d%%" % roundi(v * 100), UiTheme.GOOD if v > 0.5 else UiTheme.BAD])
	if s.side != "pirates":
		_meter("Morale", func() -> Array: return [s.morale / 100.0, "+%d%% hits" % roundi((s.spirit() - 1.0) * 100.0), UiTheme.METER], func() -> Dictionary: return hud.card.ui("morale"))
	_meter("Men", func() -> Array: return [s.alive() / float(k["men"]), "%d / %d" % [s.alive(), int(k["men"])], UiTheme.METER])
	if s.side == "rival":
		_line("Fights for", [["", game.world.rival, ""]])
	_line("Stands in", [["", Squad.FORMS[s.form]["name"].to_lower(), ""]] if not k.has("machine") else [["", "its crew", ""]])
	_line("Attack", [["", UiTheme.plain(Squad.blow(k["attack"]) * s.might), "damage a second"]])
	_line("Armour", [["", "%d%%" % int(k["armour"] * 100), "of every blow"]])
	if mine:
		if not game.economy.sandbox:
			_line("Upkeep", [["gold", UiTheme.plain(Squad.upkeep(s.kind)), "a minute"]])
		for t: int in k["people"]:
			_line("Home", [["person%d" % t, str(int(k["people"][t])), "from %s" % game.world.islands[s.home]["name"]]])

extends SceneTree
## Every icon of the game has its own hand-drawn picture: goods, buildings, fields, people, gods, soldiers, ships,
## signs and markers. Pictures are found by a building's shown name, then its id (but not when the id is a good),
## and are fitted to the size they are drawn at.

var failures := 0
var seen := {}  # the bytes of a picture -> whose it is


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


## Paint that runs into the edge of the picture without its dark outline: something was cut off there.
func cut(img: Image) -> bool:
	var n := img.get_width()
	for line: Array in [[Vector2i.ZERO, Vector2i(1, 0)], [Vector2i(0, n - 1), Vector2i(1, 0)], [Vector2i.ZERO, Vector2i(0, 1)], [Vector2i(n - 1, 0), Vector2i(0, 1)]]:
		var open := 0
		for k in n:
			var c := img.get_pixelv(line[0] + line[1] * k)
			open += int(c.a > 0.4 and c.get_luminance() > 0.3)
		if open > 2:
			return true
	return false


## There is a picture under one of these names, 64 wide or a little more (the player's own house is larger), used by nothing else.
func picture(names: Array, what: String) -> void:
	var img: Variant = Art.own_icon(names)
	check(img != null, "%s has a picture (%s.png)" % [what, names[0]])
	if img == null:
		return
	check((img.get_width() == img.get_height() and img.get_width() >= 64 and img.get_width() <= 76) or names[0] == "house", "%s is square, 64 wide or a little more" % what)
	check(not cut(img), "%s has its whole outline: nothing is cut off at the edge of the picture" % what)
	var bytes: PackedByteArray = img.get_data()
	check(not seen.has(bytes) or seen[bytes] == names[0], "%s doesn't share its picture with %s" % [what, seen.get(bytes, "")])
	seen[bytes] = names[0]


func _init() -> void:
	check(Art.icon_names("olivegrove", "Olive grove", []) == ["olive_grove", "olive_grove", "olivegrove"], "olive grove by name")
	check("harbor" in Art.icon_names("warehouse", "Harbour", []), "harbour also as harbor")
	check("flax" not in Art.icon_names("flax", "Flax field", ["flax"]), "flax.png is the good, not the field")
	check(Art.icon_names("bathhouse", "Bathhouse (Balaneion)", [])[0] == "bathhouse", "the Greek name in brackets is left out")
	check(Art.icon_names("architects", "Architects' guild (Architektones)", [])[0] == "architects_guild", "no apostrophe in a file name")
	check(Art.icon_names("jadehouse", "House", []) == ["jadehouse"], "the Jade isles' house doesn't show the Greek one")

	var goods: Array = load("res://scripts/main.gd").GOODS
	for g in goods + ["gold"]:
		picture([g], g)
	var w := World.new()
	w.load_types()
	for id in w.types:  # every building, and the fields and pastures that belong to one
		picture(Art.icon_names(id, w.types[id]["name"], goods), id)
	w.fill(4, 4, World.T.GRASS)
	var e := Economy.new(w)
	for tier in e.tiers:
		picture(["person%d" % tier], e.tiers[tier]["name"])
		check(BottomBar.ROBES.has(tier), "%s have a colour on their numeral" % e.tiers[tier]["name"])
	for god in e.gods:
		picture(["god_" + god], god)
	for kind in Squad.KINDS:
		picture(["squad_" + kind], kind)
	for kind in Ship.KINDS:
		picture(["ship_" + kind], kind)
	for id in BottomBar.TOOLS + ["build", "ships", "soldiers", "production", "storage", "trade"]:
		picture(["sign_" + BottomBar.SIGNS.get(id, id)], "the sign %s" % id)
	for kind in ["warn", "up", "badge", "sign_pin"]:
		picture([kind], "the marker " + kind)

	check(Art.icon("grain").get_width() == 44, "an icon drawn 22 wide is fitted to 44")
	check(Art.icon("grain", 40).get_width() == 64, "a large one keeps all its pixels")
	check(Art.icon("ship_trade", 76).get_width() == 128, "one drawn larger than it is gets whole pixels doubled")
	var disc: Image = Art.badge("wood").get_image()
	check(disc.get_size() == Vector2i(64, 64) and disc.get_pixel(3, 3).a == 0.0 and disc.get_pixel(60, 60).a == 0.0, "the good stays inside its round badge")
	check(Art.held_badge("wood", 2, 5).get_height() == 82, "five coins fit over the badge")
	print("tests: %d failure(s)" % failures)
	quit(failures)

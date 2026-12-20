class_name Art
## Every icon is a hand-drawn picture in assets/icons/: goods (grain.png), buildings by their shown name
## (olive_grove.png), people (person1.png), gods (god_athena.png), soldiers (squad_archers.png), ships
## (ship_trade.png), the bar's signs (sign_move.png) and the round markers (warn.png, up.png).
## This finds them and fits them to the size they are drawn at. tools/icons/ has the scripts that paint them.

static var _cache := {}


## A picture from assets/icons/, tried under each name in order, or null.
static func own_icon(names: Array) -> Variant:
	for n: String in names:
		var f := "res://assets/icons/%s.png" % n
		if FileAccess.file_exists(f):  # the file itself: a new picture shows without importing it first
			return Image.load_from_file(ProjectSettings.globalize_path(f))
		if ResourceLoader.exists(f):  # an exported game only carries the imported picture
			var img: Image = (load(f) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			return img
	return null


## The file names a building's icon may have: its shown name ("Olive grove" -> olive_grove, also harbor for
## Harbour, no apostrophe in architects_guild), then its id unless that is a good's name (flax.png is the good,
## not the field).
static func icon_names(id: String, shown: String, goods: Array) -> Array:
	if id == "jadehouse":  # shown as "House" too, but house.png is the Greek one
		return [id]
	if id == "flax":  # the farm shows its field
		return ["flax_field"]
	var n := shown.get_slice("(", 0).strip_edges().to_lower().replace(" ", "_").replace("-", "_").replace("'", "")
	var names := [n, n.replace("our", "or")]
	if id not in goods:
		names.append(id)
	return names


## A picture scaled to suit being drawn px wide: down to twice that size, so the screen halves it at most and thin
## lines neither break up nor blur; or doubled in whole pixels when it will be drawn larger than it is.
static func fitted(img: Image, px: int) -> Image:
	var w := px * 2
	var out: Image = img.duplicate()
	if img.get_width() < px * 1.2:
		out.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	elif img.get_width() > w * 1.2:
		out.convert(Image.FORMAT_RGBA8)
		out.fix_alpha_edges()
		out.resize(w, roundi(float(img.get_height()) * w / img.get_width()), Image.INTERPOLATE_LANCZOS)
	return out


## The icon of a good, person, god, squad, ship, sign or marker, to be drawn about px wide.
static func icon(name: String, px := 22) -> Texture2D:
	var key := "%s_%d" % [name, px]
	if not _cache.has(key):
		var img: Variant = own_icon([name])
		if img == null:
			push_warning("assets/icons/%s.png is missing" % name)
			img = own_icon(["badge"])  # an empty disc in its place
		_cache[key] = ImageTexture.create_from_image(fitted(img, px))
	return _cache[key]


## A marker (warn, up) for the signs over the buildings, sharp at any size.
static func sign(name: String) -> Texture2D:
	var key := "sign_" + name
	if not _cache.has(key):
		_cache[key] = _smooth(own_icon([name]))
	return _cache[key]


static func _smooth(img: Image) -> Texture2D:
	img.convert(Image.FORMAT_RGBA8)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A good on a round parchment badge in a bronze ring, shown over the buildings that make it.
static func badge(good: String) -> Texture2D:
	var key := "badge_" + good
	if not _cache.has(key):
		var img: Image = own_icon(["badge"])
		var pic := icon(good, 21).get_image()  # 42 px: inside the ring
		pic.convert(Image.FORMAT_RGBA8)
		img.blend_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), (img.get_size() - pic.get_size()) / 2)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## The badge with a row of coins over it (problem markers sit below): n of `of` filled, the goods waiting for a carrier.
static func held_badge(good: String, n: int, of: int) -> Texture2D:
	var key := "held_%s_%d_%d" % [good, n, of]
	if not _cache.has(key):
		var disc: Image = badge(good).get_image()
		var w := disc.get_width()
		var img := Image.create(w, disc.get_height() + 18, false, Image.FORMAT_RGBA8)
		img.blit_rect(disc, Rect2i(Vector2i.ZERO, disc.get_size()), Vector2i(0, 18))
		var step := 12
		var x0 := w / 2 - (of - 1) * step / 2
		img.fill_rect(Rect2i(x0 - 8, 1, (of - 1) * step + 16, 15), Color("2c2322"))  # a dark bar behind the coins
		for k in of:
			var c := Vector2(x0 + k * step, 8)
			for y in range(int(c.y) - 5, int(c.y) + 6):
				for x in range(int(c.x) - 5, int(c.x) + 6):
					var d := Vector2(x, y) - c
					if d.length() <= 4.6:
						var lit := d.x + d.y  # light from the top left, as on the icons
						var gold := Color("fcdc78") if lit < -2.5 else Color("f0bc48") if lit < 2.5 else Color("a8742a")
						img.set_pixel(x, y, gold if k < n else Color("5a4a3c") if lit < 2.5 else Color("463a30"))
		_cache[key] = _smooth(img)
	return _cache[key]

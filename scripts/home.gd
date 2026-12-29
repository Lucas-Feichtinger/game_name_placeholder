extends Control
## The home screen, which the game opens on (user, 2026-12-23): a picture of a harbour town and down its middle, from top
## to bottom, a banner with the game's name and the buttons. New game goes through its steps here (game_setup.gd), Load
## and Settings show the pages of the game menu. What is picked goes to the game in World.next.
## With arguments for the game (--screenshot, --map ...) it steps aside at once.

const GameSetup := preload("res://scripts/game_setup.gd")
const HoverCard := preload("res://scripts/hover_card.gd")
const Keys := preload("res://scripts/keys.gd")
const Net := preload("res://scripts/net.gd")
const PICTURE := "res://assets/home.webp"
const GAME := "res://scenes/main.tscn"
const SCENE := "res://scenes/home.tscn"
const DRIFT := 0.05  # how much of the picture lies outside the window, for it to drift slowly

var card: HoverCard  # explains the buttons of the menu pages
var menu: GameMenu
var setup: GameSetup
var banner: Control
var buttons := {}
var _ui: Control      # everything over the picture; made again when the colour of the panels changes
var _picture: TextureRect
var _shade := ColorRect.new()
var _time := 0.0
var _going := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().auto_accept_quit = true  # the game takes that over while it runs
	var wrong: Array[String] = []
	World.rules(wrong)
	if wrong or OS.get_cmdline_user_args():  # the game itself says what is wrong
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	Settings.read()
	UiTheme.paint(Settings.of("panels"))
	_picture = picture()
	add_child(_picture)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.color = Color(0.03, 0.06, 0.1, 0.0)
	add_child(_shade)
	_build()
	get_tree().root.size_changed.connect(resize)
	Settings.apply(self)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)
	ResourceLoader.load_threaded_request(GAME)  # so that the game is there sooner


## The picture behind everything, also while a map is being made (main.gd).
static func picture() -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(PICTURE)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.anchor_left = -DRIFT * 0.5
	t.anchor_top = -DRIFT * 0.5
	t.anchor_right = 1.0 + DRIFT * 0.5
	t.anchor_bottom = 1.0 + DRIFT * 0.5
	return t


## What is seen while the game gets ready: the picture and one line on the banner.
static func waiting(says: String) -> CanvasLayer:
	var over := CanvasLayer.new()
	over.layer = 100
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.build()
	over.add_child(root)
	root.add_child(picture())
	var b := Banner.new()
	root.add_child(b)
	b.lay_out()
	var l := UiTheme.title(says, 24)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	return over


## What the wait is called for what was asked for.
static func wait_words(next: Dictionary) -> String:
	return "Loading your town" if next.has("load") else "Sailing to your friend" if next.has("guest") else "Shaping the islands"


func _build(open_page := "", tab := "") -> void:
	if _ui:
		_ui.queue_free()
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = UiTheme.build()
	add_child(_ui)
	banner = Control.new()
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(banner)

	var band := Banner.new()
	banner.add_child(band)
	band.lay_out()
	var col := UiTheme.column(12)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, Banner.EDGE + 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_child(col)
	var name_ := UiTheme.title(title(), 46)
	var room := Banner.WIDE - 2.0 * (Banner.EDGE + 14)
	var px := 46
	for word in title().split(" "):  # as large as its longest word has room for
		while px > 18 and name_.get_theme_font("font").get_string_size(word.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
	name_.add_theme_font_size_override("font_size", px)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_.custom_minimum_size.x = room
	col.add_child(name_)
	var gap := Control.new()
	gap.custom_minimum_size.y = 26
	col.add_child(gap)
	buttons.clear()
	var last := newest()
	if last:
		_button(col, "continue", "Continue", func() -> void: load_game(last["path"]), "%s  ·  %s" % [last["title"], GameMenu._when(last["time"])] if last.get("title", "") else GameMenu._when(last["time"]))
	_button(col, "new", "New game", new_game)
	if last:
		_button(col, "load", "Load game", show_page.bind("load"))
	_button(col, "multi", "Multiplayer", show_page.bind("multi"))
	_button(col, "settings", "Settings", show_page.bind("settings"))
	_button(col, "quit", "Quit", get_tree().quit)
	UiTheme.primary(buttons["continue" if last else "new"])

	setup = GameSetup.new()
	setup.visible = false
	setup.on_start = start
	setup.on_leave = back
	_ui.add_child(setup)
	card = HoverCard.new()
	card.setup(self, null)
	menu = GameMenu.new()
	menu.home = true
	menu.setup(self)
	_ui.add_child(menu)
	_ui.add_child(card)
	card.on(setup.shut_button, func() -> Dictionary: return HoverCard.plain("Back", "", "Esc"))
	if open_page:
		menu._tab = tab
		show_page(open_page)


func _button(into: Container, id: String, text: String, act: Callable, under := "") -> void:
	var b := UiTheme.button(text, act)
	b.add_theme_font_override("font", UiTheme.TITLE_FONT)
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size.y = 50
	into.add_child(b)
	buttons[id] = b
	if under:  # two lines: what it does and with which town
		b.text = ""
		b.custom_minimum_size.y = 64
		var col := UiTheme.column(0)
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(col)
		for l: Label in [UiTheme.title(text, 19), UiTheme.small(under)]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_color_override("font_color", UiTheme.ON_CHOSEN if l.text == text else Color(UiTheme.ON_CHOSEN, 0.75))
			col.add_child(l)


## The game's name as it is called in the project settings.
static func title() -> String:
	return str(ProjectSettings.get_setting("application/config/name")).replace("_", " ").capitalize()


## The newest save that can be loaded: what is in it and its path, or {}.
static func newest() -> Dictionary:
	for p in SaveGame.all():
		var d := SaveGame.head(p)
		if d["ok"]:
			d["path"] = p
			return d
	return {}


func _process(dt: float) -> void:
	if _picture == null:
		return
	_time += dt  # a slow drift, like a boat at anchor
	_picture.position = -size * DRIFT * 0.5 + Vector2(sin(_time * 0.11), sin(_time * 0.083)) * size * DRIFT * 0.45
	var dim := 0.5 if setup.visible or menu.visible else 0.0
	_shade.color.a = move_toward(_shade.color.a, dim, dt * 3.0)


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo) or _going or _ui == null:
		return
	if Keys.hit("full_screen", e):
		Settings.pick("full_screen", not Settings.of("full_screen"))
		Settings.apply(self)
		Settings.write()
		return
	match e.keycode:
		KEY_ESCAPE:
			if menu.visible:
				menu.close()
			elif setup.visible:
				setup.back()
		KEY_ENTER, KEY_KP_ENTER:
			if setup.visible:
				setup.next()


# --- what the buttons do -----------------------------------------------------------

func new_game() -> void:
	banner.visible = false
	setup.open()


func show_page(id: String) -> void:
	banner.visible = false
	menu.open(id)


## A page or the setup was closed.
func back() -> void:
	banner.visible = true
	Net.open_next = false
	if is_instance_valid(Net.here) and Net.here.state in [Net.JOINING, Net.LOST, Net.CHOOSING]:
		Net.here.stop()


## On to the game: `next` as main.gd takes it.
func start(next: Dictionary) -> void:
	if _going:
		return
	_going = true
	World.next = next
	add_child(waiting(wait_words(next)))
	for f in 3:
		await get_tree().process_frame
	if get_tree().current_scene == self:  # a test looks at World.next itself
		get_tree().change_scene_to_file(GAME)


func load_game(path: String) -> void:
	var next := SaveGame.way_to(path)
	if next.is_empty():
		show_page("load")
		menu._say("This save is damaged or from an older version and can't be loaded.")
		menu.show_page("load")
		return
	start(next)


# --- what the pages of the game menu and the settings ask of a game ---------------------

func at_stake() -> bool:
	return false


## The panels have other colours.
func repaint_hud() -> void:
	var tab := menu._tab
	menu.queue_free()
	_build("settings", tab)


func resize() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	if win.y > 0.0:
		get_tree().root.content_scale_factor = CameraRig.hud_scale(win, Settings.of("ui_scale"))


## The band down the window: parchment between two borders with a Greek key.
class Banner extends Control:
	const WIDE := 340.0
	const EDGE := 20.0  # a border
	const KEY := 10.0   # height of the key in it

	func lay_out() -> void:
		anchor_bottom = 1.0
		anchor_left = 0.5
		anchor_right = 0.5
		offset_left = -WIDE * 0.5
		offset_right = WIDE * 0.5

	func _draw() -> void:
		for k in 6:  # its shadow on the picture
			draw_rect(Rect2(-3.0 * k, 0, size.x + 6.0 * k, size.y), Color(0, 0, 0, 0.07))
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.PANEL, 0.97))
		var c := UiTheme.PANEL.lerp(UiTheme.FRAME, 0.12) if UiTheme.light else UiTheme.TITLE
		var w := KEY * 1.6
		draw_set_transform_matrix(Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2(size.x, 0)))  # drawn lying: x runs down the window
		for y: float in [0.0, size.x - EDGE]:
			draw_rect(Rect2(0, y, size.y, EDGE), UiTheme.FRAME)
			var x := fposmod(size.y * 0.5, w) - w  # the same above and below the middle
			while x < size.y + w:
				var line := PackedVector2Array()
				for p: Vector2 in [Vector2(0, KEY), Vector2(0, 0), Vector2(KEY * 1.2, 0), Vector2(KEY * 1.2, KEY * 0.7), Vector2(KEY * 0.5, KEY * 0.7), Vector2(KEY * 0.5, KEY * 0.36), Vector2(KEY * 0.8, KEY * 0.36)]:
					line.append(Vector2(x, y + 5.0) + p)
				draw_polyline(line, c, 1.5)
				draw_line(Vector2(x, y + 5.0 + KEY), Vector2(x + w, y + 5.0 + KEY), c, 1.5)
				x += w

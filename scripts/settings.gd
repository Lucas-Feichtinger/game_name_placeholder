class_name Settings
## What the player picked in the game menu, kept in user://settings.cfg between starts. ROWS says all there is to say
## about a setting: the page it stands on, its name, a line about it, its choices and the one picked at first.
## The menu shows the rows as they are here; apply() hands the choices to whatever they change, at once.

const PATH := "user://settings.cfg"
const PAGES := ["Graphics", "Screen", "Game"]
const ROWS := {
	"far_detail": {"page": "Graphics", "name": "Picture when zoomed out", "first": 2,
		"about": "How fine the pixels get when you zoom far out. Sharp looks best and is the most work for the graphics card.",
		"choices": [[0, "Pixelated"], [1, "Finer"], [2, "Sharp"]]},
	"pixel_look": {"page": "Graphics", "name": "Pixels up close", "first": -1,  # a new name: "pixels" was saved by the older game
		"about": "Grow: zooming in makes the pixels bigger, so everything keeps its look. The others keep them one size on the screen.",
		"choices": [[-1, "Grow"], [540, "Small"], [340, "Normal"], [240, "Big"]]},
	"shadows": {"page": "Graphics", "name": "Shadows", "first": 8192,
		"about": "Crisp shadows take more graphics memory.",
		"choices": [[0, "Off"], [2048, "Simple"], [4096, "Good"], [8192, "Crisp"]]},
	"plants": {"page": "Graphics", "name": "Grass and flowers", "first": 1,
		"about": "Low plants only. Trees and fields always stay.",
		"choices": [[4, "Few"], [2, "Half"], [1, "All"]]},
	"outlines": {"page": "Graphics", "name": "Dark outlines", "first": true,
		"about": "The dark line round houses, people and rocks.",
		"choices": [[false, "Off"], [true, "On"]]},
	"clouds": {"page": "Graphics", "name": "Cloud shadows", "first": true,
		"about": "The shade of clouds drifting over land and sea.",
		"choices": [[false, "Off"], [true, "On"]]},
	"full_screen": {"page": "Screen", "name": "Window", "first": false,
		"about": "F11 switches too.",
		"choices": [[false, "Window"], [true, "Full screen"]]},
	"ui_scale": {"page": "Screen", "name": "Size of the panels", "first": 1.0,
		"about": "Bars, menus and text. They never outgrow the window.",
		"choices": [[0.85, "Small"], [1.0, "Normal"], [1.15, "Large"], [1.3, "Huge"]]},
	"panels": {"page": "Screen", "name": "Colour of the panels", "first": "parchment",
		"about": "Bars, menus and cards.",
		"choices": [["parchment", "Parchment"], ["charcoal", "Charcoal"], ["terracotta", "Terracotta"]]},
	"vsync": {"page": "Screen", "name": "V-Sync", "first": true,
		"about": "Draws in step with your screen, so the picture never tears.",
		"choices": [[false, "Off"], [true, "On"]]},
	"fps_limit": {"page": "Screen", "name": "Frame limit", "first": 0,
		"about": "A limit keeps a laptop cooler and quieter.",
		"choices": [[30, "30"], [60, "60"], [120, "120"], [0, "No limit"]]},
	"show_fps": {"page": "Screen", "name": "Show FPS", "first": false,
		"about": "Frames per second, in the bottom right corner. Under 30 the game feels slow.",
		"choices": [[false, "Off"], [true, "On"]]},
	"pan_speed": {"page": "Game", "name": "Camera speed", "first": 1.0,
		"about": "How fast WASD and the arrow keys move the camera.",
		"choices": [[0.6, "Slow"], [1.0, "Normal"], [1.6, "Fast"]]},
	"zoom_speed": {"page": "Game", "name": "Zoom speed", "first": 1.15,
		"about": "How far one step of the mouse wheel goes.",
		"choices": [[1.08, "Slow"], [1.15, "Normal"], [1.25, "Fast"]]},
	"autosave": {"page": "Game", "name": "Autosave", "first": 300,
		"about": "How often the game saves by itself. It never touches your own saves.",
		"choices": [[120, "2 min"], [300, "5 min"], [600, "10 min"], [0, "Off"]]},
}
## One click for all that costs speed.
const QUALITY := {
	"Fast": {"far_detail": 0, "shadows": 2048, "plants": 4},
	"Balanced": {"far_detail": 1, "shadows": 4096, "plants": 2},
	"Best": {"far_detail": 2, "shadows": 8192, "plants": 1},
}

static var values := {}


static func of(key: String) -> Variant:
	return values.get(key, ROWS[key]["first"])


static func pick(key: String, value: Variant) -> void:
	values[key] = value


static func pick_quality(name: String) -> void:
	values.merge(QUALITY[name], true)


## Which of the three the choices add up to, or "" for a mix of one's own.
static func quality() -> String:
	for name: String in QUALITY:
		if QUALITY[name].keys().all(func(k: String) -> bool: return of(k) == QUALITY[name][k]):
			return name
	return ""


static func reset() -> void:
	values.clear()


## Reads the file. What is missing, or no choice any more, is as at first.
static func read(path := PATH) -> void:
	values.clear()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	for key: String in ROWS:
		var v: Variant = cfg.get_value("settings", key, ROWS[key]["first"])
		for choice: Array in ROWS[key]["choices"]:
			if typeof(v) == typeof(choice[0]) and v == choice[0]:
				values[key] = v


static func write(path := PATH) -> void:
	var cfg := ConfigFile.new()
	for key: String in ROWS:
		cfg.set_value("settings", key, of(key))
	cfg.save(path)


static func apply(game: Node) -> void:
	if of("panels") != UiTheme.palette:
		UiTheme.paint(of("panels"))
		game.repaint_hud()
	var rig: CameraRig = game.rig
	rig.far_detail = of("far_detail")
	rig.rows = of("pixel_look")
	rig.ui_scale = of("ui_scale")
	rig.pan_speed = of("pan_speed")
	rig.zoom_step = of("zoom_speed")
	rig.show_outlines(of("outlines"), of("clouds"))
	rig.resize()
	var shadows: int = of("shadows")
	game.sun.shadow_enabled = shadows > 0
	if shadows > 0:
		RenderingServer.directional_shadow_atlas_set_size(shadows, true)
	TerrainChunk.thin_out(of("plants"))
	Engine.max_fps = of("fps_limit")
	game.hud.fps.visible = of("show_fps")
	var vsync := DisplayServer.VSYNC_ENABLED if of("vsync") else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)
	var full: bool = of("full_screen")
	if full != (DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]):  # a maximised window stays one
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

class_name Settings
## What the player picked in the game menu, kept in user://settings.cfg between starts. ROWS says all there is to say
## about a setting: the page it stands on, its name, a line about it, its choices and the one picked at first.
## The menu shows the rows as they are here; apply() hands the choices to whatever they change, at once.

const Keys := preload("res://scripts/keys.gd")
const BattleFx := preload("res://scripts/battle_fx.gd")
const Sounds := preload("res://scripts/sounds.gd")
const PATH := "user://settings.cfg"
const PAGES := ["Graphics", "Screen", "Game", "Controls"]  # the last one has no rows: the game menu lists the keys there
const ROWS := {
	"far_detail": {"page": "Graphics", "name": "Picture when zoomed out", "first": 2,
		"about": "How fine the pixels get when you zoom far out. Sharp looks best and is the most work for the graphics card.",
		"choices": [[0, "Pixelated"], [1, "Finer"], [2, "Sharp"]]},
	"close_pixels": {"page": "Graphics", "name": "Pixels up close", "first": -2,  # a new name: older games saved "pixels" and "pixel_look"
		"about": "Fine and Coarse: zooming in makes the pixels bigger, a little or a lot. The others keep them one size on the screen.",
		"choices": [[-2, "Fine"], [-1, "Coarse"], [540, "Small"], [340, "Normal"], [240, "Big"]]},
	"shadow_map": {"page": "Graphics", "name": "Shadows", "first": 4096,  # a new name: older games saved "shadows", at first Crisp
		"about": "Crisp ones look nearly the same as good ones, but are much more work for the graphics card.",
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
		"about": "The whole screen or a window. A key does it too, see Controls.",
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
	"blood": {"page": "Game", "name": "Blood", "first": true,
		"about": "Wounds bleed and the fallen lie in it. Without it battles show dust and sparks only.",
		"choices": [[false, "Off"], [true, "On"]]},
	"minimap": {"page": "Game", "name": "Small map", "first": true,
		"about": "Bottom left: all islands in the colours of their players. Click on it to go there.",
		"choices": [[false, "Off"], [true, "On"]]},
	"sound": {"page": "Game", "name": "Sound", "first": 0.7,
		"about": "How loud the game is.",
		"choices": [[0.0, "Off"], [0.35, "Quiet"], [0.7, "Normal"], [1.0, "Loud"]]},
	"around": {"page": "Game", "name": "Surroundings", "first": 1.0,
		"about": "Wind, sea, animals and workshops, heard up close.",
		"choices": [[0.0, "Off"], [0.5, "Quiet"], [1.0, "Normal"], [1.8, "Loud"]]},
	"autosave": {"page": "Game", "name": "Autosave", "first": 300,
		"about": "How often the game saves by itself. It never touches your own saves.",
		"choices": [[120, "2 min"], [300, "5 min"], [600, "10 min"], [0, "Off"]]},
}
## One click for all that costs speed.
const QUALITY := {
	"Fast": {"far_detail": 0, "shadow_map": 2048, "plants": 4},
	"Balanced": {"far_detail": 1, "shadow_map": 4096, "plants": 2},
	"Best": {"far_detail": 2, "shadow_map": 4096, "plants": 1},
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
	Keys.reset()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	Keys.read(cfg)
	for key: String in ROWS:
		var v: Variant = cfg.get_value("settings", key, ROWS[key]["first"])
		if key == "shadow_map" and not cfg.has_section_key("settings", key):
			var was: Variant = cfg.get_value("settings", "shadows", 8192)  # its name in older games, where Crisp was only the first choice
			v = v if was is int and was == 8192 else was
		for choice: Array in ROWS[key]["choices"]:
			if typeof(v) == typeof(choice[0]) and v == choice[0]:
				values[key] = v


static func write(path := PATH) -> void:
	var cfg := ConfigFile.new()
	for key: String in ROWS:
		cfg.set_value("settings", key, of(key))
	Keys.write(cfg)
	cfg.save(path)


## `game`: the running game, or the home screen, which has no world to change.
static func apply(game: Node) -> void:
	if of("panels") != UiTheme.palette:
		UiTheme.paint(of("panels"))
		game.repaint_hud()
	if "world" in game:
		_apply_world(game)
	else:
		game.resize()
	Engine.max_fps = of("fps_limit")
	BattleFx.blood = of("blood")
	AudioServer.set_bus_mute(0, of("sound") <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(of("sound"), 0.001)))
	AudioServer.set_bus_mute(Sounds.bus(), of("around") <= 0.0)
	AudioServer.set_bus_volume_db(Sounds.bus(), linear_to_db(maxf(of("around"), 0.001)))
	var vsync := DisplayServer.VSYNC_ENABLED if of("vsync") else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)
	var full: bool = of("full_screen")
	if full != (DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]):  # a maximised window stays one
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)


static func _apply_world(game: Node) -> void:
	var rig: CameraRig = game.rig
	rig.far_detail = of("far_detail")
	rig.rows = of("close_pixels")
	rig.ui_scale = of("ui_scale")
	rig.pan_speed = of("pan_speed")
	rig.zoom_step = of("zoom_speed")
	rig.show_outlines(of("outlines"), of("clouds"))
	rig.resize()
	var shadows: int = of("shadow_map")
	game.sun.shadow_enabled = shadows > 0
	if shadows > 0:
		RenderingServer.directional_shadow_atlas_set_size(shadows, true)
	TerrainChunk.thin_out(of("plants"))
	game.hud.fps.visible = of("show_fps")
	game.hud.map.visible = of("minimap")

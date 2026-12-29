extends SceneTree
## Run: godot --headless --path . --script res://tests/test_classes.gd   (exit code = number of failures)
## play.bat starts the game without the editor, and only the editor learns new class_names. A script with a new one
## keeps the game from starting (2026-12-23), though every test passes after an import. New scripts are preloaded.

const KNOWN := ["Army", "Art", "BottomBar", "Bridges", "CameraRig", "Crops", "Economy", "GameMenu", "Hud", "IslandMaker", "Land", "Logistics",
	"Models", "PixelArt", "ProductionScreen", "RiverView", "Rocks", "SaveGame", "Sea", "SeaFights", "Settings", "SettlePanel", "Ship", "Shipyard",
	"Smoke", "Squad", "StoragePanel", "TerrainChunk", "Tile", "UiTheme", "Wild", "Worker", "World"]


func _init() -> void:
	var failures := 0
	for dir: String in ["res://scripts/", "res://scripts/models/", "res://scripts/models/grown/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				for line in FileAccess.get_file_as_string(dir + f).split("\n").slice(0, 12):
					if line.begins_with("class_name ") and line.get_slice(" ", 1).strip_edges() not in KNOWN:
						failures += 1
						push_error("FAIL: %s has a new class_name: preload it instead" % f)
	print("tests: %d failure(s)" % failures)
	quit(failures)

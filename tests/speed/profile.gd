extends "res://tests/speed/measure.gd"
## measure.gd, with Godot's own script profiler switched on round each taking. Start with -d.
func start() -> void:
	super.start()
	EngineDebugger.profiler_enable("scripts", true)

func done(part: String, what: String, more := {}) -> void:
	EngineDebugger.profiler_enable("scripts", false)
	print("=== ", part, " ", what, " frames ", frames.size())
	super.done(part, what, more)

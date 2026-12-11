extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.size() != 1 or DisplayServer.get_name() != "Wayland":
		printerr("The window-mode probe requires one scenario and native Wayland.")
		quit(2)
		return

	var scenario := arguments[0]
	root.title = "Plainroot Wayland Probe " + scenario
	await create_timer(0.75).timeout
	report(scenario, "initial")
	var starts_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if scenario != "startup-fullscreen" and starts_fullscreen:
		printerr("The compositor started the runtime probe fullscreen.")
		quit(2)
		return
	match scenario:
		"startup-fullscreen": pass
		"runtime-fullscreen", "runtime-maximized-fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"runtime-minimize", "runtime-maximized-minimize":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
		_:
			printerr("Unknown window-mode scenario.")
			quit(2)
			return

	await create_timer(1.0).timeout
	report(scenario, "final")
	quit()

func report(scenario: String, stage: String) -> void:
	var modes := ["windowed", "minimized", "maximized", "fullscreen", "exclusive-fullscreen"]
	var mode := DisplayServer.window_get_mode()
	var size := DisplayServer.window_get_size()
	print("PROBE %s %s driver=%s mode=%s size=%dx%d" % [
		scenario, stage, DisplayServer.get_name(), modes[mode], size.x, size.y,
	])

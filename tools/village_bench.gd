extends SceneTree
## Run in the project with --disable-vsync --resolution 1280x720 --script <absolute script path>.
## User options: --captures=<absolute directory> for PNGs, --crops for the late-season sweep.

const FIXED_DELTA := 1.0 / 60.0
const WARMUP_FRAMES := 24
const SAMPLE_FRAMES := 100
const FARM_TARGET := Vector3(3.25, 0.0, 1.7)

var village_scene: PackedScene
var first_frame_ms: float


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		_fail("The village benchmark requires a window and a renderer.")
		return
	# Window decorations can shrink a 720p client area on a laptop display.
	root.borderless = true
	root.size = Vector2i(1280, 720)
	var cases := [[1, 5], [15, 5], [57, 13]]
	var captures := ""
	for arg in OS.get_cmdline_user_args():
		if arg == "--crops":
			cases = [[14, 5], [70, 13], [71, 13]]
		if arg.begins_with("--captures="):
			captures = arg.trim_prefix("--captures=")
			if not captures.is_absolute_path() or DirAccess.make_dir_recursive_absolute(captures) != OK:
				_fail("Cannot create capture directory: " + captures)
				return
	var startup_usec := Time.get_ticks_usec()
	village_scene = load("res://main.tscn")
	if village_scene == null:
		_fail("Cannot load the village scene.")
		return
	for scenario in cases:
		var expected_day: int = scenario[0]
		var expected_households: int = scenario[1]
		for speed in [1.0, 4.0]:
			var game = _new_village()
			if first_frame_ms == 0.0:
				await RenderingServer.frame_post_draw
				first_frame_ms = (Time.get_ticks_usec() - startup_usec) / 1000.0
			if expected_day in [15, 71]:
				game._simulate_days(expected_day - 2, true)
				_start_harvest(game)
			elif expected_day > 1:
				game._simulate_days(expected_day - 1, true)
			if game.families.size() != expected_households or game.day != expected_day or game.event_open:
				_fail("Unexpected benchmark state on day %d with %d households." % [game.day, game.families.size()])
				return
			await _measure(game, speed)
			if root.size != Vector2i(1280, 720):
				_fail("Viewport resized during measurement.")
				return
			game.queue_free()
			await process_frame
	if not captures.is_empty() and not await _capture_views(captures):
		return
	quit()


func _new_village() -> Node:
	var game = village_scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game._appoint_mayor("marta", true)
	return game


func _measure(game, speed: float) -> void:
	var start_day: int = game.day
	var weather: String = game.weather
	var households: int = game.families.size()
	var seed: int = game.rng.seed
	game._set_speed(speed)
	_set_camera(game, 0.0)
	# Warm the rendered view before advancing the fixed-tick sweep.
	for frame in WARMUP_FRAMES:
		await RenderingServer.frame_post_draw
	var frame_times: Array[float] = []
	var draw_calls: Array[float] = []
	var primitives: Array[float] = []
	var previous_usec := Time.get_ticks_usec()
	for frame in SAMPLE_FRAMES:
		await process_frame
		_set_camera(game, float(frame) / (SAMPLE_FRAMES - 1))
		game._process(FIXED_DELTA)
		await RenderingServer.frame_post_draw
		var frame_usec := Time.get_ticks_usec()
		frame_times.append((frame_usec - previous_usec) / 1000.0)
		previous_usec = frame_usec
		draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	frame_times.sort()
	draw_calls.sort()
	primitives.sort()
	print("VILLAGE_BENCH ", JSON.stringify({
		"device": RenderingServer.get_video_adapter_name(),
		"resolution": "%dx%d" % [root.size.x, root.size.y],
		"renderer": ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"seed": seed,
		"day": start_day,
		"weather": weather,
		"households": households,
		"speed": speed,
		"frames": SAMPLE_FRAMES,
		"frame_ms_median": _median(frame_times),
		"frame_ms_p95": frame_times[ceili(frame_times.size() * 0.95) - 1],
		"draw_calls_median": _median(draw_calls),
		"primitives_median": _median(primitives),
		"process_static_peak_bytes": int(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)),
		"scene_first_frame_ms": first_frame_ms,
	}))


func _set_camera(game, sweep: float) -> void:
	game.cam_size = lerpf(8.0, 18.0, sweep)
	game.cam_target = FARM_TARGET.lerp(Vector3.ZERO, sweep)
	game._update_camera()


func _median(samples: Array[float]) -> float:
	var middle := samples.size() >> 1
	if samples.size() % 2 == 0:
		return (samples[middle - 1] + samples[middle]) / 2.0
	return samples[middle]


func _capture_views(directory: String) -> bool:
	var game = _new_village()
	if not await _save_capture(directory.path_join("opening.png")):
		return false
	game._simulate_days(13, true)
	# The fast-forward skips real-time expiry of the day 9 raid reminder.
	game.toast_label.hide()
	game._handle_left_click(game._buildings_of_type("farm")[0].key)
	if not await _save_capture(directory.path_join("village-day14.png")):
		return false
	_set_camera(game, 0.0)
	game._update_ui(true)
	if not await _save_capture(directory.path_join("growing-day14.png")):
		return false
	_start_harvest(game)
	for frame in roundi(1.8 / FIXED_DELTA):
		game._process(FIXED_DELTA)
	game._update_ui(true)
	if not await _save_capture(directory.path_join("harvest-day15.png")):
		return false
	game.cam_size = 13.5
	game.cam_target = Vector3.ZERO
	game._update_camera()
	if not await _save_capture(directory.path_join("village-day15.png")):
		return false
	game.cam_pitch = 0.56
	game.cam_size = 5.0
	game.cam_target = Vector3(2.8, 0.25, 1.5)
	game._update_camera()
	return await _save_capture(directory.path_join("carrier.png"))


func _start_harvest(game) -> void:
	# Apply the harvest before walking through the day at the benchmark's fixed tick.
	game.day += 1
	game._auto_policy_day()
	game._on_new_day()
	game._auto_close_event()


func _save_capture(path: String) -> bool:
	# Allow visibility changes to reach the rendering server before readback.
	for frame in 3:
		await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(path)
	if error != OK:
		_fail("Cannot save benchmark capture %s: %s" % [path, error_string(error)])
		return false
	return true


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

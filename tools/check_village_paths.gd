extends SceneTree
## Run with --headless --script tools/check_village_paths.gd.
## Pass -- --measure-only to compare the same samples on an older checkout.

const FRAME := 1.0 / 60.0
const MAX_PACE := 2.5
const INTERIOR := 0.54
const CLOSE_PAIR := 0.28
# Totals at 4ccf6b5 using the eight day/speed combinations below.
const ORIGINAL_INTERIORS := 5313
const ORIGINAL_PAIRS := 1651

var scene: PackedScene
var failures := 0
var interiors := 0
var close_pairs := 0
var arrivals := 0
var farthest := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	scene = load("res://main.tscn")
	for day in [1, 15, 57, 71]:
		for speed in [1, 4]:
			_sample(day, speed)
	if "--measure-only" not in OS.get_cmdline_user_args():
		_check(interiors <= ORIGINAL_INTERIORS * 0.1, "Reduce building intrusions by at least 90%")
		_check(close_pairs <= ORIGINAL_PAIRS * 0.5, "Reduce close household pairs by at least 50%")
		_check(arrivals == 202, "Trip count at the default seed")
		_check(farthest < 1.8, "Households reach their destination on time")
		_check_timing()
		_check_interruptions()
		_check_layout()
		_check_fast_forward()
		_check_road_change()
	if failures == 0:
		print("VILLAGE_PATHS_OK interiors=%d pairs=%d arrivals=%d farthest=%.3f" % [
			interiors, close_pairs, arrivals, farthest])
	quit(1 if failures else 0)


func _village(day: int):
	var game = scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game._appoint_mayor("marta", true)
	if day > 1:
		game._simulate_days(day - 2, true)
		game.day += 1
		game._auto_policy_day()
		game._on_new_day()
		game._auto_close_event()
	return game


func _xz(node: Node3D) -> Vector2:
	return Vector2(node.global_position.x, node.global_position.z)


func _sample(day: int, speed: int) -> void:
	var game = _village(day)
	game._set_speed(float(speed))
	var solid := PackedVector2Array()
	for b in game.buildings:
		if b.type != "farm":
			solid.append(_xz(b.node))
	var inside := 0
	var pairs := 0
	var max_step := 0.0
	var motion := 0.0
	var longest_stop := 0
	var stopped_frames := {}
	var previous := {}
	var trips := {}
	var departures := {}
	for family in game.families:
		trips[family.id] = family.state
		previous[family.id] = _xz(family.node)
		stopped_frames[family.id] = 0
	var on_land := true
	var frames := int(16 * 60 / speed)
	for i in frames:
		game._process(FRAME)
		var positions := PackedVector2Array()
		for family in game.families:
			var p := _xz(family.node)
			var step := p.distance_to(previous[family.id])
			if trips[family.id] == family.state and family.state.begins_with("to_") and step < 0.001:
				stopped_frames[family.id] += 1
				longest_stop = maxi(longest_stop, stopped_frames[family.id])
			else:
				stopped_frames[family.id] = 0
			if trips[family.id] != family.state:
				# A trip already underway when the sample begins may start on its final step.
				if departures.has(family.id):
					_check(p.distance_to(departures[family.id]) > 0.1,
						"Day %d at %dx, household %d did not move during %s" % [
							day, speed, family.id, trips[family.id]])
					departures.erase(family.id)
				_record_arrival(game, family, trips[family.id], p)
				if family.state.begins_with("to_"):
					departures[family.id] = p
				trips[family.id] = family.state
			var key: Vector2i = game._pos_to_hex(family.node.position)
			if not family.node.visible or game._terrain_at(key) in ["", "water"]:
				on_land = false
			max_step = maxf(max_step, step)
			motion += step
			previous[family.id] = p
			for q in positions:
				if p.distance_squared_to(q) < CLOSE_PAIR * CLOSE_PAIR:
					pairs += 1
			positions.append(p)
			for center in solid:
				if p.distance_squared_to(center) < INTERIOR * INTERIOR:
					inside += 1
	interiors += inside
	close_pairs += pairs
	var label := "Day %d at %dx" % [day, speed]
	print(label, " frames=", frames, " interiors=", inside, " pairs=", pairs,
		" max_step=", snappedf(max_step, 0.0001), " distance=", snappedf(motion, 0.01),
		" longest_stop_s=", snappedf(longest_stop * FRAME * speed, 0.001))
	_check(game.day == day and game.families.size() == (5 if day < 57 else 13), label + " population")
	_check(on_land, label + " households remain visible on land")
	_check(motion > game.families.size() * 2.0, label + " households are moving")
	_check(max_step <= MAX_PACE * FRAME * speed + 0.00001, label + " walking speed limit")
	_check(longest_stop * FRAME * speed < 1.0, label + " no one-second stall during a trip")
	game.free()


func _record_arrival(game, family: Dictionary, trip: String, p: Vector2) -> void:
	if not trip.begins_with("to_"):
		return
	var center := Vector2.ZERO
	if trip == "to_work":
		center = _xz(game._find_building(family.work_id).node)
	elif trip == "to_home":
		center = _xz(game._find_building(family.home_id).node)
	arrivals += 1
	farthest = maxf(farthest, p.distance_to(center))


func _check_timing() -> void:
	var game = _village(1)
	var family: Dictionary = game.families[0]
	family.state = "to_work"
	family.sick = 1
	game.weather = "rain"
	# Road and weather bonuses follow the original trip even while the mesh is elsewhere.
	var start: Vector3 = game._hex_pos(Vector2i(-2, 0))
	family.travel_pos = start
	game._process(FRAME)
	var step := start.distance_to(family.travel_pos)
	_check(absf(step - 1.15 * 1.45 * 0.82 * 0.65 * FRAME) < 0.00001, "Logical speed on a road")
	var center: Vector3 = game._building_pos(game._find_building(family.work_id))
	family.travel_pos = center + Vector3(0.635, 0, 0.55)
	game._process(FRAME)
	_check(family.state == "to_work", "Test arrival before taking a step")
	game._process(FRAME)
	_check(family.state == "working" and family.timer == 4.0, "Start work on the next tick")
	game.free()


func _check_interruptions() -> void:
	var game = _village(1)
	var family: Dictionary = game.families[0]
	var marker: Node3D = family.node
	family.state = "to_work"
	game._process(FRAME)
	var start := marker.transform
	game.paused = true
	game._process(1.0)
	game.paused = false
	game.event_open = true
	game._process(1.0)
	game.event_open = false
	_check(marker.transform == start, "Pause and events freeze walking")
	game._unassign_family(family)
	game._process(FRAME)
	_check(marker.position.distance_to(start.origin) < 0.15, "No teleport on reassignment")
	game._set_speed(4.0)
	game._toggle_militia()
	for frame in 120:
		game._process(FRAME)
	_check(family.state == "mustered", "Reach the muster point")
	game._toggle_militia()
	for frame in 110:
		game._process(FRAME)
	_check(family.state == "rest", "Return home after demobilization")
	game.free()


func _check_layout() -> void:
	var game = _village(1)
	var family: Dictionary = game.families[2]
	family.state = "to_work"
	game._process(FRAME)
	# Build across the way to the first field after the trip has started.
	var house: Dictionary = game._add_building("house", Vector2i(1, 1), true)
	var closest := INF
	for frame in 260:
		game._process(FRAME)
		closest = minf(closest, _xz(family.node).distance_to(_xz(house.node)))
	_check(closest >= INTERIOR and family.state == "working", "Reroute around new construction")
	var spawn: Vector3 = game._hex_pos(Vector2i(0, game.MAP_RADIUS)) + Vector3.BACK * 2.0
	var newcomer: Dictionary = game._add_family(house.id, spawn)
	newcomer.state = "to_home"
	game._set_speed(4.0)
	var dry := true
	for frame in 165:
		game._process(FRAME)
		var key: Vector2i = game._pos_to_hex(newcomer.node.position)
		if game._terrain_at(key) in ["", "water"] or not newcomer.node.visible:
			dry = false
	_check(dry, "Newcomer stays on land")
	_check(newcomer.state == "rest" and _xz(newcomer.node).distance_to(_xz(house.node)) < 1.45,
		"Newcomer reaches the house")
	game._remove_family(newcomer)
	game._process(FRAME)
	_check(game.families.size() == 5, "Remove the departed household")
	game.free()


func _check_fast_forward() -> void:
	var game = _village(1)
	game._simulate_days(48, true)
	game._set_speed(4.0)
	# The first few stops in a straight line can all require a long detour.
	# Resume on the last stretch of a delivery beside the granary.
	var family: Dictionary = game.families[1]
	_check(family.state == "to_store", "Resume mid-delivery")
	var dt := [1.0 / 24, 1.0 / 40, 1.0 / 30]
	for frame in 30:
		game._process(dt[frame % dt.size()])
		if family.state != "to_store":
			break
	_check(family.state == "to_home" and _xz(family.node).length() < 1.8,
		"Deliver close to the storehouse after fast-forward")
	game.free()


func _check_road_change() -> void:
	var game = _village(1)
	game.mayor_node.position = Vector3(-4, 0, -5)
	var family: Dictionary = game.families[0]
	family.state = "to_work"
	for i in 160:
		game._update_families(FRAME)
	game._place_road(Vector2i(2, 2), true)
	for i in 12:
		game._update_families(FRAME)
	_check(family.state == "working", "Worker stays on shift after the road changes")
	var start := _xz(family.node)
	game.mayor_node.position = family.node.position + Vector3(0.1, 0, 0)
	for i in 4:
		game._update_families(FRAME)
	var shift := start.distance_to(_xz(family.node))
	_check(shift > 0.01 and shift <= 0.5, "A settled worker can still make way after road construction")
	game.free()

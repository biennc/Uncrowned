extends SceneTree
## Run with --headless --path . --script tools/check_mayor.gd.

const FRAME := 1.0 / 60.0
const CORE := 0.54
const CLOSE_PAIR := 0.28
const ORIGINAL_CLOSE_PAIRS := 252
const Scene := preload("res://main.tscn")
const Paths := preload("res://scripts/village_paths.gd")

var failures := 0
var close_pairs := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_appointment()
	_check_timing()
	_check_layout_and_pause()
	_check_traffic_boundary()
	for day in [1, 15, 57, 71]:
		for speed in [1, 4]:
			_check_patrol(day, speed)
	_check(close_pairs <= ORIGINAL_CLOSE_PAIRS, "Patrol does not increase close passes with households")
	if failures == 0:
		print("MAYOR_OK close_pairs=", close_pairs)
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _village(day: int):
	var game := Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	game._appoint_mayor("marta", true)
	if day > 1:
		game._simulate_days(day - 2, true)
		game.day += 1
		game._auto_policy_day()
		game._on_new_day()
		game._auto_close_event()
	return game


func _ground(pos: Vector3) -> Vector3:
	return Vector3(pos.x, 0, pos.z)


func _check_appointment() -> void:
	var game = _village(1)
	var house_approach: Vector3 = game.mayor_node.position
	_check(house_approach.distance_to(Vector3(1.8, 0, 1.44)) < 0.01, "Mayor spawns on the road")
	var meshes: Array[Mesh] = []
	var material: Material = game.families[0].node.material_override
	game.mayor_timer = 1.25
	for id in ["marta", "tobin", "rurik"]:
		var previous: Node3D = game.mayor_node
		game._appoint_mayor(id, true)
		var node: MeshInstance3D = game.mayor_node
		var bounds := node.mesh.get_aabb()
		_check(previous.get_parent() == null and node.get_parent() == game.world_root, "Replace the previous mayor")
		_check(node.get_child_count() == 0 and node.mesh.get_surface_count() == 1, "Draw each mayor as one surface")
		_check(not meshes.has(node.mesh) and node.material_override == material, "Use a distinct mesh with the common gait material")
		_check(absf(bounds.position.y) < 0.001 and bounds.end.y * node.scale.y > 1.0, "Stand on level ground")
		_check(game.mayor_timer == 1.25 and game.mayor_target == game.MAYOR_HOME
			and game.mayor_travel_pos == game.MAYOR_HOME, "Appointment preserves the timer and resets the logical position")
		meshes.append(node.mesh)
	game._appoint_mayor("marta", true)
	_check(game.mayor_node.mesh == meshes[0], "Re-use a loaded candidate mesh")
	game.free()


func _check_timing() -> void:
	var game = _village(1)
	game.mayor_timer = -1.0
	game.mayor_travel_pos = game.mayor_target + Vector3(0.105, 0, 0)
	var original_target: Vector3 = game.mayor_target
	var rng_state: int = game.rng.state
	game._update_mayor_marker(FRAME)
	_check(game.mayor_target == original_target and game.rng.state == rng_state,
		"Check logical arrival before moving")
	_check(is_equal_approx(game.mayor_travel_pos.x, original_target.x + 0.105 - 0.9 * FRAME),
		"Logical travel uses its original speed")
	var mirror := RandomNumberGenerator.new()
	mirror.state = rng_state
	var timer := mirror.randf_range(2.0, 4.0)
	var spots := [game.MAYOR_HOME, Vector3(-1.2, 0, 0.8), Vector3(0.6, 0, -1.3)]
	var next: Vector3 = spots[mirror.randi_range(0, spots.size() - 1)]
	var old_pos: Vector3 = game.mayor_travel_pos
	game._update_mayor_marker(FRAME)
	_check(game.rng.state == mirror.state and game.mayor_timer == timer and game.mayor_target == next,
		"Arrival consumes the patrol RNG draws in their original order")
	_check(game.mayor_travel_pos == old_pos, "Wait until the next tick to move toward the new logical target")
	var pose: Transform3D = game.mayor_node.transform
	game._simulate_days(2, true)
	_check(game.mayor_timer == timer and game.mayor_travel_pos == old_pos and game.mayor_target == next
		and game.mayor_node.transform == pose, "Fast-forward leaves the patrol at its original simulation time")
	game.free()


func _check_layout_and_pause() -> void:
	var game = _village(1)
	game.mayor_target = game._hex_pos(Vector2i(1, 1))
	game.mayor_timer = 20.0
	game._process(FRAME)
	var revision: int = game.mayor_leg.revision
	var pose: Transform3D = game.mayor_node.transform
	var feet: Vector4 = game.mayor_node.get_instance_shader_parameter("feet")
	_check(feet != Vector4.ZERO, "Walking drives the mesh gait")
	game.paused = true
	game._process(1.0)
	game.paused = false
	game.event_open = true
	game._process(1.0)
	game.event_open = false
	_check(game.mayor_node.transform == pose and game.mayor_node.get_instance_shader_parameter("feet") == feet,
		"Freeze the gait while paused or in an event")
	var house: Dictionary = game._add_building("house", Vector2i(1, 1), true)
	game._process(FRAME)
	_check(game.mayor_leg.revision > revision, "Replan when the layout changes on a patrol")
	var route: PackedVector3Array = game.mayor_leg.points
	_check(not route.is_empty(), "Replanning finds a route around new construction")
	var closest := INF
	for frame in 220:
		game._process(FRAME)
		closest = minf(closest, _ground(game.mayor_node.position).distance_to(house.node.position))
	_check(closest >= CORE and game.mayor_leg.next == game.mayor_leg.points.size(), "Complete the patrol outside new construction")
	if not route.is_empty():
		var stop := route[-1]
		_check(game.village_paths._walkable(game.village_paths._cell(stop))
			and stop.distance_to(house.node.position) <= 1.0
			and _ground(game.mayor_node.position).is_equal_approx(stop),
			"Reach the final walkable waypoint beside the new building")
	_check(game.mayor_node.position.y == 0.0 and game.mayor_node.get_instance_shader_parameter("feet") == Vector4.ZERO,
		"Settle on both feet at a stop")
	game.free()


func _check_traffic_boundary() -> void:
	var game = _village(1)
	for family in game.families:
		family.node.hide()
	var near: Dictionary = game.families[0]
	near.node.show()
	var to := Vector3(0.5, 0, 0)
	near.node.position = to + Vector3(Paths.SPACE - 0.001, 0.1, 0)
	_check(game.village_paths._traffic(game.mayor_node, Vector3.ZERO, to) == near,
		"Find traffic just inside the broad-phase boundary despite bob")
	near.node.position.x += 0.002
	_check(game.village_paths._traffic(game.mayor_node, Vector3.ZERO, to) == null,
		"Ignore traffic outside the clearance")
	near.node.position = Vector3(-0.2, 0, 0)
	_check(game.village_paths._traffic(game.mayor_node, Vector3.ZERO, to, true) == near,
		"Retain the touching fallback behind the walker")
	game.free()


func _check_patrol(day: int, speed: int) -> void:
	var game = _village(day)
	game._set_speed(float(speed))
	var last := _ground(game.mayor_node.position)
	var closest := INF
	var distance := 0.0
	var top_step := 0.0
	var land := true
	var pairs := 0
	for frame in int(16 * 60 / speed):
		game._process(FRAME)
		var node: Node3D = game.mayor_node
		var pos := _ground(node.position)
		var step := last.distance_to(pos)
		distance += step
		top_step = maxf(top_step, step)
		for building in game.buildings:
			closest = minf(closest, pos.distance_to(building.node.position))
		for family in game.families:
			if family.node.visible and pos.distance_squared_to(_ground(family.node.position)) < CLOSE_PAIR * CLOSE_PAIR:
				pairs += 1
		if not node.visible or game._terrain_at(game._pos_to_hex(pos)) in ["", "water"]:
			land = false
		last = pos
	var label := "Mayor on day %d at %dx" % [day, speed]
	_check(land and closest >= CORE, label + " stays outside buildings on dry ground")
	_check(distance > 1.0 and top_step <= Paths.PATROL_PACE * FRAME * speed + 0.0001, label + " walks without warping")
	close_pairs += pairs
	print(label, " clearance=", snappedf(closest, 0.001), " distance=", snappedf(distance, 0.01), " close_pairs=", pairs)
	game.free()

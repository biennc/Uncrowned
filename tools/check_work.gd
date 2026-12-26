extends SceneTree
## Run with --headless --path . --script tools/check_work.gd.

const FRAME := 1.0 / 60.0
const Scene := preload("res://main.tscn")
const Settler := preload("res://scripts/settler_presentation.gd")
const GRIP := Vector3(0.186, 0.340, 0.003)

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_starting_shifts(1)
	_check_starting_shifts(4)
	_check_availability()
	_check_interruptions()
	_check_tool_contact()
	if failures == 0:
		print("WORK_PRESENTATION_OK")
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _village():
	var game := Scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	return game


func _pose(family: Dictionary) -> Vector4:
	var value: Variant = family["node"].get_instance_shader_parameter("work_pose")
	return value if value is Vector4 else Vector4.ZERO


func _family_at(game, job: String) -> Dictionary:
	for f in game.families:
		if game._find_building(f.work_id).get("type") == job:
			return f
	return {}


func _reach_work(game, family: Dictionary) -> void:
	for i in 900:
		game._update_families(FRAME)
		if _pose(family).x > 0.0:
			break
	_check(_pose(family).x > 0.0, "Reach a settled work shift")


func _check_starting_shifts(speed: int) -> void:
	var game = _village()
	var logical = _village()
	game._set_speed(float(speed))
	var settler: Settler = game.families[0].node
	var hoe_edge := _hoe_edge_vertices(settler.mesh)
	var poses := {}
	var positions := {}
	var moved := {}
	var soil_contact := {}
	var stationary := true
	var aimed := true
	var synchronized := true
	for i in int(16 * 60 / speed):
		game._process(FRAME)
		logical._update_families(FRAME * speed, false)
		for family in game.families:
			var pose := _pose(family)
			if pose.x == 0.0:
				positions.erase(family.id)
				continue
			var node: Settler = family.node
			var previous: Vector3 = positions.get(family.id, node.position)
			positions[family.id] = node.position
			stationary = stationary and family.state == "working" and not node.is_walking() \
				and family.walking_leg.next == family.walking_leg.points.size() \
				and node.position == previous and node.position.y == 0.0 \
				and node.get_instance_shader_parameter("feet") == Vector4.ZERO
			var site: Dictionary = game._find_building(family.work_id)
			var offset: Vector3 = game._building_pos(site) - node.position
			var forward := node.basis.z.normalized()
			if site.type == "farm":
				aimed = aimed and pose.x == Settler.HOE and forward.dot(offset.normalized()) > 0.99
				var soil_gap := _hoe_soil_gap(node, site.node, pose, hoe_edge)
				soil_contact[family.id] = minf(soil_gap, soil_contact.get(family.id, INF))
			else:
				var log_pos := node.position + node.basis * Vector3(0.186, 0, 0.575)
				aimed = aimed and pose.x == Settler.AXE and game._building_pos(site).distance_to(log_pos) > 0.70
			if poses.has(family.id) and poses[family.id] != pose:
				moved[family.id] = true
			poses[family.id] = pose
			synchronized = synchronized and pose.is_equal_approx(Settler._work_pose(pose.x, family.bob / 7.0))
	var hoes := 0
	var axes := 0
	for pose in poses.values():
		hoes += int(pose.x == Settler.HOE)
		axes += int(pose.x == Settler.AXE)
	_check(hoes == 3 and axes == 2 and moved.size() == 5, "All starting jobs animate at %dx" % speed)
	_check(stationary and aimed and synchronized, "Work follows the site and the sim clock at %dx" % speed)
	_check(soil_contact.size() == 3, "Sample the cutting edge for each starting farm worker")
	for id in soil_contact:
		var gap: float = soil_contact[id]
		_check(gap <= 0.012 and gap >= -0.035,
			"Household %d reaches raised soil at %dx (edge to soil: %.3f m)" % [id, speed, gap])
	for i in game.families.size():
		for key in ["travel_pos", "state", "timer", "bob", "carrying"]:
			_check(game.families[i][key] == logical.families[i][key], "Presentation preserves " + key)
	_check(game.resources == logical.resources and game.rng.state == logical.rng.state,
		"Presentation leaves resources and the simulation RNG alone")
	game.free()
	logical.free()


func _check_availability() -> void:
	var game = _village()
	var farm := _family_at(game, "farm")
	_reach_work(game, farm)
	var site: Dictionary = game._find_building(farm.work_id)
	_check(site.crop_state == "fallow" and not site.fallow and _pose(farm).x == Settler.HOE,
		"Hoe spring soil on day one before sowing")
	var node: Settler = farm.node
	var stop := node.position
	node.position += Vector3(2, 0, 0)
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Keep tools hidden away from the worksite")
	node.position = stop
	var planned: PackedVector3Array = farm.walking_leg.points
	farm.walking_leg.points = PackedVector3Array()
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "A failed live route cannot reuse an old work slot")
	farm.walking_leg.points = planned
	site.fallow = true
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Leave a deliberate fallow field alone")
	site.fallow = false
	site.rest_year = 0
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Respect the rotation assignment")
	site.rest_year = -1
	for crop in ["sown", "growing"]:
		site.crop_state = crop
		game._present_family_work(farm, FRAME)
		_check(_pose(farm).x == Settler.HOE, "Tend the %s crop" % crop)
	site.construction = 1.0
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Leave an unfinished worksite idle")
	site.construction = 0.0
	site.type = "market"
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Show tools only for matching roles")
	site.type = "farm"
	game.day = 22
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Keep farm tools away in winter")
	game.day = 15
	site.crop_state = "fallow"
	site.sown_year = 0
	game._present_family_work(farm, FRAME)
	_check(_pose(farm) == Vector4.ZERO, "Keep hoes away after harvest")
	var logger := _family_at(game, "lumber")
	_reach_work(game, logger)
	var camp: Dictionary = game._find_building(logger.work_id)
	game._consume_forest_near(camp, INF)
	game._present_family_work(logger, FRAME)
	_check(_pose(logger) == Vector4.ZERO, "Stop chopping when nearby timber is exhausted")
	game._update_regrowth_and_spoilage()
	game._present_family_work(logger, FRAME)
	_check(_pose(logger).x == Settler.AXE, "Resume chopping when nearby timber regrows")
	game.free()


func _check_interruptions() -> void:
	var game = _village()
	var family := _family_at(game, "lumber")
	_reach_work(game, family)
	var node: Settler = family.node
	var pose := _pose(family)
	var position := node.position
	game.paused = true
	game._process(1.0)
	game.paused = false
	game.event_open = true
	game._process(1.0)
	game.event_open = false
	_check(_pose(family) == pose and node.position == position, "Pause and events freeze a work stroke")
	game._update_families(FRAME, false)
	_check(_pose(family) == pose, "Skipped simulation ticks do not drive the pose")
	game._sync_family_positions()
	_check(_pose(family) == Vector4.ZERO and family.walking_leg.points.is_empty(),
		"A fast-forward snapshot places the worker with tools hidden")
	_reach_work(game, family)

	# Give the stopped household room to sidestep a visiting mayor.
	game._appoint_mayor("marta", true)
	game.mayor_node.position = node.position + Vector3(0.10, 0, 0)
	game._update_families(FRAME)
	_check(node.is_walking() and _pose(family) == Vector4.ZERO and family.state == "working",
		"Release the tool while the path follower sidesteps a visitor")
	game.mayor_node.hide()
	_reach_work(game, family)
	family.timer = 0.0
	game._update_families(FRAME)
	_check(_pose(family) == Vector4.ZERO and family.state == "to_store", "Clear tools when the shift ends")
	_reach_work(game, family)
	game.paused = true
	game._unassign_family(family)
	_check(_pose(family) == Vector4.ZERO, "Unassignment clears tools immediately, even while paused")
	game.paused = false

	var farmer := _family_at(game, "farm")
	_reach_work(game, farmer)
	game.paused = true
	game._toggle_militia()
	_check(_pose(farmer) == Vector4.ZERO, "Militia muster clears held tools immediately")
	game.free()


func _hoe_edge_vertices(mesh: Mesh) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var edge := PackedVector3Array()
	for i in vertices.size():
		if uv[i].x == Settler.HOE and colors[i].g > 0.5 and colors[i].r < colors[i].b:
			edge.append(vertices[i])
	return edge


func _hoe_soil_gap(node: Settler, plot: Node3D, pose: Vector4, edge: PackedVector3Array) -> float:
	var to_plot := plot.global_transform.affine_inverse() * node.global_transform
	var height_scale := plot.global_basis.y.length()
	var hand := _work_hand(pose)
	var gap := INF
	for vertex in edge:
		var blade := to_plot * (hand + (vertex - GRIP).rotated(Vector3.RIGHT, pose.w))
		# Match the raised bed and the fourteen narrower furrows in field.js.
		if absf(blade.x) > 4.95 * 0.5 or absf(blade.z) > 3.6 * 0.5:
			continue
		var row := roundf(blade.z / 0.239 + 6.5)
		var bank_height := 0.1005
		if absf(blade.x) <= 4.74 * 0.5 and row >= 0.0 and row < 14.0 \
				and absf(blade.z - (row - 6.5) * 0.239) <= 0.10:
			bank_height = 0.1315
		gap = minf(gap, (blade.y - bank_height) * height_scale)
	return gap


func _work_hand(pose: Vector4) -> Vector3:
	var shoulder := Vector3(0.186, 0.502, 0.0)
	var waist := Vector3(0.186, 0.270, 0.0)
	var hand := shoulder + (GRIP - shoulder).rotated(Vector3.RIGHT, pose.y)
	return waist + (hand - waist).rotated(Vector3.RIGHT, pose.z)


func _check_tool_contact() -> void:
	var game = _village()
	var node: Settler = game.families[0].node
	var arrays := node.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for tool in [Settler.HOE, Settler.AXE]:
		var period := 0.98 if tool == Settler.HOE else 1.28
		var low := Vector3.INF
		var high := 0.0
		var inside := true
		for i in 360:
			var pose := Settler._work_pose(tool, period * float(i) / 360.0)
			var hand := _work_hand(pose)
			for j in vertices.size():
				if uv[j].x != tool:
					continue
				var blade := hand + (vertices[j] - GRIP).rotated(Vector3.RIGHT, pose.w)
				inside = inside and node.custom_aabb.has_point(blade)
				high = maxf(high, blade.y)
				if blade.y < low.y:
					low = blade
		_check(inside, "Tool strokes stay within the culling bound")
		if tool == Settler.HOE:
			_check(low.y >= 0.0 and low.y < 0.012, "Hoe stroke contacts the ground without sinking")
		else:
			_check(low.y >= 0.118 and low.y < 0.125 and high > 1.10, "Axe strikes down to the top of the log")
			_check(Vector2(low.x, low.z).distance_to(Vector2(0.186, 0.575)) < 0.09, "Axe hits the log face")
	game.free()

extends RefCounted

const FIELD_MODEL := "res://assets/harvest/rice-field.glb"
const GRANARY_MODEL := "res://assets/harvest/granary.glb"
const CARRIER_MODEL := preload("res://assets/harvest/villager.glb")
const FIELD_SCALE := 0.27
const GRANARY_SCALE := 0.33
const GRANARY_YAW := -0.18
const CARRIER_SCALE := 0.43
const WALK_STRIDE := 0.96 * CARRIER_SCALE
const LOADED_SPEED := 0.93
const EMPTY_SPEED := 1.19
const UNLOAD_SECONDS := 0.75
const PATH_CELL := 0.22
const BUNDLE_COUNT := 5
const HARVEST_MATERIAL := """
shader_type spatial;
render_mode diffuse_lambert_wrap;

void vertex() {
	// glTF stores linear vertex colors. The compatibility renderer shades in sRGB.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = sqrt(COLOR.rgb);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}
"""
const CROP_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform float maturity = 0.0;
uniform vec4 shoots : source_color = vec4(0.28, 0.58, 0.17, 1.0);

void vertex() {
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = sqrt(COLOR.rgb);
	}
}

void fragment() {
	vec3 green = shoots.rgb * mix(0.75, 1.3, COLOR.r);
	ALBEDO = mix(green, COLOR.rgb, maturity);
	EMISSION = ALBEDO * 0.13;
	ROUGHNESS = 0.92;
}
"""

var _world: Node3D
var _tiles: Dictionary
var _fields := {}
var _crop_shader := Shader.new()
var _surface := ShaderMaterial.new()
var _sheaf_mesh: ArrayMesh
var _source: Node3D
var _carrier: Node3D
var _rice: Node3D
var _animation: AnimationPlayer
var _path := PackedVector3Array()
var _waypoint := 0
var _traveled := 0.0
var _loaded := false
var _pace := 1.0
var _day_seconds: float
var _unload_left := 0.0
var _arrival_yaw := 0.0


func _init(world: Node3D, day_seconds: float, tiles: Dictionary) -> void:
	_world = world
	_day_seconds = day_seconds
	_tiles = tiles
	_crop_shader.code = CROP_SHADER
	_surface.shader = Shader.new()
	_surface.shader.code = HARVEST_MATERIAL


func apply_finish(model: Node3D) -> void:
	for part in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _surface


func register_field(building: Dictionary) -> void:
	var field: Node3D = building["node"]
	var stalks := field.find_child("Ripe rice", true, false) as MeshInstance3D
	var material := ShaderMaterial.new()
	material.shader = _crop_shader
	stalks.material_override = material
	stalks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bundles := _add_bundles(field)
	_fields[int(building["id"])] = {
		"stalks": stalks, "material": material, "bundles": bundles,
		"growth": -1.0, "bundle_count": -1,
	}
	update_field(building)


func update_field(building: Dictionary) -> void:
	var view: Dictionary = _fields[int(building["id"])]
	var finished := float(building["construction"]) <= 0.0
	var crop := String(building["crop_state"])
	var growth := 0.0
	if finished and crop in ["sown", "growing", "ready"]:
		growth = 1.0 if crop == "ready" else float(building["crop_growth"])
	if growth != float(view["growth"]):
		var stalks: MeshInstance3D = view["stalks"]
		stalks.visible = growth > 0.0
		var height := lerpf(0.22, 1.0, smoothstep(0.08, 0.88, growth))
		# The glTF stalk origins sit on the furrows at local y = 0.115.
		stalks.scale.y = height
		stalks.position.y = 0.115 * (1.0 - height)
		view["material"].set_shader_parameter("maturity", smoothstep(0.52, 0.82, growth))
		view["growth"] = growth
	var grain := float(building["stock"].get("grain", 0.0)) if finished else 0.0
	var count := clampi(ceili(grain / 12.0), 0, BUNDLE_COUNT)
	if count != int(view["bundle_count"]):
		view["bundles"].visible_instance_count = count
		view["bundle_count"] = count


func reset_day() -> void:
	_source = null
	_path.clear()
	_unload_left = 0.0
	if _carrier != null:
		_carrier.hide()


# One representative trip per day. The simulation has already credited the grain.
func grain_received(building: Dictionary, accepted: float) -> void:
	if accepted > 0.0 and _source == null:
		_source = building["node"]


func advance(delta: float, buildings: Array[Dictionary], storehouse: Vector3) -> void:
	if _source == null:
		return
	if _path.is_empty():
		_start_trip(buildings, storehouse)
	if _unload_left > 0.0:
		_unload_at_door(delta)
		return
	if _waypoint >= _path.size():
		return
	var remaining := delta * _pace * (LOADED_SPEED if _loaded else EMPTY_SPEED)
	while remaining > 0.0 and _waypoint < _path.size():
		var offset := _path[_waypoint] - _carrier.position
		var distance := offset.length()
		if distance <= 0.0001:
			_waypoint += 1
			continue
		var step := minf(remaining, distance)
		_carrier.position += offset * (step / distance)
		var yaw := atan2(offset.x, offset.z)
		_carrier.rotation.y = lerp_angle(_carrier.rotation.y, yaw, minf(delta * 14.0, 1.0))
		_traveled += step
		remaining -= step
		if step >= distance:
			_waypoint += 1
	var clip_length := _animation.current_animation_length
	_animation.seek(fposmod(_traveled, WALK_STRIDE) / WALK_STRIDE * clip_length, true)
	if _waypoint == _path.size():
		if _loaded:
			_path.reverse()
			_waypoint = 1
			_arrival_yaw = _carrier.rotation.y
			_unload_left = UNLOAD_SECONDS
		else:
			_carrier.hide()


func _unload_at_door(delta: float) -> void:
	_unload_left = maxf(0.0, _unload_left - delta)
	var t := 1.0 - _unload_left / UNLOAD_SECONDS
	var door := GRANARY_YAW + PI
	if _loaded:
		_carrier.rotation.y = lerp_angle(_arrival_yaw, door, smoothstep(0.0, 0.4, t))
		_rice.scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.25, 0.55, t))
		if t >= 0.55:
			_set_load(false)
	if not _loaded:
		_carrier.rotation.y = lerp_angle(door, _first_heading(), smoothstep(0.55, 1.0, t))


func _start_trip(buildings: Array[Dictionary], storehouse: Vector3) -> void:
	if _carrier == null:
		_carrier = CARRIER_MODEL.instantiate()
		apply_finish(_carrier)
		_carrier.name = "HarvestCarrier"
		_carrier.scale = Vector3.ONE * CARRIER_SCALE
		_world.add_child(_carrier)
		_rice = _carrier.find_child("carrier_rice", true, false) as Node3D
		_animation = _carrier.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var from := _source.position + Vector3(-0.83, 0.0, 0.22)
	var target := storehouse + Vector3(sin(GRANARY_YAW), 0, cos(GRANARY_YAW)) * 0.9
	_path = _delivery_path(from, target, buildings)
	# Finish both legs before the next farm tick, even from a distant hex.
	var length := 0.0
	for i in range(1, _path.size()):
		length += _path[i - 1].distance_to(_path[i])
	var walking_time := _day_seconds - UNLOAD_SECONDS - 0.5
	_pace = maxf(1.0, length * (1.0 / LOADED_SPEED + 1.0 / EMPTY_SPEED) / walking_time)
	_carrier.position = _path[0]
	_waypoint = 1
	_carrier.rotation.y = _first_heading()
	_set_load(true)
	_carrier.show()


func _first_heading() -> float:
	var offset := _path[1] - _path[0]
	return atan2(offset.x, offset.z)


func _set_load(loaded: bool) -> void:
	_loaded = loaded
	_traveled = 0.0
	_rice.visible = loaded
	_animation.play("Walk_Loaded" if loaded else "Walk_Empty")
	_animation.advance(0.0)


func _delivery_path(from: Vector3, target: Vector3, buildings: Array[Dictionary]) -> PackedVector3Array:
	var start := _path_cell(from)
	var finish := _path_cell(target)
	var min_cell := start.min(finish) - Vector2i(14, 14)
	var max_cell := start.max(finish) + Vector2i(15, 15)
	var lanes := AStarGrid2D.new()
	lanes.region = Rect2i(min_cell, max_cell - min_cell)
	lanes.cell_size = Vector2.ONE * PATH_CELL
	lanes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	lanes.update()
	for building in buildings:
		var model: Node3D = building["node"]
		var radius := 0.74 if building["type"] in ["farm", "storehouse", "granary"] else 0.68
		_block_obstacle(lanes, model.position, radius)
	# Read live scenery once per trip so cleared trees do not block new fields.
	for tile in _tiles.values():
		var decor: Node3D = tile["decor"]
		if decor == null:
			continue
		if tile["terrain"] == "forest":
			for tree in decor.get_children():
				_block_obstacle(lanes, decor.position + tree.position, 0.32)
		else:
			_block_obstacle(lanes, decor.position, 0.87 if tile["terrain"] == "mountain" else 0.34)
	lanes.set_point_solid(start, false)
	lanes.set_point_solid(finish, false)
	var points := PackedVector3Array([from])
	var lane := lanes.get_point_path(start, finish)
	for i in range(1, lane.size() - 1):
		points.append(Vector3(lane[i].x, 0.0, lane[i].y))
	points.append(target)
	return points


func _block_obstacle(lanes: AStarGrid2D, pos: Vector3, radius: float) -> void:
	var center := _path_cell(pos)
	var span := ceili(radius / PATH_CELL)
	var bounds := Rect2i(center, Vector2i.ONE).grow(span).intersection(lanes.region)
	var point := Vector2(pos.x, pos.z)
	for x in range(bounds.position.x, bounds.end.x):
		for z in range(bounds.position.y, bounds.end.y):
			if (Vector2(x, z) * PATH_CELL).distance_squared_to(point) < radius * radius:
				lanes.set_point_solid(Vector2i(x, z))


func _path_cell(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / PATH_CELL), roundi(pos.z / PATH_CELL))


func _add_bundles(field: Node3D) -> MultiMesh:
	if _sheaf_mesh == null:
		_sheaf_mesh = _make_sheaf()
	var bundles := MultiMesh.new()
	bundles.transform_format = MultiMesh.TRANSFORM_3D
	bundles.mesh = _sheaf_mesh
	bundles.instance_count = BUNDLE_COUNT
	# Empty rows become visible again at harvest. Keep a valid local bound throughout.
	bundles.custom_aabb = AABB(Vector3(-3.6, -0.2, -0.1), Vector3(1.9, 1.9, 2.6))
	var positions := [Vector3(-2.45, 0.10, 1.11), Vector3(-2.95, 0.02, 1.12),
		Vector3(-2.65, 0.05, 1.71), Vector3(-2.98, 0.02, 0.53), Vector3(-2.44, 0.15, 0.61)]
	for i in BUNDLE_COUNT:
		var rotation := Basis.from_euler(Vector3(-0.13 + float(i) * 0.08, float(i) * 1.3, 0.18))
		bundles.set_instance_transform(i, Transform3D(rotation.scaled(Vector3(1.14, 1.32, 1.14)), positions[i]))
	var instance := MultiMeshInstance3D.new()
	instance.name = "StoredGrain"
	instance.multimesh = bundles
	field.add_child(instance)
	return bundles


func _make_sheaf() -> ArrayMesh:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.emission_enabled = true
	material.emission = Color("391f04")
	material.roughness = 0.9
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	var radius := [0.25, 0.135, 0.136, 0.24, 0.16, 0.0]
	var height := [0.0, 0.35, 0.45, 0.75, 0.94, 1.0]
	var straw := [Color("f4b52e"), Color("ffdc68"), Color("dc8f20")]
	for side in 8:
		for band in range(height.size() - 1):
			var color: Color = Color("683a21") if band == 1 else straw[side % straw.size()]
			for index in [Vector2i(side, band), Vector2i(side + 1, band + 1), Vector2i(side, band + 1),
					Vector2i(side, band), Vector2i(side + 1, band), Vector2i(side + 1, band + 1)]:
				var angle := float(index.x) * TAU / 8.0
				surface.set_normal(Vector3(cos(angle), 0.7 if band >= 3 else 0.32, sin(angle)).normalized())
				surface.set_color(color)
				surface.add_vertex(Vector3(cos(angle) * radius[index.y], height[index.y], sin(angle) * radius[index.y]))
	return surface.commit()

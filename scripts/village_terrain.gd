extends RefCounted

const TILE_SCALE := 0.867
const WATER_DEPTH := -0.55
const WATER_SURFACE := WATER_DEPTH - 0.2 * TILE_SCALE
const GRASS_MESH := preload("res://assets/kaykit/tiles/base/hex_grass.gltf")
const WATER_MESH := preload("res://assets/kaykit/tiles/base/hex_water.gltf")

var _ground_transforms: Array[Transform3D] = []
var _ground_colors: Array[Color] = []
var _water_transforms: Array[Transform3D] = []
var _water_colors: Array[Color] = []
var _road_mesh: ArrayMesh


func add_tile(key: Vector2i, pos: Vector3, terrain: String, yaw: float) -> void:
	var rotation := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * TILE_SCALE)
	# Coordinates supply variation independently of the simulation's RNG stream.
	var tone := float(posmod(key.x * 37 + key.y * 71 + key.x * key.y * 11, 97)) / 96.0
	if terrain == "water":
		_water_transforms.append(Transform3D(rotation, pos + Vector3(0, WATER_DEPTH, 0)))
		_water_colors.append(Color("487d8d").lerp(Color("619b9e"), tone))
	else:
		_ground_transforms.append(Transform3D(rotation, pos))
		_ground_colors.append(Color("648e56").lerp(Color("94ab61"), tone))


func add_batches(parent: Node3D) -> void:
	_add_batch(parent, "GroundTiles", GRASS_MESH, _ground_transforms, _ground_colors)
	_add_batch(parent, "WaterTiles", WATER_MESH, _water_transforms, _water_colors)
	_add_meadow(parent)
	_ground_transforms.clear()
	_ground_colors.clear()
	_water_transforms.clear()
	_water_colors.clear()


func _add_batch(parent: Node3D, name: String, scene: PackedScene,
		transforms: Array[Transform3D], colors: Array[Color]) -> void:
	if transforms.is_empty():
		return
	var model := scene.instantiate()
	var source := model as MeshInstance3D
	if source == null:
		source = model.get_child(0) as MeshInstance3D
	var arrays := source.mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var shading := PackedColorArray()
	for normal in normals:
		shading.append(Color.WHITE.lerp(Color("7d8b81"), clampf(1.0 - normal.y, 0.0, 1.0)))
	arrays[Mesh.ARRAY_COLOR] = shading
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _vertex_material())
	model.free()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i, transforms[i])
		batch.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = name
	instance.multimesh = batch
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)


# Low grass and flower heads along tile margins leave the middle free for buildings.
func _add_meadow(parent: Node3D) -> void:
	var sprigs := SurfaceTool.new()
	sprigs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := _vertex_material()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	sprigs.set_material(material)
	var rng := RandomNumberGenerator.new()
	rng.seed = 503
	for tile in _ground_transforms:
		for patch in rng.randi_range(1, 3):
			var angle := rng.randf_range(0.0, TAU)
			var offset := Vector3(sin(angle), 0, cos(angle)) * rng.randf_range(0.58, 0.77)
			if absf(offset.z) < 0.30:
				continue
			var center: Vector3 = tile.origin + offset
			var bloom := rng.randf() < 0.21
			var petals := Color("ffdf72") if rng.randf() > 0.6 else Color("fff3d0")
			for blade in 7:
				var p := center + Vector3(rng.randf_range(-0.13, 0.13), 0.002, rng.randf_range(-0.09, 0.09))
				var lean := Vector3(sin(angle + blade), 0, cos(angle + blade))
				var across := lean.cross(Vector3.UP) * 0.026
				var tip := p + Vector3.UP * rng.randf_range(0.07, 0.145) + lean * 0.045
				sprigs.set_normal(Vector3.UP)
				sprigs.set_color(Color("56793f"))
				sprigs.add_vertex(p - across)
				sprigs.add_vertex(p + across)
				sprigs.set_color(Color("b5c66d"))
				sprigs.add_vertex(tip)
				if bloom and blade < 3:
					sprigs.set_color(petals)
					sprigs.add_vertex(tip - across * 1.25)
					sprigs.add_vertex(tip + across * 1.25)
					sprigs.add_vertex(tip + Vector3.UP * 0.065 - lean * 0.032)
	var meadow := MeshInstance3D.new()
	meadow.name = "Meadow"
	meadow.mesh = sprigs.commit()
	meadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(meadow)


func add_road(parent: Node3D, pos: Vector3) -> void:
	if _road_mesh == null:
		_road_mesh = _make_road_mesh()
	var road := MeshInstance3D.new()
	road.mesh = _road_mesh
	road.position = pos
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(road)


func _make_road_mesh() -> ArrayMesh:
	# The KayKit road has a recessed bed. A shallow overlay follows the scaled
	# tile footprint and keeps its wheel ruts visible above a shared grass base.
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_material(_vertex_material())
	var stations := [-0.865, -0.59, -0.26, 0.05, 0.37, 0.68, 0.865]
	var edge_offsets := [0.0, 0.02, -0.01, 0.018, -0.022, 0.012, 0.0]
	var bands := [-0.26, -0.18, -0.09, 0.08, 0.17, 0.26]
	var colors := [Color("a28d5b"), Color("c3a272"), Color("aa8053"),
		Color("c2a072"), Color("a17a50"), Color("a4905c")]
	for i in range(stations.size() - 1):
		for j in range(bands.size() - 1):
			for index in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1),
					Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				mesh.set_normal(Vector3.UP)
				mesh.set_color(colors[index.y])
				mesh.add_vertex(Vector3(stations[index.x], 0.012,
					bands[index.y] + edge_offsets[index.x]))
	return mesh.commit()


func _vertex_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	return material

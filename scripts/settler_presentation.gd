extends MeshInstance3D

const MODEL := "res://assets/harvest/settler.glb"
const STRIDE := 0.54
const STANCE := 0.60
const SETTLER_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap;

instance uniform vec4 tunic : source_color = vec4(1.0);
instance uniform vec4 feet = vec4(0.0);

void vertex() {
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = sqrt(COLOR.rgb);
	}
	// The mesh carries rigid materials and motion groups in its UVs.
	float part = UV.x;
	if (part > 0.0 && part < 0.75) {
		vec2 foot = part < 0.5 ? feet.xy : feet.zw;
		float blend = 1.0 - smoothstep(0.135, 0.275, VERTEX.y);
		VERTEX.yz += foot.yx * blend;
	} else if (part >= 0.75) {
		float angle = 1.65 * (part < 1.0 ? feet.x : feet.z);
		float c = cos(angle);
		float s = sin(angle);
		mat2 swing = mat2(vec2(c, s), vec2(-s, c));
		vec2 shoulder = vec2(0.502, 0.0);
		VERTEX.yz = swing * (VERTEX.yz - shoulder) + shoulder;
		NORMAL.yz = swing * NORMAL.yz;
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(1.0), tunic.rgb, UV.y);
	ROUGHNESS = 0.92;
}
"""

static var _model_mesh: Mesh
static var _material: ShaderMaterial
var _distance := 0.0
var _walking := false


func _init(dye: Color) -> void:
	if _model_mesh == null:
		var scene: PackedScene = load(MODEL)
		var model := scene.instantiate()
		var surface := model.find_child("SettlerMesh", true, false) as MeshInstance3D
		_model_mesh = surface.mesh
		model.free()
		var shader := Shader.new()
		shader.code = SETTLER_SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
	mesh = _model_mesh
	material_override = _material
	extra_cull_margin = 0.20
	set_instance_shader_parameter("tunic", dye)


func walk(step: float) -> void:
	if step <= 0.0:
		return
	_walking = true
	_distance = fposmod(_distance + step, STRIDE)
	var phase := _distance / STRIDE
	var left := _foot(phase)
	var right := _foot(fposmod(phase + 0.5, 1.0))
	set_instance_shader_parameter("feet", Vector4(left.x, left.y, right.x, right.y))


func follow_ground(next: Vector3, distance: float, delta: float) -> void:
	var heading := next - position
	position = next
	position.y = pow(sin(TAU * (_distance + distance) / STRIDE), 2.0) * 0.035
	if heading.x * heading.x + heading.z * heading.z > 0.000001:
		rotation.y = rotate_toward(rotation.y, atan2(heading.x, heading.z), delta * 13.0)
	walk(distance)


func settle() -> void:
	if position.y != 0.0:
		position.y = 0.0
	if not _walking:
		return
	_walking = false
	_distance = 0.0
	set_instance_shader_parameter("feet", Vector4.ZERO)


func _foot(phase: float) -> Vector2:
	var reach := STRIDE * STANCE * 0.5
	# Cancel the household marker's existing bob at ground contact.
	if phase < STANCE:
		return Vector2(reach - phase * STRIDE, -position.y)
	var swing := (phase - STANCE) / (1.0 - STANCE)
	return Vector2(lerpf(-reach, reach, smoothstep(0.0, 1.0, swing)),
		sin(PI * swing) * 0.078 - position.y)

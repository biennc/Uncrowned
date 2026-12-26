extends MeshInstance3D

const MODEL := "res://assets/harvest/settler.glb"
const STRIDE := 0.54
const STANCE := 0.60
const HOE := 1.25
const AXE := 1.50
const SETTLER_SHADER := """
shader_type spatial;
render_mode diffuse_lambert_wrap;

instance uniform vec4 tunic : source_color = vec4(1.0);
instance uniform vec4 feet = vec4(0.0);
// Tool UV group, shoulder swing, forward lean, and wrist pitch.
instance uniform vec4 work_pose = vec4(0.0);

mat2 pitch(float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return mat2(vec2(c, s), vec2(-s, c));
}

void vertex() {
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = sqrt(COLOR.rgb);
	}
	// The mesh carries rigid materials and motion groups in its UVs.
	float part = UV.x;
	vec2 shoulder = vec2(0.502, 0.0);
	if (part > 1.0) {
		if (part == work_pose.x) {
			vec2 grip = vec2(0.340, 0.003);
			vec2 waist = vec2(0.27, 0.0);
			vec2 hand = pitch(work_pose.y) * (grip - shoulder) + shoulder;
			hand = pitch(work_pose.z) * (hand - waist) + waist;
			mat2 wrist = pitch(work_pose.w);
			VERTEX.yz = wrist * (VERTEX.yz - grip) + hand;
			NORMAL.yz = wrist * NORMAL.yz;
		} else if (part != 1.75 || work_pose.x != 1.50) {
			// Degenerate triangles never reach the rasterizer, including shadows.
			VERTEX = vec3(0.0, 0.338, 0.0);
		}
	} else if (part > 0.0 && part < 0.75) {
		vec2 foot = part < 0.5 ? feet.xy : feet.zw;
		float blend = 1.0 - smoothstep(0.135, 0.275, VERTEX.y);
		VERTEX.yz += foot.yx * blend;
	} else {
		if (part >= 0.75) {
			float angle = 1.65 * (part < 1.0 ? feet.x : feet.z);
			if (work_pose.x > 0.0) {
				angle = part < 1.0 ? -0.37 * work_pose.y - 0.59 : work_pose.y;
			}
			mat2 swing = pitch(angle);
			VERTEX.yz = swing * (VERTEX.yz - shoulder) + shoulder;
			NORMAL.yz = swing * NORMAL.yz;
		}
		if (work_pose.x > 0.0) {
			vec2 waist = vec2(0.27, 0.0);
			mat2 lean = pitch(work_pose.z);
			VERTEX.yz = lean * (VERTEX.yz - waist) + waist;
			NORMAL.yz = lean * NORMAL.yz;
		}
	}
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(vec3(1.0), tunic.rgb, UV.y);
	ROUGHNESS = 0.92;
}
"""

static var _model_meshes: Dictionary[String, Mesh]
static var _material: ShaderMaterial
var _body_scale: float
var _distance := 0.0
var _walking := false
var _working := false


func _init(dye: Color, model_path := MODEL, body_scale := 1.0) -> void:
	if not _model_meshes.has(model_path):
		var scene: PackedScene = load(model_path)
		var model := scene.instantiate()
		var surface := model.find_child("SettlerMesh", true, false) as MeshInstance3D
		_model_meshes[model_path] = surface.mesh
		model.free()
	if _material == null:
		var shader := Shader.new()
		shader.code = SETTLER_SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
	mesh = _model_meshes[model_path]
	material_override = _material
	_body_scale = body_scale
	scale = Vector3.ONE * body_scale
	extra_cull_margin = 0.20
	if model_path == MODEL:
		# The raised axe can reach above the model's resting bound.
		custom_aabb = AABB(Vector3(-0.34, 0.0, -0.65), Vector3(0.68, 1.34, 1.46))
	set_instance_shader_parameter("tunic", dye)


func walk(step: float) -> void:
	if step <= 0.0:
		return
	if _working:
		clear_work()
	_walking = true
	_distance = fposmod(_distance + step, STRIDE)
	var phase := _distance / STRIDE
	var left := _foot(phase)
	var right := _foot(fposmod(phase + 0.5, 1.0))
	set_instance_shader_parameter("feet", Vector4(left.x, left.y, right.x, right.y))


func follow_ground(next: Vector3, distance: float, delta: float) -> void:
	var heading := next - position
	position = next
	var step := distance / _body_scale
	position.y = pow(sin(TAU * (_distance + step) / STRIDE), 2.0) * 0.035 * _body_scale
	if heading.x * heading.x + heading.z * heading.z > 0.000001:
		rotation.y = rotate_toward(rotation.y, atan2(heading.x, heading.z), delta * 13.0)
	walk(step)


func settle() -> void:
	if position.y != 0.0:
		position.y = 0.0
	if not _walking:
		return
	_walking = false
	_distance = 0.0
	set_instance_shader_parameter("feet", Vector4.ZERO)


func is_walking() -> bool:
	return _walking


func work(tool: float, target: Vector3, side: float, time: float, delta: float) -> void:
	if not _working:
		var offset := target - position
		var yaw := atan2(offset.x, offset.z) + side
		rotation.y = rotate_toward(rotation.y, yaw, delta * 13.0)
		if absf(angle_difference(rotation.y, yaw)) > 0.001:
			return
		_working = true
	set_instance_shader_parameter("work_pose", _work_pose(tool, time))


func clear_work() -> void:
	if _working:
		_working = false
		set_instance_shader_parameter("work_pose", Vector4.ZERO)


static func _work_pose(tool: float, time: float) -> Vector4:
	if tool == HOE:
		var phase := fposmod(time / 0.98, 1.0)
		var stroke := smoothstep(0.40, 0.72, phase) * (1.0 - smoothstep(0.76, 1.0, phase))
		# A short pull follows soil contact before the slow lift.
		var pull := smoothstep(0.69, 0.83, phase) * (1.0 - smoothstep(0.83, 1.0, phase))
		return Vector4(tool, lerpf(-1.45, -0.60, stroke) + 0.20 * pull,
			lerpf(0.11, 0.29, stroke), lerpf(-0.22, 0.502, stroke) - 0.026 * pull)
	var phase := fposmod(time / 1.28, 1.0)
	var lift := smoothstep(0.05, 0.56, phase) * (1.0 - smoothstep(0.62, 0.83, phase))
	var bend := smoothstep(0.62, 0.83, phase) * (1.0 - smoothstep(0.87, 1.0, phase))
	return Vector4(tool, lerpf(-0.93, -2.81, lift) + 0.15 * bend,
		lerpf(0.08, -0.09, lift) + 0.17 * bend, lerpf(0.22, -1.74, lift) - 0.065 * bend)


func _foot(phase: float) -> Vector2:
	var reach := STRIDE * STANCE * 0.5
	# Cancel the model's bob in local coordinates at ground contact.
	var bob := position.y / _body_scale
	if phase < STANCE:
		return Vector2(reach - phase * STRIDE, -bob)
	var swing := (phase - STANCE) / (1.0 - STANCE)
	return Vector2(lerpf(-reach, reach, smoothstep(0.0, 1.0, swing)),
		sin(PI * swing) * 0.078 - bob)

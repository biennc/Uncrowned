extends Node3D
## The Uncrowned Lord — 3D hex prototype (KayKit Medieval Hexagon, CC0).
## Adapted from legacy/legacy_2d.tscn. Households form the population and haul
## goods to storage. The village must face winter, taxes, raids, and militia duty.

const B := "res://assets/kaykit/buildings/"
const N := "res://assets/kaykit/decoration/nature/"
const P := "res://assets/kaykit/decoration/props/"
const HarvestPresentation := preload("res://scripts/harvest_presentation.gd")
const VillageTerrain := preload("res://scripts/village_terrain.gd")
const SettlerPresentation := preload("res://scripts/settler_presentation.gd")
const VillagePaths := preload("res://scripts/village_paths.gd")
const MAP_RADIUS := 6
const DAY_LENGTH := 18.0
const SEASON_NAMES := ["Xuân", "Hè", "Thu", "Đông"]
const FAMILY_NAMES := [
	"Nhà Ansel", "Nhà Bram", "Nhà Corin", "Nhà Dagna", "Nhà Eldric",
	"Nhà Fenna", "Nhà Gareth", "Nhà Hilda", "Nhà Ivo", "Nhà Jora",
	"Nhà Kasper", "Nhà Lina", "Nhà Marek", "Nhà Nessa", "Nhà Orin",
	"Nhà Petra", "Nhà Rowan", "Nhà Sella", "Nhà Tomas", "Nhà Una"
]
const HOUSE_MODELS := [
	"blue/building_home_A_blue.gltf", "red/building_home_B_red.gltf",
	"yellow/building_home_A_yellow.gltf", "green/building_home_B_green.gltf",
	"blue/building_home_B_blue.gltf", "red/building_home_A_red.gltf"
]
const BUILDING_DEFS := {
	"house": {"name": "Nhà dân", "cost": {"wood": 10}, "workers": 0, "build_days": 2.0,
		"model": "", "desc": "Chỗ ở 1 hộ. Vườn nhà cho ít thực phẩm đa dạng; gần giếng/chợ/chùa thì hộ khỏe và hài lòng hơn."},
	"lumber": {"name": "Trại gỗ", "cost": {"wood": 15}, "workers": 2, "build_days": 2.0,
		"model": "blue/building_lumbermill_blue.gltf",
		"desc": "Trên/cạnh rừng. Chặt gỗ vào bãi trại; rừng tái sinh chậm, chặt quá mức sẽ cạn."},
	"farm": {"name": "Ruộng", "cost": {"wood": 5}, "workers": 2, "build_days": 1.0,
		"model": "neutral/building_grain.gltf",
		"desc": "Xuân gieo, hè chăm, thu gặt, đông bỏ hóa. Trồng liên tục bạc màu; bỏ hóa/luân canh phục hồi đất."},
	"bakery": {"name": "Cối xay & lò bánh", "cost": {"wood": 18, "stone": 5}, "workers": 1, "build_days": 3.0,
		"model": "blue/building_windmill_blue.gltf",
		"desc": "Xay ngũ cốc thành bánh: ăn no hơn, bán được giá, nhưng bánh hỏng nhanh hơn ngũ cốc."},
	"barn": {"name": "Chuồng & vườn", "cost": {"wood": 15}, "workers": 1, "build_days": 2.0,
		"model": "green/building_home_B_green.gltf",
		"desc": "Rau, trứng, sữa/thịt: thực phẩm đa dạng giúp sức khỏe; cần thức ăn chăn nuôi mùa đông."},
	"carpenter": {"name": "Xưởng mộc", "cost": {"wood": 20}, "workers": 1, "build_days": 2.0,
		"model": "green/building_lumbermill_green.gltf",
		"desc": "Gỗ -> ván để xây/sửa công trình lớn; thợ giỏi làm nhanh và ít hao."},
	"smith": {"name": "Lò rèn", "cost": {"wood": 15, "stone": 10}, "workers": 1, "build_days": 3.0,
		"model": "blue/building_blacksmith_blue.gltf",
		"desc": "Quặng + gỗ than -> công cụ/vũ khí. Công cụ tăng năng suất nhưng hao mòn."},
	"granary": {"name": "Kho lương", "cost": {"wood": 25, "planks": 5}, "workers": 0, "build_days": 3.0,
		"model": "blue/building_barracks_blue.gltf",
		"desc": "Tăng sức chứa và giảm chuột/mốc/hao hụt lương thực."},
	"well": {"name": "Giếng", "cost": {"wood": 5, "stone": 10}, "workers": 0, "build_days": 2.0,
		"model": "blue/building_well_blue.gltf",
		"desc": "Nước sạch cho hộ quanh giếng: giảm bệnh, tăng hài lòng."},
	"quarry": {"name": "Mỏ đá", "cost": {"wood": 20}, "workers": 2, "build_days": 2.0,
		"model": "blue/building_mine_blue.gltf",
		"desc": "Cạnh núi. Đá + ít quặng; vỉa đá hữu hạn, càng khai thác càng chậm."},
	"market": {"name": "Chợ", "cost": {"wood": 22, "stone": 8}, "workers": 1, "build_days": 3.0,
		"model": "blue/building_market_blue.gltf",
		"desc": "Phân phối hàng cho hộ gần chợ, thu phí chợ, bán thặng dư theo giá cung-cầu."},
	"church": {"name": "Nhà thờ nhỏ", "cost": {"wood": 35, "stone": 15}, "workers": 1, "build_days": 5.0,
		"model": "blue/building_church_blue.gltf",
		"desc": "Ngày lễ, cứu trợ, thập phân; tăng hài lòng và danh tiếng, là điều kiện công nhận làng."},
	"tower": {"name": "Tháp canh", "cost": {"wood": 20, "stone": 10}, "workers": 1, "build_days": 3.0,
		"model": "blue/building_tower_A_blue.gltf",
		"desc": "Cảnh báo sớm, tăng an ninh/trật tự và sức phòng thủ; cần người trực."},
	"road": {"name": "Đường đất", "cost": {"wood": 1}, "workers": 0, "build_days": 0.5,
		"model": "", "desc": "Đi/chở hàng nhanh hơn; mưa lớn vẫn lầy, đông tuyết làm chậm."}
}
const RES_NAMES := {"wood": "gỗ", "planks": "ván", "stone": "đá", "ore": "quặng",
	"grain": "ngũ cốc", "bread": "bánh", "diverse": "thực phẩm đa dạng",
	"tools": "công cụ", "weapons": "vũ khí", "gold": "vàng ngân khố"}
const WEATHER_NAMES := {"clear": "trời quang", "rain": "mưa", "drought": "hạn",
	"frost": "sương giá", "storm": "bão/mưa lớn", "snow": "tuyết"}
const TAX_NAMES := ["thấp", "trung bình", "cao"]
const CLASS_NAMES := ["nông dân tự do", "tá điền", "thợ thủ công", "thương nhân", "giáo sĩ"]
const MAYOR_HOME := Vector3(1.1, 0, 1.1)
const MAYOR_WEST := Vector3(-1.2, 0, 0.8)
const MAYOR_NORTH := Vector3(0.6, 0, -1.3)
const MAYOR_HOME_APPROACH := Vector3(1.80, 0, 1.44)
# Leave the narrow delivery lanes open while the mayor stops.
const MAYOR_APPROACHES := {
	MAYOR_HOME: MAYOR_HOME_APPROACH,
	MAYOR_WEST: Vector3(-0.54, 0, 0.72),
	MAYOR_NORTH: Vector3(0, 0, -1.62),
}
const MAYOR_MODELS := {
	"marta": "res://assets/harvest/mayor-marta.glb",
	"tobin": "res://assets/harvest/mayor-tobin.glb",
	"rurik": "res://assets/harvest/mayor-rurik.glb",
}
const MAYOR_CANDIDATES := {
	"marta": {
		"name": "Marta Bram", "family": "Nhà Bram", "role": "Quản trị",
		"trait": "Điềm tĩnh, nhớ từng bao thóc trong kho",
		"ambition": "Biến làng thành thị trấn có sổ sách và luật lệ",
		"secret": "Bà giấu sắc phong của lãnh chúa cũ, trong đó làng được miễn thuế 10 năm",
		"buff": "Hài lòng mục tiêu +3; chi phí vận hành -20%; thuế Alder chỉ còn 16 vàng",
		"advice_tax": "Marta thì thầm: sắc phong cũ có thể giúp giảm thuế, nhưng lộ ra sẽ nguy hiểm."},
	"tobin": {
		"name": "Tobin Corin", "family": "Nhà Corin", "role": "Thương nhân",
		"trait": "Miệng lưỡi khéo, tính toán nhanh hơn cả bàn tính",
		"ambition": "Mở tuyến buôn qua sông Lặng và giàu lên cùng làng",
		"secret": "Anh từng giữ sổ sách cho Gia tộc Alder và còn nợ họ một khoản lớn",
		"buff": "Chợ bán giá +25%, phí chợ +50%; thương nhân mua rẻ/bán đắt hơn",
		"advice_tax": "Tobin khuyên nộp thuế để giữ đường buôn, Alder mà giận thì chợ sẽ ế."},
	"rurik": {
		"name": "Rurik Dagna", "family": "Nhà Dagna", "role": "Cựu binh",
		"trait": "Thẳng thắn, ít nói, dân quân nghe lệnh răm rắp",
		"ambition": "Xây đội dân quân đủ mạnh để không ai dám ức hiếp làng",
		"secret": "Ông từng là lính của Gia tộc Alder và đào ngũ trong đêm lãnh chúa mất tích",
		"buff": "Dân quân mạnh hơn; an ninh +12, ít trộm/tranh chấp; huy động ít bất mãn",
		"advice_tax": "Rurik nắm chuôi kiếm: nộp thuế hôm nay, mai họ sẽ đòi gấp đôi."}
}

var rng := RandomNumberGenerator.new()
var camera: Camera3D
var cam_yaw := -0.55
var cam_pitch := 0.95
var cam_target := Vector3.ZERO
var cam_size := 13.5

var tiles := {}          # Vector2i -> {"terrain": String, "decor": Node3D}
var buildings: Array[Dictionary] = []
var families: Array[Dictionary] = []
var roads := {}          # Vector2i -> true
var occupied := {}       # Vector2i -> building id
var resources := {"wood": 90.0, "planks": 8.0, "stone": 25.0, "ore": 4.0,
	"grain": 75.0, "bread": 18.0, "diverse": 14.0, "tools": 6.0,
	"weapons": 2.0, "gold": 35.0}
var log_messages: Array[String] = []

var next_building_id := 1
var next_family_id := 1
var next_name_index := 0
var house_variant := 0
var selected_building_id := -1
var build_mode := ""
var hover_key := Vector2i(999, 999)
var hover_valid := false

var day := 1
var day_timer := 0.0
var arrival_timer := 0.0
var leave_cooldown := 0.0
var approval := 65.0
var relations := {"alder": 0, "church": 0, "council": 0}
var mayor_id := ""
var mayor_loyalty := 0
var mayor_node: SettlerPresentation
var mayor_leg: VillagePaths.Leg
var mayor_travel_pos := Vector3.ZERO
var mayor_target := Vector3.ZERO
var mayor_timer := 0.0
var mayor_event_done := false
var secret_done := false
var secret_state := ""
var church_event_done := false
var council_event_done := false
var tension_done := false
var chapter_done := false
var ending_id := ""
var pending_mayor_replace := false
var militia_active := false
var paused := false
var sim_speed := 1.0
var event_open := false
var envoy_done := false
var raid_warned := false
var raid_done := false
var ui_timer := 0.0
var toast_timer := 0.0
# --- Detailed simulation mechanics ---
var weather := "clear"
var forecast := "rain"
var tax_policy := 1
var debt := 0.0
var debt_faction := ""
var reputation := 50.0
var order_score := 60.0
var security_score := 40.0
var story_mood := 0.0
var prices := {"grain": 1.0, "bread": 1.6, "diverse": 2.0, "wood": 0.8}
var merchant_until_day := -1
var militia_training := 10.0
var militia_fatigue := 0.0
var prisoners := 0
var happiness_breakdown := {}
var warnings: Array[String] = []
var daily_income := 0.0
var daily_expense := 0.0
var season_stats := {}
var year_stats := {}
var last_report := ""
var auto_policy := false
var sim_summary := {}
var auto_event_profile := "balanced"
var operating_cost_today := 0.0
var merchant_trades := 0
var winter_food_days_sum := 0.0
var winter_food_samples := 0
var dispute_cooldown := 0
var chapter_deferred_logged := false

var highlight: MeshInstance3D
var highlight_mat: StandardMaterial3D
var ghost: Node3D
var world_root: Node3D
var village_terrain := VillageTerrain.new()
var harvest: HarvestPresentation
var village_paths: VillagePaths
var _work_timber := {}  # Lumber site ID to nearby timber availability.

var resource_label: Label
var objective_label: Label
var mayor_label: Label
var relations_label: Label
var change_mayor_button: Button
var log_label: Label
var selected_label: Label
var build_status_label: Label
var toast_label: Label
var militia_button: Button
var worker_minus_button: Button
var worker_plus_button: Button
var event_panel: PanelContainer
var event_title: Label
var event_body: Label
var event_buttons: VBoxContainer
var build_buttons := {}
var speed_buttons := {}
var overview_label: Label
var policy_label: Label
var tax_button: Button
var merchant_button: Button
var repair_button: Button
var report_button: Button


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	rng.seed = 20261216
	for arg in args:
		if arg.begins_with("--seed="):
			var value := arg.trim_prefix("--seed=")
			if not value.is_valid_int() or value.to_int() < 0 or value.to_int() > 2147483647:
				push_error("Invalid simulation seed")
				get_tree().quit(2)
				return
			rng.seed = value.to_int()
	world_root = Node3D.new()
	add_child(world_root)
	harvest = HarvestPresentation.new(world_root, DAY_LENGTH, tiles)
	village_paths = VillagePaths.new(tiles, buildings, families, _hex_pos, _pos_to_hex)
	_build_light_and_sky()
	_generate_map()
	_create_initial_village()
	_sync_family_positions()
	_build_camera()
	_build_highlight()
	_create_ui()
	approval = 65.0
	happiness_breakdown = {"lương thực": 0.0, "đa dạng": 0.0, "củi sưởi": 0.0,
		"nước": 0.0, "chợ": 0.0, "nhà thờ": -4.0, "an ninh": 0.0, "thuế": -3.0}
	_refresh_warnings()
	_add_log("Năm gia đình đầu tiên dựng trại bên sông Lặng. Lãnh chúa cũ đã mất tích.")
	_add_log("Bạn là quản gia. Hãy xây nhà, ruộng và chuẩn bị cho mùa đông.")
	_update_ui(true)
	if "--screenshot-policy" in args:
		_appoint_mayor("marta", true)
		merchant_until_day = day + 1
		var mk := _add_building("market", Vector2i(2, -1), true)
		selected_building_id = int(mk["id"])
	elif "--screenshot-mayor" in args:
		_show_mayor_event(false)
	elif "--screenshot-event" in args:
		_appoint_mayor("marta", true)
		_show_envoy_event()
	elif "--screenshot" in args:
		_appoint_mayor("marta", true)
	elif "--self-test" not in args:
		# Give players a few seconds to look around before appointing the first mayor.
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if not mayor_event_done and not event_open:
				_show_mayor_event(false))
	if "--screenshot" in args or "--screenshot-event" in args or "--screenshot-mayor" in args or "--screenshot-policy" in args:
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var view := "overview"
		for mode in ["policy", "mayor", "event"]:
			if "--screenshot-" + mode in args:
				view = mode
		var path := OS.get_user_data_dir().path_join("preview-3d-%s-%dx%d.png" % [view, img.get_width(), img.get_height()])
		if img.save_png(path) != OK:
			push_error("Screenshot write failed: " + path)
			get_tree().quit(1)
			return
		print("SCREENSHOT_SAVED ", path)
		get_tree().quit()
	if "--self-test" in OS.get_cmdline_user_args():
		_run_self_test()
	if "--sim-2years" in OS.get_cmdline_user_args():
		_run_two_year_sim()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sim-scenario="):
			_run_sim_scenario(arg.trim_prefix("--sim-scenario="))


# ---------------------------------------------------------------- hex helpers
func _hex_pos(key: Vector2i) -> Vector3:
	return Vector3(1.7320508 * float(key.x) + 0.8660254 * float(key.y), 0.0, 1.5 * float(key.y))


func _pos_to_hex(pos: Vector3) -> Vector2i:
	var q := 0.5773503 * pos.x - 0.3333333 * pos.z
	var r := 0.6666667 * pos.z
	return _cube_round(q, r)


func _cube_round(q: float, r: float) -> Vector2i:
	var x := q
	var z := r
	var y := -x - z
	var rx := roundf(x)
	var ry := roundf(y)
	var rz := roundf(z)
	var dx := absf(rx - x)
	var dy := absf(ry - y)
	var dz := absf(rz - z)
	if dx > dy and dx > dz:
		rx = -ry - rz
	elif dy > dz:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return Vector2i(int(rx), int(rz))


func _neighbors(key: Vector2i) -> Array[Vector2i]:
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
		Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1)
	]
	var out: Array[Vector2i] = []
	for d in dirs:
		out.append(key + d)
	return out


func _terrain_at(key: Vector2i) -> String:
	if not tiles.has(key):
		return ""
	return String(tiles[key]["terrain"])


# ---------------------------------------------------------------- world build
func _spawn(path: String, pos: Vector3, rot_y := 0.0, scl := 1.0) -> Node3D:
	var scene: PackedScene = load(path)
	if scene == null:
		push_warning("Missing asset: " + path)
		return null
	var node: Node3D = scene.instantiate()
	node.position = pos
	node.rotation.y = rot_y
	node.scale = Vector3.ONE * scl
	world_root.add_child(node)
	return node


func _build_light_and_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -60, 0)
	sun.light_color = Color("ffedcc")
	sun.light_energy = 0.68
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 44.0
	sun.shadow_normal_bias = 0.8
	sun.shadow_bias = 0.03
	sun.shadow_opacity = 0.64
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b6c4e3")
	env.ambient_light_energy = 0.48
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _generate_map() -> void:
	var forests: Array[Vector2i] = [
		Vector2i(-4, 0), Vector2i(-4, 1), Vector2i(-3, 0), Vector2i(-3, 1),
		Vector2i(-5, 2), Vector2i(-2, -2), Vector2i(-3, -1), Vector2i(2, 4),
		Vector2i(3, 3), Vector2i(-1, 4)
	]
	var mountains: Array[Vector2i] = [
		Vector2i(4, -4), Vector2i(5, -4), Vector2i(4, -3), Vector2i(5, -2), Vector2i(-5, -1)
	]
	for q in range(-MAP_RADIUS, MAP_RADIUS + 1):
		for r in range(-MAP_RADIUS, MAP_RADIUS + 1):
			if absi(q + r) > MAP_RADIUS:
				continue
			var key := Vector2i(q, r)
			var dist := maxi(maxi(absi(q), absi(r)), absi(q + r))
			var terrain := "grass"
			if dist == MAP_RADIUS and rng.randf() < 0.55:
				terrain = "water"
			elif key in forests:
				terrain = "forest"
			elif key in mountains:
				terrain = "mountain"
			var p := _hex_pos(key)
			var decor: Node3D = null
			if terrain == "water":
				village_terrain.add_tile(key, p, terrain, 0.0)
				if rng.randf() < 0.3:
					_spawn(N + "waterlily_A.gltf", p + Vector3(0.3, VillageTerrain.WATER_SURFACE, 0.2))
			else:
				village_terrain.add_tile(key, p, terrain, float(rng.randi_range(0, 5)) * PI / 3.0)
				if terrain == "forest":
					decor = Node3D.new()
					decor.position = p
					world_root.add_child(decor)
					for i in 3:
						var kind := "A" if i % 2 == 0 else "B"
						var tree_scene: PackedScene = load(N + "tree_single_%s.gltf" % kind)
						var tree: Node3D = tree_scene.instantiate()
						tree.position = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
						tree.scale = Vector3.ONE * rng.randf_range(0.85, 1.15)
						decor.add_child(tree)
				elif terrain == "mountain":
					decor = _spawn(N + "mountain_A_grass_trees.gltf", p + Vector3(0, 0, -0.2),
						rng.randf() * TAU, 0.95)
				elif dist >= 3 and rng.randf() < 0.34:
					decor = _spawn(N + "tree_single_A.gltf",
						p + Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4)),
						rng.randf() * TAU, 0.8)
			tiles[key] = {"terrain": terrain, "decor": decor,
			"fertility": rng.randf_range(0.55, 0.95),
			"forest_stock": rng.randf_range(160.0, 240.0) if terrain == "forest" else 0.0,
			"stone_stock": rng.randf_range(180.0, 320.0) if terrain == "mountain" else 0.0}
	village_terrain.add_batches(world_root)


func _create_initial_village() -> void:
	_add_building("storehouse", Vector2i(0, 0), true)
	var house_keys: Array[Vector2i] = [
		Vector2i(-1, 0), Vector2i(1, -1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(1, 0)
	]
	for key in house_keys:
		var b := _add_building("house", key, true)
		_add_family(int(b["id"]), _hex_pos(key) + Vector3(0.5, 0, 0.5))
	_add_building("lumber", Vector2i(-2, 1), true)
	_add_building("farm", Vector2i(2, 1), true)
	_add_building("farm", Vector2i(1, 2), true)
	for key in [Vector2i(-2, 0), Vector2i(2, -1), Vector2i(0, -1), Vector2i(0, 2)]:
		_place_road(key, true)
	_spawn(P + "barrel.gltf", _hex_pos(Vector2i(0, 0)) + Vector3(0.8, 0, 0.4))
	_spawn(P + "crate_A_big.gltf", _hex_pos(Vector2i(0, 0)) + Vector3(-0.8, 0, 0.5))
	_add_building("well", Vector2i(-1, -1), true)
	_add_building("barn", Vector2i(-2, -1), true)
	for b in _buildings_of_type("bakery"):
		if (b["workers"] as Array).is_empty() and float(b["construction"]) <= 0.0:
			for farm_b in _buildings_of_type("farm"):
				if (farm_b["workers"] as Array).size() >= 2:
					var mover := _find_family(int((farm_b["workers"] as Array)[0]))
					if not mover.is_empty():
						_assign_family(mover, b)
					break
	if _merchant_present() and _food_days() < 22.0 and float(resources["gold"]) > 25.0:
		_merchant_trade(false)
	for b in buildings:
		_auto_assign_workers(b)


func _model_for(type: String) -> String:
	if type == "house":
		var m: String = HOUSE_MODELS[house_variant % HOUSE_MODELS.size()]
		house_variant += 1
		return B + m
	if type == "farm":
		return HarvestPresentation.FIELD_MODEL
	if type in ["storehouse", "granary"]:
		return HarvestPresentation.GRANARY_MODEL
	return B + String(BUILDING_DEFS[type]["model"])


func _building_scale(type: String) -> float:
	match type:
		"farm":
			return HarvestPresentation.FIELD_SCALE
		"storehouse", "granary":
			return HarvestPresentation.GRANARY_SCALE
	return 1.45


func _building_yaw(type: String, default_yaw: float) -> float:
	match type:
		"farm":
			return 0.0
		"storehouse", "granary":
			return HarvestPresentation.GRANARY_YAW
	return default_yaw


func _make_room_on_tile(key: Vector2i) -> void:
	if not tiles.has(key):
		return
	var decor: Node3D = tiles[key]["decor"]
	if decor == null:
		return
	if _terrain_at(key) == "forest":
		# A tower can share a working forest. Keep the timber visible at the edge.
		for i in decor.get_child_count():
			var tree := decor.get_child(i) as Node3D
			tree.position = Vector3.BACK.rotated(Vector3.UP, TAU * i / decor.get_child_count()) * 0.78
			tree.scale *= 0.65
	else:
		decor.queue_free()
		tiles[key]["decor"] = null


func _add_building(type: String, key: Vector2i, free := false) -> Dictionary:
	_make_room_on_tile(key)
	var path := _model_for(type)
	# Keep the original random draw even for models with a fixed orientation.
	var yaw := _building_yaw(type, rng.randf() * TAU)
	var node := _spawn(path, _hex_pos(key), yaw, _building_scale(type))
	if type in ["farm", "granary", "storehouse"]:
		harvest.apply_finish(node)
	var b := {
		"id": next_building_id, "type": type, "key": key,
		"node": node, "workers": [] as Array[int],
		"stock": {}, "input_stock": {}, "condition": 100.0,
		"construction": 0.0 if free else float(BUILDING_DEFS[type]["build_days"]) if BUILDING_DEFS.has(type) else 0.0,
		"build_progress": 0.0, "crop_growth": 0.0, "crop_state": "fallow",
		"fertility": float(tiles[key]["fertility"]) if tiles.has(key) else 0.7,
		"continuous_years": 0, "fallow": false, "sown_year": -1, "rest_year": -1, "last_reason": "",
		"produced_today": 0.0, "land_tenure": "đất chung"
	}
	if type == "church":
		b["land_tenure"] = "đất nhà thờ"
	elif type in ["storehouse", "market", "tower", "granary"]:
		b["land_tenure"] = "đất lãnh chúa"
	next_building_id += 1
	buildings.append(b)
	occupied[key] = int(b["id"])
	village_paths.invalidate()
	if type == "farm":
		harvest.register_field(b)
	if not free:
		_auto_assign_workers(b)
	return b


func _place_road(key: Vector2i, free := false) -> void:
	roads[key] = 1.0 if free else 0.0
	_make_room_on_tile(key)
	village_terrain.add_road(world_root, _hex_pos(key))
	village_paths.invalidate()


func _add_family(home_id: int, pos: Vector3) -> Dictionary:
	var marker := _make_villager_marker()
	marker.position = pos
	marker.hide()
	world_root.add_child(marker)
	var people := rng.randi_range(3, 6)
	var f := {
		"id": next_family_id,
		"name": FAMILY_NAMES[next_name_index % FAMILY_NAMES.size()],
		"home_id": home_id, "work_id": -1, "node": marker,
		"travel_pos": pos, "walking_leg": VillagePaths.Leg.new(),
		"state": "rest", "timer": rng.randf_range(0.5, 2.5),
		"target": pos, "bob": rng.randf() * TAU,
		"people": people, "labor": maxi(1, people - 2),
		"class": CLASS_NAMES[next_name_index % 3],
		"tenure": "đất chung" if next_name_index % 3 != 1 else "tá điền đất lãnh chúa",
		"skills": {}, "health": rng.randf_range(72.0, 92.0),
		"happiness": rng.randf_range(58.0, 72.0), "wealth": rng.randf_range(4.0, 14.0),
		"fatigue": 0.0, "sick": 0, "hungry_days": 0, "cold_days": 0,
		"needs": {}, "carrying": {}, "injured": 0
	}
	next_family_id += 1
	next_name_index += 1
	families.append(f)
	return f


func _make_villager_marker() -> Node3D:
	var colors := [Color(0.75, 0.3, 0.25), Color(0.25, 0.45, 0.8),
		Color(0.3, 0.65, 0.35), Color(0.85, 0.65, 0.2), Color(0.55, 0.35, 0.7)]
	return SettlerPresentation.new(colors[rng.randi_range(0, colors.size() - 1)])


# ---------------------------------------------------------------- camera/input
func _build_camera() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = cam_size
	camera.near = 6.0
	camera.far = 58.0
	add_child(camera)
	_update_camera()


func _update_camera() -> void:
	var offset := Vector3(
		sin(cam_yaw) * cos(cam_pitch),
		sin(cam_pitch),
		cos(cam_yaw) * cos(cam_pitch)) * 30.0
	camera.position = cam_target + offset
	camera.look_at(cam_target, Vector3.UP)
	camera.size = cam_size


func _build_highlight() -> void:
	highlight = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.92
	cyl.bottom_radius = 0.92
	cyl.height = 0.1
	cyl.radial_segments = 6
	highlight.mesh = cyl
	highlight.rotation.y = PI / 6.0
	highlight_mat = StandardMaterial3D.new()
	highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.45)
	highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight.material_override = highlight_mat
	highlight.visible = false
	add_child(highlight)


func _mouse_hex() -> Vector2i:
	var mouse := get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var dir := camera.project_ray_normal(mouse)
	if absf(dir.y) < 0.0001:
		return Vector2i(999, 999)
	var t := -origin.y / dir.y
	if t < 0.0:
		return Vector2i(999, 999)
	return _pos_to_hex(origin + dir * t)


func _process(delta: float) -> void:
	_handle_camera_keys(delta)
	if not paused and not event_open:
		var sim_delta := delta * sim_speed
		_update_time(sim_delta)
		_update_families(sim_delta)
		_update_mayor_marker(sim_delta)
		_update_arrivals(sim_delta)
		if not event_open:
			harvest.advance(sim_delta, buildings, _storehouse_pos())
		if leave_cooldown > 0.0:
			leave_cooldown -= sim_delta
	_update_hover()
	ui_timer -= delta
	if ui_timer <= 0.0:
		ui_timer = 0.25
		_update_ui()
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false


func _handle_camera_keys(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1.0
	if move == Vector2.ZERO:
		return
	var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	cam_target += (right * move.x - forward * move.y) * delta * cam_size * 0.55
	cam_target.x = clampf(cam_target.x, -11.0, 11.0)
	cam_target.z = clampf(cam_target.z, -11.0, 11.0)
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			cam_yaw -= event.relative.x * 0.008
			cam_pitch = clampf(cam_pitch + event.relative.y * 0.005, 0.45, 1.35)
			_update_camera()
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
			var scale_factor := cam_size / 720.0
			var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
			var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
			cam_target += (-right * event.relative.x + forward * event.relative.y) * scale_factor
			cam_target.x = clampf(cam_target.x, -11.0, 11.0)
			cam_target.z = clampf(cam_target.z, -11.0, 11.0)
			_update_camera()
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				cam_size = clampf(cam_size - 1.0, 5.0, 24.0)
				_update_camera()
			MOUSE_BUTTON_WHEEL_DOWN:
				cam_size = clampf(cam_size + 1.0, 5.0, 24.0)
				_update_camera()
			MOUSE_BUTTON_LEFT:
				if not event_open:
					_handle_left_click(_mouse_hex())
			MOUSE_BUTTON_RIGHT:
				if build_mode != "":
					_set_build_mode("")
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_set_build_mode("")
			KEY_SPACE:
				paused = not paused
				_update_ui(true)
			KEY_1:
				_set_speed(1.0)
			KEY_2:
				_set_speed(2.0)
			KEY_3:
				_set_speed(4.0)


func _update_hover() -> void:
	hover_key = _mouse_hex()
	if build_mode == "" or not tiles.has(hover_key):
		highlight.visible = false
		if ghost != null:
			ghost.visible = false
		return
	hover_valid = _placement_error(build_mode, hover_key) == ""
	highlight.visible = true
	highlight.position = _hex_pos(hover_key) + Vector3(0, 0.06, 0)
	highlight_mat.albedo_color = Color(0.3, 1.0, 0.4, 0.45) if hover_valid \
		else Color(1.0, 0.3, 0.25, 0.45)
	if ghost != null:
		ghost.visible = build_mode != "road"
		ghost.position = _hex_pos(hover_key)


# ---------------------------------------------------------------- building
func _placement_error(type: String, key: Vector2i) -> String:
	if not tiles.has(key):
		return "Ngoài bản đồ."
	var terrain := _terrain_at(key)
	if terrain == "water":
		return "Không xây được trên nước."
	if terrain == "mountain":
		return "Không xây được trên núi (mỏ đá đặt cạnh núi)."
	if occupied.has(key):
		return "Ô này đã có công trình."
	if roads.has(key):
		return "Ô này đã có đường."
	match type:
		"lumber":
			if terrain != "forest" and not _adjacent_terrain(key, "forest"):
				return "Trại gỗ phải ở trên hoặc cạnh ô rừng."
		"quarry":
			if not _adjacent_terrain(key, "mountain"):
				return "Mỏ đá phải đặt cạnh ô núi."
		"tower":
			if terrain not in ["grass", "forest"]:
				return "Tháp canh cần ô cỏ hoặc bìa rừng."
		_:
			if terrain != "grass":
				return "Công trình này cần ô cỏ trống (đất màu mỡ %.0f%%)." % (float(tiles[key]["fertility"]) * 100.0)
	return ""


func _adjacent_terrain(key: Vector2i, terrain: String) -> bool:
	for n in _neighbors(key):
		if _terrain_at(n) == terrain:
			return true
	return false


func _can_afford(cost: Dictionary) -> bool:
	for k in cost.keys():
		if float(resources[k]) < float(cost[k]):
			return false
	return true


func _pay_cost(cost: Dictionary) -> void:
	for k in cost.keys():
		resources[k] = float(resources[k]) - float(cost[k])


func _cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for k in cost.keys():
		parts.append("%d %s" % [int(cost[k]), String(RES_NAMES[k])])
	return ", ".join(parts)


func _handle_left_click(key: Vector2i) -> void:
	if build_mode != "":
		_try_build_at(build_mode, key)
		return
	if occupied.has(key) and int(occupied[key]) > 0:
		selected_building_id = int(occupied[key])
	else:
		selected_building_id = -1
	_update_ui(true)


func _try_build_at(type: String, key: Vector2i) -> bool:
	var def: Dictionary = BUILDING_DEFS[type]
	var err := _placement_error(type, key)
	if err != "":
		_show_toast(err)
		return false
	if not _can_afford(def["cost"]):
		_show_toast("Không đủ tài nguyên: cần %s." % _cost_text(def["cost"]))
		return false
	_pay_cost(def["cost"])
	if type == "road":
		_place_road(key)
		_add_log("Bắt đầu đắp đường đất (nửa ngày công, mưa sẽ chậm).")
	else:
		if type == "lumber" and _terrain_at(key) == "forest":
			tiles[key]["terrain"] = "grass"
		var b := _add_building(type, key)
		selected_building_id = int(b["id"])
		_add_log("Khởi công %s: cần %.1f ngày công và nhân công xây; vật liệu đã xuất kho." % [String(def["name"]), float(def["build_days"])])
	if not _can_afford(def["cost"]):
		_set_build_mode("")
	_update_ui(true)
	return true


func _set_build_mode(type: String) -> void:
	build_mode = type
	if ghost != null:
		ghost.queue_free()
		ghost = null
	if type != "" and type != "road":
		var scene: PackedScene = load(_model_for(type))
		if scene != null:
			ghost = scene.instantiate()
			ghost.scale = Vector3.ONE * _building_scale(type)
			ghost.rotation.y = _building_yaw(type, 0.0)
			if type in ["farm", "granary"]:
				harvest.apply_finish(ghost)
			if type == "farm":
				(ghost.find_child("Ripe rice", true, false) as Node3D).hide()
			_set_ghost_transparency(ghost)
			add_child(ghost)
	_update_ui(true)


func _set_ghost_transparency(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).transparency = 0.55
		(node as GeometryInstance3D).cast_shadow = \
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_set_ghost_transparency(child)


# ---------------------------------------------------------------- simulation
func _season_index() -> int:
	return int((day - 1) % 28) / 7


func _is_winter() -> bool:
	return _season_index() == 3


func _update_time(delta: float) -> void:
	day_timer += delta
	if day_timer >= DAY_LENGTH:
		day_timer -= DAY_LENGTH
		day += 1
		_on_new_day()


# ---------------------------------------------------------------- mechanics helpers
func _population() -> int:
	var total := 0
	for f in families:
		total += int(f["people"])
	return total

func _food_total() -> float:
	return float(resources["grain"]) + float(resources["bread"]) + float(resources["diverse"]) * 0.7

func _food_days() -> float:
	var pop := maxi(1, _population())
	return _food_total() / (0.11 * float(pop))

func _seed_reserve() -> float:
	# Reserve seed grain for the next crop. Households, bakers, and merchants
	# must leave it untouched so a food shortage cannot prevent the next sowing.
	return 6.0 * float(_buildings_of_type("farm").size())


func _storage_capacity() -> float:
	var cap := 420.0
	for b in _buildings_of_type("granary"):
		if float(b["construction"]) <= 0.0:
			cap += 260.0
	return cap

func _storage_used() -> float:
	var total := 0.0
	for res in ["wood", "planks", "stone", "ore", "grain", "bread", "diverse", "tools", "weapons"]:
		total += float(resources[res])
	return total

func _deposit_to_store(res: String, amount: float) -> float:
	if res == "gold":
		resources["gold"] = float(resources["gold"]) + amount
		return amount
	var room := maxf(0.0, _storage_capacity() - _storage_used())
	var accepted := minf(amount, room)
	resources[res] = float(resources[res]) + accepted
	return accepted

func _add_stock(b: Dictionary, res: String, amount: float) -> void:
	var stock: Dictionary = b["stock"]
	stock[res] = float(stock.get(res, 0.0)) + amount
	b["stock"] = stock
	b["produced_today"] = float(b["produced_today"]) + amount

func _take_input(b: Dictionary, res: String, want: float) -> float:
	var stock: Dictionary = b["input_stock"]
	var take := minf(want, float(stock.get(res, 0.0)))
	stock[res] = float(stock.get(res, 0.0)) - take
	b["input_stock"] = stock
	return take

func _input_needed(type: String) -> Dictionary:
	match type:
		"bakery": return {"grain": 8.0}
		"barn": return {"grain": 3.0} if _is_winter() else {}
		"carpenter": return {"wood": 8.0}
		"smith": return {"ore": 3.0, "wood": 4.0}
	return {}

func _pickup_inputs(f: Dictionary) -> void:
	var b := _find_building(int(f["work_id"]))
	if b.is_empty():
		return
	var need := _input_needed(String(b["type"]))
	var carried: Dictionary = {}
	for res in need.keys():
		var have := float((b["input_stock"] as Dictionary).get(res, 0.0))
		var want := maxf(0.0, float(need[res]) - have)
		var available := float(resources[res])
		if res == "grain":
			available = maxf(0.0, available - _seed_reserve())
		var take := minf(want, available)
		if take > 0.0:
			resources[res] = float(resources[res]) - take
			carried[res] = take
	f["carrying"] = carried

func _deposit_carried_input(f: Dictionary, b: Dictionary) -> void:
	var carried: Dictionary = f["carrying"]
	if carried.is_empty():
		return
	var stock: Dictionary = b["input_stock"]
	for res in carried.keys():
		stock[res] = float(stock.get(res, 0.0)) + float(carried[res])
	b["input_stock"] = stock
	f["carrying"] = {}

func _skill_of(f: Dictionary, type: String) -> float:
	return float((f["skills"] as Dictionary).get(type, 0.25))

func _gain_skill(f: Dictionary, type: String, amount: float) -> void:
	var skills: Dictionary = f["skills"]
	skills[type] = clampf(float(skills.get(type, 0.25)) + amount, 0.0, 1.0)
	f["skills"] = skills

func _worker_efficiency(f: Dictionary, b: Dictionary) -> float:
	var eff := 0.65 + _skill_of(f, String(b["type"])) * 0.7
	eff *= 0.55 + float(int(f["labor"])) * 0.22
	eff *= clampf(float(f["health"]) / 85.0, 0.45, 1.15)
	eff *= 1.0 - float(f["fatigue"]) / 220.0
	# Heavy taxes or failed harvests leave poor households short of seed and tools.
	# Their productivity and resilience fall. Wealthier households work more efficiently.
	eff *= clampf(0.84 + float(f["wealth"]) * 0.016, 0.84, 1.08)
	eff *= 0.55 + float(b["condition"]) / 220.0
	if float(resources["tools"]) >= float(families.size()) * 0.6:
		eff *= 1.18
	elif float(resources["tools"]) < 2.0:
		eff *= 0.78
	if militia_active and _family_in_militia(f):
		eff *= 0.35
	if int(f["sick"]) > 0 or int(f["injured"]) > 0:
		eff *= 0.45
	return clampf(eff, 0.12, 1.9)

func _forest_stock_near(b: Dictionary) -> float:
	var total := 0.0
	var key: Vector2i = b["key"]
	if tiles.has(key):
		total += float(tiles[key]["forest_stock"])
	for n in _neighbors(key):
		if tiles.has(n):
			total += float(tiles[n]["forest_stock"])
	return total

func _consume_forest_near(b: Dictionary, amount: float) -> void:
	_work_timber.clear()
	var left := amount
	var keys: Array[Vector2i] = [b["key"]]
	keys.append_array(_neighbors(b["key"]))
	for key in keys:
		if left <= 0.0:
			break
		if not tiles.has(key):
			continue
		var take := minf(left, float(tiles[key]["forest_stock"]))
		tiles[key]["forest_stock"] = float(tiles[key]["forest_stock"]) - take
		left -= take

func _stone_stock_near(b: Dictionary) -> float:
	var total := 0.0
	for n in _neighbors(b["key"]):
		if tiles.has(n):
			total += float(tiles[n]["stone_stock"])
	return total

func _consume_stone_near(b: Dictionary, amount: float) -> void:
	var left := amount
	for n in _neighbors(b["key"]):
		if left <= 0.0:
			break
		if not tiles.has(n):
			continue
		var take := minf(left, float(tiles[n]["stone_stock"]))
		tiles[n]["stone_stock"] = float(tiles[n]["stone_stock"]) - take
		left -= take

func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq := a.x - b.x
	var dr := a.y - b.y
	return maxi(maxi(absi(dq), absi(dr)), absi(dq + dr))

func _nearest_building_distance(key: Vector2i, type: String) -> int:
	var best := 99
	for b in _buildings_of_type(type):
		if float(b["construction"]) <= 0.0:
			best = mini(best, _hex_distance(key, b["key"]))
	return best

func _stat_add(key: String, amount: float) -> void:
	season_stats[key] = float(season_stats.get(key, 0.0)) + amount
	year_stats[key] = float(year_stats.get(key, 0.0)) + amount

func _roll_weather() -> String:
	var roll := rng.randf()
	match _season_index():
		0:
			return "rain" if roll < 0.35 else "clear"
		1:
			if roll < 0.18:
				return "drought"
			return "rain" if roll < 0.42 else "clear"
		2:
			if roll < 0.16:
				return "storm"
			return "rain" if roll < 0.5 else "clear"
		_:
			if roll < 0.3:
				return "snow"
			return "frost" if roll < 0.55 else "clear"

func _weather_factor() -> float:
	match weather:
		"rain": return 1.08 if _season_index() in [0, 1] else 0.92
		"drought": return 0.62
		"frost": return 0.72
		"storm": return 0.78
		"snow": return 0.85
	return 1.0

func _farm_haul_block(b: Dictionary) -> String:
	if float(b["stock"].get("grain", 0.0)) > 0.0:
		if (b["workers"] as Array).is_empty():
			return "Thiếu người chở lúa về kho"
		if _storage_used() >= _storage_capacity() - 0.01:
			return "Kho đầy, ngũ cốc chờ ở ruộng"
	return ""

func _farm_reason(b: Dictionary) -> String:
	var blocked := _farm_haul_block(b)
	if not blocked.is_empty():
		return blocked
	if float(b["stock"].get("grain", 0.0)) > 0.0:
		return "Đã gặt, còn lúa chờ vận chuyển"
	if float(b["fertility"]) < 0.35:
		return "Ruộng bạc màu, cần bỏ hóa/luân canh"
	match String(b["crop_state"]):
		"fallow": return "Đất bỏ hóa phục hồi màu mỡ"
		"sown": return "Đã gieo, chờ nảy mầm"
		"growing":
			if float(b["crop_growth"]) >= 0.82:
				return "Lúa chín, chờ vụ gặt mùa thu"
			return "Lúa đang lớn (%.0f%%)" % (float(b["crop_growth"]) * 100.0)
		"ready": return "Lúa chín, chờ gặt/chở về kho"
	return ""

func _update_construction() -> void:
	for key in roads.keys():
		if float(roads[key]) < 1.0:
			roads[key] = minf(1.0, float(roads[key]) + (0.5 if weather in ["rain", "storm", "snow"] else 1.0))
			if float(roads[key]) >= 1.0:
				_add_log("Một ô đường đất đã đắp xong.")
	var builders := 0
	for f in families:
		if int(f["work_id"]) <= 0 and int(f["sick"]) <= 0:
			builders += 1
	for b in buildings:
		if float(b["construction"]) <= 0.0:
			continue
		var assigned := maxi(1, (b["workers"] as Array).size())
		var crew := assigned + mini(builders, 2)
		var speed := 0.55 * float(crew)
		if weather in ["storm", "snow"]:
			speed *= 0.55
		elif weather == "rain":
			speed *= 0.8
		b["build_progress"] = float(b["build_progress"]) + speed
		b["last_reason"] = "Đang xây %.0f/%.1f ngày công" % [float(b["build_progress"]), float(b["construction"])]
		if float(b["build_progress"]) >= float(b["construction"]):
			b["construction"] = 0.0
			b["last_reason"] = ""
			_add_log("%s đã xây xong." % _building_name(b))
			_on_building_completed(b)
			_auto_assign_workers(b)

func _on_building_completed(b: Dictionary) -> void:
	match String(b["type"]):
		"church":
			_change_relation("church", 1)
			reputation = clampf(reputation + 3.0, 0.0, 100.0)
			_add_log("Nhà thờ hoàn thành: Giáo hội có chỗ đứng chính thức trong làng.")
		"market":
			reputation = clampf(reputation + 2.0, 0.0, 100.0)
			if mayor_id == "tobin":
				_change_loyalty(5)
			_add_log("Chợ mở cửa: hàng hóa và tin tức bắt đầu chảy qua làng.")
		"tower":
			if mayor_id == "rurik":
				_change_loyalty(5)


func _update_maintenance() -> void:
	for b in buildings:
		if float(b["construction"]) > 0.0:
			continue
		var decay := 0.22
		if weather in ["storm", "rain", "snow"]:
			decay += 0.18
		if String(b["type"]) in ["lumber", "quarry", "smith"]:
			decay += 0.08
		b["condition"] = clampf(float(b["condition"]) - decay, 5.0, 100.0)
		if float(b["condition"]) < 45.0:
			b["last_reason"] = "Công trình xuống cấp (%.0f%%), cần sửa" % float(b["condition"])

func _repair_selected() -> void:
	var b := _find_building(selected_building_id)
	if b.is_empty() or float(b["condition"]) > 92.0:
		_show_toast("Công trình chưa cần sửa.")
		return
	if float(resources["wood"]) < 4.0 and float(resources["planks"]) < 2.0:
		_show_toast("Thiếu vật liệu để sửa (cần 2 ván hoặc 4 gỗ).")
		return
	if float(resources["gold"]) < 2.0:
		_show_toast("Thiếu vàng trả thợ sửa (cần 2 vàng + vật liệu).")
		return
	resources["gold"] = float(resources["gold"]) - 2.0
	daily_expense += 2.0
	_stat_add("expense", 2.0)
	if float(resources["planks"]) >= 2.0:
		resources["planks"] = float(resources["planks"]) - 2.0
	else:
		resources["wood"] = float(resources["wood"]) - 4.0
	b["condition"] = minf(100.0, float(b["condition"]) + 45.0)
	b["last_reason"] = ""
	_add_log("Đã sửa %s." % _building_name(b))
	_update_ui(true)

func _update_farms() -> void:
	harvest.reset_day()
	var season := _season_index()
	for b in _buildings_of_type("farm"):
		if float(b["construction"]) > 0.0:
			continue
		var workers := (b["workers"] as Array).size()
		# Routine crop progress is shown on selection. Reserve warnings for blocked work.
		if float(b["condition"]) >= 45.0:
			b["last_reason"] = ""
		match season:
			0:
				if int(b.get("rest_year", -1)) == int((day - 1) / 28):
					b["fallow"] = true
					b["last_reason"] = "Luân canh: bỏ hóa cả năm để phục hồi đất"
				elif String(b["crop_state"]) == "fallow" and int(b["sown_year"]) != int((day - 1) / 28):
					var seed := 6.0
					if float(resources["grain"]) >= seed and workers > 0:
						resources["grain"] = float(resources["grain"]) - seed
						b["crop_state"] = "sown"
						b["sown_year"] = int((day - 1) / 28)
						b["crop_growth"] = 0.08
						b["fallow"] = false
					else:
						b["fallow"] = true
						b["last_reason"] = "Bỏ hóa năm nay (thiếu giống hoặc nhân công)"
				if String(b["crop_state"]) == "sown":
					b["crop_growth"] = minf(0.45, float(b["crop_growth"]) + 0.055 * _weather_factor())
			1:
				if String(b["crop_state"]) in ["sown", "growing"]:
					b["crop_state"] = "growing"
					var care := 0.75 + float(workers) * 0.22
					b["crop_growth"] = minf(1.0, float(b["crop_growth"]) + 0.075 * care * _weather_factor())
			2:
				if String(b["crop_state"]) in ["growing", "sown"]:
					b["crop_state"] = "ready"
					var eff := 0.7
					for fid in b["workers"]:
						var f := _find_family(int(fid))
						if not f.is_empty():
							eff = maxf(eff, _worker_efficiency(f, b))
					var yield_amount := 135.0 * float(b["fertility"]) * float(b["crop_growth"]) * clampf(eff, 0.6, 1.25) * (0.55 + 0.25 * float(workers))
					_add_stock(b, "grain", yield_amount)
					_stat_add("harvest", yield_amount)
					b["crop_state"] = "fallow"
					b["crop_growth"] = 0.0
					b["continuous_years"] = int(b["continuous_years"]) + 1
					b["fertility"] = clampf(float(b["fertility"]) - 0.10 - 0.03 * float(int(b["continuous_years"])), 0.18, 1.0)
					_add_log("Thu hoạch một ruộng: %.0f ngũ cốc ở bãi, cần chở về kho." % yield_amount)
			3:
				b["crop_state"] = "fallow"
				if (day - 1) % 28 == 21:
					# Restore fertility once per winter.
					b["fertility"] = clampf(float(b["fertility"]) + 0.045, 0.18, 1.0)
					if not _buildings_of_type("barn").is_empty():
						# Spread manure over the fields in winter.
						b["fertility"] = clampf(float(b["fertility"]) + 0.03, 0.18, 1.0)
					if bool(b["fallow"]):
						b["fertility"] = clampf(float(b["fertility"]) + 0.08, 0.18, 1.0)
						b["continuous_years"] = 0
		# Farmers haul part of the remaining harvest from the field each day.
		var stock: Dictionary = b["stock"]
		if float(stock.get("grain", 0.0)) > 0.0 and workers > 0:
			var haul := minf(float(stock["grain"]), 9.0 * float(workers) * (0.65 if weather in ["storm", "snow"] else 1.0))
			var accepted := _deposit_to_store("grain", haul)
			stock["grain"] = float(stock["grain"]) - accepted
			b["stock"] = stock
			harvest.grain_received(b, accepted)
		harvest.update_field(b)

func _update_regrowth_and_spoilage() -> void:
	_work_timber.clear()
	for key in tiles.keys():
		if String(tiles[key]["terrain"]) == "forest":
			var stock := float(tiles[key]["forest_stock"])
			tiles[key]["forest_stock"] = minf(260.0, stock + (2.4 if _season_index() in [0, 1] else 0.8))
	var granaries := 0
	for b in _buildings_of_type("granary"):
		if float(b["construction"]) <= 0.0:
			granaries += 1
	var rates := {"grain": 0.006, "bread": 0.04, "diverse": 0.03}
	for res in rates.keys():
		var rate := float(rates[res]) * (0.45 if granaries > 0 else 1.0)
		if weather in ["rain", "storm"]:
			rate *= 1.5
		var loss := float(resources[res]) * rate
		resources[res] = maxf(0.0, float(resources[res]) - loss)
		_stat_add("spoilage", loss)
	if float(resources["tools"]) > 0.0 and rng.randf() < 0.35:
		resources["tools"] = maxf(0.0, float(resources["tools"]) - 0.25)

func _consume_food_amount(amount: float) -> float:
	var left := amount
	for res in ["bread", "grain", "diverse"]:
		var take := minf(left, float(resources[res]))
		resources[res] = float(resources[res]) - take
		left -= take
		if left <= 0.0:
			break
	return amount - left

func _update_households() -> void:
	var pop := maxi(1, _population())
	var staple_need := 0.11 * float(pop)
	var diverse_need := 0.035 * float(pop)
	var bread_use := minf(staple_need * 0.55, float(resources["bread"]))
	var grain_use := minf(staple_need - bread_use,
		maxf(0.0, float(resources["grain"]) - _seed_reserve()))
	var extra_bread := minf(staple_need - bread_use - grain_use, float(resources["bread"]) - bread_use)
	bread_use += extra_bread
	resources["bread"] = float(resources["bread"]) - bread_use
	resources["grain"] = float(resources["grain"]) - grain_use
	var diverse_use := minf(diverse_need, float(resources["diverse"]))
	resources["diverse"] = float(resources["diverse"]) - diverse_use
	var food_ratio := clampf((bread_use + grain_use) / maxf(0.01, staple_need), 0.0, 1.0)
	var diverse_ratio := clampf(diverse_use / maxf(0.01, diverse_need), 0.0, 1.0)
	var wood_need := (0.075 if _is_winter() else 0.025) * float(pop)
	var wood_use := minf(wood_need, float(resources["wood"]))
	resources["wood"] = float(resources["wood"]) - wood_use
	var heat_ratio := clampf(wood_use / maxf(0.01, wood_need), 0.0, 1.0)
	var has_market := _buildings_of_type("market").any(func(b): return float(b["construction"]) <= 0.0)
	var has_church := _buildings_of_type("church").any(func(b): return float(b["construction"]) <= 0.0)
	var breakdown := {"lương thực": 0.0, "đa dạng": 0.0, "củi sưởi": 0.0, "nước": 0.0,
		"chợ": 0.0, "nhà thờ": 0.0, "an ninh": 0.0, "thuế": 0.0, "sức khỏe": 0.0}
	var total_happy := 0.0
	for f in families:
		var home := _find_building(int(f["home_id"]))
		var home_key: Vector2i = home["key"] if not home.is_empty() else Vector2i.ZERO
		var well_dist := _nearest_building_distance(home_key, "well")
		var market_dist := _nearest_building_distance(home_key, "market")
		var water_score := 1.0 if well_dist <= 2 else (0.55 if well_dist <= 4 else 0.2)
		var market_score := 0.15
		if has_market:
			market_score = 1.0 if market_dist <= 2 else (0.65 if market_dist <= 4 else 0.3)
		var access := 0.65 + market_score * 0.35
		var my_food := food_ratio * access
		var my_diverse := diverse_ratio * access
		var wealth_effect := clampf((float(f["wealth"]) - 8.0) * 0.35, -6.0, 4.0)
		var target := 18.0
		target += my_food * 30.0
		target += my_diverse * 10.0
		target += heat_ratio * (10.0 if _is_winter() else 4.0)
		target += water_score * 7.0
		target += market_score * 7.0
		target += 5.0 if has_church else -4.0
		target += security_score * 0.08
		target += [4.0, -3.0, -14.0][tax_policy]
		target += wealth_effect
		# Leaking roofs and cracked walls make homes less comfortable until repaired.
		if not home.is_empty():
			target += clampf((float(home["condition"]) - 75.0) * 0.12, -5.0, 2.0)
		target += 3.0 if mayor_id == "marta" else 0.0
		target += story_mood
		if militia_active and _family_in_militia(f):
			target -= 3.0 if mayor_id == "rurik" else 7.0
		f["happiness"] = clampf(float(f["happiness"]) + clampf(target - float(f["happiness"]), -7.0, 5.0), 0.0, 100.0)
		total_happy += float(f["happiness"])
		f["needs"] = {"food": my_food, "diverse": my_diverse, "heat": heat_ratio,
			"water": water_score, "market": market_score}
		if my_food < 0.75:
			f["hungry_days"] = int(f["hungry_days"]) + 1
		else:
			f["hungry_days"] = 0
		if heat_ratio < 0.7 and _is_winter():
			f["cold_days"] = int(f["cold_days"]) + 1
		else:
			f["cold_days"] = 0
		var health_target := 38.0 + my_food * 30.0 + my_diverse * 15.0 + water_score * 12.0 + heat_ratio * 5.0
		health_target += clampf((float(f["wealth"]) - 8.0) * 0.3, -5.0, 3.0)
		if diverse_ratio < 0.3:
			health_target -= 12.0  # A poor diet leads to malnutrition and frequent minor illnesses.
		if not has_market:
			health_target -= 4.0  # Shortages of salt, medicine, and essentials.
		if not has_church:
			health_target -= 2.0  # Limited relief and care for the sick.
		f["health"] = clampf(float(f["health"]) + clampf(health_target - float(f["health"]), -4.0, 2.5), 5.0, 100.0)
		if int(f["sick"]) > 0:
			f["sick"] = int(f["sick"]) - 1
			f["health"] = clampf(float(f["health"]) - 1.5, 5.0, 100.0)
		elif float(f["health"]) < 58.0 and rng.randf() < (0.22 if diverse_ratio < 0.3 else 0.10):
			f["sick"] = rng.randi_range(2, 5)
			_add_log("%s có người ốm vì thiếu ăn/nước sạch." % String(f["name"]))
			_stat_add("sickness", 1.0)
		if int(f["injured"]) > 0:
			f["injured"] = int(f["injured"]) - 1
		f["fatigue"] = clampf(float(f["fatigue"]) + (3.0 if _season_index() in [0, 2] else 1.2) - (5.0 if int(f["work_id"]) <= 0 else 0.0), 0.0, 100.0)
		breakdown["lương thực"] += (my_food - 0.7) * 24.0 / float(families.size())
		breakdown["đa dạng"] += (my_diverse - 0.5) * 12.0 / float(families.size())
		breakdown["củi sưởi"] += (heat_ratio - 0.8) * 10.0 / float(families.size())
		breakdown["nước"] += (water_score - 0.6) * 7.0 / float(families.size())
		breakdown["chợ"] += (market_score - 0.5) * 9.0 / float(families.size())
		breakdown["sức khỏe"] += (float(f["health"]) - 70.0) * 0.08 / float(families.size())
	breakdown["nhà thờ"] = 5.0 if has_church else -4.0
	breakdown["an ninh"] = (security_score - 50.0) * 0.08
	breakdown["thuế"] = [4.0, -3.0, -14.0][tax_policy]
	happiness_breakdown = breakdown
	approval = clampf(total_happy / maxf(1.0, float(families.size())), 0.0, 100.0)
	story_mood = move_toward(story_mood, 0.0, 0.7)

func _update_economy() -> void:
	daily_income = 0.0
	daily_expense = 0.0
	var tax_rate: float = [0.008, 0.02, 0.042][tax_policy]
	for f in families:
		var class_factor := 1.0
		match String(f["class"]):
			"thương nhân": class_factor = 1.7
			"thợ thủ công": class_factor = 1.3
			"tá điền": class_factor = 0.75
			"giáo sĩ": class_factor = 0.4
		var tax := minf(float(f["wealth"]) * 0.25, tax_rate * float(int(f["people"])) * class_factor)
		f["wealth"] = maxf(0.0, float(f["wealth"]) - tax)
		resources["gold"] = float(resources["gold"]) + tax
		daily_income += tax
		# Households earn income from work, gardens, and markets. High taxes erode
		# ordinary household savings, while low taxes let families build up reserves.
		var household_income := 0.07 + (0.07 if int(f["work_id"]) > 0 else 0.0)
		if _buildings_of_type("market").any(func(b): return float(b["construction"]) <= 0.0):
			household_income += 0.04
		if mayor_id == "tobin":
			household_income += 0.03
		f["wealth"] = float(f["wealth"]) + household_income
	_stat_add("tax", daily_income)
	# Administration, mayoral pay, and upkeep of public buildings and roads
	# cost more as the village grows. Marta reduces these expenses.
	operating_cost_today = _daily_operating_cost()
	resources["gold"] = float(resources["gold"]) - operating_cost_today
	daily_expense += operating_cost_today
	_stat_add("operating", operating_cost_today)
	# Markets sell surplus goods and collect fees. Stocks determine prices.
	_update_prices()
	for b in _buildings_of_type("market"):
		if float(b["construction"]) > 0.0 or (b["workers"] as Array).is_empty():
			continue
		var surplus := maxf(0.0, float(resources["bread"]) - 12.0) if _food_days() > 18.0 else 0.0
		var sell := minf(5.0, surplus)
		if sell > 0.0:
			resources["bread"] = float(resources["bread"]) - sell
			var gain := sell * float(prices["bread"]) * (1.25 if mayor_id == "tobin" else 1.0)
			resources["gold"] = float(resources["gold"]) + gain
			daily_income += gain
			_stat_add("market_sales", gain)
		var diverse_surplus := maxf(0.0, float(resources["diverse"]) - 15.0)
		var diverse_sell := minf(3.0, diverse_surplus)
		if diverse_sell > 0.0:
			resources["diverse"] = float(resources["diverse"]) - diverse_sell
			var diverse_gain := diverse_sell * float(prices["diverse"]) * 0.8 * (1.25 if mayor_id == "tobin" else 1.0)
			resources["gold"] = float(resources["gold"]) + diverse_gain
			daily_income += diverse_gain
			_stat_add("market_sales", diverse_gain)
		var fee := 0.05 * float(families.size()) * (1.5 if mayor_id == "tobin" else 1.0)
		resources["gold"] = float(resources["gold"]) + fee
		daily_income += fee
	# The chapter ending determines whether a tithe or feudal levy applies.
	if ending_id == "theocracy":
		var tithe := minf(2.0, float(resources["grain"]) * 0.03)
		resources["grain"] = float(resources["grain"]) - tithe
		_change_relation("church", 0)
		_stat_add("tithe", tithe)
	elif ending_id == "feudal" and (day - 1) % 7 == 6:
		var due := 4.0
		resources["gold"] = float(resources["gold"]) - due
		daily_expense += due
	# Mobilized militia consume food, grow tired, and gain training.
	if militia_active:
		var ration := 0.12 * float(_militia_families().size())
		_consume_food_amount(ration)
		militia_training = clampf(militia_training + 1.2, 0.0, 100.0)
		militia_fatigue = clampf(militia_fatigue + 4.0, 0.0, 100.0)
	else:
		militia_training = clampf(militia_training - 0.15, 0.0, 100.0)
		militia_fatigue = clampf(militia_fatigue - 6.0, 0.0, 100.0)
	# A deficit triggers a loan from the closest ally. Interest accrues daily and relations deteriorate.
	if float(resources["gold"]) < 0.0 and debt <= 0.0:
		var best := "alder"
		for faction in ["church", "council"]:
			if _relation(faction) > _relation(best):
				best = faction
		debt_faction = best
		debt = -float(resources["gold"]) + 20.0
		resources["gold"] = 20.0
		_add_log("Ngân khố âm: làng vay %.0f vàng từ %s." % [debt, _faction_name(best)])
	if debt > 0.0:
		var interest := debt * 0.004
		debt += interest
		daily_expense += interest
		if float(resources["gold"]) > 45.0:
			var repay := minf(debt, float(resources["gold"]) - 35.0)
			debt -= repay
			resources["gold"] = float(resources["gold"]) - repay
			if debt <= 0.01:
				_add_log("Làng đã trả hết nợ cho %s." % _faction_name(debt_faction))
				debt = 0.0
				debt_faction = ""
	_stat_add("income", daily_income)
	_stat_add("expense", daily_expense)

func _borrow_money(amount := 15.0) -> void:
	# Relief loans from the closest ally accrue interest. Surplus funds repay them automatically.
	var best := "alder"
	for faction in ["church", "council"]:
		if _relation(faction) > _relation(best):
			best = faction
	debt_faction = best
	debt += amount
	resources["gold"] = float(resources["gold"]) + amount
	_add_log("Làng vay cứu trợ %.0f vàng từ %s để mua lương." % [amount, _faction_name(best)])


func _daily_operating_cost() -> float:
	var cost := 0.04 * float(families.size())  # Bookkeeping and administration per household
	if mayor_id != "":
		cost += 0.15  # Mayor’s salary
	for b in buildings:
		if float(b["construction"]) > 0.0:
			continue
		match String(b["type"]):
			"storehouse": cost += 0.08
			"market": cost += 0.12
			"church": cost += 0.10
			"granary": cost += 0.06
			"tower": cost += 0.15
			"well": cost += 0.03
	cost += 0.01 * float(roads.size())
	if mayor_id == "marta":
		cost *= 0.8
	return cost


func _faction_name(faction: String) -> String:
	match faction:
		"alder": return "Gia tộc Alder"
		"church": return "Giáo hội"
		"council": return "Hội đồng"
	return faction

func _update_prices() -> void:
	var pop := float(maxi(1, _population()))
	prices["grain"] = clampf(1.7 - float(resources["grain"]) / (pop * 2.2), 0.45, 2.6)
	prices["bread"] = clampf(2.4 - float(resources["bread"]) / (pop * 1.1), 0.8, 3.8)
	prices["diverse"] = clampf(3.0 - float(resources["diverse"]) / pop, 1.0, 4.5)
	prices["wood"] = clampf(1.5 - float(resources["wood"]) / 120.0, 0.4, 2.2)
	if _is_winter():
		prices["grain"] = float(prices["grain"]) * 1.25
		prices["bread"] = float(prices["bread"]) * 1.2

func _merchant_present() -> bool:
	return day <= merchant_until_day

func _merchant_trade(sell: bool, reserve_gold := 0.0) -> void:
	if not _merchant_present():
		_show_toast("Chưa có thương nhân lưu động trong làng.")
		return
	_update_prices()
	if sell:
		var amount := minf(20.0, maxf(0.0, float(resources["grain"]) - maxf(35.0, _seed_reserve() + 40.0)))
		if amount < 1.0:
			_show_toast("Không có ngũ cốc thặng dư trên mức dự trữ an toàn 35.")
			return
		resources["grain"] = float(resources["grain"]) - amount
		var gain := amount * float(prices["grain"]) * 0.9 * (1.15 if mayor_id == "tobin" else 1.0)
		merchant_trades += 1
		resources["gold"] = float(resources["gold"]) + gain
		_add_log("Bán %.0f ngũ cốc cho thương nhân, thu %.0f vàng." % [amount, gain])
	else:
		var unit_cost := float(prices["grain"]) * 1.15 * (0.85 if mayor_id == "tobin" else 1.0)
		var amount := minf(30.0, floorf(maxf(0.0, float(resources["gold"]) - reserve_gold) / maxf(0.1, unit_cost)))
		if amount < 5.0:
			_show_toast("Thiếu vàng mua ngũ cốc (cần ít nhất %.0f cho 5 đơn vị)." % (5.0 * unit_cost))
			return
		var cost := amount * unit_cost
		resources["gold"] = float(resources["gold"]) - cost
		merchant_trades += 1
		_deposit_to_store("grain", amount)
		_add_log("Mua %.0f ngũ cốc từ thương nhân, tốn %.0f vàng." % [amount, cost])
	_update_ui(true)

func _cycle_tax() -> void:
	tax_policy = (tax_policy + 1) % 3
	_add_log("Chính sách thuế hộ: %s." % TAX_NAMES[tax_policy])
	_show_toast("Thuế %s: %s" % [TAX_NAMES[tax_policy],
		["hộ tích lũy, di cư/sinh trưởng tốt, ngân khố chậm", "cân bằng", "ngân khố nhanh nhưng hộ nghèo đi, danh tiếng/di cư xấu"][tax_policy]])
	_update_ui(true)

func _update_security_and_society() -> void:
	var towers := 0
	for b in _buildings_of_type("tower"):
		if float(b["construction"]) <= 0.0 and not (b["workers"] as Array).is_empty():
			towers += 1
	security_score = clampf(28.0 + towers * 18.0 + militia_training * 0.25 +
		(18.0 if militia_active else 0.0) + _relation("alder") * 2.0 +
		(12.0 if mayor_id == "rurik" else 0.0), 0.0, 100.0)
	order_score = clampf(approval * 0.55 + security_score * 0.35 + _relation("council") * 2.0 +
		(6.0 if mayor_id == "rurik" else 0.0) -
		(18.0 if _food_days() < 7.0 else 0.0), 0.0, 100.0)
	var reputation_drift := clampf((approval - 55.0) * 0.02 + _relation("church") * 0.03, -0.8, 0.8)
	reputation_drift += [0.06, 0.0, -0.12][tax_policy]
	if mayor_id == "rurik":
		reputation_drift += 0.03
	if _buildings_of_type("church").is_empty() and day > 21:
		reputation_drift -= 0.04  # Neighbors view a village without a church as impious.
	reputation = clampf(reputation + reputation_drift, 0.0, 100.0)
	if dispute_cooldown > 0:
		dispute_cooldown -= 1
	# Hunger and disorder can lead to theft and disputes for the mayor to settle.
	# Rurik’s patrols halve the risk of an incident.
	var dispute_chance := 0.22 * (0.5 if mayor_id == "rurik" else 1.0)
	if not event_open and day > 5 and dispute_cooldown <= 0 and order_score < 42.0 and rng.randf() < dispute_chance:
		dispute_cooldown = 5
		_show_dispute_event()
	# A church festival at the start of each season costs food but offers rest and raises morale.
	if (day - 1) % 7 == 0 and day > 1 and not _buildings_of_type("church").is_empty():
		var used := _consume_food_amount(minf(4.0, _food_total() * 0.05))
		if used > 0.5:
			story_mood += 2.0
			_add_log("Ngày lễ ở nhà thờ: dân chia sẻ %.0f lương thực, tinh thần tốt hơn." % used)

func _show_dispute_event() -> void:
	var theft := _food_days() < 14.0 or order_score < 36.0
	if theft:
		var stolen := minf(8.0, float(resources["grain"]) * 0.08 + 2.0)
		resources["grain"] = maxf(0.0, float(resources["grain"]) - stolen)
		_add_log("Trộm lấy mất %.0f ngũ cốc khỏi kho trong đêm." % stolen)
	_show_event("Trộm lương thực" if theft else "Tranh chấp đất và nước",
		"Một hộ bị tố lấy trộm ngũ cốc trong đêm đói." if theft else
		"Hai hộ tranh nhau rãnh nước và ranh vườn; thị trưởng chờ bạn phán xử.")
	_add_event_button("Phạt và bồi thường (trật tự +, hài lòng -2)", _dispute_punish)
	_add_event_button("Cứu trợ/hòa giải, mở kho 6 lương (Hội đồng +1, hài lòng +3)", _dispute_relief,
		_food_total() < 6.0)
	_add_event_button("Bỏ qua (trật tự giảm, danh tiếng -)", _dispute_ignore)

func _dispute_punish() -> void:
	order_score = clampf(order_score + 8.0, 0.0, 100.0)
	story_mood -= 2.0
	_add_log("Thị trưởng xét xử nghiêm: trật tự lập lại, vài hộ bất mãn.")
	_close_event()

func _dispute_relief() -> void:
	_consume_food_amount(6.0)
	_change_relation("council", 1)
	story_mood += 3.0
	_add_log("Làng mở kho cứu trợ và hòa giải tranh chấp.")
	_close_event()

func _dispute_ignore() -> void:
	order_score = clampf(order_score - 10.0, 0.0, 100.0)
	reputation = clampf(reputation - 4.0, 0.0, 100.0)
	_add_log("Tranh chấp bị bỏ qua, dân mất niềm tin vào luật làng.")
	_close_event()

func _update_population() -> void:
	# Base year-end growth on average food reserves over the whole winter
	# to account for fluctuations before the final day.
	if _is_winter():
		winter_food_days_sum += _food_days()
		winter_food_samples += 1
	if (day - 1) % 28 == 27:
		var winter_avg := winter_food_days_sum / float(maxi(1, winter_food_samples)) \
			if winter_food_samples > 0 else _food_days()
		for f in families:
			var birth_chance := clampf(0.08 + (float(f["health"]) - 60.0) * 0.004 +
				(winter_avg - 15.0) * 0.006 + [0.10, 0.0, -0.08][tax_policy] +
				clampf((float(f["wealth"]) - 8.0) * 0.008, -0.05, 0.05), 0.0, 0.45)
			if float(f["health"]) > 58.0 and rng.randf() < birth_chance:
				f["people"] = int(f["people"]) + 1
				f["labor"] = maxi(1, int(f["people"]) - 2)
				_stat_add("births", 1.0)
				_add_log("%s đón thêm một thành viên." % String(f["name"]))
			elif int(f["people"]) > 2 and ((float(f["health"]) < 35.0 and rng.randf() < 0.25) or
					(float(f["health"]) < 50.0 and int(f["hungry_days"]) >= 3 and rng.randf() < 0.18)):
				f["people"] = int(f["people"]) - 1
				f["labor"] = maxi(1, int(f["people"]) - 2)
				_stat_add("deaths", 1.0)
				story_mood -= 3.0
				_add_log("%s mất một người vì bệnh tật/suy kiệt." % String(f["name"]))
		winter_food_days_sum = 0.0
		winter_food_samples = 0
	# Prolonged hardship can drive families away before conditions become critical.
	if families.size() > 3 and leave_cooldown <= 0.0:
		var worst: Dictionary = families[0]
		for f in families:
			if float(f["happiness"]) < float(worst["happiness"]):
				worst = f
		var leave_chance := 0.0
		if approval < 38.0:
			leave_chance = 0.35
		elif float(worst["happiness"]) < 30.0:
			leave_chance = 0.25
		elif tax_policy == 2 and float(worst["wealth"]) < 2.0 and float(worst["happiness"]) < 40.0:
			leave_chance = 0.18
		if leave_chance > 0.0 and rng.randf() < leave_chance:
			leave_cooldown = DAY_LENGTH * 3.0
			_add_log("%s bỏ làng: hài lòng %.0f%%, thuế %s, dự trữ %.0f ngày ăn." %
				[String(worst["name"]), float(worst["happiness"]), TAX_NAMES[tax_policy], _food_days()])
			_stat_add("migration_out", 1.0)
			_remove_family(worst)


func _refresh_warnings() -> void:
	warnings.clear()
	if _food_days() < 14.0:
		warnings.append("Dự trữ chỉ còn %.0f ngày ăn" % _food_days())
	if _storage_used() > _storage_capacity() * 0.92:
		warnings.append("Kho gần đầy (%.0f/%.0f)" % [_storage_used(), _storage_capacity()])
	for b in buildings:
		var reason := String(b["last_reason"])
		if reason.is_empty() and b["type"] == "farm":
			reason = _farm_haul_block(b)
		if not reason.is_empty():
			warnings.append("%s: %s" % [_building_name(b), reason])
		if warnings.size() >= 5:
			break
	for f in families:
		if int(f["hungry_days"]) >= 2:
			warnings.append("%s thiếu ăn %d ngày" % [String(f["name"]), int(f["hungry_days"])])
			break
	if debt > 0.0:
		warnings.append("Đang nợ %.0f vàng (%s)" % [debt, _faction_name(debt_faction)])
	if tax_policy == 2:
		warnings.append("Thuế cao đang rút tài sản hộ và làm xấu danh tiếng/di cư")
	if _buildings_of_type("market").is_empty() and families.size() >= 7:
		warnings.append("Chưa có chợ: hộ thiếu hàng thiết yếu, sức khỏe/hài lòng giảm")
	if _buildings_of_type("church").is_empty() and day > 14:
		warnings.append("Chưa có nhà thờ: tinh thần, cứu trợ và danh tiếng đều kém")

func _season_report(season_name: String) -> String:
	return "Báo cáo mùa %s: thu hoạch %.0f, hao hụt %.0f, thuế %.0f, thu %.0f/chi %.0f, đến %d, đi %d, sinh %d, mất %d. Quan hệ Alder %+d, Giáo hội %+d, Hội đồng %+d." % [
		season_name, float(season_stats.get("harvest", 0.0)), float(season_stats.get("spoilage", 0.0)),
		float(season_stats.get("tax", 0.0)), float(season_stats.get("income", 0.0)),
		float(season_stats.get("expense", 0.0)), int(season_stats.get("migration_in", 0.0)),
		int(season_stats.get("migration_out", 0.0)), int(season_stats.get("births", 0.0)),
		int(season_stats.get("deaths", 0.0)), _relation("alder"), _relation("church"), _relation("council")]

func _show_report() -> void:
	if event_open:
		return
	_show_event("Báo cáo làng", last_report if last_report != "" else _season_report(SEASON_NAMES[_season_index()]))
	_add_event_button("Đã rõ", _close_event)

func _militia_families() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in families:
		if int(f["labor"]) >= 1 and int(f["sick"]) <= 0 and float(f["health"]) > 35.0:
			out.append(f)
	return out

func _family_in_militia(f: Dictionary) -> bool:
	return f in _militia_families()


func _on_new_day() -> void:
	# Daily dependencies run from weather through construction, repairs, farming,
	# spoilage, consumption, taxes, security, social conditions, population, and events.
	weather = forecast
	forecast = _roll_weather()
	if leave_cooldown > 0.0:
		leave_cooldown -= DAY_LENGTH
	for b in buildings:
		b["produced_today"] = 0.0
	_update_construction()
	_update_maintenance()
	_update_farms()
	_update_regrowth_and_spoilage()
	_update_households()
	_update_economy()
	_update_security_and_society()
	_update_population()
	_refresh_warnings()
	if (day - 1) % 7 == 6:
		merchant_until_day = day + 2
		_add_log("Thương nhân lưu động ghé làng 2 ngày. Giá ngũ cốc %.1f, bánh %.1f." %
			[float(prices["grain"]), float(prices["bread"])])
		last_report = _season_report(SEASON_NAMES[_season_index()])
		_add_log(last_report)
		season_stats = {}
	if day == 9 and not raid_warned:
		raid_warned = true
		_add_log("Tin đồn: toán cướp đang tiến về làng, khoảng 2 ngày nữa tới!")
		_show_toast("Cảnh báo: cướp ngày 11. Tháp canh/dân quân/vũ khí quyết định thiệt hại.")
	if day == 11 and not raid_done:
		raid_done = true
		_resolve_raid()
	_check_story_events()
	_update_ui(true)

func _migration_attraction() -> float:
	# Appeal ranges from 0 to 100 and reflects reserves, satisfaction, reputation,
	# security, markets, churches, taxes, and average household wealth.
	var wealth_total := 0.0
	for f in families:
		wealth_total += float(f["wealth"])
	var avg_wealth := wealth_total / maxf(1.0, float(families.size()))
	var score := 14.0 + approval * 0.30 + reputation * 0.20
	score += clampf(_food_days(), 0.0, 40.0) * 0.35
	if _food_days() < 15.0:
		score -= (15.0 - _food_days()) * 2.0
	if mayor_id == "tobin":
		score += 5.0  # Trade networks create jobs.
	score += security_score * 0.08
	if _buildings_of_type("market").any(func(b): return float(b["construction"]) <= 0.0):
		score += 8.0
	if _buildings_of_type("church").any(func(b): return float(b["construction"]) <= 0.0):
		score += 6.0
	score += [14.0, 0.0, -22.0][tax_policy]
	score += clampf((avg_wealth - 8.0) * 0.8, -6.0, 6.0)
	if order_score < 42.0:
		score -= (42.0 - order_score) * 0.5
	if debt > 0.0:
		score -= 6.0
	return clampf(score, 0.0, 100.0)


func _migration_probability() -> float:
	return clampf((_migration_attraction() - 45.0) / 65.0, 0.02, 0.75)


func _update_arrivals(delta: float) -> void:
	arrival_timer += delta
	if arrival_timer < DAY_LENGTH * 2.0:
		return
	arrival_timer = 0.0
	var empty_house_id := -1
	for b in _buildings_of_type("house"):
		if float(b["construction"]) <= 0.0 and not _house_occupied(int(b["id"])):
			empty_house_id = int(b["id"])
			break
	if empty_house_id < 0:
		return
	if rng.randf() >= _migration_probability():
		return
	var edge := _hex_pos(Vector2i(0, MAP_RADIUS)) + Vector3(0, 0, 2.0)
	var f := _add_family(empty_house_id, edge)
	f["state"] = "to_home"
	f["wealth"] = rng.randf_range(2.0, 10.0)
	_auto_assign_family(f)
	_stat_add("migration_in", 1.0)
	_add_log("%s đã đến định cư (điểm hấp dẫn %.0f)." % [String(f["name"]), _migration_attraction()])
	_show_toast("%s đã đến định cư!" % String(f["name"]))
	_update_ui(true)


func _house_occupied(house_id: int) -> bool:
	for f in families:
		if int(f["home_id"]) == house_id:
			return true
	return false


func _update_families(delta: float, present := true) -> void:
	if present:
		village_paths.prepare()
		village_paths.observe_visitors(mayor_node, world_root.get_node_or_null("HarvestCarrier"), delta)
	for f in families:
		if present and not f["node"].visible:
			var spawn: Vector3 = f["travel_pos"]
			village_paths.place(f, spawn, spawn, &"")
		_update_family(f, delta, present)


func _sync_family_positions() -> void:
	# Fast-forward changes simulation state in large ticks. Place the resulting
	# snapshot once before returning to the live, continuous walks.
	village_paths.prepare()
	for f in families:
		f["walking_leg"] = VillagePaths.Leg.new()
	for f in families:
		var pos: Vector3 = f["travel_pos"]
		var home := _find_building(int(f["home_id"]))
		var work := _find_building(int(f["work_id"]))
		match String(f["state"]):
			"rest":
				if not home.is_empty():
					village_paths.place(f, pos, _building_pos(home), &"to_home")
					continue
			"working":
				if not work.is_empty():
					village_paths.place(f, pos, _building_pos(work), &"to_work")
					continue
			"mustered":
				village_paths.place(f, pos, _storehouse_pos(), &"to_muster")
				continue
		village_paths.place(f, pos, pos, &"")


func _building_pos(b: Dictionary) -> Vector3:
	return _hex_pos(b["key"])


func _storehouse_pos() -> Vector3:
	return _hex_pos(Vector2i(0, 0))


func _present_family_work(f: Dictionary, delta: float) -> void:
	var node: SettlerPresentation = f["node"]
	var leg: VillagePaths.Leg = f["walking_leg"]
	if node.is_walking() or not node.visible or leg.mode != &"to_work" \
			or leg.next < leg.points.size() or not leg.slot.is_finite():
		node.clear_work()
		return
	# A work snapshot reserves a spot without a trip. A failed live plan has a goal.
	if leg.goal != Vector3.INF and leg.points.is_empty():
		node.clear_work()
		return
	var site := _find_building(int(f["work_id"]))
	if site.is_empty() or float(site["construction"]) > 0.0 or (militia_active and _family_in_militia(f)):
		node.clear_work()
		return
	var center := _building_pos(site)
	if leg.center != center or leg.slot.distance_squared_to(center) > 1.50 * 1.50 \
			or node.position.distance_squared_to(center) > 1.50 * 1.50 \
			or node.position.distance_squared_to(leg.slot) > 0.26 * 0.26:
		node.clear_work()
		return
	var tool := _work_tool(site)
	if tool == 0.0:
		node.clear_work()
	elif not event_open:
		# Chop tangentially at the camp edge. Paired lumber workers face away from one another.
		var angle := 0.0
		if tool == SettlerPresentation.AXE:
			angle = 1.22 if (site["workers"] as Array).find(f["id"]) == 0 else -1.82
		node.work(tool, center, angle, float(f["bob"]) / 7.0, delta)


func _work_tool(site: Dictionary) -> float:
	match String(site["type"]):
		"farm":
			if _is_winter() or bool(site["fallow"]) or int(site["rest_year"]) == int((day - 1) / 28):
				return 0.0
			var crop: String = site["crop_state"]
			if crop == "sown" or crop == "growing" or (crop == "fallow" and _season_index() == 0
					and int(site["sown_year"]) != int((day - 1) / 28)):
				return SettlerPresentation.HOE
		"lumber":
			var id: int = site["id"]
			if not _work_timber.has(id):
				_work_timber[id] = _forest_stock_near(site) > 0.0
			if _work_timber[id]:
				return SettlerPresentation.AXE
	return 0.0


func _update_family(f: Dictionary, delta: float, present: bool) -> void:
	f["bob"] = float(f["bob"]) + delta * 7.0
	match String(f["state"]):
		"rest":
			if present:
				village_paths.coast(f, delta)
			f["timer"] = float(f["timer"]) - delta
			if float(f["timer"]) <= 0.0:
				if militia_active and _family_in_militia(f):
					f["state"] = "to_muster"
				elif int(f["work_id"]) > 0:
					f["state"] = "to_work"
				else:
					f["timer"] = 2.0
		"to_work":
			var b := _find_building(int(f["work_id"]))
			if b.is_empty():
				f["state"] = "to_home"
			elif _move_family(f, _building_pos(b) + Vector3(0.55, 0, 0.55), _building_pos(b), delta, present):
				_deposit_carried_input(f, b)
				f["state"] = "working"
				f["timer"] = 4.0
				if present:
					_present_family_work(f, delta)
		"working":
			if present:
				village_paths.coast(f, delta)
			f["timer"] = float(f["timer"]) - delta
			if float(f["timer"]) <= 0.0:
				_produce_trip(f)
				f["state"] = "to_store"
				if present:
					(f["node"] as SettlerPresentation).clear_work()
			elif present:
				_present_family_work(f, delta)
		"to_store":
			if _move_family(f, _storehouse_pos() + Vector3(0.7, 0, 0.7), _storehouse_pos(), delta, present):
				_finish_work(f)
				_pickup_inputs(f)
				f["state"] = "to_home"
		"to_muster":
			var angle := float(int(f["id"])) * 0.9
			var spot := _storehouse_pos() + Vector3(cos(angle) * 1.3, 0, sin(angle) * 1.3)
			if _move_family(f, spot, _storehouse_pos(), delta, present):
				f["state"] = "mustered"
		"mustered":
			if present:
				village_paths.coast(f, delta)
			if not militia_active:
				f["state"] = "to_home"
		"to_home":
			var home := _find_building(int(f["home_id"]))
			var center := _storehouse_pos() if home.is_empty() else _building_pos(home)
			var target := center if home.is_empty() else center + Vector3(0.5, 0, 0.5)
			if _move_family(f, target, center, delta, present):
				f["state"] = "rest"
				f["timer"] = rng.randf_range(1.0, 2.5)


func _move_family(f: Dictionary, target: Vector3, center: Vector3, delta: float, present: bool) -> bool:
	# Keep the old straight-line timing, road cell and pre-step arrival test.
	var pos: Vector3 = f["travel_pos"]
	var to := target - pos
	to.y = 0.0
	var dist := to.length()
	if dist < 0.08:
		if present:
			village_paths.move(f, target, center, StringName(f["state"]), 1.0, delta)
		return true
	var speed := 1.15
	var here := _pos_to_hex(pos)
	if roads.has(here) and float(roads[here]) >= 1.0:
		speed *= 1.45
	match weather:
		"rain": speed *= 0.82
		"storm": speed *= 0.62
		"snow": speed *= 0.7
		"frost": speed *= 0.9
	if int(f["sick"]) > 0 or int(f["injured"]) > 0:
		speed *= 0.65
	var step := minf(dist, speed * delta)
	f["travel_pos"] = pos + to.normalized() * step
	if present:
		village_paths.move(f, target, center, StringName(f["state"]), step / dist, delta)
	return false


func _finish_work(f: Dictionary) -> void:
	# Goods enter storage when the hauler arrives. If storage is full, goods stay at the worksite.
	var carried: Dictionary = f["carrying"]
	for res in carried.keys():
		var amount := float(carried[res])
		var accepted := _deposit_to_store(res, amount)
		if accepted < amount - 0.01:
			var b := _find_building(int(f["work_id"]))
			if not b.is_empty():
				_add_stock(b, res, amount - accepted)
				b["last_reason"] = "Kho đầy, hàng chờ ở bãi"
	f["carrying"] = {}

func _produce_trip(f: Dictionary) -> void:
	var b := _find_building(int(f["work_id"]))
	if b.is_empty() or float(b["construction"]) > 0.0:
		return
	var eff := _worker_efficiency(f, b)
	var out_res := ""
	var amount := 0.0
	match String(b["type"]):
		"lumber":
			var stock := _forest_stock_near(b)
			if stock <= 0.0:
				b["last_reason"] = "Rừng quanh trại đã cạn"
				return
			amount = minf(stock, 3.8 * eff)
			_consume_forest_near(b, amount)
			out_res = "wood"
		"farm":
			# Harvesting runs daily in autumn. Routine trips are for tending the field.
			return
		"quarry":
			var stock2 := _stone_stock_near(b)
			if stock2 <= 0.0:
				b["last_reason"] = "Vỉa đá đã cạn"
				return
			amount = minf(stock2, 2.4 * eff * clampf(stock2 / 120.0, 0.35, 1.0))
			_consume_stone_near(b, amount)
			_add_stock(b, "stone", amount)
			if rng.randf() < 0.45:
				_add_stock(b, "ore", 0.8 * eff)
			out_res = ""
		"bakery":
			var grain_in := _take_input(b, "grain", 4.0)
			if grain_in < 0.5:
				b["last_reason"] = "Thiếu ngũ cốc đưa vào lò"
				return
			_add_stock(b, "bread", grain_in * 1.25 * eff)
		"barn":
			var feed := 0.0
			if _is_winter():
				feed = _take_input(b, "grain", 1.2)
				if feed < 0.4:
					b["last_reason"] = "Thiếu thức ăn chăn nuôi mùa đông"
					return
			_add_stock(b, "diverse", (1.5 if _is_winter() else 2.6) * eff)
		"carpenter":
			var wood_in := _take_input(b, "wood", 4.0)
			if wood_in < 0.5:
				b["last_reason"] = "Thiếu gỗ đưa vào xưởng"
				return
			_add_stock(b, "planks", wood_in * 0.55 * eff)
		"smith":
			var ore_in := _take_input(b, "ore", 1.5)
			var wood_in2 := _take_input(b, "wood", 2.0)
			if ore_in < 0.4 or wood_in2 < 0.4:
				b["last_reason"] = "Thiếu quặng hoặc gỗ than"
				return
			if float(resources["weapons"]) < 6.0 and rng.randf() < 0.35:
				_add_stock(b, "weapons", 1.0)
			else:
				_add_stock(b, "tools", 1.4 * eff)
		"market":
			# Workers supply the market from storage. Retail sales and fees settle daily.
			return
		"church":
			return
		"tower":
			return
	if out_res != "":
		_add_stock(b, out_res, amount)
	# Each household carries what it can and leaves the rest at the worksite.
	var capacity := 5.0 + float(int(f["labor"])) * 1.5
	var carried: Dictionary = {}
	var stock: Dictionary = b["stock"]
	for res in stock.keys():
		if capacity <= 0.0:
			break
		var take := minf(capacity, float(stock[res]))
		if take > 0.0:
			carried[res] = take
			stock[res] = float(stock[res]) - take
			capacity -= take
	b["stock"] = stock
	f["carrying"] = carried
	_gain_skill(f, String(b["type"]), 0.012)

# ---------------------------------------------------------------- workers
func _auto_assign_workers(b: Dictionary) -> void:
	if not BUILDING_DEFS.has(String(b["type"])):
		return
	if String(b["type"]) == "church":
		return  # The Church supplies a priest, freeing up household labor.
	if String(b["type"]) == "tower" and families.size() < 12:
		return
	var slots := int(BUILDING_DEFS[b["type"]]["workers"])
	var workers: Array = b["workers"]
	for f in families:
		if workers.size() >= slots:
			break
		if int(f["work_id"]) <= 0:
			_assign_family(f, b)


func _auto_assign_family(f: Dictionary) -> void:
	for type in ["lumber", "farm", "barn", "market", "bakery", "quarry", "carpenter", "smith", "tower"]:
		for b in _buildings_of_type(type):
			if not BUILDING_DEFS.has(String(b["type"])):
				continue
			var slots := int(BUILDING_DEFS[b["type"]]["workers"])
			if (b["workers"] as Array).size() < slots and float(b["construction"]) <= 0.0:
				_assign_family(f, b)
				return


func _assign_family(f: Dictionary, b: Dictionary) -> void:
	var old_type := ""
	var old := _find_building(int(f["work_id"]))
	if not old.is_empty():
		old_type = String(old["type"])
	_unassign_family(f)
	if old_type != "" and old_type != String(b["type"]):
		f["fatigue"] = minf(100.0, float(f["fatigue"]) + 12.0)  # Learning a new trade adds fatigue.
	match String(b["type"]):
		"market": f["class"] = "thương nhân"
		"church": f["class"] = "giáo sĩ"
		"smith", "carpenter", "bakery": f["class"] = "thợ thủ công"
	f["work_id"] = int(b["id"])
	(b["workers"] as Array).append(int(f["id"]))


func _unassign_family(f: Dictionary) -> void:
	(f["node"] as SettlerPresentation).clear_work()
	var old := _find_building(int(f["work_id"]))
	if not old.is_empty():
		(old["workers"] as Array).erase(int(f["id"]))
	f["work_id"] = -1
	if String(f["state"]) in ["to_work", "working", "to_store"]:
		f["state"] = "to_home"


func _change_selected_workers(delta_workers: int) -> void:
	var b := _find_building(selected_building_id)
	if b.is_empty() or not BUILDING_DEFS.has(String(b["type"])):
		return
	var slots := int(BUILDING_DEFS[b["type"]]["workers"])
	var workers: Array = b["workers"]
	if delta_workers > 0 and workers.size() < slots:
		for f in families:
			if int(f["work_id"]) <= 0:
				_assign_family(f, b)
				break
	elif delta_workers < 0 and workers.size() > 0:
		var f := _find_family(int(workers[workers.size() - 1]))
		if not f.is_empty():
			_unassign_family(f)
	_update_ui(true)


func _remove_family(f: Dictionary) -> void:
	_unassign_family(f)
	(f["node"] as Node3D).queue_free()
	families.erase(f)


# ---------------------------------------------------------------- events
func _show_event(title: String, body: String) -> void:
	event_open = true
	event_title.text = title
	event_body.text = body
	for child in event_buttons.get_children():
		child.queue_free()
	event_panel.visible = true


func _add_event_button(text: String, callback: Callable, disabled := false) -> void:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 42)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.disabled = disabled
	btn.pressed.connect(callback)
	event_buttons.add_child(btn)


func _close_event() -> void:
	event_open = false
	event_panel.visible = false
	_update_ui(true)
	if pending_mayor_replace:
		pending_mayor_replace = false
		_show_mayor_event(true)
	else:
		_check_story_events()


func _relation(faction: String) -> int:
	return int(relations[faction])


func _change_relation(faction: String, delta: int) -> void:
	relations[faction] = clampi(int(relations[faction]) + delta, -5, 5)


func _change_loyalty(delta: int) -> void:
	if mayor_id == "":
		return
	mayor_loyalty = clampi(mayor_loyalty + delta, 0, 100)


func _mayor() -> Dictionary:
	if mayor_id == "":
		return {}
	return MAYOR_CANDIDATES[mayor_id]


func _mayor_name() -> String:
	return String(_mayor()["name"]) if mayor_id != "" else "thị trưởng"


func _tax_amount() -> int:
	return 16 if mayor_id == "marta" else 20


func _militia_strength() -> int:
	var able := _militia_families().size()
	if not militia_active:
		return able
	var armed := minf(float(able), float(resources["weapons"]) + 2.0)
	var strength := float(able) * 1.2 + armed * 1.1 + militia_training * 0.08
	strength += float(_buildings_of_type("tower").size()) * 2.0
	if mayor_id == "rurik":
		strength *= 1.35
	strength *= 1.0 - militia_fatigue / 250.0
	return int(round(strength))

func _appoint_mayor(id: String, silent := false) -> void:
	var replacing := mayor_id != "" and mayor_id != id
	mayor_id = id
	mayor_event_done = true
	mayor_loyalty = 50 if replacing else 60
	if replacing:
		story_mood -= 5.0
		for f in families:
			f["happiness"] = clampf(float(f["happiness"]) - 5.0, 0.0, 100.0)
		_change_relation("council", -1)
	match id:
		"marta":
			_change_relation("council", 1)
		"tobin":
			_change_relation("alder", 1)
		"rurik":
			_change_relation("council", 1)
			_change_relation("alder", -1)
	_spawn_mayor_marker()
	if not silent:
		_add_log("%s (%s) được bổ nhiệm làm thị trưởng. %s." % [
			_mayor_name(), String(_mayor()["family"]),
			String(_mayor()["buff"])])
		_show_toast("Thị trưởng mới: %s" % _mayor_name())
	_update_ui(true)


func _spawn_mayor_marker() -> void:
	if mayor_node != null:
		world_root.remove_child(mayor_node)
		mayor_node.queue_free()
	mayor_node = SettlerPresentation.new(Color.WHITE, MAYOR_MODELS[mayor_id], 1.25)
	mayor_node.name = "Mayor"
	mayor_leg = VillagePaths.Leg.new()
	mayor_travel_pos = _storehouse_pos() + MAYOR_HOME
	mayor_target = mayor_travel_pos
	world_root.add_child(mayor_node)
	village_paths.place_patrol(mayor_node, _storehouse_pos() + MAYOR_HOME_APPROACH)


func _update_mayor_marker(delta: float) -> void:
	if mayor_node == null:
		return
	var storehouse := _storehouse_pos()
	mayor_timer -= delta
	var to := mayor_target - mayor_travel_pos
	if to.length() < 0.1:
		if mayor_timer <= 0.0:
			mayor_timer = rng.randf_range(2.0, 4.0)
			var spots: Array[Vector3] = [storehouse + MAYOR_HOME,
				storehouse + MAYOR_WEST, storehouse + MAYOR_NORTH]
			var markets := _buildings_of_type("market")
			if markets.size() > 0:
				spots.append(_building_pos(markets[0]) + Vector3(0.8, 0, 0.8))
			mayor_target = spots[rng.randi_range(0, spots.size() - 1)]
	else:
		mayor_travel_pos += to.normalized() * minf(to.length(), 0.9 * delta)
	var offset := mayor_target - storehouse
	var approach: Vector3 = MAYOR_APPROACHES.get(offset, offset)
	village_paths.move_patrol(mayor_node, mayor_leg, storehouse + approach, delta)


func _show_mayor_event(replacing: bool) -> void:
	mayor_event_done = true
	var title := "Đổi thị trưởng" if replacing else "Chương 1 — Chọn thị trưởng"
	var body := "Làng không thể mãi không có người đứng đầu. Ba trưởng gia đình " + \
		"đứng ra ứng cử; mỗi người một tham vọng, và ai cũng có điều giấu kín."
	if replacing:
		body = "Đổi thị trưởng giữa chừng sẽ làm dân xao động (hài lòng -5, " + \
			"Hội đồng -1). Chọn người thay thế:"
	_show_event(title, body)
	for id in MAYOR_CANDIDATES.keys():
		var c: Dictionary = MAYOR_CANDIDATES[id]
		var label := "%s · %s — %s" % [String(c["name"]), String(c["role"]),
			String(c["buff"])]
		_add_event_button(label, _on_mayor_chosen.bind(id), replacing and id == mayor_id)
	if replacing:
		_add_event_button("Giữ nguyên thị trưởng hiện tại", _close_event)


func _on_mayor_chosen(id: String) -> void:
	_appoint_mayor(id)
	_close_event()


func _check_story_events() -> void:
	if event_open:
		return
	if day >= 3 and not envoy_done:
		_show_envoy_event()
	elif day >= 7 and mayor_id != "" and not secret_done:
		_show_secret_event()
	elif not church_event_done and day >= 10 and \
			(_buildings_of_type("church").size() > 0 or day >= 14):
		_show_church_event()
	elif day >= 19 and not council_event_done:
		_show_council_event()
	elif mayor_id != "" and mayor_loyalty <= 25 and not tension_done:
		_show_tension_event()
	elif not chapter_done and (_goals_met() or day >= 57):
		# Check the ending when objectives are met or year 2 ends. A faction needs
		# at least 3 points to win. Otherwise wait until year 2 ends and settle on neutrality.
		if _determine_ending() != "neutral" or day >= 57:
			_show_chapter_ending()
		elif not chapter_deferred_logged:
			chapter_deferred_logged = true
			_add_log("Làng đã đạt mục tiêu nhưng chưa phe nào đủ thân (cần quan hệ >= 3); chương 1 chưa kết.")


func _goals_met() -> bool:
	var church_ready := false
	for b in _buildings_of_type("church"):
		if float(b["construction"]) <= 0.0:
			church_ready = true
	return families.size() >= 12 and church_ready \
		and _food_total() >= 60.0 and float(resources["wood"]) >= 60.0


func _show_envoy_event() -> void:
	envoy_done = true
	var tax := _tax_amount()
	var advice := ""
	if mayor_id != "":
		advice = "\n\n" + String(_mayor()["advice_tax"])
	_show_event("Sứ giả Gia tộc Alder",
		("Một sứ giả cưỡi ngựa vào làng, tuyên bố vùng đất này thuộc Gia tộc Alder " + \
		"và đòi %d vàng thuế bảo hộ. Dân làng nhìn bạn và thị trưởng chờ quyết định.%s") % [tax, advice])
	_add_event_button("Nộp %d vàng (Alder +1, Hội đồng -1, hài lòng -3)" % tax,
		_envoy_pay, float(resources["gold"]) < float(tax))
	_add_event_button("Từ chối (Alder -2, Hội đồng +2, hài lòng +5)", _envoy_refuse)
	_add_event_button("Tặng 25 lương thực câu giờ (Hội đồng -1)", _envoy_food,
		_food_total() < 25.0)


func _envoy_pay() -> void:
	resources["gold"] = float(resources["gold"]) - float(_tax_amount())
	_change_relation("alder", 1)
	_change_relation("council", -1)
	story_mood -= 3.0
	match mayor_id:
		"tobin": _change_loyalty(10)
		"rurik": _change_loyalty(-15)
	_add_log("Bạn nộp thuế cho Gia tộc Alder. Làng yên ổn, Hội đồng không vui.")
	_close_event()


func _envoy_refuse() -> void:
	_change_relation("alder", -2)
	_change_relation("council", 2)
	story_mood += 5.0
	match mayor_id:
		"rurik": _change_loyalty(15)
		"tobin": _change_loyalty(-15)
		"marta": _change_loyalty(-5)
	_add_log("Bạn từ chối nộp thuế. Hội đồng phấn khởi, Gia tộc Alder ghi thù.")
	_close_event()


func _envoy_food() -> void:
	_consume_food_amount(25.0)
	_change_relation("council", -1)
	if mayor_id == "marta":
		_change_loyalty(10)
	_add_log("Sứ giả nhận 25 thức ăn và hứa sẽ 'báo cáo lại'. Chuyện chưa kết thúc.")
	_close_event()


func _show_secret_event() -> void:
	secret_done = true
	_show_event("Bí mật của thị trưởng",
		("Một người lạ ghé làng và vô tình hé lộ: %s. Thị trưởng %s nhìn bạn, " + \
		"chờ xem bạn xử lý thế nào.") % [String(_mayor()["secret"]),
		_mayor_name()])
	_add_event_button("Giữ bí mật (trung thành +15, hài lòng +2)", _secret_keep)
	_add_event_button("Công khai trước Hội đồng (Hội đồng +2, Alder -1, trung thành -10)",
		_secret_reveal)
	_add_event_button("Dùng làm đòn bẩy (+25 vàng, Alder -2, trung thành -5)",
		_secret_leverage)


func _secret_keep() -> void:
	secret_state = "kept"
	_change_loyalty(15)
	story_mood += 2.0
	_add_log("Bạn giữ bí mật cho thị trưởng %s. Niềm tin giữa hai người sâu thêm." %
		_mayor_name())
	_close_event()


func _secret_reveal() -> void:
	secret_state = "revealed"
	_change_relation("council", 2)
	_change_relation("alder", -1)
	_change_loyalty(-10)
	story_mood -= 3.0
	_add_log("Bí mật của thị trưởng được công khai. Hội đồng khen sự minh bạch.")
	_close_event()


func _secret_leverage() -> void:
	secret_state = "leverage"
	resources["gold"] = float(resources["gold"]) + 25.0
	_change_relation("alder", -2)
	_change_loyalty(-5)
	_add_log("Bạn dùng bí mật làm đòn bẩy, thu về 25 vàng. Alder tức giận.")
	_close_event()


func _show_church_event() -> void:
	church_event_done = true
	_show_event("Đề nghị của Giáo hội",
		"Một linh mục từ tu viện bên kia sông đến thăm. Giáo hội sẵn sàng tài trợ " + \
		"vàng và gỗ cho làng, đổi lại làng phải dành đất và tiếng nói cho Giáo hội " + \
		"trong mọi quyết định lớn.")
	_add_event_button("Nhận tài trợ (+30 vàng, +20 gỗ, Giáo hội +2, Hội đồng -1)",
		_church_accept)
	_add_event_button("Hợp tác giới hạn, góp 15 vàng (Giáo hội +1, Hội đồng +1, hài lòng +5)",
		_church_limited, float(resources["gold"]) < 15.0)
	_add_event_button("Từ chối (Giáo hội -2, Hội đồng +2, hài lòng -2)", _church_refuse)


func _church_accept() -> void:
	resources["gold"] = float(resources["gold"]) + 30.0
	resources["wood"] = float(resources["wood"]) + 20.0
	_change_relation("church", 2)
	_change_relation("council", -1)
	story_mood += 3.0
	if mayor_id == "marta":
		_change_loyalty(-5)
	_add_log("Giáo hội tài trợ cho làng và bắt đầu có tiếng nói trong việc làng.")
	_close_event()


func _church_limited() -> void:
	resources["gold"] = float(resources["gold"]) - 15.0
	_change_relation("church", 1)
	_change_relation("council", 1)
	story_mood += 5.0
	_change_loyalty(5)
	_add_log("Làng hợp tác với Giáo hội ở mức vừa phải, cả hai phía đều hài lòng.")
	_close_event()


func _church_refuse() -> void:
	_change_relation("church", -2)
	_change_relation("council", 2)
	story_mood -= 2.0
	if mayor_id == "rurik":
		_change_loyalty(5)
	_add_log("Bạn từ chối Giáo hội. Hội đồng ủng hộ, linh mục lặng lẽ ra về.")
	_close_event()


func _show_council_event() -> void:
	council_event_done = true
	_show_event("Hội đồng đòi quyền tự trị",
		"Mùa đông sắp tới, các trưởng gia đình họp lại: họ muốn một bản hiến chương " + \
		"ghi rõ làng tự quyết việc thuế và đất đai, thay vì chờ lệnh từ Alder hay Giáo hội.")
	_add_event_button("Ban hiến chương, tốn 20 vàng (Hội đồng +2, Alder -1, hài lòng +8)",
		_council_charter, float(resources["gold"]) < 20.0)
	_add_event_button("Thỏa hiệp, mở kho 20 thức ăn (Hội đồng +1, hài lòng +3)",
		_council_compromise, _food_total() < 20.0)
	_add_event_button("Bác bỏ (Hội đồng -2, Alder +1, hài lòng -8)", _council_refuse)


func _council_charter() -> void:
	resources["gold"] = float(resources["gold"]) - 20.0
	_change_relation("council", 2)
	_change_relation("alder", -1)
	story_mood += 8.0
	_change_loyalty(10 if mayor_id == "marta" else 0)
	_add_log("Hiến chương tự trị được ban hành. Dân làng coi đây là ngày của họ.")
	_close_event()


func _council_compromise() -> void:
	_consume_food_amount(20.0)
	_change_relation("council", 1)
	story_mood += 3.0
	_change_loyalty(5)
	_add_log("Kho lương mở ra chia cho dân. Hội đồng tạm hài lòng.")
	_close_event()


func _council_refuse() -> void:
	_change_relation("council", -2)
	_change_relation("alder", 1)
	story_mood -= 8.0
	match mayor_id:
		"marta": _change_loyalty(-15)
		"rurik": _change_loyalty(-10)
		"tobin": _change_loyalty(5)
	_add_log("Bạn bác bỏ đòi hỏi của Hội đồng. Không khí làng nặng nề.")
	_close_event()


func _show_tension_event() -> void:
	tension_done = true
	_show_event("Thị trưởng bất mãn",
		("Thị trưởng %s cảm thấy bị gạt ra ngoài các quyết định lớn (trung thành %d%%). " + \
		"Nếu không xử lý, uy tín của bạn trong làng sẽ sụp đổ.") % [
		_mayor_name(), mayor_loyalty])
	_add_event_button("Hòa giải, tặng 15 vàng (trung thành +25, hài lòng +3)",
		_tension_reconcile, float(resources["gold"]) < 15.0)
	_add_event_button("Gây sức ép (trung thành +10, Hội đồng -1, hài lòng -6)",
		_tension_pressure)
	_add_event_button("Thay thị trưởng khác", _tension_replace)


func _tension_reconcile() -> void:
	resources["gold"] = float(resources["gold"]) - 15.0
	_change_loyalty(25)
	story_mood += 3.0
	_add_log("Bạn hòa giải với thị trưởng %s." % _mayor_name())
	_close_event()


func _tension_pressure() -> void:
	_change_loyalty(10)
	_change_relation("council", -1)
	story_mood -= 6.0
	_add_log("Bạn gây sức ép buộc thị trưởng phục tùng. Hội đồng không hài lòng.")
	_close_event()


func _tension_replace() -> void:
	pending_mayor_replace = true
	_add_log("Bạn quyết định thay thị trưởng.")
	_close_event()


func _determine_ending() -> String:
	var a := _relation("alder")
	var c := _relation("church")
	var k := _relation("council")
	var best := maxi(a, maxi(c, k))
	if best < 3:
		return "neutral"
	var leaders := 0
	for value in [a, c, k]:
		if value == best:
			leaders += 1
	if leaders > 1:
		return "neutral"  # Two factions are tied and control of the village is contested.
	if k == best:
		return "autonomy"
	if c == best:
		return "theocracy"
	return "feudal"


func _show_chapter_ending() -> void:
	chapter_done = true
	ending_id = _determine_ending()
	var title := ""
	var body := ""
	match ending_id:
		"feudal":
			title = "Kết chương 1 — Phong kiến"
			body = ("Gia tộc Alder công nhận làng là lãnh địa của họ và phong bạn làm " + \
				"quản gia chính thức (+30 vàng). Đổi lại, mỗi mùa thuế sẽ lại đến. " + \
				"Thị trưởng %s lặng lẽ ghi tên làng vào sổ của Alder.") % _mayor_name()
			resources["gold"] = float(resources["gold"]) + 30.0
			_change_relation("alder", 2)
			_change_relation("council", -1)
		"theocracy":
			title = "Kết chương 1 — Thần quyền"
			body = "Chuông nhà thờ vang lên: làng trở thành vùng đất dưới sự bảo hộ " + \
				"của Giáo hội. Dân an tâm qua mùa đông (hài lòng +10), nhưng mọi " + \
				"quyết định lớn từ nay phải qua tay linh mục."
			story_mood += 10.0
			_change_relation("church", 2)
		"neutral":
			title = "Kết chương 1 — Làng chưa thuộc về ai"
			body = "Không phe nào đủ thân để nhận làng về tay mình. Alder, Giáo hội " + \
				"và Hội đồng đều dè chừng, còn dân làng tạm thời tự lo lấy thân. " + \
				"Đây không phải tự trị được công nhận, chỉ là khoảng lặng trước cơn bão."
			story_mood += 2.0
			reputation = clampf(reputation + 2.0, 0.0, 100.0)
		"autonomy":
			title = "Kết chương 1 — Tự trị"
			body = "Hội đồng đóng dấu lên hiến chương: làng tự quyết vận mệnh của mình " + \
				"(hài lòng +8). Alder và Giáo hội đều dè chừng, nhưng dân làng lần " + \
				"đầu tiên gọi nơi này là nhà của họ."
			story_mood += 8.0
			_change_relation("council", 2)
			_change_relation("alder", -1)
	body += "\n\nChương 1 kết thúc. Bạn có thể chơi tiếp để mở rộng làng."
	_add_log(title + ".")
	_show_event(title, body)
	_add_event_button("Chơi tiếp", _close_event)


func _resolve_raid() -> void:
	var wealth_target := _food_total() + float(resources["gold"]) * 1.5
	var raid_strength := 9.0 + wealth_target / 45.0 - reputation / 25.0
	if _relation("alder") >= 2:
		raid_strength -= 2.0
	var defense := float(_militia_strength()) + security_score * 0.05
	var title := "Cướp phá tấn công!"
	var body := ""
	if defense >= raid_strength:
		var loot_food := minf(6.0, _food_total() * 0.05)
		_consume_food_amount(loot_food)
		prisoners = 2
		story_mood += 6.0
		reputation = clampf(reputation + 5.0, 0.0, 100.0)
		body = "Dân quân (sức %.0f) đánh lui toán cướp (sức %.0f). Bắt được 2 tù binh; làng chỉ mất ít lương." % [defense, raid_strength]
		_add_log("Dân quân đánh lui toán cướp, bắt 2 tù binh.")
		_show_event(title, body)
		_add_event_button("Chuộc tù binh +18 vàng, thả người (danh tiếng +)", _raid_ransom)
		_add_event_button("Giao tù binh cho Alder (Alder +1)", _raid_hand_over)
		_add_event_button("Thả tù binh làm tá điền (thêm lao động, Hội đồng -1)", _raid_settle)
		return
	var severity := clampf((raid_strength - defense) / 10.0, 0.35, 1.4)
	var stolen_food := _consume_food_amount(minf(_food_total() * 0.35, 28.0 * severity))
	var stolen_gold := minf(float(resources["gold"]), 14.0 * severity)
	resources["gold"] = float(resources["gold"]) - stolen_gold
	story_mood -= 10.0 * severity
	reputation = clampf(reputation - 6.0, 0.0, 100.0)
	# Assign casualties to the households that sent militia members.
	var casualties := 0
	for f in _militia_families():
		if rng.randf() < 0.28 * severity:
			f["injured"] = rng.randi_range(2, 6)
			f["health"] = clampf(float(f["health"]) - 18.0, 5.0, 100.0)
			casualties += 1
			if rng.randf() < 0.18 and int(f["people"]) > 2:
				f["people"] = int(f["people"]) - 1
				_stat_add("deaths", 1.0)
	body = "Phòng thủ %.0f không đủ trước toán cướp %.0f. Mất %.0f lương, %.0f vàng; %d hộ có người bị thương." % [defense, raid_strength, stolen_food, stolen_gold, casualties]
	if not militia_active and families.size() > 4:
		var leaving: Dictionary = families[families.size() - 1]
		body += " %s hoảng sợ bỏ làng." % String(leaving["name"])
		_stat_add("migration_out", 1.0)
		_remove_family(leaving)
	_add_log("Cướp phá gây thiệt hại và thương vong cho các hộ.")
	_show_event(title, body)
	_add_event_button("Tiếp tục xây dựng làng", _close_event)

func _raid_ransom() -> void:
	resources["gold"] = float(resources["gold"]) + 18.0
	reputation = clampf(reputation + 3.0, 0.0, 100.0)
	prisoners = 0
	_add_log("Tù binh được chuộc, làng thu 18 vàng.")
	_close_event()

func _raid_hand_over() -> void:
	_change_relation("alder", 1)
	prisoners = 0
	_add_log("Tù binh giao cho Gia tộc Alder.")
	_close_event()

func _raid_settle() -> void:
	_change_relation("council", -1)
	prisoners = 0
	for b in _buildings_of_type("house"):
		if not _house_occupied(int(b["id"])):
			var f := _add_family(int(b["id"]), _building_pos(b))
			f["class"] = "tá điền"
			_auto_assign_family(f)
			break
	_add_log("Tù binh ở lại làm tá điền; Hội đồng dè chừng.")
	_close_event()

func _check_victory() -> void:
	# Meeting the objectives triggers the Chapter 1 ending through _check_story_events.
	_check_story_events()


# ---------------------------------------------------------------- helpers
func _find_building(id: int) -> Dictionary:
	# Building IDs usually follow insertion order. Keep the search for gaps.
	if id > 0 and id <= buildings.size():
		var indexed := buildings[id - 1]
		if int(indexed["id"]) == id:
			return indexed
	for b in buildings:
		if int(b["id"]) == id:
			return b
	return {}


func _find_family(id: int) -> Dictionary:
	for f in families:
		if int(f["id"]) == id:
			return f
	return {}


func _buildings_of_type(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in buildings:
		if String(b["type"]) == type:
			out.append(b)
	return out


func _building_name(b: Dictionary) -> String:
	if String(b["type"]) == "storehouse":
		return "Kho và nhà quản gia"
	return String(BUILDING_DEFS[b["type"]]["name"])


func _add_log(message: String) -> void:
	log_messages.append("Ngày %d: %s" % [day, message])
	if log_messages.size() > 30:
		log_messages.pop_front()
	if log_label != null:
		_refresh_log()


func _refresh_log() -> void:
	var start := maxi(0, log_messages.size() - 3)
	log_label.text = "\n".join(log_messages.slice(start))


func _show_toast(message: String) -> void:
	toast_label.text = message
	toast_label.visible = true
	toast_timer = 3.0


func _set_speed(speed: float) -> void:
	sim_speed = speed
	paused = false
	_update_ui(true)


func _toggle_militia() -> void:
	militia_active = not militia_active
	if militia_active:
		_add_log("Huy động dân quân từ các hộ đủ sức: mất lao động mùa vụ, tốn lương, cần vũ khí/huấn luyện.")
		for f in families:
			if String(f["state"]) in ["rest", "to_work", "working", "to_store"]:
				f["state"] = "to_muster"
				(f["node"] as SettlerPresentation).clear_work()
	else:
		_add_log("Giải tán dân quân, dân làng trở lại làm việc.")
	_update_ui(true)


# ---------------------------------------------------------------- UI
func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


func _make_panel(parent: Control, pos: Vector2, size: Vector2, scroll := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.position = pos
	panel.size = size
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.1, 0.13, 0.16, 0.88)))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	if scroll:
		var sc := ScrollContainer.new()
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		panel.add_child(sc)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(box)
	else:
		panel.add_child(box)
	return box


func _create_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	# Top bar with resources and game speed
	var top := _make_panel(root, Vector2(10, 10), Vector2(1260, 42))
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top.add_child(top_row)
	resource_label = Label.new()
	resource_label.add_theme_font_size_override("font_size", 17)
	resource_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(resource_label)
	for speed in [1.0, 2.0, 4.0]:
		var btn := Button.new()
		btn.text = "x%d" % int(speed)
		btn.custom_minimum_size = Vector2(48, 28)
		btn.pressed.connect(_set_speed.bind(speed))
		top_row.add_child(btn)
		speed_buttons[speed] = btn
	var pause_btn := Button.new()
	pause_btn.text = "Tạm dừng"
	pause_btn.custom_minimum_size = Vector2(86, 28)
	pause_btn.pressed.connect(func() -> void:
		paused = not paused
		_update_ui(true))
	top_row.add_child(pause_btn)

	# Left panel for construction
	var left := _make_panel(root, Vector2(10, 62), Vector2(226, 646))
	var build_title := Label.new()
	build_title.text = "XÂY DỰNG"
	build_title.add_theme_font_size_override("font_size", 16)
	left.add_child(build_title)
	var build_scroll := ScrollContainer.new()
	build_scroll.custom_minimum_size = Vector2(0, 360)
	build_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(build_scroll)
	var build_box := VBoxContainer.new()
	build_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_box.add_theme_constant_override("separation", 5)
	build_scroll.add_child(build_box)
	for type in BUILDING_DEFS.keys():
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(196, 32)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void: _set_build_mode(type))
		build_box.add_child(btn)
		build_buttons[type] = btn
	build_status_label = Label.new()
	build_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_status_label.add_theme_font_size_override("font_size", 13)
	left.add_child(build_status_label)
	militia_button = Button.new()
	militia_button.custom_minimum_size = Vector2(0, 38)
	militia_button.pressed.connect(_toggle_militia)
	left.add_child(militia_button)

	# Right panel for objectives, village details, and the journal
	var right := _make_panel(root, Vector2(1004, 62), Vector2(266, 646), true)
	var obj_title := Label.new()
	obj_title.text = "MỤC TIÊU"
	obj_title.add_theme_font_size_override("font_size", 16)
	right.add_child(obj_title)
	objective_label = Label.new()
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.add_theme_font_size_override("font_size", 14)
	right.add_child(objective_label)
	overview_label = Label.new()
	overview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overview_label.add_theme_font_size_override("font_size", 12)
	right.add_child(overview_label)
	policy_label = Label.new()
	policy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	policy_label.add_theme_font_size_override("font_size", 12)
	right.add_child(policy_label)
	var policy_row := HBoxContainer.new()
	policy_row.add_theme_constant_override("separation", 5)
	right.add_child(policy_row)
	tax_button = Button.new()
	tax_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tax_button.pressed.connect(_cycle_tax)
	policy_row.add_child(tax_button)
	report_button = Button.new()
	report_button.text = "Báo cáo"
	report_button.pressed.connect(_show_report)
	policy_row.add_child(report_button)
	var merchant_row := HBoxContainer.new()
	merchant_row.add_theme_constant_override("separation", 5)
	right.add_child(merchant_row)
	merchant_button = Button.new()
	merchant_button.text = "Bán ngũ cốc"
	merchant_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merchant_button.pressed.connect(_merchant_trade.bind(true))
	merchant_row.add_child(merchant_button)
	var buy_button := Button.new()
	buy_button.text = "Mua ngũ cốc"
	buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_button.pressed.connect(_merchant_trade.bind(false))
	merchant_row.add_child(buy_button)
	var sep0 := HSeparator.new()
	right.add_child(sep0)
	var mayor_title := Label.new()
	mayor_title.text = "THỊ TRƯỞNG & CÁC PHE"
	mayor_title.add_theme_font_size_override("font_size", 16)
	right.add_child(mayor_title)
	mayor_label = Label.new()
	mayor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mayor_label.add_theme_font_size_override("font_size", 13)
	right.add_child(mayor_label)
	relations_label = Label.new()
	relations_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relations_label.add_theme_font_size_override("font_size", 13)
	right.add_child(relations_label)
	change_mayor_button = Button.new()
	change_mayor_button.text = "Đổi thị trưởng"
	change_mayor_button.custom_minimum_size = Vector2(0, 30)
	change_mayor_button.pressed.connect(func() -> void:
		if mayor_id != "" and not event_open:
			_show_mayor_event(true))
	right.add_child(change_mayor_button)
	var sep := HSeparator.new()
	right.add_child(sep)
	selected_label = Label.new()
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_label.add_theme_font_size_override("font_size", 14)
	selected_label.custom_minimum_size = Vector2(0, 62)
	right.add_child(selected_label)
	var worker_row := HBoxContainer.new()
	worker_row.add_theme_constant_override("separation", 8)
	right.add_child(worker_row)
	worker_minus_button = Button.new()
	worker_minus_button.text = "− Nhân công"
	worker_minus_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	worker_minus_button.pressed.connect(_change_selected_workers.bind(-1))
	worker_row.add_child(worker_minus_button)
	worker_plus_button = Button.new()
	worker_plus_button.text = "+ Nhân công"
	worker_plus_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	worker_plus_button.pressed.connect(_change_selected_workers.bind(1))
	worker_row.add_child(worker_plus_button)
	repair_button = Button.new()
	repair_button.text = "Sửa công trình (2 ván hoặc 4 gỗ)"
	repair_button.pressed.connect(_repair_selected)
	right.add_child(repair_button)
	var sep2 := HSeparator.new()
	right.add_child(sep2)
	var log_title := Label.new()
	log_title.text = "NHẬT KÝ"
	log_title.add_theme_font_size_override("font_size", 16)
	right.add_child(log_title)
	log_label = Label.new()
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 13)
	right.add_child(log_label)

	for lbl in [objective_label, overview_label, policy_label, mayor_label,
			relations_label, selected_label, log_label]:
		lbl.custom_minimum_size.x = 238
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(right.get_parent().get_parent() as PanelContainer).clip_contents = true
	# Notification at the bottom center
	toast_label = Label.new()
	toast_label.position = Vector2(340, 668)
	toast_label.size = Vector2(600, 34)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 16)
	toast_label.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	toast_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	toast_label.add_theme_constant_override("shadow_offset_x", 1)
	toast_label.add_theme_constant_override("shadow_offset_y", 1)
	toast_label.visible = false
	root.add_child(toast_label)

	# Event panel in the center of the screen
	event_panel = PanelContainer.new()
	event_panel.position = Vector2(350, 150)
	event_panel.size = Vector2(580, 420)
	event_panel.add_theme_stylebox_override("panel",
		_panel_style(Color(0.13, 0.11, 0.09, 0.97)))
	event_panel.visible = false
	root.add_child(event_panel)
	var event_box := VBoxContainer.new()
	event_box.add_theme_constant_override("separation", 12)
	event_panel.add_child(event_box)
	event_title = Label.new()
	event_title.add_theme_font_size_override("font_size", 22)
	event_box.add_child(event_title)
	var event_scroll := ScrollContainer.new()
	event_scroll.custom_minimum_size = Vector2(0, 150)
	event_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	event_box.add_child(event_scroll)
	event_body = Label.new()
	event_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_body.add_theme_font_size_override("font_size", 16)
	event_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_scroll.add_child(event_body)
	event_buttons = VBoxContainer.new()
	event_buttons.add_theme_constant_override("separation", 8)
	event_box.add_child(event_buttons)


func _update_ui(force := false) -> void:
	if resource_label == null:
		return
	var year := int((day - 1) / 28) + 1
	resource_label.text = "Năm %d · Ngày %d · %s/%s→%s  Gỗ %d Ván %d Đá %d Quặng %d  Ngũ cốc %d Bánh %d Đa dạng %d  Công cụ %d Vũ khí %d  Ngân khố %d%s" % [
		year, day, SEASON_NAMES[_season_index()], String(WEATHER_NAMES[weather]),
		String(WEATHER_NAMES[forecast]), int(resources["wood"]), int(resources["planks"]),
		int(resources["stone"]), int(resources["ore"]), int(resources["grain"]),
		int(resources["bread"]), int(resources["diverse"]), int(resources["tools"]),
		int(resources["weapons"]), int(resources["gold"]),
		" · TẠM DỪNG" if paused else ""]
	resource_label.add_theme_font_size_override("font_size", 14)
	for speed in speed_buttons.keys():
		(speed_buttons[speed] as Button).disabled = \
			not paused and is_equal_approx(sim_speed, float(speed))
	for type in build_buttons.keys():
		var def: Dictionary = BUILDING_DEFS[type]
		var btn: Button = build_buttons[type]
		btn.text = "%s%s — %s" % ["▶ " if build_mode == type else "",
			String(def["name"]), _cost_text(def["cost"])]
		btn.disabled = not _can_afford(def["cost"])
		btn.tooltip_text = String(def["desc"]) + (" Thiếu: " + _cost_text(def["cost"]) if btn.disabled else "")
	build_status_label.text = ("Đang đặt: %s\n%s\nÔ xanh hợp lệ, đỏ kèm lý do. Esc hủy." %
		[String(BUILDING_DEFS[build_mode]["name"]), String(BUILDING_DEFS[build_mode]["desc"])]) if build_mode != "" else \
		"WASD di chuyển · chuột phải xoay\nLăn chuột zoom · Space tạm dừng\nXây tốn ngày công + nhân công."
	militia_button.text = ("Giải tán dân quân (sức %d)" % _militia_strength()) if militia_active else \
		"Huy động dân quân (mất lao động)"
	var church_done := false
	for b in _buildings_of_type("church"):
		if float(b["construction"]) <= 0.0:
			church_done = true
	objective_label.text = "%s 12 hộ (hiện %d hộ/%d người) · %s nhà thờ · %s dự trữ %.0f/60, gỗ %d/60 · đông ngày 22" % [
		"✓" if families.size() >= 12 else "○", families.size(), _population(),
		"✓" if church_done else "○",
		"✓" if _food_total() >= 60.0 and float(resources["wood"]) >= 60.0 else "○",
		_food_total(), int(resources["wood"])]
	var avg_health := 0.0
	for f in families:
		avg_health += float(f["health"])
	avg_health /= maxf(1.0, float(families.size()))
	var breakdown_parts: Array[String] = []
	for k in happiness_breakdown.keys():
		breakdown_parts.append("%s %+.0f" % [k, float(happiness_breakdown[k])])
	overview_label.text = "Hài lòng %.0f%% (%s)\nDự trữ %.0f ngày ăn · kho %.0f/%.0f · sức khỏe %.0f%%\nThu %.1f/chi %.1f mỗi ngày · nợ %.0f · danh tiếng %.0f · trật tự %.0f · an ninh %.0f" % [
		approval, ", ".join(breakdown_parts), _food_days(), _storage_used(),
		_storage_capacity(), avg_health, daily_income, daily_expense, debt,
		reputation, order_score, security_score]
	if warnings.size() > 0:
		overview_label.text += "\n⚠ " + " · ".join(warnings.slice(0, 3))
	policy_label.text = "Thuế hộ %s · vận hành %.2f vàng/ngày · hấp dẫn di cư %.0f · giá ngũ cốc %.1f/bánh %.1f · thương nhân %s" % [
		TAX_NAMES[tax_policy], _daily_operating_cost(), _migration_attraction(),
		float(prices["grain"]), float(prices["bread"]),
		("đang ở làng" if _merchant_present() else "chưa đến")]
	tax_button.text = "Thuế: %s" % TAX_NAMES[tax_policy]
	tax_button.tooltip_text = "Thấp: hộ tích lũy, di cư/sinh trưởng tốt. Cao: ngân khố nhanh nhưng hộ nghèo đi, danh tiếng và di cư xấu."
	merchant_button.disabled = not _merchant_present()
	if mayor_id == "":
		mayor_label.text = "Chưa bổ nhiệm thị trưởng."
		change_mayor_button.disabled = true
	else:
		var m := _mayor()
		mayor_label.text = "%s · %s · trung thành %d%%\n%s" % [
			String(m["name"]), String(m["role"]), mayor_loyalty, String(m["buff"])]
		change_mayor_button.disabled = event_open
	relations_label.text = "Quan hệ: Alder %+d · Giáo hội %+d · Hội đồng %+d" % [
		_relation("alder"), _relation("church"), _relation("council")]
	var b := _find_building(selected_building_id)
	if b.is_empty():
		selected_label.text = "Bấm công trình để xem nhân công, tồn kho, đầu vào/ra, bảo trì và lý do chậm."
		worker_minus_button.disabled = true
		worker_plus_button.disabled = true
		repair_button.disabled = true
	else:
		var desc := "Kho trung tâm: sức chứa chung, dân quân tập trung tại đây."
		var slots := 0
		if BUILDING_DEFS.has(String(b["type"])):
			desc = String(BUILDING_DEFS[b["type"]]["desc"])
			slots = int(BUILDING_DEFS[b["type"]]["workers"])
		var worker_names: Array[String] = []
		for fid in b["workers"]:
			var f := _find_family(int(fid))
			if not f.is_empty():
				worker_names.append("%s(kỹ %.0f%%)" % [String(f["name"]), _skill_of(f, String(b["type"])) * 100.0])
		var stock_parts: Array[String] = []
		for res in (b["stock"] as Dictionary).keys():
			if float(b["stock"][res]) > 0.1:
				stock_parts.append("%s %.0f" % [String(RES_NAMES.get(res, res)), float(b["stock"][res])])
		var input_parts: Array[String] = []
		for res in (b["input_stock"] as Dictionary).keys():
			if float(b["input_stock"][res]) > 0.1:
				input_parts.append("%s %.0f" % [String(RES_NAMES.get(res, res)), float(b["input_stock"][res])])
		selected_label.text = "%s · %s · tình trạng %.0f%%\n%s\nNhân công %d/%d %s\nBãi: %s · Đầu vào: %s%s%s" % [
			_building_name(b), String(b["land_tenure"]), float(b["condition"]), desc,
			(b["workers"] as Array).size(), slots, ", ".join(worker_names),
			", ".join(stock_parts) if stock_parts.size() > 0 else "trống",
			", ".join(input_parts) if input_parts.size() > 0 else "—",
			("\nĐất màu mỡ %.0f%% · %s" % [float(b["fertility"]) * 100.0, _farm_reason(b)]) if String(b["type"]) == "farm" else "",
			("\n⚠ " + String(b["last_reason"])) if String(b["last_reason"]) != "" else ""]
		worker_minus_button.disabled = (b["workers"] as Array).size() == 0
		worker_plus_button.disabled = (b["workers"] as Array).size() >= slots
		repair_button.disabled = float(b["condition"]) > 92.0 or float(resources["gold"]) < 2.0 or \
			(float(resources["wood"]) < 4.0 and float(resources["planks"]) < 2.0)
	_refresh_log()

# ---------------------------------------------------------------- self test
func _expect(cond: bool, label: String) -> bool:
	if not cond:
		print("SELF_TEST_FAIL: ", label)
	return cond

func _auto_close_event() -> void:
	if not event_open:
		return
	if not auto_policy:
		# In the neglect scenario, ignored events still have consequences.
		var ignored_title := event_title.text
		if ignored_title in ["Trộm lương thực", "Tranh chấp đất và nước"]:
			order_score = clampf(order_score - 10.0, 0.0, 100.0)
			reputation = clampf(reputation - 4.0, 0.0, 100.0)
		elif ignored_title == "Sứ giả Gia tộc Alder":
			_change_relation("alder", -2)
			reputation = clampf(reputation - 3.0, 0.0, 100.0)
			envoy_done = true
		elif ignored_title == "Bí mật của thị trưởng":
			_change_loyalty(-10)
		elif ignored_title == "Đề nghị của Giáo hội":
			_change_relation("church", -1)
		elif ignored_title == "Hội đồng đòi quyền tự trị":
			_change_relation("council", -2)
			story_mood -= 5.0
		elif ignored_title == "Thị trưởng bất mãn":
			_change_loyalty(-10)
		elif ignored_title == "Cướp phá tấn công!" and prisoners > 0:
			prisoners = 0
			reputation = clampf(reputation - 2.0, 0.0, 100.0)
		_close_event()
		return
	# The default policy follows the scenario’s faction preferences so the tests
	# exercise markets, churches, merchants, and different endings.
	var title := event_title.text
	match title:
		"Sứ giả Gia tộc Alder":
			if auto_event_profile in ["church", "alder"] or mayor_id == "tobin":
				if float(resources["gold"]) >= float(_tax_amount()):
					_envoy_pay()
				else:
					_envoy_food() if _food_total() >= 25.0 else _envoy_refuse()
			else:
				_envoy_refuse()
		"Bí mật của thị trưởng":
			_secret_keep()
		"Đề nghị của Giáo hội":
			if auto_event_profile == "council":
				_church_refuse()
			elif auto_event_profile == "church":
				_church_accept()
			elif float(resources["gold"]) >= 15.0:
				_church_limited()
			else:
				_church_refuse()
		"Hội đồng đòi quyền tự trị":
			if auto_event_profile in ["church", "alder"]:
				_council_refuse()
			elif float(resources["gold"]) >= 20.0:
				_council_charter()
			elif _food_total() >= 20.0:
				_council_compromise()
			else:
				_council_refuse()
		"Thị trưởng bất mãn":
			if float(resources["gold"]) >= 15.0:
				_tension_reconcile()
			else:
				_tension_pressure()
		"Trộm lương thực", "Tranh chấp đất và nước":
			if _food_total() >= 6.0:
				_dispute_relief()
			else:
				_dispute_punish()
		"Cướp phá tấn công!":
			if prisoners > 0 and auto_event_profile == "alder":
				_raid_hand_over()
			elif prisoners > 0:
				_raid_ransom()
			else:
				_close_event()
		_:
			_close_event()


func _auto_find_spot(type: String) -> Vector2i:
	var best := Vector2i(999, 999)
	var best_score := 999.0
	for key in tiles.keys():
		if _placement_error(type, key) != "":
			continue
		var dist := _hex_distance(key, Vector2i.ZERO)
		if dist > 4:
			continue
		var score := float(dist)
		if type == "farm":
			score -= float(tiles[key]["fertility"]) * 2.0
		elif type in ["market", "church", "bakery"]:
			score += float(dist) * 0.5
		if score < best_score:
			best_score = score
			best = key
	return best


func _auto_try_build(type: String) -> bool:
	var key := _auto_find_spot(type)
	if key.x == 999:
		return false
	return _try_build_at(type, key)


func _auto_staff_priority() -> void:
	# Staff services and production sites with idle households or reassign
	# the second household from a field or logging camp.
	var staff_order := ["barn", "market", "bakery", "quarry", "carpenter", "smith"]
	if _season_index() in [0, 2]:
		staff_order = ["farm", "barn", "market", "bakery", "quarry", "carpenter", "smith"]
	for type in staff_order:
		for b in _buildings_of_type(type):
			if float(b["construction"]) > 0.0 or not (b["workers"] as Array).is_empty():
				continue
			var moved := false
			for f in families:
				if int(f["work_id"]) <= 0 and int(f["sick"]) <= 0:
					_assign_family(f, b)
					moved = true
					break
			if moved:
				continue
			for donor in buildings:
				if (donor["workers"] as Array).size() >= 2 and String(donor["type"]) in ["quarry", "farm"]:
					var f := _find_family(int((donor["workers"] as Array)[(donor["workers"] as Array).size() - 1]))
					if not f.is_empty():
						_assign_family(f, b)
					break


func _auto_policy_day() -> void:
	if auto_event_profile == "seasonal_tax":
		tax_policy = [0, 1, 2, 0][_season_index()]
	if auto_event_profile == "novice" and day % 3 != 0:
		return
	# Prioritize a market, church, and quarry to support trade and politics.
	# Build housing for newcomers, expand fields with the population, repair,
	# trade, mobilize before raids, and stand down afterward.
	if mayor_id == "":
		_appoint_mayor("marta", true)
	var wood := float(resources["wood"])
	var stone := float(resources["stone"])
	var empty_houses := 0
	for b in _buildings_of_type("house"):
		if not _house_occupied(int(b["id"])):
			empty_houses += 1
	# Use current reserves to decide what to trade with the traveling merchant.
	if _merchant_present():
		if _food_days() < 10.0 and float(resources["gold"]) < 20.0 and debt < 25.0:
			# When food runs critically low, borrow from the closest ally to buy supplies.
			_borrow_money()
		if _food_days() < 20.0 and float(resources["gold"]) > 18.0:
			_merchant_trade(false, 10.0)
		elif float(resources["grain"]) > 160.0:
			_merchant_trade(true)
	# Repair the most damaged building if materials and wages are available.
	var worst_building: Dictionary = {}
	for b in buildings:
		if float(b["construction"]) <= 0.0 and float(b["condition"]) < 58.0:
			if worst_building.is_empty() or float(b["condition"]) < float(worst_building["condition"]):
				worst_building = b
	if not worst_building.is_empty() and float(resources["gold"]) >= 4.0 and \
			(float(resources["planks"]) >= 2.0 or wood >= 14.0):
		selected_building_id = int(worst_building["id"])
		_repair_selected()
		wood = float(resources["wood"])
	# Start with a market for distribution, fees, and Tobin’s bonus. Quarry stone
	# to build a church before the first winter, then add a bakery and expand as needed.
	# If the village has at least 3 fields, rest each field for a year after
	# 2 or more consecutive crops to protect fertility and long-term yields.
	if _season_index() == 0 and _buildings_of_type("farm").size() >= 3:
		for b in _buildings_of_type("farm"):
			if int(b["continuous_years"]) >= 2 and int(b.get("rest_year", -1)) != int((day - 1) / 28):
				b["rest_year"] = int((day - 1) / 28)
				b["crop_state"] = "fallow"
				break
	var built := false
	if auto_event_profile == "farm" and _buildings_of_type("farm").size() < 4 and wood >= 22.0:
		built = _auto_try_build("farm")
	elif auto_event_profile == "military" and _buildings_of_type("tower").is_empty():
		built = _auto_try_build("tower")
	elif auto_event_profile == "trade" and _buildings_of_type("market").is_empty():
		built = _auto_try_build("market")
	if not built and _buildings_of_type("market").is_empty() and families.size() >= 6 and wood >= 28.0 and stone >= 8.0:
		built = _auto_try_build("market")
	elif not built and _buildings_of_type("quarry").is_empty() and families.size() >= 7 and wood >= 28.0:
		built = _auto_try_build("quarry")
	elif not built and _buildings_of_type("church").is_empty() and families.size() >= 8 and wood >= 42.0 and stone >= 15.0:
		built = _auto_try_build("church")
	elif not built and _buildings_of_type("bakery").is_empty() and families.size() >= 8 and wood >= 26.0 and stone >= 5.0:
		built = _auto_try_build("bakery")
	if not built:
		var farm_target := clampi(int(ceil(float(_population()) / 14.0)), 2, 6)
		var reserve := 0.0
		if _buildings_of_type("market").is_empty():
			reserve = 15.0
		elif _buildings_of_type("church").is_empty():
			reserve = 25.0
		if _buildings_of_type("lumber").size() < 2 and families.size() >= 10 and wood >= 30.0 and wood < 75.0:
			built = _auto_try_build("lumber")
		elif _buildings_of_type("smith").is_empty() and families.size() >= 11 and \
				float(resources["tools"]) < float(families.size()) * 0.4 and wood >= 30.0 and stone >= 15.0:
			built = _auto_try_build("smith")
		elif _buildings_of_type("farm").size() < farm_target and wood >= 14.0 and \
				(_food_days() < 28.0 or empty_houses > 0):
			built = _auto_try_build("farm")
		elif empty_houses < 2 and families.size() < 18 and wood - reserve >= 12.0 and \
				(_food_days() >= 12.0 or families.size() < 8):
			built = _auto_try_build("house")
		elif _buildings_of_type("farm").size() < farm_target and wood >= 18.0:
			built = _auto_try_build("farm")
		elif _buildings_of_type("tower").is_empty() and families.size() >= 10 and wood >= 35.0 and stone >= 10.0:
			built = _auto_try_build("tower")
		elif _buildings_of_type("granary").is_empty() and families.size() >= 11 and _storage_used() > 340.0 and wood >= 35.0 and float(resources["planks"]) >= 5.0:
			built = _auto_try_build("granary")
		elif _buildings_of_type("carpenter").is_empty() and families.size() >= 12 and wood >= 35.0:
			built = _auto_try_build("carpenter")
		elif _buildings_of_type("smith").is_empty() and families.size() >= 12 and wood >= 35.0 and stone >= 15.0:
			built = _auto_try_build("smith")
		elif _buildings_of_type("barn").size() < 2 and families.size() >= 13 and wood >= 35.0:
			built = _auto_try_build("barn")
		elif _buildings_of_type("lumber").size() < 2 and families.size() >= 9 and wood >= 28.0 and wood < 70.0:
			built = _auto_try_build("lumber")
	if stone >= 40.0:
		for b in _buildings_of_type("quarry"):
			while not (b["workers"] as Array).is_empty():
				var qf := _find_family(int((b["workers"] as Array)[0]))
				if qf.is_empty():
					break
				_unassign_family(qf)
	if day == 10 and not militia_active:
		_toggle_militia()
	if day == 12 and militia_active:
		_toggle_militia()
	_auto_staff_priority()
	for b in buildings:
		_auto_assign_workers(b)


func _simulate_days(count: int, use_policy: bool, present := true) -> void:
	auto_policy = use_policy
	for f in families:
		(f["node"] as SettlerPresentation).clear_work()
	for i in count:
		day += 1
		if use_policy:
			_auto_policy_day()
		_on_new_day()
		_auto_close_event()
		for j in 24:
			_update_families(0.75, false)
		_update_arrivals(DAY_LENGTH)
		_auto_close_event()
		if use_policy and day % 7 == 0 and "--sim-2years" in OS.get_cmdline_user_args():
			print("SIM_DAY ", day, " fam=", families.size(), " pop=", _population(),
				" grain=", snappedf(float(resources["grain"]),1), " bread=", snappedf(float(resources["bread"]),1),
				" wood=", snappedf(float(resources["wood"]),1), " gold=", snappedf(float(resources["gold"]),1),
				" appr=", snappedf(approval,1), " farms=", _buildings_of_type("farm").map(func(b): return [String(b["crop_state"]), (b["workers"] as Array).size(), snappedf(float(b["fertility"]),0.01)]))
	if present:
		_sync_family_positions()

func _run_two_year_sim() -> void:
	_appoint_mayor("marta", true)
	var start_pop := _population()
	_simulate_days(56, true)
	sim_summary = {
		"days": 56, "families": families.size(), "population": _population(),
		"start_population": start_pop, "approval": snappedf(approval, 0.1),
		"food_days": snappedf(_food_days(), 0.1), "gold": snappedf(float(resources["gold"]), 0.1),
		"debt": snappedf(debt, 0.1), "grain": snappedf(float(resources["grain"]), 0.1),
		"bread": snappedf(float(resources["bread"]), 0.1), "wood": snappedf(float(resources["wood"]), 0.1),
		"reputation": snappedf(reputation, 0.1), "ending": ending_id,
		"buildings": buildings.size()}
	print("SIM_2YEARS ", sim_summary)
	var ok := families.size() >= 5 and _food_days() > 3.0 and approval > 25.0
	print("SIM_2YEARS_", "OK" if ok else "CHECK")
	get_tree().quit(0 if ok else 1)

func _sim_snapshot(scenario: String, simulated_days: int) -> Dictionary:
	var health_total := 0.0
	var wealth_total := 0.0
	var min_happiness := 100.0
	for f in families:
		health_total += float(f["health"])
		wealth_total += float(f["wealth"])
		min_happiness = minf(min_happiness, float(f["happiness"]))
	var empty_houses := 0
	for b in _buildings_of_type("house"):
		if not _house_occupied(int(b["id"])):
			empty_houses += 1
	return {
		"scenario": scenario, "simulated_days": simulated_days, "day": day,
		"mayor": mayor_id, "tax_policy": tax_policy, "tax_name": TAX_NAMES[tax_policy],
		"families": families.size(), "population": _population(),
		"approval": snappedf(approval, 0.1), "min_happiness": snappedf(min_happiness, 0.1),
		"avg_health": snappedf(health_total / maxf(1.0, float(families.size())), 0.1),
		"food_days": snappedf(_food_days(), 0.1),
		"grain": snappedf(float(resources["grain"]), 0.1),
		"bread": snappedf(float(resources["bread"]), 0.1),
		"diverse": snappedf(float(resources["diverse"]), 0.1),
		"wood": snappedf(float(resources["wood"]), 0.1),
		"gold": snappedf(float(resources["gold"]), 0.1),
		"debt": snappedf(debt, 0.1), "reputation": snappedf(reputation, 0.1),
		"order": snappedf(order_score, 0.1), "security": snappedf(security_score, 0.1),
		"mayor_loyalty": mayor_loyalty, "relations": relations.duplicate(),
		"ending": ending_id, "prisoners": prisoners, "buildings": buildings.size(),
		"houses": _buildings_of_type("house").size(), "empty_houses": empty_houses,
		"farms": _buildings_of_type("farm").size(),
		"markets": _buildings_of_type("market").size(),
		"churches": _buildings_of_type("church").size(),
		"bakeries": _buildings_of_type("bakery").size(),
		"lumber_camps": _buildings_of_type("lumber").size(),
		"towers": _buildings_of_type("tower").size(),
		"granaries": _buildings_of_type("granary").size(),
		"storage_used": snappedf(_storage_used(), 0.1),
		"storage_capacity": snappedf(_storage_capacity(), 0.1),
		"family_wealth_total": snappedf(wealth_total, 0.1),
		"merchant_trades": merchant_trades,
		"operating_cost_day": snappedf(_daily_operating_cost(), 0.01),
		"migration_attraction": snappedf(_migration_attraction(), 0.1),
		"farms_detail": _buildings_of_type("farm").map(func(b): return [String(b["crop_state"]), (b["workers"] as Array).size(), snappedf(float(b["fertility"]), 0.01), snappedf(float((b["stock"] as Dictionary).get("grain", 0.0)), 0.1), int(b["continuous_years"])]),
		"tools": snappedf(float(resources["tools"]), 0.1)}


func _run_sim_scenario(scenario: String) -> void:
	# Run balance stress tests from the CLI with the usual gameplay and balance settings.
	# Run each scenario in a fresh process with a fixed seed set in _ready.
	var scenarios: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/scenarios.json"))
	if not scenarios.has(scenario):
		print("SIM_SCENARIO_UNKNOWN ", scenario, " known=", scenarios.keys())
		get_tree().quit(2)
		return
	var cfg: Dictionary = scenarios[scenario]
	_appoint_mayor(String(cfg["mayor"]), true)
	tax_policy = int(cfg["tax"])
	auto_event_profile = String(cfg.get("profile", "balanced"))
	var total_days := int(cfg["days"])
	var use_policy := bool(cfg["policy"])
	var hungry_days := 0
	var cold_days := 0
	var first_winter_survived := false
	var max_backlog := 0.0
	var min_approval := approval
	var min_food_days := _food_days()
	var min_families := families.size()
	var max_gold := float(resources["gold"])
	var max_debt := debt
	for i in total_days:
		_simulate_days(1, use_policy, false)
		if day == 29:
			first_winter_survived = not families.is_empty() and _population() > 0
		if families.any(func(h): return h.hungry_days > 0):
			hungry_days += 1
		if families.any(func(h): return h.cold_days > 0):
			cold_days += 1
		var backlog := 0.0
		for building in buildings:
			for amount in building.stock.values():
				backlog += float(amount)
		max_backlog = maxf(max_backlog, backlog)
		min_approval = minf(min_approval, approval)
		min_food_days = minf(min_food_days, _food_days())
		min_families = mini(min_families, families.size())
		max_gold = maxf(max_gold, float(resources["gold"]))
		max_debt = maxf(max_debt, debt)
		if (i + 1) % 28 == 0:
			print("SIM_SCENARIO_YEAR ", JSON.stringify(_sim_snapshot(scenario, i + 1)))
	sim_summary = _sim_snapshot(scenario, total_days)
	sim_summary["use_policy"] = use_policy
	sim_summary["min_approval"] = snappedf(min_approval, 0.1)
	sim_summary["min_food_days"] = snappedf(min_food_days, 0.1)
	sim_summary["min_families"] = min_families
	sim_summary["max_gold"] = snappedf(max_gold, 0.1)
	sim_summary["max_debt"] = snappedf(max_debt, 0.1)
	sim_summary["seed"] = rng.seed
	sim_summary["first_winter_survived"] = first_winter_survived
	sim_summary["hungry_days"] = hungry_days
	sim_summary["cold_days"] = cold_days
	sim_summary["max_backlog"] = snappedf(max_backlog, 0.1)
	print("SIM_SCENARIO ", JSON.stringify(sim_summary))
	get_tree().quit(0)


func _run_self_test() -> void:
	var ok := true
	# Construction time and invalid placement
	ok = _try_build_at("house", Vector2i(2, 0)) and ok
	var new_house := _find_building(selected_building_id)
	ok = _expect(float(new_house["construction"]) > 0.0, "construction takes time") and ok
	ok = (not _try_build_at("house", Vector2i(0, 0))) and ok
	var water_key := Vector2i(999, 999)
	for key in tiles.keys():
		if _terrain_at(key) == "water":
			water_key = key
			break
	if water_key.x != 999:
		ok = (not _try_build_at("house", water_key)) and ok
	ok = (not _try_build_at("quarry", Vector2i(-2, 2))) and ok
	# Household details and village satisfaction
	ok = _expect(int(families[0]["people"]) >= 3 and float(families[0]["health"]) > 0.0,
		"household detail") and ok
	_update_households()
	ok = _expect(happiness_breakdown.has("lương thực") and approval > 0.0,
		"happiness breakdown") and ok
	# Crop rotation, from spring sowing and autumn harvest to soil depletion and fallow recovery
	var farm: Dictionary = _buildings_of_type("farm")[0]
	day = 1
	farm["crop_state"] = "fallow"
	_update_farms()
	ok = _expect(String(farm["crop_state"]) == "sown", "spring sowing") and ok
	day = 15
	farm["crop_state"] = "growing"
	farm["crop_growth"] = 1.0
	var fert_before := float(farm["fertility"])
	_update_farms()
	ok = _expect(float((farm["stock"] as Dictionary).get("grain", 0.0)) > 0.0 or float(resources["grain"]) > 0.0,
		"autumn harvest stock") and ok
	ok = _expect(float(farm["fertility"]) < fert_before, "soil depletion") and ok
	day = 22
	farm["fallow"] = true
	var fert_fallow := float(farm["fertility"])
	_update_farms()
	ok = _expect(float(farm["fertility"]) > fert_fallow, "fallow recovery") and ok
	day = 1
	# Spoilage and storage capacity
	resources["bread"] = 100.0
	var bread_before := float(resources["bread"])
	_update_regrowth_and_spoilage()
	ok = _expect(float(resources["bread"]) < bread_before, "spoilage") and ok
	var cap_before := _storage_capacity()
	_add_building("granary", Vector2i(3, -2), true)
	ok = _expect(_storage_capacity() > cap_before, "granary capacity") and ok
	# Production chains for bread from grain, planks from wood, and tools from ore and wood
	var bakery := _add_building("bakery", Vector2i(1, -2), true)
	_assign_family(families[0], bakery)
	bakery["input_stock"] = {"grain": 8.0}
	_produce_trip(families[0])
	ok = _expect(float((bakery["stock"] as Dictionary).get("bread", 0.0)) + float((families[0]["carrying"] as Dictionary).get("bread", 0.0)) > 0.0,
		"bakery chain") and ok
	var carpenter := _add_building("carpenter", Vector2i(-3, -1), true)
	_assign_family(families[1], carpenter)
	carpenter["input_stock"] = {"wood": 8.0}
	_produce_trip(families[1])
	ok = _expect(float((carpenter["stock"] as Dictionary).get("planks", 0.0)) + float((families[1]["carrying"] as Dictionary).get("planks", 0.0)) > 0.0,
		"carpenter chain") and ok
	var smith := _add_building("smith", Vector2i(3, -3), true)
	_assign_family(families[2], smith)
	smith["input_stock"] = {"ore": 3.0, "wood": 4.0}
	_produce_trip(families[2])
	ok = _expect(float((smith["stock"] as Dictionary).get("tools", 0.0)) +
		float((smith["stock"] as Dictionary).get("weapons", 0.0)) +
		float((families[2]["carrying"] as Dictionary).get("tools", 0.0)) +
		float((families[2]["carrying"] as Dictionary).get("weapons", 0.0)) > 0.0, "smith chain") and ok
	# Hauling from worksite stockpiles to storage and handling a full storehouse
	families[0]["carrying"] = {"wood": 5.0}
	var wood_before := float(resources["wood"])
	_finish_work(families[0])
	ok = _expect(float(resources["wood"]) > wood_before, "hauling to store") and ok
	var accepted := _deposit_to_store("wood", 100000.0)
	ok = _expect(accepted <= _storage_capacity(), "storage cap") and ok
	resources["wood"] = 90.0
	# Taxes, policies, prices, merchants, and debt
	tax_policy = 2
	var gold_tax_before := float(resources["gold"])
	_update_economy()
	ok = _expect(daily_income > 0.0 and float(resources["gold"]) != gold_tax_before,
		"household tax") and ok
	_update_prices()
	ok = _expect(float(prices["grain"]) > 0.0, "market prices") and ok
	merchant_until_day = day + 1
	resources["gold"] = 100.0
	var grain_before := float(resources["grain"])
	_merchant_trade(false)
	ok = _expect(float(resources["grain"]) > grain_before, "merchant buy") and ok
	resources["gold"] = -5.0
	debt = 0.0
	_update_economy()
	ok = _expect(debt > 0.0 and float(resources["gold"]) >= 0.0, "debt loan") and ok
	debt = 0.0
	resources["gold"] = 60.0
	tax_policy = 1
	# Illness and migration under different village conditions
	families[0]["health"] = 30.0
	resources["grain"] = 2.0
	resources["bread"] = 0.0
	resources["diverse"] = 0.0
	_update_households()
	ok = _expect(_food_days() < 3.0, "food shortage measurable") and ok
	resources["grain"] = 90.0
	resources["bread"] = 20.0
	resources["diverse"] = 15.0
	families[0]["health"] = 80.0
	# Existing story events, mayor, factions, and chapter ending
	_appoint_mayor("marta", true)
	ok = _expect(mayor_id == "marta" and _tax_amount() == 16, "mayor marta") and ok
	_show_envoy_event()
	_envoy_refuse()
	ok = _expect(_relation("alder") == -2, "envoy refuse") and ok
	_show_secret_event()
	_secret_keep()
	ok = _expect(secret_state == "kept", "secret keep") and ok
	_show_church_event()
	_church_accept()
	ok = _expect(_relation("church") == 2, "church accept") and ok
	_show_council_event()
	_council_compromise()
	ok = _expect(council_event_done, "council event") and ok
	_appoint_mayor("rurik", true)
	_toggle_militia()
	ok = _expect(_militia_strength() > _militia_families().size(), "militia strength") and ok
	var eligible_ids := []
	for household in families:
		if household.labor >= 1 and household.sick <= 0 and household.health > 35.0:
			eligible_ids.append(household.id)
	var actual_ids := _militia_families().map(func(h): return h.id)
	ok = _expect(not eligible_ids.is_empty() and actual_ids == eligible_ids, "eligible militia IDs") and ok
	ok = _expect(not _family_in_militia({"id": -1}), "exclude nonresident") and ok
	_resolve_raid()
	_auto_close_event()
	if militia_active:
		_toggle_militia()
	_appoint_mayor("tobin", true)
	mayor_loyalty = 20
	_show_tension_event()
	_tension_pressure()
	ok = _expect(mayor_loyalty == 30, "tension") and ok
	relations = {"alder": 4, "church": 0, "council": 1}
	ok = _expect(_determine_ending() == "feudal", "ending feudal") and ok
	relations = {"alder": 0, "church": 4, "council": 1}
	ok = _expect(_determine_ending() == "theocracy", "ending theocracy") and ok
	relations = {"alder": 0, "church": 1, "council": 4}
	ok = _expect(_determine_ending() == "autonomy", "ending autonomy") and ok
	_show_chapter_ending()
	_auto_close_event()
	# Tax balance, migration probabilities, upkeep, and faction thresholds for the ending
	tax_policy = 0
	var attract_low := _migration_attraction()
	var prob_low := _migration_probability()
	tax_policy = 1
	var attract_mid := _migration_attraction()
	tax_policy = 2
	var attract_high := _migration_attraction()
	ok = _expect(attract_low > attract_mid and attract_mid > attract_high,
		"migration attraction tax order") and ok
	ok = _expect(prob_low > 0.02 and prob_low <= 0.75, "migration probability bounds") and ok
	tax_policy = 1
	_appoint_mayor("marta", true)
	var op_marta := _daily_operating_cost()
	_appoint_mayor("rurik", true)
	var op_rurik := _daily_operating_cost()
	ok = _expect(op_marta > 0.0 and op_marta < op_rurik, "operating cost marta discount") and ok
	relations = {"alder": 2, "church": 2, "council": 1}
	ok = _expect(_determine_ending() == "neutral", "ending neutral below threshold") and ok
	relations = {"alder": 3, "church": 3, "council": 1}
	ok = _expect(_determine_ending() == "neutral", "ending neutral tie") and ok
	relations = {"alder": 0, "church": 3, "council": 1}
	ok = _expect(_determine_ending() == "theocracy", "ending theocracy threshold") and ok
	var church_rel_before := _relation("church")
	var rep_before := reputation
	_on_building_completed({"type": "church"})
	ok = _expect(_relation("church") == church_rel_before + 1 and reputation > rep_before,
		"church completion effect") and ok
	rep_before = reputation
	_on_building_completed({"type": "market"})
	ok = _expect(reputation > rep_before, "market completion effect") and ok
	var repair_target: Dictionary = buildings[0]
	repair_target["condition"] = 50.0
	selected_building_id = int(repair_target["id"])
	resources["gold"] = 20.0
	resources["planks"] = 10.0
	var gold_repair_before := float(resources["gold"])
	_repair_selected()
	ok = _expect(float(resources["gold"]) == gold_repair_before - 2.0 and
		float(repair_target["condition"]) > 50.0, "repair costs gold and materials") and ok
	var trades_before := merchant_trades
	merchant_until_day = day + 1
	resources["grain"] = 200.0
	_merchant_trade(true)
	ok = _expect(merchant_trades == trades_before + 1, "merchant sell counts trade") and ok
	ok = _expect(float(resources["grain"]) >= _seed_reserve(), "seed reserve protected") and ok
	# Seasonal report
	last_report = _season_report("Xuân")
	ok = _expect(last_report.contains("Báo cáo"), "season report") and ok
	# Check that the village can survive a long simulation under the default policy.
	_simulate_days(40, true)
	ok = _expect(families.size() >= 4 and approval > 15.0, "long simulation survives") and ok
	print("SELF_TEST_", "OK" if ok else "FAIL",
		" day=", day, " families=", families.size(), " pop=", _population(),
		" approval=", snappedf(approval, 0.1), " food_days=", snappedf(_food_days(), 0.1),
		" gold=", snappedf(float(resources["gold"]), 0.1), " debt=", snappedf(debt, 0.1),
		" ending=", ending_id, " resources=", resources)
	get_tree().quit(0 if ok else 1)

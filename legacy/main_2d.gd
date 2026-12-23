extends Node2D

const MAP_SIZE := Vector2(2400.0, 1600.0)
const GRID := 32.0
const DAY_LENGTH := 18.0
const SEASON_NAMES := ["Xuân", "Hè", "Thu", "Đông"]
const FAMILY_NAMES := [
	"Nhà Alder", "Nhà Bram", "Nhà Corin", "Nhà Dagna", "Nhà Eldric",
	"Nhà Fenna", "Nhà Gareth", "Nhà Hilda", "Nhà Ivo", "Nhà Jora",
	"Nhà Kasper", "Nhà Lina", "Nhà Marek", "Nhà Nessa", "Nhà Orin",
	"Nhà Petra", "Nhà Rowan", "Nhà Sella", "Nhà Tomas", "Nhà Una"
]

const BUILDING_DEFS := {
	"house": {
		"name": "Nhà dân", "cost": {"wood": 10}, "size": Vector2(64, 64),
		"workers": 0, "desc": "Chỗ ở cho 1 gia đình. Có nhà trống và làng đủ hấp dẫn thì dân mới đến."
	},
	"lumber": {
		"name": "Trại gỗ", "cost": {"wood": 15}, "size": Vector2(96, 64),
		"workers": 2, "desc": "Mỗi gia đình mang gỗ về kho. Đặt gần rừng chỉ mang tính hình ảnh trong prototype."
	},
	"farm": {
		"name": "Ruộng", "cost": {"wood": 5}, "size": Vector2(128, 96),
		"workers": 2, "desc": "Sản xuất thức ăn. Mùa đông sản lượng rất thấp."
	},
	"quarry": {
		"name": "Mỏ đá", "cost": {"wood": 20}, "size": Vector2(96, 64),
		"workers": 2, "desc": "Khai thác đá để xây chợ và nhà thờ."
	},
	"market": {
		"name": "Chợ", "cost": {"wood": 25, "stone": 10}, "size": Vector2(128, 96),
		"workers": 1, "desc": "Bán thức ăn thừa lấy vàng và tăng hài lòng."
	},
	"church": {
		"name": "Nhà thờ nhỏ", "cost": {"wood": 40, "stone": 20}, "size": Vector2(96, 128),
		"workers": 1, "desc": "Tăng hài lòng, là điều kiện để làng được công nhận."
	},
	"road": {
		"name": "Đường đất", "cost": {"wood": 1}, "size": Vector2(32, 32),
		"workers": 0, "desc": "Dân đi nhanh hơn trên đường."
	}
}

var rng := RandomNumberGenerator.new()
var ui_font: Font
var camera: Camera2D

var resources := {"wood": 90.0, "food": 70.0, "stone": 25.0, "gold": 35.0}
var buildings: Array[Dictionary] = []
var families: Array[Dictionary] = []
var roads: Array[Vector2i] = []
var trees: Array[Vector2] = []
var rocks: Array[Vector2] = []
var grass_patches: Array[Vector2] = []
var log_messages: Array[String] = []

var next_building_id := 1
var next_family_id := 1
var next_name_index := 0
var selected_building_id := -1
var build_mode := ""
var hover_world := Vector2.ZERO

var day := 1
var day_timer := 0.0
var arrival_timer := 0.0
var approval := 65.0
var relation_old_house := 0
var church_influence := 0
var militia_active := false
var paused := false
var sim_speed := 1.0
var event_open := false
var envoy_done := false
var raid_warned := false
var raid_done := false
var victory_done := false
var ui_timer := 0.0

var dragging_camera := false
var drag_start_screen := Vector2.ZERO
var drag_start_camera := Vector2.ZERO
var drag_moved := false

var resource_label: Label
var objective_label: Label
var log_label: Label
var selected_label: Label
var build_status_label: Label
var militia_button: Button
var speed_label: Label
var event_panel: PanelContainer
var event_title: Label
var event_body: Label
var event_buttons: VBoxContainer
var build_buttons := {}


func _ready() -> void:
	rng.seed = 1407
	ui_font = SystemFont.new()
	camera = Camera2D.new()
	camera.position = Vector2(1180, 800)
	camera.zoom = Vector2(0.72, 0.72)
	camera.enabled = true
	add_child(camera)

	_generate_terrain()
	_create_initial_village()
	_create_ui()
	_add_log("Năm gia đình đầu tiên dựng trại bên sông Lặng. Lãnh chúa cũ đã mất tích.")
	_add_log("Mục tiêu: đạt 12 gia đình, xây nhà thờ và chuẩn bị cho mùa đông.")
	_update_ui(true)
	queue_redraw()


func _process(delta: float) -> void:
	hover_world = get_global_mouse_position()
	_update_camera(delta)

	if not paused and not event_open:
		var sim_delta := delta * sim_speed
		_update_time(sim_delta)
		_update_families(sim_delta)
		_update_arrivals(sim_delta)

	ui_timer -= delta
	if ui_timer <= 0.0:
		ui_timer = 0.2
		_update_ui()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed:
			_zoom_camera(1.1)
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed:
			_zoom_camera(0.9)
		elif mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if not event_open:
				_handle_left_click(get_global_mouse_position())
		elif mouse_event.button_index == MOUSE_BUTTON_RIGHT or mouse_event.button_index == MOUSE_BUTTON_MIDDLE:
			if mouse_event.pressed:
				dragging_camera = true
				drag_moved = false
				drag_start_screen = mouse_event.position
				drag_start_camera = camera.position
			else:
				if mouse_event.button_index == MOUSE_BUTTON_RIGHT and not drag_moved and build_mode != "":
					build_mode = ""
					_add_log("Đã hủy chế độ xây dựng.")
					_update_ui(true)
				dragging_camera = false
	elif event is InputEventMouseMotion and dragging_camera:
		var motion := event as InputEventMouseMotion
		var screen_delta := motion.position - drag_start_screen
		if screen_delta.length() > 5.0:
			drag_moved = true
		camera.position = drag_start_camera - screen_delta / camera.zoom.x
		_clamp_camera()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		match key_event.keycode:
			KEY_ESCAPE:
				build_mode = ""
				selected_building_id = -1
				_update_ui(true)
			KEY_SPACE:
				paused = not paused
				_update_ui(true)
			KEY_1:
				sim_speed = 1.0
				paused = false
				_update_ui(true)
			KEY_2:
				sim_speed = 2.0
				paused = false
				_update_ui(true)
			KEY_3:
				sim_speed = 4.0
				paused = false
				_update_ui(true)


func _generate_terrain() -> void:
	for i in range(260):
		var p := Vector2(rng.randf_range(40, MAP_SIZE.x - 40), rng.randf_range(40, MAP_SIZE.y - 40))
		if p.x < 760 or p.y < 360 or rng.randf() < 0.18:
			trees.append(p)
	for i in range(70):
		rocks.append(Vector2(rng.randf_range(80, 620), rng.randf_range(80, 520)))
	for i in range(180):
		grass_patches.append(Vector2(rng.randf_range(0, MAP_SIZE.x), rng.randf_range(0, MAP_SIZE.y)))
	for x in range(18, 58):
		roads.append(Vector2i(x, 25))
	for y in range(18, 34):
		roads.append(Vector2i(37, y))


func _create_initial_village() -> void:
	_add_building("storehouse", Vector2(1152, 736), true)
	_add_building("house", Vector2(1024, 672), true)
	_add_building("house", Vector2(1024, 768), true)
	_add_building("house", Vector2(1280, 672), true)
	_add_building("house", Vector2(1280, 768), true)
	_add_building("house", Vector2(1152, 864), true)
	_add_building("lumber", Vector2(768, 640), true)
	_add_building("farm", Vector2(1088, 1024), true)

	var houses := _buildings_of_type("house")
	for i in range(5):
		_add_family(houses[i]["id"], Vector2(1120 + i * 34, 790 + (i % 2) * 28))

	var lumber := _buildings_of_type("lumber")[0]
	var farm := _buildings_of_type("farm")[0]
	_assign_family_to_building(families[0]["id"], lumber["id"])
	_assign_family_to_building(families[1]["id"], lumber["id"])
	_assign_family_to_building(families[2]["id"], farm["id"])
	_assign_family_to_building(families[3]["id"], farm["id"])


func _add_building(type: String, pos: Vector2, free: bool = false) -> Dictionary:
	var size := Vector2(128, 96)
	if BUILDING_DEFS.has(type):
		size = BUILDING_DEFS[type]["size"]
	var building := {
		"id": next_building_id,
		"type": type,
		"pos": pos,
		"size": size,
		"workers": [],
		"level": 1
	}
	next_building_id += 1
	buildings.append(building)
	if not free:
		_auto_assign_workers(building)
	return building


func _add_family(home_id: int, pos: Vector2) -> Dictionary:
	var family_name: String = FAMILY_NAMES[next_name_index % FAMILY_NAMES.size()]
	next_name_index += 1
	var family := {
		"id": next_family_id,
		"name": family_name,
		"home_id": home_id,
		"job_id": -1,
		"pos": pos,
		"target": pos,
		"state": "idle",
		"state_time": rng.randf_range(0.2, 1.2),
		"carry_type": "",
		"carry_amount": 0.0,
		"color": Color.from_hsv(rng.randf(), 0.45, 0.9)
	}
	next_family_id += 1
	families.append(family)
	return family


func _create_ui() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 56
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.09, 0.11, 0.08, 0.94)))
	canvas.add_child(top)
	resource_label = Label.new()
	resource_label.add_theme_font_size_override("font_size", 20)
	resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(resource_label)

	var left := PanelContainer.new()
	left.position = Vector2(12, 68)
	left.size = Vector2(218, 500)
	left.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.09, 0.92)))
	canvas.add_child(left)
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 7)
	left.add_child(left_box)
	var title := Label.new()
	title.text = "XÂY DỰNG"
	title.add_theme_font_size_override("font_size", 20)
	left_box.add_child(title)

	for type in ["house", "lumber", "farm", "quarry", "market", "church", "road"]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(190, 36)
		button.pressed.connect(_on_build_button_pressed.bind(type))
		left_box.add_child(button)
		build_buttons[type] = button

	build_status_label = Label.new()
	build_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build_status_label.text = "Chọn công trình rồi bấm lên bản đồ."
	left_box.add_child(build_status_label)

	militia_button = Button.new()
	militia_button.custom_minimum_size = Vector2(190, 38)
	militia_button.pressed.connect(_on_militia_pressed)
	left_box.add_child(militia_button)

	var speed_row := HBoxContainer.new()
	left_box.add_child(speed_row)
	for speed_data in [["⏸", 0.0], ["▶ x1", 1.0], ["▶▶ x2", 2.0], ["▶▶▶ x4", 4.0]]:
		var speed_button := Button.new()
		speed_button.text = speed_data[0]
		speed_button.custom_minimum_size = Vector2(45, 36)
		speed_button.pressed.connect(_on_speed_pressed.bind(float(speed_data[1])))
		speed_row.add_child(speed_button)
	speed_label = Label.new()
	left_box.add_child(speed_label)

	var objective_panel := PanelContainer.new()
	objective_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	objective_panel.position = Vector2(12, -120)
	objective_panel.size = Vector2(390, 108)
	objective_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.09, 0.90)))
	canvas.add_child(objective_panel)
	objective_label = Label.new()
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_panel.add_child(objective_label)

	var log_panel := PanelContainer.new()
	log_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	log_panel.offset_left = 414
	log_panel.offset_right = -330
	log_panel.offset_top = -120
	log_panel.offset_bottom = -12
	log_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.10, 0.08, 0.88)))
	canvas.add_child(log_panel)
	log_label = Label.new()
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	log_panel.add_child(log_label)

	var selected_panel := PanelContainer.new()
	selected_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	selected_panel.position = Vector2(-318, 68)
	selected_panel.size = Vector2(306, 300)
	selected_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.12, 0.09, 0.92)))
	canvas.add_child(selected_panel)
	var selected_box := VBoxContainer.new()
	selected_box.add_theme_constant_override("separation", 8)
	selected_panel.add_child(selected_box)
	selected_label = Label.new()
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selected_box.add_child(selected_label)
	var worker_row := HBoxContainer.new()
	selected_box.add_child(worker_row)
	var minus_button := Button.new()
	minus_button.text = "− Nhân công"
	minus_button.custom_minimum_size = Vector2(140, 40)
	minus_button.pressed.connect(_change_selected_workers.bind(-1))
	worker_row.add_child(minus_button)
	var plus_button := Button.new()
	plus_button.text = "+ Nhân công"
	plus_button.custom_minimum_size = Vector2(140, 40)
	plus_button.pressed.connect(_change_selected_workers.bind(1))
	worker_row.add_child(plus_button)

	event_panel = PanelContainer.new()
	event_panel.set_anchors_preset(Control.PRESET_CENTER)
	event_panel.position = Vector2(-320, -210)
	event_panel.size = Vector2(640, 420)
	event_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.16, 0.12, 0.08, 0.98)))
	event_panel.visible = false
	canvas.add_child(event_panel)
	var event_box := VBoxContainer.new()
	event_box.add_theme_constant_override("separation", 14)
	event_panel.add_child(event_box)
	event_title = Label.new()
	event_title.add_theme_font_size_override("font_size", 28)
	event_box.add_child(event_title)
	event_body = Label.new()
	event_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_body.custom_minimum_size = Vector2(600, 150)
	event_body.add_theme_font_size_override("font_size", 19)
	event_box.add_child(event_body)
	event_buttons = VBoxContainer.new()
	event_buttons.add_theme_constant_override("separation", 9)
	event_box.add_child(event_buttons)


func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.55, 0.43, 0.25, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _on_build_button_pressed(type: String) -> void:
	build_mode = type
	selected_building_id = -1
	_update_ui(true)


func _on_speed_pressed(speed: float) -> void:
	if speed <= 0.0:
		paused = true
	else:
		paused = false
		sim_speed = speed
	_update_ui(true)


func _on_militia_pressed() -> void:
	militia_active = not militia_active
	if militia_active:
		_add_log("Dân quân đã huy động. Sản xuất tạm dừng, làng sẵn sàng phòng thủ.")
	else:
		_add_log("Dân quân giải ngũ và trở lại công việc.")
	for family in families:
		family["state"] = "idle"
		family["state_time"] = 0.1
	_update_ui(true)


func _handle_left_click(world_pos: Vector2) -> void:
	if build_mode != "":
		_try_place_building(build_mode, world_pos)
		return
	var clicked := _building_at(world_pos)
	selected_building_id = int(clicked["id"]) if not clicked.is_empty() else -1
	_update_ui(true)


func _try_place_building(type: String, world_pos: Vector2) -> void:
	var def: Dictionary = BUILDING_DEFS[type]
	var size: Vector2 = def["size"]
	var pos := Vector2(floor(world_pos.x / GRID) * GRID, floor(world_pos.y / GRID) * GRID)
	if type == "road":
		var cell := Vector2i(int(pos.x / GRID), int(pos.y / GRID))
		if roads.has(cell):
			_add_log("Đoạn đường này đã tồn tại.")
			return
		if not _can_afford(def["cost"]):
			_add_log("Không đủ tài nguyên để làm đường.")
			return
		_pay_cost(def["cost"])
		roads.append(cell)
		_update_ui(true)
		return

	if not _placement_valid(type, pos):
		_add_log("Không thể đặt công trình ở vị trí này.")
		return
	if not _can_afford(def["cost"]):
		_add_log("Không đủ tài nguyên để xây %s." % def["name"])
		return
	_pay_cost(def["cost"])
	var building := _add_building(type, pos)
	selected_building_id = int(building["id"])
	_add_log("Đã xây %s." % def["name"])
	if type == "house":
		_add_log("Có nhà trống. Nếu hài lòng đủ cao, gia đình mới sẽ đến.")
	_update_ui(true)


func _placement_valid(type: String, pos: Vector2) -> bool:
	var size: Vector2 = BUILDING_DEFS[type]["size"]
	var rect := Rect2(pos, size)
	if pos.x < 32 or pos.y < 32 or pos.x + size.x > MAP_SIZE.x - 32 or pos.y + size.y > MAP_SIZE.y - 32:
		return false
	if pos.x + size.x > 2020:
		return false
	for building in buildings:
		var other := Rect2(building["pos"], building["size"]).grow(8)
		if rect.intersects(other):
			return false
	return true


func _can_afford(cost: Dictionary) -> bool:
	for key in cost.keys():
		if float(resources[key]) < float(cost[key]):
			return false
	return true


func _pay_cost(cost: Dictionary) -> void:
	for key in cost.keys():
		resources[key] = float(resources[key]) - float(cost[key])


func _cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	var names := {"wood": "gỗ", "food": "thức ăn", "stone": "đá", "gold": "vàng"}
	for key in cost.keys():
		parts.append("%d %s" % [int(cost[key]), names[key]])
	return ", ".join(parts)


func _update_camera(delta: float) -> void:
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1
	if direction != Vector2.ZERO:
		camera.position += direction.normalized() * 720.0 * delta / camera.zoom.x
		_clamp_camera()


func _zoom_camera(factor: float) -> void:
	var new_zoom: float = clampf(camera.zoom.x * factor, 0.35, 1.6)
	camera.zoom = Vector2(new_zoom, new_zoom)
	_clamp_camera()


func _clamp_camera() -> void:
	camera.position.x = clamp(camera.position.x, 320, MAP_SIZE.x - 320)
	camera.position.y = clamp(camera.position.y, 240, MAP_SIZE.y - 240)


func _update_time(delta: float) -> void:
	day_timer += delta
	if day_timer >= DAY_LENGTH:
		day_timer -= DAY_LENGTH
		day += 1
		_on_new_day()


func _season_index() -> int:
	return int(((day - 1) % 28) / 7)


func _season_name() -> String:
	return SEASON_NAMES[_season_index()]


func _on_new_day() -> void:
	var family_count := families.size()
	var food_needed := family_count * 0.75
	var wood_needed := family_count * (0.55 if _season_index() == 3 else 0.12)
	var hungry: bool = float(resources["food"]) < food_needed
	var cold: bool = float(resources["wood"]) < wood_needed
	resources["food"] = max(0.0, float(resources["food"]) - food_needed)
	resources["wood"] = max(0.0, float(resources["wood"]) - wood_needed)

	var target := 52.0
	target += clamp(float(resources["food"]) / max(1, family_count), 0.0, 12.0)
	if _buildings_of_type("market").size() > 0:
		target += 7.0
	if _buildings_of_type("church").size() > 0:
		target += 9.0
	if hungry:
		target -= 28.0
	if cold:
		target -= 18.0 if _season_index() == 3 else 5.0
	if militia_active:
		target -= 4.0
	approval = clamp(lerpf(approval, target, 0.45), 0.0, 100.0)

	if hungry:
		_add_log("Ngày %d: kho thức ăn không đủ cho mọi gia đình." % day)
	if cold and _season_index() == 3:
		_add_log("Ngày %d: thiếu củi, nhiều nhà lạnh trong đêm." % day)
	if day == 3 and not envoy_done:
		_show_envoy_event()
	elif day == 9 and not raid_warned:
		raid_warned = true
		_add_log("Tin đồn: một toán cướp đang tụ tập trong rừng. Hãy cân nhắc huy động dân quân trước ngày 11.")
	elif day == 11 and not raid_done:
		_resolve_raid()
	elif day == 22:
		_add_log("Mùa đông bắt đầu. Ruộng gần như ngừng cho thu hoạch, nhu cầu củi tăng mạnh.")
	elif day == 29:
		_add_log("Mùa đông đã qua. Ngôi làng bước sang năm thứ hai.")

	if approval < 25.0 and families.size() > 3:
		var leaving: Dictionary = families[families.size() - 1]
		_add_log("%s đã rời làng vì mất niềm tin vào người quản gia." % leaving["name"])
		_remove_family(int(leaving["id"]))

	_check_victory()
	_update_ui(true)


func _update_arrivals(delta: float) -> void:
	var capacity := _buildings_of_type("house").size()
	if families.size() >= capacity or approval < 45.0:
		arrival_timer = 0.0
		return
	arrival_timer += delta
	if arrival_timer < 7.0:
		return
	arrival_timer = 0.0
	var occupied_homes := {}
	for family in families:
		occupied_homes[int(family["home_id"])] = true
	for house in _buildings_of_type("house"):
		if not occupied_homes.has(int(house["id"])):
			var family := _add_family(int(house["id"]), Vector2(80, 800 + rng.randf_range(-120, 120)))
			_add_log("%s đã đến làng và nhận căn nhà trống." % family["name"])
			_auto_assign_family(family)
			_check_victory()
			break


func _update_families(delta: float) -> void:
	for family in families:
		_update_family(family, delta)


func _update_family(family: Dictionary, delta: float) -> void:
	var state: String = family["state"]
	if militia_active and int(family["job_id"]) != -1:
		var rally := _storehouse_center() + Vector2(rng.randf_range(-70, 70), 110 + rng.randf_range(-25, 25))
		if family["pos"].distance_to(rally) > 18:
			_move_family(family, rally, delta)
		return

	match state:
		"idle":
			family["state_time"] = float(family["state_time"]) - delta
			if float(family["state_time"]) <= 0.0:
				if int(family["job_id"]) != -1:
					family["state"] = "to_work"
				else:
					var home := _find_building(int(family["home_id"]))
					if not home.is_empty():
						family["target"] = _building_center(home) + Vector2(rng.randf_range(-55, 55), rng.randf_range(45, 85))
					family["state"] = "wander"
		"wander":
			if _move_family(family, family["target"], delta):
				family["state"] = "idle"
				family["state_time"] = rng.randf_range(0.8, 2.2)
		"to_work":
			var job := _find_building(int(family["job_id"]))
			if job.is_empty():
				family["job_id"] = -1
				family["state"] = "idle"
				family["state_time"] = 0.5
			elif _move_family(family, _building_center(job) + Vector2(rng.randf_range(-24, 24), 42), delta):
				family["state"] = "working"
				family["state_time"] = _work_duration(String(job["type"]))
		"working":
			family["state_time"] = float(family["state_time"]) - delta
			if float(family["state_time"]) <= 0.0:
				_finish_work(family)
		"to_store":
			if _move_family(family, _storehouse_center() + Vector2(rng.randf_range(-35, 35), 58), delta):
				if String(family["carry_type"]) != "":
					resources[family["carry_type"]] = float(resources[family["carry_type"]]) + float(family["carry_amount"])
				family["carry_type"] = ""
				family["carry_amount"] = 0.0
				family["state"] = "to_work" if int(family["job_id"]) != -1 else "idle"
				family["state_time"] = 0.3


func _move_family(family: Dictionary, target: Vector2, delta: float) -> bool:
	var pos: Vector2 = family["pos"]
	var distance := pos.distance_to(target)
	if distance < 8.0:
		family["pos"] = target
		return true
	var cell := Vector2i(int(pos.x / GRID), int(pos.y / GRID))
	var speed := 105.0 * (1.35 if roads.has(cell) else 1.0)
	family["pos"] = pos.move_toward(target, speed * delta)
	return false


func _work_duration(type: String) -> float:
	match type:
		"lumber": return 3.2
		"farm": return 4.0
		"quarry": return 4.4
		"market": return 4.0
		"church": return 5.0
		_: return 3.0


func _finish_work(family: Dictionary) -> void:
	var job := _find_building(int(family["job_id"]))
	if job.is_empty():
		family["state"] = "idle"
		return
	match String(job["type"]):
		"lumber":
			family["carry_type"] = "wood"
			family["carry_amount"] = 4.0
		"farm":
			family["carry_type"] = "food"
			family["carry_amount"] = 1.0 if _season_index() == 3 else 5.0
		"quarry":
			family["carry_type"] = "stone"
			family["carry_amount"] = 3.0
		"market":
			if float(resources["food"]) >= 3.0:
				resources["food"] = float(resources["food"]) - 3.0
				family["carry_type"] = "gold"
				family["carry_amount"] = 4.0
			else:
				family["state"] = "working"
				family["state_time"] = 2.0
				return
		"church":
			approval = clamp(approval + 0.25, 0.0, 100.0)
			church_influence += 1
			family["state"] = "working"
			family["state_time"] = _work_duration("church")
			return
	family["state"] = "to_store"


func _auto_assign_workers(building: Dictionary) -> void:
	if not BUILDING_DEFS.has(String(building["type"])):
		return
	var slots := int(BUILDING_DEFS[building["type"]]["workers"])
	while building["workers"].size() < slots:
		var assigned := false
		for family in families:
			if int(family["job_id"]) == -1:
				_assign_family_to_building(int(family["id"]), int(building["id"]))
				assigned = true
				break
		if not assigned:
			break


func _auto_assign_family(family: Dictionary) -> void:
	for building in buildings:
		if not BUILDING_DEFS.has(String(building["type"])):
			continue
		var slots := int(BUILDING_DEFS[building["type"]]["workers"])
		if building["workers"].size() < slots:
			_assign_family_to_building(int(family["id"]), int(building["id"]))
			return


func _assign_family_to_building(family_id: int, building_id: int) -> void:
	var family := _find_family(family_id)
	var building := _find_building(building_id)
	if family.is_empty() or building.is_empty():
		return
	_unassign_family(family_id)
	family["job_id"] = building_id
	family["state"] = "to_work"
	if not building["workers"].has(family_id):
		building["workers"].append(family_id)


func _unassign_family(family_id: int) -> void:
	var family := _find_family(family_id)
	if family.is_empty():
		return
	var old_job := _find_building(int(family["job_id"]))
	if not old_job.is_empty():
		old_job["workers"].erase(family_id)
	family["job_id"] = -1
	family["state"] = "idle"
	family["state_time"] = 0.3


func _change_selected_workers(delta_workers: int) -> void:
	var building := _find_building(selected_building_id)
	if building.is_empty() or not BUILDING_DEFS.has(String(building["type"])):
		return
	var slots := int(BUILDING_DEFS[building["type"]]["workers"])
	if delta_workers > 0:
		if building["workers"].size() >= slots:
			_add_log("Công trình đã đủ nhân công.")
			return
		for family in families:
			if int(family["job_id"]) == -1:
				_assign_family_to_building(int(family["id"]), int(building["id"]))
				_add_log("%s nhận việc tại %s." % [family["name"], _building_name(building)])
				_update_ui(true)
				return
		_add_log("Không còn gia đình thất nghiệp. Hãy xây thêm nhà hoặc rút người từ nơi khác.")
	else:
		if building["workers"].is_empty():
			return
		var family_id := int(building["workers"][building["workers"].size() - 1])
		var family := _find_family(family_id)
		_unassign_family(family_id)
		_add_log("%s đã rời công việc tại %s." % [family["name"], _building_name(building)])
		_update_ui(true)


func _remove_family(family_id: int) -> void:
	_unassign_family(family_id)
	for i in range(families.size()):
		if int(families[i]["id"]) == family_id:
			families.remove_at(i)
			return


func _show_envoy_event() -> void:
	envoy_done = true
	event_open = true
	event_title.text = "Sứ giả của Gia tộc Alder"
	event_body.text = "Một sứ giả cưỡi ngựa vào làng, mang theo bản sao giấy phong tước đã cháy xém. Hắn tuyên bố vùng đất này vẫn thuộc Gia tộc Alder và yêu cầu nộp 20 vàng thuế bảo hộ.\n\nTrưởng làng thì thầm: “Nếu nộp, họ sẽ coi ta là thần dân. Nếu từ chối, dân sẽ tin ngài hơn, nhưng gia tộc sẽ nhớ món nợ này.”"
	for child in event_buttons.get_children():
		child.queue_free()
	_add_event_button("Nộp 20 vàng — giữ hòa khí", _envoy_pay)
	_add_event_button("Từ chối — làng không có lãnh chúa", _envoy_refuse)
	_add_event_button("Tặng 25 thức ăn — câu giờ", _envoy_food)
	event_panel.visible = true


func _add_event_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(600, 48)
	button.add_theme_font_size_override("font_size", 19)
	button.pressed.connect(callback)
	event_buttons.add_child(button)


func _close_event() -> void:
	event_open = false
	event_panel.visible = false
	_update_ui(true)


func _envoy_pay() -> void:
	if float(resources["gold"]) >= 20.0:
		resources["gold"] = float(resources["gold"]) - 20.0
		relation_old_house += 2
		approval = clamp(approval - 4.0, 0.0, 100.0)
		_add_log("Bạn nộp thuế bảo hộ. Gia tộc Alder tạm hài lòng, dân làng thì không.")
	else:
		relation_old_house -= 1
		_add_log("Kho không đủ vàng. Sứ giả ghi nợ và rời đi với vẻ mặt lạnh lùng.")
	_close_event()


func _envoy_refuse() -> void:
	relation_old_house -= 3
	approval = clamp(approval + 8.0, 0.0, 100.0)
	_add_log("Bạn từ chối nộp thuế. Dân làng reo hò, nhưng Gia tộc Alder sẽ không quên.")
	_close_event()


func _envoy_food() -> void:
	if float(resources["food"]) >= 25.0:
		resources["food"] = float(resources["food"]) - 25.0
		relation_old_house += 1
		_add_log("Sứ giả nhận lương thực và hứa sẽ “báo cáo thiện chí” của làng.")
	else:
		relation_old_house -= 2
		approval = clamp(approval - 3.0, 0.0, 100.0)
		_add_log("Không đủ thức ăn để tặng. Cuộc gặp kết thúc trong căng thẳng.")
	_close_event()


func _resolve_raid() -> void:
	raid_done = true
	var defense := families.size() * (1.7 if militia_active else 0.75)
	if _buildings_of_type("church").size() > 0:
		defense += 2.0
	if defense >= 14.0:
		resources["gold"] = float(resources["gold"]) + 12.0
		approval = clamp(approval + 7.0, 0.0, 100.0)
		_add_log("Dân quân đẩy lui toán cướp và thu được 12 vàng chiến lợi phẩm.")
	else:
		var food_loss := float(resources["food"]) * 0.3
		var gold_loss := float(resources["gold"]) * 0.35
		resources["food"] = float(resources["food"]) - food_loss
		resources["gold"] = float(resources["gold"]) - gold_loss
		approval = clamp(approval - 13.0, 0.0, 100.0)
		_add_log("Toán cướp phá kho, lấy đi %d thức ăn và %d vàng." % [int(food_loss), int(gold_loss)])
		if families.size() > 4:
			var victim: Dictionary = families[families.size() - 1]
			_add_log("%s mất nhà trong vụ cướp và rời làng." % victim["name"])
			_remove_family(int(victim["id"]))
	if militia_active:
		militia_active = false
		for family in families:
			family["state"] = "idle"
			family["state_time"] = 0.2
	_update_ui(true)


func _check_victory() -> void:
	if victory_done:
		return
	if families.size() >= 12 and _buildings_of_type("church").size() > 0:
		victory_done = true
		approval = clamp(approval + 5.0, 0.0, 100.0)
		_add_log("Ngôi làng đã thành hình: 12 gia đình và một nhà thờ. Các thế lực lân cận bắt đầu chú ý.")
		_add_log("Prototype hoàn thành mục tiêu. Bạn có thể chơi tiếp để qua mùa đông.")


func _update_ui(force: bool = false) -> void:
	if resource_label == null:
		return
	resource_label.text = "  Ngày %d · %s    Gỗ %d    Thức ăn %d    Đá %d    Vàng %d    Gia đình %d/%d    Hài lòng %d%%" % [
		day, _season_name(), int(resources["wood"]), int(resources["food"]),
		int(resources["stone"]), int(resources["gold"]), families.size(),
		_buildings_of_type("house").size(), int(approval)
	]
	for type in build_buttons.keys():
		var def: Dictionary = BUILDING_DEFS[type]
		var button: Button = build_buttons[type]
		button.text = "%s — %s" % [def["name"], _cost_text(def["cost"])]
		button.disabled = not _can_afford(def["cost"])
		button.modulate = Color(1.25, 1.1, 0.75) if build_mode == type else Color.WHITE
	build_status_label.text = "Đang đặt: %s\nChuột phải/Esc để hủy." % BUILDING_DEFS[build_mode]["name"] if build_mode != "" else "Chọn công trình rồi bấm lên bản đồ.\nWASD di chuyển, lăn chuột zoom."
	militia_button.text = "Giải ngũ dân quân" if militia_active else "Huy động dân quân"
	speed_label.text = "Tạm dừng" if paused else "Tốc độ x%d" % int(sim_speed)
	objective_label.text = "MỤC TIÊU\n• Gia đình: %d/12 · Nhà thờ: %s\n• Dự trữ: thức ăn %d, gỗ %d\n• Quan hệ Gia tộc Alder: %d" % [
		families.size(), "đã xây" if _buildings_of_type("church").size() > 0 else "chưa xây",
		int(resources["food"]), int(resources["wood"]), relation_old_house
	]
	log_label.text = "NHẬT KÝ\n" + "\n".join(log_messages)

	var selected := _find_building(selected_building_id)
	if selected.is_empty():
		selected_label.text = "CHƯA CHỌN CÔNG TRÌNH\n\nBấm vào một công trình để xem nhân công và vai trò của nó.\n\nMẹo: xây nhà trước, sau đó cân bằng ruộng và trại gỗ. Chợ biến thức ăn thừa thành vàng."
	else:
		var desc := "Kho trung tâm. Dân mang tài nguyên về đây."
		var slots := 0
		if BUILDING_DEFS.has(String(selected["type"])):
			desc = BUILDING_DEFS[selected["type"]]["desc"]
			slots = int(BUILDING_DEFS[selected["type"]]["workers"])
		var worker_names: Array[String] = []
		for family_id in selected["workers"]:
			var family := _find_family(int(family_id))
			if not family.is_empty():
				worker_names.append(String(family["name"]))
		selected_label.text = "%s\n\n%s\n\nNhân công: %d/%d\n%s" % [
			_building_name(selected), desc, selected["workers"].size(), slots,
			", ".join(worker_names) if worker_names.size() > 0 else "Chưa có gia đình làm việc."
		]


func _add_log(message: String) -> void:
	log_messages.append(message)
	while log_messages.size() > 4:
		log_messages.remove_at(0)
	if log_label != null:
		log_label.text = "NHẬT KÝ\n" + "\n".join(log_messages)


func _find_building(id: int) -> Dictionary:
	for building in buildings:
		if int(building["id"]) == id:
			return building
	return {}


func _find_family(id: int) -> Dictionary:
	for family in families:
		if int(family["id"]) == id:
			return family
	return {}


func _buildings_of_type(type: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for building in buildings:
		if String(building["type"]) == type:
			result.append(building)
	return result


func _building_at(pos: Vector2) -> Dictionary:
	for i in range(buildings.size() - 1, -1, -1):
		var building := buildings[i]
		if Rect2(building["pos"], building["size"]).has_point(pos):
			return building
	return {}


func _building_center(building: Dictionary) -> Vector2:
	return building["pos"] + building["size"] * 0.5


func _storehouse_center() -> Vector2:
	var stores := _buildings_of_type("storehouse")
	return _building_center(stores[0]) if stores.size() > 0 else Vector2(1200, 800)


func _building_name(building: Dictionary) -> String:
	if String(building["type"]) == "storehouse":
		return "Kho trung tâm"
	return String(BUILDING_DEFS[building["type"]]["name"])


func _draw() -> void:
	_draw_terrain()
	_draw_roads()
	for building in buildings:
		_draw_building(building)
	for family in families:
		_draw_family(family)
	if build_mode != "" and not event_open:
		_draw_ghost()
	var selected := _find_building(selected_building_id)
	if not selected.is_empty():
		draw_rect(Rect2(selected["pos"], selected["size"]).grow(5), Color(1, 0.85, 0.3), false, 4)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), Color(0.16, 0.12, 0.07), false, 8)


func _draw_terrain() -> void:
	var ground := Color(0.36, 0.48, 0.25)
	if _season_index() == 3:
		ground = Color(0.72, 0.76, 0.72)
	elif _season_index() == 2:
		ground = Color(0.48, 0.45, 0.23)
	draw_rect(Rect2(Vector2.ZERO, MAP_SIZE), ground)
	for p in grass_patches:
		draw_circle(p, 34, Color(1, 1, 1, 0.035))
	draw_rect(Rect2(760, 980, 980, 470), Color(0.55, 0.48, 0.22, 0.45))
	var river := PackedVector2Array([
		Vector2(2070, 0), Vector2(2240, 0), Vector2(2180, 420), Vector2(2280, 820),
		Vector2(2160, 1220), Vector2(2240, 1600), Vector2(2050, 1600),
		Vector2(1990, 1180), Vector2(2070, 800), Vector2(1980, 420)
	])
	draw_colored_polygon(river, Color(0.18, 0.42, 0.58))
	for rock in rocks:
		draw_circle(rock, rng.randf_range(8, 18), Color(0.42, 0.43, 0.42))
	for tree in trees:
		draw_rect(Rect2(tree + Vector2(-3, 8), Vector2(6, 18)), Color(0.32, 0.20, 0.11))
		draw_circle(tree, 20, Color(0.13, 0.32, 0.16))
		draw_circle(tree + Vector2(-9, 7), 14, Color(0.17, 0.40, 0.19))
	_draw_map_label("RỪNG PHÍA TÂY", Vector2(210, 120))
	_draw_map_label("ĐỒNG MÀU MỠ", Vector2(1050, 1450))
	_draw_map_label("SÔNG LẶNG", Vector2(2070, 760))


func _draw_map_label(text: String, pos: Vector2) -> void:
	draw_string(ui_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 1, 0.38))


func _draw_roads() -> void:
	for cell in roads:
		var pos := Vector2(cell.x * GRID, cell.y * GRID)
		draw_rect(Rect2(pos, Vector2(GRID, GRID)), Color(0.55, 0.43, 0.28))
		draw_rect(Rect2(pos + Vector2(3, 13), Vector2(26, 6)), Color(0.65, 0.52, 0.34))


func _draw_building(building: Dictionary) -> void:
	var pos: Vector2 = building["pos"]
	var size: Vector2 = building["size"]
	var type := String(building["type"])
	draw_rect(Rect2(pos + Vector2(7, 9), size), Color(0, 0, 0, 0.22))
	match type:
		"farm":
			draw_rect(Rect2(pos, size), Color(0.62, 0.49, 0.20))
			for i in range(6):
				var y := pos.y + 12 + i * 14
				draw_line(Vector2(pos.x + 8, y), Vector2(pos.x + size.x - 8, y), Color(0.78, 0.62, 0.22), 5)
			_draw_house_shape(pos + Vector2(size.x - 48, 4), Vector2(42, 38), Color(0.55, 0.32, 0.18))
		"lumber":
			draw_rect(Rect2(pos, size), Color(0.45, 0.34, 0.20))
			_draw_house_shape(pos + Vector2(8, 6), Vector2(52, 48), Color(0.42, 0.25, 0.14))
			for i in range(4):
				draw_circle(pos + Vector2(72, 18 + i * 12), 8, Color(0.62, 0.42, 0.22))
		"quarry":
			draw_rect(Rect2(pos, size), Color(0.38, 0.39, 0.38))
			for i in range(7):
				draw_circle(pos + Vector2(18 + (i % 3) * 28, 20 + int(i / 3) * 24), 13, Color(0.55, 0.56, 0.54))
		"market":
			draw_rect(Rect2(pos, size), Color(0.58, 0.47, 0.30))
			for i in range(3):
				var stall_pos := pos + Vector2(10 + i * 40, 24)
				draw_rect(Rect2(stall_pos, Vector2(34, 38)), Color(0.76, 0.64, 0.42))
				draw_colored_polygon(PackedVector2Array([
					stall_pos + Vector2(-3, 0), stall_pos + Vector2(17, -18), stall_pos + Vector2(37, 0)
				]), Color(0.62, 0.25, 0.20) if i % 2 == 0 else Color(0.25, 0.42, 0.55))
		"church":
			_draw_house_shape(pos + Vector2(10, 28), Vector2(size.x - 20, size.y - 28), Color(0.48, 0.45, 0.42))
			draw_rect(Rect2(pos + Vector2(size.x * 0.5 - 11, 8), Vector2(22, 48)), Color(0.58, 0.55, 0.50))
			draw_line(pos + Vector2(size.x * 0.5, -12), pos + Vector2(size.x * 0.5, 12), Color(0.9, 0.78, 0.35), 5)
			draw_line(pos + Vector2(size.x * 0.5 - 10, 0), pos + Vector2(size.x * 0.5 + 10, 0), Color(0.9, 0.78, 0.35), 5)
		"storehouse":
			_draw_house_shape(pos, size, Color(0.50, 0.30, 0.16))
			draw_rect(Rect2(pos + Vector2(18, size.y - 34), Vector2(28, 28)), Color(0.68, 0.50, 0.28))
			draw_rect(Rect2(pos + Vector2(size.x - 46, size.y - 34), Vector2(28, 28)), Color(0.68, 0.50, 0.28))
		_:
			_draw_house_shape(pos, size, Color(0.62, 0.34, 0.20))
	var label := _building_name(building)
	draw_string(ui_font, pos + Vector2(4, -7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.92))
	for i in range(building["workers"].size()):
		draw_circle(pos + Vector2(12 + i * 15, size.y - 10), 5, Color(1, 0.85, 0.35))


func _draw_house_shape(pos: Vector2, size: Vector2, roof_color: Color) -> void:
	draw_rect(Rect2(pos + Vector2(5, size.y * 0.38), Vector2(size.x - 10, size.y * 0.62)), Color(0.78, 0.67, 0.49))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(0, size.y * 0.45),
		pos + Vector2(size.x * 0.5, 0),
		pos + Vector2(size.x, size.y * 0.45)
	]), roof_color)
	draw_rect(Rect2(pos + Vector2(size.x * 0.5 - 7, size.y - 24), Vector2(14, 24)), Color(0.30, 0.19, 0.11))


func _draw_family(family: Dictionary) -> void:
	var pos: Vector2 = family["pos"]
	draw_circle(pos + Vector2(3, 5), 10, Color(0, 0, 0, 0.25))
	draw_circle(pos, 10, family["color"])
	draw_circle(pos + Vector2(0, -11), 6, Color(0.92, 0.72, 0.55))
	if String(family["carry_type"]) != "":
		var carry_colors := {"wood": Color(0.55, 0.34, 0.16), "food": Color(0.95, 0.75, 0.25), "stone": Color(0.65, 0.65, 0.65), "gold": Color(1, 0.82, 0.2)}
		draw_circle(pos + Vector2(13, -4), 6, carry_colors[family["carry_type"]])
	if militia_active and int(family["job_id"]) != -1:
		draw_line(pos + Vector2(8, 8), pos + Vector2(18, -22), Color(0.85, 0.85, 0.85), 3)


func _draw_ghost() -> void:
	var def: Dictionary = BUILDING_DEFS[build_mode]
	var size: Vector2 = def["size"]
	var pos := Vector2(floor(hover_world.x / GRID) * GRID, floor(hover_world.y / GRID) * GRID)
	var valid := _can_afford(def["cost"])
	if build_mode != "road":
		valid = valid and _placement_valid(build_mode, pos)
	var color := Color(0.35, 1, 0.45, 0.35) if valid else Color(1, 0.25, 0.2, 0.35)
	draw_rect(Rect2(pos, size), color)
	draw_rect(Rect2(pos, size), Color(color.r, color.g, color.b, 0.95), false, 3)

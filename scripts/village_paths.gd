extends RefCounted
## Shared walking surface for the village meshes. Simulation trips keep their own positions.

const CELL := 0.18
const SPACE := 0.31
const SLOT_SPACE := 0.36
const VISITOR_SPACE := 0.43
const MAX_PACE := 2.50
const PATROL_PACE := 1.35
const Harvest := preload("res://scripts/harvest_presentation.gd")
const Settler := preload("res://scripts/settler_presentation.gd")

class Leg:
	var revision := -1
	var goal := Vector3.INF
	var center := Vector3.ZERO
	var mode: StringName
	var slot := Vector3.INF
	var points := PackedVector3Array()
	var remaining := PackedFloat32Array()
	var next := 0
	var walking := false

var _grid := AStarGrid2D.new()
var _layout_blocks: Array[Vector2i] = []
var _tiles: Dictionary
var _buildings: Array[Dictionary]
var _families: Array[Dictionary]
var _hex_pos: Callable
var _pos_to_hex: Callable
var _dirty := true
var _revision := 0
var _visitors := PackedVector3Array([Vector3.INF, Vector3.INF])
var _visitor_ahead := PackedVector3Array([Vector3.INF, Vector3.INF])


func _init(tiles: Dictionary, buildings: Array[Dictionary], families: Array[Dictionary],
		hex_pos: Callable, pos_to_hex: Callable) -> void:
	_tiles = tiles
	_buildings = buildings
	_families = families
	_hex_pos = hex_pos
	_pos_to_hex = pos_to_hex


func invalidate() -> void:
	_dirty = true


func observe_visitors(mayor: Node3D, carrier: Node3D, delta: float) -> void:
	_observe_visitor(0, mayor, delta)
	_observe_visitor(1, carrier, delta)


func _observe_visitor(index: int, node: Node3D, delta: float) -> void:
	var last := _visitors[index]
	var pos := _flat(node.position) if is_instance_valid(node) and node.visible else Vector3.INF
	var advance := pos - last if pos != Vector3.INF and last != Vector3.INF else Vector3.ZERO
	_visitors[index] = pos
	_visitor_ahead[index] = pos
	if advance.length_squared() < 0.09 and delta > 0.0:
		_visitor_ahead[index] += advance * minf(0.24 / delta, 8.0)


func prepare() -> void:
	if not _dirty:
		return
	if _grid.region.size == Vector2i.ZERO:
		_build_terrain()
	for cell in _layout_blocks:
		_grid.set_point_solid(cell, false)
	_layout_blocks.clear()
	for building in _buildings:
		var model: Node3D = building["node"]
		var radius := 0.68
		if building["type"] in ["storehouse", "granary", "farm", "church", "quarry"]:
			radius = 0.76
		_block(model.position, radius)
	for tile in _tiles.values():
		var decor: Node3D = tile["decor"]
		if decor == null:
			continue
		match String(tile["terrain"]):
			"forest":
				for tree in decor.get_children():
					_block(decor.position + tree.position, 0.17 + tree.scale.x * 0.16)
			"mountain":
				_block(decor.position, 0.88)
			_:
				_block(decor.position, 0.34)
	# Households use other sides of the granary while the harvest carrier loads at its door.
	_block(Vector3(sin(Harvest.GRANARY_YAW), 0, cos(Harvest.GRANARY_YAW)) * 1.00, 0.37)
	_dirty = false
	_revision += 1


func _build_terrain() -> void:
	var bounds := Rect2i()
	for key in _tiles:
		bounds = bounds.expand(_cell(_hex_pos.call(key)))
	# Include the migrant's spawn beyond the last row so it can find the nearest dry ground.
	_grid.region = bounds.grow(ceili(2.0 / CELL) + 2)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(_grid.region.position.x, _grid.region.end.x):
		for z in range(_grid.region.position.y, _grid.region.end.y):
			var cell := Vector2i(x, z)
			var tile: Dictionary = _tiles.get(_pos_to_hex.call(_point(cell)), {})
			if tile.is_empty() or tile["terrain"] == "water":
				_grid.set_point_solid(cell)


func _block(pos: Vector3, radius: float) -> void:
	var cells := Rect2i(_cell(pos), Vector2i.ONE).grow(ceili(radius / CELL)).intersection(_grid.region)
	for x in range(cells.position.x, cells.end.x):
		for z in range(cells.position.y, cells.end.y):
			var cell := Vector2i(x, z)
			if not _grid.is_point_solid(cell) and _point(cell).distance_squared_to(pos) < radius * radius:
				_grid.set_point_solid(cell)
				_layout_blocks.append(cell)


func place_patrol(node: Settler, goal: Vector3) -> void:
	prepare()
	var start := _nearest_free(goal)
	node.visible = start != Vector3.INF
	if node.visible:
		node.position = start
	node.settle()


func move_patrol(node: Settler, leg: Leg, goal: Vector3, delta: float) -> void:
	prepare()
	var pos := _flat(node.position)
	var budget := PATROL_PACE * delta
	if leg.goal != goal or leg.revision != _revision:
		leg.goal = goal
		leg.revision = _revision
		leg.next = 0
		leg.points.clear()
		var start := _nearest_free(pos)
		var target := _nearest_free(goal)
		if start != Vector3.INF and target != Vector3.INF:
			if not node.visible or not _walkable(_cell(pos)):
				pos = start
				node.position = start
				node.show()
			var route := _grid.get_point_path(_cell(start), _cell(target))
			leg.points = _shorten(pos, route)
	elif leg.next < leg.points.size():
		var to := leg.points[leg.next] - pos
		var heading := to.normalized()
		var neighbor: Variant = _traffic(node, pos, pos + heading * minf(0.55, to.length()))
		# Follow traffic in a narrow lane. Standing households can still make
		# way through the visitor logic in their own routes.
		if neighbor != null and neighbor["walking_leg"].walking:
			budget = _pass_or_queue(neighbor, pos, heading, budget, budget)
	var walked := 0.0
	while budget > 0.0 and leg.next < leg.points.size():
		var point := leg.points[leg.next]
		var next := pos.move_toward(point, budget)
		var step := pos.distance_to(next)
		walked += step
		budget -= step
		pos = next
		if next == point:
			leg.next += 1
		else:
			break
	if walked > 0.0:
		node.follow_ground(pos, walked, delta)
	else:
		node.settle()


func place(family: Dictionary, goal: Vector3, center: Vector3, mode: StringName) -> void:
	var node: Settler = family["node"]
	var leg: Leg = family["walking_leg"]
	var pick := Vector3.INF
	for slot in _slots(goal, center, mode, int(family["id"])):
		if _slot_available(slot, leg):
			pick = slot
			break
	if pick == Vector3.INF:
		pick = _nearest_free(goal)
	if pick != Vector3.INF:
		node.position = pick
		node.show()
	leg.slot = pick
	leg.center = center
	leg.mode = mode
	node.clear_work()
	node.settle()


func move(family: Dictionary, goal: Vector3, center: Vector3, mode: StringName,
		fraction: float, delta: float) -> void:
	var node: Settler = family["node"]
	var leg: Leg = family["walking_leg"]
	if leg.goal != goal or leg.mode != mode or leg.revision != _revision:
		_plan(leg, _flat(node.position), goal, center, mode, int(family["id"]))
	_follow(node, leg, fraction, delta)


func coast(family: Dictionary, delta: float) -> void:
	var node: Settler = family["node"]
	var leg: Leg = family["walking_leg"]
	if leg.goal != Vector3.INF:
		move(family, leg.goal, leg.center, leg.mode, 1.0, delta)
	elif not _walkable(_cell(node.position)):
		move(family, _flat(node.position), _flat(node.position), &"", 1.0, delta)
	else:
		_wait(node, leg, delta)


func _plan(leg: Leg, from: Vector3, goal: Vector3, center: Vector3, mode: StringName, id: int) -> void:
	var new_trip := leg.goal != Vector3.INF and (leg.goal != goal or leg.mode != mode)
	leg.revision = _revision
	leg.goal = goal
	leg.center = center
	leg.mode = mode
	leg.next = 0
	leg.points.clear()
	leg.remaining.clear()
	var start := _nearest_free(from)
	if start == Vector3.INF:
		return
	var slots := _slots(goal, center, mode, id)
	var route := _choose_route(start, center, slots, leg, new_trip)
	if route.is_empty():
		return
	leg.slot = Vector3(route[-1].x, 0, route[-1].y)
	leg.points = _shorten(from, route)
	leg.remaining.resize(leg.points.size())
	for i in range(leg.points.size() - 2, -1, -1):
		leg.remaining[i] = leg.remaining[i + 1] + leg.points[i].distance_to(leg.points[i + 1])


func _choose_route(start: Vector3, center: Vector3, slots: PackedVector3Array, leg: Leg, new_trip: bool) -> PackedVector2Array:
	if slots.is_empty():
		return PackedVector2Array()
	# Only slots within clearance of this set of candidates can affect their scores.
	var bounds := AABB(slots[0], Vector3.ZERO)
	for slot in slots:
		bounds = bounds.expand(slot)
	bounds = bounds.grow(SLOT_SPACE + 0.0001)
	var reservations := PackedVector3Array()
	for family in _families:
		var other: Leg = family["walking_leg"]
		if other != leg and other.slot.is_finite() and bounds.has_point(other.slot):
			reservations.append(other.slot)
	var scores: Array[float] = []
	var order: Array[int] = []
	for i in slots.size():
		var slot := slots[i]
		var reserved := 0.0
		for occupied_slot in reservations:
			if slot.distance_squared_to(occupied_slot) < SLOT_SPACE * SLOT_SPACE:
				reserved = 5.0
				break
		var distance := start.distance_to(slot)
		var same_place := 1.0 if new_trip and distance < 0.40 else 0.0
		var visitor := 2.0 if _visiting(slot) else 0.0
		# Prefer the approach side, with a small penalty for standing far from the building.
		scores.append(distance + center.distance_to(slot) * 1.1 + float(i) * 0.024 + reserved + same_place + visitor)
		order.append(i)
	order.sort_custom(func(a: int, b: int): return scores[a] < scores[b])
	var best := INF
	var chosen := PackedVector2Array()
	for i in order:
		# No route can beat the straight-line distance already included in its score.
		if scores[i] >= best:
			break
		var slot := slots[i]
		var route := _grid.get_point_path(_cell(start), _cell(slot))
		if route.is_empty():
			continue
		var weight := 0.0
		for j in range(1, route.size()):
			weight += route[j - 1].distance_to(route[j])
		var score := scores[i] + maxf(0.0, weight - start.distance_to(slot))
		if score < best:
			best = score
			chosen = route
	return chosen


func _slots(goal: Vector3, center: Vector3, mode: StringName, id: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	var radius := 0.86
	var offset := goal - center
	var bearing := atan2(offset.z, offset.x)
	match mode:
		&"to_store":
			bearing = TAU * fposmod(float(id) * 0.381966, 1.0)
			radius = 0.96
		&"to_muster":
			radius = 1.30
		&"to_work":
			bearing += float(posmod(id, 3) - 1) * 0.45
		&"":
			var near := _nearest_free(goal)
			if near != Vector3.INF:
				points.append(near)
			radius = 0.35
	for ring in 3:
		for i in 16:
			var turn := ((i + 1) >> 1) * (-1 if i % 2 == 0 else 1)
			var angle := bearing + float(turn) * TAU / 16.0
			var slot := _cell(center + Vector3(cos(angle), 0, sin(angle)) * (radius + ring * 0.25))
			if _walkable(slot):
				var p := _point(slot)
				if not points.has(p):
					points.append(p)
	return points


func _slot_available(point: Vector3, leg: Leg) -> bool:
	for family in _families:
		var other: Leg = family["walking_leg"]
		if other != leg and point.distance_squared_to(other.slot) < SLOT_SPACE * SLOT_SPACE:
			return false
	return true


func _nearest_free(point: Vector3) -> Vector3:
	var center := _cell(point)
	if _walkable(center):
		return _point(center)
	var closest := Vector3.INF
	var best := INF
	# Scan toward the nearest land, including the gap beyond the board's edge.
	for ring in range(1, ceili(4.0 / CELL) + 1):
		for x in range(-ring, ring + 1):
			for z in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var cell := center + Vector2i(x, z)
				if _walkable(cell):
					var p := _point(cell)
					var distance := p.distance_squared_to(point)
					if distance < best:
						best = distance
						closest = p
		if best <= pow((float(ring) + 0.5) * CELL, 2.0):
			break
	return closest


func _shorten(from: Vector3, path: PackedVector2Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	var i := 0
	while i < path.size():
		# Limit lookahead and keep only shortcuts with clearance at every cell boundary.
		var next := mini(i + 9, path.size() - 1)
		while next > i and not _clear_segment(from, Vector3(path[next].x, 0, path[next].y)):
			next -= 1
		from = Vector3(path[next].x, 0, path[next].y)
		points.append(from)
		i = next + 1
	return points


func _follow(node: Settler, leg: Leg, fraction: float, delta: float) -> void:
	var pos := _flat(node.position)
	while leg.next < leg.points.size() and pos.distance_squared_to(leg.points[leg.next]) <= 0.000001:
		leg.next += 1
	if leg.next >= leg.points.size():
		_wait(node, leg, delta)
		return
	var to := leg.points[leg.next]
	var budget := minf(MAX_PACE * delta, (pos.distance_to(to) + leg.remaining[leg.next]) * fraction)
	var walked := 0.0
	while budget > 0.0001 and leg.next < leg.points.size():
		to = leg.points[leg.next]
		var distance := pos.distance_to(to)
		if distance <= 0.001:
			leg.next += 1
			continue
		var step := minf(budget, distance)
		var heading := (to - pos) / distance
		var next := pos + heading * step
		var probe := pos + heading * minf(distance, 0.52)
		var visitor := _visitor_on_track(pos, probe)
		var neighbor: Variant = _traffic(node, pos, probe, true)
		if visitor != Vector3.INF or neighbor != null:
			var alternate := pos
			if visitor != Vector3.INF or (_flat(neighbor["node"].position) - pos).dot(heading) > 0.0:
				alternate = _sidestep(node, pos, to, heading, step)
			if alternate != pos:
				walked += pos.distance_to(alternate)
				pos = alternate
				break
			var limit := minf(distance, MAX_PACE * delta - walked)
			if neighbor != null:
				step = _pass_or_queue(neighbor, pos, heading, step, limit)
			elif visitor != Vector3.INF:
				step = _pass_step(pos, heading, step, limit, visitor, VISITOR_SPACE)
			if step <= 0.0001:
				break
			next = pos + heading * step
		# Sidesteps keep a clear segment to the waypoint so a narrow passage can
		# still be traversed when there is no room for two people side by side.
		pos = next
		walked += step
		budget -= step
		if step >= distance:
			leg.next += 1
	leg.walking = walked > 0.0
	if leg.walking:
		node.follow_ground(pos, walked, delta)
	else:
		node.settle()


func _sidestep(node: Settler, pos: Vector3, target: Vector3, heading: Vector3, step: float) -> Vector3:
	for angle in [0.85, -0.85, 1.24, -1.24]:
		var lateral := heading.rotated(Vector3.UP, angle)
		var next := pos + lateral * step
		var advances := next.distance_squared_to(target) < pos.distance_squared_to(target)
		var probe := pos + lateral * maxf(step, 0.16)
		if advances and _visitor_on_track(pos, probe) == Vector3.INF and _traffic(node, pos, probe) == null and _clear_segment(pos, next) and _clear_segment(next, target):
			return next
	return pos


func _wait(node: Settler, leg: Leg, delta: float) -> void:
	leg.walking = false
	var pos := _flat(node.position)
	for i in _visitors.size():
		var guest := _visitor_ahead[i]
		if guest == Vector3.INF or leg.slot == Vector3.INF or pos.distance_squared_to(guest) >= VISITOR_SPACE * VISITOR_SPACE:
			continue
		var away := (pos - guest).normalized()
		if away == Vector3.ZERO:
			away = Vector3.RIGHT
		for turn in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var direction := away.rotated(Vector3.UP, turn)
			var offset := pos - leg.slot
			var along := offset.dot(direction)
			var room := sqrt(maxf(0.0, along * along + 0.25 - offset.length_squared())) - along
			var step := minf(MAX_PACE * delta, room)
			var next := pos + direction * step
			if step > 0.0001 and _clear_segment(pos, next) and _traffic(node, pos, next) == null:
				node.follow_ground(next, step, delta)
				return
	node.settle()


func _visiting(point: Vector3) -> bool:
	for i in _visitors.size():
		if point.distance_squared_to(_visitors[i]) < VISITOR_SPACE * VISITOR_SPACE:
			return true
		if point.distance_squared_to(_visitor_ahead[i]) < VISITOR_SPACE * VISITOR_SPACE:
			return true
	return false


func _visitor_on_track(from: Vector3, to: Vector3) -> Vector3:
	var track := to - from
	var length := track.length_squared()
	if length <= 0.0:
		return Vector3.INF
	var reach := sqrt(length) + VISITOR_SPACE
	var bound := reach * reach
	for i in _visitors.size():
		var visitor := _visitors[i]
		if visitor == Vector3.INF:
			continue
		if from.distance_squared_to(visitor) <= bound and _crowds_track(visitor, from, track, length, VISITOR_SPACE):
			return visitor
		var ahead := _visitor_ahead[i]
		if from.distance_squared_to(ahead) <= bound and _crowds_track(ahead, from, track, length, VISITOR_SPACE):
			return ahead
	return Vector3.INF


func _crowds_track(point: Vector3, from: Vector3, track: Vector3, length: float, radius: float) -> bool:
	var offset := point - from
	var along := clampf(track.dot(offset) / length, 0.0, 1.0)
	var gap := (track * along - offset).length_squared()
	return gap < radius * radius and gap < offset.length_squared()


func _pass_or_queue(family: Dictionary, from: Vector3, heading: Vector3, step: float, limit: float) -> float:
	var leg: Leg = family["walking_leg"]
	var other: Vector3 = _flat(family["node"].position)
	if leg.next >= leg.points.size():
		return _pass_step(from, heading, step, limit, other, SPACE)
	var separation := other - from
	var front := separation.dot(heading)
	var heading_other := (leg.points[leg.next] - other).normalized()
	if front <= 0.0:
		if heading.dot(heading_other) < 0.58:
			return _pass_step(from, heading, step, limit, other, SPACE)
		return step
	# Keep room behind a walker and let crossing traffic clear the intersection.
	# Head-on traffic keeps moving when the passage is too narrow for a sidestep.
	var other_nearest := separation + heading_other * maxf(0.0, -separation.dot(heading_other))
	if heading.dot(heading_other) < 0.58 and (not leg.walking or other_nearest.length_squared() < SPACE * SPACE):
		return _pass_step(from, heading, step, limit, other, SPACE)
	var sideways := (separation - front * heading).length_squared()
	return clampf(front - sqrt(maxf(0.0, SPACE * SPACE - sideways)), 0.0, step)


func _pass_step(from: Vector3, heading: Vector3, step: float, limit: float, other: Vector3, radius: float) -> float:
	# If the next step enters an occupied passage, spend the leftover stride
	# budget only until we leave the neighbor's personal space.
	var offset := other - from
	var front := offset.dot(heading)
	var reach := radius * radius - (offset - front * heading).length_squared()
	if reach <= 0.0:
		return step
	var half_width := sqrt(reach)
	var exit := front + half_width
	if exit <= 0.0 or front - half_width >= step:
		return step
	return maxf(step, minf(exit, limit))


func _traffic(node: Settler, from: Vector3, to: Vector3, include_touching := false) -> Variant:
	var track := to - from
	var length := track.length_squared()
	if length <= 0.0:
		return null
	# A household beyond the track length plus its clearance cannot crowd it.
	var reach := sqrt(length) + SPACE
	var bound := reach * reach
	var touching: Variant = null
	for family in _families:
		var other: Settler = family["node"]
		if other == node:
			continue
		var nearby := other.position
		nearby.y = 0.0
		var gap := from.distance_squared_to(nearby)
		if gap > bound or not other.visible:
			continue
		if _crowds_track(nearby, from, track, length, SPACE):
			return family
		if include_touching and touching == null and gap < SPACE * SPACE:
			touching = family
	return touching


func _clear_segment(from: Vector3, to: Vector3) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / (CELL * 0.42)))
	var previous := _cell(from)
	if not _walkable(previous):
		return false
	for i in range(1, steps + 1):
		var cell := _cell(from.lerp(to, float(i) / steps))
		if cell == previous:
			continue
		if not _walkable(cell):
			return false
		if cell.x != previous.x and cell.y != previous.y:
			if not _walkable(Vector2i(cell.x, previous.y)) or not _walkable(Vector2i(previous.x, cell.y)):
				return false
		previous = cell
	return true


func _walkable(cell: Vector2i) -> bool:
	return _grid.region.has_point(cell) and not _grid.is_point_solid(cell)


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))


func _point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL, 0, cell.y * CELL)


func _flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0, point.z)

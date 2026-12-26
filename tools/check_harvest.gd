extends SceneTree
## Exercise the actual farm tick and presentation without a renderer or simulated income.

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game._appoint_mayor("marta", true)
	var farm: Dictionary = game._buildings_of_type("farm")[0]
	var stalks: MeshInstance3D = farm.node.find_child("Ripe rice", true, false)
	var pile: MultiMeshInstance3D = farm.node.find_child("StoredGrain", true, false)
	_check(not stalks.visible and pile.multimesh.visible_instance_count == 0, "Fallow field")
	game._update_farms()
	_check(stalks.visible and stalks.scale.y < 0.5, "Spring shoots")
	game.day = 14
	farm.crop_growth = 0.95
	game._update_farms()
	_check(stalks.visible and stalks.scale.y > 0.95, "Mature crop")
	game._handle_left_click(farm.key)
	_check(game.selected_building_id == farm.id and game._farm_reason(farm).contains("chín"), "Select ripe field")
	game.day = 15
	game.resources.wood += game._storage_capacity() - game._storage_used()
	game._update_farms()
	game._process(0.01)
	_check(not stalks.visible and pile.multimesh.visible_instance_count > 0, "Grain stays on the field")
	_check(game._farm_haul_block(farm).contains("Kho đầy"), "Explain why hauling stopped")
	_check(game.world_root.get_node_or_null("HarvestCarrier") == null, "No delivery to a full storehouse")
	game.day += 1
	var before: float = game.resources.grain
	var stock: float = farm.stock.grain
	game.resources.wood -= 2.0
	game._update_farms()
	game._process(0.01)
	_check(is_equal_approx(game.resources.grain, before + 2.0), "Deposit only what fits")
	_check(is_equal_approx(farm.stock.grain, stock - 2.0), "Partial farm debit")
	var actor: Node3D = game.world_root.get_node("HarvestCarrier")
	var load_node: Node3D = actor.find_child("carrier_rice", true, false)
	var player: AnimationPlayer = actor.find_child("AnimationPlayer", true, false)
	_check(actor.visible and load_node.visible and player.current_animation == "Walk_Loaded", "Loaded departure")
	var start := actor.position
	game.paused = true
	game._process(1.0)
	game.paused = false
	game.event_open = true
	game._process(1.0)
	game.event_open = false
	_check(actor.position == start, "Pause and events freeze the carrier")
	var empty_leg := false
	var unloaded_at_door := false
	game._set_speed(4.0)
	for i in 255:
		game._process(1.0 / 60.0)
		if actor.visible and not load_node.visible:
			if not empty_leg:
				unloaded_at_door = actor.position.distance_to(game._storehouse_pos()) < 1.0
			empty_leg = player.current_animation == "Walk_Empty"
		if not actor.visible:
			break
	_check(unloaded_at_door, "The load stays in the basket until the storehouse door")
	_check(empty_leg and not actor.visible and actor.position.distance_to(start) < 0.02, "Empty return to the field")
	_check(is_equal_approx(game.resources.grain, before + 2.0), "Animation never redeposits grain")
	game.day += 1
	game.resources.wood -= 5.0
	farm.stock.grain = 0.1
	game._update_farms()
	game._process(0.01)
	_check(pile.multimesh.visible_instance_count == 0, "No bundles after the last load")
	_check(actor.visible and load_node.visible and actor == game.world_root.get_node("HarvestCarrier"),
		"Reuse the carrier on the next delivery")
	_check(load_node.scale.x > 0.9, "The next delivery restores a full-sized load after unloading")
	game.day += 1
	game.resources.wood += game._storage_capacity() - game._storage_used()
	farm.stock.grain = 6.0
	game._update_farms()
	game._process(0.01)
	_check(not actor.visible and pile.multimesh.visible_instance_count == 1, "Full storage cancels yesterday's trip")
	game.day += 1
	game.resources.wood -= 12.0
	for field in game._buildings_of_type("farm"):
		field.workers.clear()
	game._update_farms()
	game._process(0.01)
	_check(not actor.visible and farm.stock.grain == 6.0 and game._farm_reason(farm).contains("Thiếu người"),
		"Grain stays put when the field has no workers")
	# Use the most distant legal plot to exercise both legs within one simulated day.
	var edge := Vector2i.ZERO
	for key in game.tiles:
		if game._placement_error("farm", key).is_empty() and game._hex_pos(key).length() > game._hex_pos(edge).length():
			edge = key
	var far_farm: Dictionary = game._add_building("farm", edge, true)
	far_farm.workers.append(game.families[0].id)
	far_farm.stock.grain = 5.0
	game.day += 1
	game.day_timer = 0.0
	game._update_farms()
	game._process(0.01)
	start = actor.position
	_check(actor.visible and load_node.visible and start.distance_to(far_farm.node.position) < 1.0, "Remote pickup")
	for i in 269:
		game._process(1.0 / 60.0)
		if not actor.visible:
			break
	_check(not actor.visible and actor.position.distance_to(start) < 0.05 and game.day == 20,
		"Remote round trip fits within one day")
	# The straight line from this plot to the granary crosses the mountain below it.
	var hill: Node3D = game.tiles[Vector2i(4, -4)].decor
	var hillside: Dictionary = game._add_building("farm", Vector2i(5, -5), true)
	hillside.workers.append(game.families[0].id)
	hillside.stock.grain = 1.0
	game.resources.wood -= 2.0
	game.day += 1
	game.day_timer = 0.0
	game._update_farms()
	game._process(0.01)
	_check(actor.visible and actor.position.distance_to(hillside.node.position) < 1.0, "Hillside pickup")
	var clearance := INF
	for i in 269:
		game._process(1.0 / 60.0)
		clearance = minf(clearance, actor.position.distance_to(hill.position))
		if not actor.visible:
			break
	_check(clearance > 0.77 and not actor.visible, "Take the lane around the mountain")
	game._set_build_mode("farm")
	_check(game.ghost != null and game.ghost.scale == farm.node.scale, "Placement matches the built field")
	_check(not game.ghost.find_child("Ripe rice", true, false).visible, "Placement uses bare soil")
	game._set_build_mode("granary")
	var store: Node3D = game._buildings_of_type("storehouse")[0].node
	_check(game.ghost.scale == store.scale and is_equal_approx(game.ghost.rotation.y, store.rotation.y),
		"Granary placement matches the built model")
	game._set_build_mode("")
	var forest := Vector2i(-3, 0)
	var timber: float = game.tiles[forest].forest_stock
	_check(game._placement_error("tower", forest).is_empty(), "Tower site in a working forest")
	game._add_building("tower", forest, true)
	var trees: Node3D = game.tiles[forest].decor
	_check(game.tiles[forest].forest_stock == timber and trees != null and not trees.is_queued_for_deletion()
		and trees.get_child_count() > 0 and trees.get_child(0).position.length() > 0.7,
		"Forest towers preserve the resource and move its trees to the edge")
	if failures == 0:
		print("HARVEST_PRESENTATION_OK")
	quit(1 if failures else 0)

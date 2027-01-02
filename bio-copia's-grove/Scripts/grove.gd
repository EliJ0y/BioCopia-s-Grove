extends Node2D

@onready var coin_amount: Label = $"Control/Coins/Coin Amount"
@onready var exp_bar: ProgressBar = $"Exp Bar"
@onready var wellbeing_rating: Label = $"Control/Wellbeing Rating"
@onready var owner_name: LineEdit = $"Control/Owner Name BG/Owner Name"
var hover_style = StyleBoxFlat.new()
var empty_style = StyleBoxEmpty.new()


var cell_size = Vector2(64, 64)
var top_left_corner = Vector2(60, 490)
var grid_columns = 16
var grid_rows = 3

var show_grid = false:
	set(value):
		show_grid = value
		queue_redraw()

var placed_item_scene = preload("res://Scenes/placed_item.tscn")
var item_to_be_placed: ShopItemsResource
var item_getting_placed: TextureButton
var already_filled_cells = {}

var item_being_moved: TextureButton
var move_origin_cell: Vector2i

var digging_mode = false
var watering_mode = false

var feeding_node: TextureButton
var food_cursor: Sprite2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if GameManager.save_may_fail and not GameManager.save_warning_shown:
		$"Save Warning".show()
		GameManager.save_warning_shown = true
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_GROVE):
		GameManager.advance_tutorial()
	$Shop.item_purchased.connect($Inventory.add_inventory_item)
	$Shop.item_purchased.connect(GameManager.add_unlocked_item)
	$Shop.shop_opened.connect(cancel_placing)
	$Inventory.inventory_opened.connect(cancel_placing)
	$Inventory.item_to_place.connect(placing_items)
	$Grovepedia.grovepedia_opened.connect(cancel_placing)
	$Shovel.dig_mode_toggled.connect(on_dig_mode_toggled)
	$Shovel.dig_confirmed.connect(dig_item)
	$"Watering Can".watering_mode_toggled.connect(on_watering_mode_toggled)
	$Weather.started_raining.connect(on_started_raining)
	load_placed_items()
	
	hover_style.bg_color = Color(0.0, 0.0, 0.0, 0.2)
	owner_name.add_theme_stylebox_override("normal", empty_style)
	owner_name.add_theme_stylebox_override("focus", empty_style)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	coin_amount.text = str(GameManager.total_coins)
	$"Control/Wellbeing Rating".text = "Wellbeing: " + str(int(GameManager.wellbeing_rating))
	var carried_item
	if item_being_moved != null:
		carried_item = item_being_moved
	else:
		carried_item = item_getting_placed
	if carried_item != null:
		var snapped_position = snap_to_grid(get_global_mouse_position())
		carried_item.position = snapped_position + (cell_size / 2) - (carried_item.size / 2)
		carried_item.set_tint(is_valid_position(snapped_position))
	if digging_mode:
		update_dig_glow()
	if watering_mode:
		update_watering_glow()
	if feeding_node != null:
		food_cursor.global_position = get_global_mouse_position()

func load_placed_items():
	await get_tree().process_frame
	for entry in GameManager.placed_items:
		var item = GameManager.get_item(entry["name"])
		if item == null:
			continue
		var cell = Vector2i(int(entry["x"]), int(entry["y"]))
		var node = placed_item_scene.instantiate()
		$"Placed Items".add_child(node)
		node.set_item_texture(item)
		node.position = top_left_corner + Vector2(cell) * cell_size + cell_size / 2 - node.size / 2
		node.item_placed()
		node.saved_entry = entry
		node.harvest_food_requested.connect(on_harvest_food_requested)
		node.move_requested.connect(on_move_requested)
		node.feed_requested.connect(on_feed_requested)
		if not entry.has("planted_at_time"):
			entry["planted_at_time"] = GameManager.get_time_now()
		node.start_growing(float(entry["planted_at_time"]))
		already_filled_cells[cell] = node


func _draw():
	if !show_grid:
		return
	var grid_colour = Color(0, 0, 0)
	var size = Vector2(grid_columns, grid_rows) * cell_size
	
	#vertical lines
	for x in grid_columns + 1:
		var start = top_left_corner + Vector2(x * cell_size.x, 0)
		draw_line(start, start + Vector2(0, size.y), grid_colour, 3.0)
	
	#horizontal lines
	for y in grid_rows + 1:
		var start = top_left_corner + Vector2(0, y * cell_size.y)
		draw_line(start, start + Vector2(size.x, 0), grid_colour, 3.0)

func snap_to_grid(pos: Vector2) -> Vector2:
	var cell = ((pos - top_left_corner) / cell_size).floor()
	return top_left_corner + cell * cell_size

func is_inside_grid(snapped_pos: Vector2) -> bool:
	var cell = (snapped_pos - top_left_corner) / cell_size
	return (cell.x >= 0 and cell.x < grid_columns) and (cell.y >= 0 and cell.y < grid_rows)

func get_cell(snapped_pos: Vector2) -> Vector2i:
	return Vector2i(((snapped_pos - top_left_corner) / cell_size).floor())

func is_valid_position(snapped_pos: Vector2) -> bool:
	return is_inside_grid(snapped_pos) and not already_filled_cells.has(get_cell(snapped_pos))


func placing_items(item: ShopItemsResource):
	item_to_be_placed = item
	show_grid = true
	item_getting_placed = placed_item_scene.instantiate()
	#for ease of setting all the placed items ot false when opening other scenes like shop
	$"Placed Items".add_child(item_getting_placed)
	item_getting_placed.set_item_texture(item)

func _unhandled_input(event: InputEvent) -> void:
	if digging_mode:
		if event.is_action_pressed("ui_cancel"):
			stop_digging()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var node = get_item_under_mouse()
			if node != null and not node.is_speeding_up:
				$Shovel.ask_to_dig(node, floori(node.item_being_placed.item_cost / 2.0))
		return
	if watering_mode:
		if event.is_action_pressed("ui_cancel"):
			stop_watering()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var node = get_item_under_mouse()
			if node != null and not node.is_speeding_up:
				water_item(node)
		return
	if item_being_moved != null:
		if event.is_action_pressed("ui_cancel"):
			cancel_moving()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var snapped_position = snap_to_grid(get_global_mouse_position())
			if is_valid_position(snapped_position):
				confirm_move(snapped_position)
		return
	if feeding_node != null:
		if event.is_action_pressed("ui_cancel"):
			cancel_feeding()
		return
	if item_getting_placed == null:
		return
	if event.is_action_pressed("ui_cancel"):
		cancel_placing()
		return
	#checks for the left click and if it's a valid position
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var snapped_pos = snap_to_grid(get_global_mouse_position())
		if is_valid_position(snapped_pos):
			confirm_placement(snapped_pos)

func cancel_placing():
	stop_digging()
	stop_watering()
	cancel_moving()
	cancel_feeding()
	if item_getting_placed == null:
		return
	item_getting_placed.queue_free()
	item_getting_placed = null
	item_to_be_placed = null
	show_grid = false

func confirm_placement(snapped_pos: Vector2):
	if GameManager.tutorial_is(GameManager.Tutorial.PLACE_ITEM):
		GameManager.advance_tutorial()
	#mark that the cell is now filled
	var cell = get_cell(snapped_pos)
	already_filled_cells[cell] = item_getting_placed
	var planted_at_time = GameManager.get_time_now()
	var entry = {
		"name": item_to_be_placed.item_name, 
		"x": cell.x, 
		"y": cell.y, 
		"planted_at_time": planted_at_time,
		"visit_chance_bonus": item_to_be_placed.visit_chance_boost
	}
	GameManager.placed_items.append(entry)
	item_getting_placed.saved_entry = entry
	item_getting_placed.harvest_food_requested.connect(on_harvest_food_requested)
	item_getting_placed.move_requested.connect(on_move_requested)
	item_getting_placed.feed_requested.connect(on_feed_requested)
	#the func from placed_item scene
	item_getting_placed.item_placed()
	item_getting_placed.start_growing(planted_at_time)
	$Inventory.remove_placed_item(item_to_be_placed)
	item_getting_placed = null
	item_to_be_placed = null
	show_grid = false
	GameManager.save_game()

func on_harvest_food_requested(plant):
	var food = plant.item_being_placed.food_item
	if food == null:
		return
	if not $Inventory.has_free_slot():
		plant.get_node("Panel/Spend EXP?").text = "Inventory Full!"
	else:
		$Inventory.add_inventory_item(food)
		plant.harvest_food()


func _on_back_arrow_pressed() -> void:
	if GameManager.tutorial_is(GameManager.Tutorial.INTRO):
		GameManager.advance_tutorial()
	get_tree().change_scene_to_file("res://Scenes/temp_exp_&_coin_gain.tscn")

func _on_ok_pressed() -> void:
	$"Save Warning".hide()

func _on_growth_timer_timeout() -> void:
	for node in already_filled_cells.values():
		node.update_growth()


func _on_owner_name_mouse_entered() -> void:
	owner_name.add_theme_stylebox_override("normal", hover_style)

func _on_owner_name_mouse_exited() -> void:
	if not owner_name.has_focus():
		owner_name.add_theme_stylebox_override("normal", empty_style)

func _on_owner_name_text_submitted(new_text: String) -> void:
	owner_name.release_focus()

func _on_owner_name_focus_exited() -> void:
	var mouse_inside = Rect2(Vector2.ZERO, owner_name.size).has_point(owner_name.get_local_mouse_position())
	if not mouse_inside:
		owner_name.add_theme_stylebox_override("normal", empty_style)


func on_move_requested(node):
	if item_getting_placed != null or item_being_moved != null or feeding_node != null:
		return
	item_being_moved = node
	move_origin_cell = Vector2i(int(node.saved_entry["x"]), int(node.saved_entry["y"]))
	already_filled_cells.erase(move_origin_cell)
	node.start_carrying()
	show_grid = true

func confirm_move(snapped_position: Vector2):
	var cell = get_cell(snapped_position)
	already_filled_cells[cell] = item_being_moved
	item_being_moved.saved_entry["x"] = cell.x
	item_being_moved.saved_entry["y"] = cell.y
	item_being_moved.after_move()
	item_being_moved = null
	show_grid = false
	GameManager.save_game()

func cancel_moving():
	if item_being_moved == null:
		return
	already_filled_cells[move_origin_cell] = item_being_moved
	item_being_moved.position = top_left_corner + Vector2(move_origin_cell) * cell_size + cell_size / 2 - item_being_moved.size / 2
	item_being_moved.item_placed()
	item_being_moved = null
	show_grid = false


func on_dig_mode_toggled(active: bool):
	if active:
		start_digging()
	else:
		stop_digging()

func start_digging():
	cancel_placing()
	digging_mode = true
	show_grid = true
	for node in already_filled_cells.values():
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func stop_digging():
	if not digging_mode:
		return
	digging_mode = false
	show_grid = false
	for node in already_filled_cells.values():
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		node.set_tint(true)
	$Shovel.set_active(false)

func get_item_under_mouse():
	var snapped_position = snap_to_grid(get_global_mouse_position())
	if not is_inside_grid(snapped_position):
		return null
	return already_filled_cells.get(get_cell(snapped_position))

func update_dig_glow():
	var hovering_over_item = get_item_under_mouse()
	for node in already_filled_cells.values():
		node.set_tint(not (node == hovering_over_item or node == $Shovel.pending_node))

func dig_item(node):
	if node == null or not is_instance_valid(node):
		return
	var item = node.item_being_placed
	GameManager.total_coins += floori(item.item_cost / 2.0)
	var cell = Vector2i(int(node.saved_entry["x"]), int(node.saved_entry["y"]))
	already_filled_cells.erase(cell)
	GameManager.placed_items.erase(node.saved_entry)
	if node.saved_entry.get("wellbeing_counted", false):
		GameManager.remove_from_wellbeing_rating(item)
	node.queue_free()
	GameManager.save_game()


func on_watering_mode_toggled(active: bool):
	if active:
		start_watering()
	else:
		stop_watering()

func start_watering():
	cancel_placing()
	watering_mode = true
	show_grid = true
	for node in already_filled_cells.values():
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func stop_watering():
	if not watering_mode:
		return
	watering_mode = false
	show_grid = false
	for node in already_filled_cells.values():
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		node.set_tint(true)
	$"Watering Can".set_active(false)

func update_watering_glow():
	var hovering_over_item = get_item_under_mouse()
	for node in already_filled_cells.values():
		var can_be_watered = node == hovering_over_item and can_be_watered(node)
		node.set_tint(not can_be_watered)

func on_started_raining():
	stop_watering()
	for node in already_filled_cells.values():
		if can_be_watered(node):
			apply_water(node)
	GameManager.save_game()

func can_be_watered(node) -> bool:
	var current_day = floori(GameManager.get_time_now()/86400.0)
	return (node.item_being_placed.growable
			and not node.is_speeding_up
			and node.phase == node.Phase.PLANT_GROWING
			and int(node.saved_entry.get("last_watered_day", -1)) != current_day)

func apply_water(node):
	var entry = node.saved_entry
	var grow_duration = node.item_being_placed.grow_duration
	var time_reduction = grow_duration * 0.1
	entry["planted_at_time"] -= time_reduction
	entry["food_start_time"] = float(entry.get("food_start_time", entry["planted_at_time"] + grow_duration)) - time_reduction
	entry["last_watered_day"] = floori(GameManager.get_time_now()/86400.0)
	node.start_growing(float(entry["planted_at_time"]))

func water_item(node):
	if node == null or not is_instance_valid(node):
		return
	if can_be_watered(node):
		apply_water(node)
		GameManager.save_game()
	elif node.item_being_placed.growable and node.phase == node.Phase.PLANT_GROWING:
		$"Watering Can".show_already_watered_panel()


func on_feed_requested(node):
	cancel_placing()
	feeding_node = node
	food_cursor = Sprite2D.new()
	food_cursor.texture = node.texture_normal
	food_cursor.scale = node.size / node.texture_normal.get_size()
	food_cursor.z_index = 10
	add_child(food_cursor)
	node.hide()

func cancel_feeding():
	if feeding_node == null:
		return
	feeding_node.show()
	food_cursor.queue_free()
	feeding_node = null

func try_feed(animal_node: Control, animal: AnimalsResource) -> bool:
	if feeding_node == null:
		return false
	var node = feeding_node
	var food = food_cursor
	feeding_node = null
	food.global_position = animal_node.global_position + Vector2(animal_node.size.x / 2, animal_node.size.y)
	var eats = randf() < animal.get_eat_chance(node.item_being_placed.item_type)
	if eats:
		already_filled_cells.erase(Vector2i(int(node.saved_entry["x"]), int(node.saved_entry["y"])))
		GameManager.placed_items.erase(node.saved_entry)
		node.queue_free()
		GameManager.save_game()
	finish_feeding(animal_node, node, food, eats)
	return true

func finish_feeding(animal_node, node, food, eats):
	await get_tree().create_timer(1.0).timeout
	food.queue_free()
	if not eats and is_instance_valid(node):
		node.show()
	if is_instance_valid(animal_node):
		if eats:
			$Animals.show_hearts(animal_node)
		else:
			$Animals.show_broken_heart(animal_node)

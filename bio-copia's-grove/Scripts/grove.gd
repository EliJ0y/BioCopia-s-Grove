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


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if GameManager.save_may_fail and not GameManager.save_warning_shown:
		$"Save Warning".show()
		GameManager.save_warning_shown = true
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_GROVE):
		GameManager.advance_tutorial()
	$Shop.item_purchased.connect($Inventory.add_inventory_item)
	$Shop.item_purchased.connect(GameManager.add_unlocked_item)
	$Inventory.inventory_opened.connect(cancel_placing)
	$Inventory.item_to_place.connect(placing_items)
	load_placed_items()
	
	hover_style.bg_color = Color(0.0, 0.0, 0.0, 0.2)
	owner_name.add_theme_stylebox_override("normal", empty_style)
	owner_name.add_theme_stylebox_override("focus", empty_style)
	owner_name.mouse_entered.connect(_on_owner_name_mouse_entered)
	owner_name.mouse_exited.connect(_on_owner_name_mouse_exited)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	coin_amount.text = str(GameManager.total_coins)
	$"Control/Wellbeing Rating".text = "Wellbeing: " + str(int(GameManager.wellbeing_rating))
	if item_getting_placed != null:
		var snapped_position = snap_to_grid(get_global_mouse_position())
		item_getting_placed.position = snapped_position + (cell_size / 2) - (item_getting_placed.size / 2)
		item_getting_placed.set_tint(is_valid_position(snapped_position))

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

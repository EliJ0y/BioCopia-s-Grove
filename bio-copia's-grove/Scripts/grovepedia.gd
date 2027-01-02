extends Node2D

signal grovepedia_opened

var plants_page_sets = [preload("res://Resources/Grovepedia Pages/Page Sets/plants_set_1.tres"),
						preload("res://Resources/Grovepedia Pages/Page Sets/plants_set_2.tres")]
var animals_page_sets = [preload("res://Resources/Grovepedia Pages/Page Sets/animals_set_1.tres")]
var food_page_sets = [preload("res://Resources/Grovepedia Pages/Page Sets/food_set_1.tres")]
var toys_page_sets = [preload("res://Resources/Grovepedia Pages/Page Sets/toys_set_1.tres")]

var lock_texture = preload("res://Assets/lock.png")

@onready var left_rarity: Label = $"Pages/Left Page/Rarity"
@onready var right_rarity: Label = $"Pages/Right Page/Rarity"

@onready var left_sprites: Array[TextureButton] = [
	$"Pages/Left Page/Sprite 1", $"Pages/Left Page/Sprite 2",
	$"Pages/Left Page/Sprite 3", $"Pages/Left Page/Sprite 4"
]
@onready var left_names: Array[Label] = [
	$"Pages/Left Page/Sprite 1 Name", $"Pages/Left Page/Sprite 2 Name",
	$"Pages/Left Page/Sprite 3 Name", $"Pages/Left Page/Sprite 4 Name"
]
@onready var right_sprites: Array[TextureButton] = [
	$"Pages/Right Page/Sprite 1", $"Pages/Right Page/Sprite 2",
	$"Pages/Right Page/Sprite 3", $"Pages/Right Page/Sprite 4"
]
@onready var right_names: Array[Label] = [
	$"Pages/Right Page/Sprite 1 Name", $"Pages/Right Page/Sprite 2 Name",
	$"Pages/Right Page/Sprite 3 Name", $"Pages/Right Page/Sprite 4 Name"
]

@onready var left_page: Node2D = $"Pages/Left Page"
@onready var right_page: Node2D = $"Pages/Right Page"
@onready var entry_information: Node2D = $"Pages/Entry Information"
var pages_open = false
var plants_animals_shown
var food_toys_shown

var current_category: String
var page_set: Array = []
var current_set_index = 0

@onready var information_labels: Array[Label] = [
	$"Pages/Entry Information/VBoxContainer/Info 1", $"Pages/Entry Information/VBoxContainer/Info 2", 
	$"Pages/Entry Information/VBoxContainer/Info 3", $"Pages/Entry Information/VBoxContainer/Info 4", 
	$"Pages/Entry Information/VBoxContainer/Info 5", $"Pages/Entry Information/VBoxContainer/Info 6"
]


func _ready() -> void:
	for i in left_sprites.size():
			left_sprites[i].pressed.connect(on_entry_pressed.bind(0, i))
	for i in right_sprites.size():
			right_sprites[i].pressed.connect(on_entry_pressed.bind(1, i))

func _on_grovepedia_pressed() -> void:
	grovepedia_opened.emit()
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_GROVEPEDIA):
		GameManager.advance_tutorial()
	if entry_information.visible == true:
		close_entry()
		return
	plants_animals_shown = false
	food_toys_shown = true
	show_grovepedia_categories()
	pages_open = false
	$Pages.visible = true
	$"../Shop".visible = false
	$"../Inventory".visible = false
	$"../Placed Items".visible = false
	$"../Animals".visible = false
	$"../Shovel".visible = false 
	$"../Watering Can".visible = false
	$"../Weather".visible = false

func _on_back_arrow_pressed() -> void:
	if entry_information.visible == true:
		close_entry()
		return
	current_set_index = 0
	open_grovepedia_pages()
	pages_open = false
	$Pages.visible = false
	$"../Shop".visible = true
	$"../Inventory".visible = true
	$"../Placed Items".visible = true
	$"../Animals".visible = true
	$"../Shovel".visible = true
	$"../Watering Can".visible = true
	$"../Weather".visible = true
	if GameManager.tutorial_is(GameManager.Tutorial.READ_GROVEPEDIA):
		GameManager.advance_tutorial()
	

func show_grovepedia_categories():
	if plants_animals_shown:
		disable_categories()
		food_toys_shown = true
		$Pages/Food.visible = true
		$Pages/Toys.visible = true
	elif food_toys_shown:
		disable_categories()
		plants_animals_shown = true
		$Pages/Plants.visible = true
		$Pages/Animals.visible = true
	else:
		disable_categories()

func disable_categories():
	plants_animals_shown = false
	food_toys_shown = false
	$Pages/Plants.visible = false
	$Pages/Animals.visible = false
	$Pages/Food.visible = false
	$Pages/Toys.visible = false

func open_grovepedia_pages():
	if !pages_open:
		pages_open = true
		left_page.visible = true
		right_page.visible = true
	else:
		pages_open = false
		left_page.visible = false
		right_page.visible = false


func _on_plants_pressed() -> void:
	current_category = "plants"
	page_set = plants_page_sets
	current_set_index = 0
	plants_animals_shown = false
	food_toys_shown = false
	show_grovepedia_categories()
	open_grovepedia_pages()
	update_pages()

func _on_animals_pressed() -> void:
	current_category = "animals"
	page_set = animals_page_sets
	current_set_index = 0
	plants_animals_shown = false
	food_toys_shown = false
	show_grovepedia_categories()
	open_grovepedia_pages()
	update_pages()

func _on_food_pressed() -> void:
	current_category = "food"
	page_set = food_page_sets
	current_set_index = 0
	plants_animals_shown = false
	food_toys_shown = false
	show_grovepedia_categories()
	open_grovepedia_pages()
	update_pages()

func _on_toys_pressed() -> void:
	current_category = "toys"
	page_set = toys_page_sets
	current_set_index = 0
	plants_animals_shown = false
	food_toys_shown = false
	show_grovepedia_categories()
	open_grovepedia_pages()
	update_pages()

func _on_previous_page_pressed() -> void:
	if entry_information.visible == true:
		close_entry()
		return
	if food_toys_shown:
		show_grovepedia_categories()
		plants_animals_shown = true
		food_toys_shown = false
	elif pages_open:
		previous_page_set()

func _on_next_page_pressed() -> void:
	if plants_animals_shown:
		show_grovepedia_categories()
		plants_animals_shown = false
		food_toys_shown = true
	elif pages_open:
		next_page_set()

func previous_page_set():
	if current_set_index > 0:
		current_set_index -= 1
		update_pages()
	else:
		if pages_open:
			open_grovepedia_pages()
			plants_animals_shown = false
			food_toys_shown = true
			show_grovepedia_categories()

func next_page_set():
	if current_set_index < page_set.size() - 1:
		current_set_index += 1
		update_pages()

func update_pages():
	#gets the correct resource from the preloaded arrays
	var current_page_set = page_set[current_set_index]
	print(current_page_set.sets_of_pages.size())
	#page gets the correct resource(left/right page) from the array of current_page_set
	fill_page_contacts(left_rarity, left_sprites, left_names, current_page_set.sets_of_pages[0])
	fill_page_contacts(right_rarity, right_sprites, right_names, current_page_set.sets_of_pages[1])

func fill_page_contacts(rarity: Label, sprites: Array, names: Array, page):
	print(page.sprites.size(), " ", page.names.size())
	rarity.text = page.rarity
	for i in page.sprites.size():
		if GameManager.unlocked_items.has(page.names[i]):
			sprites[i].texture_normal = page.sprites[i]
			names[i].text = page.names[i]
		else:
			sprites[i].texture_normal = lock_texture
			names[i].text = "Undiscovered"


func on_entry_pressed(page_side: int, index: int):
	print(page_side, " ", index, " ", current_category)
	var page = page_set[current_set_index].sets_of_pages[page_side]
	if index >= page.names.size():
		return
	var entry_name = page.names[index]
	if not GameManager.unlocked_items.has(entry_name):
		return
	
	entry_information.visible = true
	left_page.visible = false
	right_page.visible = false
	$"Pages/Entry Information/Rarity".text = page.rarity
	match current_category:
		"plants": show_plant_entries(entry_name)
		"animals": show_animal_entries(entry_name)
		"food": show_food_entries(entry_name)
		"toys": show_toy_entries(entry_name)

func set_entry(entry_name: String, texture: Texture2D, lines: Array):
	$"Pages/Entry Information/Entry Name".text = entry_name
	$"Pages/Entry Information/Sprite".texture_normal = texture
	for i in information_labels.size():
		if i < lines.size():
			information_labels[i].text = lines[i]
		else:
			information_labels[i].text = ""

func show_plant_entries(entry_name: String):
	var item = GameManager.get_item(entry_name)
	if item == null:
		return
	
	var food_text = "No"
	if item.food_item != null:
		food_text = "Yes, " + item.food_item.item_name
	set_entry(entry_name, item.item_texture, [
		"Type: " + item.item_type,
		"Grows Food: " + food_text,
		"Cost: " + str(item.item_cost),
		"Aesthetic: " + str(item.aesthetics_rating),
		"Owned: " + str(GameManager.inventory_items.count(entry_name)),
		"Placed: " + str(GameManager.placed_items.filter(func(e): return e["name"] == entry_name).size())
	])

func show_animal_entries(entry_name: String):
	var animal = GameManager.get_animal(entry_name)
	if animal == null:
		return
	
	var item_required_text = "No"
	if animal.item_required != null:
		item_required_text = "Yes, " + animal.item_required.item_name
	var staying_text = "No"
	if animal.staying_in_grove:
		staying_text = "Yes"
	set_entry(entry_name, animal.animal_texture, [
		"Type: " + animal.animal_type,
		"Need Item: " + item_required_text,
		"Visits: " + str(GameManager.animal_visit_counts.get(entry_name, 0)),
		"Nil: " + "",
		"Affection: " + animal.affection_level,
		"Staying: " + staying_text
	])

func show_food_entries(entry_name: String):
	var food = GameManager.get_item(entry_name)
	if food == null:
		return
	
	set_entry(entry_name, food.item_texture, [
		"Type: " + food.item_type,
		"Lifespan: " + str(food.number_of_uses),
		"Cost: " + str(food.item_cost),
		"Visit Bonus: " + str(food.visit_chance_boost) + "%",
		"Owned: " + str(GameManager.inventory_items.count(entry_name)),
		"Placed: " + str(GameManager.placed_items.filter(func(e): return e["name"] == entry_name).size())
	])

func show_toy_entries(entry_name: String):
	var toy = GameManager.get_item(entry_name)
	if toy == null:
		return
	
	set_entry(entry_name, toy.item_texture, [
		"Type: " + toy.item_type,
		"Lifespan: " + str(toy.number_of_uses),
		"Cost: " + str(toy.item_cost),
		"Visit Bonus: " + str(toy.visit_chance_boost) + "%",
		"Owned: " + str(GameManager.inventory_items.count(entry_name)),
		"Placed: " + str(GameManager.placed_items.filter(func(e): return e["name"] == entry_name).size())
	])

func close_entry():
	entry_information.visible = false
	left_page.visible = true
	right_page.visible = true

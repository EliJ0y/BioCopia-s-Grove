extends Node

const save_path = "user://savegame.json"
enum Tutorial {INTRO, PRESS_LEVEL, GO_TO_GROVE, GO_TO_PLANTS_SHOP, BUY_PLANT, GO_TO_ANIMALS_SHOP, BUY_ANIMAL_ITEM, GO_TO_GROVEPEDIA, READ_GROVEPEDIA, GO_TO_INVENTORY, PLACE_ITEM, EXPLANATION, TUTORIAL_FINISHED}
signal tutorial_stage_changed(stage)
var current_tutorial_stage: Tutorial = Tutorial.INTRO
var tutorial_skipped_or_completed = false

const shops = [
	preload("res://Resources/Plants Shop/plants_shop_items.tres"),
	preload("res://Resources/Animals Shop/animals_shop_items.tres")
]
const animals = [
	preload("res://Resources/Animals/squirrel.tres"),
	preload("res://Resources/Animals/raven.tres"),
	preload("res://Resources/Animals/wolf.tres")
	]

var levels_played: int 
var lifetime_exp: int
var current_exp_level = 1
var displayed_exp_level: int = 1
var current_exp: int = 0
var displayed_exp: int = 0
var base_exp = 100
var exp_growth = 100
var exp_curve = 1.5
var total_coins: int = 0

var unlocked_items: Array[String]
var inventory_items: Array[String]
var placed_items: Array[Dictionary]

var item_lookup = {}

var save_may_fail = false
var save_warning_shown = false
var currently_open_panel = null

var exp_for_speedup_per_second = 0.5

var wellbeing_rating = 0
var total_aesthetics = 0
var number_of_plants = 0
var number_of_plants_bonus = 0.01
var number_of_unique_plants = 0
var number_of_unique_plants_bonus = 0.05
var unique_plants: Array[ShopItemsResource]

var visiting_animals: Array[Dictionary]
var places_count = 3
var check_per_seconds = 10.0
var base_visit_chance = 0.1
var chance_per_point = 0.02
var chance_multiplier = 1.0
var min_visit_time = 10.0
var max_visit_time = 30.0
var max_catchup_ticks = 60

signal visitors_changed
var last_visitor_check = 0.0
var visitor_last_departure: Dictionary
var animal_visit_counts: Dictionary


#cheats
var game_time = 0.0
var time_offset = 0.0
var time_speed = 1.0:
	set(value):
		time_speed = value
		update_visitor_timer_speed()
var forced_visit_animals: Array[String] = []
var visitor_timer: Timer
var infinite_resources = false

var last_rained_date = ""


func _ready() -> void:
	game_time = Time.get_unix_time_from_system()
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		save_may_fail = true
	
	for shop in shops:
		for item in shop.items_array:
			item_lookup[item.item_name] = item
			if item.food_item != null:
				item_lookup[item.food_item.item_name] = item.food_item
	load_game()
	calculate_wellbeing_rating()
	
	catchup_visitors()
	visitor_timer = Timer.new()
	visitor_timer.wait_time = check_per_seconds
	visitor_timer.timeout.connect(on_visitor_timer_timeout)
	add_child(visitor_timer)
	visitor_timer.start()

func _process(delta: float) -> void:
	game_time += delta * time_speed
	if infinite_resources:
		total_coins = maxi(total_coins, 999)
		lifetime_exp = maxi(lifetime_exp, 999)


func get_item(item_name: String) -> ShopItemsResource:
	return item_lookup.get(item_name)

func is_item_placed(item: ShopItemsResource) -> bool:
	for entry in placed_items:
		if entry["name"] == item.item_name:
			return true
	return false

func save_game():
	if !tutorial_skipped_or_completed:
		return
	var data = {
		"save": 1,
		"levels_played": levels_played,
		"lifetime_exp": lifetime_exp,
		"level": current_exp_level,
		"displayed_exp_level": displayed_exp_level,
		"exp": current_exp,
		"displayed_exp": displayed_exp,
		"coins": total_coins,
		"unlocked_items": unlocked_items,
		"inventory": inventory_items,
		"placed_items": placed_items,
		"wellbeing_rating": wellbeing_rating,
		"total_aesthetics": total_aesthetics,
		"number_of_plants": number_of_plants,
		"number_of_unique_plants": number_of_unique_plants,
		"unique_plants": unique_plants.map(func(p): return p.item_name),
		"visiting_animals": visiting_animals,
		"last_visitor_check": last_visitor_check,
		"visitor_last_departure": visitor_last_departure,
		"animal_visit_counts": animal_visit_counts,
		"tutorial_skipped_or_completed": tutorial_skipped_or_completed,
		"time_offset": game_time - Time.get_unix_time_from_system(),
		"last_rained_date": last_rained_date
	}
	
	var file = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not open save file " + str(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data))

func load_game():
	if not FileAccess.file_exists(save_path):
		return
	var file = FileAccess.open(save_path, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	
	levels_played = int(data.get("levels_played", 0))
	lifetime_exp = int(data.get("lifetime_exp", 0))
	current_exp_level = int(data.get("level", 1))
	displayed_exp_level = int(data.get("displayed_exp_level", 1))
	current_exp = int(data.get("exp", 0))
	displayed_exp = int(data.get("displayed_exp", 0))
	total_coins = int(data.get("coins", 0))
	unlocked_items.assign(data.get("unlocked_items", []))
	inventory_items.assign(data.get("inventory", []))
	placed_items.assign(data.get("placed_items", []))
	wellbeing_rating = int(data.get("wellbeing_rating", 0))
	total_aesthetics = int(data.get("total_aesthetics", 0))
	number_of_plants = int(data.get("number_of_plants", 0))
	number_of_unique_plants = int(data.get("number_of_unique_plants", 0))
	unique_plants.clear()
	for plant_name in data.get("unique_plants", []):
		var plant = get_item(plant_name)
		if plant != null:
			unique_plants.append(plant)
	visiting_animals.assign(data.get("visiting_animals", []))
	last_visitor_check = float(data.get("last_visitor_check", 0.0))
	visitor_last_departure = data.get("visitor_last_departure", {})
	animal_visit_counts = data.get("animal_visit_counts", {})
	tutorial_skipped_or_completed = data.get("tutorial_skipped_or_completed", false)
	if tutorial_skipped_or_completed:
		current_tutorial_stage = Tutorial.TUTORIAL_FINISHED
	time_offset = float(data.get("time_offset", 0.0))
	game_time = Time.get_unix_time_from_system() + time_offset
	last_rained_date = data.get("last_rained_date", "") 

func reset_game():
	levels_played = 0
	lifetime_exp = 0
	current_exp_level = 1
	displayed_exp_level = 1
	current_exp = 0
	displayed_exp = 0
	total_coins = 0
	unlocked_items.clear()
	inventory_items.clear()
	placed_items.clear()
	wellbeing_rating = 0
	total_aesthetics = 0
	number_of_plants = 0
	number_of_unique_plants = 0
	unique_plants.clear()
	visiting_animals.clear()
	last_visitor_check = get_time_now()
	visitor_last_departure.clear()
	animal_visit_counts.clear()
	current_tutorial_stage = Tutorial.INTRO
	tutorial_skipped_or_completed = false
	tutorial_stage_changed.emit(current_tutorial_stage)
	game_time = Time.get_unix_time_from_system()
	last_rained_date = ""
	
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	get_tree().reload_current_scene()


func advance_tutorial():
	if current_tutorial_stage < Tutorial.TUTORIAL_FINISHED:
		current_tutorial_stage += 1
		tutorial_stage_changed.emit(current_tutorial_stage)

func skip_or_complete_tutorial():
	current_tutorial_stage = Tutorial.TUTORIAL_FINISHED
	tutorial_skipped_or_completed = true
	save_game()
	tutorial_stage_changed.emit(current_tutorial_stage)

func tutorial_is(stage: Tutorial) -> bool:
	return current_tutorial_stage == stage

func is_plants_shop_item(item: ShopItemsResource) -> bool:
	return shops[0].items_array.has(item)

func is_animals_shop_item(item: ShopItemsResource) -> bool:
	return shops[1].items_array.has(item)


#saves the game when player closes the window
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()

func levels_remaining(item: ShopItemsResource) -> int:
	return maxi(0, item.levels_to_unlock - levels_played)

func add_unlocked_item(unlocked_item: ShopItemsResource):
	if not unlocked_items.has(unlocked_item.item_name):
		unlocked_items.append(unlocked_item.item_name)
	save_game()

func add_unlocked_animal(unlocked_animal: AnimalsResource):
	if not unlocked_items.has(unlocked_animal.animal_name):
		unlocked_items.append(unlocked_animal.animal_name)
	save_game()

func get_exp_needed(level: int) -> int:
	return snappedi(base_exp + exp_growth * pow(level, 1.5), 50)

func add_exp(amount: int):
	lifetime_exp += amount
	current_exp += amount
	while current_exp >= get_exp_needed(current_exp_level):
		current_exp -= get_exp_needed(current_exp_level)
		current_exp_level += 1


func get_time_now() -> float:
	return game_time

func get_stage(texture_count: int, grow_duration: float, started_at_time: float) -> int:
	if texture_count == 0:
		return -1
	if grow_duration <= 0.0:
		return texture_count - 1
	var elapsed = max(0.0, get_time_now() - started_at_time)
	var fraction = elapsed / grow_duration
	if fraction >= 1.0:
		return texture_count - 1
	return int(fraction * (texture_count - 1))


func calculate_speedup_cost(texture_count: int, grow_duration: float, started_at_time: float) -> int:
	var last_stage = texture_count - 1
	if last_stage <= 0:
		return 0
	var stage = get_stage(texture_count, grow_duration, started_at_time)
	var remaining_fraction = float(last_stage - stage) / last_stage
	return ceili(grow_duration * exp_for_speedup_per_second * remaining_fraction)

func spend_exp_for_speedup(amount: int) -> bool:
	if lifetime_exp < amount:
		return false
	else:
		lifetime_exp -= amount
		return true

func update_aesthetics_and_plant_numbers(plant: ShopItemsResource):
	total_aesthetics += plant.aesthetics_rating
	number_of_plants += 1
	if not GameManager.unique_plants.has(plant):
		number_of_unique_plants += 1
		GameManager.unique_plants.append(plant)
	calculate_wellbeing_rating()

func calculate_wellbeing_rating():
	var duplicate_plants = maxi(0, number_of_plants - number_of_unique_plants)
	var bonus = (number_of_unique_plants_bonus * number_of_unique_plants) + (number_of_plants_bonus * sqrt(duplicate_plants))
	wellbeing_rating = roundi(total_aesthetics * (1.0 + bonus))

func remove_from_wellbeing_rating(plant: ShopItemsResource):
	total_aesthetics = maxi(0, total_aesthetics - plant.aesthetics_rating)
	number_of_plants = maxi(0, number_of_plants - 1)
	var other_same_name_plants = placed_items.filter(func(e): return e["name"] == plant.item_name and e.get("wellbeing_counted", false))
	if other_same_name_plants.is_empty() and unique_plants.has(plant):
		unique_plants.erase(plant)
		number_of_unique_plants = maxi(0, number_of_unique_plants - 1)
	calculate_wellbeing_rating()


func get_animal(animal_name: String):
	for animal in animals:
		if animal.animal_name == animal_name:
			return animal
	return null

func can_animal_visit(animal: AnimalsResource) -> bool:
	if wellbeing_rating >= animal.min_wellbeing_threshold:
		if animal.item_required == null or is_item_placed(animal.item_required):
			return true
	return false

func is_animal_visiting(animal: AnimalsResource) -> bool:
	for visit in visiting_animals:
		if visit["animal"] == animal.animal_name:
			return true
	return false

func get_visit_chance(animal: AnimalsResource) -> float:
	if wellbeing_rating < animal.min_wellbeing_threshold:
		return 0.0
	var points_above_minimum = wellbeing_rating - animal.min_wellbeing_threshold
	var visit_chance = (base_visit_chance + chance_per_point * points_above_minimum) * chance_multiplier
	var bonus_chance = 0.0
	for item in placed_items:
		bonus_chance += float(item.get("visit_chance_bonus", 0.0))
	return clampf(visit_chance + bonus_chance, 0.0, 1.0)

func run_visitor_tick(at_time: float) -> bool:
	var changed = false
	#animals who are going to leave
	for i in range(visiting_animals.size() - 1, -1, -1):
		if at_time >= float(visiting_animals[i]["leave_at"]):
			visitor_last_departure[visiting_animals[i]["animal"]] = at_time
			visiting_animals.remove_at(i)
			changed = true
	
	#work out which places are unoccupied
	var free_places: Array[int]
	for i in places_count:
		free_places.append(i)
	for visit in visiting_animals:
		free_places.erase(int(visit["place"]))
	if free_places.is_empty():
		return changed
	
	#work out which animals can visit, higher chance prioritised
	var possible_visitors: Array[AnimalsResource]
	for animal in animals:
		var forced = forced_visit_animals.has(animal.animal_name)
		var last_departure = float(visitor_last_departure.get(animal.animal_name, 0.0))
		var visit_cooldown_expired = at_time >= last_departure + animal.visit_cooldown
		var normal_ok = can_animal_visit(animal) and visit_cooldown_expired
		if (forced or normal_ok) and not is_animal_visiting(animal):
			possible_visitors.append(animal)
	possible_visitors.shuffle()
	possible_visitors.sort_custom(func(a, b): return get_visit_chance(a) > get_visit_chance(b))
	
	#each possible animal rolls its own chance to visit
	for animal in possible_visitors:
		if free_places.is_empty():
			break
		var forced = forced_visit_animals.has(animal.animal_name)
		if forced or randf() < get_visit_chance(animal):
			var place = free_places.pick_random()
			free_places.erase(place)
			
			visiting_animals.append({
				"animal": animal.animal_name,
				"place": place,
				"leave_at": at_time + randf_range(min_visit_time, max_visit_time)
			})
			animal_visit_counts[animal.animal_name] = int(animal_visit_counts.get(animal.animal_name, 0)) + 1
			add_unlocked_animal(animal)
			changed = true
	return changed

func update_visitor_timer_speed():
	if visitor_timer == null:
		return
	visitor_timer.wait_time = check_per_seconds / maxf(time_speed, 0.01)
	visitor_timer.start()

func on_visitor_timer_timeout():
	var now = get_time_now()
	var changed = run_visitor_tick(now)
	last_visitor_check = now
	if changed:
		save_game()
		visitors_changed.emit()

#replays missed visitors from the previous 600 ticks
func catchup_visitors():
	var now = get_time_now()
	if last_visitor_check <= 0.0:
		last_visitor_check = now
		return
	var ticks = min(int((now - last_visitor_check) / check_per_seconds), max_catchup_ticks)
	var start = now - ticks * check_per_seconds
	var changed = false
	for i in range(1, ticks + 1):
		if run_visitor_tick(start + i * check_per_seconds):
			changed = true
	last_visitor_check = now
	if changed:
		save_game()

func rained_today():
	return last_rained_date == Time.get_date_string_from_system()

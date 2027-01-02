extends TextureButton

signal move_requested(item_node)
signal harvest_food_requested(plant)

const food_types = ["grain", "fruit", "vegetable", "meat", "liquid"]
const toy_types = ["stationary", "throwable", "movable"]
signal interact_requested(item_node)

enum Phase {PLANT_GROWING, FINISHED_GROWING, FOOD_GROWING, FOOD_READY, FOOD_HARVESTED}

@onready var panels = [$CanvasLayer/Panel, $CanvasLayer/Panel2, $CanvasLayer/Panel3]
var panel_offsets = {}

var item_being_placed: ShopItemsResource

var planted_at_time = 0.0
var food_start_time = 0.0
var food_harvested = false
var phase = Phase.PLANT_GROWING
var growth_stage  = -1
var is_speeding_up = false
var saved_entry: Dictionary


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for p in panels:
		panel_offsets[p] = p.position

func open_panel(p: Panel):
	p.position = global_position + panel_offsets[p]
	p.show()

func set_item_texture(item: ShopItemsResource):
	item_being_placed = item
	texture_normal = item.item_texture

func set_tint(is_valid: bool):
	if is_valid:
		modulate = Color.WHITE
	else:
		modulate = Color(1, 0.4, 0.4)

func item_placed():
	modulate = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_STOP


func start_growing(time_planted: float):
	if not item_being_placed.growable:
		return
	planted_at_time = time_planted
	food_start_time = float(saved_entry.get("food_start_time", planted_at_time + item_being_placed.grow_duration))
	saved_entry["food_start_time"] = food_start_time
	food_harvested = saved_entry.get("food_harvested", false)
	update_growth()

func update_growth():
	if is_speeding_up or not item_being_placed.growable:
		return
	var item = item_being_placed
	var textures: Array[Texture2D]
	var stage = 0
	var new_phase: Phase
	
	var plant_stage_count = item.growth_stage_textures.size()
	var plant_growth_stage = GameManager.get_stage(plant_stage_count, item.grow_duration, planted_at_time)
	if plant_growth_stage < 0:
		return
	
	if plant_growth_stage < plant_stage_count - 1:
		new_phase = Phase.PLANT_GROWING
		textures = item.growth_stage_textures
		stage = plant_growth_stage
	elif not item.food_growable or item.food_growth_stage_textures.is_empty():
		new_phase = Phase.FINISHED_GROWING
		textures = item.growth_stage_textures
		stage = plant_stage_count - 1
	elif food_harvested:
		new_phase = Phase.FOOD_HARVESTED
		textures = item.growth_stage_textures
		stage = plant_stage_count - 1
	else:
		var food_stage_count = item.food_growth_stage_textures.size()
		stage = GameManager.get_stage(food_stage_count, item.food_grow_duration, food_start_time)
		textures = item.food_growth_stage_textures
		if stage == food_stage_count - 1:
			new_phase = Phase.FOOD_READY
		else:
			new_phase = Phase.FOOD_GROWING
	
	if new_phase != Phase.PLANT_GROWING and not saved_entry.get("wellbeing_counted", false):
		saved_entry["wellbeing_counted"] = true
		GameManager.update_aesthetics_and_plant_numbers(item)
		GameManager.save_game()
	
	if new_phase != phase or stage != growth_stage:
		phase = new_phase
		growth_stage = stage
		texture_normal = textures[stage]
		refresh_panel()

func get_action_cost() -> int:
	var item = item_being_placed
	match phase:
		Phase.PLANT_GROWING:
			return GameManager.calculate_speedup_cost(item.growth_stage_textures.size(), item.grow_duration, planted_at_time)
		Phase.FOOD_GROWING:
			return GameManager.calculate_speedup_cost(item.food_growth_stage_textures.size(), item.food_grow_duration, food_start_time)
		Phase.FOOD_HARVESTED:
			return item.food_regrow_cost
	return 0

func refresh_panel():
	if item_being_placed == null or not item_being_placed.growable:
		return
	var can_spend_exp = phase in [Phase.PLANT_GROWING, Phase.FOOD_GROWING, Phase.FOOD_HARVESTED]
	$"CanvasLayer/Panel/EXP Needed".visible = can_spend_exp
	$"CanvasLayer/Panel/EXP Available".visible = can_spend_exp
	$"CanvasLayer/Panel/EXP Needed".text = "EXP Needed: " + str(get_action_cost())
	$"CanvasLayer/Panel/EXP Available".text = "EXP Availabe: " + str(GameManager.lifetime_exp)
	
	match phase:
		Phase.PLANT_GROWING: $"CanvasLayer/Panel/Spend EXP?".text = "Spend EXP to speed up growth?"
		Phase.FINISHED_GROWING: $"CanvasLayer/Panel/Spend EXP?".text = "The plant is fully grown."
		Phase.FOOD_GROWING: $"CanvasLayer/Panel/Spend EXP?".text = "Spend EXP to speed up food growth?"
		Phase.FOOD_READY: $"CanvasLayer/Panel/Spend EXP?".text = "The food is fully grown. Harvest?"
		Phase.FOOD_HARVESTED: $"CanvasLayer/Panel/Spend EXP?".text = "Spend EXP to regrow food?"
	
	if phase == Phase.FINISHED_GROWING or is_speeding_up:
		$"CanvasLayer/Panel/Spend EXP?".text = ""
		$"CanvasLayer/Panel/EXP Needed".text = ""
		$"CanvasLayer/Panel/EXP Available".text = ""
		$CanvasLayer/Panel/Yes.hide()
		$CanvasLayer/Panel/No.hide()
		$CanvasLayer/Panel/Close.show()
	else:
		$CanvasLayer/Panel/Yes.show()
		$CanvasLayer/Panel/No.show()
		$CanvasLayer/Panel/Close.hide()


func _on_pressed() -> void:
	if $CanvasLayer/Panel.visible or $CanvasLayer/Panel2.visible or $CanvasLayer/Panel3.visible:
		$CanvasLayer/Panel.hide()
		$CanvasLayer/Panel2.hide()
		$CanvasLayer/Panel3.hide()
		return
	var type = item_being_placed.item_type.to_lower()
	if (type in food_types or type in toy_types) and not GameManager.visiting_animals.is_empty():
		open_panel($CanvasLayer/Panel3)
		move_to_front()
	elif can_be_moved():
		show_move_panel()
	elif item_being_placed.growable:
		show_info_panel()

func show_move_panel():
	var is_plant = item_being_placed.growable
	$CanvasLayer/Panel2/Grown_Harvested.visible = is_plant
	open_panel($CanvasLayer/Panel2)
	move_to_front()

func show_info_panel():
	refresh_panel()
	open_panel($CanvasLayer/Panel)
	move_to_front()

func _on_yes_pressed() -> void:
	if is_speeding_up:
		return
	if phase == Phase.FOOD_READY:
		harvest_food_requested.emit(self)
		return
	var cost = get_action_cost()
	if not GameManager.spend_exp_for_speedup(cost):
		$"CanvasLayer/Panel/Spend EXP?".text = "Not enough EXP!"
	else:
		$CanvasLayer/Panel.hide()
		match phase:
			Phase.PLANT_GROWING: speedup_plant()
			Phase.FOOD_GROWING: speedup_food()
			Phase.FOOD_HARVESTED: regrow_food()

func _on_no_pressed() -> void:
	$CanvasLayer/Panel.hide()

func _on_close_pressed() -> void:
	$CanvasLayer/Panel.hide()

func speedup_plant():
	is_speeding_up = true
	refresh_panel()
	planted_at_time = GameManager.get_time_now() - item_being_placed.grow_duration
	food_start_time = GameManager.get_time_now()
	saved_entry["planted_at_time"] = planted_at_time
	saved_entry["food_start_time"] = food_start_time
	GameManager.save_game()
	
	for stage in range(growth_stage + 1, item_being_placed.growth_stage_textures.size()):
		await get_tree().create_timer(1.0).timeout
		growth_stage = stage
		texture_normal = item_being_placed.growth_stage_textures[stage]
	is_speeding_up = false
	refresh_panel()
	update_growth()

func speedup_food():
	is_speeding_up = true
	refresh_panel()
	food_start_time = GameManager.get_time_now() - item_being_placed.food_grow_duration
	saved_entry["food_start_time"] = food_start_time
	GameManager.save_game()
	
	for stage in range(growth_stage + 1, item_being_placed.food_growth_stage_textures.size()):
		await get_tree().create_timer(1.0).timeout
		growth_stage = stage
		texture_normal = item_being_placed.food_growth_stage_textures[stage]
	is_speeding_up = false
	refresh_panel()
	update_growth()

func harvest_food():
	food_harvested = true
	saved_entry["food_harvested"] = true
	GameManager.save_game()
	$CanvasLayer/Panel.hide()
	update_growth()

func regrow_food():
	food_harvested = false
	food_start_time = GameManager.get_time_now()
	saved_entry["food_harvested"] = false
	saved_entry["food_start_time"] = food_start_time
	GameManager.save_game()
	update_growth()


func _process(delta: float) -> void:
	if not $CanvasLayer/Panel.visible or item_being_placed == null or not item_being_placed.growable:
		return
	if is_speeding_up:
		$"CanvasLayer/Panel/Time left to grow".text = "Speeding up Growth!"
		return
	var plant_seconds_left = maxi(0, ceili((planted_at_time + item_being_placed.grow_duration) - GameManager.get_time_now()))
	var food_seconds_left = maxi(0, ceili((food_start_time + item_being_placed.food_grow_duration) - GameManager.get_time_now()))
	match phase:
		Phase.PLANT_GROWING: 
			$"CanvasLayer/Panel/Time left to grow".text = "Time left to grow: " + format_time(plant_seconds_left)
		Phase.FINISHED_GROWING: $"CanvasLayer/Panel/Time left to grow".text = "Plant fully grown!"
		Phase.FOOD_GROWING:
			$"CanvasLayer/Panel/Time left to grow".text = "Time left to grow: " + format_time(food_seconds_left)
		Phase.FOOD_READY: $"CanvasLayer/Panel/Time left to grow".text = "Food ready for harvest!"
		Phase.FOOD_HARVESTED: $"CanvasLayer/Panel/Time left to grow".text = "No food currently growing."

func format_time(total_seconds: int) -> String:
	var hours = floori(total_seconds / 3600.0)
	var minutes = floori((total_seconds % 3600) / 60.0)
	var seconds = total_seconds % 60
	if hours > 0:
		return "%dh %02dm %02ds" % [hours, minutes, seconds]
	if minutes > 0:
		return "%dm %02ds" % [minutes, seconds]
	return "%0ds" % [seconds]


#moving already placed things
func can_be_moved() -> bool:
	if is_speeding_up:
		return false
	if not item_being_placed.growable:
		return true
	return phase in [Phase.FINISHED_GROWING, Phase.FOOD_HARVESTED]

func _on_move_pressed() -> void:
	$CanvasLayer/Panel2.hide()
	move_requested.emit(self)

func _on_stay_pressed() -> void:
	$CanvasLayer/Panel2.hide()
	if phase == Phase.FOOD_HARVESTED:
		show_info_panel()

func start_carrying():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	$CanvasLayer/Panel.hide()
	$CanvasLayer/Panel2.hide()
	move_to_front()

func after_move():
	item_placed()


#placing food closer for animals to feed
func _on_place_pressed() -> void:
	$CanvasLayer/Panel3.hide()
	interact_requested.emit(self)

func _on_keep_pressed() -> void:
	$CanvasLayer/Panel3.hide()
	show_move_panel()

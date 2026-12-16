extends TextureButton

var item_being_placed: ShopItemsResource

var planted_at_time = 0.0
var fully_grown = false
var growth_stage = -1
var is_speeding_up = false
var saved_entry: Dictionary


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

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
	update_growth()

func update_growth():
	if fully_grown or is_speeding_up or not item_being_placed.growable:
		return
	var stage = GameManager.get_growth_stage(item_being_placed, planted_at_time)
	if stage < 0:
		return
	if stage != growth_stage:
		growth_stage = stage
		texture_normal = item_being_placed.growth_stage_textures[stage]
		var cost = GameManager.calculate_speedup_cost(item_being_placed, planted_at_time)
		$"Panel/Spend EXP?".text = "Spend EXP to speed up growth?"
		$"Panel/EXP Needed".text = "EXP Needed: " + str(cost)
	if stage == item_being_placed.growth_stage_textures.size() - 1:
		fully_grown = true

func _on_pressed() -> void:
	$"Panel/Spend EXP?".text = "Spend EXP to speed up growth?"
	if item_being_placed.growable and !fully_grown and !is_speeding_up and $Panel.visible == false:
		var cost = GameManager.calculate_speedup_cost(item_being_placed, planted_at_time)
		$"Panel/EXP Needed".text = "EXP Needed: " + str(cost)
		$"Panel/EXP Available".text = "EXP Available: " + str(GameManager.lifetime_exp)
		$Panel.show()
	else:
		$Panel.hide()

func _on_yes_pressed() -> void:
	var cost = GameManager.calculate_speedup_cost(item_being_placed, planted_at_time)
	if not GameManager.spend_exp_for_speedup(cost):
		$"Panel/Spend EXP?".text = "Not enough EXP!"
		return
	else:
		$Panel.hide()
		speedup()

func _on_no_pressed() -> void:
	$Panel.hide()

func speedup():
	is_speeding_up = true
	planted_at_time = GameManager.get_time_now() - item_being_placed.grow_duration
	saved_entry["planted_at_time"] = planted_at_time
	GameManager.save_game()
	
	var last_stage = item_being_placed.growth_stage_textures.size() - 1
	for stage in range(growth_stage + 1, last_stage + 1):
		await get_tree().create_timer(1.0).timeout
		growth_stage = stage
		texture_normal = item_being_placed.growth_stage_textures[stage]
	fully_grown = true
	is_speeding_up = false

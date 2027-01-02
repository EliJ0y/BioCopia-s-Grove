extends Resource

class_name AnimalsResource

@export var animal_texture: Texture2D
@export var animal_name: String
@export var animal_type: String
@export var min_wellbeing_threshold: int
@export var item_required: ShopItemsResource
@export var visit_cooldown: int
@export var affection_level: String = "Stranger"
@export var staying_in_grove: bool = false

func get_eat_chance(food_type: String) -> float:
	var diet = animal_type.to_lower()
	var food = food_type.to_lower()
	if diet.begins_with("omni"):
		if food != "liquid":
			return 0.8
	if diet.begins_with("carni"):
		if food == "meat":
			return 0.8
		elif food != "liquid":
			return 0.4
	if diet.begins_with("herbi"):
		if food != "meat" and food != "liquid":
			return 0.8
		elif food != "liquid":
			return 0.4
	return 1.0

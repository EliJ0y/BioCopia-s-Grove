extends Node

@export var exp_levels: Array[ExpLevelsResource]

var current_exp_level = 1
var total_exp: int = 0
var displayed_exp: int = 0
var displayed_level: int = 1
var total_coins: int = 200

var unlocked_items: Array[String]

func add_unlocked_item(unlocked_item: ShopItemsResource):
	if not unlocked_items.has(unlocked_item.item_name):
		unlocked_items.append(unlocked_item.item_name)

func get_exp_needed(level: int) -> int:
	for entry in exp_levels:
		if entry.exp_level == level:
			return entry.exp_needed
	return 0

func add_exp(amount: int):
	total_exp += amount
	while total_exp >= get_exp_needed(current_exp_level) and get_exp_needed(current_exp_level + 1) > 0:
		total_exp -= get_exp_needed(current_exp_level)
		current_exp_level += 1

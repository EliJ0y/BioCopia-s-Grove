extends Node2D

signal shop_opened
signal item_purchased(item: ShopItemsResource)

var plants_shop_items = preload("res://Resources/Plants Shop/plants_shop_items.tres")
var animals_shop_items = preload("res://Resources/Animals Shop/animals_shop_items.tres")

@onready var margin_container: MarginContainer = $"Shop Panel/MarginContainer"
@onready var scroll_container: ScrollContainer = $"Shop Panel/MarginContainer/ScrollContainer"
@onready var grid_container: GridContainer = $"Shop Panel/MarginContainer/ScrollContainer/GridContainer"
@onready var shop_slots = grid_container.get_children()


func _ready() -> void:
	for slot in shop_slots:
		slot.item_purchased.connect(on_item_purchased)

func on_item_purchased(item: ShopItemsResource):
	if GameManager.tutorial_is(GameManager.Tutorial.BUY_PLANT):
		if GameManager.is_plants_shop_item(item):
			GameManager.advance_tutorial()
	if GameManager.tutorial_is(GameManager.Tutorial.BUY_ANIMAL_ITEM):
		if GameManager.is_animals_shop_item(item):
			GameManager.advance_tutorial()
	item_purchased.emit(item)

func _on_shop_icon_pressed() -> void:
	shop_opened.emit()
	$"Shop Panel".visible = true
	$"../Inventory".visible = false
	$"../Grovepedia".visible = false
	$"../Placed Items".visible = false
	$"../Animals".visible = false
	$"../Shovel".visible = false 
	$"../Watering Can".visible = false
	$"../Weather".visible = false

func _on_plant_shop_button_pressed() -> void:
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_PLANTS_SHOP):
		GameManager.advance_tutorial()
	margin_container.visible = true
	show_shop_items(plants_shop_items.items_array)

func _on_animals_shop_button_pressed() -> void:
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_ANIMALS_SHOP):
		GameManager.advance_tutorial()
	margin_container.visible = true
	show_shop_items(animals_shop_items.items_array)

func _on_back_arrow_pressed() -> void:
	if margin_container.visible == true:
		margin_container.visible = false
	else: 
		for slot in shop_slots:
			slot.hide_info_panel()
		$"Shop Panel".visible = false
		$"../Inventory".visible = true
		$"../Grovepedia".visible = true
		$"../Placed Items".visible = true
		$"../Animals".visible = true
		$"../Shovel".visible = true
		$"../Watering Can".visible = true
		$"../Weather".visible = true

func show_shop_items(shop_items: Array):
	for i in shop_slots.size():
		var slot = shop_slots[i]
		if i < shop_items.size():
			var shop_item = shop_items[i]
			slot.visible = true
			slot.get_shop_item(shop_item)
			slot.get_node("Shop Item").texture = shop_item.item_texture
			slot.get_node("Cost Value").text = str(shop_item.item_cost)
			slot.get_node("Item Name BG/Item Name").text = shop_item.item_name
		else:
			slot.visible = false
	scroll_container.scroll_vertical = 0

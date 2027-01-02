extends Control

signal inventory_opened
signal item_to_place(item: ShopItemsResource)

@onready var grid_container: GridContainer = $NinePatchRect/GridContainer
@onready var inventory_slots = grid_container.get_children()

var inventory_items: Array[ShopItemsResource] = []


func _ready() -> void:
	for slot in inventory_slots:
		slot.item_to_place.connect(slot_item_to_place)
	for item_name in GameManager.inventory_items:
		var item = GameManager.get_item(item_name)
		if item != null:
			inventory_items.append(item)
	update_inventory()

func _on_inventory_icon_pressed() -> void:
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_INVENTORY):
		GameManager.advance_tutorial()
	inventory_opened.emit()
	$Background.visible = true
	$NinePatchRect.visible = true
	$"../Shop".visible = false
	$"../Grovepedia".visible = false
	$"../Placed Items".visible = false
	$"../Animals".visible = false
	$"../Shovel".visible = false 
	$"../Watering Can".visible = false
	$"../Weather".visible = false

func _on_back_arrow_pressed() -> void:
	$Background.visible = false
	$NinePatchRect.visible = false
	$"../Shop".visible = true
	$"../Grovepedia".visible = true
	$"../Placed Items".visible = true
	$"../Shovel".visible = true
	$"../Watering Can".visible = true
	$"../Weather".visible = true
	for slot in inventory_slots:
		slot.hide_panel()

func add_inventory_item(item: ShopItemsResource):
	if not has_free_slot():
		return
	inventory_items.append(item)
	GameManager.inventory_items.append(item.item_name)
	update_inventory()
	GameManager.save_game()

func has_free_slot() -> bool:
	return inventory_items.size() < inventory_slots.size()

func update_inventory():
	for i in inventory_slots.size():
		var slot = inventory_slots[i]
		if i < inventory_items.size():
			var inventory_item = inventory_items[i]
			slot.get_inventory_item(inventory_item)
			slot.get_node("Inventory Sprite").texture = inventory_item.item_texture
		else:
			slot.get_inventory_item(null)
			slot.get_node("Inventory Sprite").texture = null

func slot_item_to_place(item: ShopItemsResource):
	for slot in inventory_slots:
		slot.hide_panel()
	$Background.visible = false
	$NinePatchRect.visible = false
	$"../Shop".visible = true
	$"../Grovepedia".visible = true
	$"../Placed Items".visible = true
	$"../Animals".visible = true
	$"../Shovel".visible = true
	$"../Watering Can".visible = true
	$"../Weather".visible = true
	item_to_place.emit(item)

func remove_placed_item(item: ShopItemsResource):
	inventory_items.erase(item)
	GameManager.inventory_items.erase(item.item_name)
	update_inventory()

extends Panel

signal item_purchased(item: ShopItemsResource)

var shop_item: ShopItemsResource

func get_shop_item(item: ShopItemsResource):
	shop_item = item
	$"Info Panel".visible = false
	update_lock()

func update_lock():
	var remaning_levels = GameManager.levels_remaining(shop_item)
	$Locked.visible = remaning_levels > 0
	if remaning_levels > 0:
		$"Locked/Levels Needed".text = "Play " + str(remaning_levels) + " more levels to unlock"

func _on_buy_bg_pressed() -> void:
	if GameManager.total_coins >= shop_item.item_cost:
		GameManager.total_coins -= shop_item.item_cost
		item_purchased.emit(shop_item)

func _on_info_icon_pressed() -> void:
	if $"Info Panel".visible == true:
		$"Info Panel".visible = false
	else:
		$"Info Panel".visible = true

func hide_info_panel():
	$"Info Panel".visible = false

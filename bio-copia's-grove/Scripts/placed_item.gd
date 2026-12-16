extends TextureButton

var item_being_placed: ShopItemsResource

var planted_at_time = 0.0
var fully_grown = false
var growth_stage = -1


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
	if fully_grown or not item_being_placed.growable:
		return
	var stage = GameManager.get_growth_stage(item_being_placed, planted_at_time)
	if stage < 0:
		return
	if stage != growth_stage:
		growth_stage = stage
		texture_normal = item_being_placed.growth_stage_textures[stage]
	if stage == item_being_placed.growth_stage_textures.size() - 1:
		fully_grown = true

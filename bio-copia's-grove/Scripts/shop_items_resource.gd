extends Resource

class_name ShopItemsResource

@export var item_texture: Texture2D
@export var item_cost: int
@export var item_name: String
@export var item_type: String
@export var number_of_uses: int

@export var locked: bool
@export var levels_to_unlock: int

@export var growable: bool
@export var grow_duration: float
@export var growth_stage_textures: Array[Texture2D]

@export var food_growable: bool
@export var food_grow_duration: float
@export var food_growth_stage_textures: Array[Texture2D]
@export var food_item: ShopItemsResource
@export var food_regrow_cost: int

@export var aesthetics_rating: int
@export var visit_chance_boost: int

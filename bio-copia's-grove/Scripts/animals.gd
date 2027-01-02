extends Node2D

@onready var places: Array[TextureButton] = [$"Place 1", $"Place 2", $"Place 3"]

var hearts_duration = 1.0
var hearts_rise = 80.0
var hearts_start_position = {}
var hearts_tween = {}
var place_animals = {}


func _ready() -> void:
	GameManager.visitors_changed.connect(draw_visitors)
	for place in places:
		for node_name in ["Hearts", "Broken Heart"]:
			var heart = place.get_node(node_name)
			heart.hide()
			hearts_start_position[heart] = heart.position
		place.pressed.connect(on_place_pressed.bind(place))
	draw_visitors()

func on_place_pressed(place: TextureButton):
	if not get_parent().try_interact(place, place_animals[place]):
		show_hearts(place)

func show_animal_in(place: TextureButton, animal: AnimalsResource):
	place_animals[place] = animal
	place.texture_normal = animal.animal_texture
	place.show()

func draw_visitors():
	var now = GameManager.get_time_now()
	for place in places:
		place.hide()
	for visit in GameManager.visiting_animals:
		if now >= float(visit["leave_at"]):
			continue
		var animal = GameManager.get_animal(visit["animal"])
		if animal == null:
			continue
		show_animal_in(places[int(visit["place"])], animal)

func show_hearts(place: TextureButton):
	float_up(place.get_node("Hearts"))

func show_broken_heart(place: TextureButton):
	float_up(place.get_node("Broken Heart"))

func float_up(heart: Sprite2D):
	if hearts_tween.has(heart) and hearts_tween[heart].is_valid():
		hearts_tween[heart].kill()
	heart.position = hearts_start_position[heart]
	heart.modulate.a = 1.0
	heart.show()
	var tween = create_tween().set_parallel(true)
	tween.tween_property(heart, "position:y", hearts_start_position[heart].y - hearts_rise, hearts_duration)
	tween.tween_property(heart, "modulate:a", 0.0, hearts_duration)
	tween.chain().tween_callback(heart.hide)
	hearts_tween[heart] = tween

extends Node2D

@onready var places: Array[TextureButton] = [$"Place 1", $"Place 2", $"Place 3"]

var hearts_duration = 1.0
var hearts_rise = 80.0
var hearts_start_position = {}
var hearts_tween = {}


func _ready() -> void:
	GameManager.visitors_changed.connect(draw_visitors)
	for place in places:
		var hearts = place.get_node("Hearts")
		hearts.hide()
		hearts_start_position[place] = hearts.position
		place.pressed.connect(show_hearts.bind(place))
	draw_visitors()

func show_animal_in(place: TextureButton, animal: AnimalsResource):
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
	
	var hearts = place.get_node("Hearts")
	if hearts_tween.has(place) and hearts_tween[place].is_valid():
		hearts_tween[place].kill()
	hearts.position = hearts_start_position[place]
	hearts.modulate.a = 1.0
	hearts.show()
	var tween = create_tween().set_parallel(true)
	tween.tween_property(hearts, "position:y", hearts_start_position[place].y - hearts_rise, hearts_duration)
	tween.tween_property(hearts, "modulate:a", 0.0, hearts_duration)
	tween.chain().tween_callback(hearts.hide)
	hearts_tween[place] = tween

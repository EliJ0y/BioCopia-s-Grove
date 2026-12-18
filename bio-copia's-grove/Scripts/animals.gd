extends Node2D

@onready var places: Array[TextureButton] = [$"Place 1", $"Place 2", $"Place 3"]

func _ready() -> void:
	GameManager.visitors_changed.connect(draw_visitors)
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

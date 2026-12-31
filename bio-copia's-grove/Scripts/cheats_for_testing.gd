extends Node2D

@onready var time_spin_box: SpinBox = $Panel/Counters/SpinBox
@onready var animal_spin_boxes: Array[SpinBox] = [$Panel/Counters/SpinBox2, $Panel/Counters/SpinBox3, $Panel/Counters/SpinBox4]
@onready var infinite_spin_box: SpinBox = $Panel/Counters/SpinBox5


func _ready() -> void:
	setup_box(time_spin_box, 0.0, 5.0, 0.25)
	time_spin_box.value = GameManager.time_speed
	time_spin_box.value_changed.connect(func(v): GameManager.time_speed = v)
	
	for i in animal_spin_boxes.size():
		setup_box(animal_spin_boxes[i], 0, 1, 1)
		var animal_name = GameManager.animals[i].animal_name
		if GameManager.forced_visit_animals.has(animal_name):
			animal_spin_boxes[i].value = 1
		else:
			animal_spin_boxes[i].value = 0
		animal_spin_boxes[i].value_changed.connect(on_animal_box_changed.bind(animal_name))
	
	setup_box(infinite_spin_box, 0, 1, 1)
	if GameManager.infinite_resources:
		infinite_spin_box.value = 1
	else:
		infinite_spin_box.value = 0
	infinite_spin_box.value_changed.connect(func(v): GameManager.infinite_resources = v > 0)


func setup_box(box: SpinBox, min_value: float, max_value: float, step_value: float):
	box.min_value = min_value
	box.max_value = max_value
	box.step = step_value

func on_animal_box_changed(value: float, animal_name: String):
	if value > 0:
		if not GameManager.forced_visit_animals.has(animal_name):
			GameManager.forced_visit_animals.append(animal_name)
	else:
		GameManager.forced_visit_animals.erase(animal_name)


func _on_button_pressed() -> void:
	if $Panel.visible == true:
		$Panel.hide()
	else:
		$Panel.show()

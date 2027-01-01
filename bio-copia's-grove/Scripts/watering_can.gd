extends Node2D

signal watering_mode_toggled(active: bool)
@onready var cursor_watering_can: Sprite2D = $"CanvasLayer/Cursor Watering Can"
@onready var panel: Panel = $CanvasLayer/Panel

var active = false


func _process(delta: float) -> void:
	if active:
		cursor_watering_can.position = get_viewport().get_mouse_position()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_watering_can_pressed() -> void:
	set_active(not active)
	watering_mode_toggled.emit(active)

func set_active(value: bool):
	active = value
	panel.hide()
	update_cursor()

func update_cursor():
	cursor_watering_can.visible = active and not panel.visible
	if cursor_watering_can.visible == true:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_already_watered_panel():
	panel.show()
	update_cursor()

func _on_close_pressed() -> void:
	panel.hide()
	update_cursor()

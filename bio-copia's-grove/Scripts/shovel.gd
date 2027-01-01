extends Node2D

signal dig_mode_toggled(active: bool)
signal dig_confirmed(node)

@onready var cursor_shovel: Sprite2D = $"CanvasLayer/Cursor Shovel"
@onready var panel: Panel = $CanvasLayer/Panel
@onready var refunded_coins: Label = $"CanvasLayer/Panel/Refunded Coins"

var active = false
var pending_node = null


func _process(delta: float) -> void:
	if active:
		cursor_shovel.position = get_viewport().get_mouse_position()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_shovel_pressed() -> void:
	set_active(not active)
	dig_mode_toggled.emit(active)

func set_active(value: bool):
	active = value
	pending_node = null
	panel.hide()
	update_cursor()

func update_cursor():
	var show_shovel = active and not panel.visible
	cursor_shovel.visible = show_shovel
	if show_shovel:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 
func ask_to_dig(node, refund: int):
	pending_node = node
	refunded_coins.text = "You will receive " + str(refund) + " coins back."
	panel.show()
	update_cursor()

func _on_yes_pressed() -> void:
	var node = pending_node
	pending_node = null
	panel.hide()
	update_cursor()
	dig_confirmed.emit(node)

func _on_no_pressed() -> void:
	pending_node = null
	panel.hide()
	update_cursor()

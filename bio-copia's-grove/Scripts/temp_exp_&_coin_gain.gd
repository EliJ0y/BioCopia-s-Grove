extends Node2D

var exp_gain = 0
var coin_gain = 0

func _on_easy_level_pressed() -> void:
	exp_gain = 50
	coin_gain = 10
	update_exp_and_coins(exp_gain, coin_gain)

func _on_normal_level_pressed() -> void:
	exp_gain = 70
	coin_gain = 30
	update_exp_and_coins(exp_gain, coin_gain)

func _on_hard_level_pressed() -> void:
	exp_gain = 100
	coin_gain = 50
	update_exp_and_coins(exp_gain, coin_gain)

func update_exp_and_coins(exp_gain, coin_gain):
	GameManager.current_exp += exp_gain
	GameManager.current_coins += coin_gain

func _on_back_arrow_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/grove.tscn")

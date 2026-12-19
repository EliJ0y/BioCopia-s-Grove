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
	if GameManager.tutorial_is(GameManager.Tutorial.PRESS_LEVEL):
		GameManager.total_coins = 30
		GameManager.advance_tutorial()
	GameManager.levels_played += 1
	GameManager.add_exp(exp_gain)
	GameManager.total_coins += coin_gain
	GameManager.save_game()

func _on_back_arrow_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/grove.tscn")


func _on_wipe_data_button_pressed() -> void:
	if $"Wipe Data Button/Yes".visible == false:
		$"Wipe Data Button/Yes".show()
		$"Wipe Data Button/No".show()
	else:
		$"Wipe Data Button/Yes".hide()
		$"Wipe Data Button/No".hide()


func _on_yes_pressed() -> void:
	GameManager.reset_game()

func _on_no_pressed() -> void:
	$"Wipe Data Button/Yes".hide()
	$"Wipe Data Button/No".hide()

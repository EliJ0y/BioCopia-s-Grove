extends ProgressBar

@onready var exp_increase_delay: ProgressBar = $"Exp Increase Delay"
@onready var timer: Timer = $Timer
@onready var exp_text: Label = $"Exp Text"
@onready var level_text: Label = $"Level Text"

func _ready() -> void:
	setup_exp_bar(GameManager.displayed_exp_level, GameManager.displayed_exp)
	level_text.text = "Level " + str(GameManager.displayed_exp_level)
	await get_tree().create_timer(0.5).timeout
	while GameManager.displayed_exp_level < GameManager.current_exp_level:
		set_exp(max_value)
		await timer.timeout
		GameManager.displayed_exp_level += 1
		setup_exp_bar(GameManager.displayed_exp_level, 0)
		level_text.text = "Level " + str(GameManager.displayed_exp_level)
	set_exp(GameManager.current_exp)
	GameManager.displayed_exp = GameManager.current_exp
	GameManager.save_game()

func setup_exp_bar(level: int, exp_value: int):
	max_value = GameManager.get_exp_needed(level)
	exp_increase_delay.max_value = max_value
	value = exp_value
	exp_increase_delay.value = exp_value
	exp_text.text = str(int(value)) + "/" + str(int(max_value))

func set_exp(new_exp: int):
	var previous_exp = value
	value = min(max_value, new_exp)
	exp_text.text = str(int(value)) + "/" + str(int(max_value))
	if value > previous_exp:
		timer.start()

func _on_timer_timeout() -> void:
	exp_increase_delay.value = value

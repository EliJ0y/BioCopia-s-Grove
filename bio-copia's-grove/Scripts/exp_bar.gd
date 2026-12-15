extends ProgressBar

@onready var exp_increase_delay: ProgressBar = $"Exp Increase Delay"
@onready var timer: Timer = $Timer
@onready var level_text: Label = $"Level Text"

func _ready() -> void:
	setup_exp_bar(GameManager.displayed_level, GameManager.displayed_exp)
	level_text.text = "Level " + str(GameManager.displayed_level)
	await get_tree().create_timer(0.2).timeout
	while GameManager.displayed_level < GameManager.current_exp_level:
		set_exp(max_value)
		await timer.timeout
		GameManager.displayed_level += 1
		setup_exp_bar(GameManager.displayed_level, 0)
		level_text.text = "Level " + str(GameManager.displayed_level)
	set_exp(GameManager.total_exp)
	GameManager.displayed_exp = GameManager.total_exp

func setup_exp_bar(level: int, exp_value: int):
	max_value = GameManager.get_exp_needed(level)
	exp_increase_delay.max_value = max_value
	value = exp_value
	exp_increase_delay.value = exp_value

func set_exp(new_exp: int):
	var previous_exp = value
	value = min(max_value, new_exp)
	if value > previous_exp:
		timer.start()

func _on_timer_timeout() -> void:
	exp_increase_delay.value = value

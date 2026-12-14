extends ProgressBar

@onready var exp_increase_delay: ProgressBar = $"Exp Increase Delay"
@onready var timer: Timer = $Timer

var exp = 0 : set = set_exp

func initiate_exp(current_exp):
	exp = current_exp
	max_value = exp
	value = exp
	exp_increase_delay.max_value = exp
	exp_increase_delay.value = exp

func set_exp(new_exp):
	var previous_exp = exp
	exp = min(max_value, new_exp)
	value = exp
	
	if exp > previous_exp:
		timer.start()

func _on_timer_timeout() -> void:
	exp_increase_delay.value = exp

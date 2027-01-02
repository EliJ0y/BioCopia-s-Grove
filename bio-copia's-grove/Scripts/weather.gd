extends Node2D

signal started_raining

@onready var weather_conditions: Array = [$None, $Sunny, $Rainy, $Windy]

var current_weather: Node2D
var timer = Timer.new()
var fade_time = 1.5

var sun_tween: Tween

var rain_time = 2.5
var rain_distance = 400.0
var rain_end_y = {}
var rain_tweens: Array[Tween]

var wind_time = 2.0
var wind_distance = 300.0
var wind_start_x = {}
var wind_tweens: Array[Tween]


func _ready() -> void:
	for weather in weather_conditions:
		weather.hide()
	for sprite in $Rainy.get_children():
		if not sprite.name.contains("Cloud"):
			rain_end_y[sprite] = sprite.position.y
	for sprite in $Windy.get_children():
		wind_start_x[sprite] = sprite.position.x
	add_child(timer)
	timer.one_shot = true
	timer.timeout.connect(change_weather)
	change_weather()

func change_weather():
	if current_weather:
		var fade_out = create_tween()
		fade_out.tween_property(current_weather, "modulate:a", 0.0, fade_time)
		await fade_out.finished
		current_weather.hide()
	if sun_tween:
		sun_tween.kill()
	for tween in rain_tweens:
		tween.kill()
	rain_tweens.clear()
	for tween in wind_tweens:
		tween.kill()
	wind_tweens.clear()
	
	if current_weather == $None:
		var options = weather_conditions.filter(func(w): return w != $None)
		current_weather = options.pick_random()
	else:
		current_weather = $None
	current_weather.modulate.a = 0.0
	current_weather.show()
	create_tween().tween_property(current_weather, "modulate:a", 1.0, fade_time)
	
	if current_weather == $Sunny:
		start_sun()
	elif current_weather == $Rainy:
		start_rain()
	elif current_weather == $Windy:
		start_wind()
	
	timer.start(randf_range(5.0, 20.0))

func start_sun():
	sun_tween = create_tween()
	sun_tween.tween_property($Sunny/Ray, "modulate:a", randf_range(0.3, 0.7), randf_range(0.5, 1.5))
	sun_tween.tween_callback(start_sun)

func start_rain():
	started_raining.emit()
	GameManager.last_rained_date = Time.get_date_string_from_system()
	GameManager.save_game()
	for drop in rain_end_y:
		var end_y = rain_end_y[drop]
		var start_y = end_y - rain_distance
		drop.position.y = start_y
		drop.modulate.a = 0.0
		
		var tween = create_tween().set_loops()
		tween.tween_property(drop, "position:y", end_y, rain_time).from(start_y)
		tween.parallel().tween_property(drop, "modulate:a", 0.6, 0.2).from(0.0)
		tween.tween_property(drop, "modulate:a", 0.0, 0.2)
		tween.custom_step(randf() * rain_time)
		rain_tweens.append(tween)

func start_wind():
	for gust in wind_start_x:
		var start_x = wind_start_x[gust]
		var end_x = start_x + wind_distance
		gust.position.x = start_x
		gust.modulate.a = 0.0
		
		var tween = create_tween().set_loops()
		tween.tween_property(gust, "position:x", end_x, wind_time).from(start_x)
		tween.parallel().tween_property(gust, "modulate:a", 0.6, 0.5).from(0.0)
		tween.parallel().tween_property(gust, "modulate:a", 0.0, 0.5).set_delay(wind_time - 0.5)
		tween.custom_step(randf() * wind_time)
		wind_tweens.append(tween)

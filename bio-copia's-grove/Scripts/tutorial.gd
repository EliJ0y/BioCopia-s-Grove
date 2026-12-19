extends CanvasLayer

@onready var tutorial_text: Label = $"Tutorial Panel/Tutorial Text"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.tutorial_stage_changed.connect(update_tutorial_panel)
	update_tutorial_panel()

func update_tutorial_panel(stage = null):
	if GameManager.tutorial_is(GameManager.Tutorial.TUTORIAL_FINISHED):
		$".".hide()
	$"Tutorial Panel/Skip Button".hide()
	$"Tutorial Panel/Finish Button".hide()
	var tutorial_stage = GameManager.current_tutorial_stage
	if GameManager.tutorial_is(GameManager.Tutorial.INTRO):
		$".".show()
		$"Tutorial Panel/Skip Button".show()
		tutorial_text.text = "Introduction:\n\n Welcome to your very own grove! Before doing anything here though, you first need to complete some levels. Click that arrow on the top left and click a level."
	
	if GameManager.tutorial_is(GameManager.Tutorial.PRESS_LEVEL):
		$".".hide()
	
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_GROVE):
		$".".show()
		tutorial_text.text = "Completed Level:\n\n Great! Now, go back to the grove by clicking that arrow on the top right."
	
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_PLANTS_SHOP):
		$".".show()
		tutorial_text.text = "Experience, Coins, and the Shop:\n\n Completing levels lets you earn coins to buy items and gain experience to speed up growth. Click on the shop icon at the right and buy a plant from the plants shop!"
	
	if GameManager.tutorial_is(GameManager.Tutorial.BUY_PLANT):
		$".".hide()
	
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_ANIMALS_SHOP):
		$".".show()
		tutorial_text.text = "Both Shops are Important:\n\n You can also use your coins to buy items from the animals shop! Click on the animals shop button and buy an item."
	
	if GameManager.tutorial_is(GameManager.Tutorial.BUY_ANIMAL_ITEM):
		$".".hide()
	
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_GROVEPEDIA):
		$".".show()
		tutorial_text.text = "The Grovepedia:\n\n Buying those two items unlocks their entries in the grovepedia! Press on the arrow at the top left to leave the shop, then the grovepedia book icon at the right."
	
	if GameManager.tutorial_is(GameManager.Tutorial.READ_GROVEPEDIA):
		$".".hide()
	
	if GameManager.tutorial_is(GameManager.Tutorial.GO_TO_INVENTORY):
		$".".show()
		tutorial_text.text = "Placing Items:\n\nRegularly check the grovepedia for information. Moving on, let's go to the inventory. Click the first inventory slot, press yes, then place it in the grove!"
	
	if GameManager.tutorial_is(GameManager.Tutorial.PLACE_ITEM):
		$".".hide()
	
	if GameManager.tutorial_is(GameManager.Tutorial.EXPLANATION):
		$".".show()
		$"Tutorial Panel/Finish Button".show()
		tutorial_text.text = "More Information:\n\n Having many and unique plants raises your grove's wellbeing! The highter it is, the higher the chance for animals to visit. Some animals shop items boost this chance too."

func _on_skip_button_pressed() -> void:
	$".".hide()
	GameManager.skip_or_complete_tutorial()

func _on_finish_button_pressed() -> void:
	$".".hide()
	GameManager.skip_or_complete_tutorial()

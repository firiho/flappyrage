extends Control

var bg_level1: Texture2D = preload("res://art/background/background1.png")
var bg_level2: Texture2D = preload("res://art/background/background5.png")


func _ready() -> void:
	$ClickDetector.pressed.connect(_on_click)
	
	# Display the final score
	var final_score = GameData.last_score if GameData else 0
	$ScoreLabel.text = "Score: " + str(final_score)
	
	# Set background based on level (victory uses level 2 background)
	if GameData and (GameData.game_completed or GameData.current_level == 2):
		$Background.texture = bg_level2
	else:
		$Background.texture = bg_level1
	
	# Show different message based on completion vs death
	if GameData and GameData.game_completed:
		$GameOverImage.visible = false
		$VictoryLabel.visible = true
	else:
		$GameOverImage.visible = true
		$VictoryLabel.visible = false


func _on_click() -> void:
	# Reset score for retry
	GameData.last_score = 0
	GameData.game_completed = false
	
	# Restart from the level the player died on (or level 1 if they won)
	if GameData.game_completed:
		get_tree().change_scene_to_file("res://scenes/level_1.tscn")
	elif GameData.current_level == 2:
		get_tree().change_scene_to_file("res://scenes/level_2.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/level_1.tscn")

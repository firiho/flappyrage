extends Control


func _ready() -> void:
	$ClickDetector.pressed.connect(_on_click)


func _on_click() -> void:
	# Reset score for new game
	GameData.last_score = 0
	GameData.play_door_sound = true  # Flag to play door sound on level start
	get_tree().change_scene_to_file("res://scenes/level_1.tscn")

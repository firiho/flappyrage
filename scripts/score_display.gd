extends Node2D

# Number textures
var number_textures: Array[Texture2D] = []

@onready var score_container: HBoxContainer = $ScoreContainer


func _ready() -> void:
	# Load number textures
	for i in range(10):
		var texture = load("res://ui/numbers/%d.png" % i)
		number_textures.append(texture)
	
	update_score(0)


func update_score(score: int) -> void:
	# Clear existing digits
	for child in score_container.get_children():
		child.queue_free()
	
	# Convert score to string
	var score_str = str(score)
	
	# Add digit sprites
	for digit_char in score_str:
		var digit = int(digit_char)
		var sprite = TextureRect.new()
		sprite.texture = number_textures[digit]
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		sprite.custom_minimum_size = Vector2(18, 28)
		score_container.add_child(sprite)

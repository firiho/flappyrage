extends Area2D

signal level_complete

@export var speed: float = 200.0

# Final door flag - does not move with up/down controls
var is_final_door: bool = false

var sprite: Sprite2D
var sfx_door: AudioStream = preload("res://audio/going_through_the_door.wav")


func _ready() -> void:
	sprite = $Sprite2D
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	position.x -= speed * delta
	
	if position.x < -200:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Play door sound
		var audio = AudioStreamPlayer.new()
		audio.stream = sfx_door
		audio.volume_db = -5.0
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
		level_complete.emit()

extends Area2D

signal collected(effect_type: String, position: Vector2)

@export var speed: float = 180.0

# Effect configuration - can be inverted!
@export var kills_bird: bool = false
@export var increases_size: bool = false
@export var reduces_size: bool = false

# Floating animation
@export var float_amplitude: float = 12.0
@export var float_speed: float = 2.5
var float_time: float = 0.0
var base_y: float = -1.0
var base_y_set: bool = false

var player_ref: Node2D = null

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	float_time = randf() * TAU
	
	if kills_bird:
		add_to_group("hazard")
	else:
		add_to_group("opponent")
	
	# Start flying animation and flip to face left
	if animated_sprite:
		animated_sprite.play("fly")
		animated_sprite.flip_h = true  # Face left (toward player)


func _process(delta: float) -> void:
	if not base_y_set:
		base_y = position.y
		base_y_set = true
	
	position.x -= speed * delta  # Move right to left (toward player)
	float_time += delta * float_speed
	position.y = base_y + sin(float_time) * float_amplitude
	
	if position.x < -100:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Skip if player is dashing
		if body.is_dashing:
			return
		
		var effect = "none"
		if kills_bird:
			effect = "kill"
		elif increases_size:
			effect = "grow"
		elif reduces_size:
			effect = "shrink"
		
		collected.emit(effect, global_position)
		
		if kills_bird:
			body.die()
		if increases_size:
			body.change_size(0.3)
		if reduces_size:
			body.change_size(-0.3)
		
		queue_free()

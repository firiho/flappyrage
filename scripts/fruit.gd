extends Area2D

signal collected(effect_type: String, position: Vector2)

@export var speed: float = 200.0

# Effect configuration
@export var kills_bird: bool = false
@export var increases_size: bool = false
@export var reduces_size: bool = false
@export var gives_points: bool = true
@export var point_value: int = 2
@export var heavy_gravity: bool = false  # Makes gravity stronger when collected

# Floating animation
@export var float_amplitude: float = 8.0
@export var float_speed: float = 3.0
var float_time: float = 0.0
var base_y: float = -1.0
var base_y_set: bool = false

var sprite: Sprite2D
var player_ref: Node2D = null


func _ready() -> void:
	sprite = $Sprite2D
	body_entered.connect(_on_body_entered)
	float_time = randf() * TAU
	
	if kills_bird:
		add_to_group("hazard")
	else:
		add_to_group("collectible")


func _process(delta: float) -> void:
	if not base_y_set:
		base_y = position.y
		base_y_set = true
	
	position.x -= speed * delta  # Move right to left
	float_time += delta * float_speed
	position.y = base_y + sin(float_time) * float_amplitude
	
	if position.x < -100:
		queue_free()


func set_texture(tex: Texture2D) -> void:
	if sprite:
		sprite.texture = tex
	else:
		await ready
		sprite.texture = tex


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		# Skip if player is dashing
		if body.is_dashing:
			return
		
		var effect = "points"
		if kills_bird:
			effect = "kill"
		elif heavy_gravity:
			effect = "heavy"
		elif increases_size:
			effect = "grow"
		elif reduces_size:
			effect = "shrink"
		
		collected.emit(effect, global_position)
		
		if kills_bird:
			body.die()
		if heavy_gravity:
			body.apply_heavy_gravity(3.0)  # Heavy gravity for 3 seconds
		if increases_size:
			body.change_size(0.2)
		if reduces_size:
			body.change_size(-0.2)
		
		queue_free()

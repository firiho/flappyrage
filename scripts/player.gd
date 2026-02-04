extends CharacterBody2D

signal died
signal dashed
signal flapped

# Movement
@export var gravity: float = 1200.0
@export var flap_velocity: float = -400.0
@export var max_fall_speed: float = 600.0
@export var forward_speed: float = 150.0

# Dash
@export var dash_speed: float = 800.0
@export var dash_duration: float = 0.2
@export var dash_cooldown: float = 0.5

# Stop ability
@export var stop_duration: float = 2.0
@export var stop_cooldown: float = 1.0
var is_stopped: bool = false
var can_stop: bool = true
var stop_timer: float = 0.0
var stop_cooldown_timer: float = 0.0
var stop_float_time: float = 0.0
var stop_base_y: float = 0.0

# State
var is_dashing: bool = false
var can_dash: bool = true
var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var is_dead: bool = false
var gravity_reversed: bool = false  # When true, gravity pulls UP and flap_down goes DOWN
var zero_gravity_mode: bool = false  # When true, no gravity - pipes move instead of bird

# Signal for zero gravity mode - tells level to move pipes
signal pipe_shift(amount: float)

# Audio
var sfx_wing: AudioStream = preload("res://audio/wing.wav")
var sfx_swoosh: AudioStream = preload("res://audio/swoosh.wav")
var sfx_hit: AudioStream = preload("res://audio/hit.wav")
var sfx_die: AudioStream = preload("res://audio/die.wav")

# References
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var hitbox: Area2D = $Hitbox
@onready var audio_player: AudioStreamPlayer = $AudioStreamPlayer


func _ready() -> void:
	add_to_group("player")
	
	hitbox.monitoring = false
	hitbox.monitorable = false
	
	# Connect hitbox for dash kills
	hitbox.area_entered.connect(_on_hitbox_area_entered)
	
	# Connect hurtbox for taking damage
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	
	# Start flap animation
	animated_sprite.play("flap")


func _physics_process(delta: float) -> void:
	# Handle dash state
	if is_dashing:
		dash_timer -= delta
		if dash_timer <= 0:
			_end_dash()
	
	# Handle dash cooldown
	if not can_dash:
		dash_cooldown_timer -= delta
		if dash_cooldown_timer <= 0:
			can_dash = true
	
	# Handle stop state
	if is_stopped:
		stop_timer -= delta
		# Subtle floating animation while stopped
		stop_float_time += delta * 2.0
		position.y = stop_base_y + sin(stop_float_time) * 2.0
		velocity = Vector2.ZERO
		if stop_timer <= 0:
			_end_stop()
	
	# Handle stop cooldown
	if not can_stop and not is_stopped:
		stop_cooldown_timer -= delta
		if stop_cooldown_timer <= 0:
			can_stop = true
	
	# Apply gravity when not dashing and not stopped
	if not is_dashing and not is_stopped:
		if zero_gravity_mode:
			# No gravity - bird stays level, velocity Y stays 0
			velocity.y = 0
		elif gravity_reversed:
			velocity.y -= gravity * delta  # Pull UP
			velocity.y = max(velocity.y, -max_fall_speed)
		else:
			velocity.y += gravity * delta  # Pull DOWN
			velocity.y = min(velocity.y, max_fall_speed)
		velocity.x = forward_speed  # Always fly forward
	
	# Handle input
	if Input.is_action_just_pressed("flap") and not is_stopped:
		if zero_gravity_mode:
			# In zero gravity, flap moves pipes DOWN (bird appears to go UP)
			pipe_shift.emit(-100.0)  # Negative = pipes move up, bird appears to go up
			_play_sound(sfx_wing)
		else:
			_flap()
	
	# Handle flap_down input
	if Input.is_action_just_pressed("flap_down") and not is_stopped:
		if zero_gravity_mode:
			# In zero gravity, flap_down moves pipes UP (bird appears to go DOWN)
			pipe_shift.emit(100.0)  # Positive = pipes move down, bird appears to go down
			_play_sound(sfx_wing)
		elif gravity_reversed:
			_flap_down()
	
	if Input.is_action_just_pressed("dash") and can_dash and not is_dashing and not is_stopped:
		_start_dash()
	
	if Input.is_action_just_pressed("stop") and can_stop and not is_stopped and not is_dashing:
		_start_stop()
	
	if not is_stopped:
		move_and_slide()
	
	# Rotate sprite based on velocity
	if not is_stopped:
		animated_sprite.rotation = clamp(velocity.y / 500.0, -0.5, 0.5)
	else:
		animated_sprite.rotation = 0.0


func _flap() -> void:
	velocity.y = flap_velocity
	flapped.emit()
	_play_sound(sfx_wing)


func _flap_down() -> void:
	# Opposite of flap - push downward (used in reversed gravity)
	velocity.y = -flap_velocity  # Positive = down
	flapped.emit()
	_play_sound(sfx_wing)


func _start_dash() -> void:
	is_dashing = true
	can_dash = false
	dash_timer = dash_duration
	dash_cooldown_timer = dash_cooldown
	velocity.x = dash_speed
	velocity.y = 0  # Level out during dash
	
	# Enable hitbox for dash kills
	hitbox.monitoring = true
	hitbox.monitorable = true
	
	# Blink effect
	_do_blink()
	
	_play_sound(sfx_swoosh)
	dashed.emit()


func _do_blink() -> void:
	# Quick blink effect - flash transparent then back
	var tween = create_tween()
	tween.tween_property(animated_sprite, "modulate:a", 0.3, 0.05)
	tween.tween_property(animated_sprite, "modulate:a", 1.0, 0.05)
	tween.tween_property(animated_sprite, "modulate:a", 0.3, 0.05)
	tween.tween_property(animated_sprite, "modulate:a", 1.0, 0.05)


func _end_dash() -> void:
	is_dashing = false
	velocity.x = forward_speed  # Return to normal forward speed
	velocity.x = 0
	
	# Disable hitbox
	hitbox.monitoring = false
	hitbox.monitorable = false


func _start_stop() -> void:
	is_stopped = true
	can_stop = false
	stop_timer = stop_duration
	stop_cooldown_timer = stop_cooldown
	stop_base_y = position.y
	stop_float_time = 0.0
	velocity = Vector2.ZERO


func _end_stop() -> void:
	is_stopped = false


func get_stop_progress() -> float:
	# Returns 0.0 to 1.0 for UI bar (how much stop time is left)
	if is_stopped:
		return stop_timer / stop_duration
	return 0.0


func get_stop_cooldown_progress() -> float:
	# Returns 0.0 to 1.0 for UI bar (cooldown remaining)
	if not can_stop and not is_stopped:
		return stop_cooldown_timer / stop_cooldown
	return 0.0


func is_stop_ready() -> bool:
	return can_stop


func _on_hitbox_area_entered(area: Area2D) -> void:
	# Dash kill - check if it's an enemy
	if area.is_in_group("enemy"):
		area.get_parent().die()


func _on_hurtbox_area_entered(area: Area2D) -> void:
	# Don't take damage while dashing
	if is_dashing:
		return
	
	# Check if it's an enemy or hazard
	if area.is_in_group("enemy") or area.is_in_group("hazard"):
		die()


func die() -> void:
	# Prevent multiple death calls
	if is_dead:
		return
	is_dead = true
	
	# Immediately stop all movement and freeze everything
	set_physics_process(false)
	velocity = Vector2.ZERO
	animated_sprite.stop()
	modulate = Color.RED
	
	# Emit signal immediately so level can freeze too
	died.emit()
	
	# Play sounds (use timer that works while paused)
	_play_sound(sfx_hit)
	var timer = get_tree().create_timer(0.2, true, false, true)  # process_always = true
	await timer.timeout
	_play_sound(sfx_die)


func _play_sound(sound: AudioStream) -> void:
	if audio_player and sound:
		audio_player.stream = sound
		audio_player.play()


func apply_heavy_gravity(duration: float) -> void:
	var original_gravity = gravity
	gravity *= 3.0  # Triple gravity - very aggressive pull down
	
	await get_tree().create_timer(duration).timeout
	gravity = original_gravity


func change_size(amount: float) -> void:
	# Change the player's scale
	var new_scale = scale + Vector2(amount, amount)
	# Clamp to reasonable bounds
	new_scale.x = clamp(new_scale.x, 0.5, 2.5)
	new_scale.y = clamp(new_scale.y, 0.5, 2.5)
	
	# Animate the size change smoothly
	var tween = create_tween()
	tween.tween_property(self, "scale", new_scale, 0.2).set_ease(Tween.EASE_OUT)
	
	# Adjust camera position to compensate for player scale
	# Camera base position is (490, 0) at scale 1.0
	# To keep same world offset, divide by new scale
	var camera = get_node_or_null("Camera2D")
	if camera:
		var base_camera_x = 490.0
		var new_camera_pos = Vector2(base_camera_x / new_scale.x, 0)
		tween.parallel().tween_property(camera, "position", new_camera_pos, 0.2).set_ease(Tween.EASE_OUT)

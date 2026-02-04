extends Node2D

# Audio
var sfx_point: AudioStream = preload("res://audio/point.wav")
var music: AudioStream = preload("res://audio/game_music.mp3")
var sfx_countdown_3: AudioStream = preload("res://audio/countdown_3.wav")
var sfx_countdown_2: AudioStream = preload("res://audio/countdown_2.wav")
var sfx_countdown_1: AudioStream = preload("res://audio/countdown_1.wav")
var sfx_countdown_go: AudioStream = preload("res://audio/countdown_go.wav")
var sfx_door: AudioStream = preload("res://audio/going_through_the_door.wav")
var sfx_get_big: AudioStream = preload("res://audio/get_big.wav")
var sfx_get_small: AudioStream = preload("res://audio/get_small.wav")

# Fruit textures - Good fruits
var good_fruits: Array[Texture2D] = [
	preload("res://art/fruits/apricot.png"),
	preload("res://art/fruits/strawberry.png"),
]

# Fruit textures - Rotten fruits
var rotten_fruits: Array[Texture2D] = [
	preload("res://art/fruits/rotten apple.png"),
	preload("res://art/fruits/moldy orange.png"),
]

# Fruit scene
var fruit_scene: PackedScene = preload("res://scenes/fruit.tscn")

# Opponent scenes
var opponent_scene: PackedScene = preload("res://scenes/opponent.tscn")
var opponent_1_scene: PackedScene = preload("res://scenes/opponent_1.tscn")

# Door scene
var door_scene: PackedScene = preload("res://scenes/door.tscn")

# Score
var score: int = 0
var is_dead: bool = false
var score_timer: float = 0.0
@export var score_per_second: int = 1

# Level configuration
@export var level_number: int = 1
@export var next_scene: String = "res://scenes/level_2.tscn"
var game_started: bool = false
var countdown_timer: float = 3.0

# Pipe spawning
@export var pipe_scene: PackedScene
@export var pipe_spawn_interval_min: float = 1.5
@export var pipe_spawn_interval_max: float = 3.0
@export var pipe_speed: float = 200.0
@export var gap_size_min: float = 150.0
@export var gap_size_max: float = 220.0
@export var gap_y_min: float = 150.0
@export var gap_y_max: float = 550.0
var pipe_timer: float = 0.0
var next_spawn_interval: float = 2.0
var pipes_spawned: int = 0
var pipes_passed: int = 0  # Track how many pipes player has passed
var door_spawned: bool = false
@export var pipes_before_door: int = 5

# Fruit spawning
@export var fruit_spawn_interval_min: float = 1.0
@export var fruit_spawn_interval_max: float = 2.5
@export var fruit_speed: float = 200.0
@export var rotten_fruit_chance: float = 0.25
var fruit_timer: float = 0.0
var next_fruit_spawn: float = 1.5

# Opponent spawning
@export var opponent_spawn_interval_min: float = 3.0
@export var opponent_spawn_interval_max: float = 6.0
@export var opponent_speed: float = 180.0
var opponent_timer: float = 0.0
var next_opponent_spawn: float = 4.0

# Screen bounds for death detection (fixed Y bounds)
@export var top_bound: float = 20.0
@export var bottom_bound: float = 680.0

# References
@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var score_label: Label = $UI/ScoreLabel
@onready var pipes_container: Node2D = $Pipes
@onready var fruits_container: Node2D = $Fruits
@onready var opponents_container: Node2D = $Opponents
@onready var music_player: AudioStreamPlayer = $MusicPlayer
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer
@onready var stop_bar_fill: ColorRect = $UI/StopBarFill
@onready var stop_bar_bg: ColorRect = $UI/StopBarBg
@onready var countdown_label: Label = $UI/CountdownLabel
@onready var progress_bar_fill: ColorRect = $UI/ProgressBarFill
@onready var progress_bar_bg: ColorRect = $UI/ProgressBarBg

const STOP_BAR_WIDTH: float = 150.0
const PROGRESS_BAR_WIDTH: float = 1280.0


func _ready() -> void:
	player.died.connect(_on_player_died)
	player.pipe_shift.connect(_on_pipe_shift)
	_update_score_label()
	
	# Track current level for game over background
	GameData.current_level = level_number
	
	# Play door sound if coming from start screen or previous level
	if GameData.play_door_sound:
		GameData.play_door_sound = false
		_play_sound(sfx_door)
	
	# Carry over score from previous level
	score = GameData.last_score
	# Save checkpoint score at the start of this level
	GameData.level_start_score = score
	_update_score_label()
	
	# Pause player during countdown
	player.set_physics_process(false)
	
	# Show level indicator
	_start_countdown()
	
	# Load pipe scene
	if not pipe_scene:
		pipe_scene = preload("res://scenes/pipe_pair.tscn")


func _start_countdown() -> void:
	countdown_label.text = "LEVEL " + str(level_number)
	countdown_label.visible = true
	
	await get_tree().create_timer(1.5).timeout
	countdown_label.text = "3"
	_play_sound(sfx_countdown_3)
	await get_tree().create_timer(0.7).timeout
	countdown_label.text = "2"
	_play_sound(sfx_countdown_2)
	await get_tree().create_timer(0.7).timeout
	countdown_label.text = "1"
	_play_sound(sfx_countdown_1)
	await get_tree().create_timer(0.7).timeout
	countdown_label.text = "GO!"
	_play_sound(sfx_countdown_go)
	await get_tree().create_timer(0.4).timeout
	countdown_label.visible = false
	
	# Start the game
	game_started = true
	player.set_physics_process(true)
	
	# Level 2: Start with reversed gravity
	if level_number == 2:
		player.gravity_reversed = true
	
	# Start background music
	if music_player:
		music_player.stream = music
		music_player.play()


func _process(delta: float) -> void:
	_update_stop_bar()
	
	if not game_started or is_dead:
		return
	
	_check_bounds()
	
	# Increase score over time
	score_timer += delta
	if score_timer >= 1.0:
		score_timer = 0.0
		add_score(score_per_second)
	
	# Spawn pipes
	pipe_timer += delta
	if pipe_timer >= next_spawn_interval:
		pipe_timer = 0.0
		next_spawn_interval = randf_range(pipe_spawn_interval_min, pipe_spawn_interval_max)
		_spawn_pipe()
	
	# Spawn fruits
	fruit_timer += delta
	if fruit_timer >= next_fruit_spawn:
		fruit_timer = 0.0
		next_fruit_spawn = randf_range(fruit_spawn_interval_min, fruit_spawn_interval_max)
		_spawn_fruit()
	
	# Spawn opponents
	opponent_timer += delta
	if opponent_timer >= next_opponent_spawn:
		opponent_timer = 0.0
		next_opponent_spawn = randf_range(opponent_spawn_interval_min, opponent_spawn_interval_max)
		_spawn_opponent()


func _spawn_pipe() -> void:
	# Check if we should spawn the door instead
	if pipes_spawned >= pipes_before_door:
		if not door_spawned:
			_spawn_door()
		return
	
	var pipe = pipe_scene.instantiate()
	
	# Position pipe ahead of player
	pipe.position.x = player.position.x + 900
	
	# Random gap position and size
	var gap_y = randf_range(gap_y_min, gap_y_max)
	var gap_size = randf_range(gap_size_min, gap_size_max)
	pipe.gap_size = gap_size
	pipe.set_gap_center(gap_y)
	pipe.speed = pipe_speed
	
	# Level-specific trap pipes
	if level_number == 1:
		# Level 1: Pipes 3 and 4 are trap pipes
		if pipes_spawned == 2 or pipes_spawned == 3:
			pipe.is_trap_pipe = true
			pipe.player_ref = player
	elif level_number == 2:
		# Level 2: Pipe 2 is a trap pipe
		if pipes_spawned == 1:
			pipe.is_trap_pipe = true
			pipe.player_ref = player
		# After first pipe, restore normal gravity
		if pipes_spawned == 0:
			# This is the first pipe being spawned, gravity will be restored when scored
			pipe.scored.connect(_on_first_pipe_passed)
	
	# Connect signals
	pipe.scored.connect(_on_pipe_scored)
	
	pipes_container.add_child(pipe)
	pipes_spawned += 1
	_update_progress_bar()


func _spawn_door() -> void:
	door_spawned = true
	
	# Determine door Y position based on mode
	var door_y: float
	if player.zero_gravity_mode:
		# In zero gravity mode, align door with the bird's Y position
		door_y = player.position.y
	else:
		# Random gap position
		door_y = randf_range(gap_y_min, gap_y_max)
	
	# First spawn a pipe pair
	var pipe = pipe_scene.instantiate()
	pipe.position.x = player.position.x + 900
	var gap_size = randf_range(gap_size_min, gap_size_max)
	pipe.gap_size = gap_size
	pipe.set_gap_center(door_y)
	pipe.speed = pipe_speed
	pipe.is_final_door_pipe = true  # Mark as final door pipe so it doesn't move with controls
	pipes_container.add_child(pipe)
	
	# Now spawn the door in the gap of the pipe
	var door = door_scene.instantiate()
	door.position.x = player.position.x + 900  # Same X as the pipe
	door.position.y = door_y  # Aligned with bird in zero gravity, otherwise in gap center
	door.speed = pipe_speed
	door.is_final_door = true  # Mark as final door so it doesn't move with controls
	
	# Connect signal
	door.level_complete.connect(_on_level_complete)
	
	add_child(door)


func _on_level_complete() -> void:
	is_dead = true  # Stop spawning
	GameData.last_score = score
	# Mark as completed (not died) if this is the final level
	GameData.game_completed = (next_scene == "res://scenes/game_over_screen.tscn")
	# Go to next level or game over
	get_tree().change_scene_to_file(next_scene)


func _spawn_fruit() -> void:
	var fruit = fruit_scene.instantiate()
	
	# Position fruit ahead of player at random Y
	fruit.position.x = player.position.x + 900
	fruit.position.y = randf_range(100, 600)
	fruit.speed = fruit_speed
	fruit.player_ref = player
	
	# Decide effect based on rotten chance
	var is_rotten = randf() < rotten_fruit_chance
	if is_rotten:
		fruit.heavy_gravity = true
		fruit.gives_points = false
	else:
		fruit.heavy_gravity = false
		fruit.gives_points = true
	
	# Pick random texture
	var texture: Texture2D
	if is_rotten:
		texture = rotten_fruits[randi() % rotten_fruits.size()]
	else:
		texture = good_fruits[randi() % good_fruits.size()]
	
	fruit.set_texture(texture)
	
	# Connect signal
	fruit.collected.connect(_on_fruit_collected)
	
	fruits_container.add_child(fruit)


func _spawn_opponent() -> void:
	# Randomly pick which opponent type
	var opponent: Node2D
	if randf() < 0.5:
		opponent = opponent_scene.instantiate()  # Increases size
	else:
		opponent = opponent_1_scene.instantiate()  # Reduces size
	
	# Position ahead of player at random Y (flying toward bird)
	opponent.position.x = player.position.x + 900
	opponent.position.y = randf_range(120, 580)
	opponent.speed = opponent_speed
	opponent.player_ref = player
	
	# Connect signal
	opponent.collected.connect(_on_opponent_collected)
	
	opponents_container.add_child(opponent)


func _on_opponent_collected(effect_type: String, pos: Vector2) -> void:
	if effect_type == "grow":
		_spawn_score_popup(pos, "GROW!")
		_play_sound(sfx_get_big)
	elif effect_type == "shrink":
		_spawn_score_popup(pos, "SHRINK!")
		_play_sound(sfx_get_small)


func _on_fruit_collected(effect_type: String, fruit_pos: Vector2) -> void:
	if effect_type == "points" or effect_type == "grow" or effect_type == "shrink":
		add_score(2)
		_spawn_score_popup(fruit_pos, "+2")
		_play_sound(sfx_point)


func _on_pipe_scored(score_position: Vector2) -> void:
	add_score(5)
	_spawn_score_popup(score_position, "+5")
	_play_sound(sfx_point)
	
	# Track pipes passed
	pipes_passed += 1
	
	# Level 2: Enable zero gravity mode after pipe 4
	if level_number == 2 and pipes_passed >= 4 and not player.zero_gravity_mode:
		player.zero_gravity_mode = true
		player.gravity_reversed = false  # Make sure reversed is off


func _on_first_pipe_passed(_score_position: Vector2) -> void:
	# Level 2: Restore normal gravity after passing the first pipe
	if player.gravity_reversed:
		player.gravity_reversed = false


func _on_pipe_shift(amount: float) -> void:
	# In zero gravity mode, move all world objects instead of the player
	# Positive amount = pipes move down (player appears to go up)
	# Negative amount = pipes move up (player appears to go down)
	
	# Move all pipes (except final door pipe)
	for pipe in pipes_container.get_children():
		if pipe.has_method("get") and pipe.get("is_final_door_pipe"):
			continue  # Skip the final door pipe
		pipe.position.y += amount
	
	# Move all fruits
	for fruit in fruits_container.get_children():
		fruit.position.y += amount
		fruit.base_y += amount  # Update base_y for floating animation
	
	# Move all opponents
	for opponent in opponents_container.get_children():
		opponent.position.y += amount
		opponent.base_y += amount  # Update base_y for floating animation


func _spawn_score_popup(pos: Vector2, text: String) -> void:
	var popup = Label.new()
	popup.text = text
	popup.add_theme_font_size_override("font_size", 36)
	popup.add_theme_color_override("font_color", Color(1, 0.85, 0.3))  # Golden orange
	popup.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.05))
	popup.add_theme_constant_override("outline_size", 5)
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.global_position = pos - Vector2(20, 20)
	popup.z_index = 100
	add_child(popup)
	
	# Animate: float up and fade out
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 60, 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tween.chain().tween_callback(popup.queue_free)


func _check_bounds() -> void:
	if not is_instance_valid(player) or is_dead:
		return
	
	var player_pos = player.global_position
	
	# Check if player is out of vertical bounds (top/bottom of screen)
	if player_pos.y < top_bound or player_pos.y > bottom_bound:
		player.die()


func add_score(points: int = 1) -> void:
	score += points
	_update_score_label()


func _update_score_label() -> void:
	score_label.text = str(score)


func _on_player_died() -> void:
	is_dead = true
	
	# Freeze the entire game world immediately
	get_tree().paused = true
	
	# Stop music on death
	if music_player:
		music_player.stop()
	# Reset score to checkpoint (start of current level)
	GameData.last_score = GameData.level_start_score
	GameData.game_completed = false  # Player died, didn't complete
	
	# Wait a moment then go to game over (timer ignores pause)
	var timer = get_tree().create_timer(1.0, true, false, true)  # process_always = true
	await timer.timeout
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/game_over_screen.tscn")


func _play_sound(sound: AudioStream) -> void:
	if sfx_player and sound:
		sfx_player.stream = sound
		sfx_player.play()


func _update_stop_bar() -> void:
	if not stop_bar_fill or not player:
		return
	
	var fill_width: float = 0.0
	
	if player.is_stopped:
		# Show remaining stop time (green bar)
		fill_width = player.get_stop_progress() * STOP_BAR_WIDTH
		stop_bar_fill.color = Color(0.2, 0.9, 0.3, 1.0)  # Green
	elif not player.is_stop_ready():
		# Show cooldown (gray bar filling up)
		fill_width = (1.0 - player.get_stop_cooldown_progress()) * STOP_BAR_WIDTH
		stop_bar_fill.color = Color(0.5, 0.5, 0.5, 0.8)  # Gray
	else:
		# Ready to use (full green bar)
		fill_width = STOP_BAR_WIDTH
		stop_bar_fill.color = Color(0.2, 0.9, 0.3, 1.0)  # Green
	
	stop_bar_fill.offset_right = stop_bar_fill.offset_left + fill_width


func _update_progress_bar() -> void:
	if not progress_bar_fill:
		return
	
	var progress: float = float(pipes_spawned) / float(pipes_before_door)
	progress = clamp(progress, 0.0, 1.0)
	var target_width: float = progress * PROGRESS_BAR_WIDTH
	
	# Determine target color based on progress
	var target_color: Color
	if progress < 0.5:
		target_color = Color(0.2, 0.9, 0.3, 1.0)  # Green
	elif progress < 0.8:
		target_color = Color(0.9, 0.8, 0.2, 1.0)  # Yellow
	else:
		target_color = Color(0.9, 0.5, 0.1, 1.0)  # Orange
	
	# Animate the bar smoothly using a tween
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(progress_bar_fill, "offset_right", target_width, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(progress_bar_fill, "color", target_color, 0.3)

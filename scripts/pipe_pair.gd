extends Node2D

signal scored(score_position: Vector2)
signal hit_player

@export var gap_size: float = 180.0
@export var speed: float = 200.0
@export var pipe_height: float = 320.0

var passed: bool = false
var pending_gap_center: float = -1.0
var gap_center_y: float = 360.0

# Final door pipe - does not move with up/down controls
var is_final_door_pipe: bool = false

# Trap pipe variables
var is_trap_pipe: bool = false
var trap_triggered: bool = false
var trap_closed: bool = false
var trap_reopening: bool = false
var trap_done: bool = false
var trap_reopen_timer: float = 0.0
var original_gap_size: float = 180.0
var player_ref: Node2D = null
const TRAP_TRIGGER_DISTANCE: float = 500.0
const TRAP_CLOSE_SPEED: float = 1000.0
const TRAP_OPEN_SPEED: float = 800.0
const TRAP_REOPEN_DELAY: float = 1.0

var top_pipe: Area2D
var bottom_pipe: Area2D
var score_zone: Area2D


func _ready() -> void:
	top_pipe = $TopPipe
	bottom_pipe = $BottomPipe
	score_zone = $ScoreZone
	
	top_pipe.body_entered.connect(_on_pipe_hit)
	bottom_pipe.body_entered.connect(_on_pipe_hit)
	score_zone.body_entered.connect(_on_score_zone_entered)
	
	# Apply pending gap center if set before ready
	if pending_gap_center >= 0:
		_apply_gap_center(pending_gap_center)


func _process(delta: float) -> void:
	position.x -= speed * delta
	
	# Trap pipe logic (only run if not already done)
	if is_trap_pipe and player_ref and not passed and not trap_done:
		var distance_to_player = global_position.x - player_ref.global_position.x
		
		# Check if player is approaching - trigger the trap
		if not trap_triggered and distance_to_player < TRAP_TRIGGER_DISTANCE and distance_to_player > 0:
			trap_triggered = true
		
		# State 1: Closing the gap
		if trap_triggered and not trap_closed and not trap_reopening:
			gap_size = max(gap_size - TRAP_CLOSE_SPEED * delta, 20.0)
			_update_pipe_positions()
			if gap_size <= 20.0:
				trap_closed = true
				trap_reopen_timer = TRAP_REOPEN_DELAY
		
		# State 2: Waiting to reopen
		if trap_closed and trap_reopen_timer > 0:
			trap_reopen_timer -= delta
			if trap_reopen_timer <= 0:
				trap_closed = false
				trap_reopening = true
		
		# State 3: Reopening the gap
		if trap_reopening:
			gap_size = min(gap_size + TRAP_OPEN_SPEED * delta, original_gap_size)
			_update_pipe_positions()
			if gap_size >= original_gap_size:
				trap_reopening = false
				trap_done = true  # Mark as complete, won't trigger again
	
	# Remove when off screen
	if position.x < -100:
		queue_free()


func set_gap_center(y_center: float) -> void:
	if not is_inside_tree() or top_pipe == null:
		pending_gap_center = y_center
		return
	_apply_gap_center(y_center)


func _apply_gap_center(y_center: float) -> void:
	gap_center_y = y_center
	original_gap_size = gap_size
	_update_pipe_positions()


func _update_pipe_positions() -> void:
	# Position pipes so their edges meet the gap
	var gap_top = gap_center_y - gap_size / 2.0
	var gap_bottom = gap_center_y + gap_size / 2.0
	
	top_pipe.position.y = gap_top - pipe_height / 2.0
	bottom_pipe.position.y = gap_bottom + pipe_height / 2.0
	score_zone.position.y = gap_center_y


func _on_pipe_hit(body: Node2D) -> void:
	if body.is_in_group("player"):
		hit_player.emit()
		body.die()


func _on_score_zone_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not passed:
		passed = true
		scored.emit(score_zone.global_position)

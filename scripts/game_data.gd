extends Node

var last_score: int = 0
var level_start_score: int = 0  # Checkpoint score at start of each level
var game_completed: bool = false  # True if player finished all levels, false if died
var play_door_sound: bool = false  # Flag to play door sound when entering a level
var current_level: int = 1  # Track which level the player is on (for game over background)

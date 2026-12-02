class_name Unit
extends CharacterBody2D

# Stats editable per-character in the Inspector
@export var unit_name: String = "Hero"
@export var max_hp: int = 20
@export var attack_power: int = 5
@export var move_range: int = 4

# Runtime state (changes during battle)
var current_hp: int
var has_moved: bool = false

func _ready():
	current_hp = max_hp

func take_damage(amount: int):
	current_hp = max(0, current_hp - amount)
	if current_hp == 0:
		queue_free() # Removes the unit when defeated

func reset_turn():
	has_moved = false
	modulate = Color.WHITE

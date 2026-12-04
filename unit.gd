class_name Unit
extends CharacterBody2D

@export var unit_name: String = "Hero"
@export var is_enemy: bool = false
@export var max_hp: int = 20
@export var attack_power: int = 5
@export var move_range: int = 4
@export var attack_range: int = 1 # Set to 2 or 3 for Mage/Archer

var current_hp: int
var has_moved: bool = false
var has_acted: bool = false

func _ready():
	current_hp = max_hp

func take_damage(amount: int):
	current_hp = max(0, current_hp - amount)
	print(unit_name, " took ", amount, " dmg! HP: ", current_hp, "/", max_hp)
	
	# Quick red flash so you can see the hit
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.RED, 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
	
	if current_hp == 0:
		print(unit_name, " was defeated!")
		queue_free()

func mark_done():
	has_acted = true
	has_moved = true
	modulate = Color(0.5, 0.5, 0.5) # Dim gray = turn finished

func reset_turn():
	has_moved = false
	has_acted = false
	modulate = Color.WHITE

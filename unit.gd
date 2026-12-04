class_name Unit
extends CharacterBody2D

@export var unit_name: String = "Hero"
@export var is_enemy: bool = false
@export var is_magic: bool = false # Check ON for Mage / magic enemies

@export_group("Stats")
@export var max_hp: int = 20
@export var atk: int = 6
@export var mag: int = 0
@export var def: int = 3
@export var res: int = 1
@export var mov: int = 4
@export var rng: int = 1

var current_hp: int
var has_moved: bool = false
var has_acted: bool = false

func _ready():
	current_hp = max_hp

func calculate_damage_to(defender: Unit) -> int:
	if is_magic:
		return max(1, mag - defender.res)
	else:
		return max(1, atk - defender.def)

func take_damage(amount: int):
	current_hp = max(0, current_hp - amount)
	
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.RED, 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
	
	if current_hp == 0:
		queue_free()

func mark_done():
	has_acted = true
	has_moved = true
	modulate = Color(0.5, 0.5, 0.5)

func reset_turn():
	has_moved = false
	has_acted = false
	modulate = Color.WHITE

extends Control

# Pick your two level scenes directly in the Inspector!
@export_file("*.tscn") var level_1_scene: String
@export_file("*.tscn") var level_2_scene: String

@onready var main_buttons: VBoxContainer = $MainButtons
@onready var level_select: VBoxContainer = $LevelSelect

func _ready():
	main_buttons.visible = true
	level_select.visible = false
	
	$MainButtons/PlayButton.pressed.connect(_on_play_pressed)
	$MainButtons/ExitButton.pressed.connect(_on_exit_pressed)
	
	$LevelSelect/Level1Button.pressed.connect(func(): get_tree().change_scene_to_file("res://level_1.tscn"))
	$LevelSelect/Level2Button.pressed.connect(func(): get_tree().change_scene_to_file("res://level_2.tscn"))
	$LevelSelect/BackButton.pressed.connect(_on_back_pressed)

func _on_play_pressed():
	main_buttons.visible = false
	level_select.visible = true

func _on_back_pressed():
	level_select.visible = false
	main_buttons.visible = true

func _on_exit_pressed():
	get_tree().quit()

func load_level(scene_path: String):
	if scene_path != "":
		get_tree().change_scene_to_file(scene_path)
	else:
		print("Error: Assign the level scene in the Inspector!")

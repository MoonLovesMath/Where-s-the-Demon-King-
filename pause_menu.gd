extends CanvasLayer

@export_file("*.tscn") var main_menu_scene: String = "res://main_menu.tscn"

@onready var pause_button: Button = $PauseButton
@onready var overlay: ColorRect = $Overlay

func _ready():
	layer = 20 # Always on top of HUD and Combat
	process_mode = Node.PROCESS_MODE_ALWAYS # Keeps working while game is paused
	overlay.visible = false

	pause_button.pressed.connect(toggle_pause)
	$Overlay/VBoxContainer/ResumeButton.pressed.connect(toggle_pause)
	$Overlay/VBoxContainer/RestartButton.pressed.connect(_on_restart)
	$Overlay/VBoxContainer/MenuButton.pressed.connect(_on_main_menu)

func toggle_pause():
	var is_paused = not get_tree().paused
	get_tree().paused = is_paused
	overlay.visible = is_paused

func _on_restart():
	get_tree().paused = false # Must unpause before reloading!
	get_tree().reload_current_scene()

func _on_main_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene)

extends Control
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var pause_screen: Control = $PauseScreen

@export var play_button: Button
@export var settings_button: Button
@export var quit_button: Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	settings_menu.back_button.pressed.connect(_on_settings_back_pressed)
	
	play_button.pressed.connect(_on_resume_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Input.is_action_just_pressed("SystemPause"):
		get_tree().paused = !get_tree().paused
		visible = !visible
		pause_screen.visible = true
		settings_menu.visible = false

func _on_resume_pressed() -> void:
	get_tree().paused = !get_tree().paused
	visible = !visible
	print("Resume Pressed")


func _on_settings_pressed() -> void:
	pause_screen.visible = false
	settings_menu.visible = true
	print("Settings Pressed")

func _on_settings_back_pressed():
	print("Settings back pressed");
	settings_menu.visible = false
	pause_screen.visible = true

func _on_quit_pressed():
	get_tree().change_scene_to_file("res://Scenes/Ui/Main_Menu.tscn")

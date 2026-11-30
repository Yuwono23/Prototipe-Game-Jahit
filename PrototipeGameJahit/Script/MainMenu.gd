extends Control

@onready var play_button = $Background/VBoxContainer/Play
@onready var setting_button = $Background/VBoxContainer/Setting
@onready var credit_button = $Background/VBoxContainer/Credits

func _ready():
	AudioManager.play_bgm("ingame")
	play_button.pressed.connect(_on_play_pressed)
	setting_button.pressed.connect(_on_setting_pressed)
	credit_button.pressed.connect(_on_credit_pressed)
	
func _on_play_pressed():
	AudioManager.play_sfx("klik")
	GlobalData.buka_komik(1, "res://Scene/LevelSection.tscn")

func _on_setting_pressed():
	AudioManager.play_sfx("klik")
	get_tree().change_scene_to_file("res://Scene/Setting.tscn")

func _on_credit_pressed():
	AudioManager.play_sfx("klik")
	get_tree().change_scene_to_file("res://Scene/CreditMenu.tscn")

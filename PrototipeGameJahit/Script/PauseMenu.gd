extends Control;

@onready var pause_panel = $"Panel/Panel PauseMenu"
@onready var pause_button = $Panel/HBoxContainer/Button
@onready var play_button = $"Panel/Panel PauseMenu/HBoxContainer/Play"

func _ready():
	# Pause menu disembunyikan ketika game mulai
	pause_panel.visible = false
	
	# Supaya PauseMenu tetap bisa menerima input
	# walaupun game sedang di-pause
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Hubungkan tombol menu
	pause_button.pressed.connect(toggle_pause)
	play_button.pressed.connect(resume_game)


func toggle_pause():
	if get_tree().paused:
		resume_game()
	else:
		pause_game()


func pause_game():
	# Sembunyikan tombol pause
	pause_button.visible = false
	
	# Tampilkan panel pause
	pause_panel.visible = true
	
	# Pause game
	get_tree().paused = true


func resume_game():
	# Sembunyikan panel pause
	pause_panel.visible = false
	
	# Tampilkan tombol pause lagi
	pause_button.visible = true
	
	# Jalankan game lagi
	get_tree().paused = false

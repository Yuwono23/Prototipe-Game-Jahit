extends Control

@onready var back_button: Button =$BackButton/Button
@onready var levels = [
	$Section1,
	$Section2,
	$Section3,
	$Section4
]

var back_tween: Tween

func _ready() -> void:
	update_levels()
	back_button.mouse_entered.connect(_on_back_hover)
	back_button.mouse_exited.connect(_on_back_exit)
	back_button.pressed.connect(_on_back_pressed)

	for i in range(levels.size()):
		levels[i].pressed.connect(
			_on_level_pressed.bind(i + 1)
		)
	

func update_levels() -> void:
	for i in range(levels.size()):
		var level_id = i + 1
		var unlocked = GameProgress.is_level_unlocked(level_id)

		levels[i].disabled = not unlocked

		var lock_icon = levels[i].get_node_or_null("LockIcon")

		if lock_icon != null:
			lock_icon.visible = not unlocked


func _on_level_pressed(level_id: int) -> void:
	if not GameProgress.is_level_unlocked(level_id):
		return

	GameProgress.selected_level = level_id

	print("Memulai Level: ", level_id)

	get_tree().change_scene_to_file(
        "res://Scene/KumpulKancing.tscn"
	)

func _on_back_hover() -> void:
	animate_back(Vector2(1.1, 1.1))


func _on_back_exit() -> void:
	animate_back(Vector2.ONE)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(
        "res://Scene/MainMenu.tscn"
	)
	
func animate_back(target_scale: Vector2) -> void:
	if back_tween and back_tween.is_running():
		back_tween.kill()

	back_tween = create_tween()

	back_tween.tween_property(
		back_button,
		"scale",
		target_scale,
		0.15
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

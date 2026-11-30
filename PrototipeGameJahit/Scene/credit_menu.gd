extends Control

@onready var credit_image: TextureRect = $TextureRect2
@onready var back_button: Button = $Button

var credit_tween: Tween
var back_tween: Tween

func _ready() -> void:
	await get_tree().process_frame

	back_button.pivot_offset = back_button.size / 2

	back_button.mouse_entered.connect(_on_back_hover)
	back_button.mouse_exited.connect(_on_back_exit)
	back_button.pressed.connect(_on_back_pressed)

	start_credit_animation()

func start_credit_animation() -> void:
	await get_tree().process_frame

	var viewport_size = get_viewport_rect().size
	var image_width = credit_image.size.x
	var image_height = credit_image.size.y

	var center_x = (viewport_size.x - image_width) / 2

	credit_tween = create_tween()
	credit_tween.set_loops()

	credit_tween.tween_callback(
		func():
			credit_image.position = Vector2(
				center_x,
				viewport_size.y
			)
	)

	credit_tween.tween_property(
		credit_image,
		"position",
		Vector2(center_x, -image_height),
		20.0
	).set_trans(Tween.TRANS_LINEAR)


#func _on_back_pressed() -> void:
	#if credit_tween:
		#credit_tween.kill()
#
	#get_tree().change_scene_to_file(
		#"res://Scene/MainMenu.tscn"
	#)

func animate_back(target_scale: Vector2, duration: float = 0.15) -> void:
	if back_tween and back_tween.is_running():
		back_tween.kill()

	back_tween = create_tween()

	back_tween.tween_property(
		back_button,
		"scale",
		target_scale,
		duration
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_back_hover() -> void:
	animate_back(Vector2(1.12, 1.12))


func _on_back_exit() -> void:
	animate_back(Vector2.ONE)


func _on_back_pressed() -> void:
	back_button.disabled = true

	if back_tween and back_tween.is_running():
		back_tween.kill()

	back_tween = create_tween()

	back_tween.tween_property(
		back_button,
		"scale",
		Vector2(0.85, 0.85),
		0.08
	)

	back_tween.tween_property(
		back_button,
		"scale",
		Vector2.ZERO,
		0.12
	)

	await back_tween.finished

	if credit_tween:
		credit_tween.kill()

	get_tree().change_scene_to_file(
        "res://Scene/MainMenu.tscn"
	)

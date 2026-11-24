extends Node

const MAX_LEVEL := 2
const SAVE_PATH := "user://progress.cfg"

var selected_level: int = 1
var unlocked_level: int = 1


func _ready() -> void:
	load_progress()


func is_level_unlocked(level_id: int) -> bool:
	return level_id <= unlocked_level


func complete_level(level_id: int) -> void:
	if level_id < 1 or level_id > MAX_LEVEL:
		return

	if level_id == unlocked_level and unlocked_level < MAX_LEVEL:
		unlocked_level += 1

	save_progress()


func save_progress() -> void:
	var config = ConfigFile.new()

	config.set_value(
		"progress",
		"unlocked_level",
		unlocked_level
	)

	var error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Gagal menyimpan progress!")


func load_progress() -> void:
	var config = ConfigFile.new()

	var error = config.load(SAVE_PATH)

	if error != OK:
		unlocked_level = 1
		return

	unlocked_level = clamp(
		config.get_value("progress", "unlocked_level", 1),
		1,
		MAX_LEVEL
	)

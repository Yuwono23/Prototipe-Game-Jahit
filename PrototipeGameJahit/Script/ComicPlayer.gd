extends Control

@export_category("Koleksi Slide Komik")
@export var komik_1: Array[Texture2D] = [] # Intro setelah Main Menu
@export var komik_2: Array[Texture2D] = [] # Pengantar sebelum Level Tutorial

@onready var tampilan_komik: TextureRect = $TampilanKomik
@onready var tombol_skip: Button = $TombolSkip

var daftar_slide_aktif: Array[Texture2D] = []
var indeks_slide: int = 0
var sedang_transisi: bool = false

func _ready() -> void:
	if tombol_skip:
		tombol_skip.pressed.connect(_selesai_komik)
	
	# Muat daftar gambar komik sesuai comic_id dari GlobalData
	match GlobalData.comic_id:
		1:
			daftar_slide_aktif = komik_1
		2:
			daftar_slide_aktif = komik_2
		_:
			daftar_slide_aktif = []
	
	# Jika slot komik masih kosong (belum diisi aset), langsung lanjut agar tidak stuck
	if daftar_slide_aktif.is_empty():
		push_warning("ComicPlayer: Slide komik untuk ID " + str(GlobalData.comic_id) + " kosong!")
		_selesai_komik()
		return
	
	indeks_slide = 0
	_tampilkan_slide(indeks_slide)

func _tampilkan_slide(idx: int) -> void:
	sedang_transisi = true
	tampilan_komik.texture = daftar_slide_aktif[idx]
	tampilan_komik.modulate.a = 0.0
	
	var tween = create_tween()
	tween.tween_property(tampilan_komik, "modulate:a", 1.0, 0.25)
	await tween.finished
	sedang_transisi = false

func _input(event: InputEvent) -> void:
	if sedang_transisi or daftar_slide_aktif.is_empty():
		return
		
	var lanjut = event.is_action_pressed("ui_accept") or \
				 (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or \
				 (event is InputEventScreenTouch and event.pressed)
				
	if lanjut:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("klik")
		indeks_slide += 1
		
		if indeks_slide < daftar_slide_aktif.size():
			_tampilkan_slide(indeks_slide)
		else:
			_selesai_komik()

func _selesai_komik() -> void:
	if sedang_transisi and not daftar_slide_aktif.is_empty():
		return
	sedang_transisi = true
	
	if GlobalData.next_scene_path.is_empty():
		push_error("ComicPlayer: next_scene_path kosong! Kembali ke MainMenu.")
		get_tree().change_scene_to_file("res://Scene/MainMenu.tscn")
	else:
		get_tree().change_scene_to_file(GlobalData.next_scene_path)

extends Control

signal minigame_selesai(sukses: bool)

@onready var bar_ketenangan = $BarKetenangan
@onready var wadah_jarum = $WadahJarum
@onready var sprite_jarum: Sprite2D = $WadahJarum/GambarJarum
@onready var sprite_benang: Sprite2D = $WadahJarum/GambarBenang
@onready var timer_global = $TimerGlobal
@onready var node_hint = $HintOverlay

@onready var bola_mata: Control = $WajahPatch/BolaMata

@export var durasi_waktu: float = 10.0
@export var ketenangan_berkurang_per_detik: float = 25.0
@export var tambah_ketenangan_per_tap: float = 10.0

@export_category("Pengaturan Gerak & Getaran")
@export var getaran_maksimal_jarum: float = 16.0
@export var getaran_maksimal_benang: float = 24.0
@export var getaran_maksimal_mata: float = 10.0
@export var titik_temu_lokal: Vector2 = Vector2(650.0, 620.0) # Titik pertemuan akhir di dalam WadahJarum
@export var offset_akhir_benang: Vector2 = Vector2(-120.0, 210.0) # Koreksi agar ujung benang pas di lubang jarum
@export var faktor_mata_ikut_tangan: float = 0.35

var game_aktif: bool = false
var posisi_awal_jarum: Vector2
var posisi_awal_benang: Vector2
var posisi_awal_mata: Vector2

func _ready():
	posisi_awal_jarum = sprite_jarum.position
	posisi_awal_benang = sprite_benang.position
	posisi_awal_mata = bola_mata.position
	
	timer_global.waktu_habis.connect(_kalah)
	bar_ketenangan.value = 0
	bar_ketenangan.max_value = 150
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _mulai_minigame():
	timer_global.mulai_timer(durasi_waktu)
	game_aktif = true

func _process(delta):
	if not game_aktif: return
		
	if bar_ketenangan.value > 0:
		bar_ketenangan.value -= ketenangan_berkurang_per_detik * delta
		
	_perbarui_posisi_dan_getaran()

func _perbarui_posisi_dan_getaran():
	var rasio_tenang = clamp(bar_ketenangan.value / max(1.0, bar_ketenangan.max_value), 0.0, 1.0)
	var level_stres = 1.0 - rasio_tenang
	
	# Jarum menuju titik_temu_lokal, tangan menuju titik_temu_lokal + offset_akhir_benang
	var tujuan_akhir_jarum = titik_temu_lokal
	var tujuan_akhir_benang = titik_temu_lokal + offset_akhir_benang
	
	var target_jarum = posisi_awal_jarum.lerp(tujuan_akhir_jarum, rasio_tenang)
	var target_benang = posisi_awal_benang.lerp(tujuan_akhir_benang, rasio_tenang)
	
	var getar_jarum = Vector2.ZERO
	var getar_benang = Vector2.ZERO
	var getar_mata = Vector2.ZERO
	
	if level_stres > 0.02:
		getar_jarum = Vector2(
			randf_range(-1.0, 1.0) * getaran_maksimal_jarum * level_stres,
			randf_range(-1.0, 1.0) * getaran_maksimal_jarum * level_stres
		)
		getar_benang = Vector2(
			randf_range(-1.0, 1.0) * getaran_maksimal_benang * level_stres,
			randf_range(-1.0, 1.0) * getaran_maksimal_benang * level_stres
		)
		getar_mata = Vector2(
			randf_range(-1.0, 1.0) * getaran_maksimal_mata * level_stres,
			randf_range(-1.0, 1.0) * getaran_maksimal_mata * level_stres
		)
	
	sprite_jarum.position = target_jarum + getar_jarum
	sprite_benang.position = target_benang + getar_benang
	
	# Mata Patch mengikuti perpindahan tangan + getarannya
	var perpindahan_tangan = sprite_benang.position - posisi_awal_benang
	bola_mata.position = posisi_awal_mata + (perpindahan_tangan * faktor_mata_ikut_tangan) + getar_mata

func _input(event):
	if not game_aktif: return
	
	var ditekan = event.is_action_pressed("ui_accept") or \
				  (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or \
				  (event is InputEventScreenTouch and event.pressed)
	
	if ditekan:
		get_viewport().set_input_as_handled()
		bar_ketenangan.value += tambah_ketenangan_per_tap
		
		var rasio_tenang = bar_ketenangan.value / max(1.0, bar_ketenangan.max_value)
		AudioManager.play_sfx("klik", -2.0, 0.85 + (rasio_tenang * 0.4))
		Juice.pop(bar_ketenangan, 1.08, 0.16)
		Juice.flash(bar_ketenangan, Color(1.3, 1.6, 1.4, 1.0), 0.14)
		
		if bar_ketenangan.value >= bar_ketenangan.max_value:
			_menang()
	
func _menang():
	if not game_aktif: return
	game_aktif = false
	
	# Kunci posisi akhir tepat saat benang masuk ke jarum tanpa getaran
	bar_ketenangan.value = bar_ketenangan.max_value
	_perbarui_posisi_dan_getaran()
	
	timer_global.hentikan_timer()
	AudioManager.play_sfx("benar")

	var pusat_layar = get_viewport_rect().size * 0.5
	Juice.pop(bar_ketenangan, 1.2, 0.3)
	Juice.sparkle(self, pusat_layar, Color(1.0, 0.9, 0.3), 26)
	Juice.teks_melayang(self, pusat_layar - Vector2(0, 60), "MASUK!", Color(0.35, 1.0, 0.45))
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	AudioManager.play_sfx("salah")
	Juice.shake(self, 16.0, 0.3)
	Juice.flash(bar_ketenangan, Color(1.8, 0.4, 0.4, 1.0), 0.25)
	minigame_selesai.emit(false)

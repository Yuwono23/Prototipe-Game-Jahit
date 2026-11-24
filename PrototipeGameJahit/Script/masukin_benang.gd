extends Control

signal minigame_selesai(sukses: bool)

@onready var bar_ketenangan = $BarKetenangan
@onready var wadah_jarum = $WadahJarum
@onready var timer_global = $TimerGlobal
@onready var node_hint = $HintOverlay

@export var durasi_waktu: float = 10.0
@export var ketenangan_berkurang_per_detik: float = 25.0
@export var tambah_ketenangan_per_tap: float = 10

var game_aktif: bool = false
var posisi_awal_jarum: Vector2


func _ready():
	posisi_awal_jarum = wadah_jarum.position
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
		
	_aplikasikan_getaran()

func _aplikasikan_getaran():
	var level_stres = 1.0 - (bar_ketenangan.value / bar_ketenangan.max_value)
	var intensitas_maksimal = 20.0
	
	if level_stres > 0.05:
		var getaran_acak_x = randf_range(-1.0, 1.0) * intensitas_maksimal * level_stres
		var getaran_acak_y = randf_range(-1.0, 1.0) * intensitas_maksimal * level_stres
		wadah_jarum.position = posisi_awal_jarum + Vector2(getaran_acak_x, getaran_acak_y)
	else:
		wadah_jarum.position = posisi_awal_jarum

func _input(event):
	
	if not game_aktif: return
	
	var ditekan = event.is_action_pressed("ui_accept") or \
				  (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or \
				  (event is InputEventScreenTouch and event.pressed)
	
	if ditekan:
		get_viewport().set_input_as_handled()
		bar_ketenangan.value += tambah_ketenangan_per_tap
		
		if bar_ketenangan.value >= bar_ketenangan.max_value:
			_menang()
	var rasio_tenang = bar_ketenangan.value / max(1.0, bar_ketenangan.max_value)
	AudioManager.play_sfx("klik", -2.0, 0.85 + (rasio_tenang * 0.4))
	Juice.pop(bar_ketenangan, 1.08, 0.16)
	Juice.flash(bar_ketenangan, Color(1.3, 1.6, 1.4, 1.0), 0.14)
	
func _menang():
	if not game_aktif: return
	game_aktif = false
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

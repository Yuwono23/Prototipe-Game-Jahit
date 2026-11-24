extends Control

@onready var jalur_biru = $JalurBiru
@onready var bar_hijau = $JalurBiru/BarHijau
@onready var jarum = $JalurBiru/Jarum
@onready var bar_progres = $BarProgres
@onready var timer_global = $TimerGlobal
@onready var animasi_patch = $AnimasiPatch
@onready var node_hint = $HintOverlay

@export var gravitasi = 1200.0
@export var daya_angkat = -2500.0
@export var kecepatan_isi = 25.0
@export var kecepatan_turun = 15.0
@export var durasi_waktu: float = 10.0
@export var kecepatan_jarum = 280.0

signal minigame_selesai(sukses: bool)

var kecepatan_bar = 0.0
var progres_jahit = 30.0
var target_y_jarum = 0.0
var waktu_pindah_jarum = 0.0
var game_aktif = false
var layar_sedang_disentuh = false
var timer_percikan = 0.0

func _ready():
	timer_global.waktu_habis.connect(_kalah)
	bar_progres.value = progres_jahit
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _mulai_minigame():
	game_aktif = true
	layar_sedang_disentuh = false
	_acak_posisi_jarum()
	timer_global.mulai_timer(durasi_waktu)
	AudioManager.play_sfx_loop("jahit", -2.0)

func _input(event):
	if not game_aktif: return
	if event is InputEventScreenTouch:
		layar_sedang_disentuh = event.pressed
	
func _process(delta):
	if not game_aktif: return
	
	var menekan_input = Input.is_action_pressed("ui_accept") or \
						Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or \
						layar_sedang_disentuh
						
	if menekan_input:
		kecepatan_bar += daya_angkat * delta
	else:
		kecepatan_bar += gravitasi * delta

	bar_hijau.position.y += kecepatan_bar * delta

	var batas_bawah_bar = jalur_biru.size.y - bar_hijau.size.y
	if bar_hijau.position.y < 0:
		bar_hijau.position.y = 0
		kecepatan_bar = 0
	elif bar_hijau.position.y > batas_bawah_bar:
		bar_hijau.position.y = batas_bawah_bar
		kecepatan_bar = 0
		
	waktu_pindah_jarum -= delta
	if waktu_pindah_jarum <= 0:
		_acak_posisi_jarum()

	jarum.position.y = move_toward(jarum.position.y, target_y_jarum, kecepatan_jarum * delta)
	_cek_progres(delta)

func _cek_progres(delta):
	var pusat_jarum = jarum.position.y + (jarum.size.y / 2.0)
	var atas_bar = bar_hijau.position.y
	var bawah_bar = bar_hijau.position.y + bar_hijau.size.y

	if pusat_jarum >= atas_bar and pusat_jarum <= bawah_bar:
		progres_jahit += kecepatan_isi * delta
		bar_hijau.color = Color(0.1, 1.0, 0.2)
		bar_progres.modulate = Color(0.5, 1.2, 0.5)
		
		# Percikan halus berkala saat jarum berada di dalam area aman
		timer_percikan -= delta
		if timer_percikan <= 0.0:
			timer_percikan = 0.22
			Juice.sparkle(self, jarum.global_position + jarum.size * 0.5, Color(0.4, 1.0, 0.5), 6)
			
		if animasi_patch.animation != "normal":
			animasi_patch.play("normal")
	else:
		progres_jahit -= kecepatan_turun * delta
		bar_hijau.color = Color(0.9, 0.45, 0.35)
		bar_progres.modulate = Color(1.2, 0.6, 0.6)
		if animasi_patch.animation != "khawatir":
			animasi_patch.play("khawatir")

	progres_jahit = clamp(progres_jahit, 0, 100)
	bar_progres.value = progres_jahit

	if progres_jahit >= 100:
		_menang()
	elif progres_jahit <= 0:
		_kalah()

func _acak_posisi_jarum():
	var batas_bawah_jarum = jalur_biru.size.y - jarum.size.y
	target_y_jarum = randf_range(0.0, batas_bawah_jarum)
	waktu_pindah_jarum = randf_range(0.6, 1.5) 

func _menang():
	if not game_aktif: return
	game_aktif = false
	timer_global.hentikan_timer()
	AudioManager.stop_sfx_loop("jahit")
	AudioManager.play_sfx("benar")
	
	var pos_progres = bar_progres.global_position + bar_progres.size * 0.5
	Juice.pop(bar_progres, 1.15, 0.3)
	Juice.sparkle(self, pos_progres, Color(1.0, 0.9, 0.3), 26)
	Juice.teks_melayang(self, pos_progres - Vector2(80, 0), "RAPI!", Color(0.35, 1.0, 0.45))
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	timer_global.hentikan_timer()
	AudioManager.stop_sfx_loop("jahit")
	AudioManager.play_sfx("salah")
	animasi_patch.play("shock")
	
	Juice.shake(jalur_biru, 16.0, 0.3)
	Juice.flash(jalur_biru, Color(1.8, 0.4, 0.4, 1.0), 0.25)
	minigame_selesai.emit(false)

func _exit_tree():
	AudioManager.stop_sfx_loop("jahit")

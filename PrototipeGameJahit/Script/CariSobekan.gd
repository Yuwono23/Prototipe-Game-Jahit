extends Control

signal minigame_selesai(sukses: bool)

@export var scene_sobekan: PackedScene
@export var daftar_tekstur_sobekan: Array[Texture2D] = []
@export var daftar_tekstur_penanda: Array[Texture2D] = []
@export var durasi_waktu: float = 15.0
@export var target_sobekan: int = 4

@onready var wadah_titik = $Baju/WadahTitik
@onready var timer_global = $TimerGlobal
@onready var node_hint = $HintOverlay

var jumlah_ditemukan: int = 0
var game_aktif: bool = false

func _ready():
	timer_global.waktu_habis.connect(_kalah)
	_sebar_sobekan()
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _sebar_sobekan():
	var semua_titik = wadah_titik.get_children()
	semua_titik.shuffle() 
	target_sobekan = min(target_sobekan, semua_titik.size())
	
	for i in range(target_sobekan):
		var titik_lokasi = semua_titik[i]
		var sobekan_baru = scene_sobekan.instantiate()
		titik_lokasi.add_child(sobekan_baru)
		
		# Pilih bentuk sobekan & penanda yang berpasangan secara acak
		if daftar_tekstur_sobekan.size() > 0:
			var idx = randi() % daftar_tekstur_sobekan.size()
			var tex_s = daftar_tekstur_sobekan[idx]
			var tex_p = daftar_tekstur_penanda[idx] if idx < daftar_tekstur_penanda.size() else null
			sobekan_baru.setup(tex_s, tex_p)
			
		sobekan_baru.position = -sobekan_baru.size / 2.0
		sobekan_baru.sobekan_ditekan.connect(_cek_progres)

func _mulai_minigame():
	game_aktif = true
	timer_global.mulai_timer(durasi_waktu)

func _cek_progres():
	if not game_aktif: return
	jumlah_ditemukan += 1
	if jumlah_ditemukan >= target_sobekan:
		_menang()

func _menang():
	if not game_aktif: return
	game_aktif = false
	timer_global.hentikan_timer()
	AudioManager.play_sfx("benar")
	
	var pusat_layar = get_viewport_rect().size * 0.5
	Juice.sparkle(self, pusat_layar, Color(1.0, 0.9, 0.3), 28)
	Juice.teks_melayang(self, pusat_layar, "SEMUA TERTANDAI!", Color(0.35, 1.0, 0.45))
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	AudioManager.play_sfx("salah")
	Juice.shake(self, 16.0, 0.3)
	Juice.teks_melayang(self, get_viewport_rect().size * 0.5, "WAKTU HABIS!", Color(1.0, 0.3, 0.3))
	minigame_selesai.emit(false)

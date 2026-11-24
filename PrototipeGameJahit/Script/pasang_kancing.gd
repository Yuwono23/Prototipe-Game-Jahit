extends Control

signal minigame_selesai(sukses: bool)

enum Arah { ATAS, BAWAH, KIRI, KANAN }

@onready var timer_global = $TimerGlobal
@onready var panah_target = $WadahPanah/PanahTarget.get_children()
@onready var panah_pemain = $WadahPanah/PanahPemain.get_children()
@onready var gambar_kancing = $Kancing
@onready var node_hint = $HintOverlay

@export var tekstur_hitam_atas: Texture2D
@export var tekstur_putih_atas: Texture2D
@export var tahapan_tekstur_kancing: Array[Texture2D] = []
@export var total_ronde: int = 3
@export var durasi_waktu: float = 15.0

var ronde_saat_ini: int = 0
var urutan_target: Array[Arah] = []
var indeks_input_sekarang: int = 0
var game_aktif: bool = false

var posisi_awal_swipe: Vector2
var sedang_swipe: bool = false
var minimal_jarak_swipe: float = 60.0

func _ready():
	timer_global.waktu_habis.connect(_kalah)
	
	gambar_kancing.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gambar_kancing.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gambar_kancing.flip_h = false
	gambar_kancing.flip_v = false
	_perbarui_tampilan_kancing(0)
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _mulai_minigame():
	ronde_saat_ini = 0
	_perbarui_tampilan_kancing(0)
	timer_global.mulai_timer(durasi_waktu)
	game_aktif = true
	_buat_ronde_baru()

func _perbarui_tampilan_kancing(indeks_tahap: int):
	if tahapan_tekstur_kancing.is_empty():
		return
	var idx_aman = clamp(indeks_tahap, 0, tahapan_tekstur_kancing.size() - 1)
	gambar_kancing.texture = tahapan_tekstur_kancing[idx_aman]

func _buat_ronde_baru():
	indeks_input_sekarang = 0
	urutan_target.clear()
	
	for kotak_pemain in panah_pemain:
		kotak_pemain.texture = null
		
	await get_tree().process_frame
		
	for i in range(4):
		var arah_acak = Arah.values()[randi() % Arah.size()]
		urutan_target.append(arah_acak)
		
		var kotak_target = panah_target[i] as TextureRect
		kotak_target.texture = tekstur_hitam_atas
		kotak_target.pivot_offset = kotak_target.size / 2.0
		kotak_target.rotation_degrees = _dapatkan_derajat_rotasi(arah_acak)
		Juice.pop(kotak_target, 1.15, 0.2)

func _input(event):
	if not game_aktif: return
	
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.is_pressed():
			sedang_swipe = true
			posisi_awal_swipe = event.position
		else:
			sedang_swipe = false
			
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		if sedang_swipe:
			var vektor_geser = event.position - posisi_awal_swipe
			if vektor_geser.length() > minimal_jarak_swipe:
				_proses_arah_swipe(vektor_geser)
				sedang_swipe = false 

func _proses_arah_swipe(vektor_swipe: Vector2):
	var arah_usapan: Arah
	if abs(vektor_swipe.x) > abs(vektor_swipe.y):
		arah_usapan = Arah.KANAN if vektor_swipe.x > 0 else Arah.KIRI
	else:
		arah_usapan = Arah.BAWAH if vektor_swipe.y > 0 else Arah.ATAS
		
	_cek_jawaban(arah_usapan)

func _cek_jawaban(arah_ditebak: Arah):
	if arah_ditebak == urutan_target[indeks_input_sekarang]:
		var kotak_pemain = panah_pemain[indeks_input_sekarang] as TextureRect
		kotak_pemain.texture = tekstur_putih_atas
		kotak_pemain.pivot_offset = kotak_pemain.size / 2.0 
		kotak_pemain.rotation_degrees = _dapatkan_derajat_rotasi(arah_ditebak)
		
		# Game Juice tiap gesekan panah yang benar
		AudioManager.play_sfx("klik", 0.0, 0.95 + (indeks_input_sekarang * 0.08))
		Juice.pop(kotak_pemain, 1.32, 0.22)
		Juice.flash(kotak_pemain, Color(1.5, 1.8, 1.5, 1.0), 0.18)
		Juice.pop(gambar_kancing, 1.05, 0.18)
		Juice.sparkle(self, kotak_pemain.global_position + kotak_pemain.size * 0.5, Color(0.5, 0.95, 1.0), 10)
		
		indeks_input_sekarang += 1
		
		if indeks_input_sekarang >= 4:
			ronde_saat_ini += 1
			var pusat_kancing = gambar_kancing.global_position + (gambar_kancing.size * 0.5)
			
			if ronde_saat_ini >= total_ronde:
				# Tantangan ke-3 (terakhir): kancing tidak ganti sprite, tapi diberi efek pengencangan maksimal!
				Juice.pop(gambar_kancing, 1.26, 0.38)
				Juice.flash(gambar_kancing, Color(1.9, 1.8, 1.3, 1.0), 0.35)
				Juice.sparkle(self, pusat_kancing, Color(1.0, 0.9, 0.3), 30)
				Juice.teks_melayang(self, pusat_kancing - Vector2(0, 60), "KENCANG SEMPURNA!", Color(0.35, 1.0, 0.45))
				_menang()
			else:
				# Tantangan ke-1 & ke-2: ganti tahap benang + pop + percikan
				_perbarui_tampilan_kancing(ronde_saat_ini)
				AudioManager.play_sfx_variasi("cutting", 0.06)
				Juice.pop(gambar_kancing, 1.18, 0.3)
				Juice.flash(gambar_kancing, Color(1.6, 1.6, 1.3, 1.0), 0.25)
				Juice.sparkle(self, pusat_kancing, Color(1.0, 0.9, 0.35), 20)
				Juice.teks_melayang(self, pusat_kancing - Vector2(0, 60), "TERJAHIT!", Color(0.4, 1.0, 0.5))
				
				game_aktif = false
				await get_tree().create_timer(0.5).timeout
				game_aktif = true
				_buat_ronde_baru()
	else:
		AudioManager.play_sfx("salah")
		_layar_bergetar()
		Juice.flash($WadahPanah, Color(1.8, 0.4, 0.4, 1.0), 0.22)
		Juice.teks_melayang(self, $WadahPanah.global_position + Vector2($WadahPanah.size.x * 0.5, -20), "ULANGI!", Color(1.0, 0.35, 0.35))
		indeks_input_sekarang = 0
		for kotak_pemain in panah_pemain:
			kotak_pemain.texture = null

func _layar_bergetar():
	var posisi_asli = position
	var tween = create_tween().set_trans(Tween.TRANS_SINE)
	for i in range(4):
		var getar_x = randf_range(-15, 15)
		tween.tween_property(self, "position:x", posisi_asli.x + getar_x, 0.05)
	tween.tween_property(self, "position:x", posisi_asli.x, 0.05)

func _dapatkan_derajat_rotasi(arah: Arah) -> float:
	match arah:
		Arah.KANAN: return 0.0
		Arah.BAWAH: return 90.0
		Arah.KIRI: return 180.0
		Arah.ATAS: return 270.0
	return 0.0

func _menang():
	if not game_aktif: return
	game_aktif = false
	timer_global.hentikan_timer()
	AudioManager.play_sfx("benar")
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	AudioManager.play_sfx("salah")
	Juice.shake(self, 16.0, 0.3)
	minigame_selesai.emit(false)

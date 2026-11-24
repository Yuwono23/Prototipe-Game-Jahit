extends Control

@export var database_kain: Array[Texture2D]
@onready var target_kain = $UkuranTarget/TargetKain
@onready var wadah = $RakKain/WadahPilihan
@onready var tombol_kain = wadah.get_children()
@onready var label_nama_kain = $Bingkai/LabelNamaKain
@onready var timer_global = $TimerGlobal
@onready var node_hint = $HintOverlay

var posisi_awal_y_wadah = 0.0
var sudah_memilih = false
var index_jawaban_benar = 0
var tween_hover: Tween
@export var durasi_waktu: float = 10.0
signal minigame_selesai(sukses: bool)

func _ready():
	posisi_awal_y_wadah = wadah.position.y
	_hubungkan_sinyal()
	timer_global.waktu_habis.connect(_saat_waktu_habis)

	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _mulai_minigame():
	_siapkan_ronde_baru()
		
func _hubungkan_sinyal():
	for i in range(tombol_kain.size()):
		var tombol = tombol_kain[i]
		tombol.mouse_entered.connect(_saat_hover.bind(tombol))
		tombol.mouse_exited.connect(_saat_hover_selesai)
		tombol.pressed.connect(_saat_dipilih.bind(i, tombol))

func _siapkan_ronde_baru():
	timer_global.mulai_timer(durasi_waktu)
	if database_kain.size() < 3:
		push_error("Database butuh minimal 3 tekstur kain!")
		return	
		
	var pilihan_tersedia = database_kain.duplicate()
	pilihan_tersedia.shuffle() 
	
	var kain_benar = pilihan_tersedia.pop_back()
	var kain_salah_1 = pilihan_tersedia.pop_back()
	var kain_salah_2 = pilihan_tersedia.pop_back()
	
	target_kain.texture = kain_benar
	Juice.pop($Bingkai, 1.1, 0.3)
	
	var path_tekstur = kain_benar.resource_path
	var nama_file = path_tekstur.get_file() 
	var nama_bersih = nama_file.get_basename().replace("_", " ").capitalize()
	label_nama_kain.text = nama_bersih
	
	var daftar_pilihan = [kain_benar, kain_salah_1, kain_salah_2]
	daftar_pilihan.shuffle()
	
	for i in range(tombol_kain.size()):
		var tombol = tombol_kain[i] as TextureButton
		tombol.texture_normal = daftar_pilihan[i]
		tombol.pivot_offset = tombol.size / 2.0
		if daftar_pilihan[i] == kain_benar:
			index_jawaban_benar = i
		
	GlobalData.tekstur_kain_terpilih = kain_benar
			
func _saat_hover(tombol_aktif: TextureButton):
	if sudah_memilih: return
	AudioManager.play_sfx_variasi("ngambil_kain", 0.06, -3.0)
	
	if tween_hover and tween_hover.is_valid():
		tween_hover.kill()
		
	tween_hover = create_tween().set_parallel(true)
	for tombol in tombol_kain:
		tombol.pivot_offset = tombol.size / 2.0
		if tombol == tombol_aktif:
			tween_hover.tween_property(tombol, "position:y", -45.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween_hover.tween_property(tombol, "scale", Vector2(1.07, 1.07), 0.12)
			tween_hover.tween_property(tombol, "rotation_degrees", randf_range(-2.5, 2.5), 0.12)
		else:
			tween_hover.tween_property(tombol, "position:y", 10.0, 0.12)
			tween_hover.tween_property(tombol, "scale", Vector2(0.96, 0.96), 0.12)
			tween_hover.tween_property(tombol, "rotation_degrees", 0.0, 0.12)

func _saat_hover_selesai():
	if sudah_memilih: return
	if tween_hover and tween_hover.is_valid():
		tween_hover.kill()
	tween_hover = create_tween().set_parallel(true)
	for tombol in tombol_kain:
		tween_hover.tween_property(tombol, "position:y", 0.0, 0.15)
		tween_hover.tween_property(tombol, "scale", Vector2.ONE, 0.15)
		tween_hover.tween_property(tombol, "rotation_degrees", 0.0, 0.15)

func _saat_dipilih(indeks: int, tombol_terpilih: TextureButton):
	if sudah_memilih: return
	sudah_memilih = true
	AudioManager.play_sfx("klik")
	timer_global.hentikan_timer()
	
	if tween_hover and tween_hover.is_valid():
		tween_hover.kill()

	for tombol in tombol_kain:
		var posisi_global_sekarang = tombol.global_position
		wadah.remove_child(tombol)
		add_child(tombol)
		tombol.global_position = posisi_global_sekarang

	var tween_pilih = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	for tombol in tombol_kain:
		if tombol == tombol_terpilih:
			var posisi_tengah = get_viewport_rect().size / 2.0 - (tombol.size / 2.0)
			tween_pilih.tween_property(tombol, "global_position", posisi_tengah, 0.45)
			tween_pilih.tween_property(tombol, "scale", Vector2(1.15, 1.15), 0.45)
			tween_pilih.tween_property(tombol, "rotation_degrees", 0.0, 0.3)
		else:
			tween_pilih.tween_property(tombol, "global_position:y", tombol.global_position.y + 600.0, 0.4).set_trans(Tween.TRANS_SINE)
	
	tween_pilih.chain().tween_callback(_cek_hasil.bind(indeks, tombol_terpilih))

func _saat_waktu_habis():
	if sudah_memilih: return
	sudah_memilih = true
	_cek_hasil(-1, null)

func _cek_hasil(indeks: int, tombol_terpilih: TextureButton):
	var pusat_layar = get_viewport_rect().size / 2.0
	if indeks == index_jawaban_benar:
		AudioManager.play_sfx("benar")
		if tombol_terpilih:
			Juice.flash(tombol_terpilih, Color(1.6, 1.6, 1.3, 1.0), 0.25)
			Juice.pop(tombol_terpilih, 1.25, 0.3)
		Juice.sparkle(self, pusat_layar, Color(1.0, 0.85, 0.2), 26)
		Juice.teks_melayang(self, pusat_layar - Vector2(0, 120), "TEPAT!", Color(0.3, 1.0, 0.4))
		minigame_selesai.emit(true)
	elif indeks == -1:
		AudioManager.play_sfx("salah")
		Juice.shake(self, 16.0, 0.3)
		Juice.teks_melayang(self, pusat_layar, "WAKTU HABIS!", Color(1.0, 0.3, 0.3))
		minigame_selesai.emit(false)
	else:
		AudioManager.play_sfx("salah")
		if tombol_terpilih:
			Juice.flash(tombol_terpilih, Color(1.6, 0.4, 0.4, 1.0), 0.25)
			Juice.shake(tombol_terpilih, 18.0, 0.3)
		Juice.teks_melayang(self, pusat_layar - Vector2(0, 120), "SALAH KAIN!", Color(1.0, 0.35, 0.35))
		minigame_selesai.emit(false)

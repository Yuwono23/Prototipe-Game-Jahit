extends Control

@onready var indikator = $UI_SkillCheck/IndikatorJarum
@onready var zona_hijau = $UI_SkillCheck/BackgroundBar/ZonaHijau
@onready var bg_bar = $UI_SkillCheck/BackgroundBar
@onready var gunting_besar = $VisualPotong/Kain/LintasanPola/PengikutJalur/GuntingBesar
@onready var kamera = $Kamera
@onready var wadah_centang = $UI_SkillCheck/WadahCentang
@onready var jalur_pola = $VisualPotong/Kain/LintasanPola
@onready var pengikut_jalur = $VisualPotong/Kain/LintasanPola/PengikutJalur
@onready var jejak_potongan = $VisualPotong/Kain/LintasanPola/JejakPotongan
@onready var kain_rect = $VisualPotong/Kain 
@onready var timer_global = $TimerGlobal
@onready var latar_kain = $BackgroundKain
@onready var node_hint = $HintOverlay

@export var durasi_waktu: float = 10.0
@export var penalti_salah: float = 1.5 # Pengurangan waktu (detik) saat potongan meleset
signal minigame_selesai(sukses: bool)

var kecepatan_indikator = 500.0
var arah = 1
var batas_kiri = 0.0
var batas_kanan = 0.0
var target_progres = 3
var progres_saat_ini = 0
var game_aktif = false
var sedang_finishing = false # Tetap menggambar sisa garis saat animasi potong terakhir berjalan

func _ready():
	timer_global.waktu_habis.connect(_waktu_habis)
	
	jalur_pola.position = Vector2.ZERO
	jejak_potongan.position = Vector2.ZERO
	if GlobalData.tekstur_kain_terpilih != null:
		latar_kain.texture = GlobalData.tekstur_kain_terpilih
	_buat_jalur_otomatis(kain_rect.texture)
	
	jejak_potongan.clear_points()
	jejak_potongan.add_point(pengikut_jalur.position)
	gunting_besar.play("diam")
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _mulai_minigame():
	batas_kiri = bg_bar.global_position.x
	batas_kanan = bg_bar.global_position.x + bg_bar.size.x - indikator.size.x
	
	game_aktif = true
	sedang_finishing = false
	timer_global.mulai_timer(durasi_waktu)

func _buat_jalur_otomatis(tekstur: Texture2D):
	if not tekstur: return
	
	var gambar = tekstur.get_image()
	var bitmap = BitMap.new()
	bitmap.create_from_image_alpha(gambar, 0.1) 
	
	var kotak_batas = Rect2(Vector2.ZERO, gambar.get_size())
	var array_poligon = bitmap.opaque_to_polygons(kotak_batas, 0.1)
	
	if array_poligon.size() > 0:
		var kurva_baru = Curve2D.new()
		var outline_terluar = array_poligon[0] 
		
		var tex_size = tekstur.get_size()
		var rect_size = kain_rect.size
		
		var skala = min(rect_size.x / tex_size.x, rect_size.y / tex_size.y)
		var ukuran_visual_di_layar = tex_size * skala
		var offset_tengah = (rect_size - ukuran_visual_di_layar) / 2.0
		
		for titik in outline_terluar:
			var titik_presisi = (titik * skala) + offset_tengah
			kurva_baru.add_point(titik_presisi)
			
		if kurva_baru.get_point_count() > 0:
			kurva_baru.add_point(kurva_baru.get_point_position(0))
			
		jalur_pola.curve = kurva_baru

func _input(event):
	if not game_aktif: return
	
	var ditekan = event.is_action_pressed("ui_accept") or \
				  (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or \
				  (event is InputEventScreenTouch and event.pressed)
				
	if ditekan:
		get_viewport().set_input_as_handled()
		_cek_potongan()
		
func _process(delta):
	# Tetap menggambar jejak garis jika gunting masih bergerak menyelesaikan potongan terakhir
	if game_aktif or sedang_finishing:
		if jejak_potongan.get_point_count() > 0:
			var posisi_terakhir = jejak_potongan.get_point_position(jejak_potongan.get_point_count() - 1)
			if posisi_terakhir.distance_to(pengikut_jalur.position) > 2.0: 
				jejak_potongan.add_point(pengikut_jalur.position)
				
	if not game_aktif: return
	
	indikator.global_position.x += kecepatan_indikator * arah * delta
	
	if indikator.global_position.x >= batas_kanan:
		arah = -1
		indikator.global_position.x = batas_kanan 
	elif indikator.global_position.x <= batas_kiri:
		arah = 1
		indikator.global_position.x = batas_kiri

func _cek_potongan():
	var posisi_tengah_jarum = indikator.global_position.x + (indikator.size.x / 2.0)
	var batas_kiri_hijau = zona_hijau.global_position.x
	var batas_kanan_hijau = zona_hijau.global_position.x + zona_hijau.size.x
	
	if posisi_tengah_jarum >= batas_kiri_hijau and posisi_tengah_jarum <= batas_kanan_hijau:
		_sukses_memotong()
	else:
		_gagal_memotong()

func _sukses_memotong():
	progres_saat_ini += 1
	gunting_besar.play("potong")
	
	Juice.flash(zona_hijau, Color(1.8, 2.0, 1.8, 1.0), 0.2)
	Juice.pop(bg_bar, 1.06, 0.2)
	Juice.sparkle(self, gunting_besar.global_position, Color(0.4, 1.0, 0.5), 14)
	Juice.teks_melayang(self, bg_bar.global_position + Vector2(bg_bar.size.x * 0.5, -30), "PRESISI!", Color(0.35, 1.0, 0.45))
	
	var tween_zoom = create_tween()
	tween_zoom.tween_property(kamera, "zoom", Vector2(1.04, 1.04), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_zoom.tween_property(kamera, "zoom", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE)
	
	if progres_saat_ini <= target_progres:
		var centang = wadah_centang.get_child(progres_saat_ini - 1)
		centang.modulate = Color(0.0, 0.705, 0.118, 1.0)
		Juice.pop(centang, 1.35, 0.28)
	
	var rasio_target = float(progres_saat_ini) / float(target_progres)
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(pengikut_jalur, "progress_ratio", rasio_target, 0.25)
	
	if progres_saat_ini >= target_progres:
		game_aktif = false
		sedang_finishing = true
		timer_global.hentikan_timer()
		AudioManager.play_sfx("gunting_robek")
		Juice.sparkle(self, kain_rect.global_position + kain_rect.size * 0.5, Color(1.0, 0.9, 0.3), 26)
		tween.finished.connect(func():
			# Kunci titik akhir potongan agar jalur tertutup penuh
			jejak_potongan.add_point(pengikut_jalur.position)
			sedang_finishing = false
			gunting_besar.play("diam")
			minigame_selesai.emit(true)
		)
	else:
		AudioManager.play_sfx_variasi("cutting", 0.08)
		tween.finished.connect(func():
			gunting_besar.play("diam")
		)

func _gagal_memotong():
	AudioManager.play_sfx("salah")
	Juice.flash(bg_bar, Color(1.8, 0.4, 0.4, 1.0), 0.22)
	Juice.shake($UI_SkillCheck, 14.0, 0.22)
	Juice.teks_melayang(self, bg_bar.global_position + Vector2(bg_bar.size.x * 0.5, -30), "MELENCENG!", Color(1.0, 0.35, 0.35))
	
	_getar_kamera()
	# Kurangi waktu timer sebagai penalti salah potong
	timer_global.kurangi_waktu(penalti_salah)

func _getar_kamera():
	var tween_kamera = create_tween()
	for i in range(6):
		var offset_acak = Vector2(randf_range(-15, 15), randf_range(-15, 15))
		tween_kamera.tween_property(kamera, "offset", offset_acak, 0.05)
	tween_kamera.tween_property(kamera, "offset", Vector2.ZERO, 0.05)
	
func _waktu_habis():
	if not game_aktif: return
	game_aktif = false
	sedang_finishing = false
	timer_global.hentikan_timer()
	_getar_kamera()
	minigame_selesai.emit(false)

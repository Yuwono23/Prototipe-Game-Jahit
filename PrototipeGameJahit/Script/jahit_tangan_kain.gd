extends Control

signal minigame_selesai(sukses: bool)

@export_category("Pengaturan Garis & Benang (Prosedural)")
@export var warna_benang: Color = Color(0.92, 0.18, 0.18, 1.0)
@export var warna_petunjuk: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var lebar_benang: float = 14.0
@export var lebar_petunjuk: float = 12.0

@export_category("Pengaturan Jarum")
@export var offset_rotasi_jarum_derajat: float = -90.0
@export var jarak_offset_jarum: float = 24.0

@export_category("Pengaturan Gameplay")
@export var durasi_waktu: float = 15.0
@export var radius_toleransi: float = 65.0
@export var overlap_jahitan: float = 4.0

@onready var kain_kiri = $BackgroundKain1
@onready var kain_kanan = $BackgroundKain2
@onready var wadah_jahitan_selesai = $WadahJahitanSelesai
@onready var garis_petunjuk = $GarisPetunjukAktif
@onready var garis_tarik = $GarisTarikAktif
@onready var jarum = $JarumJahit
@onready var timer_global = $TimerGlobal
@onready var node_hint = $HintOverlay

var daftar_marker: Array[Marker2D] = []
var segmen_selesai: Array[Dictionary] = []
var indeks_target_sekarang: int = 0
var sedang_dijahit: bool = false
var game_aktif: bool = false
var waktu_denyut: float = 0.0

var posisi_awal_kain_kiri_x: float = 0.0
var posisi_awal_kain_kanan_x: float = 0.0
var total_jarak_rapat_otomatis: float = 64.0

var tekstur_benang_prosedural: Texture2D
var tekstur_putus_prosedural: Texture2D

func _ready():
	timer_global.waktu_habis.connect(_kalah)
	
	wadah_jahitan_selesai.global_position = Vector2.ZERO
	wadah_jahitan_selesai.scale = Vector2.ONE
	wadah_jahitan_selesai.rotation = 0.0
	
	garis_petunjuk.global_position = Vector2.ZERO
	garis_petunjuk.scale = Vector2.ONE
	garis_tarik.global_position = Vector2.ZERO
	garis_tarik.scale = Vector2.ONE
	
	wadah_jahitan_selesai.z_index = 1
	garis_petunjuk.z_index = 2
	garis_tarik.z_index = 3
	jarum.z_index = 4
	
	tekstur_benang_prosedural = _buat_tekstur_benang()
	tekstur_putus_prosedural = _buat_tekstur_putus()
	
	_kumpulkan_dan_urutkan_titik()
	_siapkan_tampilan_garis()
	
	jarum.hide()
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _kumpulkan_dan_urutkan_titik():
	daftar_marker.clear()
	for node_titik in kain_kiri.find_children("*", "Marker2D", true, false):
		daftar_marker.append(node_titik as Marker2D)
	for node_titik in kain_kanan.find_children("*", "Marker2D", true, false):
		daftar_marker.append(node_titik as Marker2D)
		
	daftar_marker.sort_custom(func(a: Node, b: Node) -> bool:
		return a.name.naturalnocasecmp_to(b.name) < 0
	)

func _siapkan_tampilan_garis():
	garis_tarik.clear_points()
	garis_petunjuk.clear_points()
	
	garis_petunjuk.width = lebar_petunjuk
	garis_petunjuk.texture = tekstur_putus_prosedural
	garis_petunjuk.texture_mode = Line2D.LINE_TEXTURE_TILE
	garis_petunjuk.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	garis_petunjuk.default_color = warna_petunjuk
	garis_petunjuk.begin_cap_mode = Line2D.LINE_CAP_ROUND
	garis_petunjuk.end_cap_mode = Line2D.LINE_CAP_ROUND
	
	_terapkan_gaya_benang(garis_tarik)

func _terapkan_gaya_benang(garis: Line2D):
	garis.width = lebar_benang
	garis.texture = tekstur_benang_prosedural
	garis.texture_mode = Line2D.LINE_TEXTURE_TILE
	garis.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	garis.default_color = warna_benang
	garis.joint_mode = Line2D.LINE_JOINT_ROUND
	garis.begin_cap_mode = Line2D.LINE_CAP_ROUND
	garis.end_cap_mode = Line2D.LINE_CAP_ROUND

func _mulai_minigame():
	if daftar_marker.size() < 2:
		push_error("JahitTanganKain butuh minimal 2 Marker2D!")
		return
		
	posisi_awal_kain_kiri_x = kain_kiri.position.x
	posisi_awal_kain_kanan_x = kain_kanan.position.x
	
	var tepi_kanan_kain1 = posisi_awal_kain_kiri_x + kain_kiri.size.x
	var tepi_kiri_kain2 = posisi_awal_kain_kanan_x
	var lebar_celah = max(0.0, tepi_kiri_kain2 - tepi_kanan_kain1)
	total_jarak_rapat_otomatis = lebar_celah + overlap_jahitan
	
	timer_global.mulai_timer(durasi_waktu)
	game_aktif = true
	indeks_target_sekarang = 0
	jarum.hide()
	_perbarui_segmen_aktif()

func _process(delta):
	waktu_denyut += delta * 6.0
	queue_redraw()
	
	for seg in segmen_selesai:
		var line: Line2D = seg["line"]
		var m_awal: Marker2D = daftar_marker[seg["idx_awal"]]
		var m_tujuan: Marker2D = daftar_marker[seg["idx_tujuan"]]
		line.set_point_position(0, line.to_local(m_awal.global_position))
		line.set_point_position(1, line.to_local(m_tujuan.global_position))
		
	if game_aktif and indeks_target_sekarang < daftar_marker.size() - 1:
		var pos_awal = daftar_marker[indeks_target_sekarang].global_position
		var pos_tujuan = daftar_marker[indeks_target_sekarang + 1].global_position
		
		if garis_petunjuk.get_point_count() == 2:
			garis_petunjuk.set_point_position(0, garis_petunjuk.to_local(pos_awal))
			garis_petunjuk.set_point_position(1, garis_petunjuk.to_local(pos_tujuan))
			
		if sedang_dijahit and garis_tarik.get_point_count() >= 1:
			garis_tarik.set_point_position(0, garis_tarik.to_local(pos_awal))

func _draw():
	if not game_aktif or indeks_target_sekarang >= daftar_marker.size() - 1:
		return
		
	var marker_sorot = daftar_marker[indeks_target_sekarang + 1] if sedang_dijahit else daftar_marker[indeks_target_sekarang]
	var pos_lokal = get_global_transform().affine_inverse() * marker_sorot.global_position
	var radius_cincin = 22.0 + sin(waktu_denyut) * 5.0
	var warna_cincin = Color(0.35, 1.0, 0.5, 0.85) if sedang_dijahit else Color(1.0, 0.9, 0.3, 0.85)
	draw_arc(pos_lokal, radius_cincin, 0.0, TAU, 32, warna_cincin, 4.0, true)

func _perbarui_segmen_aktif():
	garis_tarik.clear_points()
	garis_petunjuk.clear_points()
	jarum.hide()
	
	if indeks_target_sekarang >= daftar_marker.size() - 1:
		garis_petunjuk.hide()
		return
		
	var pos_awal = daftar_marker[indeks_target_sekarang].global_position
	var pos_tujuan = daftar_marker[indeks_target_sekarang + 1].global_position
	
	garis_petunjuk.show()
	garis_petunjuk.add_point(garis_petunjuk.to_local(pos_awal))
	garis_petunjuk.add_point(garis_petunjuk.to_local(pos_tujuan))

func _posisikan_dan_arahkan_jarum(titik_pangkal: Vector2, titik_ujung: Vector2):
	var vektor = titik_ujung - titik_pangkal
	if vektor.length() > 1.0:
		var arah_unit = vektor.normalized()
		jarum.rotation = vektor.angle() + deg_to_rad(offset_rotasi_jarum_derajat)
		jarum.global_position = titik_ujung + (arah_unit * jarak_offset_jarum)
	else:
		jarum.global_position = titik_ujung

func _input(event):
	if not game_aktif or indeks_target_sekarang >= daftar_marker.size() - 1:
		return
		
	var sentuh_mulai = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or (event is InputEventScreenTouch and event.pressed)
	var sentuh_lepas = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.is_pressed()) or (event is InputEventScreenTouch and not event.pressed)
	
	var posisi_input = Vector2.ZERO
	if event is InputEventMouse:
		posisi_input = event.global_position
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		posisi_input = event.position

	var pos_awal_aktif = daftar_marker[indeks_target_sekarang].global_position
	var pos_tujuan_aktif = daftar_marker[indeks_target_sekarang + 1].global_position

	if sentuh_mulai:
		if posisi_input.distance_to(pos_awal_aktif) <= radius_toleransi:
			sedang_dijahit = true
			garis_tarik.clear_points()
			garis_tarik.add_point(garis_tarik.to_local(pos_awal_aktif))
			garis_tarik.add_point(garis_tarik.to_local(posisi_input))
			jarum.show()
			_posisikan_dan_arahkan_jarum(pos_awal_aktif, posisi_input)
			
			AudioManager.play_sfx_variasi("ngambil_kain", 0.08, -3.0)
			Juice.pop(jarum, 1.35, 0.2)
			Juice.sparkle(self, pos_awal_aktif, Color(1.0, 0.9, 0.4), 8)
			
	elif (event is InputEventMouseMotion or event is InputEventScreenDrag) and sedang_dijahit:
		garis_tarik.set_point_position(1, garis_tarik.to_local(posisi_input))
		_posisikan_dan_arahkan_jarum(pos_awal_aktif, posisi_input)
		
		if posisi_input.distance_to(pos_tujuan_aktif) <= radius_toleransi:
			_kunci_segmen_saat_ini()
			
	elif sentuh_lepas and sedang_dijahit:
		sedang_dijahit = false
		garis_tarik.clear_points()
		jarum.hide()
		Juice.shake(garis_petunjuk, 6.0, 0.15)

func _kunci_segmen_saat_ini():
	sedang_dijahit = false
	garis_tarik.clear_points()
	jarum.hide()
	
	var pos_tujuan_lama = daftar_marker[indeks_target_sekarang + 1].global_position
	
	var garis_baru = Line2D.new()
	_terapkan_gaya_benang(garis_baru)
	wadah_jahitan_selesai.add_child(garis_baru)
	garis_baru.global_position = Vector2.ZERO
	garis_baru.scale = Vector2.ONE
	garis_baru.rotation = 0.0
	
	garis_baru.add_point(garis_baru.to_local(daftar_marker[indeks_target_sekarang].global_position))
	garis_baru.add_point(garis_baru.to_local(pos_tujuan_lama))
	
	segmen_selesai.append({
		"line": garis_baru,
		"idx_awal": indeks_target_sekarang,
		"idx_tujuan": indeks_target_sekarang + 1
	})
	
	indeks_target_sekarang += 1
	var total_segmen = daftar_marker.size() - 1
	var selesai_semua = indeks_target_sekarang >= total_segmen
	
	# Game Juice tiap jahitan tersambung
	AudioManager.play_sfx_variasi("cutting", 0.08)
	Juice.flash(garis_baru, Color(1.8, 1.5, 1.5, 1.0), 0.22)
	Juice.flash(kain_kiri, Color(1.15, 1.15, 1.2, 1.0), 0.18)
	Juice.flash(kain_kanan, Color(1.15, 1.15, 1.2, 1.0), 0.18)
	Juice.sparkle(self, pos_tujuan_lama, Color(1.0, 0.85, 0.3), 16 if selesai_semua else 10)
	Juice.teks_melayang(self, pos_tujuan_lama - Vector2(0, 25), "MENYATU!" if selesai_semua else "JAHIT!", Color(0.35, 1.0, 0.45))
	
	var rasio_rapat = float(indeks_target_sekarang) / float(total_segmen)
	var pergeseran_per_sisi = (total_jarak_rapat_otomatis / 2.0) * rasio_rapat
	
	var target_kiri_x = posisi_awal_kain_kiri_x + pergeseran_per_sisi
	var target_kanan_x = posisi_awal_kain_kanan_x - pergeseran_per_sisi
	
	var tween_kain = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween_kain.tween_property(kain_kiri, "position:x", target_kiri_x, 0.25)
	tween_kain.tween_property(kain_kanan, "position:x", target_kanan_x, 0.25)
	
	if selesai_semua:
		game_aktif = false
		garis_petunjuk.hide()
		timer_global.hentikan_timer()
		await tween_kain.finished
		_menang()
	else:
		_perbarui_segmen_aktif()

func _menang():
	jarum.hide()
	AudioManager.play_sfx("benar")
	var pusat_jahitan = (kain_kiri.global_position + kain_kanan.global_position) * 0.5 + Vector2(kain_kiri.size.x * 0.5, kain_kiri.size.y * 0.5)
	Juice.sparkle(self, pusat_jahitan, Color(1.0, 0.9, 0.3), 28)
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	sedang_dijahit = false
	jarum.hide()
	AudioManager.play_sfx("salah")
	Juice.shake(self, 16.0, 0.3)
	minigame_selesai.emit(false)

func _buat_tekstur_putus() -> Texture2D:
	var gambar = Image.create(48, 16, false, Image.FORMAT_RGBA8)
	for x in range(48):
		for y in range(16):
			if x < 26:
				gambar.set_pixel(x, y, Color(1.0, 1.0, 1.0, 1.0))
			else:
				gambar.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
	return ImageTexture.create_from_image(gambar)

func _buat_tekstur_benang() -> Texture2D:
	var gambar = Image.create(32, 16, false, Image.FORMAT_RGBA8)
	for x in range(32):
		for y in range(16):
			var jarak_tengah = abs(float(y) - 7.5) / 7.5
			var bayangan = lerp(1.0, 0.65, jarak_tengah * jarak_tengah)
			var pilin = 0.92 + 0.08 * sin((float(x) + float(y)) * 0.4)
			var nilai = clamp(bayangan * pilin, 0.0, 1.0)
			gambar.set_pixel(x, y, Color(nilai, nilai, nilai, 1.0))
	return ImageTexture.create_from_image(gambar)

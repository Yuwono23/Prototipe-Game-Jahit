extends Control

signal minigame_selesai(sukses: bool)

@export var scene_kancing: PackedScene
@export var daftar_tekstur_kancing: Array[Texture2D] = []
@export var gunakan_warna_asli_tekstur: bool = true
@export var durasi_waktu: float = 20.0
@export var target_jumlah: int = 10
@export var penalti_salah: float = 3.0

@onready var timer_global = $TimerGlobal
@onready var timer_spawn = $TimerSpawn
@onready var keranjang = $KeranjangPemain
@onready var ikon_target = $UI_Hint/TextureRect
@onready var label_target = $UI_Hint/Label
@onready var node_hint = $HintOverlay

var daftar_warna_fallback: Array[Color] = [Color.RED, Color.PURPLE, Color.BLUE, Color.GREEN, Color.YELLOW]
var id_target: int = 0
var jumlah_terkumpul: int = 0
var game_aktif: bool = false

func _ready():
	timer_global.waktu_habis.connect(_kalah)
	timer_spawn.timeout.connect(_spawn_kancing)
	keranjang.area_entered.connect(_pada_kancing_tertangkap)
	
	ikon_target.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ikon_target.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ikon_target.custom_minimum_size = Vector2(110, 110)
	
	_siapkan_target()
	
	node_hint.hint_selesai.connect(_mulai_minigame)
	node_hint.mulai_tampilkan_hint()

func _hitung_jumlah_variasi() -> int:
	if gunakan_warna_asli_tekstur and daftar_tekstur_kancing.size() > 0:
		return daftar_tekstur_kancing.size()
	return daftar_warna_fallback.size()

func _siapkan_target():
	var jumlah_variasi = _hitung_jumlah_variasi()
	id_target = randi() % jumlah_variasi
	
	if gunakan_warna_asli_tekstur and daftar_tekstur_kancing.size() > 0:
		ikon_target.texture = daftar_tekstur_kancing[id_target]
		ikon_target.modulate = Color.WHITE
	else:
		if daftar_tekstur_kancing.size() > 0:
			ikon_target.texture = daftar_tekstur_kancing[0]
		ikon_target.modulate = daftar_warna_fallback[id_target]
		
	_update_label_target()
	Juice.pop($UI_Hint, 1.15, 0.3)

func _mulai_minigame():
	game_aktif = true
	timer_global.mulai_timer(durasi_waktu)
	timer_spawn.start(0.8)

func _process(_delta):
	if not game_aktif: return
	
	var batas_kiri = 50
	var batas_kanan = get_viewport_rect().size.x - 50
	var target_x = get_global_mouse_position().x
	keranjang.global_position.x = clamp(target_x, batas_kiri, batas_kanan)

func _spawn_kancing():
	var kancing_baru = scene_kancing.instantiate()
	add_child(kancing_baru)
	
	var jumlah_variasi = _hitung_jumlah_variasi()
	var id_acak = id_target if randf() < 0.4 else randi() % jumlah_variasi
	
	var x_acak = randf_range(100, get_viewport_rect().size.x - 100)
	kancing_baru.global_position = Vector2(x_acak, -50)
	var kecepatan_acak = randf_range(200.0, 400.0)
	
	if gunakan_warna_asli_tekstur and daftar_tekstur_kancing.size() > 0:
		kancing_baru.setup(Color.WHITE, id_acak, kecepatan_acak, daftar_tekstur_kancing[id_acak])
	else:
		var tex_dasar = daftar_tekstur_kancing[0] if daftar_tekstur_kancing.size() > 0 else null
		kancing_baru.setup(daftar_warna_fallback[id_acak], id_acak, kecepatan_acak, tex_dasar)

func _pada_kancing_tertangkap(area_yang_masuk: Area2D):
	if not game_aktif: return
	
	if area_yang_masuk.has_method("setup"):
		var pos_tangkap = area_yang_masuk.global_position
		if area_yang_masuk.id_warna == id_target:
			jumlah_terkumpul += 1
			_update_label_target()
			
			# Game Juice saat menangkap kancing yang tepat
			var rasio_progres = float(jumlah_terkumpul) / float(max(1, target_jumlah))
			AudioManager.play_sfx("klik", 0.0, 0.9 + (rasio_progres * 0.35))
			Juice.pop(keranjang, 1.18, 0.22)
			Juice.flash(keranjang, Color(1.4, 1.6, 1.4, 1.0), 0.18)
			Juice.pop(label_target, 1.35, 0.24)
			Juice.pop(ikon_target, 1.2, 0.24)
			Juice.sparkle(self, pos_tangkap, Color(1.0, 0.9, 0.3), 14)
			Juice.teks_melayang(self, pos_tangkap - Vector2(0, 30), "+1!", Color(0.35, 1.0, 0.45))
			
			if jumlah_terkumpul >= target_jumlah:
				_menang()
		else:
			# Game Juice saat salah menangkap kancing
			AudioManager.play_sfx("salah")
			Juice.shake(keranjang, 16.0, 0.25)
			Juice.flash(keranjang, Color(1.8, 0.4, 0.4, 1.0), 0.25)
			Juice.sparkle(self, pos_tangkap, Color(1.0, 0.3, 0.3), 12)
			timer_global.kurangi_waktu(penalti_salah)
			
		area_yang_masuk.queue_free()

func _update_label_target():
	var sisa = target_jumlah - jumlah_terkumpul
	label_target.text = "x " + str(sisa)

func _menang():
	if not game_aktif: return
	game_aktif = false
	timer_global.hentikan_timer()
	timer_spawn.stop()
	AudioManager.play_sfx("benar")
	
	var pusat_layar = get_viewport_rect().size * 0.5
	Juice.sparkle(self, pusat_layar, Color(1.0, 0.9, 0.3), 28)
	Juice.teks_melayang(self, pusat_layar, "TERKUMPUL!", Color(0.35, 1.0, 0.45))
	minigame_selesai.emit(true)

func _kalah():
	if not game_aktif: return
	game_aktif = false
	timer_spawn.stop()
	AudioManager.play_sfx("salah")
	Juice.shake(self, 16.0, 0.3)
	minigame_selesai.emit(false)

extends TextureProgressBar

signal waktu_habis

@onready var waktu_internal = $WaktuInternal

var durasi_maksimal: float = 10.0 
var sedang_berjalan: bool = false
var detik_terakhir_denyut: int = -1

func _ready():
	waktu_internal.timeout.connect(_pada_waktu_habis)
	hide()

func mulai_timer(durasi: float):
	durasi_maksimal = durasi
	max_value = durasi
	value = durasi
	detik_terakhir_denyut = -1
	tint_progress = Color.WHITE
	scale = Vector2.ONE
	
	waktu_internal.start(durasi)
	sedang_berjalan = true
	show()
	AudioManager.play_sfx_loop("timer", -4.0)

func hentikan_timer():
	waktu_internal.stop()
	sedang_berjalan = false
	tint_progress = Color.WHITE
	scale = Vector2.ONE
	AudioManager.stop_sfx_loop("timer")

func _process(_delta):
	if sedang_berjalan:
		value = waktu_internal.time_left
		var rasio = value / max(0.01, durasi_maksimal)
		
		# Denyut panik & warna merah saat waktu tersisa < 30%
		if rasio <= 0.3:
			tint_progress = Color(1.0, 0.35, 0.35, 1.0)
			var detik_bulat = int(ceil(value))
			if detik_bulat != detik_terakhir_denyut:
				detik_terakhir_denyut = detik_bulat
				Juice.pop(self, 1.04, 0.18)
		
func kurangi_waktu(penalti: float):
	if not sedang_berjalan: return
	
	Juice.flash(self, Color(1.8, 0.4, 0.4, 1.0), 0.25)
	Juice.shake(self, 10.0, 0.22)
	var tengah_bar = global_position + Vector2(size.x * 0.5, size.y + 20.0)
	Juice.teks_melayang(get_parent(), tengah_bar, "-" + str(snapped(penalti, 0.1)) + "s!", Color(1.0, 0.3, 0.3))
	
	var sisa_waktu = waktu_internal.time_left - penalti
	if sisa_waktu <= 0:
		waktu_internal.stop()
		_pada_waktu_habis()
	else:
		waktu_internal.start(sisa_waktu)
		max_value = durasi_maksimal

func _pada_waktu_habis():
	sedang_berjalan = false
	value = 0
	AudioManager.stop_sfx_loop("timer")
	AudioManager.play_sfx("time_out")
	Juice.shake(self, 14.0, 0.3)
	waktu_habis.emit()

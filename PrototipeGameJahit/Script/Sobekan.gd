extends TextureButton

signal sobekan_ditekan

@export var ukuran_target: Vector2 = Vector2(150, 150)
@export var skala_penanda: float = 1.0
@export var rotasi_penanda_derajat: float = -90.0

@onready var penanda = $Penanda
var sudah_ditekan: bool = false

func _ready():
	pressed.connect(_saat_ditekan)
	penanda.hide()
	_sesuaikan_ukuran_node()

func setup(tex_sobekan: Texture2D, tex_penanda: Texture2D):
	if tex_sobekan != null:
		texture_normal = tex_sobekan
		
	if tex_penanda != null:
		penanda.texture = tex_penanda
		
	_sesuaikan_ukuran_node()

func _sesuaikan_ukuran_node():
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size = ukuran_target
	size = ukuran_target
	
	penanda.centered = true
	penanda.position = ukuran_target / 2.0
	penanda.rotation_degrees = rotasi_penanda_derajat
	
	if penanda.texture != null:
		var tex_size = penanda.texture.get_size()
		if tex_size.x > 0 and tex_size.y > 0:
			var skala = min(ukuran_target.x / tex_size.x, ukuran_target.y / tex_size.y) * skala_penanda
			penanda.scale = Vector2(skala, skala)
			penanda.set_meta("juice_base_scale", penanda.scale)

func _saat_ditekan():
	if sudah_ditekan: return
	
	sudah_ditekan = true
	penanda.show()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# Game Juice saat sobekan ditandai
	var pusat_tombol = global_position + (size * 0.5)
	AudioManager.play_sfx_variasi("klik", 0.1)
	Juice.pop(penanda, 1.35, 0.26)
	Juice.flash(self, Color(1.5, 1.8, 1.5, 1.0), 0.22)
	Juice.sparkle(get_parent(), pusat_tombol, Color(0.4, 1.0, 0.6), 14)
	Juice.teks_melayang(get_parent(), pusat_tombol - Vector2(0, 20), "KETEMU!", Color(0.35, 1.0, 0.5))
	
	sobekan_ditekan.emit()

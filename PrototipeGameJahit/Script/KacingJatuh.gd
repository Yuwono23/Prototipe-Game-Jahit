extends Area2D

@export var ukuran_target: float = 90.0

var kecepatan_jatuh: float = 250.0
var id_warna: int = 0 
var waktu_ayun: float = 0.0

@onready var sprite = $Sprite2D
@onready var collision = $CollisionShape2D

func _ready():
	waktu_ayun = randf_range(0.0, TAU)

func setup(warna: Color, id: int, kecepatan: float, tekstur_baru: Texture2D = null):
	id_warna = id
	kecepatan_jatuh = kecepatan
	
	if tekstur_baru != null:
		sprite.texture = tekstur_baru
		
	sprite.modulate = warna
	_sesuaikan_ukuran()

func _sesuaikan_ukuran():
	if sprite.texture != null:
		var tex_size = sprite.texture.get_size()
		if tex_size.x > 0 and tex_size.y > 0:
			var skala = ukuran_target / max(tex_size.x, tex_size.y)
			sprite.scale = Vector2(skala, skala)
			
	if collision and collision.shape is CircleShape2D:
		collision.shape.radius = ukuran_target * 0.45

func _process(delta):
	position.y += kecepatan_jatuh * delta
	waktu_ayun += delta * 4.5
	sprite.rotation = sin(waktu_ayun) * 0.16

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()

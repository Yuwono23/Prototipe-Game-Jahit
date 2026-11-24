extends CanvasLayer

# --- PENGATURAN UKURAN PORTRET (BISA DIATUR DI INSPECTOR) ---
@export_category("Pengaturan Ukuran Portret")
@export_range(0.6, 1.4) var rasio_tinggi_portret: float = 1.06
@export_range(0.0, 0.4) var rasio_turun_bawah: float = 0.17 # Dorong bagian kaki/pinggang melewati batas bawah layar
@export var offset_bawah_layar: float = 15.0 # Seberapa jauh kaki/pinggang turun ke bawah layar

# --- REFERENSI NODE ---
@onready var panel_dialog = $PanelDialog
@onready var label_nama = $PanelDialog/NamaKarakter
@onready var label_teks = $PanelDialog/TeksDialog 
@onready var portret_kiri: TextureRect = $PortretKiri
@onready var portret_kanan: TextureRect = $PortretKanan
@onready var portret_tengah: TextureRect = $PortretTengah

# --- REFERENSI NODE HINT ---
@onready var node_hint = $Hint
@onready var hint_gambar1 = $Hint/WadahKonten/Background/WadahGambar/Gambar1
@onready var hint_gambar2 = $Hint/WadahKonten/Background/WadahGambar/Gambar2

# --- REFERENSI BLUR & BACKGROUND ---
@onready var efek_blur = $EfekBlur
@onready var bg_gambar = $EfekBlur/BackgroundGambar

const PATH_KARAKTER = "res://Asset/Character/"
const PATH_BG = "res://Asset/Background/" 

var resource_dialog: DialogueResource
var is_waiting_for_input: bool = false
var bg_saat_ini: String = "" 

var mode_layout_saat_ini: String = "satu"
var fokus_saat_ini: String = "kiri"

func _ready():
	hide()
	node_hint.hide()
	bg_gambar.hide()
	_sesuaikan_ukuran_semua_portret()

func _sesuaikan_ukuran_semua_portret() -> void:
	var ukuran_layar = get_viewport().get_visible_rect().size
	var tinggi_target = ukuran_layar.y * rasio_tinggi_portret
	var offset_bawah = ukuran_layar.y * rasio_turun_bawah
	var posisi_y = (ukuran_layar.y + offset_bawah) - tinggi_target
	
	_atur_satu_portret(portret_kiri, ukuran_layar.x * 0.24, posisi_y, tinggi_target)
	_atur_satu_portret(portret_kanan, ukuran_layar.x * 0.76, posisi_y, tinggi_target)
	_atur_satu_portret(portret_tengah, ukuran_layar.x * 0.50, posisi_y, tinggi_target)

func _atur_satu_portret(portret: TextureRect, pusat_x: float, posisi_y: float, tinggi_target: float) -> void:
	portret.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portret.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	
	# Hitung lebar otomatis sesuai rasio asli gambar agar tidak ada ruang kosong di bawahnya
	var lebar_target = tinggi_target * 0.65
	if portret.texture != null:
		var tex_size = portret.texture.get_size()
		if tex_size.y > 0:
			lebar_target = tinggi_target * (tex_size.x / tex_size.y)
			
	portret.size = Vector2(lebar_target, tinggi_target)
	portret.pivot_offset = portret.size / 2.0
	portret.position = Vector2(pusat_x - (lebar_target * 0.5), posisi_y)

func _muat_tekstur_karakter(nama_file: String) -> Texture2D:
	# Normalisasi spasi menjadi underscore & huruf kecil agar aman di semua OS/Web
	var nama_bersih = nama_file.strip_edges().replace(" ", "_").to_lower()
	var path_utama = PATH_KARAKTER + nama_bersih + ".png"
	if ResourceLoader.exists(path_utama):
		return load(path_utama)
		
	var path_asli = PATH_KARAKTER + nama_file.strip_edges() + ".png"
	if ResourceLoader.exists(path_asli):
		return load(path_asli)
		
	push_warning("DialogueSystem: Gambar karakter tidak ditemukan -> " + path_utama)
	return null

func start(dialogue_resource: DialogueResource, title: String, extra_game_states: Array = []) -> void:
	resource_dialog = dialogue_resource
	_sesuaikan_ukuran_semua_portret()
	show()
	efek_blur.show() 
	_lanjutkan_dialog(title)

func _lanjutkan_dialog(next_id: String) -> void:
	var baris_dialog = await DialogueManager.get_next_dialogue_line(resource_dialog, next_id)
	
	if not baris_dialog:
		queue_free()
		return
		
	is_waiting_for_input = false
	
	label_nama.text = tr(baris_dialog.character, "dialogue")
	label_nama.visible = not baris_dialog.character.is_empty()
	
	_atur_visual_karakter(baris_dialog)
	
	label_teks.dialogue_line = baris_dialog
	label_teks.show()
	label_teks.type_out()
	await label_teks.finished_typing
	
	is_waiting_for_input = true

func _atur_visual_karakter(baris_dialog: DialogueLine) -> void:
	var tampilkan_hint = false
	var tags_to_process = baris_dialog.tags.duplicate()
	
	if "#" in baris_dialog.text:
		var bagian = baris_dialog.text.split("#")
		baris_dialog.text = bagian[0].strip_edges() 
		for i in range(1, bagian.size()):
			tags_to_process.append(bagian[i].strip_edges())
	
	for tag in tags_to_process:
		if tag.begins_with("layout="):
			mode_layout_saat_ini = tag.split("=")[1]
		elif tag.begins_with("fokus="): 
			fokus_saat_ini = tag.split("=")[1]
		elif tag == "hint": 
			tampilkan_hint = true
		elif tag.begins_with("bg="): 
			var nama_bg = tag.split("=")[1]
			if nama_bg == "none" or nama_bg == "kosong":
				bg_saat_ini = ""
				bg_gambar.hide()
			else:
				bg_saat_ini = nama_bg
				var tex_bg = load(PATH_BG + nama_bg + ".png")
				if tex_bg: 
					bg_gambar.texture = tex_bg
					bg_gambar.show()
		elif tag.begins_with("kiri="):
			var nama_file = tag.split("=")[1]
			portret_kiri.texture = null if nama_file == "none" else _muat_tekstur_karakter(nama_file)
		elif tag.begins_with("kanan="):
			var nama_file = tag.split("=")[1]
			portret_kanan.texture = null if nama_file == "none" else _muat_tekstur_karakter(nama_file)
		elif tag.begins_with("tengah="):
			var nama_file = tag.split("=")[1]
			portret_tengah.texture = null if nama_file == "none" else _muat_tekstur_karakter(nama_file)

	# Perbarui ukuran kotak sesuai tekstur baru yang dimuat pada baris ini
	_sesuaikan_ukuran_semua_portret()

	if mode_layout_saat_ini == "dua":
		portret_tengah.hide()
		portret_kiri.visible = portret_kiri.texture != null
		portret_kanan.visible = portret_kanan.texture != null
		
		if fokus_saat_ini == "kanan":
			portret_kiri.modulate = Color(0.5, 0.5, 0.5, 1) 
			portret_kanan.modulate = Color(1, 1, 1, 1)      
		elif fokus_saat_ini == "kiri":
			portret_kiri.modulate = Color(1, 1, 1, 1)       
			portret_kanan.modulate = Color(0.5, 0.5, 0.5, 1)  
		else:
			portret_kiri.modulate = Color(1, 1, 1, 1)
			portret_kanan.modulate = Color(1, 1, 1, 1)
			
	elif mode_layout_saat_ini == "satu":
		portret_kiri.hide()
		portret_kanan.hide()
		portret_tengah.visible = portret_tengah.texture != null
		portret_tengah.modulate = Color(1, 1, 1, 1)
		
	if tampilkan_hint:
		if GlobalData.hint_gambar_kiri:
			hint_gambar1.texture = GlobalData.hint_gambar_kiri
		if GlobalData.hint_gambar_kanan:
			hint_gambar2.texture = GlobalData.hint_gambar_kanan
		node_hint.show()
	else:
		node_hint.hide()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
		
	var ditekan = event.is_action_pressed("ui_accept") or \
				  (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or \
				  (event is InputEventScreenTouch and event.pressed)
	
	if ditekan:
		AudioManager.play_sfx("klik")
		get_viewport().set_input_as_handled()
		if label_teks.is_typing:
			label_teks.skip_typing()
		elif is_waiting_for_input:
			_lanjutkan_dialog(label_teks.dialogue_line.next_id)

extends Node

# Sinyal untuk disambungkan rekan timmu ke sistem navigasi/pindah scene nanti
signal level_selesai(lulus: bool)

@export_category("Pengaturan Dialog Level")
@export var file_dialog: DialogueResource
@export var title_intro: String = "intro"
@export var title_lulus: String = "evaluasi_lulus"
@export var title_gagal: String = "evaluasi_gagal"

@export_category("Pengaturan Minigame")
@export var urutan_minigame: Array[PackedScene] = []
@export var minimal_menang: int = 3 # Minimal berhasil di 3 dari 5 minigame untuk lulus

@onready var wadah_minigame = $WadahMinigame
@onready var layar_hitam = $CanvasLayerTransisi/LayarHitam

const UI_DIALOG = preload("res://Scene/DialogueSystem.tscn")

var skor_kemenangan: int = 0

func _ready():
	layar_hitam.modulate.a = 1.0
	layar_hitam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layar_hitam.process_mode = Node.PROCESS_MODE_ALWAYS
	_jalankan_alur_level()

func _jalankan_alur_level():
	skor_kemenangan = 0
	
	# 1. BUKA LAYAR (FADE IN)
	await _transisi_layar(0.0, 0.5)
	
	# 2. DIALOG PEMBUKA PELANGGAN
	if file_dialog != null and not title_intro.is_empty():
		DialogueManager.show_dialogue_balloon_scene(UI_DIALOG, file_dialog, title_intro)
		await DialogueManager.dialogue_ended
		
		# Transisi halus menuju minigame pertama
		await _transisi_layar(1.0, 0.4)
		await _transisi_layar(0.0, 0.4)
	
	# 3. JALANKAN RANGKAIAN MINIGAME (DENGAN HINT NORMAL)
	for i in range(urutan_minigame.size()):
		if urutan_minigame[i] == null:
			continue
			
		var minigame_baru = urutan_minigame[i].instantiate()
		
		# Pastikan HintOverlay menggunakan mode normal (bukan tutorial)
		var node_hint = minigame_baru.get_node_or_null("HintOverlay")
		if node_hint:
			node_hint.is_tutorial = false
			
		wadah_minigame.add_child(minigame_baru)
		
		# Tunggu minigame selesai dimainkan
		var sukses: bool = await minigame_baru.minigame_selesai
		if sukses:
			skor_kemenangan += 1
			GlobalData.tambah_poin(1)
			
		await get_tree().create_timer(0.8).timeout
		
		# Tutup layar, hapus minigame lama, lalu buka layar lagi
		await _transisi_layar(1.0, 0.4)
		minigame_baru.queue_free()
		await get_tree().create_timer(0.2).timeout
		await _transisi_layar(0.0, 0.4)
	
	# 4. EVALUASI AKHIR & DIALOG PENUTUP PELANGGAN
	var lulus: bool = skor_kemenangan >= minimal_menang
	
	if file_dialog != null:
		var title_akhir = title_lulus if lulus else title_gagal
		if not title_akhir.is_empty():
			DialogueManager.show_dialogue_balloon_scene(UI_DIALOG, file_dialog, title_akhir)
			await DialogueManager.dialogue_ended
	
	# 5. TRANSISI PENUTUP & KIRIM SINYAL SELESAI
	await _transisi_layar(1.0, 0.8)
	GameProgress.complete_level(GameProgress.selected_level)
	level_selesai.emit(lulus)
	get_tree().change_scene_to_file("res://Scene/LevelSection.tscn")

func _transisi_layar(target_alpha: float, durasi: float) -> void:
	var tween = layar_hitam.create_tween()
	tween.tween_property(layar_hitam, "modulate:a", target_alpha, durasi)
	await tween.finished

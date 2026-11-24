extends Node

# ==========================================
# PEMETAAN KE FOLDER res://Asset/Sound/
# ==========================================
const DAFTAR_BGM: Dictionary = {
	"ingame": "res://Asset/Sound/BGM/ingame.mp3",
	"minigame": "res://Asset/Sound/BGM/ingame.mp3",
	"toko": "res://Asset/Sound/BGM/ingame.mp3"
}

const DAFTAR_SFX: Dictionary = {
	# UI & Timer
	"klik": "res://Asset/Sound/UI Interact/Timer, ui sound/klik.ogg",
	"timer": "res://Asset/Sound/UI Interact/Timer, ui sound/timer.mp3",
	"time_out": "res://Asset/Sound/UI Interact/Timer, ui sound/time out.mp3",
	
	# Minigame 1 (Pilih Kain) & Feedback Umum
	"ngambil_kain": "res://Asset/Sound/UI Interact/minigame1/ngambil kain.MP3",
	"benar": "res://Asset/Sound/UI Interact/minigame1/benar.mp3",
	"salah": "res://Asset/Sound/UI Interact/minigame1/salah.mp3",
	
	# Minigame 2 (Potong Kain)
	"cutting": "res://Asset/Sound/UI Interact/minigame2/cutting.mp3",
	"gunting_robek": "res://Asset/Sound/UI Interact/minigame2/gunting + kain robek.MP3",
	
	# Minigame 3 (Jahit Mesin)
	"jahit": "res://Asset/Sound/UI Interact/minigame3/jahit.mp3"
}

const JUMLAH_CHANNEL_SFX: int = 8

var player_bgm: AudioStreamPlayer
var pool_sfx: Array[AudioStreamPlayer] = []
var loop_players: Dictionary = {} # Menyimpan SFX yang sedang di-loop (misal: timer, jahit)
var indeks_sfx: int = 0
var bgm_aktif: String = ""
var tween_bgm: Tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	player_bgm = AudioStreamPlayer.new()
	player_bgm.bus = _cek_nama_bus("Music")
	add_child(player_bgm)
	
	var bus_sfx = _cek_nama_bus("SFX")
	for i in range(JUMLAH_CHANNEL_SFX):
		var p = AudioStreamPlayer.new()
		p.bus = bus_sfx
		add_child(p)
		pool_sfx.append(p)

func _cek_nama_bus(nama_bus: String) -> String:
	return nama_bus if AudioServer.get_bus_index(nama_bus) != -1 else "Master"

# ==========================================
# BGM (MUSIK LATAR)
# ==========================================
func play_bgm(nama: String, durasi_fade: float = 0.5, volume_db: float = -4.0):
	if bgm_aktif == nama and player_bgm.playing:
		return
		
	var path: String = DAFTAR_BGM.get(nama, nama)
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: File BGM tidak ditemukan -> " + path)
		return
		
	var stream = load(path)
	if stream == null:
		return
		
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
		
	bgm_aktif = nama
	if tween_bgm and tween_bgm.is_valid():
		tween_bgm.kill()
		
	if player_bgm.playing and durasi_fade > 0.0:
		tween_bgm = create_tween()
		tween_bgm.tween_property(player_bgm, "volume_db", -40.0, durasi_fade * 0.5)
		tween_bgm.tween_callback(func():
			player_bgm.stream = stream
			player_bgm.play()
		)
		tween_bgm.tween_property(player_bgm, "volume_db", volume_db, durasi_fade * 0.5)
	else:
		player_bgm.stream = stream
		player_bgm.volume_db = volume_db
		player_bgm.play()

func stop_bgm(durasi_fade: float = 0.5):
	bgm_aktif = ""
	if not player_bgm.playing:
		return
	if tween_bgm and tween_bgm.is_valid():
		tween_bgm.kill()
	tween_bgm = create_tween()
	tween_bgm.tween_property(player_bgm, "volume_db", -40.0, durasi_fade)
	tween_bgm.tween_callback(player_bgm.stop)

# ==========================================
# SFX SEKALI PUTAR (ONE-SHOT)
# ==========================================
func play_sfx(nama: String, volume_db: float = 0.0, pitch: float = 1.0):
	var path: String = DAFTAR_SFX.get(nama, nama)
	if not ResourceLoader.exists(path):
		return
		
	var stream = load(path)
	if stream == null:
		return
		
	# Pastikan file MP3/OGG tidak mengulang terus saat diputar sebagai SFX sekali jalan
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = false
		
	var player = pool_sfx[indeks_sfx]
	indeks_sfx = (indeks_sfx + 1) % JUMLAH_CHANNEL_SFX
	
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()

func play_sfx_variasi(nama: String, rentang_pitch: float = 0.08, volume_db: float = 0.0):
	var pitch_acak = randf_range(1.0 - rentang_pitch, 1.0 + rentang_pitch)
	play_sfx(nama, volume_db, pitch_acak)

# ==========================================
# SFX BERULANG (LOOPING: TIMER & MESIN JAHIT)
# ==========================================
func play_sfx_loop(nama: String, volume_db: float = 0.0, pitch: float = 1.0):
	if loop_players.has(nama):
		var existing: AudioStreamPlayer = loop_players[nama]
		if is_instance_valid(existing) and existing.playing:
			existing.volume_db = volume_db
			existing.pitch_scale = pitch
			return
			
	var path: String = DAFTAR_SFX.get(nama, nama)
	if not ResourceLoader.exists(path):
		return
		
	var stream = load(path)
	if stream == null:
		return
		
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
		
	var p = AudioStreamPlayer.new()
	p.bus = _cek_nama_bus("SFX")
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.play()
	loop_players[nama] = p

func stop_sfx_loop(nama: String):
	if not loop_players.has(nama):
		return
	var p: AudioStreamPlayer = loop_players[nama]
	loop_players.erase(nama)
	if is_instance_valid(p):
		p.stop()
		p.queue_free()

func stop_all_sfx_loops():
	for nama in loop_players.keys():
		stop_sfx_loop(nama)

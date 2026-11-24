class_name Juice
extends RefCounted

static var _tekstur_partikel: Texture2D

static func _dapatkan_tekstur_partikel() -> Texture2D:
	if _tekstur_partikel != null:
		return _tekstur_partikel
		
	var img = Image.create(24, 24, false, Image.FORMAT_RGBA8)
	var pusat = Vector2(11.5, 11.5)
	for x in range(24):
		for y in range(24):
			var d = Vector2(x, y).distance_to(pusat) / 11.5
			var alpha = clamp(1.0 - (d * d), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_tekstur_partikel = ImageTexture.create_from_image(img)
	return _tekstur_partikel

# 1. Efek membal elastis (Scale Pop)
static func pop(node: Node, skala_puncak: float = 1.22, durasi: float = 0.24) -> void:
	if not is_instance_valid(node) or not ("scale" in node): return
	if node is Control:
		node.pivot_offset = node.size / 2.0
		
	var skala_asal: Vector2 = node.get_meta("juice_base_scale", node.scale)
	if not node.has_meta("juice_base_scale"):
		node.set_meta("juice_base_scale", node.scale)
		skala_asal = node.scale
		
	var t = node.create_tween()
	t.tween_property(node, "scale", skala_asal * skala_puncak, durasi * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "scale", skala_asal, durasi * 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# 2. Efek kilatan terang / warna (Flash)
static func flash(node: Node, warna_kilau: Color = Color(1.7, 1.7, 1.7, 1.0), durasi: float = 0.2) -> void:
	if not is_instance_valid(node) or not ("modulate" in node): return
	var warna_asal: Color = node.get_meta("juice_base_modulate", Color.WHITE)
	if not node.has_meta("juice_base_modulate"):
		node.set_meta("juice_base_modulate", node.modulate)
		warna_asal = node.modulate
		
	node.modulate = warna_kilau
	var t = node.create_tween()
	t.tween_property(node, "modulate", warna_asal, durasi).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# 3. Efek getaran aman tanpa menggeser posisi asli node (Shake)
static func shake(node: Node, intensitas: float = 12.0, durasi: float = 0.25) -> void:
	if not is_instance_valid(node) or not ("position" in node): return
	var pos_asal: Vector2 = node.get_meta("juice_base_pos", node.position)
	if not node.has_meta("juice_base_pos"):
		node.set_meta("juice_base_pos", node.position)
		pos_asal = node.position
		
	var jumlah_langkah = 6
	var waktu_per_langkah = durasi / float(jumlah_langkah)
	var t = node.create_tween()
	for i in range(jumlah_langkah - 1):
		var faktor = 1.0 - (float(i) / float(jumlah_langkah))
		var offset = Vector2(randf_range(-intensitas, intensitas), randf_range(-intensitas, intensitas)) * faktor
		t.tween_property(node, "position", pos_asal + offset, waktu_per_langkah)
	t.tween_property(node, "position", pos_asal, waktu_per_langkah)

# 4. Percikan partikel instan (Sparkle / Confetti)
static func sparkle(induk: Node, pos_global: Vector2, warna: Color = Color(1.0, 0.9, 0.3), jumlah: int = 16) -> void:
	if not is_instance_valid(induk): return
	var partikel = CPUParticles2D.new()
	partikel.texture = _dapatkan_tekstur_partikel()
	partikel.global_position = pos_global
	partikel.z_index = 50
	partikel.emitting = true
	partikel.one_shot = true
	partikel.explosiveness = 0.92
	partikel.amount = jumlah
	partikel.lifetime = 0.45
	partikel.spread = 180.0
	partikel.initial_velocity_min = 140.0
	partikel.initial_velocity_max = 320.0
	partikel.gravity = Vector2(0, 420.0)
	partikel.scale_amount_min = 0.45
	partikel.scale_amount_max = 0.95
	partikel.color = warna
	
	induk.add_child(partikel)
	induk.get_tree().create_timer(partikel.lifetime + 0.15).timeout.connect(func():
		if is_instance_valid(partikel):
			partikel.queue_free()
	)

# 5. Teks umpan balik melayang (Floating Text)
static func teks_melayang(induk: Node, pos_global: Vector2, teks: String, warna: Color = Color.WHITE) -> void:
	if not is_instance_valid(induk): return
	var label = Label.new()
	label.text = teks
	label.z_index = 60
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 42)
	label.add_theme_color_override("font_color", warna)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	
	induk.add_child(label)
	label.global_position = pos_global - Vector2(120, 30)
	label.custom_minimum_size = Vector2(240, 60)
	label.pivot_offset = Vector2(120, 30)
	label.scale = Vector2(0.5, 0.5)
	
	var t = label.create_tween().set_parallel(true)
	t.tween_property(label, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "global_position:y", label.global_position.y - 75.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.3)
	t.chain().tween_callback(label.queue_free)

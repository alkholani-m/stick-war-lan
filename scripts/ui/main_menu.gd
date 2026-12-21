extends Node2D

const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var anim_t: float = 0.0

func _ready() -> void:
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	root_ctrl = Control.new(); root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.offset_right = VIEW_W; root_ctrl.offset_bottom = VIEW_H; ui_layer.add_child(root_ctrl)

	# Title Logo on the RIGHT (Stick War: Legacy layout!)
	var title_shadow = _make_label(512, 76, 590, 86, "STICK WAR", 66, Color(0.05, 0.05, 0.08, 0.75))
	title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(title_shadow)
	var title = _make_label(508, 70, 590, 86, "STICK WAR", 66, Color(1.0, 0.98, 0.92))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(title)

	var sub = _make_label(508, 148, 590, 38, "L  E  G  A  C  Y   //   LAN", 24, Color(0.98, 0.84, 0.20))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(sub)

	# Giant Red PLAY Button (SOLO)
	var play_btn = _make_glossy_btn(664, 214, 280, 96, "PLAY", 38, Color(0.88, 0.14, 0.12), Color(1.0, 0.42, 0.36))
	play_btn.pressed.connect(func():
		Sfx.play("drum")
		Net.start_solo(Net.local_statue)
	)
	root_ctrl.add_child(play_btn)

	# Row of Colorful Legacy-Style Buttons underneath PLAY
	var lan_btn = _make_glossy_btn(542, 344, 170, 72, "LAN", 22, Color(0.14, 0.48, 0.86), Color(0.45, 0.78, 1.0))
	lan_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/lan_lobby.tscn")
	)
	root_ctrl.add_child(lan_btn)

	var armory_btn = _make_glossy_btn(722, 344, 180, 72, "STATUES
& SKINS", 16, Color(0.92, 0.68, 0.12), Color(1.0, 0.92, 0.45))
	armory_btn.pressed.connect(func():
		Sfx.play("coin")
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	root_ctrl.add_child(armory_btn)

	var shop_btn = _make_glossy_btn(912, 344, 160, 72, "PTS: %d" % Net.upgrade_points, 18, Color(0.16, 0.70, 0.32), Color(0.48, 0.96, 0.62))
	shop_btn.pressed.connect(func():
		Sfx.play("coin")
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	root_ctrl.add_child(shop_btn)

	var foot = _make_label(508, 594, 610, 32, "LOCAL IP  //  " + Net.get_local_ip(), 14, Color(0.95, 0.98, 1.0, 0.85))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root_ctrl.add_child(foot)

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _make_glossy_btn(x: float, y: float, w: float, h: float, txt: String, fsize: int, bg: Color, border_col: Color) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(4)
	sb.border_color = border_col
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh = sb.duplicate()
	sbh.bg_color = bg.lightened(0.12)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _make_label(x: float, y: float, w: float, h: float, txt: String, font_size: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size); lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	# Bright Legacy Sky Gradient
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(VIEW_W, 0), Vector2(VIEW_W, 430), Vector2(0, 430)])
	var sky_cols := PackedColorArray([
		Color(0.16, 0.46, 0.88), Color(0.16, 0.46, 0.88),
		Color(0.68, 0.88, 0.99), Color(0.68, 0.88, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# Clouds
	for ci in range(4):
		var cx: float = fmod(float(ci) * 320.0 + anim_t * 14.0, VIEW_W + 180.0) - 90.0
		var cy: float = 95.0 + float(ci % 2) * 52.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 58, cy + 16), Vector2(cx - 42, cy - 10), Vector2(cx - 10, cy - 26),
			Vector2(cx + 22, cy - 18), Vector2(cx + 58, cy + 16)
		]), Color(0.98, 0.99, 1.0, 0.88))

	# Distant Mountains
	draw_colored_polygon(PackedVector2Array([Vector2(-40, 430), Vector2(180, 230), Vector2(440, 430)]), Color(0.32, 0.54, 0.46))
	draw_colored_polygon(PackedVector2Array([Vector2(280, 430), Vector2(620, 260), Vector2(960, 430)]), Color(0.26, 0.50, 0.40))
	draw_colored_polygon(PackedVector2Array([Vector2(760, 430), Vector2(1020, 220), Vector2(1280, 430)]), Color(0.32, 0.54, 0.46))

	# Green Grass Foreground
	var g_pts := PackedVector2Array([Vector2(0, 412), Vector2(VIEW_W, 412), Vector2(VIEW_W, VIEW_H), Vector2(0, VIEW_H)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

	# --- HERO ARTWORK ON THE LEFT (Huge Spartan + Archer like Stick War: Legacy!) ---
	var bob: float = sin(anim_t * 2.2) * 3.5
	var out_col: Color = Color(0.03, 0.03, 0.05)

	# 1. Hero Archer (standing behind/beside Spartan)
	var ax: float = 340.0
	var ay: float = 470.0 + bob * 0.8
	# Quiver
	draw_line(Vector2(ax - 75, ay - 80), Vector2(ax - 10, ay + 140), out_col, 56, true)
	draw_line(Vector2(ax - 75, ay - 80), Vector2(ax - 10, ay + 140), Color(0.42, 0.24, 0.12), 46, true)
	# Body & Head
	draw_line(Vector2(ax, ay - 20), Vector2(ax + 30, ay + 180), out_col, 62, true)
	draw_circle(Vector2(ax + 24, ay - 92), 78, out_col)
	draw_circle(Vector2(ax + 24, ay - 92), 70, Color(0.11, 0.12, 0.16))
	draw_circle(Vector2(ax + 4, ay - 116), 28, Color(0.32, 0.36, 0.44, 0.35))
	# Angry glowing eyes
	draw_colored_polygon(PackedVector2Array([Vector2(ax + 48, ay - 88), Vector2(ax + 84, ay - 98), Vector2(ax + 68, ay - 78)]), Color.WHITE)
	# Bow in foreground
	draw_arc(Vector2(ax - 10, ay + 130), 170, -1.1, 0.7, 24, out_col, 24, true)
	draw_arc(Vector2(ax - 10, ay + 130), 170, -1.1, 0.7, 24, Color(0.56, 0.34, 0.14), 14, true)

	# 2. Hero Spartan (Spearton with red crest, helmet, spear & shield)
	var sx: float = 158.0
	var sy: float = 440.0 + bob
	# Spear shaft behind
	draw_line(Vector2(sx - 92, sy + 210), Vector2(sx - 108, sy - 390), out_col, 20, true)
	draw_line(Vector2(sx - 92, sy + 210), Vector2(sx - 108, sy - 390), Color(0.46, 0.30, 0.15), 12, true)
	# Torso
	draw_line(Vector2(sx, sy + 10), Vector2(sx, sy + 220), out_col, 68, true)
	# Red Spartan Plume
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 92, sy - 115), Vector2(sx - 70, sy - 205), Vector2(sx + 10, sy - 238),
		Vector2(sx + 88, sy - 195), Vector2(sx + 104, sy - 110), Vector2(sx + 10, sy - 140)
	]), out_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 84, sy - 120), Vector2(sx - 64, sy - 196), Vector2(sx + 8, sy - 228),
		Vector2(sx + 80, sy - 188), Vector2(sx + 94, sy - 118), Vector2(sx + 8, sy - 146)
	]), Color(0.92, 0.16, 0.14))
	# Helmet & Cheekguards
	draw_circle(Vector2(sx, sy - 78), 78, out_col)
	draw_circle(Vector2(sx, sy - 78), 70, Color(0.48, 0.52, 0.58))
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 36, sy - 78), Vector2(sx + 56, sy - 78), Vector2(sx + 48, sy + 10), Vector2(sx - 16, sy - 10)
	]), out_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 28, sy - 72), Vector2(sx + 48, sy - 72), Vector2(sx + 42, sy + 2), Vector2(sx - 12, sy - 14)
	]), Color(0.10, 0.11, 0.14))
	# Glowing eyes inside helmet
	draw_colored_polygon(PackedVector2Array([Vector2(sx - 18, sy - 58), Vector2(sx + 10, sy - 48), Vector2(sx - 12, sy - 40)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(sx + 20, sy - 48), Vector2(sx + 48, sy - 60), Vector2(sx + 42, sy - 40)]), Color.WHITE)
	# Iconic Shield
	draw_set_transform(Vector2(sx + 102, sy + 115), -0.15, Vector2(0.58, 1.0))
	draw_circle(Vector2.ZERO, 146, out_col)
	draw_circle(Vector2.ZERO, 134, Color(0.84, 0.18, 0.16))
	draw_circle(Vector2.ZERO, 120, Color(0.32, 0.35, 0.40))
	draw_line(Vector2(-48, 56), Vector2(0, -68), Color(0.84, 0.88, 0.92), 26, true)
	draw_line(Vector2(0, -68), Vector2(48, 56), Color(0.84, 0.88, 0.92), 26, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

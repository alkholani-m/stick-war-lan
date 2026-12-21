extends Node2D

var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var anim_t: float = 0.0

var title_shadow: Label
var title_lbl: Label
var sub_lbl: Label
var play_btn: Button
var lan_btn: Button
var armory_btn: Button
var shop_btn: Button
var foot_lbl: Label

func _ready() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(root_ctrl)

	title_shadow = _make_label("STICK WAR", 66, Color(0.05, 0.05, 0.08, 0.75))
	root_ctrl.add_child(title_shadow)
	title_lbl = _make_label("STICK WAR", 66, Color(1.0, 0.98, 0.92))
	root_ctrl.add_child(title_lbl)

	sub_lbl = _make_label("L  E  G  A  C  Y   //   LAN", 24, Color(0.98, 0.84, 0.20))
	root_ctrl.add_child(sub_lbl)

	play_btn = _make_glossy_btn("PLAY", 38, Color(0.88, 0.14, 0.12), Color(1.0, 0.42, 0.36))
	play_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/stages_menu.tscn")
	)
	root_ctrl.add_child(play_btn)

	lan_btn = _make_glossy_btn("LAN", 22, Color(0.14, 0.48, 0.86), Color(0.45, 0.78, 1.0))
	lan_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/lan_lobby.tscn")
	)
	root_ctrl.add_child(lan_btn)

	armory_btn = _make_glossy_btn("STATUES\n& SKINS", 16, Color(0.92, 0.68, 0.12), Color(1.0, 0.92, 0.45))
	armory_btn.pressed.connect(func():
		Sfx.play("coin")
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	root_ctrl.add_child(armory_btn)

	shop_btn = _make_glossy_btn("PTS: %d" % Net.upgrade_points, 18, Color(0.16, 0.70, 0.32), Color(0.48, 0.96, 0.62))
	shop_btn.pressed.connect(func():
		Sfx.play("coin")
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	root_ctrl.add_child(shop_btn)

	foot_lbl = _make_label("LOCAL IP  //  " + Net.get_local_ip(), 14, Color(0.95, 0.98, 1.0, 0.85))
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root_ctrl.add_child(foot_lbl)

	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()

func _layout_ui() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	# توزيع العناصر بالنسب المئوية (مثل CSS % / vw / vh)
	var col_center_x: float = w * 0.69 # منتصف العمود الأيمن
	var title_w: float = w * 0.50

	_place(title_shadow, col_center_x - title_w * 0.5 + 4, h * 0.115 + 4, title_w, 86)
	_place(title_lbl,    col_center_x - title_w * 0.5,     h * 0.115,     title_w, 86)
	_place(sub_lbl,      col_center_x - title_w * 0.5,     h * 0.23,      title_w, 38)

	var play_w: float = clampf(w * 0.24, 240.0, 340.0)
	var play_h: float = clampf(h * 0.145, 76.0, 108.0)
	_place(play_btn, col_center_x - play_w * 0.5, h * 0.33, play_w, play_h)

	var gap: float = 12.0
	var sub_w: float = clampf(w * 0.145, 140.0, 200.0)
	var sub_h: float = clampf(h * 0.11, 60.0, 82.0)
	var row_total: float = sub_w * 3.0 + gap * 2.0
	var row_x: float = col_center_x - row_total * 0.5
	var row_y: float = h * 0.53

	_place(lan_btn,    row_x,                          row_y, sub_w, sub_h)
	_place(armory_btn, row_x + sub_w + gap,            row_y, sub_w, sub_h)
	_place(shop_btn,   row_x + (sub_w + gap) * 2.0,    row_y, sub_w, sub_h)

	_place(foot_lbl, w * 0.45, h - 42.0, w * 0.52, 32.0)

func _place(ctrl: Control, x: float, y: float, w: float, h: float) -> void:
	ctrl.offset_left = x
	ctrl.offset_top = y
	ctrl.offset_right = x + w
	ctrl.offset_bottom = y + h

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _make_glossy_btn(txt: String, fsize: int, bg: Color, border_col: Color) -> Button:
	var btn = Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_NONE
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

func _make_label(txt: String, font_size: int, col: Color) -> Label:
	var lbl = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	var horizon_y: float = h * 0.66

	# 1. السماء بعرض الشاشة الكامل 100%
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, horizon_y), Vector2(0, horizon_y)])
	var sky_cols := PackedColorArray([
		Color(0.16, 0.46, 0.88), Color(0.16, 0.46, 0.88),
		Color(0.68, 0.88, 0.99), Color(0.68, 0.88, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# 2. الغيوم متناسبة مع العرض
	for ci in range(4):
		var cx: float = fmod(float(ci) * (w * 0.28) + anim_t * 14.0, w + 180.0) - 90.0
		var cy: float = h * (0.14 + float(ci % 2) * 0.08)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 58, cy + 16), Vector2(cx - 42, cy - 10), Vector2(cx - 10, cy - 26),
			Vector2(cx + 22, cy - 18), Vector2(cx + 58, cy + 16)
		]), Color(0.98, 0.99, 1.0, 0.88))

	# 3. الجبال تغطي 100% من العرض
	draw_colored_polygon(PackedVector2Array([Vector2(-40, horizon_y), Vector2(w * 0.16, h * 0.36), Vector2(w * 0.38, horizon_y)]), Color(0.32, 0.54, 0.46))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.24, horizon_y), Vector2(w * 0.54, h * 0.40), Vector2(w * 0.83, horizon_y)]), Color(0.26, 0.50, 0.40))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.66, horizon_y), Vector2(w * 0.88, h * 0.34), Vector2(w + 60, horizon_y)]), Color(0.32, 0.54, 0.46))

	# 4. العشب يغطي 100% من العرض والارتفاع
	var grass_top: float = h * 0.635
	var g_pts := PackedVector2Array([Vector2(0, grass_top), Vector2(w, grass_top), Vector2(w, h), Vector2(0, h)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

	# 5. رسم الشخصيات على اليسار كنسبة من ارتفاع الشاشة
	var bob: float = sin(anim_t * 2.2) * 3.5
	var out_col: Color = Color(0.03, 0.03, 0.05)

	var ax: float = w * 0.295
	var ay: float = h * 0.725 + bob * 0.8
	draw_line(Vector2(ax - 75, ay - 80), Vector2(ax - 10, ay + 140), out_col, 56, true)
	draw_line(Vector2(ax - 75, ay - 80), Vector2(ax - 10, ay + 140), Color(0.42, 0.24, 0.12), 46, true)
	draw_line(Vector2(ax, ay - 20), Vector2(ax + 30, ay + 180), out_col, 62, true)
	draw_circle(Vector2(ax + 24, ay - 92), 78, out_col)
	draw_circle(Vector2(ax + 24, ay - 92), 70, Color(0.11, 0.12, 0.16))
	draw_circle(Vector2(ax + 4, ay - 116), 28, Color(0.32, 0.36, 0.44, 0.35))
	draw_colored_polygon(PackedVector2Array([Vector2(ax + 48, ay - 88), Vector2(ax + 84, ay - 98), Vector2(ax + 68, ay - 78)]), Color.WHITE)
	draw_arc(Vector2(ax - 10, ay + 130), 170, -1.1, 0.7, 24, out_col, 24, true)
	draw_arc(Vector2(ax - 10, ay + 130), 170, -1.1, 0.7, 24, Color(0.56, 0.34, 0.14), 14, true)

	var sx: float = w * 0.137
	var sy: float = h * 0.68 + bob
	draw_line(Vector2(sx - 92, sy + 210), Vector2(sx - 108, sy - 390), out_col, 20, true)
	draw_line(Vector2(sx - 92, sy + 210), Vector2(sx - 108, sy - 390), Color(0.46, 0.30, 0.15), 12, true)
	draw_line(Vector2(sx, sy + 10), Vector2(sx, sy + 220), out_col, 68, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 92, sy - 115), Vector2(sx - 70, sy - 205), Vector2(sx + 10, sy - 238),
		Vector2(sx + 88, sy - 195), Vector2(sx + 104, sy - 110), Vector2(sx + 10, sy - 140)
	]), out_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 84, sy - 120), Vector2(sx - 64, sy - 196), Vector2(sx + 8, sy - 228),
		Vector2(sx + 80, sy - 188), Vector2(sx + 94, sy - 118), Vector2(sx + 8, sy - 146)
	]), Color(0.92, 0.16, 0.14))
	draw_circle(Vector2(sx, sy - 78), 78, out_col)
	draw_circle(Vector2(sx, sy - 78), 70, Color(0.48, 0.52, 0.58))
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 36, sy - 78), Vector2(sx + 56, sy - 78), Vector2(sx + 48, sy + 10), Vector2(sx - 16, sy - 10)
	]), out_col)
	draw_colored_polygon(PackedVector2Array([
		Vector2(sx - 28, sy - 72), Vector2(sx + 48, sy - 72), Vector2(sx + 42, sy + 2), Vector2(sx - 12, sy - 14)
	]), Color(0.10, 0.11, 0.14))
	draw_colored_polygon(PackedVector2Array([Vector2(sx - 18, sy - 58), Vector2(sx + 10, sy - 48), Vector2(sx - 12, sy - 40)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(sx + 20, sy - 48), Vector2(sx + 48, sy - 60), Vector2(sx + 42, sy - 40)]), Color.WHITE)
	draw_set_transform(Vector2(sx + 102, sy + 115), -0.15, Vector2(0.58, 1.0))
	draw_circle(Vector2.ZERO, 146, out_col)
	draw_circle(Vector2.ZERO, 134, Color(0.84, 0.18, 0.16))
	draw_circle(Vector2.ZERO, 120, Color(0.32, 0.35, 0.40))
	draw_line(Vector2(-48, 56), Vector2(0, -68), Color(0.84, 0.88, 0.92), 26, true)
	draw_line(Vector2(0, -68), Vector2(48, 56), Color(0.84, 0.88, 0.92), 26, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

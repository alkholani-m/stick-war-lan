extends Node2D

var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var points_label: Label = null
var tab_upg: Button = null
var tab_st: Button = null
var active_tab: String = "upgrades"
var panel_content: Control = null
var anim_t: float = 0.0

static var _statue_tex: Texture2D = null

const UPGRADE_DEFS: Array = [
	{"key": "weapon", "title": "WEAPONS", "col": Color(0.95, 0.38, 0.32)},
	{"key": "armor",  "title": "ARMOR",   "col": Color(0.24, 0.72, 1.0)},
	{"key": "miner",  "title": "MINERS",  "col": Color(0.96, 0.80, 0.24)},
	{"key": "castle", "title": "FORT",    "col": Color(0.24, 0.88, 0.64)},
]

func _ready() -> void:
	if _statue_tex == null and ResourceLoader.exists("res://assets/env/statue_blue.png"):
		_statue_tex = load("res://assets/env/statue_blue.png")
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ctrl)

	var back_btn = _make_wood_btn(24, 18, 118, 46, "<  BACK", 17)
	back_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	root_ctrl.add_child(back_btn)

	tab_upg = _make_wood_btn(0, 18, 198, 48, "UPGRADES", 20, Color(0.86, 0.42, 0.10))
	tab_upg.pressed.connect(func():
		active_tab = "upgrades"
		Sfx.play("coin")
		_rebuild_panel()
	)
	root_ctrl.add_child(tab_upg)

	tab_st = _make_wood_btn(0, 18, 198, 48, "STATUES", 20, Color(0.88, 0.68, 0.12))
	tab_st.pressed.connect(func():
		active_tab = "statues"
		Sfx.play("horn")
		_rebuild_panel()
	)
	root_ctrl.add_child(tab_st)

	points_label = _make_label(0, 18, 240, 46, "PTS: %d" % Net.upgrade_points, 24, Color(1.0, 0.90, 0.25))
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root_ctrl.add_child(points_label)

	panel_content = Control.new()
	panel_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(panel_content)

	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()
	_rebuild_panel()

func _layout_ui() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	if tab_upg:
		tab_upg.offset_left = w * 0.5 - 206.0
		tab_upg.offset_right = tab_upg.offset_left + 198.0
	if tab_st:
		tab_st.offset_left = w * 0.5 + 8.0
		tab_st.offset_right = tab_st.offset_left + 198.0
	if points_label:
		points_label.offset_left = w - 268.0
		points_label.offset_right = w - 28.0
	if panel_content:
		panel_content.offset_left = 0
		panel_content.offset_right = w
		panel_content.offset_top = 0
		panel_content.offset_bottom = h

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _rebuild_panel() -> void:
	if points_label:
		points_label.text = "PTS: %d" % Net.upgrade_points
	for ch in panel_content.get_children():
		ch.queue_free()

	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	if active_tab == "upgrades":
		# فقط أزرار الترقية الشفافة/الصغيرة أسفل كل جندي أو تمثال — بدون أي مربعات أو إطار خشبي!
		var slot_xs: Array = [w * 0.34, w * 0.49, w * 0.64, w * 0.79]
		var base_y: float = h * 0.66

		for i in range(UPGRADE_DEFS.size()):
			var d: Dictionary = UPGRADE_DEFS[i]
			var key: String = d["key"]
			var lvl: int = int(Net.local_upgrades[key])
			var tint: Color = Net.get_tier_tint(lvl)
			var cx: float = slot_xs[i]

			var tl = _make_label(cx - 75.0, base_y, 150.0, 26.0, d["title"], 17, Color(1.0, 0.98, 0.92))
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel_content.add_child(tl)

			# المربعات/الشرطات الصغيرة التي تمتلئ عند الترقية (3 مستويات)
			for p in range(3):
				var pip = ColorRect.new()
				pip.offset_left = cx - 42.0 + float(p) * 30.0
				pip.offset_top = base_y + 28.0
				pip.offset_right = pip.offset_left + 24.0
				pip.offset_bottom = pip.offset_top + 14.0
				pip.color = tint if p < lvl else Color(0.10, 0.14, 0.10, 0.75)
				panel_content.add_child(pip)

			var can_up: bool = Net.upgrade_points > 0 and lvl < Net.MAX_UPGRADE_LVL
			var btn_txt: String = "MAX" if lvl >= Net.MAX_UPGRADE_LVL else "+ UPGRADE"
			var up_btn = _make_wood_btn(cx - 60.0, base_y + 50.0, 120.0, 38.0, btn_txt, 14, d["col"].darkened(0.18) if can_up else Color(0.18, 0.22, 0.18, 0.80))
			up_btn.disabled = not can_up
			var ukey: String = key
			up_btn.pressed.connect(func():
				if Net.buy_upgrade(ukey):
					Sfx.play("coin")
					_rebuild_panel()
			)
			panel_content.add_child(up_btn)
	else:
		# شاشة التماثيل تبقى مرتبة ونظيفة في المنتصف على التلة
		var total_w: float = 3.0 * 252.0 + 2.0 * 32.0
		var start_x: float = (w - total_w) * 0.5
		var card_y: float = h * 0.42
		for i in range(Net.STATUES.size()):
			var st: Dictionary = Net.STATUES[i]
			var is_sel: bool = (Net.local_statue == i)
			var card = Button.new()
			card.offset_left = start_x + float(i) * 284.0
			card.offset_top = card_y
			card.offset_right = card.offset_left + 252.0
			card.offset_bottom = card_y + 250.0
			card.focus_mode = Control.FOCUS_NONE
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.28, 0.18, 0.09, 0.90) if is_sel else Color(0.18, 0.12, 0.06, 0.82)
			sb.set_corner_radius_all(14)
			sb.set_border_width_all(4 if is_sel else 2)
			sb.border_color = st["accent"] if is_sel else Color(0.56, 0.42, 0.24)
			card.add_theme_stylebox_override("normal", sb)
			card.add_theme_stylebox_override("hover", sb)
			card.add_theme_stylebox_override("pressed", sb)
			var idx: int = i
			card.pressed.connect(func():
				Net.local_statue = idx
				Sfx.play("horn")
				_rebuild_panel()
			)
			panel_content.add_child(card)

			if _statue_tex:
				var tr = TextureRect.new()
				tr.texture = _statue_tex
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
				tr.offset_left = 76; tr.offset_top = 10; tr.offset_right = 176; tr.offset_bottom = 142
				if i == 1: tr.self_modulate = Color(1.0, 0.84, 0.32)
				elif i == 2: tr.self_modulate = Color(0.46, 0.96, 0.78)
				card.add_child(tr)

			var nl = _make_label(0, 148, 252, 28, st["code"], 22, st["accent"])
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(nl)
			var sl = _make_label(0, 178, 252, 22, "HP %d  |  G %d" % [st["hp"], st["gold"]], 14, Color(0.95, 0.92, 0.86))
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(sl)
			var eq = _make_label(0, 206, 252, 24, "✓ EQUIPPED" if is_sel else "SELECT", 15, Color(0.32, 0.96, 0.45) if is_sel else Color(0.84, 0.78, 0.66))
			eq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(eq)

func _make_wood_btn(x: float, y: float, w: float, h: float, txt: String, fsize: int, bg: Color = Color(0.46, 0.28, 0.12)) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.set_corner_radius_all(10)
	sb.set_border_width_all(3); sb.border_color = Color(0.82, 0.64, 0.28)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _make_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	# 1. سماء كاملة بعرض الشاشة
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.62), Vector2(0, h * 0.62)])
	var sky_cols := PackedColorArray([
		Color(0.18, 0.48, 0.88), Color(0.18, 0.48, 0.88),
		Color(0.66, 0.86, 0.99), Color(0.66, 0.86, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# 2. تلة عشب خضراء واسعة بدون أي إطار خشبي يغطيها!
	var g_pts := PackedVector2Array([
		Vector2(0, h * 0.56), Vector2(w * 0.5, h * 0.48), Vector2(w, h * 0.56),
		Vector2(w, h), Vector2(0, h)
	])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.26, 0.68, 0.26), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

	if active_tab != "upgrades":
		return

	# 3. التمثال المختار على اليسار
	var ground_y: float = h * 0.62
	if _statue_tex:
		var tint: Color = Color.WHITE
		if Net.local_statue == 1: tint = Color(1.0, 0.84, 0.32)
		elif Net.local_statue == 2: tint = Color(0.46, 0.96, 0.78)
		draw_texture_rect(_statue_tex, Rect2(w * 0.08, ground_y - 210.0, 124, 214), false, tint)

	# 4. الجنود في وضع تدريب متحرك على التلة فوق أزرارهم مباشرة
	var out_col: Color = Color(0.05, 0.05, 0.07)
	var fill: Color = Color(0.11, 0.12, 0.16)
	var slot_xs: Array = [w * 0.34, w * 0.49, w * 0.64, w * 0.79]
	var swing: float = sin(anim_t * 6.0)
	var bob: float = absf(sin(anim_t * 3.5)) * 4.0

	# جندي السيف + درع يتدرب على التلويح بالسيف (WEAPONS)
	var ux0: float = slot_xs[0]
	var uy0: float = ground_y - bob
	_draw_training_stick(ux0, uy0, 1.15, out_col, fill)
	draw_arc(Vector2(ux0, uy0 - 66), 9.0, PI, TAU, 12, Color(0.20, 0.62, 1.0), 3.6, true)
	draw_line(Vector2(ux0 + 10, uy0 - 44), Vector2(ux0 + 38, uy0 - 52 + swing * 22.0), Color(0.86, 0.90, 0.94), 4.8, true)

	# جندي الرمح والدرع يتدرب على صد الضربات (ARMOR)
	var ux1: float = slot_xs[1]
	var uy1: float = ground_y - bob * 0.7
	_draw_training_stick(ux1, uy1, 1.25, out_col, fill)
	draw_colored_polygon(PackedVector2Array([Vector2(ux1 - 10, uy1 - 76), Vector2(ux1, uy1 - 92), Vector2(ux1 + 10, uy1 - 76)]), Color(0.20, 0.62, 1.0))
	draw_line(Vector2(ux1 + 14, uy1 - 16), Vector2(ux1 + 14 + swing * 6.0, uy1 - 88), Color(0.56, 0.34, 0.14), 4.0, true)
	draw_rect(Rect2(ux1 - 24, uy1 - 62 + swing * 4.0, 12, 34), Color(0.24, 0.72, 1.0))

	# عامل المنجم يتدرب بالفأس (MINERS)
	var ux2: float = slot_xs[2]
	var uy2: float = ground_y - bob * 0.9
	_draw_training_stick(ux2, uy2, 1.10, out_col, fill)
	draw_arc(Vector2(ux2, uy2 - 66), 9.0, PI, TAU, 12, Color(0.95, 0.78, 0.16), 4.5, true)
	draw_line(Vector2(ux2 + 8, uy2 - 42), Vector2(ux2 + 34, uy2 - 58 + swing * 20.0), Color(0.56, 0.34, 0.14), 4.2, true)

	# برج قلعة مصغر + عملاق/رامي لحماية الحصن (FORT)
	var ux3: float = slot_xs[3]
	var uy3: float = ground_y
	draw_rect(Rect2(ux3 - 26, uy3 - 78, 52, 78), Color(0.42, 0.44, 0.48))
	draw_rect(Rect2(ux3 - 30, uy3 - 90, 14, 14), Color(0.42, 0.44, 0.48))
	draw_rect(Rect2(ux3 - 7, uy3 - 90, 14, 14), Color(0.42, 0.44, 0.48))
	draw_rect(Rect2(ux3 + 16, uy3 - 90, 14, 14), Color(0.42, 0.44, 0.48))
	draw_rect(Rect2(ux3 - 10, uy3 - 34, 20, 34), Color(0.22, 0.15, 0.08))

func _draw_training_stick(ux: float, uy: float, sc: float, out_col: Color, fill: Color) -> void:
	draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux - 8 * sc, uy), out_col, 7.0 * sc, true)
	draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux + 8 * sc, uy), out_col, 7.0 * sc, true)
	draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux, uy - 48 * sc), out_col, 9.6 * sc, true)
	draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux, uy - 48 * sc), fill, 6.4 * sc, true)
	draw_circle(Vector2(ux, uy - 58 * sc), 9.0 * sc, out_col)
	draw_circle(Vector2(ux, uy - 58 * sc), 7.6 * sc, fill)

extends Node2D

const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var points_label: Label = null
var active_tab: String = "upgrades" # "upgrades" or "statues"
var panel_content: Control = null
var anim_t: float = 0.0

static var _statue_tex: Texture2D = null

const UPGRADE_DEFS: Array = [
	{"key": "weapon", "title": "WEAPONS", "desc": "+22% DMG",       "col": Color(0.95, 0.38, 0.32)},
	{"key": "armor",  "title": "ARMOR",   "desc": "+22% HP",        "col": Color(0.24, 0.72, 1.0)},
	{"key": "miner",  "title": "MINERS",  "desc": "+35 GOLD/SPEED", "col": Color(0.96, 0.80, 0.24)},
	{"key": "castle", "title": "FORT",    "desc": "HP & ARCHERS",   "col": Color(0.24, 0.88, 0.64)},
]

func _ready() -> void:
	if _statue_tex == null and ResourceLoader.exists("res://assets/env/statue_blue.png"):
		_statue_tex = load("res://assets/env/statue_blue.png")
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	root_ctrl = Control.new(); root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.offset_right = VIEW_W; root_ctrl.offset_bottom = VIEW_H; ui_layer.add_child(root_ctrl)

	var back_btn = _make_wood_btn(24, 18, 118, 46, "<  BACK", 17)
	back_btn.pressed.connect(func(): Sfx.play("drum"); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	root_ctrl.add_child(back_btn)

	# Top Legacy-style Tabs
	var tab_upg = _make_wood_btn(360, 18, 198, 48, "UPGRADES", 20, Color(0.86, 0.42, 0.10))
	tab_upg.pressed.connect(func(): active_tab = "upgrades"; Sfx.play("coin"); _rebuild_panel())
	root_ctrl.add_child(tab_upg)

	var tab_st = _make_wood_btn(574, 18, 198, 48, "STATUES", 20, Color(0.88, 0.68, 0.12))
	tab_st.pressed.connect(func(): active_tab = "statues"; Sfx.play("horn"); _rebuild_panel())
	root_ctrl.add_child(tab_st)

	points_label = _make_label(880, 18, 240, 46, "PTS: %d" % Net.upgrade_points, 24, Color(1.0, 0.90, 0.25))
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root_ctrl.add_child(points_label)

	panel_content = Control.new()
	panel_content.offset_left = 108; panel_content.offset_top = 344; panel_content.offset_right = 1044; panel_content.offset_bottom = 626
	root_ctrl.add_child(panel_content)

	_rebuild_panel()

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _rebuild_panel() -> void:
	if points_label: points_label.text = "PTS: %d" % Net.upgrade_points
	for ch in panel_content.get_children():
		ch.queue_free()

	if active_tab == "upgrades":
		for i in range(UPGRADE_DEFS.size()):
			var d: Dictionary = UPGRADE_DEFS[i]
			var key: String = d["key"]
			var lvl: int = int(Net.local_upgrades[key])
			var tint: Color = Net.get_tier_tint(lvl)
			var card = Panel.new()
			card.offset_left = 20.0 + float(i) * 228.0; card.offset_top = 18; card.offset_right = card.offset_left + 210.0; card.offset_bottom = 264
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.24, 0.15, 0.08, 0.95)
			sb.set_corner_radius_all(12)
			sb.set_border_width_all(3)
			sb.border_color = d["col"]
			card.add_theme_stylebox_override("panel", sb)
			panel_content.add_child(card)

			var tl = _make_label(0, 18, 210, 32, d["title"], 22, Color(1.0, 0.96, 0.88))
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(tl)
			var dl = _make_label(0, 52, 210, 24, d["desc"], 14, Color(0.92, 0.84, 0.66))
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(dl)

			for p in range(3):
				var pip = ColorRect.new()
				pip.offset_left = 36 + p * 48; pip.offset_top = 98; pip.offset_right = pip.offset_left + 38; pip.offset_bottom = 118
				pip.color = tint if p < lvl else Color(0.14, 0.10, 0.06)
				card.add_child(pip)

			var lv_lbl = _make_label(0, 128, 210, 24, "LEVEL %d / 3" % lvl, 15, tint)
			lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(lv_lbl)

			var can_up: bool = Net.upgrade_points > 0 and lvl < Net.MAX_UPGRADE_LVL
			var up_btn = _make_wood_btn(24, 174, 162, 50, "MAX" if lvl >= Net.MAX_UPGRADE_LVL else "UPGRADE (-1)", 16, d["col"].darkened(0.2) if can_up else Color(0.26, 0.22, 0.18))
			up_btn.disabled = not can_up
			var ukey: String = key
			up_btn.pressed.connect(func():
				if Net.buy_upgrade(ukey): Sfx.play("coin"); _rebuild_panel()
			)
			card.add_child(up_btn)
	else:
		# Real Statues selection using the actual game statue sprite!
		for i in range(Net.STATUES.size()):
			var st: Dictionary = Net.STATUES[i]
			var is_sel: bool = (Net.local_statue == i)
			var card = Button.new()
			card.offset_left = 54.0 + float(i) * 288.0; card.offset_top = 18; card.offset_right = card.offset_left + 252.0; card.offset_bottom = 264
			card.focus_mode = Control.FOCUS_NONE
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0.28, 0.18, 0.09, 0.96) if is_sel else Color(0.20, 0.12, 0.06, 0.92)
			sb.set_corner_radius_all(12)
			sb.set_border_width_all(4 if is_sel else 2)
			sb.border_color = st["accent"] if is_sel else Color(0.46, 0.34, 0.20)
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
				tr.offset_left = 76; tr.offset_top = 10; tr.offset_right = 176; tr.offset_bottom = 148
				if i == 1: tr.self_modulate = Color(1.0, 0.84, 0.32)
				elif i == 2: tr.self_modulate = Color(0.46, 0.96, 0.78)
				card.add_child(tr)

			var nl = _make_label(0, 152, 252, 30, st["code"], 22, st["accent"])
			nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(nl)
			var sl = _make_label(0, 184, 252, 24, "HP %d  |  G %d" % [st["hp"], st["gold"]], 14, Color(0.95, 0.92, 0.86))
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card.add_child(sl)
			var eq = _make_label(0, 212, 252, 26, "✓ EQUIPPED" if is_sel else "SELECT", 15, Color(0.32, 0.96, 0.45) if is_sel else Color(0.84, 0.78, 0.66))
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
	var lbl = Label.new(); lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _draw() -> void:
	# Sunny Legacy Sky & Rolling Grass Hill
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(VIEW_W, 0), Vector2(VIEW_W, 340), Vector2(0, 340)])
	var sky_cols := PackedColorArray([
		Color(0.18, 0.48, 0.88), Color(0.18, 0.48, 0.88),
		Color(0.66, 0.86, 0.99), Color(0.66, 0.86, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# Hill grass
	var g_pts := PackedVector2Array([Vector2(0, 290), Vector2(VIEW_W * 0.5, 250), Vector2(VIEW_W, 290), Vector2(VIEW_W, VIEW_H), Vector2(0, VIEW_H)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.26, 0.68, 0.26), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

	# Live Preview of Selected Statue on the left of the hill
	if _statue_tex:
		var tint: Color = Color.WHITE
		if Net.local_statue == 1: tint = Color(1.0, 0.84, 0.32)
		elif Net.local_statue == 2: tint = Color(0.46, 0.96, 0.78)
		draw_texture_rect(_statue_tex, Rect2(148, 128, 118, 200), false, tint)

	# Lineup of the army units standing on the hill (like Stick War: Legacy!)
	var bob: float = sin(anim_t * 3.0) * 2.0
	var out_col: Color = Color(0.05, 0.05, 0.07)
	var fill: Color = Color(0.11, 0.12, 0.16)
	var xs: Array = [360.0, 465.0, 565.0, 675.0, 785.0, 915.0]
	for i in range(xs.size()):
		var ux: float = xs[i]
		var uy: float = 318.0 + bob * (0.6 if i == 5 else 1.0)
		var sc: float = 1.65 if i == 5 else (1.12 if i == 3 else 1.0)
		draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux - 8 * sc, uy), out_col, 7.0 * sc, true)
		draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux + 8 * sc, uy), out_col, 7.0 * sc, true)
		draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux, uy - 48 * sc), out_col, 9.6 * sc, true)
		draw_line(Vector2(ux, uy - 24 * sc), Vector2(ux, uy - 48 * sc), fill, 6.4 * sc, true)
		draw_circle(Vector2(ux, uy - 58 * sc), 9.0 * sc, out_col)
		draw_circle(Vector2(ux, uy - 58 * sc), 7.6 * sc, fill)
		if i == 0: # Miner gold helmet
			draw_arc(Vector2(ux, uy - 60 * sc), 8.2 * sc, PI, TAU, 12, Color(0.95, 0.78, 0.16), 4.5, true)
		elif i == 1: # Sword headband
			draw_arc(Vector2(ux, uy - 58 * sc), 8.0 * sc, PI, TAU, 12, Color(0.20, 0.62, 1.0), 3.4, true)
			draw_line(Vector2(ux + 8, uy - 36), Vector2(ux + 34, uy - 44), Color(0.84, 0.88, 0.92), 4.0, true)
		elif i == 2: # Archer bow
			draw_arc(Vector2(ux + 8, uy - 38), 14.0, -1.2, 1.2, 12, Color(0.56, 0.34, 0.14), 3.2, true)
		elif i == 3: # Spearton crest & shield
			draw_colored_polygon(PackedVector2Array([Vector2(ux - 9, uy - 64), Vector2(ux, uy - 78), Vector2(ux + 9, uy - 64)]), Color(0.20, 0.62, 1.0))
			draw_line(Vector2(ux + 12, uy - 16), Vector2(ux + 12, uy - 78), Color(0.56, 0.34, 0.14), 3.5, true)
		elif i == 4: # Magikill staff
			draw_line(Vector2(ux + 14, uy - 8), Vector2(ux + 14, uy - 64), Color(0.46, 0.28, 0.14), 3.5, true)
			draw_circle(Vector2(ux + 14, uy - 68), 6.0, Color(0.24, 0.76, 0.98))
		elif i == 5: # Giant club
			draw_line(Vector2(ux + 16, uy - 48), Vector2(ux + 46, uy - 84), Color(0.46, 0.28, 0.14), 10.0, true)

	# Wooden Lower Panel Frame (Stick War: Legacy style!)
	draw_rect(Rect2(96, 334, 960, 300), Color(0.32, 0.19, 0.08, 0.96))
	draw_rect(Rect2(96, 334, 960, 300), Color(0.84, 0.66, 0.28), false, 4.0)

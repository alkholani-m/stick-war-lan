extends Node2D
const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var selected_statue: int = 0
var statue_cards: Array = []
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null

class StatuePreview extends Control:
	var col: Color = Color(0.18, 0.56, 0.96)
	var accent: Color = Color(0.96, 0.80, 0.24)
	var statue_id: int = 0
	func _init(p_id: int, p_col: Color, p_acc: Color) -> void:
		statue_id = p_id; col = p_col; accent = p_acc; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var cx: float = size.x * 0.5; var by: float = size.y - 10.0
		draw_circle(Vector2(cx, by - 56), 54, Color(col.r, col.g, col.b, 0.12))
		# Stepped marble pedestal
		draw_rect(Rect2(cx - 44, by - 10, 88, 10), Color(0.20, 0.23, 0.30))
		draw_rect(Rect2(cx - 34, by - 22, 68, 12), Color(0.32, 0.36, 0.44))
		# Flowing cape
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 18, by - 78), Vector2(cx + 18, by - 78), Vector2(cx + 30, by - 22), Vector2(cx - 26, by - 22)]), col.darkened(0.45))
		# Sculpted torso with shading
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 20, by - 78), Vector2(cx + 20, by - 78), Vector2(cx + 14, by - 22), Vector2(cx - 14, by - 22)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 20, by - 78), Vector2(cx, by - 78), Vector2(cx, by - 22), Vector2(cx - 14, by - 22)]), col.lightened(0.22))
		# Armored pauldrons
		draw_circle(Vector2(cx - 22, by - 74), 9.0, col.lightened(0.25))
		draw_circle(Vector2(cx + 22, by - 74), 9.0, col.darkened(0.15))
		# Heroic weapon / shield
		if statue_id == 0:
			draw_line(Vector2(cx + 28, by - 26), Vector2(cx + 28, by - 114), Color(0.92, 0.96, 1.0), 4.5)
			draw_line(Vector2(cx + 18, by - 46), Vector2(cx + 38, by - 46), accent, 4.0)
		elif statue_id == 1:
			draw_line(Vector2(cx + 28, by - 26), Vector2(cx + 28, by - 82), accent, 4.5)
			draw_circle(Vector2(cx + 28, by - 86), 11.0, accent)
			draw_circle(Vector2(cx + 28, by - 86), 6.0, Color(1, 0.98, 0.8))
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(cx, by - 68), Vector2(cx + 18, by - 58), Vector2(cx + 13, by - 34), Vector2(cx, by - 22), Vector2(cx - 13, by - 34), Vector2(cx - 18, by - 58)]), accent)
		draw_circle(Vector2(cx, by - 94), 14, col.lightened(0.24))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 14, by - 104), Vector2(cx - 8, by - 120), Vector2(cx, by - 108), Vector2(cx + 8, by - 120), Vector2(cx + 14, by - 104)]), accent)

func _ready() -> void:
	selected_statue = Net.local_statue
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	root_ctrl = Control.new(); root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.offset_right = VIEW_W; root_ctrl.offset_bottom = VIEW_H; ui_layer.add_child(root_ctrl)

	var title = _make_label(0, 28, VIEW_W, 56, "STICK WAR  //  LAN", 40, Color(0.96, 0.98, 1.0)); title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(title)
	var sub = _make_label(0, 88, VIEW_W, 26, "SELECT STATUE", 14, Color(0.28, 0.80, 0.98)); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(sub)
	for i in range(Net.STATUES.size()):
		var st: Dictionary = Net.STATUES[i]
		var card = Button.new(); card.offset_left = 240.0 + float(i) * 230.0; card.offset_top = 128; card.offset_right = card.offset_left + 212.0; card.offset_bottom = 358; card.focus_mode = Control.FOCUS_NONE
		var idx: int = i
		card.pressed.connect(func(): selected_statue = idx; Net.local_statue = idx; Sfx.play("horn"); _refresh_cards())
		root_ctrl.add_child(card)
		var pr = StatuePreview.new(i, st["color"], st["accent"]); pr.offset_left = 10; pr.offset_top = 10; pr.offset_right = 202; pr.offset_bottom = 152; card.add_child(pr)
		var nl = _make_label(0, 150, 212, 28, st["code"], 19, st["accent"]); nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(nl)
		var sl = _make_label(0, 180, 212, 24, "HP  %d   |   G  %d" % [st["hp"], st["gold"]], 13, Color(0.84, 0.89, 0.95)); sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(sl)
		var il = _make_label(0, 202, 212, 20, "+%d / CYCLE" % st["passive"], 11, Color(0.55, 0.68, 0.82)); il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card.add_child(il)
		statue_cards.append(card)
	_refresh_cards()

	var solo_btn = _make_mode_button(140, 408, 280, 96, "SOLO", "VS AI", Color(0.08, 0.44, 0.34), Color(0.22, 0.88, 0.64), "res://assets/icons/cmd_attack.png")
	solo_btn.pressed.connect(func(): Sfx.play("drum"); Net.start_solo(selected_statue)); root_ctrl.add_child(solo_btn)
	var lan_btn = _make_mode_button(436, 408, 280, 96, "LAN", "MULTIPLAYER", Color(0.11, 0.32, 0.58), Color(0.25, 0.80, 1.0), "res://assets/icons/cmd_defend.png")
	lan_btn.pressed.connect(func(): Sfx.play("drum"); Net.local_statue = selected_statue; get_tree().change_scene_to_file("res://lan_lobby.tscn")); root_ctrl.add_child(lan_btn)
	var upg_btn = _make_mode_button(732, 408, 280, 96, "ARMORY", "PTS: %d" % Net.upgrade_points, Color(0.42, 0.28, 0.08), Color(0.98, 0.82, 0.24), "res://assets/weapons/sword.png")
	upg_btn.pressed.connect(func(): Sfx.play("coin"); Net.local_statue = selected_statue; get_tree().change_scene_to_file("res://upgrades_menu.tscn")); root_ctrl.add_child(upg_btn)
	var foot = _make_label(0, 588, VIEW_W, 28, "LOCAL IP  //  " + Net.get_local_ip(), 13, Color(0.50, 0.60, 0.72)); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(foot)

func _make_mode_button(x: float, y: float, w: float, h: float, title_txt: String, sub_txt: String, bg: Color, border_col: Color, icon_path: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h; btn.focus_mode = Control.FOCUS_NONE
	var sb = StyleBoxFlat.new(); sb.bg_color = bg; sb.corner_radius_top_left = 12; sb.corner_radius_top_right = 12; sb.corner_radius_bottom_left = 12; sb.corner_radius_bottom_right = 12
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2; sb.border_color = border_col
	btn.add_theme_stylebox_override("normal", sb)
	if ResourceLoader.exists(icon_path):
		var tr = TextureRect.new(); tr.texture = load(icon_path); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; tr.offset_left = 20; tr.offset_top = 22; tr.offset_right = 72; tr.offset_bottom = 74; btn.add_child(tr)
	btn.add_child(_make_label(84, 22, w - 94, 34, title_txt, 25, Color(0.97, 0.99, 1.0)))
	btn.add_child(_make_label(84, 56, w - 94, 22, sub_txt, 13, border_col.lightened(0.2)))
	return btn

func _make_label(x: float, y: float, w: float, h: float, txt: String, font_size: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size); lbl.add_theme_color_override("font_color", col)
	return lbl

func _refresh_cards() -> void:
	for i in range(statue_cards.size()):
		var sb = StyleBoxFlat.new(); sb.corner_radius_top_left = 12; sb.corner_radius_top_right = 12; sb.corner_radius_bottom_left = 12; sb.corner_radius_bottom_right = 12
		if i == selected_statue:
			sb.bg_color = Color(0.10, 0.16, 0.25, 1.0); sb.border_width_left = 3; sb.border_width_right = 3; sb.border_width_top = 3; sb.border_width_bottom = 3; sb.border_color = Net.STATUES[i]["accent"]
		else:
			sb.bg_color = Color(0.065, 0.09, 0.14, 0.96); sb.border_width_left = 1; sb.border_width_right = 1; sb.border_width_top = 1; sb.border_width_bottom = 1; sb.border_color = Color(0.20, 0.26, 0.36)
		statue_cards[i].add_theme_stylebox_override("normal", sb)

func _draw() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.055, 0.09))
	draw_rect(Rect2(0, 0, VIEW_W, 4), Color(0.18, 0.76, 0.96))
	draw_rect(Rect2(0, VIEW_H - 4, VIEW_W, 4), Color(0.95, 0.78, 0.22))

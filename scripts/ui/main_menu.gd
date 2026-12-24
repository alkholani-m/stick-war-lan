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
var motes: Array = []

# كائن خفيف لتمريره للـ Rigs الحقيقية (السياف، الرماح، الرامي) في القائمة الرئيسية
class HeroDummy extends Node2D:
	var team: int = 0
	var facing_dir: float = 1.0
	var unit_scale: float = 1.0
	var z_height: float = 0.0
	var knock_rot: float = 0.0
	var hit_flash: float = 0.0
	var is_dying: bool = false
	var death_elapsed: float = 0.0
	var swing_timer: float = 0.0
	var _atk_elapsed: float = 0.0
	var _atk_duration: float = 0.5
	var _atk_anim_type: String = ""
	var is_moving: bool = false
	var walk_phase: float = 0.0
	var run_blend: float = 0.0
	var anim_time: float = 0.0
	var shield_mode: String = "none"
	var has_spear: bool = true
	var mining_state: String = "idle"
	var carried_gold: int = 0
	var _mine_hit_phase: float = 0.0
	var battlefield: Node2D = null

var d_sword: HeroDummy
var d_spear: HeroDummy
var d_archer: HeroDummy

func _ready() -> void:
	d_sword = HeroDummy.new(); d_sword.unit_scale = 2.05; d_sword.facing_dir = 1.0; add_child(d_sword)
	d_spear = HeroDummy.new(); d_spear.unit_scale = 2.25; d_spear.facing_dir = 1.0; d_spear.shield_mode = "shield_wall"; add_child(d_spear)
	d_archer = HeroDummy.new(); d_archer.unit_scale = 1.95; d_archer.facing_dir = 1.0; add_child(d_archer)

	# جزيئات ضوء/غبار ذهبية خفيفة في الجو
	for i in range(26):
		motes.append({
			"x": randf(),
			"y": randf(),
			"r": randf_range(1.6, 3.6),
			"spd": randf_range(0.015, 0.045),
			"phase": randf() * TAU
		})

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(root_ctrl)

	title_shadow = _make_label("STICK WAR", 68, Color(0.04, 0.03, 0.02, 0.85))
	root_ctrl.add_child(title_shadow)
	title_lbl = _make_label("STICK WAR", 68, Color(1.0, 0.96, 0.86))
	root_ctrl.add_child(title_lbl)

	sub_lbl = _make_label("L  E  G  A  C  Y   //   LAN", 22, Color("#eab308"))
	root_ctrl.add_child(sub_lbl)

	play_btn = _make_glossy_btn("PLAY", 38, Color(0.86, 0.16, 0.12), Color(1.0, 0.72, 0.30))
	play_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/stages_menu.tscn")
	)
	root_ctrl.add_child(play_btn)

	lan_btn = _make_glossy_btn("LAN", 22, Color(0.14, 0.46, 0.82), Color(0.55, 0.84, 1.0))
	lan_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/lan_lobby.tscn")
	)
	root_ctrl.add_child(lan_btn)

	armory_btn = _make_glossy_btn("STATUES\n& SKINS", 16, Color(0.84, 0.60, 0.10), Color(1.0, 0.90, 0.48))
	armory_btn.pressed.connect(func():
		Sfx.play("coin")
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	root_ctrl.add_child(armory_btn)

	shop_btn = _make_glossy_btn("PTS: %d" % Net.upgrade_points, 18, Color(0.14, 0.64, 0.28), Color(0.54, 0.96, 0.64))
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

	var col_center_x: float = w * 0.72
	var title_w: float = w * 0.46

	_place(title_shadow, col_center_x - title_w * 0.5 + 4, h * 0.12 + 4, title_w, 86)
	_place(title_lbl,    col_center_x - title_w * 0.5,     h * 0.12,     title_w, 86)
	_place(sub_lbl,      col_center_x - title_w * 0.5,     h * 0.235,    title_w, 36)

	var play_w: float = clampf(w * 0.24, 240.0, 340.0)
	var play_h: float = clampf(h * 0.145, 76.0, 108.0)
	_place(play_btn, col_center_x - play_w * 0.5, h * 0.34, play_w, play_h)

	var gap: float = 12.0
	var sub_w: float = clampf(w * 0.138, 132.0, 192.0)
	var sub_h: float = clampf(h * 0.11, 60.0, 80.0)
	var row_total: float = sub_w * 3.0 + gap * 2.0
	var row_x: float = col_center_x - row_total * 0.5
	var row_y: float = h * 0.54

	_place(lan_btn,    row_x,                       row_y, sub_w, sub_h)
	_place(armory_btn, row_x + sub_w + gap,         row_y, sub_w, sub_h)
	_place(shop_btn,   row_x + (sub_w + gap) * 2.0, row_y, sub_w, sub_h)

	_place(foot_lbl, w * 0.45, h - 40.0, w * 0.52, 30.0)

func _place(ctrl: Control, x: float, y: float, w: float, h: float) -> void:
	ctrl.offset_left = x; ctrl.offset_top = y; ctrl.offset_right = x + w; ctrl.offset_bottom = y + h

func _process(delta: float) -> void:
	anim_t += delta
	# حركة تنفس قوية وهادئة للأبطال الثلاثة
	d_spear.anim_time = anim_t
	d_spear.walk_phase = fmod(anim_t * 0.35, 1.0)
	d_sword.anim_time = anim_t + 1.2
	d_sword.walk_phase = fmod(anim_t * 0.45 + 0.3, 1.0)
	d_archer.anim_time = anim_t + 2.4
	d_archer.walk_phase = fmod(anim_t * 0.38 + 0.6, 1.0)
	for m in motes:
		m["y"] = fmod(m["y"] - float(m["spd"]) * delta + 1.0, 1.0)
	queue_redraw()

func _make_glossy_btn(txt: String, fsize: int, bg: Color, border_col: Color) -> Button:
	var btn = Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.set_corner_radius_all(12)
	sb.set_border_width_all(4); sb.border_color = border_col
	sb.shadow_color = Color(0, 0, 0, 0.50); sb.shadow_size = 8; sb.shadow_offset = Vector2(0, 5)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh = sb.duplicate(); sbh.bg_color = bg.lightened(0.12)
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

	# 1. سماء سينمائية متدرجة (أزرق ملكي ← ذهبي دافئ عند الأفق)
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, horizon_y), Vector2(0, horizon_y)])
	var sky_cols := PackedColorArray([
		Color(0.08, 0.24, 0.54), Color(0.10, 0.28, 0.60),
		Color(0.92, 0.72, 0.44), Color(0.76, 0.84, 0.96)
	])
	draw_polygon(sky_pts, sky_cols)

	# 2. الشمس المتوهجة خلف الجبال
	var sun_pos := Vector2(w * 0.46, h * 0.46)
	draw_circle(sun_pos, 180.0, Color(1.0, 0.88, 0.46, 0.10))
	draw_circle(sun_pos, 115.0, Color(1.0, 0.90, 0.50, 0.18))
	draw_circle(sun_pos, 62.0, Color(1.0, 0.94, 0.65, 0.88))

	# 3. غيوم ناعمة متحركة
	for ci in range(5):
		var cx: float = fmod(float(ci) * (w * 0.24) + anim_t * 10.0, w + 220.0) - 110.0
		var cy: float = h * (0.14 + float(ci % 3) * 0.09)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 72, cy + 16), Vector2(cx - 50, cy - 8), Vector2(cx - 12, cy - 26),
			Vector2(cx + 28, cy - 18), Vector2(cx + 72, cy + 16)
		]), Color(1.0, 0.96, 0.88, 0.42))

	# 4. جبال متدرجة الطبقات مع إضاءة خلفية (Atmospheric Depth)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-60, horizon_y), Vector2(w * 0.14, h * 0.28), Vector2(w * 0.36, horizon_y)
	]), Color(0.20, 0.34, 0.42))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.20, horizon_y), Vector2(w * 0.48, h * 0.34), Vector2(w * 0.78, horizon_y)
	]), Color(0.16, 0.28, 0.34))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.62, horizon_y), Vector2(w * 0.86, h * 0.26), Vector2(w + 60, horizon_y)
	]), Color(0.18, 0.32, 0.38))

	# 5. تلة خضراء خلفية مقوسة
	var back_hill := PackedVector2Array([Vector2(0, h)])
	for i in range(25):
		var t: float = float(i) / 24.0
		back_hill.append(Vector2(t * w, h * 0.63 - sin(t * PI) * (h * 0.09)))
	back_hill.append(Vector2(w, h))
	draw_colored_polygon(back_hill, Color(0.12, 0.38, 0.16))

	# 6. الأرض الكروية الأمامية بتدرّج لوني عميق
	var front_hill := PackedVector2Array([Vector2(0, h)])
	var front_cols := PackedColorArray([Color(0.05, 0.20, 0.08)])
	for i in range(25):
		var t: float = float(i) / 24.0
		front_hill.append(Vector2(t * w, h * 0.71 - sin(t * PI) * (h * 0.08)))
		front_cols.append(Color(0.18, 0.56, 0.20))
	front_hill.append(Vector2(w, h))
	front_cols.append(Color(0.05, 0.20, 0.08))
	draw_polygon(front_hill, front_cols)

	# 7. عرض الأبطال الحقيقيين (الرامي، الرماح، السياف) بأقوى مستوياتهم (الذهبي الملكي Level 3)
	var saved_parts: Dictionary = Net.part_upgrades.duplicate()
	for k in Net.part_upgrades.keys():
		Net.part_upgrades[k] = 3

	var ground_y: float = h * 0.855
	var breath_archer: float = sin(anim_t * 2.2 + 0.5) * 1.6
	var breath_spear: float = sin(anim_t * 2.0) * 1.8
	var breath_sword: float = sin(anim_t * 2.5 + 1.4) * 1.8

	# ظلال أرضية تحت الأبطال
	_draw_hero_shadow(w * 0.14, ground_y + 6.0, 56.0)
	_draw_hero_shadow(w * 0.26, ground_y + 14.0, 74.0)
	_draw_hero_shadow(w * 0.40, ground_y + 8.0, 62.0)

	# الرامي في الخلف قليلاً
	draw_set_transform(Vector2(w * 0.14, ground_y - 2.0 + breath_archer), 0.0, Vector2.ONE)
	ArcherRig.draw_unit(self, d_archer)

	# السياف على اليمين
	draw_set_transform(Vector2(w * 0.40, ground_y + 2.0 + breath_sword), 0.0, Vector2.ONE)
	SwordRig.draw_unit(self, d_sword)

	# الرماح الأضخم في المقدمة
	draw_set_transform(Vector2(w * 0.26, ground_y + 10.0 + breath_spear), 0.0, Vector2.ONE)
	SpearRig.draw_unit(self, d_spear)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# استعادة مستويات اللاعب الحقيقية فوراً بعد الرسم
	Net.part_upgrades = saved_parts

	# 8. جزيئات الضوء الذهبية المتصاعدة في الجو
	for m in motes:
		var mx: float = float(m["x"]) * w + sin(anim_t * 1.5 + float(m["phase"])) * 14.0
		var my: float = float(m["y"]) * h
		var alpha: float = 0.25 + 0.35 * absf(sin(anim_t * 2.0 + float(m["phase"])))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(1.0, 0.90, 0.45, alpha))

func _draw_hero_shadow(cx: float, cy: float, rx: float) -> void:
	draw_set_transform(Vector2(cx, cy), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

extends Node2D

var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var diff_btn: Button = null
var diff_popup: Control = null
var stage_buttons: Array = []
var stage_labels: Array = []
var stage_points: Array = []
var anim_t: float = 0.0

# كائن خفيف لتمريره إلى SwordRig الحقيقي
class MapDummy extends Node2D:
	var team: int = 0
	var facing_dir: float = 1.0
	var unit_scale: float = 0.72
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
	var run_blend: float = 1.0
	var anim_time: float = 0.0
	var shield_mode: String = "none"
	var has_spear: bool = true
	var mining_state: String = "idle"
	var carried_gold: int = 0
	var _mine_hit_phase: float = 0.0
	var battlefield: Node2D = null

var hero: MapDummy = null
var hero_pos: Vector2 = Vector2.ZERO
var hero_target_pos: Vector2 = Vector2.ZERO
var hero_moving: bool = false
var pending_stage_id: int = -1
var selected_stage_idx: int = 0

func _ready() -> void:
	hero = MapDummy.new()
	add_child(hero)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ctrl)

	var back_btn = _make_wood_btn(24, 18, 128, 46, "<  BACK", 17)
	back_btn.pressed.connect(func():
		Sfx.play("drum")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	root_ctrl.add_child(back_btn)

	diff_btn = _make_wood_btn(0, 18, 220, 46, "", 16)
	diff_btn.pressed.connect(func():
		Sfx.play("horn")
		_show_difficulty_popup(true)
	)
	root_ctrl.add_child(diff_btn)

	for i in range(Campaign.STAGES.size()):
		var sdata: Dictionary = Campaign.STAGES[i]
		var sid: int = int(sdata["id"])
		var unlocked: bool = (sid <= Campaign.unlocked_stage)
		var bg: Color = Color(0.88, 0.68, 0.14) if unlocked else Color(0.24, 0.26, 0.30)
		var btn = _make_round_stage_btn(str(sid), bg, unlocked)
		btn.disabled = not unlocked
		var target_id: int = sid
		var target_idx: int = i
		btn.pressed.connect(func():
			if hero_moving:
				return
			Sfx.play("horn")
			selected_stage_idx = target_idx
			pending_stage_id = target_id
			hero_target_pos = stage_points[target_idx]
			if hero_pos.distance_to(hero_target_pos) < 8.0:
				_on_hero_arrived()
			else:
				hero.facing_dir = 1.0 if hero_target_pos.x >= hero_pos.x else -1.0
				hero_moving = true
				hero.is_moving = true
		)
		root_ctrl.add_child(btn)
		stage_buttons.append(btn)

		var lbl = Label.new()
		lbl.text = sdata["name"] if unlocked else "مقفل"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86) if unlocked else Color(0.68, 0.70, 0.74))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctrl.add_child(lbl)
		stage_labels.append(lbl)

	_build_difficulty_popup()
	_refresh_diff_button()
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()

	# وضع السياف عند آخر مرحلة مفتوحة عند فتح الخريطة
	var init_idx: int = clampi(Campaign.current_stage - 1, 0, maxi(0, stage_points.size() - 1))
	selected_stage_idx = init_idx
	if stage_points.size() > 0:
		hero_pos = stage_points[init_idx]
		hero_target_pos = hero_pos

func _on_hero_arrived() -> void:
	hero_moving = false
	hero.is_moving = false
	Campaign.current_stage = pending_stage_id
	if not Campaign.difficulty_chosen_once:
		_show_difficulty_popup(false, true)
	else:
		_start_stage()

func _process(delta: float) -> void:
	anim_t += delta
	hero.anim_time = anim_t
	if hero_moving:
		var move_spd: float = 340.0
		var dir: Vector2 = hero_target_pos - hero_pos
		var dist: float = dir.length()
		if dist <= move_spd * delta:
			hero_pos = hero_target_pos
			_on_hero_arrived()
		else:
			hero_pos += dir.normalized() * move_spd * delta
			hero.walk_phase = fmod(hero.walk_phase + delta * 2.8, 1.0)
	else:
		hero.walk_phase = fmod(hero.walk_phase + delta * 0.45, 1.0)
	queue_redraw()

func _refresh_diff_button() -> void:
	if not diff_btn:
		return
	var d: Dictionary = Campaign.get_difficulty_data()
	diff_btn.text = "الصعوبة: %s" % d["name"]
	var sb = StyleBoxFlat.new()
	sb.bg_color = d["col"].darkened(0.35)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(3)
	sb.border_color = d["col"]
	diff_btn.add_theme_stylebox_override("normal", sb)
	diff_btn.add_theme_stylebox_override("hover", sb)
	diff_btn.add_theme_stylebox_override("pressed", sb)

func _build_difficulty_popup() -> void:
	diff_popup = ColorRect.new()
	diff_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diff_popup.color = Color(0.02, 0.03, 0.06, 0.78)
	diff_popup.visible = false
	root_ctrl.add_child(diff_popup)

	var panel = Panel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -280; panel.offset_right = 280
	panel.offset_top = -170; panel.offset_bottom = 170
	var psb = StyleBoxFlat.new()
	psb.bg_color = Color(0.24, 0.15, 0.08, 0.98)
	psb.set_corner_radius_all(16)
	psb.set_border_width_all(4)
	psb.border_color = Color(0.92, 0.74, 0.24)
	panel.add_theme_stylebox_override("panel", psb)
	diff_popup.add_child(panel)

	var title = Label.new()
	title.text = "اختر مستوى الصعوبة"
	title.offset_left = 0; title.offset_right = 560
	title.offset_top = 22; title.offset_bottom = 66
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	panel.add_child(title)

	for i in range(Campaign.DIFFICULTIES.size()):
		var dd: Dictionary = Campaign.DIFFICULTIES[i]
		var btn = _make_wood_btn(60, 86 + i * 74, 440, 56, "%s  (%s)" % [dd["name"], dd["en"]], 21, dd["col"].darkened(0.32))
		var did: int = int(dd["id"])
		btn.pressed.connect(func():
			Sfx.play("coin")
			Campaign.set_difficulty(did)
			_refresh_diff_button()
			var start_after: bool = bool(diff_popup.get_meta("start_after", false))
			diff_popup.visible = false
			if start_after:
				_start_stage()
		)
		panel.add_child(btn)

func _show_difficulty_popup(_can_close: bool, start_after: bool = false) -> void:
	if not diff_popup:
		return
	diff_popup.set_meta("start_after", start_after)
	diff_popup.visible = true
	diff_popup.move_to_front()

func _start_stage() -> void:
	Net.reset_network()
	get_tree().change_scene_to_file("res://scenes/battlefield.tscn")

func _layout_ui() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	if diff_btn:
		diff_btn.offset_left = w - 246.0
		diff_btn.offset_right = w - 24.0

	stage_points.clear()
	var count: int = stage_buttons.size()
	var margin_x: float = w * 0.13
	var span_x: float = w - margin_x * 2.0
	for i in range(count):
		var frac: float = float(i) / float(maxi(1, count - 1))
		var cx: float = margin_x + frac * span_x
		var wave_y: float = sin(frac * PI * 2.2) * (h * 0.11)
		var cy: float = h * 0.56 + wave_y
		stage_points.append(Vector2(cx, cy))

		var b: Button = stage_buttons[i]
		b.offset_left = cx - 32.0; b.offset_right = cx + 32.0
		b.offset_top = cy - 32.0; b.offset_bottom = cy + 32.0
		var l: Label = stage_labels[i]
		l.offset_left = cx - 72.0; l.offset_right = cx + 72.0
		l.offset_top = cy + 36.0; l.offset_bottom = cy + 62.0

	if not hero_moving and selected_stage_idx < stage_points.size():
		hero_pos = stage_points[selected_stage_idx]
		hero_target_pos = hero_pos

func _make_round_stage_btn(txt: String, bg: Color, unlocked: bool) -> Button:
	var btn = Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04) if unlocked else Color(0.60, 0.64, 0.68))
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(32)
	sb.set_border_width_all(4)
	sb.border_color = Color.WHITE if unlocked else Color(0.16, 0.18, 0.22)
	sb.shadow_color = Color(0, 0, 0, 0.45); sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh = sb.duplicate(); sbh.bg_color = bg.lightened(0.14)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _make_wood_btn(x: float, y: float, w: float, h: float, txt: String, fsize: int, bg: Color = Color(0.46, 0.28, 0.12)) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.set_corner_radius_all(10)
	sb.set_border_width_all(3); sb.border_color = Color(0.88, 0.70, 0.28)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y

	# 1. خلفية خريطة Inamorta (بحر محيط + قارة خضراء/صحراوية متدرجة)
	var sea_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	var sea_cols := PackedColorArray([
		Color(0.08, 0.22, 0.36), Color(0.10, 0.26, 0.42),
		Color(0.06, 0.16, 0.28), Color(0.06, 0.16, 0.28)
	])
	draw_polygon(sea_pts, sea_cols)

	# قارة الخريطة الرئيسية بحواف متعرجة ناعمة
	var land_pts := PackedVector2Array([
		Vector2(w * 0.04, h * 0.34), Vector2(w * 0.18, h * 0.22),
		Vector2(w * 0.42, h * 0.18), Vector2(w * 0.68, h * 0.22),
		Vector2(w * 0.92, h * 0.30), Vector2(w * 0.96, h * 0.62),
		Vector2(w * 0.84, h * 0.82), Vector2(w * 0.56, h * 0.86),
		Vector2(w * 0.22, h * 0.82), Vector2(w * 0.04, h * 0.68)
	])
	draw_colored_polygon(land_pts, Color(0.18, 0.42, 0.22))
	draw_polyline(land_pts + PackedVector2Array([land_pts[0]]), Color(0.76, 0.68, 0.46, 0.65), 6.0, true)

	# مناطق تضاريس: سهول خضراء يساراً، صحراء في الوسط، جبال داكنة يميناً
	draw_circle(Vector2(w * 0.24, h * 0.54), h * 0.24, Color(0.24, 0.54, 0.24, 0.55))
	draw_circle(Vector2(w * 0.54, h * 0.56), h * 0.22, Color(0.68, 0.56, 0.30, 0.42))
	draw_circle(Vector2(w * 0.82, h * 0.52), h * 0.20, Color(0.32, 0.26, 0.22, 0.55))

	# 2. المسار المنقط بين المراحل
	for i in range(stage_points.size() - 1):
		var p1: Vector2 = stage_points[i]
		var p2: Vector2 = stage_points[i + 1]
		var unlocked_seg: bool = (i + 2 <= Campaign.unlocked_stage)
		var col: Color = Color("#eab308") if unlocked_seg else Color(0.34, 0.36, 0.40, 0.72)
		var steps: int = 8
		for s in range(steps):
			var t0: float = float(s) / float(steps)
			var t1: float = t0 + 0.55 / float(steps)
			draw_line(p1.lerp(p2, t0), p1.lerp(p2, minf(1.0, t1)), col, 5.5, true)

	# 3. توهّج ذهبي نابض تحت المرحلة المختارة حالياً + تماثيل مصغّرة للمراحل المفتوحة
	for i in range(stage_points.size()):
		var pt: Vector2 = stage_points[i]
		var sid: int = int(Campaign.STAGES[i]["id"])
		var unlocked: bool = (sid <= Campaign.unlocked_stage)
		if i == selected_stage_idx:
			var pulse: float = 40.0 + sin(anim_t * 5.0) * 6.0
			draw_arc(pt, pulse, 0, TAU, 28, Color(1.0, 0.90, 0.32, 0.85), 4.0)
		if unlocked:
			StatueRig.draw_statue(self, i % 4, pt + Vector2(0, -34.0), 0.16, 1.0)

	# 4. السياف الحقيقي (SwordRig) يتحرك على الخريطة فوق النقاط
	if hero_pos != Vector2.ZERO:
		draw_set_transform(hero_pos + Vector2(0, -28.0), 0.0, Vector2.ONE)
		SwordRig.draw_unit(self, hero)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
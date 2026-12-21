extends Node2D

var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var diff_btn: Button = null
var diff_popup: Control = null
var stage_buttons: Array = []
var stage_labels: Array = []
var anim_t: float = 0.0

func _ready() -> void:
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
		var bg: Color = Color(0.92, 0.72, 0.16) if unlocked else Color(0.28, 0.30, 0.34)
		var btn = _make_round_stage_btn(str(sid), bg, unlocked)
		btn.disabled = not unlocked
		var target_id: int = sid
		btn.pressed.connect(func():
			Sfx.play("horn")
			Campaign.current_stage = target_id
			if not Campaign.difficulty_chosen_once:
				_show_difficulty_popup(false, true)
			else:
				_start_stage()
		)
		root_ctrl.add_child(btn)
		stage_buttons.append(btn)

		var lbl = Label.new()
		lbl.text = sdata["name"] if unlocked else "مقفل"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.75, 0.78, 0.82))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctrl.add_child(lbl)
		stage_labels.append(lbl)

	_build_difficulty_popup()
	_refresh_diff_button()
	get_viewport().size_changed.connect(_layout_ui)
	_layout_ui()

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _refresh_diff_button() -> void:
	if not diff_btn: return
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
	if not diff_popup: return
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

	var count: int = stage_buttons.size()
	var margin_x: float = w * 0.14
	var span_x: float = w - margin_x * 2.0
	for i in range(count):
		var frac: float = float(i) / float(maxi(1, count - 1))
		var cx: float = margin_x + frac * span_x
		var cy: float = h * (0.56 if (i % 2 == 0) else 0.44)
		var b: Button = stage_buttons[i]
		b.offset_left = cx - 38.0; b.offset_right = cx + 38.0
		b.offset_top = cy - 38.0; b.offset_bottom = cy + 38.0
		var l: Label = stage_labels[i]
		l.offset_left = cx - 72.0; l.offset_right = cx + 72.0
		l.offset_top = cy + 44.0; l.offset_bottom = cy + 72.0

func _make_round_stage_btn(txt: String, bg: Color, unlocked: bool) -> Button:
	var btn = Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 26)
	btn.add_theme_color_override("font_color", Color(0.10, 0.08, 0.04) if unlocked else Color(0.65, 0.68, 0.72))
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(38)
	sb.set_border_width_all(4)
	sb.border_color = Color.WHITE if unlocked else Color(0.16, 0.18, 0.22)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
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

	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.62), Vector2(0, h * 0.62)])
	var sky_cols := PackedColorArray([
		Color(0.16, 0.46, 0.88), Color(0.16, 0.46, 0.88),
		Color(0.66, 0.86, 0.99), Color(0.66, 0.86, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	var g_pts := PackedVector2Array([Vector2(0, h * 0.56), Vector2(w * 0.5, h * 0.48), Vector2(w, h * 0.56), Vector2(w, h), Vector2(0, h)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.26, 0.68, 0.26), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

	var count: int = stage_buttons.size()
	var margin_x: float = w * 0.14
	var span_x: float = w - margin_x * 2.0
	for i in range(count - 1):
		var f1: float = float(i) / float(maxi(1, count - 1))
		var f2: float = float(i + 1) / float(maxi(1, count - 1))
		var p1 := Vector2(margin_x + f1 * span_x, h * (0.56 if (i % 2 == 0) else 0.44))
		var p2 := Vector2(margin_x + f2 * span_x, h * (0.56 if ((i + 1) % 2 == 0) else 0.44))
		var col: Color = Color(0.98, 0.84, 0.24) if (i + 2 <= Campaign.unlocked_stage) else Color(0.28, 0.32, 0.36, 0.72)
		draw_line(p1, p2, col, 6.0, true)

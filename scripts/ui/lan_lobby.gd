extends Node2D
var view_state: String = "choose"
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var panel_choose: Control = null
var panel_host: Control = null
var panel_join: Control = null
var back_btn: Button = null
var title_lbl: Label = null
var title_shadow: Label = null
var sub_lbl: Label = null
var room_name_input: LineEdit = null
var host_port_input: LineEdit = null
var host_status_label: Label = null
var host_ip_label: Label = null
var join_status_label: Label = null
var rooms_container: VBoxContainer = null
var manual_ip_input: LineEdit = null
var manual_port_input: LineEdit = null
var anim_t: float = 0.0

class SpinnerControl extends Control:
	var mode_kind: String = "spinner"
	var t: float = 0.0
	func _init(p_kind: String) -> void:
		mode_kind = p_kind; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(delta: float) -> void:
		t += delta; queue_redraw()
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if mode_kind == "spinner":
			draw_arc(c, 34.0, 0, TAU, 36, Color(0.20, 0.12, 0.06), 6.0)
			draw_arc(c, 34.0, t * 4.2, t * 4.2 + 2.2, 24, Color(0.98, 0.82, 0.22), 6.0)
			draw_circle(c, 8.0, Color(1.0, 0.90, 0.35, 0.65 + 0.35 * sin(t * 5.0)))
		else:
			draw_arc(c, 22.0, 0, TAU, 28, Color(0.98, 0.82, 0.22, 0.45), 2.5)
			draw_arc(c, 12.0, 0, TAU, 20, Color(0.98, 0.82, 0.22, 0.30), 2.0)
			var ang: float = t * 3.6
			draw_line(c, c + Vector2(cos(ang), sin(ang)) * 22.0, Color(0.32, 0.96, 0.55), 3.0)
			draw_circle(c, 3.5, Color(1.0, 0.90, 0.35))

func _ready() -> void:
	Net.status_changed.connect(_on_status_changed)
	Net.rooms_updated.connect(_on_rooms_updated)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root_ctrl)

	title_shadow = _make_label(0, 26, 1152, 52, "LAN  BATTLE", 40, Color(0.08, 0.05, 0.02, 0.85))
	title_shadow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(title_shadow)

	title_lbl = _make_label(0, 22, 1152, 52, "LAN  BATTLE", 40, Color(1.0, 0.96, 0.86))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(title_lbl)

	var st: Dictionary = Net.STATUES[Net.local_statue]
	sub_lbl = _make_label(0, 74, 1152, 26, "STATUE: %s   |   LOCAL IP: %s" % [st["code"], Net.get_local_ip()], 15, Color(1.0, 0.88, 0.25))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_ctrl.add_child(sub_lbl)

	_build_choose_panel()
	_build_host_panel()
	_build_join_panel()

	# إضافة زر BACK في الآخر مع move_to_front لضمان عمله فوق كل اللوحات
	back_btn = _make_wood_btn(24, 20, 128, 48, "<  BACK", Color(0.46, 0.28, 0.12), Color(0.90, 0.72, 0.30), 17)
	back_btn.pressed.connect(func():
		Sfx.play("drum")
		Net.reset_network()
		if view_state == "choose":
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		else:
			_set_state("choose")
	)
	root_ctrl.add_child(back_btn)
	back_btn.move_to_front()

	_set_state("choose")
	get_viewport().size_changed.connect(_center_panels)
	_center_panels()

func _process(delta: float) -> void:
	anim_t += delta
	queue_redraw()

func _center_panels() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var offset_x: float = (vp.x - 1152.0) * 0.5
	if title_shadow:
		title_shadow.offset_left = 3; title_shadow.offset_right = vp.x + 3
	if title_lbl:
		title_lbl.offset_left = 0; title_lbl.offset_right = vp.x
	if sub_lbl:
		sub_lbl.offset_left = 0; sub_lbl.offset_right = vp.x
	for p in [panel_choose, panel_host, panel_join]:
		if p:
			p.offset_left = offset_x
			p.offset_right = offset_x + 1152.0
			p.offset_top = (vp.y - 648.0) * 0.5
			p.offset_bottom = p.offset_top + 648.0

func _make_wood_panel(x: float, y: float, w: float, h: float, bg: Color = Color(0.28, 0.17, 0.08, 0.94)) -> Panel:
	var p = Panel.new()
	p.offset_left = x; p.offset_top = y; p.offset_right = x + w; p.offset_bottom = y + h
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(4)
	sb.border_color = Color(0.86, 0.68, 0.28)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 5)
	p.add_theme_stylebox_override("panel", sb)
	return p

func _build_choose_panel() -> void:
	panel_choose = Control.new()
	panel_choose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_choose.offset_right = 1152; panel_choose.offset_bottom = 648
	root_ctrl.add_child(panel_choose)

	var box = _make_wood_panel(296, 138, 560, 96)
	panel_choose.add_child(box)
	box.add_child(_make_label(24, 10, 140, 22, "ROOM NAME", 13, Color(0.95, 0.85, 0.60)))
	room_name_input = LineEdit.new()
	room_name_input.offset_left = 24; room_name_input.offset_top = 36; room_name_input.offset_right = 340; room_name_input.offset_bottom = 76
	room_name_input.text = "ROOM-1"
	box.add_child(room_name_input)

	box.add_child(_make_label(364, 10, 100, 22, "PORT", 13, Color(0.95, 0.85, 0.60)))
	host_port_input = LineEdit.new()
	host_port_input.offset_left = 364; host_port_input.offset_top = 36; host_port_input.offset_right = 534; host_port_input.offset_bottom = 76
	host_port_input.text = str(Net.DEFAULT_PORT)
	box.add_child(host_port_input)

	var host_btn = _make_wood_btn(296, 266, 266, 178, "HOST\n\nCREATE ROOM", Color(0.84, 0.18, 0.14), Color(1.0, 0.72, 0.30), 23)
	host_btn.pressed.connect(func():
		Sfx.play("drum")
		var p: int = int(host_port_input.text) if host_port_input.text.is_valid_int() else Net.DEFAULT_PORT
		if Net.host_game(p, Net.local_statue, room_name_input.text) == OK:
			host_ip_label.text = "%s : %d" % [Net.get_local_ip(), p]
			host_status_label.text = "WAITING FOR OPPONENT..."
			_set_state("host")
	)
	panel_choose.add_child(host_btn)

	var join_btn = _make_wood_btn(590, 266, 266, 178, "JOIN\n\nFIND ROOM", Color(0.14, 0.50, 0.86), Color(0.75, 0.90, 1.0), 23)
	join_btn.pressed.connect(func():
		Sfx.play("horn")
		_set_state("join")
		_clear_rooms_ui("SCANNING LOCAL NETWORK...")
		Net.start_discovery()
	)
	panel_choose.add_child(join_btn)

func _build_host_panel() -> void:
	panel_host = Control.new()
	panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_host.offset_right = 1152; panel_host.offset_bottom = 648
	root_ctrl.add_child(panel_host)

	var bg = _make_wood_panel(306, 152, 540, 368)
	panel_host.add_child(bg)
	var sp = SpinnerControl.new("spinner")
	sp.offset_left = 226; sp.offset_top = 40; sp.offset_right = 314; sp.offset_bottom = 128
	bg.add_child(sp)

	host_status_label = _make_label(0, 142, 540, 34, "WAITING FOR OPPONENT...", 20, Color(1.0, 0.96, 0.88))
	host_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg.add_child(host_status_label)

	var t = _make_label(0, 190, 540, 22, "ROOM ADDRESS", 13, Color(0.95, 0.84, 0.58))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg.add_child(t)

	host_ip_label = _make_label(0, 214, 540, 42, "127.0.0.1 : 7777", 28, Color(1.0, 0.88, 0.24))
	host_ip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg.add_child(host_ip_label)

	var cancel_btn = _make_wood_btn(160, 288, 220, 50, "CANCEL", Color(0.68, 0.16, 0.14), Color(1.0, 0.65, 0.35), 18)
	cancel_btn.pressed.connect(func():
		Sfx.play("drum")
		Net.reset_network()
		_set_state("choose")
	)
	bg.add_child(cancel_btn)

func _build_join_panel() -> void:
	panel_join = Control.new()
	panel_join.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_join.offset_right = 1152; panel_join.offset_bottom = 648
	root_ctrl.add_child(panel_join)

	var bg = _make_wood_panel(216, 128, 720, 328)
	panel_join.add_child(bg)
	var radar = SpinnerControl.new("radar")
	radar.offset_left = 20; radar.offset_top = 12; radar.offset_right = 70; radar.offset_bottom = 62
	bg.add_child(radar)

	join_status_label = _make_label(80, 20, 460, 34, "SCANNING LOCAL NETWORK...", 17, Color(1.0, 0.90, 0.35))
	bg.add_child(join_status_label)

	var refresh_btn = _make_wood_btn(580, 16, 120, 38, "REFRESH", Color(0.16, 0.56, 0.32), Color(0.65, 0.98, 0.72), 14)
	refresh_btn.pressed.connect(func():
		Sfx.play("horn")
		_clear_rooms_ui("SCANNING LOCAL NETWORK...")
		Net.start_discovery()
	)
	bg.add_child(refresh_btn)

	var scroll = ScrollContainer.new()
	scroll.offset_left = 20; scroll.offset_top = 72; scroll.offset_right = 700; scroll.offset_bottom = 310
	bg.add_child(scroll)
	rooms_container = VBoxContainer.new()
	rooms_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_container.add_theme_constant_override("separation", 10)
	scroll.add_child(rooms_container)

	var m_bg = _make_wood_panel(216, 472, 720, 86)
	panel_join.add_child(m_bg)
	m_bg.add_child(_make_label(20, 8, 160, 22, "MANUAL IP", 12, Color(0.95, 0.84, 0.58)))
	manual_ip_input = LineEdit.new()
	manual_ip_input.offset_left = 20; manual_ip_input.offset_top = 34; manual_ip_input.offset_right = 350; manual_ip_input.offset_bottom = 72
	manual_ip_input.text = "127.0.0.1"
	m_bg.add_child(manual_ip_input)

	manual_port_input = LineEdit.new()
	manual_port_input.offset_left = 366; manual_port_input.offset_top = 34; manual_port_input.offset_right = 486; manual_port_input.offset_bottom = 72
	manual_port_input.text = str(Net.DEFAULT_PORT)
	m_bg.add_child(manual_port_input)

	var direct_btn = _make_wood_btn(504, 32, 196, 42, "CONNECT", Color(0.14, 0.50, 0.86), Color(0.75, 0.90, 1.0), 16)
	direct_btn.pressed.connect(func():
		Sfx.play("drum")
		var p: int = int(manual_port_input.text) if manual_port_input.text.is_valid_int() else Net.DEFAULT_PORT
		Net.join_game(manual_ip_input.text, p, Net.local_statue)
	)
	m_bg.add_child(direct_btn)

func _set_state(s: String) -> void:
	view_state = s
	panel_choose.visible = (s == "choose")
	panel_host.visible = (s == "host")
	panel_join.visible = (s == "join")

func _clear_rooms_ui(msg: String) -> void:
	if join_status_label: join_status_label.text = msg
	if not rooms_container: return
	for ch in rooms_container.get_children(): ch.queue_free()

func _on_rooms_updated(rooms: Array) -> void:
	if not rooms_container: return
	for ch in rooms_container.get_children(): ch.queue_free()
	if rooms.size() == 0:
		join_status_label.text = "SCANNING LOCAL NETWORK..."
		var e = Label.new()
		e.text = "NO ROOMS FOUND YET..."
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
		rooms_container.add_child(e)
		return
	join_status_label.text = "ROOMS FOUND: %d" % rooms.size()
	for r in rooms:
		var row = Panel.new()
		row.custom_minimum_size = Vector2(660, 62)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.20, 0.12, 0.06, 0.95)
		sb.set_corner_radius_all(8)
		sb.border_width_left = 4; sb.border_color = Color(0.98, 0.82, 0.24)
		row.add_theme_stylebox_override("panel", sb)
		rooms_container.add_child(row)
		var st_code: String = Net.STATUES[clampi(int(r["statue"]), 0, Net.STATUES.size() - 1)]["code"]
		row.add_child(_make_label(18, 8, 420, 26, r["name"], 18, Color(1.0, 0.96, 0.88)))
		row.add_child(_make_label(18, 34, 420, 20, "%s:%d   |   %s   |   1/2" % [r["ip"], r["port"], st_code], 12, Color(0.95, 0.84, 0.56)))
		var rip: String = r["ip"]; var rport: int = int(r["port"])
		var jb = _make_wood_btn(520, 11, 120, 40, "JOIN", Color(0.16, 0.64, 0.34), Color(0.68, 0.98, 0.72), 15)
		jb.pressed.connect(func(): Net.join_game(rip, rport, Net.local_statue))
		row.add_child(jb)

func _on_status_changed(text: String) -> void:
	if view_state == "host" and host_status_label: host_status_label.text = text
	elif view_state == "join" and join_status_label: join_status_label.text = text

func _make_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	return lbl

func _make_wood_btn(x: float, y: float, w: float, h: float, txt: String, bg: Color, border_col: Color, fsize: int) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color.WHITE)
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg; sb.set_corner_radius_all(12)
	sb.set_border_width_all(4); sb.border_color = border_col
	sb.shadow_color = Color(0, 0, 0, 0.42); sb.shadow_size = 6; sb.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh = sb.duplicate(); sbh.bg_color = bg.lightened(0.12)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var w: float = vp.x
	var h: float = vp.y
	var horizon_y: float = h * 0.68

	# سماء + جبال + عشب بنفس روح Stick War
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, horizon_y), Vector2(0, horizon_y)])
	var sky_cols := PackedColorArray([
		Color(0.16, 0.46, 0.88), Color(0.16, 0.46, 0.88),
		Color(0.68, 0.88, 0.99), Color(0.68, 0.88, 0.99)
	])
	draw_polygon(sky_pts, sky_cols)

	# غيوم متحركة
	for ci in range(4):
		var cx: float = fmod(float(ci) * (w * 0.28) + anim_t * 12.0, w + 180.0) - 90.0
		var cy: float = h * (0.14 + float(ci % 2) * 0.08)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - 56, cy + 16), Vector2(cx - 40, cy - 10), Vector2(cx - 8, cy - 26),
			Vector2(cx + 22, cy - 18), Vector2(cx + 56, cy + 16)
		]), Color(0.98, 0.99, 1.0, 0.88))

	# جبال
	draw_colored_polygon(PackedVector2Array([Vector2(-40, horizon_y), Vector2(w * 0.16, h * 0.36), Vector2(w * 0.38, horizon_y)]), Color(0.32, 0.54, 0.46))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.24, horizon_y), Vector2(w * 0.54, h * 0.40), Vector2(w * 0.83, horizon_y)]), Color(0.26, 0.50, 0.40))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.66, horizon_y), Vector2(w * 0.88, h * 0.34), Vector2(w + 60, horizon_y)]), Color(0.32, 0.54, 0.46))

	# تلة العشب
	var grass_top: float = h * 0.635
	var g_pts := PackedVector2Array([Vector2(0, grass_top), Vector2(w, grass_top), Vector2(w, h), Vector2(0, h)])
	var g_cols := PackedColorArray([
		Color(0.24, 0.64, 0.25), Color(0.24, 0.64, 0.25),
		Color(0.10, 0.36, 0.14), Color(0.10, 0.36, 0.14)
	])
	draw_polygon(g_pts, g_cols)

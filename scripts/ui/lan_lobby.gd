extends Node2D
const VIEW_W: float = 1152.0
const VIEW_H: float = 648.0
var view_state: String = "choose"
var ui_layer: CanvasLayer = null
var root_ctrl: Control = null
var panel_choose: Control = null
var panel_host: Control = null
var panel_join: Control = null
var room_name_input: LineEdit = null
var host_port_input: LineEdit = null
var host_status_label: Label = null
var host_ip_label: Label = null
var join_status_label: Label = null
var rooms_container: VBoxContainer = null
var manual_ip_input: LineEdit = null
var manual_port_input: LineEdit = null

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
			draw_arc(c, 34.0, 0, TAU, 36, Color(0.16, 0.22, 0.32), 5.0)
			draw_arc(c, 34.0, t * 4.2, t * 4.2 + 2.2, 24, Color(0.22, 0.80, 1.0), 5.0)
			draw_circle(c, 8.0, Color(0.96, 0.80, 0.24, 0.65 + 0.35 * sin(t * 5.0)))
		else:
			draw_arc(c, 22.0, 0, TAU, 28, Color(0.22, 0.80, 1.0, 0.35), 2.0)
			draw_arc(c, 12.0, 0, TAU, 20, Color(0.22, 0.80, 1.0, 0.25), 1.5)
			var ang: float = t * 3.6
			draw_line(c, c + Vector2(cos(ang), sin(ang)) * 22.0, Color(0.22, 0.90, 0.72), 2.5)
			draw_circle(c, 3.5, Color(0.96, 0.80, 0.24))

func _ready() -> void:
	Net.status_changed.connect(_on_status_changed); Net.rooms_updated.connect(_on_rooms_updated)
	ui_layer = CanvasLayer.new(); add_child(ui_layer)
	root_ctrl = Control.new(); root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.offset_right = VIEW_W; root_ctrl.offset_bottom = VIEW_H; ui_layer.add_child(root_ctrl)

	var title = _make_label(0, 28, VIEW_W, 48, "LAN  MULTIPLAYER", 32, Color(0.96, 0.98, 1.0)); title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(title)
	var st: Dictionary = Net.STATUES[Net.local_statue]
	var sub = _make_label(0, 74, VIEW_W, 24, "STATUE: %s   |   LOCAL IP: %s" % [st["code"], Net.get_local_ip()], 13, st["accent"]); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root_ctrl.add_child(sub)
	var back_btn = _make_btn(28, 28, 110, 42, "<  BACK", Color(0.12, 0.16, 0.24), Color(0.32, 0.42, 0.56), 15)
	back_btn.pressed.connect(func():
		Net.reset_network()
		if view_state == "choose": get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		else: _set_state("choose")
	)
	root_ctrl.add_child(back_btn)
	_build_choose_panel(); _build_host_panel(); _build_join_panel(); _set_state("choose")

func _build_choose_panel() -> void:
	panel_choose = Control.new(); panel_choose.offset_right = VIEW_W; panel_choose.offset_bottom = VIEW_H; root_ctrl.add_child(panel_choose)
	var box = ColorRect.new(); box.offset_left = 296; box.offset_top = 136; box.offset_right = 856; box.offset_bottom = 224; box.color = Color(0.08, 0.11, 0.17, 0.94); panel_choose.add_child(box)
	panel_choose.add_child(_make_label(320, 146, 140, 24, "ROOM NAME", 12, Color(0.60, 0.72, 0.86)))
	room_name_input = LineEdit.new(); room_name_input.offset_left = 320; room_name_input.offset_top = 172; room_name_input.offset_right = 636; room_name_input.offset_bottom = 208; room_name_input.text = "ROOM-1"; panel_choose.add_child(room_name_input)
	panel_choose.add_child(_make_label(660, 146, 100, 24, "PORT", 12, Color(0.60, 0.72, 0.86)))
	host_port_input = LineEdit.new(); host_port_input.offset_left = 660; host_port_input.offset_top = 172; host_port_input.offset_right = 830; host_port_input.offset_bottom = 208; host_port_input.text = str(Net.DEFAULT_PORT); panel_choose.add_child(host_port_input)
	var host_btn = _make_btn(296, 268, 266, 178, "HOST\n\nCREATE ROOM", Color(0.09, 0.28, 0.50), Color(0.24, 0.80, 1.0), 22)
	host_btn.pressed.connect(func():
		var p: int = int(host_port_input.text) if host_port_input.text.is_valid_int() else Net.DEFAULT_PORT
		if Net.host_game(p, Net.local_statue, room_name_input.text) == OK:
			host_ip_label.text = "%s : %d" % [Net.get_local_ip(), p]; host_status_label.text = "WAITING FOR OPPONENT..."; _set_state("host")
	)
	panel_choose.add_child(host_btn)
	var join_btn = _make_btn(590, 268, 266, 178, "JOIN\n\nFIND ROOM", Color(0.24, 0.16, 0.46), Color(0.68, 0.48, 1.0), 22)
	join_btn.pressed.connect(func(): _set_state("join"); _clear_rooms_ui("SCANNING LOCAL NETWORK..."); Net.start_discovery())
	panel_choose.add_child(join_btn)

func _build_host_panel() -> void:
	panel_host = Control.new(); panel_host.offset_right = VIEW_W; panel_host.offset_bottom = VIEW_H; root_ctrl.add_child(panel_host)
	var bg = ColorRect.new(); bg.offset_left = 306; bg.offset_top = 152; bg.offset_right = 846; bg.offset_bottom = 520; bg.color = Color(0.075, 0.105, 0.165, 0.96); panel_host.add_child(bg)
	var sp = SpinnerControl.new("spinner"); sp.offset_left = 532; sp.offset_top = 192; sp.offset_right = 620; sp.offset_bottom = 280; panel_host.add_child(sp)
	host_status_label = _make_label(306, 294, 540, 34, "WAITING FOR OPPONENT...", 20, Color(0.96, 0.98, 1.0)); host_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; panel_host.add_child(host_status_label)
	var t = _make_label(306, 342, 540, 22, "ROOM ADDRESS", 12, Color(0.55, 0.70, 0.86)); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; panel_host.add_child(t)
	host_ip_label = _make_label(306, 366, 540, 42, "127.0.0.1 : 7777", 28, Color(0.96, 0.80, 0.24)); host_ip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; panel_host.add_child(host_ip_label)
	var cancel_btn = _make_btn(466, 440, 220, 48, "CANCEL", Color(0.45, 0.14, 0.16), Color(0.95, 0.35, 0.35), 17)
	cancel_btn.pressed.connect(func(): Net.reset_network(); _set_state("choose")); panel_host.add_child(cancel_btn)

func _build_join_panel() -> void:
	panel_join = Control.new(); panel_join.offset_right = VIEW_W; panel_join.offset_bottom = VIEW_H; root_ctrl.add_child(panel_join)
	var bg = ColorRect.new(); bg.offset_left = 216; bg.offset_top = 128; bg.offset_right = 936; bg.offset_bottom = 456; bg.color = Color(0.075, 0.105, 0.165, 0.96); panel_join.add_child(bg)
	var radar = SpinnerControl.new("radar"); radar.offset_left = 236; radar.offset_top = 140; radar.offset_right = 286; radar.offset_bottom = 190; panel_join.add_child(radar)
	join_status_label = _make_label(296, 148, 460, 34, "SCANNING LOCAL NETWORK...", 17, Color(0.26, 0.86, 0.72)); panel_join.add_child(join_status_label)
	var refresh_btn = _make_btn(796, 144, 120, 38, "REFRESH", Color(0.12, 0.24, 0.38), Color(0.26, 0.78, 1.0), 13)
	refresh_btn.pressed.connect(func(): _clear_rooms_ui("SCANNING LOCAL NETWORK..."); Net.start_discovery()); panel_join.add_child(refresh_btn)
	var scroll = ScrollContainer.new(); scroll.offset_left = 236; scroll.offset_top = 200; scroll.offset_right = 916; scroll.offset_bottom = 440; panel_join.add_child(scroll)
	rooms_container = VBoxContainer.new(); rooms_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rooms_container.add_theme_constant_override("separation", 10); scroll.add_child(rooms_container)
	var m_bg = ColorRect.new(); m_bg.offset_left = 216; m_bg.offset_top = 474; m_bg.offset_right = 936; m_bg.offset_bottom = 556; m_bg.color = Color(0.065, 0.09, 0.14, 0.96); panel_join.add_child(m_bg)
	panel_join.add_child(_make_label(236, 482, 160, 22, "MANUAL IP", 12, Color(0.55, 0.70, 0.86)))
	manual_ip_input = LineEdit.new(); manual_ip_input.offset_left = 236; manual_ip_input.offset_top = 506; manual_ip_input.offset_right = 566; manual_ip_input.offset_bottom = 544; manual_ip_input.text = "127.0.0.1"; panel_join.add_child(manual_ip_input)
	manual_port_input = LineEdit.new(); manual_port_input.offset_left = 582; manual_port_input.offset_top = 506; manual_port_input.offset_right = 702; manual_port_input.offset_bottom = 544; manual_port_input.text = str(Net.DEFAULT_PORT); panel_join.add_child(manual_port_input)
	var direct_btn = _make_btn(720, 504, 196, 42, "CONNECT", Color(0.28, 0.18, 0.56), Color(0.72, 0.50, 1.0), 15)
	direct_btn.pressed.connect(func():
		var p: int = int(manual_port_input.text) if manual_port_input.text.is_valid_int() else Net.DEFAULT_PORT
		Net.join_game(manual_ip_input.text, p, Net.local_statue)
	)
	panel_join.add_child(direct_btn)

func _set_state(s: String) -> void:
	view_state = s; panel_choose.visible = (s == "choose"); panel_host.visible = (s == "host"); panel_join.visible = (s == "join")

func _clear_rooms_ui(msg: String) -> void:
	if join_status_label: join_status_label.text = msg
	if not rooms_container: return
	for ch in rooms_container.get_children(): ch.queue_free()

func _on_rooms_updated(rooms: Array) -> void:
	if not rooms_container: return
	for ch in rooms_container.get_children(): ch.queue_free()
	if rooms.size() == 0:
		join_status_label.text = "SCANNING LOCAL NETWORK..."
		var e = Label.new(); e.text = "NO ROOMS FOUND YET..."; e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_color_override("font_color", Color(0.55, 0.66, 0.78)); rooms_container.add_child(e)
		return
	join_status_label.text = "ROOMS FOUND: %d" % rooms.size()
	for r in rooms:
		var row = Panel.new(); row.custom_minimum_size = Vector2(660, 62)
		var sb = StyleBoxFlat.new(); sb.bg_color = Color(0.11, 0.16, 0.24, 1.0); sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8; sb.border_width_left = 2; sb.border_color = Color(0.24, 0.80, 1.0); row.add_theme_stylebox_override("panel", sb); rooms_container.add_child(row)
		var st_code: String = Net.STATUES[clampi(int(r["statue"]), 0, Net.STATUES.size() - 1)]["code"]
		row.add_child(_make_label(18, 8, 420, 26, r["name"], 18, Color(0.96, 0.98, 1.0)))
		row.add_child(_make_label(18, 34, 420, 20, "%s:%d   |   %s   |   1/2" % [r["ip"], r["port"], st_code], 12, Color(0.65, 0.78, 0.92)))
		var rip: String = r["ip"]; var rport: int = int(r["port"])
		var jb = _make_btn(520, 11, 120, 40, "JOIN", Color(0.08, 0.44, 0.34), Color(0.24, 0.90, 0.64), 15)
		jb.pressed.connect(func(): Net.join_game(rip, rport, Net.local_statue)); row.add_child(jb)

func _on_status_changed(text: String) -> void:
	if view_state == "host" and host_status_label: host_status_label.text = text
	elif view_state == "join" and join_status_label: join_status_label.text = text

func _make_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _make_btn(x: float, y: float, w: float, h: float, txt: String, bg: Color, border_col: Color, fsize: int) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h
	btn.text = txt; btn.focus_mode = Control.FOCUS_NONE; btn.add_theme_font_size_override("font_size", fsize)
	var sb = StyleBoxFlat.new(); sb.bg_color = bg; sb.corner_radius_top_left = 10; sb.corner_radius_top_right = 10; sb.corner_radius_bottom_left = 10; sb.corner_radius_bottom_right = 10
	sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2; sb.border_color = border_col
	btn.add_theme_stylebox_override("normal", sb)
	return btn

func _draw() -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.055, 0.09))
	draw_rect(Rect2(0, 0, VIEW_W, 4), Color(0.18, 0.76, 0.96))
	draw_rect(Rect2(0, VIEW_H - 4, VIEW_W, 4), Color(0.95, 0.78, 0.22))

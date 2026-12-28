extends Node2D

func _ready() -> void:
	_build_visuals_and_ui()
	get_tree().process_frame.connect(func(): get_viewport().size_changed.emit(), CONNECT_ONE_SHOT)

func _build_visuals_and_ui() -> void:
	var vp_size: Vector2 = get_viewport_rect().size

	# Layer 0: Background Image (always behind UI, exact viewport size)
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = 0
	add_child(bg_layer)

	var bg_rect := TextureRect.new()
	bg_rect.name = "Background"
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.position = Vector2.ZERO
	bg_rect.size = vp_size
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_tex: Texture2D = load("res://assets/main_menu_bg.png") as Texture2D
	if bg_tex == null:
		var _img := Image.new()
		if _img.load(ProjectSettings.globalize_path("res://assets/main_menu_bg.png")) == OK:
			bg_tex = ImageTexture.create_from_image(_img)
	if bg_tex != null:
		bg_rect.texture = bg_tex
	bg_layer.add_child(bg_rect)

	# Keep background & UI sized properly if window resizes
	get_viewport().size_changed.connect(func():
		var ns: Vector2 = get_viewport_rect().size
		bg_rect.size = ns
	)

	# Layer 1: UI (always on top of background)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 1
	add_child(ui_layer)

	var ui_root := Control.new()
	ui_root.name = "UIRoot"
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.size = vp_size
	ui_layer.add_child(ui_root)

	get_viewport().size_changed.connect(func():
		ui_root.size = get_viewport_rect().size
	)

	# Subtle dark gradient veil on the right side so buttons & title pop cleanly
	var right_shade := ColorRect.new()
	right_shade.anchor_left = 0.50
	right_shade.anchor_right = 1.0
	right_shade.anchor_top = 0.0
	right_shade.anchor_bottom = 1.0
	right_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	right_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(right_shade)

	# Right-side UI Panel
	var right_panel := VBoxContainer.new()
	right_panel.name = "RightPanel"
	right_panel.anchor_left = 0.55
	right_panel.anchor_right = 0.94
	right_panel.anchor_top = 0.14
	right_panel.anchor_bottom = 0.86
	right_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	right_panel.add_theme_constant_override("separation", 14)
	ui_root.add_child(right_panel)

	# Stylized Title: STICK WAR
	var title_lbl := Label.new()
	title_lbl.text = "STICK WAR"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 68)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.09, 0.02, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 10)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
	title_lbl.add_theme_constant_override("shadow_offset_x", 4)
	title_lbl.add_theme_constant_override("shadow_offset_y", 6)
	right_panel.add_child(title_lbl)

	# Subtitle
	var sub_lbl := Label.new()
	sub_lbl.text = "⚔  LEGACY // LAN  ⚔"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 22)
	sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36))
	sub_lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.07, 0.02, 0.95))
	sub_lbl.add_theme_constant_override("outline_size", 6)
	sub_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	sub_lbl.add_theme_constant_override("shadow_offset_x", 2)
	sub_lbl.add_theme_constant_override("shadow_offset_y", 3)
	right_panel.add_child(sub_lbl)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 22)
	right_panel.add_child(spacer)

	# Hero PLAY Button
	var play_btn := _create_fancy_button(
		"PLAY",
		Color(0.66, 0.14, 0.08, 0.95),
		Color(0.98, 0.78, 0.30),
		Color(0.32, 0.05, 0.02),
		36,
		Vector2(0, 82)
	)
	play_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/stages_menu.tscn")
	)
	right_panel.add_child(play_btn)

	# Secondary Buttons Row
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	right_panel.add_child(row)

	var lan_btn := _create_fancy_button(
		"LAN",
		Color(0.10, 0.28, 0.56, 0.94),
		Color(0.68, 0.84, 1.0),
		Color(0.04, 0.12, 0.26),
		20,
		Vector2(0, 62)
	)
	lan_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lan_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/lan_lobby.tscn")
	)
	row.add_child(lan_btn)

	var skins_btn := _create_fancy_button(
		"UPGRADES\n& SKINS",
		Color(0.60, 0.39, 0.08, 0.94),
		Color(1.0, 0.85, 0.40),
		Color(0.28, 0.16, 0.02),
		15,
		Vector2(0, 62)
	)
	skins_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skins_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/upgrades_menu.tscn")
	)
	row.add_child(skins_btn)

	var pts_val: int = 0
	if Net.has_method("get_part_level"):
		pts_val = int(Net.get_part_level("points"))
	var pts_btn := _create_fancy_button(
		"PTS: %d" % pts_val,
		Color(0.11, 0.42, 0.19, 0.94),
		Color(0.58, 0.94, 0.62),
		Color(0.04, 0.18, 0.07),
		19,
		Vector2(0, 62)
	)
	pts_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(pts_btn)

	# Local IP Footer
	var ip_lbl := Label.new()
	ip_lbl.text = "LOCAL IP // %s" % _get_local_ip()
	ip_lbl.anchor_left = 0.0
	ip_lbl.anchor_right = 1.0
	ip_lbl.anchor_top = 0.94
	ip_lbl.anchor_bottom = 0.985
	ip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ip_lbl.offset_right = -24
	ip_lbl.add_theme_font_size_override("font_size", 15)
	ip_lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78, 0.88))
	ip_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	ip_lbl.add_theme_constant_override("outline_size", 4)
	ui_root.add_child(ip_lbl)

func _create_fancy_button(txt: String, bg: Color, border: Color, bevel: Color, font_sz: int, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	btn.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.95))
	btn.add_theme_constant_override("outline_size", 5)

	var norm := StyleBoxFlat.new()
	norm.bg_color = bg
	norm.border_color = border
	norm.border_width_left = 3
	norm.border_width_top = 3
	norm.border_width_right = 3
	norm.border_width_bottom = 6
	norm.set_corner_radius_all(10)
	norm.shadow_color = Color(0, 0, 0, 0.60)
	norm.shadow_size = 10
	norm.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", norm)

	var hov := norm.duplicate()
	hov.bg_color = bg.lightened(0.15)
	hov.border_color = border.lightened(0.20)
	btn.add_theme_stylebox_override("hover", hov)

	var prs := norm.duplicate()
	prs.bg_color = bevel.lightened(0.10)
	prs.border_width_bottom = 3
	prs.shadow_offset = Vector2(0, 1)
	btn.add_theme_stylebox_override("pressed", prs)

	return btn

func _get_local_ip() -> String:
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10."):
			return addr
	return "127.0.0.1"

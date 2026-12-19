extends CanvasLayer

var battlefield: Node2D = null
var local_team: int = 0
var root_ctrl: Control = null
var gold_label: Label = null
var pop_label: Label = null
var archer_label: Label = null
var result_label: Label = null
var result_sub_label: Label = null
var menu_btn: Button = null
var rematch_btn: Button = null
var loading_overlay: ColorRect = null
var loading_label: Label = null
var minimap: Control = null
var direct_pad: Control = null

var unit_buttons: Dictionary = {}
var queue_overlays: Dictionary = {}
var queue_badges: Dictionary = {}
var cmd_buttons: Dictionary = {}

const UNIT_COSTS: Dictionary = {"miner": 150, "sword": 125, "archer": 300, "spear": 500, "magikill": 1200, "giant": 1500}
const UNIT_ICONS: Dictionary = {
	"miner":    "res://assets/weapons/pickaxe.png",
	"sword":    "res://assets/weapons/sword.png",
	"archer":   "res://assets/weapons/bow.png",
	"spear":    "res://assets/weapons/spear.png",
	"magikill": "res://assets/weapons/staff.png",
	"giant":    "res://assets/weapons/club.png",
}
const CMD_ICONS: Dictionary = {
	"garrison": "res://assets/icons/cmd_garrison.png",
	"defend":   "res://assets/icons/cmd_defend.png",
	"attack":   "res://assets/icons/cmd_attack.png",
	"home":     "res://assets/icons/home.png",
}

class RadialQueueOverlay extends Control:
	var progress: float = 0.0
	var active: bool = false
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if not active: return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.08, 0.56))
		var c: Vector2 = size * 0.5; var r: float = minf(size.x, size.y) * 0.38
		draw_arc(c, r, 0.0, TAU, 28, Color(1, 1, 1, 0.22), 4.0)
		var end_ang: float = -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0)
		draw_arc(c, r, -PI * 0.5, end_ang, 32, Color(0.28, 0.90, 1.0, 0.95), 4.5)
		draw_arc(c, r - 3.0, -PI * 0.5, end_ang, 32, Color(0.98, 0.84, 0.28, 0.85), 2.0)

class MinimapControl extends Control:
	var battlefield: Node2D = null
	func _init(p_bf: Node2D) -> void: battlefield = p_bf
	func _gui_input(event: InputEvent) -> void:
		if not battlefield or not battlefield.camera_node: return
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0):
			battlefield.camera_node.jump_to_x(clampf(event.position.x / size.x, 0.0, 1.0) * battlefield.WORLD_WIDTH)
	func _process(_delta: float) -> void: queue_redraw()
	func _draw() -> void:
		if not battlefield: return
		var w: float = size.x; var h: float = size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.07, 0.11, 0.90))
		draw_rect(Rect2(0, h - 8, w, 8), Color(0.16, 0.36, 0.20))
		var p0x: float = (battlefield.PLAYER_BASE_X / battlefield.WORLD_WIDTH) * w
		var p1x: float = (battlefield.ENEMY_BASE_X / battlefield.WORLD_WIDTH) * w
		draw_rect(Rect2(p0x - 3, 6, 6, h - 14), Color(0.22, 0.64, 1.0))
		draw_rect(Rect2(p1x - 3, 6, 6, h - 14), Color(0.95, 0.28, 0.28))
		for u in battlefield.units:
			if not is_instance_valid(u) or u.is_inside_fort: continue
			draw_circle(Vector2((u.position.x / battlefield.WORLD_WIDTH) * w, h - 10), 2.5, Color(0.32, 0.78, 1.0) if u.team == 0 else Color(1.0, 0.36, 0.36))
		if battlefield.camera_node:
			var vw: float = (battlefield.VIEW_WIDTH / battlefield.WORLD_WIDTH) * w
			var vx: float = (battlefield.camera_node.position.x / battlefield.WORLD_WIDTH) * w - vw * 0.5
			draw_rect(Rect2(vx, 1, vw, h - 2), Color(0.96, 0.82, 0.24), false, 1.8)
		draw_rect(Rect2(0, 0, w, h), Color(0.26, 0.34, 0.46), false, 1.2)

func _add_tex_rect(parent: Control, path: String, l: float, t: float, r: float, b: float) -> TextureRect:
	var tr = TextureRect.new()
	if ResourceLoader.exists(path): tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.offset_left = l; tr.offset_top = t; tr.offset_right = r; tr.offset_bottom = b
	parent.add_child(tr)
	return tr

func setup(p_bf: Node2D, p_local_team: int = 0) -> void:
	battlefield = p_bf; local_team = p_local_team; layer = 10

	# Single explicit LTR container so Arabic system/editor locale NEVER scrambles icon coordinates!
	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.offset_left = 0; root_ctrl.offset_top = 0; root_ctrl.offset_right = 1152; root_ctrl.offset_bottom = 648
	add_child(root_ctrl)

	var bar = ColorRect.new()
	bar.offset_left = 0; bar.offset_top = 0; bar.offset_right = 1152; bar.offset_bottom = 88
	bar.color = Color(0.055, 0.075, 0.115, 0.94); root_ctrl.add_child(bar)
	var bar_line = ColorRect.new()
	bar_line.offset_left = 0; bar_line.offset_top = 86; bar_line.offset_right = 1152; bar_line.offset_bottom = 88
	bar_line.color = Color(0.22, 0.72, 0.96, 0.45); root_ctrl.add_child(bar_line)

	var x: float = 12.0
	for ut in ["miner", "sword", "archer", "spear", "magikill", "giant"]:
		var btn = _make_unit_button(x, 8, 66, 70, ut, str(UNIT_COSTS[ut]))
		btn.pressed.connect(func(): battlefield.request_queue_unit(local_team, ut))
		btn.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
				battlefield.cancel_queued_unit(local_team, ut)
		)
		root_ctrl.add_child(btn); unit_buttons[ut] = btn; x += 72.0

	var cx: float = 476.0
	for cm in ["garrison", "defend", "attack"]:
		var btn = _make_cmd_button(cx, 10, 62, 66, cm)
		btn.pressed.connect(func(): Sfx.play("drum"); battlefield.request_set_command(local_team, cm); _refresh_cmd_styles())
		root_ctrl.add_child(btn); cmd_buttons[cm] = btn; cx += 68.0
	_refresh_cmd_styles()

	# Properly aligned right-side resource indicators (NO mute button, NO overlap!)
	_add_tex_rect(root_ctrl, "res://assets/weapons/arrow.png", 704, 28, 738, 58)
	archer_label = _make_hud_label(742, 26, 46, 32, "0", 20, Color(0.95, 0.97, 1.0)); root_ctrl.add_child(archer_label)

	_add_tex_rect(root_ctrl, "res://assets/icons/coin.png", 802, 29, 830, 57)
	gold_label = _make_hud_label(836, 26, 102, 32, "500", 22, Color(0.98, 0.85, 0.25)); root_ctrl.add_child(gold_label)

	_add_tex_rect(root_ctrl, "res://assets/icons/pop.png", 948, 29, 976, 57)
	pop_label = _make_hud_label(982, 26, 86, 32, "0/20", 20, Color(0.95, 0.97, 1.0)); root_ctrl.add_child(pop_label)

	var home_btn = _make_cmd_button(1084, 18, 52, 52, "home")
	home_btn.pressed.connect(func(): Net.reset_network(); get_tree().change_scene_to_file("res://main_menu.tscn"))
	root_ctrl.add_child(home_btn)

	minimap = MinimapControl.new(battlefield)
	minimap.offset_left = 346; minimap.offset_top = 604; minimap.offset_right = 806; minimap.offset_bottom = 638
	root_ctrl.add_child(minimap)

	_build_direct_control_pad()

	result_label = _make_hud_label(326, 190, 500, 74, "", 48, Color.WHITE)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_label.visible = false; root_ctrl.add_child(result_label)
	result_sub_label = _make_hud_label(326, 258, 500, 36, "", 20, Color(0.98, 0.84, 0.28))
	result_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_sub_label.visible = false; root_ctrl.add_child(result_sub_label)

	menu_btn = Button.new(); menu_btn.offset_left = 476; menu_btn.offset_top = 318; menu_btn.offset_right = 676; menu_btn.offset_bottom = 370
	menu_btn.text = "MENU"; menu_btn.visible = false; menu_btn.add_theme_font_size_override("font_size", 20)
	menu_btn.pressed.connect(func(): Net.reset_network(); get_tree().change_scene_to_file("res://main_menu.tscn"))
	root_ctrl.add_child(menu_btn)

	rematch_btn = Button.new(); rematch_btn.offset_left = 476; rematch_btn.offset_top = 382; rematch_btn.offset_right = 676; rematch_btn.offset_bottom = 430
	rematch_btn.text = "REMATCH"; rematch_btn.visible = false; rematch_btn.add_theme_font_size_override("font_size", 18)
	rematch_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://battlefield.tscn"))
	root_ctrl.add_child(rematch_btn)

	loading_overlay = ColorRect.new()
	loading_overlay.offset_left = 0; loading_overlay.offset_top = 0; loading_overlay.offset_right = 1152; loading_overlay.offset_bottom = 648
	loading_overlay.color = Color(0.035, 0.045, 0.075, 0.92); root_ctrl.add_child(loading_overlay)
	loading_label = _make_hud_label(0, 290, 1152, 60, "PREPARING BATTLE...", 28, Color(0.28, 0.80, 0.98))
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; loading_overlay.add_child(loading_label)

func _build_direct_control_pad() -> void:
	direct_pad = Control.new()
	direct_pad.offset_left = 0; direct_pad.offset_top = 534; direct_pad.offset_right = 1152; direct_pad.offset_bottom = 648
	direct_pad.visible = false; root_ctrl.add_child(direct_pad)

	var l_btn = Button.new(); l_btn.offset_left = 24; l_btn.offset_top = 30; l_btn.offset_right = 104; l_btn.offset_bottom = 96; l_btn.text = "<"; l_btn.add_theme_font_size_override("font_size", 28); l_btn.focus_mode = Control.FOCUS_NONE
	l_btn.button_down.connect(func(): battlefield.direct_move_x = -1.0)
	l_btn.button_up.connect(func(): battlefield.direct_move_x = 0.0)
	direct_pad.add_child(l_btn)

	var r_btn = Button.new(); r_btn.offset_left = 116; r_btn.offset_top = 30; r_btn.offset_right = 196; r_btn.offset_bottom = 96; r_btn.text = ">"; r_btn.add_theme_font_size_override("font_size", 28); r_btn.focus_mode = Control.FOCUS_NONE
	r_btn.button_down.connect(func(): battlefield.direct_move_x = 1.0)
	r_btn.button_up.connect(func(): battlefield.direct_move_x = 0.0)
	direct_pad.add_child(r_btn)

	var atk_btn = Button.new(); atk_btn.offset_left = 960; atk_btn.offset_top = 26; atk_btn.offset_right = 1054; atk_btn.offset_bottom = 96; atk_btn.text = "ATK"; atk_btn.add_theme_font_size_override("font_size", 18); atk_btn.focus_mode = Control.FOCUS_NONE
	atk_btn.button_down.connect(func(): battlefield.direct_attack_held = true)
	atk_btn.button_up.connect(func(): battlefield.direct_attack_held = false)
	direct_pad.add_child(atk_btn)

	var exit_btn = Button.new(); exit_btn.offset_left = 1064; exit_btn.offset_top = 36; exit_btn.offset_right = 1134; exit_btn.offset_bottom = 92; exit_btn.text = "EXIT"; exit_btn.add_theme_font_size_override("font_size", 14); exit_btn.focus_mode = Control.FOCUS_NONE
	exit_btn.pressed.connect(func(): battlefield.release_direct_control())
	direct_pad.add_child(exit_btn)

func set_direct_control_visible(vis: bool) -> void:
	if direct_pad: direct_pad.visible = vis

func hide_loading_overlay() -> void:
	if loading_overlay: loading_overlay.visible = false

func _make_hud_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _make_unit_button(x: float, y: float, w: float, h: float, ut: String, cost_txt: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h; btn.focus_mode = Control.FOCUS_NONE
	var sb = StyleBoxFlat.new(); sb.bg_color = Color(0.11, 0.145, 0.21, 0.96); sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	sb.border_width_left = 1; sb.border_width_right = 1; sb.border_width_top = 1; sb.border_width_bottom = 1; sb.border_color = Color(0.28, 0.36, 0.50)
	btn.add_theme_stylebox_override("normal", sb)
	_add_tex_rect(btn, UNIT_ICONS[ut], 8, 5, w - 8, h - 22)
	var cost_lbl = _make_hud_label(0, h - 22, w, 20, cost_txt, 12, Color(0.98, 0.85, 0.25))
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE; btn.add_child(cost_lbl)
	var overlay = RadialQueueOverlay.new(); overlay.offset_left = 0; overlay.offset_top = 0; overlay.offset_right = w; overlay.offset_bottom = h; btn.add_child(overlay); queue_overlays[ut] = overlay
	var badge = Label.new(); badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.offset_left = w - 24; badge.offset_top = 2; badge.offset_right = w - 2; badge.offset_bottom = 22
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12); badge.add_theme_color_override("font_color", Color.WHITE)
	var bsb = StyleBoxFlat.new(); bsb.bg_color = Color(0.10, 0.58, 0.90, 0.95); bsb.corner_radius_top_left = 9; bsb.corner_radius_top_right = 9; bsb.corner_radius_bottom_left = 9; bsb.corner_radius_bottom_right = 9
	badge.add_theme_stylebox_override("normal", bsb); badge.visible = false; btn.add_child(badge); queue_badges[ut] = badge
	return btn

func _make_cmd_button(x: float, y: float, w: float, h: float, icon_name: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + w; btn.offset_bottom = y + h; btn.focus_mode = Control.FOCUS_NONE
	_add_tex_rect(btn, CMD_ICONS[icon_name], 6, 6, w - 6, h - 6)
	return btn

func _refresh_cmd_styles() -> void:
	var current: String = battlefield.get_army_command(local_team)
	for cm in cmd_buttons.keys():
		var sb = StyleBoxFlat.new(); sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
		if cm == current:
			sb.bg_color = Color(0.14, 0.42, 0.68, 1.0); sb.border_width_left = 2; sb.border_width_right = 2; sb.border_width_top = 2; sb.border_width_bottom = 2; sb.border_color = Color(0.35, 0.85, 1.0)
		else:
			sb.bg_color = Color(0.11, 0.145, 0.21, 0.96); sb.border_width_left = 1; sb.border_width_right = 1; sb.border_width_top = 1; sb.border_width_bottom = 1; sb.border_color = Color(0.24, 0.32, 0.44)
		cmd_buttons[cm].add_theme_stylebox_override("normal", sb)

func update_resources(gold: int, pop: int, max_pop: int, castle_archers: int = 0) -> void:
	if gold_label: gold_label.text = str(gold)
	if pop_label: pop_label.text = "%d/%d" % [pop, max_pop]
	if archer_label: archer_label.text = str(castle_archers)
	for ut in unit_buttons.keys():
		unit_buttons[ut].modulate = Color(1, 1, 1, 1) if (gold >= UNIT_COSTS[ut] and pop < max_pop) else Color(0.65, 0.68, 0.75, 0.62)

func update_training_queue(counts: Dictionary, active_type: String, progress: float) -> void:
	for ut in queue_overlays.keys():
		var ov = queue_overlays[ut]; var bd: Label = queue_badges[ut]
		var c: int = int(counts.get(ut, 0))
		bd.visible = c > 0; bd.text = str(c)
		ov.active = (ut == active_type and c > 0); ov.progress = progress if ov.active else 0.0; ov.queue_redraw()

func show_game_over(player_won: bool) -> void:
	Sfx.play("win" if player_won else "lose")
	result_label.visible = true; result_label.text = "VICTORY" if player_won else "DEFEAT"
	result_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.45) if player_won else Color(0.98, 0.28, 0.28))
	if result_sub_label: result_sub_label.visible = true; result_sub_label.text = "+2 UPGRADE POINTS"
	if menu_btn: menu_btn.visible = true
	if rematch_btn and not Net.is_lan(): rematch_btn.visible = true

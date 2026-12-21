extends CanvasLayer

var battlefield: Node2D = null
var local_team: int = 0
var root_ctrl: Control = null
var res_bg: Control = null
var gold_label: Label = null
var pop_label: Label = null
var archer_label: Label = null
var home_btn: Button = null
var result_label: Label = null
var result_sub_label: Label = null
var menu_btn: Button = null
var rematch_btn: Button = null
var pause_overlay: ColorRect = null
var pause_title: Label = null
var pause_resume_btn: Button = null
var pause_exit_btn: Button = null
var loading_overlay: ColorRect = null
var loading_label: Label = null
var minimap: Control = null
var direct_pad: Control = null
var joy_node: Control = null
var btn_mine: Button = null
var btn_atk: Button = null
var btn_shield_up: Button = null
var btn_shield_fwd: Button = null
var btn_throw: Button = null
var btn_summon: Button = null
var btn_follow_arrow: Button = null
var archer_hint_lbl: Label = null
var exit_direct_btn: Button = null

var unit_buttons: Dictionary = {}
var queue_overlays: Dictionary = {}
var queue_badges: Dictionary = {}
var queue_cancel_btns: Dictionary = {}
var cmd_buttons: Dictionary = {}

const UNIT_COSTS: Dictionary = {
	"miner": 150, "sword": 125, "archer": 300,
	"spear": 500, "magikill": 1200, "giant": 1500, "trapper": 950
}

class HudStatIcon extends Control:
	var kind: String = ""
	func _init(p_kind: String) -> void:
		kind = p_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		match kind:
			"gold":
				draw_circle(c, 9.5, Color(0.98, 0.80, 0.16))
				draw_arc(c, 9.5, 0, TAU, 20, Color(0.45, 0.28, 0.04), 2.0)
				draw_circle(c + Vector2(-2, -2), 3.0, Color(1.0, 0.96, 0.65, 0.85))
			"pop":
				draw_circle(c + Vector2(0, -4), 4.5, Color(0.92, 0.96, 1.0))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-7, 8), c + Vector2(-5, 1),
					c + Vector2(5, 1), c + Vector2(7, 8)
				]), Color(0.92, 0.96, 1.0))
			"archer":
				draw_line(c + Vector2(-8, 8), c + Vector2(8, -8), Color(0.48, 0.86, 1.0), 2.6, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(3, -8), c + Vector2(9, -9), c + Vector2(8, -3)
				]), Color(0.48, 0.86, 1.0))

class VectorUnitIcon extends Control:
	var icon_type: String = ""
	var col: Color = Color(0.08, 0.08, 0.10)
	func _init(p_type: String, p_col: Color = Color(0.08, 0.08, 0.10)) -> void:
		icon_type = p_type
		col = p_col
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var s: float = minf(size.x, size.y) * 0.022
		match icon_type:
			"miner":
				draw_line(c + Vector2(-10, 12) * s, c + Vector2(8, -10) * s, col, 4.2 * s, true)
				draw_arc(c + Vector2(-1, 3) * s, 14.0 * s, -2.0, -0.45, 16, col, 5.2 * s, true)
			"sword":
				draw_line(c + Vector2(-11, 11) * s, c + Vector2(12, -12) * s, col, 5.0 * s, true)
				draw_line(c + Vector2(-9, 1) * s, c + Vector2(1, 11) * s, col, 4.2 * s, true)
				draw_circle(c + Vector2(-12, 12) * s, 3.0 * s, col)
			"archer":
				draw_arc(c + Vector2(-5, 0) * s, 14.0 * s, -1.25, 1.25, 18, col, 3.8 * s, true)
				draw_line(c + Vector2(-2, -13) * s, c + Vector2(-2, 13) * s, col, 1.8 * s, true)
				draw_line(c + Vector2(-11, 0) * s, c + Vector2(13, 0) * s, col, 2.8 * s, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(11, -4) * s, c + Vector2(16, 0) * s, c + Vector2(11, 4) * s]), col)
			"spear":
				draw_arc(c + Vector2(0, 2) * s, 10.5 * s, PI * 0.9, TAU * 0.55, 18, col, 8.5 * s, true)
				draw_arc(c + Vector2(0, -3) * s, 13.5 * s, PI + 0.3, TAU - 0.3, 18, col, 5.5 * s, true)
				draw_rect(Rect2(c.x - 1.8 * s, c.y + 0.5 * s, 3.6 * s, 9.5 * s), col)
			"magikill":
				draw_line(c + Vector2(-8, 14) * s, c + Vector2(6, -6) * s, col, 4.2 * s, true)
				draw_circle(c + Vector2(8, -10) * s, 6.2 * s, col)
				draw_circle(c + Vector2(8, -10) * s, 3.2 * s, Color(0.98, 0.86, 0.25))
			"giant":
				draw_line(c + Vector2(-11, 11) * s, c + Vector2(5, -5) * s, col, 5.5 * s, true)
				draw_line(c + Vector2(-2, 2) * s, c + Vector2(11, -11) * s, col, 9.5 * s, true)
				draw_circle(c + Vector2(10, -13) * s, 2.8 * s, col)
				draw_circle(c + Vector2(13, -6) * s, 2.8 * s, col)
			"trapper":
				for k in range(-1, 2):
					var ox: float = float(k) * 8.0 * s
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(ox - 4.0 * s, 10.0 * s),
						c + Vector2(ox, -10.0 * s),
						c + Vector2(ox + 4.0 * s, 10.0 * s)
					]), col)
				draw_line(c + Vector2(-13, 10) * s, c + Vector2(13, 10) * s, col, 3.6 * s, true)
			"garrison":
				draw_rect(Rect2(c.x - 10 * s, c.y - 6 * s, 20 * s, 16 * s), col)
				draw_rect(Rect2(c.x - 10 * s, c.y - 12 * s, 5 * s, 6 * s), col)
				draw_rect(Rect2(c.x - 2.5 * s, c.y - 12 * s, 5 * s, 6 * s), col)
				draw_rect(Rect2(c.x + 5 * s, c.y - 12 * s, 5 * s, 6 * s), col)
			"defend":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-10, -11) * s, c + Vector2(10, -11) * s,
					c + Vector2(10, 1) * s, c + Vector2(0, 12) * s, c + Vector2(-10, 1) * s
				]), col)
			"attack":
				draw_line(c + Vector2(-11, 11) * s, c + Vector2(11, -11) * s, col, 4.2 * s, true)
				draw_line(c + Vector2(11, 11) * s, c + Vector2(-11, -11) * s, col, 4.2 * s, true)
				draw_line(c + Vector2(-9, 3) * s, c + Vector2(-3, 9) * s, col, 3.0 * s, true)
				draw_line(c + Vector2(9, 3) * s, c + Vector2(3, 9) * s, col, 3.0 * s, true)
			"home":
				draw_rect(Rect2(c.x - 8 * s, c.y - 10 * s, 5.5 * s, 20 * s), col)
				draw_rect(Rect2(c.x + 2.5 * s, c.y - 10 * s, 5.5 * s, 20 * s), col)
			"eye":
				draw_arc(c + Vector2(0, 8) * s, 18.0 * s, -2.35, -0.78, 16, col, 3.6 * s, true)
				draw_arc(c + Vector2(0, -8) * s, 18.0 * s, 0.78, 2.35, 16, col, 3.6 * s, true)
				draw_circle(c, 5.8 * s, col)
				draw_circle(c + Vector2(-1.6, -1.6) * s, 2.0 * s, Color.WHITE)
			"exit":
				draw_line(c + Vector2(-9, -9) * s, c + Vector2(9, 9) * s, col, 4.2 * s, true)
				draw_line(c + Vector2(9, -9) * s, c + Vector2(-9, 9) * s, col, 4.2 * s, true)
			"shield_up":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-11, -4) * s, c + Vector2(11, -4) * s,
					c + Vector2(8, 8) * s, c + Vector2(0, 13) * s, c + Vector2(-8, 8) * s
				]), col)
				draw_line(c + Vector2(0, -8) * s, c + Vector2(0, -15) * s, col, 3.2 * s, true)
			"shield_fwd":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-9, -11) * s, c + Vector2(9, -11) * s,
					c + Vector2(9, 2) * s, c + Vector2(0, 12) * s, c + Vector2(-9, 2) * s
				]), col)
			"throw":
				draw_line(c + Vector2(-13, 8) * s, c + Vector2(11, -8) * s, col, 3.8 * s, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(8, -11) * s, c + Vector2(15, -10) * s, c + Vector2(12, -3) * s
				]), col)

class MoveJoystick extends Control:
	var battlefield: Node2D = null
	var knob_pos: Vector2 = Vector2.ZERO
	var dragging: bool = false
	var max_r: float = 64.0
	func _init(p_bf: Node2D) -> void:
		battlefield = p_bf
		custom_minimum_size = Vector2(168, 168)
	func _gui_input(event: InputEvent) -> void:
		var c: Vector2 = size * 0.5
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if not dragging:
				knob_pos = Vector2.ZERO
				if battlefield: battlefield.direct_move_x = 0.0; battlefield.direct_move_y = 0.0
			else:
				_update_knob(event.position - c)
			queue_redraw()
		elif event is InputEventMouseMotion and dragging:
			_update_knob(event.position - c)
			queue_redraw()
	func _update_knob(delta: Vector2) -> void:
		if delta.length() > max_r: delta = delta.normalized() * max_r
		knob_pos = delta
		if battlefield:
			battlefield.direct_move_x = delta.x / max_r
			battlefield.direct_move_y = delta.y / max_r
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, max_r + 14.0, Color(0.05, 0.08, 0.12, 0.62))
		draw_arc(c, max_r + 14.0, 0, TAU, 36, Color(0.98, 0.84, 0.24, 0.78), 3.5)
		draw_circle(c + knob_pos, 30.0, Color(0.98, 0.84, 0.24, 0.90))
		draw_arc(c + knob_pos, 30.0, 0, TAU, 28, Color.WHITE, 2.8)

class RadialQueueOverlay extends Control:
	var progress: float = 0.0
	var active: bool = false
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if not active: return
		var c: Vector2 = size * 0.5; var r: float = minf(size.x, size.y) * 0.45
		draw_circle(c, r, Color(0.02, 0.04, 0.08, 0.50))
		var end_ang: float = -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0)
		draw_arc(c, r, -PI * 0.5, end_ang, 32, Color(0.28, 0.95, 1.0, 0.98), 6.0)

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
		draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.07, 0.11, 0.88))
		draw_rect(Rect2(0, h - 8, w, 8), Color(0.16, 0.36, 0.20))
		var p0x: float = (battlefield.PLAYER_BASE_X / battlefield.WORLD_WIDTH) * w
		var p1x: float = (battlefield.ENEMY_BASE_X / battlefield.WORLD_WIDTH) * w
		draw_rect(Rect2(p0x - 3, 6, 6, h - 14), Color(0.22, 0.64, 1.0))
		draw_rect(Rect2(p1x - 3, 6, 6, h - 14), Color(0.95, 0.28, 0.28))
		for u in battlefield.units:
			if not is_instance_valid(u) or u.is_inside_fort or u.is_dying: continue
			draw_circle(Vector2((u.position.x / battlefield.WORLD_WIDTH) * w, h - 10), 2.8, Color(0.32, 0.78, 1.0) if u.team == 0 else Color(1.0, 0.36, 0.36))
		if battlefield.camera_node:
			var vw: float = (battlefield.VIEW_WIDTH / battlefield.WORLD_WIDTH) * w
			var vx: float = (battlefield.camera_node.position.x / battlefield.WORLD_WIDTH) * w - vw * 0.5
			draw_rect(Rect2(vx, 1, vw, h - 2), Color(0.98, 0.84, 0.24), false, 2.0)
		draw_rect(Rect2(0, 0, w, h), Color(0.32, 0.40, 0.52), false, 1.5)

func setup(p_bf: Node2D, p_local_team: int = 0) -> void:
	battlefield = p_bf; local_team = p_local_team; layer = 10

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_ctrl)

	var x: float = 12.0
	for ut in ["miner", "sword", "archer", "spear", "magikill", "giant", "trapper"]:
		var btn = _make_circle_unit_button(x, 12, 68, ut, str(UNIT_COSTS[ut]))
		btn.pressed.connect(func(): battlefield.request_queue_unit(local_team, ut))
		root_ctrl.add_child(btn); unit_buttons[ut] = btn; x += 74.0

	for cm in ["garrison", "defend", "attack"]:
		var btn = _make_circle_cmd_button(0, 12, 62, cm)
		btn.pressed.connect(func(): Sfx.play("drum"); battlefield.request_set_command(local_team, cm); _refresh_cmd_styles())
		root_ctrl.add_child(btn); cmd_buttons[cm] = btn
	_refresh_cmd_styles()

	res_bg = Panel.new()
	var rsb = StyleBoxFlat.new()
	rsb.bg_color = Color(0.08, 0.10, 0.14, 0.90)
	rsb.set_corner_radius_all(23)
	rsb.set_border_width_all(2)
	rsb.border_color = Color(0.92, 0.74, 0.24, 0.95)
	res_bg.add_theme_stylebox_override("panel", rsb)
	res_bg.offset_top = 14; res_bg.offset_bottom = 60
	root_ctrl.add_child(res_bg)

	var ic_g = HudStatIcon.new("gold")
	ic_g.offset_left = 10; ic_g.offset_top = 11; ic_g.offset_right = 34; ic_g.offset_bottom = 35
	res_bg.add_child(ic_g)
	gold_label = _make_hud_label(36, 2, 74, 42, "500", 19, Color(0.98, 0.85, 0.25))
	res_bg.add_child(gold_label)

	var ic_p = HudStatIcon.new("pop")
	ic_p.offset_left = 106; ic_p.offset_top = 11; ic_p.offset_right = 130; ic_p.offset_bottom = 35
	res_bg.add_child(ic_p)
	pop_label = _make_hud_label(132, 2, 62, 42, "0/50", 17, Color.WHITE)
	res_bg.add_child(pop_label)

	var ic_a = HudStatIcon.new("archer")
	ic_a.offset_left = 194; ic_a.offset_top = 11; ic_a.offset_right = 218; ic_a.offset_bottom = 35
	res_bg.add_child(ic_a)
	archer_label = _make_hud_label(220, 2, 30, 42, "0", 16, Color(0.48, 0.86, 1.0))
	res_bg.add_child(archer_label)

	home_btn = _make_circle_cmd_button(0, 12, 56, "home")
	var hsb = StyleBoxFlat.new()
	hsb.bg_color = Color(0.98, 0.84, 0.16, 0.98)
	hsb.set_corner_radius_all(28)
	hsb.set_border_width_all(3)
	hsb.border_color = Color(0.28, 0.18, 0.04)
	home_btn.add_theme_stylebox_override("normal", hsb)
	home_btn.add_theme_stylebox_override("hover", hsb)
	home_btn.add_theme_stylebox_override("pressed", hsb)
	home_btn.pressed.connect(func(): _set_paused(true))
	root_ctrl.add_child(home_btn)

	minimap = MinimapControl.new(battlefield)
	root_ctrl.add_child(minimap)

	_build_direct_control_pad()
	_build_pause_menu()

	result_label = _make_hud_label(0, 0, 500, 74, "", 48, Color.WHITE)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_label.visible = false; root_ctrl.add_child(result_label)
	result_sub_label = _make_hud_label(0, 0, 500, 36, "", 20, Color(0.98, 0.84, 0.28))
	result_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_sub_label.visible = false; root_ctrl.add_child(result_sub_label)

	menu_btn = Button.new()
	menu_btn.text = "MENU"; menu_btn.visible = false; menu_btn.add_theme_font_size_override("font_size", 20)
	menu_btn.pressed.connect(func(): get_tree().paused = false; Net.reset_network(); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	root_ctrl.add_child(menu_btn)

	rematch_btn = Button.new()
	rematch_btn.text = "REMATCH"; rematch_btn.visible = false; rematch_btn.add_theme_font_size_override("font_size", 18)
	rematch_btn.pressed.connect(func(): get_tree().paused = false; get_tree().change_scene_to_file("res://scenes/battlefield.tscn"))
	root_ctrl.add_child(rematch_btn)

	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color(0.035, 0.045, 0.075, 0.92); root_ctrl.add_child(loading_overlay)
	loading_label = _make_hud_label(0, 0, 1152, 60, "PREPARING BATTLE...", 28, Color(0.28, 0.80, 0.98))
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; loading_overlay.add_child(loading_label)

	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()

func _layout_hud() -> void:
	if not root_ctrl:
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var w: float = vp.x
	var h: float = vp.y

	if home_btn:
		home_btn.offset_left = w - 70.0
		home_btn.offset_right = w - 14.0
		home_btn.offset_top = 12.0
		home_btn.offset_bottom = 68.0

	var cmd_order: Array = ["garrison", "defend", "attack"]
	var cx: float = w - 70.0 - 16.0 - 210.0
	for cm in cmd_order:
		if cmd_buttons.has(cm):
			var b: Button = cmd_buttons[cm]
			b.offset_left = cx
			b.offset_right = cx + 62.0
			b.offset_top = 12.0
			b.offset_bottom = 74.0
			cx += 70.0

	if res_bg:
		var rx: float = clampf(w * 0.5 - 128.0, 534.0, w - 310.0 - 256.0)
		res_bg.offset_left = rx
		res_bg.offset_right = rx + 256.0
		res_bg.offset_top = 14.0
		res_bg.offset_bottom = 60.0

	if minimap:
		var mw: float = clampf(w * 0.38, 320.0, 500.0)
		minimap.offset_left = (w - mw) * 0.5
		minimap.offset_right = minimap.offset_left + mw
		minimap.offset_top = h - 46.0
		minimap.offset_bottom = h - 10.0

	if pause_title:
		pause_title.offset_left = (w - 500.0) * 0.5
		pause_title.offset_right = pause_title.offset_left + 500.0
		pause_title.offset_top = h * 0.31
		pause_title.offset_bottom = pause_title.offset_top + 64.0
	if pause_resume_btn:
		pause_resume_btn.offset_left = (w - 200.0) * 0.5
		pause_resume_btn.offset_right = pause_resume_btn.offset_left + 200.0
		pause_resume_btn.offset_top = h * 0.44
		pause_resume_btn.offset_bottom = pause_resume_btn.offset_top + 52.0
	if pause_exit_btn:
		pause_exit_btn.offset_left = (w - 200.0) * 0.5
		pause_exit_btn.offset_right = pause_exit_btn.offset_left + 200.0
		pause_exit_btn.offset_top = h * 0.545
		pause_exit_btn.offset_bottom = pause_exit_btn.offset_top + 52.0

	if loading_label:
		loading_label.offset_left = 0; loading_label.offset_right = w
		loading_label.offset_top = h * 0.45; loading_label.offset_bottom = loading_label.offset_top + 60.0
	if result_label:
		result_label.offset_left = (w - 500.0) * 0.5; result_label.offset_right = result_label.offset_left + 500.0
		result_label.offset_top = h * 0.29; result_label.offset_bottom = result_label.offset_top + 74.0
	if result_sub_label:
		result_sub_label.offset_left = (w - 500.0) * 0.5; result_sub_label.offset_right = result_sub_label.offset_left + 500.0
		result_sub_label.offset_top = h * 0.40; result_sub_label.offset_bottom = result_sub_label.offset_top + 36.0
	if menu_btn:
		menu_btn.offset_left = (w - 200.0) * 0.5; menu_btn.offset_right = menu_btn.offset_left + 200.0
		menu_btn.offset_top = h * 0.49; menu_btn.offset_bottom = menu_btn.offset_top + 52.0
	if rematch_btn:
		rematch_btn.offset_left = (w - 200.0) * 0.5; rematch_btn.offset_right = rematch_btn.offset_left + 200.0
		rematch_btn.offset_top = h * 0.59; rematch_btn.offset_bottom = rematch_btn.offset_top + 48.0

	if direct_pad:
		direct_pad.offset_left = 0; direct_pad.offset_right = w
		direct_pad.offset_top = h - 228.0; direct_pad.offset_bottom = h
	if exit_direct_btn:
		exit_direct_btn.offset_left = w - 98.0; exit_direct_btn.offset_right = w - 20.0
	if btn_atk:
		btn_atk.offset_left = w - 218.0; btn_atk.offset_right = w - 114.0
	if btn_follow_arrow:
		btn_follow_arrow.offset_left = w - 218.0; btn_follow_arrow.offset_right = w - 120.0
	if btn_throw:
		btn_throw.offset_left = w - 210.0; btn_throw.offset_right = w - 124.0
	if btn_mine:
		btn_mine.offset_left = w - 332.0; btn_mine.offset_right = w - 236.0
	if btn_summon:
		btn_summon.offset_left = w - 332.0; btn_summon.offset_right = w - 240.0
	if btn_shield_fwd:
		btn_shield_fwd.offset_left = w - 332.0; btn_shield_fwd.offset_right = w - 244.0
	if btn_shield_up:
		btn_shield_up.offset_left = w - 438.0; btn_shield_up.offset_right = w - 350.0

func _build_pause_menu() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = Color(0.02, 0.03, 0.06, 0.78)
	pause_overlay.visible = false
	root_ctrl.add_child(pause_overlay)

	pause_title = _make_hud_label(0, 0, 500, 64, "PAUSED", 42, Color.WHITE)
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_overlay.add_child(pause_title)

	pause_resume_btn = Button.new()
	pause_resume_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_resume_btn.text = "RESUME"; pause_resume_btn.add_theme_font_size_override("font_size", 20)
	pause_resume_btn.pressed.connect(func(): _set_paused(false))
	pause_overlay.add_child(pause_resume_btn)

	pause_exit_btn = Button.new()
	pause_exit_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_exit_btn.text = "EXIT"; pause_exit_btn.add_theme_font_size_override("font_size", 20)
	pause_exit_btn.pressed.connect(func(): get_tree().paused = false; Net.reset_network(); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	pause_overlay.add_child(pause_exit_btn)

func _set_paused(paused: bool) -> void:
	if pause_overlay: pause_overlay.visible = paused
	if not Net.is_lan(): get_tree().paused = paused

func _make_round_pad_btn(x: float, y: float, d: float, txt: String, fsize: int = 16) -> Button:
	var btn = Button.new()
	btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + d; btn.offset_bottom = y + d
	btn.text = txt; btn.add_theme_font_size_override("font_size", fsize); btn.focus_mode = Control.FOCUS_NONE
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.20, 0.80)
	sb.set_corner_radius_all(int(d * 0.5))
	sb.set_border_width_all(3); sb.border_color = Color(0.98, 0.84, 0.24, 0.85)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	return btn

func _build_direct_control_pad() -> void:
	direct_pad = Control.new()
	direct_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direct_pad.visible = false; root_ctrl.add_child(direct_pad)

	joy_node = MoveJoystick.new(battlefield)
	joy_node.offset_left = 30; joy_node.offset_top = 36; joy_node.offset_right = 198; joy_node.offset_bottom = 204
	direct_pad.add_child(joy_node)

	btn_mine = _make_round_pad_btn(820, 100, 96, "", 16)
	var m_ic = VectorUnitIcon.new("miner", Color(0.98, 0.84, 0.24))
	m_ic.offset_left = 18; m_ic.offset_top = 18; m_ic.offset_right = 78; m_ic.offset_bottom = 78
	btn_mine.add_child(m_ic)
	btn_mine.button_down.connect(func(): battlefield.direct_mine_held = true)
	btn_mine.button_up.connect(func(): battlefield.direct_mine_held = false)
	direct_pad.add_child(btn_mine)

	btn_atk = _make_round_pad_btn(934, 96, 104, "", 17)
	var a_ic = VectorUnitIcon.new("sword", Color(0.98, 0.84, 0.24))
	a_ic.offset_left = 18; a_ic.offset_top = 18; a_ic.offset_right = 86; a_ic.offset_bottom = 86
	btn_atk.add_child(a_ic)
	btn_atk.button_down.connect(func(): battlefield.direct_attack_held = true)
	btn_atk.button_up.connect(func(): battlefield.direct_attack_held = false)
	direct_pad.add_child(btn_atk)

	btn_shield_up = _make_round_pad_btn(714, 104, 88, "", 14)
	var su_ic = VectorUnitIcon.new("shield_up", Color(0.98, 0.84, 0.24))
	su_ic.offset_left = 14; su_ic.offset_top = 14; su_ic.offset_right = 74; su_ic.offset_bottom = 74
	btn_shield_up.add_child(su_ic)
	btn_shield_up.button_down.connect(func(): battlefield.direct_shield_mode = "up")
	btn_shield_up.button_up.connect(func(): battlefield.direct_shield_mode = "none")
	direct_pad.add_child(btn_shield_up)

	btn_shield_fwd = _make_round_pad_btn(820, 104, 88, "", 14)
	var sf_ic = VectorUnitIcon.new("shield_fwd", Color(0.98, 0.84, 0.24))
	sf_ic.offset_left = 14; sf_ic.offset_top = 14; sf_ic.offset_right = 74; sf_ic.offset_bottom = 74
	btn_shield_fwd.add_child(sf_ic)
	btn_shield_fwd.button_down.connect(func(): battlefield.direct_shield_mode = "front")
	btn_shield_fwd.button_up.connect(func(): battlefield.direct_shield_mode = "none")
	direct_pad.add_child(btn_shield_fwd)

	btn_throw = _make_round_pad_btn(942, 4, 86, "", 14)
	var th_ic = VectorUnitIcon.new("throw", Color(0.98, 0.84, 0.24))
	th_ic.offset_left = 14; th_ic.offset_top = 14; th_ic.offset_right = 72; th_ic.offset_bottom = 72
	btn_throw.add_child(th_ic)
	btn_throw.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_spear_throw()
	)
	direct_pad.add_child(btn_throw)

	btn_summon = _make_round_pad_btn(820, 100, 92, "", 13)
	var sm_ic = VectorUnitIcon.new("magikill", Color(0.98, 0.84, 0.24))
	sm_ic.offset_left = 14; sm_ic.offset_top = 14; sm_ic.offset_right = 78; sm_ic.offset_bottom = 78
	btn_summon.add_child(sm_ic)
	btn_summon.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_magikill_summon()
	)
	direct_pad.add_child(btn_summon)

	btn_follow_arrow = _make_round_pad_btn(934, 96, 98, "", 14)
	var eye_ic = VectorUnitIcon.new("eye", Color(0.98, 0.84, 0.24))
	eye_ic.offset_left = 14; eye_ic.offset_top = 14; eye_ic.offset_right = 84; eye_ic.offset_bottom = 84
	btn_follow_arrow.add_child(eye_ic)
	btn_follow_arrow.button_down.connect(func(): battlefield.set_follow_arrow_held(true))
	btn_follow_arrow.button_up.connect(func(): battlefield.set_follow_arrow_held(false))
	direct_pad.add_child(btn_follow_arrow)

	archer_hint_lbl = _make_hud_label(710, 120, 210, 44, "", 17, Color(1.0, 0.88, 0.25))
	archer_hint_lbl.visible = false
	direct_pad.add_child(archer_hint_lbl)

	exit_direct_btn = _make_round_pad_btn(1054, 114, 78, "", 15)
	var ex_ic = VectorUnitIcon.new("exit", Color(0.98, 0.42, 0.42))
	ex_ic.offset_left = 16; ex_ic.offset_top = 16; ex_ic.offset_right = 62; ex_ic.offset_bottom = 62
	exit_direct_btn.add_child(ex_ic)
	exit_direct_btn.pressed.connect(func(): battlefield.release_direct_control())
	direct_pad.add_child(exit_direct_btn)

func set_direct_control_visible(vis: bool, unit_type: String = "") -> void:
	if not direct_pad: return
	direct_pad.visible = vis
	if not vis: return
	btn_mine.visible = (unit_type == "miner")
	btn_shield_up.visible = (unit_type == "spear")
	btn_shield_fwd.visible = (unit_type == "spear")
	btn_throw.visible = (unit_type == "spear")
	btn_summon.visible = (unit_type == "magikill")
	btn_follow_arrow.visible = (unit_type == "archer")
	archer_hint_lbl.visible = false
	btn_atk.visible = (unit_type != "archer")

func update_unit_cooldowns(u: Node2D) -> void:
	if not is_instance_valid(u): return
	if u.unit_type == "magikill" and btn_summon:
		var ready_frac: float = clampf(1.0 - (u.summon_timer / maxf(0.1, u.summon_cooldown)), 0.0, 1.0)
		btn_summon.modulate.a = 0.38 + ready_frac * 0.62
		btn_summon.disabled = (u.summon_timer > 0.0)
	if u.unit_type == "spear" and btn_throw:
		var s_frac: float = 1.0 if u.has_spear else clampf(1.0 - (u.spear_regen_timer / 5.0), 0.0, 1.0)
		btn_throw.modulate.a = 0.38 + s_frac * 0.62
		btn_throw.disabled = (not u.has_spear)

func hide_loading_overlay() -> void:
	if loading_overlay: loading_overlay.visible = false

func _make_hud_label(x: float, y: float, w: float, h: float, txt: String, fsize: int, col: Color) -> Label:
	var lbl = Label.new(); lbl.offset_left = x; lbl.offset_top = y; lbl.offset_right = x + w; lbl.offset_bottom = y + h
	lbl.text = txt; lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", fsize); lbl.add_theme_color_override("font_color", col)
	return lbl

func _make_circle_unit_button(x: float, y: float, d: float, ut: String, cost_txt: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + d; btn.offset_bottom = y + d; btn.focus_mode = Control.FOCUS_NONE
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.84, 0.16, 0.98)
	sb.set_corner_radius_all(int(d * 0.5))
	sb.set_border_width_all(3); sb.border_color = Color(0.28, 0.18, 0.04)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

	var ic = VectorUnitIcon.new(ut, Color(0.08, 0.08, 0.10))
	ic.offset_left = 10; ic.offset_top = 8; ic.offset_right = d - 10; ic.offset_bottom = d - 20
	btn.add_child(ic)

	var cost_lbl = _make_hud_label(0, d - 21, d, 18, cost_txt, 13, Color(0.10, 0.08, 0.04))
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE; btn.add_child(cost_lbl)

	var overlay = RadialQueueOverlay.new(); overlay.offset_left = 0; overlay.offset_top = 0; overlay.offset_right = d; overlay.offset_bottom = d; btn.add_child(overlay); queue_overlays[ut] = overlay

	var badge = Label.new(); badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.offset_left = d - 22; badge.offset_top = -2; badge.offset_right = d + 2; badge.offset_bottom = 20
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12); badge.add_theme_color_override("font_color", Color.WHITE)
	var bsb = StyleBoxFlat.new(); bsb.bg_color = Color(0.10, 0.58, 0.90, 0.98); bsb.set_corner_radius_all(11)
	badge.add_theme_stylebox_override("normal", bsb); badge.visible = false; btn.add_child(badge); queue_badges[ut] = badge

	var cancel_btn = Button.new()
	cancel_btn.offset_left = d * 0.5 - 15
	cancel_btn.offset_top = d + 4
	cancel_btn.offset_right = d * 0.5 + 15
	cancel_btn.offset_bottom = d + 34
	cancel_btn.text = "✕"
	cancel_btn.add_theme_font_size_override("font_size", 15)
	cancel_btn.add_theme_color_override("font_color", Color.WHITE)
	cancel_btn.focus_mode = Control.FOCUS_NONE
	var csb = StyleBoxFlat.new()
	csb.bg_color = Color(0.90, 0.18, 0.18, 0.98)
	csb.set_corner_radius_all(15)
	csb.set_border_width_all(2)
	csb.border_color = Color.WHITE
	cancel_btn.add_theme_stylebox_override("normal", csb)
	cancel_btn.add_theme_stylebox_override("hover", csb)
	cancel_btn.add_theme_stylebox_override("pressed", csb)
	cancel_btn.pressed.connect(func(): battlefield.cancel_queued_unit(local_team, ut))
	cancel_btn.visible = false
	btn.add_child(cancel_btn)
	queue_cancel_btns[ut] = cancel_btn
	return btn

func _make_circle_cmd_button(x: float, y: float, d: float, icon_name: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + d; btn.offset_bottom = y + d; btn.focus_mode = Control.FOCUS_NONE
	var ic = VectorUnitIcon.new(icon_name, Color(0.08, 0.08, 0.10))
	ic.offset_left = 10; ic.offset_top = 10; ic.offset_right = d - 10; ic.offset_bottom = d - 10
	btn.add_child(ic)
	return btn

func _refresh_cmd_styles() -> void:
	var current: String = battlefield.get_army_command(local_team)
	for cm in cmd_buttons.keys():
		var sb = StyleBoxFlat.new(); sb.set_corner_radius_all(31)
		if cm == current:
			sb.bg_color = Color(0.98, 0.84, 0.16, 1.0); sb.set_border_width_all(3); sb.border_color = Color.WHITE
		else:
			sb.bg_color = Color(0.55, 0.45, 0.18, 0.92); sb.set_border_width_all(2); sb.border_color = Color(0.24, 0.16, 0.06)
		cmd_buttons[cm].add_theme_stylebox_override("normal", sb)
		cmd_buttons[cm].add_theme_stylebox_override("hover", sb)
		cmd_buttons[cm].add_theme_stylebox_override("pressed", sb)

func update_resources(gold: int, pop: int, max_pop: int, castle_archers: int = 0) -> void:
	if gold_label: gold_label.text = str(gold)
	if pop_label: pop_label.text = "%d/%d" % [pop, max_pop]
	if archer_label: archer_label.text = str(castle_archers)
	for ut in unit_buttons.keys():
		if ut == "trapper" and battlefield.has_method("can_queue_trapper") and not battlefield.can_queue_trapper(local_team):
			unit_buttons[ut].disabled = true
			unit_buttons[ut].modulate = Color(0.50, 0.52, 0.56, 0.45)
		else:
			unit_buttons[ut].disabled = false
			unit_buttons[ut].modulate = Color(1, 1, 1, 1) if (gold >= UNIT_COSTS[ut] and pop < max_pop) else Color(0.65, 0.68, 0.72, 0.55)

func update_training_queue(counts: Dictionary, active_type: String, progress: float) -> void:
	for ut in queue_overlays.keys():
		var ov = queue_overlays[ut]; var bd: Label = queue_badges[ut]; var xb: Button = queue_cancel_btns[ut]
		var c: int = int(counts.get(ut, 0))
		bd.visible = c > 0; bd.text = str(c)
		xb.visible = c > 0
		ov.active = (ut == active_type and c > 0); ov.progress = progress if ov.active else 0.0; ov.queue_redraw()

func show_game_over(player_won: bool) -> void:
	Sfx.play("win" if player_won else "lose")
	result_label.visible = true; result_label.text = "VICTORY" if player_won else "DEFEAT"
	result_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.45) if player_won else Color(0.98, 0.28, 0.28))
	if result_sub_label: result_sub_label.visible = true; result_sub_label.text = "+2 UPGRADE POINTS"
	if menu_btn: menu_btn.visible = true
	if rematch_btn and not Net.is_lan(): rematch_btn.visible = true

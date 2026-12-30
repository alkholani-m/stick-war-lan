extends CanvasLayer

var battlefield: Node2D = null
var local_team: int = 0
var root_ctrl: Control = null
var wood_arc_bg: Control = null
var res_bg: Control = null
var gold_label: Label = null
var _gold_base_x: float = 52.0
var _gold_shake_tween: Tween = null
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
var direct_pad: Control = null
var joy_node: Control = null
var btn_mine: Control = null
var btn_atk: Control = null
var btn_shield_up: Control = null
var btn_shield_fwd: Control = null
var btn_throw: Control = null
var btn_leap: Control = null
var btn_block_atk: Control = null
var btn_summon: Control = null
var btn_follow_arrow: Control = null
var archer_hint_lbl: Label = null
var exit_direct_btn: Control = null

var unit_buttons: Dictionary = {}
var queue_overlays: Dictionary = {}
var queue_badges: Dictionary = {}
var queue_cancel_btns: Dictionary = {}
var cmd_buttons: Dictionary = {}
var skill_overlays: Dictionary = {}

const UNIT_COSTS: Dictionary = {
	"miner": 150, "sword": 125, "archer": 300,
	"spear": 500, "magikill": 1200, "giant": 1500
}

class WoodArcBackdrop extends Control:
	var arc_radius: float = 248.0
	var wood_base: Color = Color(0.55, 0.36, 0.14)
	var wood_dark: Color = Color(0.36, 0.22, 0.08)
	var wood_hi: Color = Color(0.78, 0.56, 0.24)
	var rim_col: Color = Color(0.22, 0.13, 0.04)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		if w <= 10.0:
			return

		var strip_h: float = 12.0
		draw_rect(Rect2(0.0, 0.0, w, strip_h), wood_base)
		draw_line(Vector2(0.0, strip_h), Vector2(w, strip_h), rim_col, 2.5)
		draw_line(Vector2(0.0, 2.0), Vector2(w, 2.0), wood_hi, 1.4)

		var center := Vector2(w + 22.0, -22.0)
		var pts := PackedVector2Array([center])
		var segs: int = 24
		for i in range(segs + 1):
			var a: float = lerpf(PI * 0.5, PI, float(i) / float(segs))
			pts.append(center + Vector2(cos(a) * arc_radius, sin(a) * arc_radius))
		draw_colored_polygon(pts, wood_base)

		draw_arc(center, arc_radius - 22.0, PI * 0.5, PI, segs, wood_dark, 3.0, true)
		draw_arc(center, arc_radius - 66.0, PI * 0.5, PI, segs, Color(wood_dark, 0.45), 2.2, true)
		draw_arc(center, arc_radius - 114.0, PI * 0.5, PI, segs, Color(wood_hi, 0.30), 2.0, true)
		draw_arc(center, arc_radius - 160.0, PI * 0.5, PI, segs, Color(wood_dark, 0.38), 2.0, true)

		draw_arc(center, arc_radius, PI * 0.5, PI, segs, rim_col, 5.0, true)
		draw_arc(center, arc_radius - 6.0, PI * 0.5, PI, segs, wood_hi, 1.8, true)

class WoodResourcePlaque extends Control:
	var wood_base: Color = Color(0.54, 0.35, 0.13)
	var wood_dark: Color = Color(0.34, 0.20, 0.07)
	var wood_hi: Color = Color(0.76, 0.54, 0.22)
	var rim_col: Color = Color(0.22, 0.13, 0.04)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, wood_dark)
		draw_rect(Rect2(2.0, 0.0, size.x - 4.0, size.y - 4.0), wood_base)
		for i in range(4):
			var gy: float = 12.0 + float(i) * 18.0
			draw_line(Vector2(6.0, gy), Vector2(size.x - 6.0, gy + 1.5), Color(wood_dark, 0.32), 1.8, true)
		draw_line(Vector2(4.0, 3.0), Vector2(size.x - 4.0, 3.0), wood_hi, 1.5, true)
		draw_rect(r, rim_col, false, 3.5)

class HudStatIcon extends Control:
	var kind: String = ""
	func _init(p_kind: String) -> void:
		kind = p_kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		match kind:
			"gold":
				draw_circle(c, 12.0, Color(0.98, 0.80, 0.16))
				draw_arc(c, 12.0, 0, TAU, 18, Color(0.45, 0.28, 0.04), 2.2)
				draw_circle(c + Vector2(-2.5, -2.5), 3.6, Color(1.0, 0.96, 0.65, 0.85))
			"pop":
				draw_circle(c + Vector2(0, -5), 5.8, Color(0.92, 0.96, 1.0))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-9, 10), c + Vector2(-6.5, 1.5),
					c + Vector2(6.5, 1.5), c + Vector2(9, 10)
				]), Color(0.92, 0.96, 1.0))
			"archer":
				draw_line(c + Vector2(-10, 10), c + Vector2(10, -10), Color(0.48, 0.86, 1.0), 3.0, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(4, -10), c + Vector2(11, -11), c + Vector2(10, -4)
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
				draw_arc(c + Vector2(-1, 3) * s, 14.0 * s, -2.0, -0.45, 14, col, 5.2 * s, true)
			"sword":
				draw_line(c + Vector2(-11, 11) * s, c + Vector2(12, -12) * s, col, 5.2 * s, true)
				draw_line(c + Vector2(-9, 1) * s, c + Vector2(1, 11) * s, col, 4.2 * s, true)
				draw_circle(c + Vector2(-12, 12) * s, 3.0 * s, col)
			"archer":
				draw_arc(c + Vector2(-5, 0) * s, 14.0 * s, -1.25, 1.25, 16, col, 3.8 * s, true)
				draw_line(c + Vector2(-2, -13) * s, c + Vector2(-2, 13) * s, col, 1.8 * s, true)
				draw_line(c + Vector2(-11, 0) * s, c + Vector2(13, 0) * s, col, 2.8 * s, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(11, -4) * s, c + Vector2(16, 0) * s, c + Vector2(11, 4) * s]), col)
			"spear":
				draw_arc(c + Vector2(0, 1) * s, 12.0 * s, PI * 0.9, TAU * 0.1, 16, col, 6.0 * s, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-10, -2) * s, c + Vector2(-10, 12) * s, c + Vector2(-2, 12) * s,
					c + Vector2(-2, 2) * s, c + Vector2(2, 2) * s, c + Vector2(2, 12) * s,
					c + Vector2(10, 12) * s, c + Vector2(10, -2) * s
				]), col)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-12, -8) * s, c + Vector2(0, -16) * s, c + Vector2(12, -8) * s,
					c + Vector2(6, -3) * s, c + Vector2(-6, -3) * s
				]), col)
			"magikill":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-15, 9) * s, c + Vector2(15, 9) * s,
					c + Vector2(11, 4) * s, c + Vector2(-11, 4) * s
				]), col)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-9, 6) * s, c + Vector2(1, -15) * s, c + Vector2(9, 6) * s
				]), col)
			"giant":
				draw_circle(c + Vector2(0, -3) * s, 10.5 * s, col)
				draw_rect(Rect2(c.x - 6 * s, c.y + 5 * s, 12 * s, 7 * s), col)
				draw_circle(c + Vector2(-4, -2) * s, 2.8 * s, Color(0.98, 0.84, 0.16))
				draw_circle(c + Vector2(4, -2) * s, 2.8 * s, Color(0.98, 0.84, 0.16))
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
			"home":
				draw_rect(Rect2(c.x - 8 * s, c.y - 10 * s, 5.5 * s, 20 * s), col)
				draw_rect(Rect2(c.x + 2.5 * s, c.y - 10 * s, 5.5 * s, 20 * s), col)
			"eye":
				draw_arc(c + Vector2(0, 8) * s, 18.0 * s, -2.35, -0.78, 14, col, 3.6 * s, true)
				draw_arc(c + Vector2(0, -8) * s, 18.0 * s, 0.78, 2.35, 14, col, 3.6 * s, true)
				draw_circle(c, 5.8 * s, col)
			"exit":
				draw_line(c + Vector2(-9, -9) * s, c + Vector2(9, 9) * s, col, 4.2 * s, true)
				draw_line(c + Vector2(9, -9) * s, c + Vector2(-9, 9) * s, col, 4.2 * s, true)
			"shield_up":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-11, -4) * s, c + Vector2(11, -4) * s,
					c + Vector2(8, 8) * s, c + Vector2(0, 13) * s, c + Vector2(-8, 8) * s
				]), col)
			"shield_fwd":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-9, -11) * s, c + Vector2(9, -11) * s,
					c + Vector2(9, 2) * s, c + Vector2(0, 12) * s, c + Vector2(-9, 2) * s
				]), col)
			"throw":
				draw_line(c + Vector2(-13, 8) * s, c + Vector2(11, -8) * s, col, 3.8 * s, true)
			"leap":
				draw_line(c + Vector2(-12, 10) * s, c + Vector2(8, -10) * s, col, 4.2 * s, true)
				draw_arc(c + Vector2(-2, 4) * s, 11.0 * s, -2.5, -0.4, 12, col, 3.0 * s, true)
			"block_atk":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-11, -9) * s, c + Vector2(4, -9) * s,
					c + Vector2(4, 2) * s, c + Vector2(-3.5, 11) * s, c + Vector2(-11, 2) * s
				]), col)
				draw_line(c + Vector2(2, 6) * s, c + Vector2(14, -10) * s, col, 3.8 * s, true)

class MoveJoystick extends Control:
	var battlefield: Node2D = null
	var knob_pos: Vector2 = Vector2.ZERO
	var touch_id: int = -1
	var mouse_dragging: bool = false
	var max_r: float = 86.0

	func _init(p_bf: Node2D) -> void:
		battlefield = p_bf
		custom_minimum_size = Vector2(224, 224)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			if touch_id != -1 or mouse_dragging:
				_reset_stick()
			return
		var rect: Rect2 = get_global_rect()
		var center: Vector2 = rect.position + rect.size * 0.5
		if event is InputEventScreenTouch:
			if event.pressed:
				if touch_id == -1 and event.position.distance_to(center) <= (max_r + 48.0):
					touch_id = event.index
					_update_knob(event.position - center)
					queue_redraw()
			else:
				if event.index == touch_id:
					_reset_stick()
		elif event is InputEventScreenDrag:
			if event.index == touch_id:
				_update_knob(event.position - center)
				queue_redraw()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
			if event.pressed:
				if event.position.distance_to(center) <= (max_r + 32.0):
					mouse_dragging = true
					_update_knob(event.position - center)
					queue_redraw()
			else:
				if mouse_dragging:
					_reset_stick()
		elif event is InputEventMouseMotion and mouse_dragging:
			_update_knob(event.position - center)
			queue_redraw()

	func _reset_stick() -> void:
		touch_id = -1
		mouse_dragging = false
		knob_pos = Vector2.ZERO
		if battlefield:
			battlefield.direct_move_x = 0.0
			battlefield.direct_move_y = 0.0
		queue_redraw()

	func _update_knob(delta: Vector2) -> void:
		if delta.length() > max_r: delta = delta.normalized() * max_r
		knob_pos = delta
		if battlefield:
			battlefield.direct_move_x = delta.x / max_r
			battlefield.direct_move_y = delta.y / max_r

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, max_r + 18.0, Color(0.05, 0.08, 0.12, 0.62))
		draw_arc(c, max_r + 18.0, 0, TAU, 32, Color(0.98, 0.84, 0.24, 0.82), 4.0)
		draw_circle(c + knob_pos, 40.0, Color(0.98, 0.84, 0.24, 0.92))
		draw_arc(c + knob_pos, 40.0, 0, TAU, 26, Color.WHITE, 3.2)

class TouchPadButton extends Control:
	signal pressed
	signal button_down
	signal button_up

	var disabled: bool = false
	var _touch_id: int = -1
	var _mouse_down: bool = false
	var bg_col: Color = Color(0.10, 0.14, 0.20, 0.84)
	var border_col: Color = Color(0.98, 0.84, 0.24, 0.90)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			if _touch_id != -1 or _mouse_down:
				_release(false)
			return
		var rect: Rect2 = get_global_rect()
		var center: Vector2 = rect.position + rect.size * 0.5
		var hit_r: float = minf(rect.size.x, rect.size.y) * 0.56

		if event is InputEventScreenTouch:
			if event.pressed:
				if not disabled and _touch_id == -1 and event.position.distance_to(center) <= hit_r:
					_touch_id = event.index
					queue_redraw()
					button_down.emit()
					pressed.emit()
			else:
				if event.index == _touch_id:
					_release(true)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not DisplayServer.is_touchscreen_available():
			if event.pressed:
				if not disabled and event.position.distance_to(center) <= hit_r:
					_mouse_down = true
					queue_redraw()
					button_down.emit()
					pressed.emit()
			else:
				if _mouse_down:
					_release(true)

	func _release(emit_up: bool) -> void:
		_touch_id = -1
		_mouse_down = false
		queue_redraw()
		if emit_up:
			button_up.emit()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 2.0
		var active: bool = (_touch_id != -1 or _mouse_down)
		var fill: Color = bg_col.lightened(0.22) if active else bg_col
		draw_circle(c, r, fill)
		draw_arc(c, r, 0, TAU, 32, Color.WHITE if active else border_col, 4.0)

class RadialPieFillOverlay extends Control:
	var progress: float = 0.0
	var active: bool = false
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if not active: return
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.48
		var start_ang: float = -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0)
		var end_ang: float = -PI * 0.5 + TAU
		if end_ang - start_ang > 0.02:
			var pts := PackedVector2Array([c])
			var steps: int = 24
			for i in range(steps + 1):
				var a: float = lerpf(start_ang, end_ang, float(i) / float(steps))
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color(0.04, 0.04, 0.06, 0.72))

func setup(p_bf: Node2D, p_local_team: int = 0) -> void:
	battlefield = p_bf; local_team = p_local_team; layer = 10

	root_ctrl = Control.new()
	root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root_ctrl)

	wood_arc_bg = WoodArcBackdrop.new()
	wood_arc_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.add_child(wood_arc_bg)

	var x: float = 16.0
	for ut in ["miner", "sword", "archer", "spear", "magikill", "giant"]:
		var btn = _make_circle_unit_button(x, 16, 92, ut, str(UNIT_COSTS[ut]))
		btn.pressed.connect(func(): battlefield.request_queue_unit(local_team, ut))
		root_ctrl.add_child(btn); unit_buttons[ut] = btn; x += 104.0

	for cm in ["garrison", "defend", "attack"]:
		var btn = _make_circle_cmd_button(0, 12, 74, cm)
		btn.pressed.connect(func(): Sfx.play("drum"); battlefield.request_set_command(local_team, cm); _refresh_cmd_styles())
		root_ctrl.add_child(btn); cmd_buttons[cm] = btn
	_refresh_cmd_styles()

	res_bg = WoodResourcePlaque.new()
	root_ctrl.add_child(res_bg)

	var ic_g = HudStatIcon.new("gold")
	ic_g.offset_left = 14; ic_g.offset_top = 8; ic_g.offset_right = 44; ic_g.offset_bottom = 38
	res_bg.add_child(ic_g)
	gold_label = _make_hud_label(_gold_base_x, 3, 148, 38, "500", 28, Color(1.0, 0.94, 0.62))
	res_bg.add_child(gold_label)

	var ic_p = HudStatIcon.new("pop")
	ic_p.offset_left = 14; ic_p.offset_top = 46; ic_p.offset_right = 44; ic_p.offset_bottom = 76
	res_bg.add_child(ic_p)
	pop_label = _make_hud_label(52, 42, 98, 36, "0/50", 24, Color.WHITE)
	res_bg.add_child(pop_label)

	var ic_a = HudStatIcon.new("archer")
	ic_a.offset_left = 152; ic_a.offset_top = 46; ic_a.offset_right = 182; ic_a.offset_bottom = 76
	res_bg.add_child(ic_a)
	archer_label = _make_hud_label(188, 42, 46, 36, "0", 24, Color(0.54, 0.88, 1.0))
	res_bg.add_child(archer_label)

	home_btn = _make_circle_cmd_button(0, 12, 68, "home")
	var hsb = StyleBoxFlat.new()
	hsb.bg_color = Color(0.98, 0.84, 0.16, 0.98)
	hsb.set_corner_radius_all(34)
	hsb.set_border_width_all(3); hsb.border_color = Color(0.28, 0.18, 0.04)
	home_btn.add_theme_stylebox_override("normal", hsb)
	home_btn.add_theme_stylebox_override("hover", hsb)
	home_btn.add_theme_stylebox_override("pressed", hsb)
	home_btn.pressed.connect(func():
		if Net.is_lan(): return
		_set_paused(true))
	if Net.is_lan():
		home_btn.disabled = true
		home_btn.modulate.a = 0.35
	root_ctrl.add_child(home_btn)

	_build_direct_control_pad()
	_build_pause_menu()

	result_label = _make_hud_label(0, 0, 560, 74, "", 48, Color.WHITE)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_label.visible = false; root_ctrl.add_child(result_label)
	result_sub_label = _make_hud_label(0, 0, 560, 54, "", 20, Color(0.98, 0.84, 0.28))
	result_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; result_sub_label.visible = false; root_ctrl.add_child(result_sub_label)

	menu_btn = Button.new()
	menu_btn.text = "MENU"; menu_btn.visible = false; menu_btn.add_theme_font_size_override("font_size", 24)
	menu_btn.pressed.connect(func(): get_tree().paused = false; Net.reset_network(); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	root_ctrl.add_child(menu_btn)

	rematch_btn = Button.new()
	rematch_btn.text = "REMATCH"; rematch_btn.visible = false; rematch_btn.add_theme_font_size_override("font_size", 22)
	rematch_btn.pressed.connect(func(): get_tree().paused = false; get_tree().change_scene_to_file("res://scenes/battlefield.tscn"))
	root_ctrl.add_child(rematch_btn)

	loading_overlay = ColorRect.new()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.color = Color(0.035, 0.045, 0.075, 0.92); root_ctrl.add_child(loading_overlay)
	loading_label = _make_hud_label(0, 0, 1152, 60, "PREPARING BATTLE...", 28, Color(0.98, 0.84, 0.24))
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; loading_overlay.add_child(loading_label)

	get_viewport().size_changed.connect(_layout_hud)
	_layout_hud()

func _layout_hud() -> void:
	if not root_ctrl: return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var w: float = vp.x; var h: float = vp.y

	if wood_arc_bg:
		wood_arc_bg.queue_redraw()

	if home_btn:
		home_btn.offset_left = w - 82.0; home_btn.offset_right = w - 14.0
		home_btn.offset_top = 14.0; home_btn.offset_bottom = 82.0

	var arc_center := Vector2(w + 22.0, -22.0)
	var btn_r: float = 166.0
	var cmd_angles: Dictionary = {
		"garrison": deg_to_rad(160.0),
		"defend":   deg_to_rad(134.0),
		"attack":   deg_to_rad(108.0),
	}
	for cm in cmd_angles.keys():
		if cmd_buttons.has(cm):
			var b: Button = cmd_buttons[cm]
			var ang: float = float(cmd_angles[cm])
			var pt: Vector2 = arc_center + Vector2(cos(ang) * btn_r, sin(ang) * btn_r)
			b.offset_left = pt.x - 37.0; b.offset_right = pt.x + 37.0
			b.offset_top = pt.y - 37.0; b.offset_bottom = pt.y + 37.0

	if res_bg:
		var plaque_w: float = 242.0
		var plaque_h: float = 86.0
		var px: float = w - 232.0 - plaque_w + 18.0
		res_bg.offset_left = px; res_bg.offset_right = px + plaque_w
		res_bg.offset_top = 0.0; res_bg.offset_bottom = plaque_h
		res_bg.queue_redraw()

	if pause_title:
		pause_title.offset_left = (w - 500.0) * 0.5; pause_title.offset_right = pause_title.offset_left + 500.0
		pause_title.offset_top = h * 0.28; pause_title.offset_bottom = pause_title.offset_top + 64.0
	if pause_resume_btn:
		pause_resume_btn.offset_left = (w - 240.0) * 0.5; pause_resume_btn.offset_right = pause_resume_btn.offset_left + 240.0
		pause_resume_btn.offset_top = h * 0.42; pause_resume_btn.offset_bottom = pause_resume_btn.offset_top + 64.0
	if pause_exit_btn:
		pause_exit_btn.offset_left = (w - 240.0) * 0.5; pause_exit_btn.offset_right = pause_exit_btn.offset_left + 240.0
		pause_exit_btn.offset_top = h * 0.55; pause_exit_btn.offset_bottom = pause_exit_btn.offset_top + 64.0

	if loading_label:
		loading_label.offset_left = 0; loading_label.offset_right = w
		loading_label.offset_top = h * 0.45; loading_label.offset_bottom = loading_label.offset_top + 60.0
	if result_label:
		result_label.offset_left = (w - 560.0) * 0.5; result_label.offset_right = result_label.offset_left + 560.0
		result_label.offset_top = h * 0.27; result_label.offset_bottom = result_label.offset_top + 74.0
	if result_sub_label:
		result_sub_label.offset_left = (w - 560.0) * 0.5; result_sub_label.offset_right = result_sub_label.offset_left + 560.0
		result_sub_label.offset_top = h * 0.38; result_sub_label.offset_bottom = result_sub_label.offset_top + 54.0
	if menu_btn:
		menu_btn.offset_left = (w - 240.0) * 0.5; menu_btn.offset_right = menu_btn.offset_left + 240.0
		menu_btn.offset_top = h * 0.51; menu_btn.offset_bottom = menu_btn.offset_top + 60.0
	if rematch_btn:
		rematch_btn.offset_left = (w - 240.0) * 0.5; rematch_btn.offset_right = rematch_btn.offset_left + 240.0
		rematch_btn.offset_top = h * 0.63; rematch_btn.offset_bottom = rematch_btn.offset_top + 58.0

	if direct_pad:
		direct_pad.offset_left = 0; direct_pad.offset_right = w
		direct_pad.offset_top = h - 300.0; direct_pad.offset_bottom = h
	if exit_direct_btn:
		exit_direct_btn.offset_left = w - 118.0; exit_direct_btn.offset_right = w - 18.0
		exit_direct_btn.offset_top = 158.0; exit_direct_btn.offset_bottom = 258.0
	if btn_atk:
		btn_atk.offset_left = w - 274.0; btn_atk.offset_right = w - 140.0
		btn_atk.offset_top = 136.0; btn_atk.offset_bottom = 270.0
	if btn_follow_arrow:
		btn_follow_arrow.offset_left = w - 274.0; btn_follow_arrow.offset_right = w - 146.0
		btn_follow_arrow.offset_top = 136.0; btn_follow_arrow.offset_bottom = 264.0
	if btn_throw:
		btn_throw.offset_left = w - 266.0; btn_throw.offset_right = w - 150.0
		btn_throw.offset_top = 6.0; btn_throw.offset_bottom = 122.0
	if btn_leap:
		btn_leap.offset_left = w - 266.0; btn_leap.offset_right = w - 150.0
		btn_leap.offset_top = 6.0; btn_leap.offset_bottom = 122.0
	if btn_block_atk:
		btn_block_atk.offset_left = w - 416.0; btn_block_atk.offset_right = w - 298.0
		btn_block_atk.offset_top = 6.0; btn_block_atk.offset_bottom = 124.0
	if btn_mine:
		btn_mine.offset_left = w - 416.0; btn_mine.offset_right = w - 292.0
		btn_mine.offset_top = 140.0; btn_mine.offset_bottom = 264.0
	if btn_summon:
		btn_summon.offset_left = w - 416.0; btn_summon.offset_right = w - 296.0
		btn_summon.offset_top = 140.0; btn_summon.offset_bottom = 260.0
	if btn_shield_fwd:
		btn_shield_fwd.offset_left = w - 416.0; btn_shield_fwd.offset_right = w - 298.0
		btn_shield_fwd.offset_top = 146.0; btn_shield_fwd.offset_bottom = 264.0
	if btn_shield_up:
		btn_shield_up.offset_left = w - 552.0; btn_shield_up.offset_right = w - 434.0
		btn_shield_up.offset_top = 146.0; btn_shield_up.offset_bottom = 264.0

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
	pause_resume_btn.text = "RESUME"; pause_resume_btn.add_theme_font_size_override("font_size", 24)
	pause_resume_btn.pressed.connect(func(): _set_paused(false))
	pause_overlay.add_child(pause_resume_btn)

	pause_exit_btn = Button.new()
	pause_exit_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_exit_btn.text = "EXIT"; pause_exit_btn.add_theme_font_size_override("font_size", 24)
	pause_exit_btn.pressed.connect(func(): get_tree().paused = false; Net.reset_network(); get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	pause_overlay.add_child(pause_exit_btn)

func _set_paused(paused: bool) -> void:
	if pause_overlay: pause_overlay.visible = paused
	if not Net.is_lan(): get_tree().paused = paused

func _make_round_pad_btn(d: float, icon_name: String, icon_col: Color = Color(0.98, 0.84, 0.24), skill_key: String = "") -> TouchPadButton:
	var btn := TouchPadButton.new()
	btn.offset_right = d; btn.offset_bottom = d
	var pad: float = d * 0.18
	var ic = VectorUnitIcon.new(icon_name, icon_col)
	ic.offset_left = pad; ic.offset_top = pad; ic.offset_right = d - pad; ic.offset_bottom = d - pad
	btn.add_child(ic)
	if skill_key != "":
		var ov = RadialPieFillOverlay.new()
		ov.offset_left = 0; ov.offset_top = 0; ov.offset_right = d; ov.offset_bottom = d
		btn.add_child(ov)
		skill_overlays[skill_key] = ov
	return btn

func _build_direct_control_pad() -> void:
	direct_pad = Control.new()
	direct_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direct_pad.visible = false; root_ctrl.add_child(direct_pad)

	joy_node = MoveJoystick.new(battlefield)
	joy_node.offset_left = 34; joy_node.offset_top = 42; joy_node.offset_right = 258; joy_node.offset_bottom = 266
	direct_pad.add_child(joy_node)

	btn_mine = _make_round_pad_btn(124, "miner")
	btn_mine.button_down.connect(func(): battlefield.direct_mine_held = true)
	btn_mine.button_up.connect(func(): battlefield.direct_mine_held = false)
	direct_pad.add_child(btn_mine)

	btn_atk = _make_round_pad_btn(134, "sword")
	btn_atk.button_down.connect(func(): battlefield.direct_attack_held = true)
	btn_atk.button_up.connect(func(): battlefield.direct_attack_held = false)
	direct_pad.add_child(btn_atk)

	btn_shield_up = _make_round_pad_btn(118, "shield_up")
	btn_shield_up.button_down.connect(func(): battlefield.direct_shield_mode = "up")
	btn_shield_up.button_up.connect(func(): battlefield.direct_shield_mode = "none")
	direct_pad.add_child(btn_shield_up)

	btn_shield_fwd = _make_round_pad_btn(118, "shield_fwd")
	btn_shield_fwd.button_down.connect(func(): battlefield.direct_shield_mode = "shield_wall")
	btn_shield_fwd.button_up.connect(func(): battlefield.direct_shield_mode = "none")
	direct_pad.add_child(btn_shield_fwd)

	btn_throw = _make_round_pad_btn(116, "throw", Color(0.98, 0.84, 0.24), "throw")
	btn_throw.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_spear_throw()
	)
	direct_pad.add_child(btn_throw)

	btn_leap = _make_round_pad_btn(116, "leap", Color(0.98, 0.84, 0.24), "leap")
	btn_leap.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_leap_attack_manual()
	)
	direct_pad.add_child(btn_leap)

	btn_block_atk = _make_round_pad_btn(118, "block_atk")
	btn_block_atk.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_block_attack_manual()
	)
	direct_pad.add_child(btn_block_atk)

	btn_summon = _make_round_pad_btn(120, "magikill", Color(0.98, 0.84, 0.24), "summon")
	btn_summon.pressed.connect(func():
		if is_instance_valid(battlefield.controlled_unit):
			battlefield.controlled_unit.trigger_magikill_summon()
	)
	direct_pad.add_child(btn_summon)

	btn_follow_arrow = _make_round_pad_btn(128, "eye")
	btn_follow_arrow.button_down.connect(func(): battlefield.set_follow_arrow_held(true))
	btn_follow_arrow.button_up.connect(func(): battlefield.set_follow_arrow_held(false))
	direct_pad.add_child(btn_follow_arrow)

	archer_hint_lbl = _make_hud_label(710, 120, 210, 44, "", 17, Color(1.0, 0.88, 0.25))
	archer_hint_lbl.visible = false
	direct_pad.add_child(archer_hint_lbl)

	exit_direct_btn = _make_round_pad_btn(100, "exit", Color(0.98, 0.42, 0.42))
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
	btn_block_atk.visible = (unit_type == "spear")
	btn_leap.visible = (unit_type == "sword")
	btn_summon.visible = (unit_type == "magikill")
	btn_follow_arrow.visible = (unit_type == "archer")
	archer_hint_lbl.visible = false
	btn_atk.visible = (unit_type != "archer")

func _apply_skill_cooldown(btn: TouchPadButton, key: String, frac: float, on_cd: bool) -> void:
	if not btn: return
	btn.visible = true
	btn.disabled = on_cd
	btn.modulate.a = 0.62 if on_cd else 1.0
	if skill_overlays.has(key):
		var ov: RadialPieFillOverlay = skill_overlays[key]
		var needs_redraw: bool = on_cd or ov.active
		ov.active = on_cd
		ov.progress = clampf(frac, 0.0, 1.0)
		if needs_redraw:
			ov.queue_redraw()

func update_unit_cooldowns(u: Node2D) -> void:
	if not is_instance_valid(u): return
	if u.unit_type == "magikill" and btn_summon:
		var ready_frac: float = clampf(1.0 - (u.summon_timer / maxf(0.1, u.summon_cooldown)), 0.0, 1.0)
		_apply_skill_cooldown(btn_summon, "summon", ready_frac, u.summon_timer > 0.0)
	if u.unit_type == "spear" and btn_throw:
		var s_frac: float = 1.0 if u.has_spear else clampf(1.0 - (u.spear_regen_timer / 5.0), 0.0, 1.0)
		_apply_skill_cooldown(btn_throw, "throw", s_frac, not u.has_spear)
	if u.unit_type == "sword" and btn_leap:
		var max_cd: float = 5.0 if u.is_player_controlled else 10.0
		var l_frac: float = clampf(1.0 - (u.leap_cooldown / max_cd), 0.0, 1.0)
		_apply_skill_cooldown(btn_leap, "leap", l_frac, u.leap_cooldown > 0.0)

func shake_gold_insufficient() -> void:
	if not gold_label: return
	if _gold_shake_tween and _gold_shake_tween.is_valid():
		_gold_shake_tween.kill()
	gold_label.offset_left = _gold_base_x
	gold_label.offset_right = _gold_base_x + 148.0
	gold_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.22))
	_gold_shake_tween = create_tween()
	for dx in [-10.0, 10.0, -8.0, 8.0, -4.0, 4.0, 0.0]:
		_gold_shake_tween.tween_property(gold_label, "offset_left", _gold_base_x + dx, 0.045)
		_gold_shake_tween.parallel().tween_property(gold_label, "offset_right", _gold_base_x + 148.0 + dx, 0.045)
	_gold_shake_tween.tween_callback(func():
		if gold_label:
			gold_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	)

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
	ic.offset_left = 14; ic.offset_top = 10; ic.offset_right = d - 14; ic.offset_bottom = d - 26
	btn.add_child(ic)

	var cost_lbl = _make_hud_label(0, d - 28, d, 24, cost_txt, 17, Color(0.10, 0.08, 0.04))
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE; btn.add_child(cost_lbl)

	var overlay = RadialPieFillOverlay.new(); overlay.offset_left = 0; overlay.offset_top = 0; overlay.offset_right = d; overlay.offset_bottom = d; btn.add_child(overlay); queue_overlays[ut] = overlay

	var badge = Label.new(); badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.offset_left = 0; badge.offset_top = 0; badge.offset_right = d; badge.offset_bottom = d - 12
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 28); badge.add_theme_color_override("font_color", Color.WHITE)
	badge.visible = false; btn.add_child(badge); queue_badges[ut] = badge

	var cancel_btn = Button.new()
	cancel_btn.offset_left = d * 0.5 - 18; cancel_btn.offset_top = d + 6
	cancel_btn.offset_right = d * 0.5 + 18; cancel_btn.offset_bottom = d + 42
	cancel_btn.text = "X"; cancel_btn.add_theme_font_size_override("font_size", 18)
	cancel_btn.add_theme_color_override("font_color", Color.WHITE); cancel_btn.focus_mode = Control.FOCUS_NONE
	var csb = StyleBoxFlat.new()
	csb.bg_color = Color(0.90, 0.18, 0.18, 0.98); csb.set_corner_radius_all(18)
	csb.set_border_width_all(2); csb.border_color = Color.WHITE
	cancel_btn.add_theme_stylebox_override("normal", csb); cancel_btn.add_theme_stylebox_override("hover", csb); cancel_btn.add_theme_stylebox_override("pressed", csb)
	cancel_btn.pressed.connect(func(): battlefield.cancel_queued_unit(local_team, ut))
	cancel_btn.visible = false; btn.add_child(cancel_btn); queue_cancel_btns[ut] = cancel_btn
	return btn

func _make_circle_cmd_button(x: float, y: float, d: float, icon_name: String) -> Button:
	var btn = Button.new(); btn.offset_left = x; btn.offset_top = y; btn.offset_right = x + d; btn.offset_bottom = y + d; btn.focus_mode = Control.FOCUS_NONE
	var ic = VectorUnitIcon.new(icon_name, Color(0.08, 0.08, 0.10))
	ic.offset_left = 12; ic.offset_top = 12; ic.offset_right = d - 12; ic.offset_bottom = d - 12
	btn.add_child(ic)
	return btn

func _refresh_cmd_styles() -> void:
	var current: String = battlefield.get_army_command(local_team)
	for cm in cmd_buttons.keys():
		var sb = StyleBoxFlat.new(); sb.set_corner_radius_all(37)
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
		var btn: Button = unit_buttons[ut]
		btn.visible = true
		btn.disabled = false
		btn.modulate = Color(1, 1, 1, 1) if (gold >= UNIT_COSTS[ut] and pop < max_pop) else Color(0.72, 0.74, 0.78, 0.62)

func update_training_queue(counts: Dictionary, active_type: String, progress: float) -> void:
	for ut in queue_overlays.keys():
		var ov = queue_overlays[ut]; var bd: Label = queue_badges[ut]; var xb: Button = queue_cancel_btns[ut]
		var c: int = int(counts.get(ut, 0))
		bd.visible = c > 0; bd.text = str(c)
		xb.visible = c > 0
		var should_active: bool = (ut == active_type and c > 0)
		var needs_redraw: bool = should_active or ov.active
		ov.active = should_active
		ov.progress = progress if should_active else 0.0
		if needs_redraw:
			ov.queue_redraw()

func show_game_over(player_won: bool, reward_pts: int = 2, unlock_text: String = "") -> void:
	Sfx.play("win" if player_won else "lose")
	result_label.visible = true; result_label.text = "VICTORY" if player_won else "DEFEAT"
	result_label.add_theme_color_override("font_color", Color(0.2, 0.95, 0.45) if player_won else Color(0.98, 0.28, 0.28))
	if result_sub_label:
		result_sub_label.visible = true
		if player_won:
			var sub: String = "+%d UPGRADE POINTS" % reward_pts
			if unlock_text != "":
				sub += "\n" + unlock_text
			result_sub_label.text = sub
		else:
			result_sub_label.text = "حاول مجدداً!"
	if menu_btn: menu_btn.visible = true
	if rematch_btn and not Net.is_lan(): rematch_btn.visible = true

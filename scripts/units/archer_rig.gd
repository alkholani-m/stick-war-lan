class_name ArcherRig
extends RefCounted

const CFG: Dictionary = {
	"leg_len": 27.0,
	"torso_len": 31.0,
	"arm_len": 18.5,
	"head_r": 12.0,
	"thick": 1.05,
	"bow_r": 32.0,
	"max_power": 1150.0,
	"gravity": 680.0,
	"reload_duration": 0.55,
	"draw_scale": 0.76
}

static func _end_pt(start: Vector2, angle: float, length: float) -> Vector2:
	return start + Vector2(sin(angle) * length, cos(angle) * length)

static func _quad_bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

static func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 2.0)

static func _ease_in_out(k: float) -> float:
	return 2.0 * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 2.0) * 0.5

static func _draw_limb_t(ci: CanvasItem, xf: Transform2D, a: Vector2, b: Vector2, c: Vector2, w1: float, w2: float, sc: float, col: Color) -> void:
	var pa: Vector2 = xf * a
	var pb: Vector2 = xf * b
	var pc: Vector2 = xf * c
	var rw1: float = w1 * sc
	var rw2: float = w2 * sc
	ci.draw_line(pa, pb, col, rw1, true)
	ci.draw_circle(pa, rw1 * 0.5, col)
	ci.draw_circle(pb, rw1 * 0.5, col)
	ci.draw_line(pb, pc, col, rw2, true)
	ci.draw_circle(pb, rw2 * 0.5, col)
	ci.draw_circle(pc, rw2 * 0.5, col)

static func _draw_foot_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		pts.append(xf * (pos + Vector2(3.2 + cos(a) * 7.6, 1.0 + sin(a) * 3.8)))
	ci.draw_colored_polygon(pts, col)

static func _draw_arrow_tail_t(ci: CanvasItem, qxf: Transform2D, pos: Vector2, tilt: float, team: int, sc: float) -> void:
	var txf := qxf * Transform2D(tilt, pos)
	var lvl: int = Net.get_part_level("archer_quiver") if team == 0 else 0
	var f_col := (Color(0.08, 0.08, 0.10) if lvl <= 0 else Net.get_tier_tint(lvl)) if team == 0 else Color(0.94, 0.27, 0.27)
	var shaft_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Color(0.90, 0.75, 0.48)

	ci.draw_line(txf * Vector2(0.0, 6.0), txf * Vector2(0.0, -13.0), shaft_col, 2.0 * sc, true)
	ci.draw_colored_polygon(PackedVector2Array([
		txf * Vector2(0.0, -11.5), txf * Vector2(-4.2, -16.5), txf * Vector2(-1.0, -5.0)
	]), f_col)
	ci.draw_colored_polygon(PackedVector2Array([
		txf * Vector2(0.0, -11.5), txf * Vector2(4.2, -16.5), txf * Vector2(1.0, -5.0)
	]), f_col)

static func _draw_quiver_behind_back_t(ci: CanvasItem, xf: Transform2D, shoulder: Vector2, torso_lean: float, team: int, sc: float) -> void:
	var qxf := xf * Transform2D(-0.55 - torso_lean * 0.4, shoulder + Vector2(-12.0, 12.0))
	var outline := Color(0.04, 0.04, 0.06)
	var lvl: int = Net.get_part_level("archer_quiver") if team == 0 else 0
	var body_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl).darkened(0.35)
	var lip_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Net.get_tier_tint(lvl)

	_draw_arrow_tail_t(ci, qxf, Vector2(-3.0, -12.0), -0.14, team, sc)
	_draw_arrow_tail_t(ci, qxf, Vector2(0.2, -14.0), 0.02, team, sc)
	_draw_arrow_tail_t(ci, qxf, Vector2(3.2, -11.0), 0.16, team, sc)

	var body := PackedVector2Array([
		qxf * Vector2(-5.8, -12.0), qxf * Vector2(5.8, -12.0),
		qxf * Vector2(5.8, 14.0), qxf * Vector2(-5.8, 14.0)
	])
	ci.draw_colored_polygon(body, body_col)
	var b_loop := body.duplicate(); b_loop.append(body[0])
	ci.draw_polyline(b_loop, outline, 1.6 * sc, true)

	var lip := PackedVector2Array([
		qxf * Vector2(-6.2, -13.0), qxf * Vector2(6.2, -13.0),
		qxf * Vector2(6.2, -9.8), qxf * Vector2(-6.2, -9.8)
	])
	ci.draw_colored_polygon(lip, lip_col)
	var l_loop := lip.duplicate(); l_loop.append(lip[0])
	ci.draw_polyline(l_loop, outline, 1.6 * sc, true)

static func _draw_arrow_local_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, team: int, sc: float) -> void:
	var axf := xf * Transform2D(angle, pos)
	var lvl: int = Net.get_part_level("archer_quiver") if team == 0 else 0
	var f_col := (Color(0.08, 0.08, 0.10) if lvl <= 0 else Net.get_tier_tint(lvl)) if team == 0 else Color(0.94, 0.27, 0.27)
	var outline := Color(0.04, 0.04, 0.06)

	ci.draw_line(axf * Vector2(-28.0, 0.0), axf * Vector2(22.0, 0.0), Color(0.06, 0.06, 0.08) if lvl <= 0 else Color(0.90, 0.75, 0.48), 2.4 * sc, true)
	var tip := PackedVector2Array([
		axf * Vector2(30.0, 0.0), axf * Vector2(18.0, -4.5),
		axf * Vector2(20.0, 0.0), axf * Vector2(18.0, 4.5)
	])
	ci.draw_colored_polygon(tip, Color(0.06, 0.06, 0.08) if lvl <= 0 else Net.get_tier_tint(lvl))
	var t_loop := tip.duplicate(); t_loop.append(tip[0])
	ci.draw_polyline(t_loop, outline, 1.2 * sc, true)

	ci.draw_colored_polygon(PackedVector2Array([axf * Vector2(-28.0, 0.0), axf * Vector2(-34.0, -4.5), axf * Vector2(-22.0, -1.0)]), f_col)
	ci.draw_colored_polygon(PackedVector2Array([axf * Vector2(-28.0, 0.0), axf * Vector2(-34.0, 4.5), axf * Vector2(-22.0, 1.0)]), f_col)

static func _draw_bow_t(ci: CanvasItem, xf: Transform2D, hand_pos: Vector2, aim_rad: float, r: float, draw_k: float, team: int, has_arrow_nocked: bool, sc: float) -> void:
	var bxf := xf * Transform2D(aim_rad, hand_pos)
	var lvl: int = Net.get_part_level("archer_bow") if team == 0 else 0
	var bow_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)
	var str_col := Color(0.18, 0.18, 0.20) if lvl <= 0 else Color(0.89, 0.91, 0.94)

	var bend: float = draw_k * 6.5
	var top_y: float = -r + bend * 0.45
	var bot_y: float = r - bend * 0.45
	var pull_x: float = -draw_k * 22.0

	ci.draw_polyline(PackedVector2Array([
		bxf * Vector2(-4.0, top_y), bxf * Vector2(pull_x, 0.0), bxf * Vector2(-4.0, bot_y)
	]), str_col, 1.6 * sc, true)

	var bow_pts := PackedVector2Array()
	var glint_pts := PackedVector2Array()
	for i in range(13):
		var t: float = float(i) / 12.0
		bow_pts.append(bxf * _quad_bezier(Vector2(-4.0, top_y), Vector2(18.0 - bend * 0.5, 0.0), Vector2(-4.0, bot_y), t))
		glint_pts.append(bxf * _quad_bezier(Vector2(-2.0, top_y + 4.0), Vector2(16.0 - bend * 0.5, 0.0), Vector2(-2.0, bot_y - 4.0), t))
	ci.draw_polyline(bow_pts, bow_col, 4.6 * sc, true)
	if lvl > 0:
		ci.draw_polyline(glint_pts, bow_col.lightened(0.35), 2.0 * sc, true)

	if has_arrow_nocked:
		_draw_arrow_local_t(ci, bxf, Vector2(pull_x, 0.0), 0.0, team, sc)

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var bow_r: float = float(CFG["bow_r"])
	var sc: float = float(CFG["draw_scale"]) * u.unit_scale

	var breath: float = sin(u.anim_time * 3.0)
	var torso_lean: float = 0.08 + breath * 0.025
	var breath_lift_y: float = -breath * 1.1
	var l_thigh: float = -0.22; var l_knee: float = -0.05
	var r_thigh: float = 0.24;  var r_knee: float = -0.08
	var aim_rad: float = 0.12 + breath * 0.015
	var root_rot: float = u.knock_rot
	var draw_k: float = 0.0
	var is_aiming: bool = false
	var is_reloading: bool = false
	var reload_prog: float = 0.0

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.45, 0.0, 1.0)
		root_rot = _ease_out(p) * PI * 0.47
		breath_lift_y = 0.0
	elif u.swing_timer > 0.0:
		is_aiming = true
		var p: float = clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0)
		aim_rad = -0.24
		if p < 0.45:
			draw_k = _ease_out(p / 0.45)
		else:
			is_reloading = true
			reload_prog = clampf((p - 0.45) / 0.55, 0.0, 1.0)
			draw_k = 0.0
	elif u.is_moving:
		var s: float = sin(u.walk_phase * TAU)
		var l_lift: float = maxf(0.0, cos(u.walk_phase * TAU))
		var r_lift: float = maxf(0.0, cos(u.walk_phase * TAU + PI))
		var rb: float = clampf(u.run_blend, 0.0, 1.0)
		torso_lean = lerpf(0.08, 0.38 + absf(s) * 0.06, rb)
		breath_lift_y = 0.0
		l_thigh = s * 0.70 + l_lift * 0.28; l_knee = -(0.14 + l_lift * 0.92)
		r_thigh = -s * 0.70 + r_lift * 0.28; r_knee = -(0.14 + r_lift * 0.92)
		aim_rad = 0.42 + s * 0.14
	else:
		aim_rad = 0.12 + breath * 0.015

	var tmp_lk: Vector2 = _end_pt(Vector2.ZERO, l_thigh, leg_l)
	var tmp_lf: Vector2 = _end_pt(tmp_lk, l_thigh + l_knee, leg_l)
	var tmp_rk: Vector2 = _end_pt(Vector2.ZERO, r_thigh, leg_l)
	var tmp_rf: Vector2 = _end_pt(tmp_rk, r_thigh + r_knee, leg_l)
	var run_bob: float = absf(sin(u.walk_phase * TAU)) * 3.5 * clampf(u.run_blend, 0.0, 1.0) if u.is_moving else 0.0
	var hip_y: float = -(maxf(tmp_lf.y, tmp_rf.y) + 4.0) - run_bob
	if u.is_dying:
		hip_y = lerpf(hip_y, -6.0, _ease_out(clampf(u.death_elapsed / 1.45, 0.0, 1.0)))

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.02, 0.02, 0.03) if u.team == 0 else Color(0.53, 0.07, 0.07)))
	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))

	var hip := Vector2(0.0, hip_y)
	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l + breath_lift_y * -0.5)
	shoulder.y += breath_lift_y
	var head: Vector2 = _end_pt(shoulder, PI - torso_lean, 4.2 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l)
	var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l)
	var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)

	_draw_quiver_behind_back_t(ci, xf, shoulder, torso_lean, u.team, sc)
	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 9.2 * th, 7.6 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, body_col)
	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 10.6 * th, 11.2 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)
	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 9.2 * th, 7.6 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, body_col)

	var bow_hand := shoulder + Vector2(cos(aim_rad) * (arm_l * 1.65), sin(aim_rad) * (arm_l * 1.65))
	var bow_elbow := (shoulder + bow_hand) * 0.5 + Vector2(0.0, 2.0)
	_draw_limb_t(ci, xf, shoulder, bow_elbow, bow_hand, 8.0 * th, 6.8 * th, sc, body_col)
	_draw_bow_t(ci, xf, bow_hand, aim_rad, bow_r, draw_k, u.team, is_aiming and not is_reloading, sc)

	if is_aiming:
		var quiver_top := shoulder + Vector2(-16.0, -6.0)
		var pull_hand: Vector2
		var pull_elbow: Vector2
		if is_reloading:
			if reload_prog < 0.5:
				var k: float = _ease_in_out(reload_prog / 0.5)
				pull_hand = (bow_hand + Vector2(-8.0, 0.0)).lerp(quiver_top, k)
			else:
				var k: float = _ease_in_out((reload_prog - 0.5) / 0.5)
				pull_hand = quiver_top.lerp(bow_hand + Vector2(-6.0, 0.0), k)
				_draw_arrow_local_t(ci, xf, pull_hand, aim_rad, u.team, sc)
			pull_elbow = shoulder + Vector2(-8.0, -6.0)
		else:
			var pull_dist: float = draw_k * 20.0
			pull_hand = bow_hand - Vector2(cos(aim_rad) * pull_dist, sin(aim_rad) * pull_dist)
			pull_elbow = shoulder + Vector2(-cos(aim_rad) * 14.0, 4.0)
		_draw_limb_t(ci, xf, shoulder, pull_elbow, pull_hand, 8.0 * th, 6.8 * th, sc, body_col)

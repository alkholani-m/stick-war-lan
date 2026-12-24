class_name SwordRig
extends RefCounted

const CFG: Dictionary = {
	"leg_len": 27.5,
	"torso_len": 32.0,
	"arm_len": 18.5,
	"head_r": 12.5,
	"thick": 1.05,
	"always_run": true,
	"torso_lean": 0.46,
	"thigh_amp": 0.88,
	"knee_fold": 1.55,
	"fast_speed": 1.85,
	"return_speed": 1.3,
	"bob_amp": 6.0,
	"leap_h": 48.0,
	"leap_dist": 105.0,
	"slam_lean": 0.72,
	"draw_scale": 0.78,
	"leap_trigger_range": 115.0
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

static func _draw_foot_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, foot_angle: float, col: Color) -> void:
	var fxf := xf * Transform2D(foot_angle, pos + Vector2(2.0, 1.0))
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = float(i) / 12.0 * TAU
		pts.append(fxf * Vector2(2.5 + cos(a) * 7.2, sin(a) * 3.8))
	ci.draw_colored_polygon(pts, col)

static func _draw_headband_t(ci: CanvasItem, xf: Transform2D, head: Vector2, head_r: float, phase: float, lean: float, is_moving: bool, team: int) -> void:
	var lvl: int = Net.get_part_level("sword_helm") if team == 0 else 0
	var col: Color = (Color(0.05, 0.05, 0.07) if lvl <= 0 else Net.get_tier_tint(lvl)) if team == 0 else Color(0.96, 0.72, 0.18)

	var hp: Vector2 = head + Vector2(0, -head_r * 0.28)
	var bxf := xf * Transform2D(lean * 0.35, hp)
	var band := PackedVector2Array()
	for i in range(16):
		var a: float = float(i) / 16.0 * TAU
		band.append(bxf * Vector2(cos(a) * (head_r + 1.2), sin(a) * 3.4))
	ci.draw_colored_polygon(band, col)

	var w1: float = sin(phase * TAU) * (8.0 if is_moving else 4.0)
	var t1 := PackedVector2Array()
	var p0 := Vector2(-head_r + 1.0, -0.5)
	var p1 := Vector2(-head_r - 12.0, -5.0 + w1)
	var p2 := Vector2(-head_r - 22.0, 3.0 + w1)
	var p3 := Vector2(-head_r - 11.0, 5.0 + w1)
	var p4 := Vector2(-head_r + 1.0, 3.0)
	for i in range(7):
		t1.append(bxf * _quad_bezier(p0, p1, p2, float(i) / 6.0))
	for i in range(7):
		t1.append(bxf * _quad_bezier(p2, p3, p4, float(i) / 6.0))
	ci.draw_colored_polygon(t1, col)

	var w2: float = cos(phase * TAU) * 4.5
	var t2 := PackedVector2Array()
	var q0 := Vector2(-head_r + 1.0, 1.5)
	var q1 := Vector2(-head_r - 10.0, 9.0 + w2)
	var q2 := Vector2(-head_r - 17.0, 16.0 + w2)
	var q3 := Vector2(-head_r - 8.0, 12.0 + w2)
	var q4 := Vector2(-head_r + 2.0, 3.5)
	for i in range(7):
		t2.append(bxf * _quad_bezier(q0, q1, q2, float(i) / 6.0))
	for i in range(7):
		t2.append(bxf * _quad_bezier(q2, q3, q4, float(i) / 6.0))
	ci.draw_colored_polygon(t2, col)

static func _draw_sword_t(ci: CanvasItem, xf: Transform2D, pos: Vector2, angle: float, slash_trail: float, team: int) -> void:
	var sxf := xf * Transform2D(angle, pos)
	var lvl: int = Net.get_part_level("sword_blade") if team == 0 else 0
	var blade_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else Net.get_tier_tint(lvl)
	var guard_col := Color(0.04, 0.04, 0.06) if lvl <= 0 else blade_col.darkened(0.20)
	var handle_col := Color(0.06, 0.06, 0.08) if lvl <= 0 else Color(0.42, 0.26, 0.15)

	if slash_trail > 0.05:
		var arc_pts := PackedVector2Array()
		arc_pts.append(sxf * Vector2(0, -6))
		for i in range(9):
			var a: float = lerpf(-PI * 0.95, -PI * 0.05, float(i) / 8.0)
			arc_pts.append(sxf * (Vector2(0, -28) + Vector2(cos(a) * 38.0, sin(a) * 38.0)))
		ci.draw_colored_polygon(arc_pts, Color(blade_col.r, blade_col.g, blade_col.b, 0.35 * slash_trail))

	ci.draw_colored_polygon(PackedVector2Array([
		sxf * Vector2(-2.6, -6.0), sxf * Vector2(2.6, -6.0),
		sxf * Vector2(2.6, 7.0), sxf * Vector2(-2.6, 7.0)
	]), handle_col)

	ci.draw_colored_polygon(PackedVector2Array([
		sxf * Vector2(-9.5, -8.5), sxf * Vector2(9.5, -8.5),
		sxf * Vector2(9.5, -4.7), sxf * Vector2(-9.5, -4.7)
	]), guard_col)

	var blade := PackedVector2Array([
		sxf * Vector2(-4.0, -8.5), sxf * Vector2(-3.2, -46.0),
		sxf * Vector2(0.0, -54.0), sxf * Vector2(3.2, -46.0), sxf * Vector2(4.0, -8.5)
	])
	ci.draw_colored_polygon(blade, blade_col)
	ci.draw_polyline(blade, Color(0.03, 0.04, 0.06), 1.2, true)
	if lvl > 0:
		ci.draw_line(sxf * Vector2(0, -10), sxf * Vector2(0, -48), blade_col.lightened(0.35), 1.4, true)

static func draw_unit(ci: CanvasItem, u: Node2D) -> void:
	var leg_l: float = float(CFG["leg_len"])
	var tor_l: float = float(CFG["torso_len"])
	var arm_l: float = float(CFG["arm_len"])
	var head_r: float = float(CFG["head_r"])
	var th: float = float(CFG["thick"])
	var run_lean: float = float(CFG["torso_lean"])
	var thigh_amp: float = float(CFG["thigh_amp"])
	var knee_fold: float = float(CFG["knee_fold"])
	var bob_amp: float = float(CFG["bob_amp"])
	var leap_h: float = float(CFG["leap_h"])
	var slam_lean: float = float(CFG["slam_lean"])
	var sc: float = float(CFG["draw_scale"]) * u.unit_scale

	var base_hip_y: float = -(leg_l * 1.92)
	var hip_y: float = base_hip_y
	var root_rot: float = u.knock_rot
	var torso_lean: float = 0.15
	var head_tilt: float = 0.0
	var l_thigh: float = -0.36; var l_knee: float = -0.06; var l_foot_ang: float = 0.0
	var r_thigh: float = 0.34;  var r_knee: float = -0.16; var r_foot_ang: float = 0.0
	var l_upper: float = 0.50;  var l_elbow: float = 0.66
	var r_upper: float = 0.60;  var r_elbow: float = 0.52
	var w_mode: String = "normal"
	var w_rot: float = -0.82
	var slash_trail: float = 0.0
	var drop_sword: bool = false
	var drop_prog: float = 0.0

	if u.is_dying:
		var p: float = clampf(u.death_elapsed / 1.45, 0.0, 1.0)
		drop_sword = (p >= 0.18)
		drop_prog = clampf((p - 0.18) / 0.35, 0.0, 1.0)
		if p < 0.48:
			var k: float = p / 0.48
			hip_y = lerpf(base_hip_y, -leg_l * 0.88, k)
			torso_lean = lerpf(0.15, 0.42, k)
			head_tilt = lerpf(0.0, 0.36, k)
			l_thigh = lerpf(-0.38, -0.28, k); l_knee = lerpf(-0.06, -1.65, k)
			r_thigh = lerpf(0.34, 0.85, k);   r_knee = lerpf(-0.16, -1.45, k)
			r_upper = lerpf(0.58, -0.04, k);  r_elbow = lerpf(0.52, 0.18, k)
			l_upper = lerpf(0.48, -0.12, k);  l_elbow = lerpf(0.65, 0.18, k)
		else:
			var k: float = clampf((p - 0.48) / 0.38, 0.0, 1.0)
			hip_y = lerpf(-leg_l * 0.88, -6.5, k)
			root_rot = lerpf(0.0, PI * 0.47, k)
			torso_lean = lerpf(0.42, 0.04, k)
			head_tilt = lerpf(0.36, 0.05, k)
			l_thigh = lerpf(-0.28, 0.05, k); l_knee = lerpf(-1.65, -0.15, k)
			r_thigh = lerpf(0.85, 0.18, k);  r_knee = lerpf(-1.45, -0.12, k)
			r_upper = lerpf(-0.04, 0.08, k); r_elbow = lerpf(0.18, 0.12, k)
			l_upper = lerpf(-0.12, 0.05, k); l_elbow = lerpf(0.18, 0.10, k)
	elif u.swing_timer > 0.0:
		var p: float = clampf(u._atk_elapsed / maxf(0.1, u._atk_duration), 0.0, 1.0)
		if u._atk_anim_type == "leap":
			if p < 0.36:
				var k: float = _ease_out(p / 0.36)
				hip_y = base_hip_y - k * leap_h * 0.85
				torso_lean = lerpf(run_lean, 0.22, k)
				head_tilt = -0.18
				l_thigh = lerpf(-0.42, 1.15, k)
				l_knee  = lerpf(-0.35, -0.78, k)
				r_thigh = lerpf(0.55, lerpf(0.25, 0.95, _ease_in_out(clampf((k - 0.35) / 0.65, 0.0, 1.0))), k)
				r_knee  = lerpf(-0.85, -1.15, k)
				r_upper = lerpf(-0.35, PI - 0.06, k)
				r_elbow = lerpf(0.75, 0.10, k)
				l_upper = lerpf(0.45, 1.05, k)
				l_elbow = 0.52
				w_rot = -0.15
			elif p < 0.62:
				var k: float = _ease_in_out((p - 0.36) / 0.26)
				hip_y = base_hip_y - leap_h * (0.85 + sin(k * PI) * 0.15)
				torso_lean = lerpf(0.22, 0.48, k)
				head_tilt = -0.24
				l_thigh = lerpf(1.15, -0.96, k)
				l_knee  = lerpf(-0.78, -0.28, k)
				r_thigh = lerpf(0.95, 1.18, k)
				r_knee  = lerpf(-1.15, -1.28, k)
				r_upper = PI - 0.06
				r_elbow = 0.10
				l_upper = 0.72
				l_elbow = 0.62
				w_rot = -0.22
			elif p < 0.84:
				var k: float = _ease_out((p - 0.62) / 0.22)
				hip_y = lerpf(base_hip_y - leap_h * 0.75, base_hip_y + 8.0, k)
				torso_lean = lerpf(0.48, slam_lean, k)
				head_tilt = 0.16
				l_thigh = lerpf(-0.96, -0.58, k)
				l_knee  = lerpf(-0.28, -0.12, k)
				r_thigh = lerpf(1.18, 0.68, k)
				r_knee  = lerpf(-1.28, -0.45, k)
				r_upper = lerpf(PI - 0.06, 1.25, k)
				r_elbow = lerpf(0.10, 0.18, k)
				l_upper = lerpf(0.72, 1.02, k)
				l_elbow = 0.30
				w_rot = lerpf(-0.95, 0.58, k)
				slash_trail = 1.0 - k * 0.25
			else:
				var k: float = (p - 0.84) / 0.16
				var c_phase: float = fmod(u.walk_phase + k * 0.25, 1.0)
				var s: float = sin(c_phase * TAU)
				var l_lift: float = maxf(0.0, cos(c_phase * TAU))
				var r_lift: float = maxf(0.0, cos(c_phase * TAU + PI))
				hip_y = lerpf(base_hip_y + 8.0, base_hip_y - absf(s) * bob_amp, k)
				torso_lean = lerpf(slam_lean, run_lean, k)
				head_tilt = lerpf(0.16, -0.20, k)
				l_thigh = lerpf(-0.58, s * thigh_amp + l_lift * 0.32, k)
				l_knee  = lerpf(-0.12, -(0.14 + l_lift * knee_fold), k)
				r_thigh = lerpf(0.68, -s * thigh_amp + r_lift * 0.32, k)
				r_knee  = lerpf(-0.45, -(0.14 + r_lift * knee_fold), k)
				r_upper = lerpf(1.25, -s * 0.62 - 0.26, k)
				r_elbow = lerpf(0.18, 0.72, k)
				l_upper = lerpf(1.02, s * 0.74 + 0.05, k)
				l_elbow = 0.85
				w_rot = lerpf(0.58, -0.82, k)
		elif u._atk_anim_type == "chop":
			l_thigh = -0.42; l_knee = -0.12; r_thigh = 0.44; r_knee = -0.24
			if p < 0.36:
				var k: float = p / 0.36
				torso_lean = lerpf(0.22, -0.05, k)
				r_upper = lerpf(0.65, PI - 0.12, k); r_elbow = 0.12
				l_upper = lerpf(0.52, PI - 0.22, k); l_elbow = 0.20
				w_mode = "overhead"
			elif p < 0.62:
				var k: float = (p - 0.36) / 0.26
				torso_lean = lerpf(-0.05, slam_lean * 0.65, k)
				r_upper = lerpf(PI - 0.12, 1.15, k); r_elbow = 0.20
				l_upper = lerpf(PI - 0.22, 0.96, k)
				w_rot = lerpf(-1.1, 0.50, k)
				slash_trail = 1.0 - k * 0.4
			else:
				var k: float = (p - 0.62) / 0.38
				torso_lean = lerpf(slam_lean * 0.65, 0.16, k)
				r_upper = lerpf(1.15, 0.40, k); r_elbow = 0.65
				l_upper = lerpf(0.96, 0.30, k)
				w_rot = lerpf(0.50, -0.25, k)
		else:
			if p < 0.40:
				var k: float = p / 0.40
				torso_lean = lerpf(0.16, -0.14, k)
				r_upper = lerpf(0.40, -0.58, k); r_elbow = lerpf(0.65, 1.38, k)
				l_upper = lerpf(0.30, -0.32, k); l_elbow = 1.15
				w_mode = "thrust"
			elif p < 0.68:
				var k: float = (p - 0.40) / 0.28
				torso_lean = lerpf(-0.14, 0.44, k)
				l_thigh = -0.56; l_knee = -0.08; r_thigh = 0.56; r_knee = -0.32
				r_upper = lerpf(-0.58, 1.48, k); r_elbow = lerpf(1.38, 0.08, k)
				l_upper = lerpf(-0.32, 1.15, k); l_elbow = 0.25
				w_mode = "thrust"
			else:
				var k: float = (p - 0.68) / 0.32
				torso_lean = lerpf(0.44, 0.14, k)
				r_upper = lerpf(1.48, 0.58, k); r_elbow = lerpf(0.08, 0.52, k)
				l_upper = lerpf(1.15, 0.48, k)
				w_mode = "thrust" if k < 0.5 else "normal"
	elif u.is_moving:
		var s: float = sin(u.walk_phase * TAU)
		var l_lift: float = maxf(0.0, cos(u.walk_phase * TAU))
		var r_lift: float = maxf(0.0, cos(u.walk_phase * TAU + PI))
		var s_lag: float = sin((u.walk_phase - 0.08) * TAU)
		hip_y = base_hip_y - absf(s) * bob_amp
		torso_lean = run_lean + absf(s) * 0.05
		head_tilt = -0.22
		l_thigh = s * thigh_amp + l_lift * 0.32
		l_knee = -(0.14 + l_lift * knee_fold)
		r_thigh = -s * thigh_amp + r_lift * 0.32
		r_knee = -(0.14 + r_lift * knee_fold)
		l_foot_ang = -l_lift * 0.38 + maxf(0.0, -s) * 0.25
		r_foot_ang = -r_lift * 0.38 + maxf(0.0, s) * 0.25
		r_upper = -s * 0.62 - 0.26
		r_elbow = 0.72 + maxf(0.0, s) * 0.26
		w_rot = -0.82 + s_lag * 0.30
		l_upper = s * 0.74 + 0.05
		l_elbow = 0.98
	else:
		var b: float = sin(u.walk_phase * TAU)
		hip_y = base_hip_y + b * 1.1
		torso_lean = 0.15 + b * 0.025
		if u.shield_mode == "sword_block":
			hip_y = base_hip_y + 5.0
			torso_lean = 0.04
			l_thigh = -0.36; l_knee = -0.36; r_thigh = 0.36; r_knee = -0.34
			r_upper = 1.05; r_elbow = 0.42; l_upper = 0.92; l_elbow = 0.55
			w_mode = "front"

	var body_col: Color = (Color(1.0, 1.0, 1.0) if (u.hit_flash > 0.0 and not u.is_dying) else (Color(0.03, 0.04, 0.06) if u.team == 0 else Color(0.84, 0.16, 0.16)))

	var xf := Transform2D(0.0, Vector2(0.0, -u.z_height)).scaled_local(Vector2(u.facing_dir * sc, sc))

	var hip := Vector2(0.0, hip_y)
	var shoulder: Vector2 = _end_pt(hip, PI - torso_lean, tor_l)
	var head: Vector2 = _end_pt(shoulder, PI - (torso_lean + head_tilt), 4.5 + head_r * 0.85)
	var l_knee_pt: Vector2 = _end_pt(hip, l_thigh, leg_l)
	var l_foot_pt: Vector2 = _end_pt(l_knee_pt, l_thigh + l_knee, leg_l)
	var r_knee_pt: Vector2 = _end_pt(hip, r_thigh, leg_l)
	var r_foot_pt: Vector2 = _end_pt(r_knee_pt, r_thigh + r_knee, leg_l)
	var l_elbow_pt: Vector2 = _end_pt(shoulder, l_upper, arm_l)
	var l_hand_pt: Vector2 = _end_pt(l_elbow_pt, l_upper + l_elbow, arm_l)
	var r_elbow_pt: Vector2 = _end_pt(shoulder, r_upper, arm_l)
	var r_hand_pt: Vector2 = _end_pt(r_elbow_pt, r_upper + r_elbow, arm_l)

	if absf(root_rot) > 0.01:
		xf = xf * Transform2D(0.0, hip) * Transform2D(root_rot, Vector2.ZERO) * Transform2D(0.0, -hip)

	_draw_limb_t(ci, xf, hip, l_knee_pt, l_foot_pt, 10.2 * th, 8.4 * th, sc, body_col)
	_draw_foot_t(ci, xf, l_foot_pt, l_foot_ang, body_col)
	_draw_limb_t(ci, xf, shoulder, l_elbow_pt, l_hand_pt, 8.4 * th, 7.0 * th, sc, body_col)

	_draw_limb_t(ci, xf, hip, (hip + shoulder) * 0.5, shoulder, 11.4 * th, 12.2 * th, sc, body_col)
	ci.draw_circle(xf * head, head_r * sc, body_col)
	_draw_headband_t(ci, xf, head, head_r, u.walk_phase, torso_lean, u.is_moving, u.team)

	_draw_limb_t(ci, xf, hip, r_knee_pt, r_foot_pt, 10.2 * th, 8.4 * th, sc, body_col)
	_draw_foot_t(ci, xf, r_foot_pt, r_foot_ang, body_col)

	if not drop_sword:
		var w_ang: float = 0.0
		if w_mode == "front" or w_mode == "overhead": w_ang = 0.0
		elif w_mode == "thrust": w_ang = PI * 0.5
		else: w_ang = -(r_upper + r_elbow) + PI * 0.5 + w_rot
		_draw_sword_t(ci, xf, r_hand_pt, w_ang, slash_trail, u.team)

	_draw_limb_t(ci, xf, shoulder, r_elbow_pt, r_hand_pt, 8.6 * th, 7.2 * th, sc, body_col)

	if drop_sword:
		var sw_x: float = u.facing_dir * (20.0 + drop_prog * 14.0) * sc
		var sw_y: float = lerpf(-38.0 * sc, -3.0, drop_prog)
		var sw_rot: float = lerpf(0.2, u.facing_dir * 1.52, drop_prog)
		var dxf := Transform2D(0.0, Vector2(sw_x, sw_y)).scaled_local(Vector2(sc, sc))
		_draw_sword_t(ci, dxf, Vector2.ZERO, sw_rot, 0.0, u.team)
